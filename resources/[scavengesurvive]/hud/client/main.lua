-- TEMP (2026-11-27, HUD dead at join for some players): relay this client's script errors to the server log
do
    local sent = 0
    addEventHandler("onClientDebugMessage", root, function(message, level, file, line)
        if level ~= 1 or sent >= 15 then
            return
        end
        sent = sent + 1
        triggerServerEvent(
            "hudClientErrorReported",
            localPlayer,
            tostring(message),
            tostring(file or ""),
            tonumber(line) or 0
        )
    end)
end
-- The HUD as the SA-MP footage shows it (docs/ui-reference-samp.md): the stock GTA components upstream kept,
-- the hunger and thirst bars, ammo under the weapon icon, the key-actions column, the watch, the vehicle panel and
-- driver's dashboard and the low-health brightness overlay. The canvas and text primitives come from the ui
-- resource's files.
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, chunkName))()
end
local canvas = loadFile(":ui/shared/logic/canvas.lua", "=ui/canvas.lua")
-- vehicles' logic is read on first use, never at start: hud downloads in an earlier priority group than vehicles, so
-- on a client that does not have that file cached yet it is not on disk when hud starts (2026-11-27: the failed
-- read killed the whole HUD and its keys). nil until the file is there.
local vlogicModule = false
local function vehicleLogic()
    if not vlogicModule then
        local f = fileOpen(":vehicles/shared/logic/vehicle.lua", true)
        if not f then
            return nil
        end
        local src = fileRead(f, fileGetSize(f))
        fileClose(f)
        local chunk = src and loadstring(src, "=vehicles/logic.lua")
        vlogicModule = chunk and chunk() or false
    end
    return vlogicModule or nil
end
local keyactions = loadFile("shared/logic/keyactions.lua", "=hud/keyactions.lua")
local watch = loadFile("shared/logic/watch.lua", "=hud/watch.lua")
local vehiclepanel = loadFile("shared/logic/vehiclepanel.lua", "=hud/vehiclepanel.lua")
local bars = loadFile("shared/logic/bars.lua", "=hud/bars.lua")
local voiceLogic = loadFile("shared/logic/voice.lua", "=hud/voice.lua")
local dashboardLogic = loadFile("shared/logic/dashboard.lua", "=hud/dashboardlogic.lua")
local sw, sh = guiGetScreenSize()
local ctx = { canvas = canvas, c = canvas.new(sw, sh) }
ctx.draw = loadFile(":ui/client/draw.lua", "=ui/draw.lua")(ctx)
local draw, c = ctx.draw, ctx.c

local WHITE = tocolor(255, 255, 255, 255)
local YELLOW = tocolor(0xE8, 0xE8, 0x90, 255) -- GTA's ~y~
local BLACK = tocolor(0, 0, 0, 255)
-- the website, top centre on every player's screen (and so in every screenshot and video they share)
local SITE_URL = "scavengesurvive-reborn.com"
local URL_COLOUR = tocolor(255, 255, 255, 150)
-- Stock components upstream left visible (money is hidden here: SA-MP could not hide its eight zeros).
local STOCK = {
    health = true,
    armour = true,
    weapon = true,
    area_name = true,
    crosshair = true,
    radar = false,
    ammo = false,
    money = false,
    clock = false,
    wanted = false,
    breath = false,
    vehicle_name = false,
    radio = false,
}
-- Actions the port implements; the rest of upstream's lines wait for their features.
local SUPPORTS = {
    eat = true,
    openbag = true,
    reload = true,
    unload = true,
    uncuff = true,
    radio = true,
    removebag = true,
    holster = true,
    special = true,
    wearbag = true,
    drink = true,
    give = true,
    engine = true, -- Y in the driver seat (engineToggleRequested)
    lights = true, -- N (lightsToggleRequested)
    doors = true, -- 2 (lockToggleRequested)
    handbrake = true, -- Space tapped at a standstill (handbrakeToggleRequested)
    trunk = true, -- F at a vehicle's rear (nearTrunkHint)
}

local state = {
    spawned = false,
    dead = false,
    stats = { hp = 100, food = 100, thirst = 100, bleed = 0 },
    held = false, -- { id, uname, category }
    brightness = 0,
    combatUntil = 0, -- getTickCount() until which the watch is red (combatWindowChanged from character)
    hitch = false, -- "hitch" / "unhitch": the trailer line while driving (trailerHitchHintChanged from vehicles)
    chatMode = 0,
    keys = {},
    hidden = false, -- setHidden(true): the dev studio wants clean screenshots
    skillNotice = false, -- { name, untilTick }: "+Repair" after a skill gain (skillGained from character)
    skills = {}, -- { { name, amount, level, colour }, ... } in learned order (characterSkillsSynced from character)
}

local voiceClient = loadFile("client/voice.lua", "=hud/voice.lua")({
    canvas = canvas,
    c = c,
    getState = function()
        return state
    end,
    voiceLogic = voiceLogic,
})
local dashboard = loadFile("client/dashboard.lua", "=hud/dashboard.lua")({
    canvas = canvas,
    c = c,
    logic = dashboardLogic,
    load = loadFile,
})
local SKILL_NOTICE_MS = 5000
local GREEN = tocolor(0, 255, 0, 255) -- upstream skl_PlayerNotification colour 16711935 (0x00FF00FF)
local typeCache, vehicleTypeCache = {}, {}
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local outline = loadstring(exports.lib:getModule("outline"), "=lib/outline.lua")()
keyactions.tr = lang.text -- the key-action lines in the player's language

local function itemType(uname)
    if typeCache[uname] == nil then
        typeCache[uname] = exports.data:itemType(uname) or false
    end
    return typeCache[uname] or nil
end

local function vehicleType(uname)
    if not uname then
        return nil
    end
    if vehicleTypeCache[uname] == nil then
        vehicleTypeCache[uname] = exports.data:vehicleType(uname) or false
    end
    return vehicleTypeCache[uname] or nil
end

-- ui may be restarting while we draw: a failed export call must not kill the render handler
local function uiListIsOpen()
    local ui = getResourceFromName("ui")
    if not ui or getResourceState(ui) ~= "running" then
        return false
    end
    return exports.ui:listIsOpen() == true
end

local function applyStockHud()
    for component, visible in pairs(STOCK) do
        setPlayerHudComponentVisible(component, visible)
    end
end

local function keyName(cmd, default)
    return string.upper(getKeyBoundToCommand(cmd) or default)
end

-- the display name of a control's key: the preferred key when it is bound, else the first bound one (getBoundKeys
-- is an unordered set: sub_mission is both "2" and "num_add"); keypad names read as "NUM+"
local PRETTY = { num_add = "NUM+", num_sub = "NUM-", num_mul = "NUM*", num_div = "NUM/", num_dec = "NUM." }
local function controlKey(control, preferred, default)
    local bound = getBoundKeys(control) or {}
    local key = bound[preferred] and preferred or next(bound) or default
    return PRETTY[key] or string.upper(key):gsub("^NUM_", "NUM")
end

local function refreshKeys()
    state.keys = {
        enter = controlKey("enter_exit", "f", "f"),
        interact = keyName("interact", "f"),
        putaway = keyName("putaway", "y"),
        drop = keyName("dropitem", "n"),
        inventory = keyName("inventory", "i"),
        glovebox = keyName("glovebox", "g"),
        bay = keyName("enginebay", "e"),
        reload = keyName("reloadweapon", "r"),
        goggles = keyName("goggles", "j"),
        engine = "Y",
        lights = "N",
        doors = controlKey("sub_mission", "2", "2"),
        handbrake = controlKey("handbrake", "space", "space"),
        radio = "R",
        hitch = controlKey("vehicle_secondary_fire", "lctrl", "lctrl"),
    }
end

addEventHandler("characterStatsSynced", root, function(s)
    state.stats = s
    if not state.spawned then
        state.spawned, state.dead = true, false
        applyStockHud()
    end
end)

addEventHandler("combatWindowChanged", root, function(ms)
    ms = tonumber(ms) or 0
    state.combatUntil = ms > 0 and getTickCount() + ms or 0
end)

addEventHandler("trailerHitchHintChanged", localPlayer, function(hint)
    state.hitch = hint or false
end)

-- chat's mode (0 local, 1 global, 2 radio, 3 admin) for the voice indicator, sent on every change and spawn
addEventHandler("chatModeChanged", root, function(mode)
    state.chatMode = tonumber(mode) or state.chatMode or 0
end)

-- whether the player has a radio of their own (radio resource), asked at most twice a second: the key hint
-- "Open radio" is listed only then
local radioCache, radioCheckedAt = false, 0
local function hasRadio()
    local now = getTickCount()
    if now - radioCheckedAt >= 500 then
        radioCheckedAt = now
        local res = getResourceFromName("radio")
        radioCache = res and getResourceState(res) == "running" and exports.radio:activeState() ~= false or false
    end
    return radioCache
end

addEventHandler("deathScreenShown", root, function(show)
    state.dead = show
    if show then
        state.spawned = false
        setPlayerHudComponentVisible("all", false)
    end
end)

-- upstream skills.pwn: "+<skill>" at 320,430 for five seconds; a skill named after an item type shows its name
addEventHandler("skillGained", root, function(name)
    state.skillNotice = { name = tostring(name), untilTick = getTickCount() + SKILL_NOTICE_MS }
end)

-- The skill bars, bottom right (they replace upstream's inventory "Skills" list): one thin white bar per skill,
-- filled to its 0..1 amount, its name to the left. More than MAX skills show the MAX highest.
local SKILL_BARS = { right = 612, w = 56, h = 3, pitch = 11, max = 10, bottom = 470, driverBottom = 452 }
local SKILL_LABEL = { lx = 0.22, ly = 0.95 }

addEventHandler("characterSkillsSynced", localPlayer, function(list)
    state.skills = type(list) == "table" and list or {}
end)

-- the skills not named after an item type (gainSkill callers: vehicles, items, crafting, world trees, character)
-- lang:begin
local SKILL_NAMES = {
    Construction = "Construction",
    Endurance = "Endurance",
    Fishing = "Fishing",
    Forestry = "Forestry",
    Hotwiring = "Hotwiring",
    Lockpicking = "Lockpicking",
    Medical = "Medical",
    PoisonResistance = "Poison Resistance",
    Repair = "Repair",
    Strength = "Strength",
}
-- lang:end

local function skillName(name)
    local t = lang.itemType(name)
    return t and t.name or lang.text(SKILL_NAMES[name] or name)
end

local function drawSkillBars(driver)
    local list = state.skills
    if #list == 0 then
        return
    end
    local B = SKILL_BARS
    if #list > B.max then
        local sorted = {}
        for i, r in ipairs(list) do
            sorted[i] = r
        end
        table.sort(sorted, function(a, b)
            return (a.amount or 0) > (b.amount or 0)
        end)
        list = {}
        for i = 1, B.max do
            list[i] = sorted[i]
        end
    end
    local x = B.right - B.w
    local y = (driver and B.driverBottom or B.bottom) - B.pitch * #list
    for _, r in ipairs(list) do
        local barY = y + (B.pitch - B.h) / 2
        draw.progressBar(x, barY, B.w, B.h, bars.fill(r.amount, 1), 0xFF, 0xFF, 0xFF, 0xFF, "right")
        draw.text({
            text = skillName(r.name),
            x = x - 5,
            y = barY + B.h / 2 - 5,
            font = 1,
            lx = SKILL_LABEL.lx,
            ly = SKILL_LABEL.ly,
            colour = WHITE,
            align = "right",
            outline = 1,
        })
        y = y + B.pitch
    end
end

-- y: 430, or above the dashboard while it shows
local function drawSkillNotice(y)
    local n = state.skillNotice
    if not n then
        return
    end
    if getTickCount() > n.untilTick then
        state.skillNotice = false
        return
    end
    draw.text({
        text = "+" .. skillName(n.name),
        x = 320,
        y = y or 430,
        font = 1,
        lx = 0.4,
        ly = 1.4,
        colour = GREEN,
        align = "center",
        outline = 1,
    })
end

addEventHandler("heldItemChanged", root, function(item)
    if item then
        local t = itemType(item.uname)
        local cd = t and t.categoryData or nil
        state.held = {
            id = item.id,
            uname = item.uname,
            category = t and t.category or "generic",
            data = item.data,
            calibre = cd and cd.calibre or nil,
            liquid = cd and cd.liquid or false,
        }
    else
        state.held = false
    end
end)

-- a defence being nudged into place (building's tweak pad) or aimed at a vehicle (vehicles' carmour attach mode)
local function settingDefence()
    local building = getResourceFromName("building")
    if building and getResourceState(building) == "running" and exports.building:tweakIsOpen() == true then
        return true
    end
    return exports.vehicles:attachModeActive() == true
end

local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

-- something else is drawn over the skill bars' corner: a window with the mouse up (inventory and other lists,
-- help, recipes, staff panels, the lug nut view), the tutorial checklist on the right, or the help tip (whose
-- right end meets long skill names on 4:3)
local function skillCornerTaken()
    return isCursorShowing()
        or uiListIsOpen()
        or (running("tutorial") and exports.tutorial:checklistShown() == true)
        or (running("ui") and exports.ui:tipIsShown() == true)
end

local function drawNeeds()
    local now = getTickCount()
    -- a worn vest's bar takes the slot above health; everything stacked above moves up one slot
    local points = getElementData(localPlayer, "items.armourPoints")
    local lift = points and bars.STEP or 0
    local T = bars.THIRST
    local r, g, b, a = bars.needColour(T, state.stats.thirst, now)
    draw.progressBar(T.x, T.y - lift, T.w, T.h, bars.fill(state.stats.thirst, T.max), r, g, b, a, "right")
    local H = bars.HUNGER
    r, g, b, a = bars.needColour(H, state.stats.food, now)
    draw.progressBar(H.x, H.y - lift, H.w, H.h, bars.fill(state.stats.food, H.max), r, g, b, a, "right")
    if points then
        local A = bars.ARMOUR
        draw.progressBar(A.x, A.y, A.w, A.h, bars.fill(points, A.max), A.r, A.g, A.b, A.a, "right")
    end
    return lift
end

-- The toxic cloud on the HUD, two more bars on top of thirst, hunger and health and drawn like them:
--   protection (toxic's protection export), while a mask is worn or a cloud is in the air: as full as the player is
--     protected (the worn mask and how airtight the place or the vehicle is, together), flashing red while gas is
--     being breathed in;
--   poison (the character's toxic level), above it, while there is any: it fills as the poison builds, flickers
--     while more is being taken in and flashes red once it costs health.
-- lift: how far the stack is moved up (drawNeeds, for the armour bar).
local function drawToxic(lift)
    lift = lift or 0
    local now = getTickCount()
    local p = running("toxic") and exports.toxic:protection()
    local slot = 0
    if type(p) == "table" then
        local P = bars.PROTECTION
        local r, g, b, a = bars.protectionColour(P, p.total, p.breathing, now)
        draw.progressBar(P.x, P.y - lift, P.w, P.h, bars.fill(p.total, 1), r, g, b, a, "right")
    else
        slot = bars.STEP -- no protection bar: the poison bar takes its place
    end
    local toxic = tonumber(state.stats.toxic) or 0
    if toxic >= bars.POISON_SHOWN then
        local X = bars.POISON
        local exposed = type(p) == "table" and bars.exposed(p.total, p.breathing)
        local r, g, b, a = bars.poisonColour(X, toxic, exposed, now)
        draw.progressBar(X.x, X.y - lift + slot, X.w, X.h, bars.fill(toxic, X.max), r, g, b, a, "right")
    end
end

local function drawAmmo()
    local held = state.held
    if not held or held.category ~= "weapon" or not held.calibre or held.liquid then
        return
    end
    local clip = tonumber(held.data and held.data.mag) or 0
    local reserve = tonumber(held.data and held.data.reserve) or 0
    draw.text({
        text = string.format("%d/%d", clip, reserve),
        x = bars.AMMO.x,
        y = bars.AMMO.y,
        font = 1,
        lx = 0.278,
        ly = 1.372,
        colour = WHITE,
        align = "center",
        anchor = "right",
        outline = 1,
    })
end

-- another player within the server's hand-over reach (items/server/hands.lua GIVE_REACH): the drop key gives instead
local GIVE_REACH = 1.5
local function hasPlayerNearby()
    local px, py, pz = getElementPosition(localPlayer)
    local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
    for _, p in ipairs(getElementsByType("player", root, true)) do
        if p ~= localPlayer and getElementInterior(p) == int and getElementDimension(p) == dim then
            local tx, ty, tz = getElementPosition(p)
            if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) <= GIVE_REACH then
                return true
            end
        end
    end
    return false
end

local function hasCuffedPlayerNearby()
    local px, py, pz = getElementPosition(localPlayer)
    local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
    for _, p in ipairs(getElementsByType("player", root, true)) do
        if
            p ~= localPlayer
            and getElementData(p, "character.cuffed") == true
            and getElementInterior(p) == int
            and getElementDimension(p) == dim
        then
            local tx, ty, tz = getElementPosition(p)
            if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) <= 2.0 then
                return true
            end
        end
    end
    return false
end

-- "ladder" / "zipline" / "ladder_on" / "zipline_on" from the world resource, nil when nothing is near
local function nearFeature()
    return exports.world:nearbyFeature() or nil
end

-- "open" / "closed" / "locked": a walk-in vehicle door in reach (vehicles: a trailer's, the Marquis's cabin) for the
-- engine-bay key's line, nil when none is
local function walkInDoor()
    local v, open, locked = exports.vehicles:nearbyTrailerDoor(true)
    if not v then
        return nil
    end
    return open and "open" or (locked and "locked" or "closed")
end

-- uncooked food that can be cooked, with a campfire or barbecue in reach: F puts it on (items/server/use.lua)
local function nearCooker(held)
    if not held or held.category ~= "food" then
        return false
    end
    local t = itemType(held.uname)
    local data = type(held.data) == "table" and held.data or {}
    local cooked = data.cooked or (type(data[1]) == "table" and data[1].cooked)
    if not (t and t.categoryData and t.categoryData.canCook) or (cooked and cooked ~= 0) then
        return false
    end
    return exports.items:nearbyCooker() ~= false
end

-- carmour (vehicles): "attach" while placing a defence, "weld" with the Welder's torch at a trailer, "torch" with it
-- anywhere else, "defence" with a defence in hand at a trailer, "grind" with an Angle Grinder in hand at one,
-- "welder" with empty hands at a Welder lying near, "gas" / "gasoff" with empty hands at a Gas Cylinder or Gas Bottle
-- lying by a Welder (not hooked up / hooked up)
local function carmourHint(held)
    if exports.vehicles:attachModeActive() then
        return "attach"
    end
    local veh = exports.vehicles:nearbyWeldTarget()
    if exports.vehicles:hasTorch() then
        return veh and "weld" or "torch"
    end
    if veh and held and exports.vehicles:isAttachable(held.uname) then
        return "defence"
    end
    if veh and held and held.uname == "Grinder" then
        return "grind"
    end
    if not held then
        local welderId, welderDist = exports.vehicles:nearbyWelder()
        local gasId, gasDist, hooked = exports.vehicles:nearbyGas()
        if gasId and (not welderId or gasDist < welderDist) then
            return hooked and "gasoff" or "gas"
        end
        if welderId then
            return "welder"
        end
    end
    return nil
end

-- Vehicle actions follow the vehicle under the camera crosshair, matching the interact key's intended target.
local function lookedAtVehicle(maxDistance)
    local cx, cy, cz, tx, ty, tz = getCameraMatrix()
    if not cx or not tx then
        return nil
    end
    local dx, dy, dz = tx - cx, ty - cy, tz - cz
    local length = math.sqrt(dx * dx + dy * dy + dz * dz)
    if length == 0 then
        return nil
    end
    local scale = maxDistance / length
    local hit, _, _, _, element = processLineOfSight(
        cx,
        cy,
        cz,
        cx + dx * scale,
        cy + dy * scale,
        cz + dz * scale,
        true,
        true,
        true,
        true,
        true,
        false,
        false,
        false,
        localPlayer
    )
    if hit and isElement(element) and getElementType(element) == "vehicle" then
        return element
    end
    return nil
end

-- a Ratchet in hand next to a vehicle body part that is still on: what F held does ("Tighten Left Door" for a part
-- fitted loose, "Remove Left Door" for a secured one), else nil
-- the vehicles resource's body part slot names (bodyparts.lua) as the hint shows them
-- lang:begin
local BODY_PART_NAMES = {
    Hood = "Hood",
    Trunk = "Trunk",
    Tailgate = "Tailgate",
    LeftDoor = "Left Door",
    RightDoor = "Right Door",
    RearLeftDoor = "Rear Left Door",
    RearRightDoor = "Rear Right Door",
    FrontBumper = "Front Bumper",
    RearBumper = "Rear Bumper",
}
-- lang:end

-- the open bonnet (or cowl, or uncovered engine) the local player is standing at, if any: the same spot as the
-- interact key's
local function openBonnetVehicle()
    if getPedOccupiedVehicle(localPlayer) then
        return nil
    end
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestDist = nil, 5.5
    for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
        if
            not isElementLocal(veh)
            and getPedContactElement(localPlayer) ~= veh
            and exports.vehicles:hasBatteryBay(veh)
        then
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if dist < bestDist then
                best, bestDist = veh, dist
            end
        end
    end
    if not best then
        return nil
    end
    if not exports.vehicles:atEngine(best, px, py) then
        return nil
    end
    return exports.vehicles:engineReachable(best) and best or nil
end

local function bodyPartHint(held)
    if not held or held.uname ~= "Ratchet" then
        return nil
    end
    -- the front of the car is the bay menu; body-part holds stay on the sides
    if openBonnetVehicle() then
        return nil
    end
    local veh = lookedAtVehicle(5.5)
    if veh then
        local name, condition, loose = exports.vehicles:bodyPartSlot(veh)
        if name and condition ~= "missing" then
            local part = lang.text(BODY_PART_NAMES[name] or (name:gsub("(%l)(%u)", "%1 %2")))
            return loose and lang.format("(Hold) Tighten %s", part) or lang.format("(Hold) Remove %s", part)
        end
    end
    return nil
end

-- a Ratchet at the open bonnet: hold F opens the bay menu
local function bayMenuHint(held)
    if (held and held.uname ~= "Ratchet") or not openBonnetVehicle() then
        return nil
    end
    -- a lone entry is named (the hold runs it once confirmed); several are just the menu
    local labels = exports.vehicles:bayMenuLabels(openBonnetVehicle(), not held)
    if labels and #labels == 1 then
        return lang.format("(Hold) %s", lang.text(labels[1]))
    end
    return lang.text("(Hold) Engine menu")
end

-- a Battery or a Starter Motor in hand at the open bonnet: F fits it into its empty slot
local function fitPartHint(held)
    if not held or (held.uname ~= "Battery" and held.uname ~= "StarterMotor") then
        return nil
    end
    local veh = openBonnetVehicle()
    if not veh then
        return nil
    end
    local battery, starter = exports.vehicles:bayStates(veh)
    if not battery then
        return nil
    end
    if held.uname == "Battery" and battery == 0 then
        return lang.text("Fit battery")
    end
    if held.uname == "StarterMotor" and starter == 0 then
        return lang.text("Fit starter motor")
    end
    return nil
end

local function installPartHint(held)
    if not held or not exports.vehicles:isBodyPart(held.uname) then
        return false
    end
    local veh = lookedAtVehicle(5.5)
    return veh and exports.vehicles:canInstallBodyPart(veh, held.uname) or false
end

-- Match the vehicle and front-angle check used by the interact key before advertising the bonnet action.
local function nearBonnetHint(held)
    if held then
        return nil
    end
    local px, py, pz = getElementPosition(localPlayer)
    local nearVeh, nearDist = nil, 5.5
    for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
        local vx, vy, vz = getElementPosition(veh)
        local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
        if dist < nearDist and not isElementLocal(veh) then
            nearVeh, nearDist = veh, dist
        end
    end
    if not nearVeh or not exports.vehicles:hasBatteryBay(nearVeh) then
        return nil
    end
    if not exports.vehicles:atEngine(nearVeh, px, py) then
        return nil
    end
    local cowl = exports.vehicles:engineCoverKind(nearVeh) == "cowl"
    if not exports.vehicles:engineReachable(nearVeh) then
        return cowl and "cowl_closed" or "closed"
    end
    -- empty hands at the open bonnet lift a loose battery or a loose starter motor
    local battery, starter = exports.vehicles:bayStates(nearVeh)
    if battery == 1 then
        return "pickup_battery"
    end
    if starter == 1 then
        return "pickup_starter"
    end
    -- no cover (an aircraft without a cowl), or the bonnet taken off (door state 4): nothing to open or close
    if exports.vehicles:engineCoverFixed(nearVeh) then
        return nil
    end
    return cowl and "cowl_open" or "open"
end

-- the trunk the interact key reaches (vehicles server Case 3: the nearest vehicle within 5.5 m, the player at its
-- rear, 155 to 205 degrees as vehicle.lua isRear, facing it within 45 degrees and not standing on a vehicle; one with
-- a trunk and no walk-in door): "open" or "shut", else false
local function nearTrunkHint()
    local contact = getPedContactElement(localPlayer)
    if isElement(contact) and getElementType(contact) == "vehicle" then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    local nearest, nearestDist = nil, 5.5
    for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
        local vx, vy, vz = getElementPosition(veh)
        local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
        if
            dist <= nearestDist
            and getElementDimension(veh) == getElementDimension(localPlayer)
            and not isElementLocal(veh)
        then
            nearest, nearestDist = veh, dist
        end
    end
    if not nearest or not getElementData(nearest, "vehicles.containerId") then
        return false
    end
    local vt = exports.data:vehicleType(getElementData(nearest, "vehicles.type"))
    if vt and vt.door == true then
        return false
    end
    local vx, vy = getElementPosition(nearest)
    local _, _, vrz = getElementRotation(nearest)
    local rad = math.rad(vrz or 0)
    local dx, dy = px - vx, py - vy
    local angle =
        math.deg(math.atan2(dx * math.cos(rad) + dy * math.sin(rad), -dx * math.sin(rad) + dy * math.cos(rad)))
    angle = angle % 360
    if angle <= 155 or angle >= 205 then
        return false
    end
    local _, _, prz = getElementRotation(localPlayer)
    local h = math.rad(prz)
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 0.001 or (math.sin(h) * dx - math.cos(h) * dy) / dist < math.cos(math.rad(45)) then
        return false
    end
    return getVehicleDoorOpenRatio(nearest, 1) > 0.5 and "open" or "shut"
end

-- a bag or box in reach: true, or "fixed" for one that is never picked up (the snack machine), else false
local function nearContainerHint()
    local id, category = exports.items:nearbyContainerItem()
    if not id then
        return false
    end
    return category == "fixed" and "fixed" or true
end

-- seated in a front seat of a vehicle with a glovebox in its dash
local function vehicleHasFrontGlovebox()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    return vehicle ~= false
        and getPedOccupiedVehicleSeat(localPlayer) <= 1
        and exports.vehicles:hasGlovebox(vehicle) == true
end

local interactionActions = loadFile("client/interactions.lua", "=hud/interactions.lua")
-- the table client/keys.lua gets; it puts crowbarFocus on it (what F with a Crowbar works on)
local keysCtx = {}

local function combinationLockHint(held)
    if getPedOccupiedVehicle(localPlayer) or not keysCtx.getNearbyVehicle then
        return nil
    end
    local vlogic = vehicleLogic()
    local vehicle, distance = keysCtx.getNearbyVehicle()
    if not vlogic or not vehicle or distance > 5.5 then
        return nil
    end
    local locked = tonumber(getElementData(vehicle, "vehicles.locked")) or 0
    local combination = getElementData(vehicle, "vehicles.combinationLock") == true
    if held and held.uname == "ComboLockChain" then
        local vt = exports.data:vehicleType(getElementData(vehicle, "vehicles.type"))
        if
            vt
            and not vt.door
            and distance <= vlogic.maxReachDistance(vt.size)
            and vlogic.canCraftKey(
                locked,
                held.uname,
                vlogic.isDoorless(getElementModel(vehicle), vt.notLockable),
                combination and 1 or 0,
                true
            )
        then
            return "fit"
        end
    elseif not held and combination and locked > 0 and distance <= vlogic.DOOR_SERVER_REACH then
        return "enter"
    end
end

-- what vehicles last said about the driver's key (ignitionKeyKnown, on getting in and on every turn of the key)
local keyKnown = { vehicle = nil, has = false }
addEventHandler("ignitionKeyKnown", root, function(has)
    keyKnown.vehicle, keyKnown.has = source, has == true
end)

-- the engine key's line in the driver's seat (keyactions M.IGNITION), nil for "Toggle engine": by the ignition
-- (vehicles.ignition: 0 intact, 1 hotwired, 2 forced; none on a vehicle with no lock) and what is in hand
local PICK_KITS = { LockpickKit = true, LockBreaker = true }
local function ignitionHint(driver, held)
    local vehicle = driver and getPedOccupiedVehicle(localPlayer)
    local ign = vehicle and tonumber(getElementData(vehicle, "vehicles.ignition"))
    if not ign or getVehicleEngineState(vehicle) then
        return nil
    end
    local uname = held and held.uname
    if uname == "LocksmithKit" and ign ~= 2 then
        return "cut"
    elseif ign == 1 then
        return uname == "Screwdriver" and "rewire" or "twist"
    elseif ign == 2 then
        return uname == "Screwdriver" and "turn" or "forced"
    elseif keyKnown.vehicle == vehicle and keyKnown.has then
        return nil
    elseif PICK_KITS[uname] then
        return "pick"
    elseif uname == "Screwdriver" then
        return "tools"
    end
    return "nokey"
end

-- a Lock Pick Kit or a Screwdriver at the driver's door or the trunk of a locked vehicle (vehicles server Cases 2
-- and 3): what F does there (keyactions M.LOCKWORK)
local function lockWorkHint(held)
    local uname = held and held.uname
    if not (PICK_KITS[uname] or uname == "Screwdriver") or getPedOccupiedVehicle(localPlayer) then
        return nil
    end
    local vlogic = vehicleLogic()
    if not vlogic or not keysCtx.getNearbyVehicle then
        return nil
    end
    local vehicle, distance = keysCtx.getNearbyVehicle()
    if not vehicle or distance > 5.5 then
        return nil
    end
    if (tonumber(getElementData(vehicle, "vehicles.locked")) or 0) == 0 then
        return nil
    end
    local px, py = getElementPosition(localPlayer)
    local vx, vy = getElementPosition(vehicle)
    local _, _, vrz = getElementRotation(vehicle)
    local angle = vlogic.angleToVehicle(px, py, vx, vy, vrz)
    local verb = PICK_KITS[uname] and "pick" or "force"
    if vlogic.isRear(angle) then
        return verb .. "trunk"
    elseif vlogic.isDriverSide(angle) then
        return verb
    end
    return nil
end

-- the driver's vehicle has a handbrake to set: a car, truck or quad
local function handbrakeFitted()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    local kind = vehicle and getVehicleType(vehicle)
    return kind == "Automobile" or kind == "Monster Truck" or kind == "Quad"
end

local visibleKeyActions = {}

function currentKeyActionText()
    local text = {}
    for i, line in ipairs(visibleKeyActions) do
        text[i] = line.key .. "  " .. line.text
    end
    return table.concat(text, "\n")
end

local function drawKeyActions(driver)
    local target = getCameraTarget()
    if target and target ~= localPlayer and getElementType(target) == "player" then
        local staff = getResourceFromName("staff")
        if staff and getResourceState(staff) == "running" and exports.staff:isSpectating() then
            visibleKeyActions = {}
            return
        end
    end
    local held = state.held
    local isCalibreWep = held and held.category == "weapon" and held.calibre ~= nil and not held.liquid or false
    local itemDist = not held and exports.items:nearestItemDistance() or false
    local nearItem = itemDist and itemDist <= 2.0
    local _, inspectUname = exports.items:nearbyInspectable()
    -- the engine's and the doors' entries are the engine key's list (enginebay, E), the rest the interact key's
    local choices, engineChoices = {}, {}
    for _, action in ipairs(interactionActions(held)) do
        local list = (action.engine == true or action.door == true) and engineChoices or choices
        list[#list + 1] = action
    end
    -- a Crowbar's target is outlined and named on the F line (keys.lua crowbarFocus)
    local crowbarName, crowbarOpens = false, false
    if held and held.uname == "Crowbar" and keysCtx.crowbarFocus then
        local id, obj, uname, opens = keysCtx.crowbarFocus()
        if id then
            outline.draw(obj)
            crowbarName, crowbarOpens = lang.itemName(uname), opens == true
        end
    elseif held and (held.uname == "Motor" or held.uname == "Keypad" or held.uname == "AdvancedKeypad") then
        -- the defence F fits it to (keys.lua) is outlined
        local id, obj = exports.items:nearbyPanelTarget()
        if id and obj then
            outline.draw(obj)
        end
    end
    local lines = keyactions.lines({
        spawned = true,
        uiOpen = uiListIsOpen(),
        knockedOut = getElementData(localPlayer, "character.knockedOut") == true,
        driver = driver,
        handbrake = driver and handbrakeFitted(),
        ignition = ignitionHint(driver, held),
        lockWork = lockWorkHint(held),
        hitch = driver and state.hitch or false,
        glovebox = vehicleHasFrontGlovebox(),
        held = held and { uname = held.uname, category = held.category, isWeapon = isCalibreWep },
        crowbarTarget = crowbarName,
        crowbarOpens = crowbarOpens,
        nearPlayer = held and hasPlayerNearby() or false,
        nearFeature = nearFeature(),
        nearCrate = exports.loot:nearbyCrate() or exports.dumpsters:nearbyDumpster() or nil,
        nearDoor = walkInDoor(),
        combinationLock = combinationLockHint(held),
        nearBonnet = nearBonnetHint(held),
        nearItem = nearItem,
        nearInspectable = not held and inspectUname or false,
        nearCooker = nearCooker(held),
        nearMachine = select(2, exports.items:nearbyMachine()),
        nearMachineRunning = select(3, exports.items:nearbyMachine()),
        nearContainer = nearContainerHint(),
        nearTrunk = not driver and nearTrunkHint() or false,
        carmour = carmourHint(held),
        bodyPart = bodyPartHint(held),
        bayMenu = bayMenuHint(held),
        fitPart = fitPartHint(held),
        installPart = installPartHint(held),
        tow = held and (held.uname == "TowBar" or held.uname == "Rope") and exports.vehicles:towHint(held.uname)
            or false,
        atFuelCap = (held and held.uname == "GasCan" and exports.vehicles:nearbyFuelCap(true) ~= false)
            or (not held and exports.vehicles:jetNozzleCap() ~= false)
            or false,
        cuffedNearby = not held and hasCuffedPlayerNearby() or false,
        hasHolster = getElementData(localPlayer, "items.holster") ~= false,
        goggles = getElementData(localPlayer, "items.eyes")
                and (getElementData(localPlayer, "items.vision") and "on" or "off")
            or false,
        flashlight = held
                and held.uname == "Flashlight"
                and not getPedOccupiedVehicle(localPlayer)
                and (getElementData(localPlayer, "items.torch") and "on" or "off")
            or false,
        radio = hasRadio(),
        supports = SUPPORTS,
    }, state.keys)
    if (#choices > 1 or (#choices == 1 and not choices[1].item)) and #lines > 0 then
        local interactKey = state.keys.interact or "F"
        for i = #lines, 1, -1 do
            if lines[i].key == interactKey then
                table.remove(lines, i)
            end
        end
        table.insert(
            lines,
            1,
            { key = interactKey, text = #choices > 1 and lang.text("Choose action") or choices[1].label }
        )
    end
    if #engineChoices > 0 and #lines > 0 then
        local bayKey = state.keys.bay or "E"
        for i = #lines, 1, -1 do
            if lines[i].key == bayKey then
                table.remove(lines, i)
            end
        end
        -- the door E would open (keys.lua ePick: the one looked at, else the nearest), outlined; else the engine
        local door = keysCtx.ePick and keysCtx.ePick(engineChoices)
        local engineCount = 0
        for _, action in ipairs(engineChoices) do
            if action.engine == true then
                engineCount = engineCount + 1
            end
        end
        local text
        if door then
            text = door.label
            if isElement(door.element) then
                outline.draw(door.element)
            end
        elseif engineCount > 1 then
            text = lang.text("Engine actions")
        else
            for _, action in ipairs(engineChoices) do
                if action.engine == true then
                    text = action.label
                    break
                end
            end
        end
        if text then
            table.insert(lines, 1, { key = bayKey, text = text })
        end
    end
    visibleKeyActions = lines
    local scale = canvas.textScale(c, 1.5, 1)
    local font = canvas.font(1)
    local y = 120
    for _, line in ipairs(lines) do
        local verbWidth = dxGetTextWidth(" " .. line.text, scale * canvas.xScale(1, 0.3, 1.5), font)
        draw.text({ text = line.text, x = 618, y = y, ly = 1.5, colour = WHITE, align = "right", outline = 1 })
        draw.text({
            text = line.key,
            x = 618,
            y = y,
            ly = 1.5,
            colour = YELLOW,
            align = "right",
            outline = 1,
            dx = -verbWidth,
        })
        y = y + 14.7
    end
end

local function drawWatch(vehicle)
    local _, _, angle = getElementRotation(vehicle or localPlayer)
    local hour, minute = getTime()
    local G = watch.GEOMETRY
    local r, g, b = watch.colour(state.combatUntil > getTickCount())
    local colour = tocolor(r, g, b, 255)
    dxDrawCircle(canvas.x(c, G.cx), canvas.y(c, G.cy), canvas.len(c, G.ry), 0, 360, BLACK, BLACK, 64, G.rx / G.ry)
    draw.text({
        text = watch.bearing(angle),
        x = G.cx,
        y = G.bearingY,
        font = 2,
        lx = 0.3,
        ly = 1.5,
        colour = colour,
        align = "center",
        anchor = "left",
        outline = 1,
    })
    draw.text({
        text = watch.clock(hour, minute),
        x = G.cx,
        y = G.timeY,
        font = 2,
        lx = 0.5,
        ly = 2.0,
        colour = colour,
        align = "center",
        anchor = "left",
        outline = 1,
    })
end

local function drawVehiclePanel(vehicle)
    local vt = vehicleType(getElementData(vehicle, "vehicles.type"))
    local N = vehiclepanel.NAME
    draw.text({
        text = vt and vt.name or getVehicleName(vehicle),
        x = N.x,
        y = N.y,
        font = 2,
        lx = N.lx,
        ly = N.ly,
        colour = WHITE,
        align = "right",
        outline = 1,
    })
end

addEventHandler("onClientRender", root, function()
    if not state.spawned or state.dead or state.hidden then
        visibleKeyActions = {}
        return
    end
    local vehicle = getPedOccupiedVehicle(localPlayer)
    local driver = vehicle and getVehicleOccupant(vehicle, 0) == localPlayer or false
    -- duty staff have frozen stats, so no survival or skill bars, no skill notice, no low-HP darkness, and no watch
    -- (bearing, clock)
    local onDuty = getElementData(localPlayer, "staff.duty") == true
    -- no needs or skill bars while a defence is being set either: the building tweak pad sits where they are, and a
    -- carmour defence's ghost aimed at a vehicle wants a clear view
    local setting = settingDefence()
    if state.brightness > 0 and not onDuty then
        dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, state.brightness))
    end
    draw.text({
        text = SITE_URL,
        x = 320,
        y = 4,
        font = 1,
        lx = 0.25,
        ly = 1.1,
        colour = URL_COLOUR,
        align = "center",
        outline = 1,
    })
    if not onDuty and not setting then
        drawToxic(drawNeeds())
    end
    drawAmmo()
    drawKeyActions(driver)
    if not onDuty then
        drawWatch(vehicle)
    end
    local vt = driver and vehicleType(getElementData(vehicle, "vehicles.type")) or nil
    local dashTop = vt and dashboard.top(vt) or nil -- nil: this vehicle has no dashboard (a bicycle, a trailer)
    if not onDuty then
        drawSkillNotice(dashTop and dashTop - 16 or nil)
    end
    if not onDuty and not setting and not skillCornerTaken() then
        drawSkillBars(driver)
    end
    if driver then
        drawVehiclePanel(vehicle)
        if dashTop then
            dashboard.draw(vehicle, vt)
        end
    end
    voiceClient.render()
end)

-- export: a reloadable firearm is in hand (radio holds R to open the radio then, a tap reloads)
function holdingReloadable()
    local held = state.held
    return held and held.category == "weapon" and held.calibre ~= nil and not held.liquid and true or false
end

-- export: dev preview of the driver's dashboard (client/dashboard.lua), e.g. over rcon
-- `clua <player> exports.hud:dashboardPreview({ battery = 18 })` (a low battery's slow flash) or
-- `exports.hud:dashboardPreview(nil, "crank", "DAMAGED")` (the starter grinding); `{ design = "sports" }` shows
-- another class's dashboard in the vehicle driven; false clears the overrides. The ignition's four looks are
-- `{ ignition = 0, hasKey = true }` (key), `{ ignition = 0, hasKey = false }` (empty keyway), `{ ignition = 1 }`
-- (hotwired) and `{ ignition = 2 }` (forced); `how` is the way it is turned ("key", "twist", "screwdriver",
-- "pick", "nokey"): `exports.hud:dashboardPreview({ ignition = 1 }, "crank", "SPARK", "twist")`
function dashboardPreview(overrides, kind, code, how)
    return dashboard.preview(overrides, kind, code, how)
end

-- export: hide everything this resource draws, stock components included; false brings the usual set back
function setHidden(hidden)
    state.hidden = hidden == true
    if state.hidden then
        setPlayerHudComponentVisible("all", false)
    elseif state.spawned and not state.dead then
        applyStockHud()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setPlayerHudComponentVisible("all", false)
    triggerServerEvent("hudStateRequested", localPlayer) -- a restarted hud asks for the stats and the hand
    -- takes the skills character already holds; on a join character's client may not be up yet, so the server
    -- sends the rows again (characterSkillsSynced) instead of a failing call
    local character = getResourceFromName("character")
    local rows = character and getResourceState(character) == "running" and exports.character:skillRows()
    if type(rows) == "table" then
        state.skills = rows
    else
        triggerServerEvent("characterSkillsRequested", localPlayer)
    end
    refreshKeys()
    setTimer(refreshKeys, 1000, 0)
    setTimer(function()
        -- brightness.pwn: Painkill and Adrenaline hide the darkness (character sends the drugs with the stats, #94)
        local drugs = type(state.stats.drugs) == "table" and state.stats.drugs or {}
        local target = (drugs.Painkill or drugs.Adrenaline) and 0 or bars.brightness(state.stats.hp)
        state.brightness = bars.brightnessStep(state.brightness, target)
    end, 100, 0)
end)

keysCtx.interactionActions = interactionActions
keysCtx.getHeld = function()
    return state.held
end
keysCtx.hasPlayerNearby = hasPlayerNearby
keysCtx.canvas = canvas
keysCtx.c = c
keysCtx.draw = draw
loadFile("client/keys.lua", "=hud/keys.lua")(keysCtx)
