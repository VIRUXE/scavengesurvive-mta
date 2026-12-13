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
-- luacheck: globals getHudRect setAreaNameHidden setSpectateStats
-- luacheck: read globals getPedOxygenLevel isElementInWater getZoneName
-- The HUD as a web page (web/src/hud, built into web/): a passive strip down the right edge of the screen (the lib
-- module webview's browser, like the chat's corner) showing the held item, the meters (health, armour, food, water,
-- breath, the toxic cloud's protection and poison), the clock, the key actions, who is talking, the skills, the
-- driven vehicle's name and the website. A 200 ms tick builds the whole view (web/src/hud/types.ts HudView) and sends
-- it only when it changed; a skill gained and a new zone go as events the page times itself. Nothing of the HUD shows
-- until the page is ready, and there is no dx fallback (lib kicks a client whose browser never starts). GTA's stock
-- components are all hidden but the crosshair.
-- The driver's dashboard is a second passive page of this resource (web/src/dash, built into dash/), driven by
-- client/dashboard.lua from the render handler below.
-- Still dx, because they are per frame or in the world: the low-health darkness, the outlines of what F or E would
-- work on, and the voice icons above talking players.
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
local bars = loadFile("shared/logic/bars.lua", "=hud/bars.lua")
local voiceLogic = loadFile("shared/logic/voice.lua", "=hud/voice.lua")
local dashboardLogic = loadFile("shared/logic/dashboard.lua", "=hud/dashboardlogic.lua")
local sw, sh = guiGetScreenSize()
-- the canvas the voice icons and keys.lua's engine bay menu draw on (the dashboard's page is placed on it too)
local ctx = { canvas = canvas, c = canvas.new(sw, sh) }
ctx.draw = loadFile(":ui/client/draw.lua", "=ui/draw.lua")(ctx)
local draw, c = ctx.draw, ctx.c

local PAGE = "web/index.html"
local SCREEN = "hud"
local TICK_MS = 200 -- the view is built this often and sent when it changed
local WIDTH_REM = 26 -- of the strip down the right edge (the page is laid out in rem)
-- the layer fading; equal to --motion-hud-show and --motion-hud-hide (web/src/design/tokens.css)
local SHOW_MS, HIDE_MS = 180, 220
local DARK_EASE_MS = 140 -- the low-health darkness catches up with its target in about this time
-- the website, at the foot of the strip on every player's screen (and so in every screenshot and video they share)
local SITE_URL = "scavengesurvive-reborn.com"
local MAX_SKILLS = 10
-- GTA's stock components: the page shows health, armour, the weapon (the held item), the area name and breath now.
local STOCK = {
    health = false,
    armour = false,
    weapon = false,
    area_name = false,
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
    shownBrightness = 0, -- what is drawn: eased toward brightness every frame, which only changes every tick
    shownAt = 0, -- getTickCount() of the last frame it was eased
    combatUntil = 0, -- getTickCount() until which the watch is red (combatWindowChanged from character)
    hitch = false, -- "hitch" / "unhitch": the trailer line while driving (trailerHitchHintChanged from vehicles)
    chatMode = 0,
    keys = {},
    hidden = false, -- setHidden(true): the dev studio wants clean screenshots
    skills = {}, -- { { name, amount, level, colour }, ... } in learned order (characterSkillsSynced from character)
}

-- the page: the webview (nil until made, and for good when the browser cannot be made), whether the HUD screen is
-- open on it, whether the layer is showing, the JSON of the view sent last, the rects the page reported for its
-- parts (getHudRect), and whether staff spectate another player (as of the last tick)
local page = { web = nil, live = false, shown = false, sent = nil, layout = {}, spectating = false }
-- the area name slip: hidden (the tutorial room, setAreaNameHidden), and the zone it last named (nil: name the next)
local area = { hidden = false, last = nil }
-- staff's spectate: the watched player and their HUD values as the server holds them (setSpectateStats), or false
local spectate = { target = false, stats = false }
-- the lungs: the oxygen level when full (it is not 1000 for everyone: stamina adds to it) and the last one read
local lungs = { full = 1000, last = nil }
-- what the key actions found to outline, drawn every frame until the next tick (crowbar, panel target, E door)
local outlined = {}

local typeCache, vehicleTypeCache = {}, {}
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local outline = loadstring(exports.lib:getModule("outline"), "=lib/outline.lua")()
keyactions.tr = lang.text -- the key-action lines in the player's language

local voiceClient = loadFile("client/voice.lua", "=hud/voice.lua")({
    c = c,
    getState = function()
        return state
    end,
    voiceLogic = voiceLogic,
    tr = lang.text,
})
local dashboard = loadFile("client/dashboard.lua", "=hud/dashboard.lua")({
    canvas = canvas,
    logic = dashboardLogic,
})

-- lang:begin
local METER_LABELS = {
    health = "hud.status.health",
    armour = "hud.status.vest",
    food = "hud.status.food",
    water = "hud.status.water",
    breath = "hud.status.breath",
    protection = "hud.status.protection",
    poison = "hud.status.poison",
}
local TEXTS = {
    gas = "hud.status.breathingGas",
    bleeding = "hud.status.bleeding",
}
-- the page's fixed texts by their dotted keys (web/src/hud/types.ts HUD_TEXTS, same list), sent translated in the view
local HUD_TEXTS = {}
-- lang:end

-- Every other resource's export is called only while that resource runs: an export of a stopped one logs an error
-- (exports: Call to non-running client resource) on every call, five times a second from the tick during an rr.
local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

-- the resources the key-action lines ask (items, vehicles, world, loot, dumpsters; keys.lua and interactions.lua
-- too): with any of them stopped there are no key tags until it is back
local KEY_SOURCES = { "items", "vehicles", "world", "loot", "dumpsters" }
local function keySourcesRunning()
    for _, name in ipairs(KEY_SOURCES) do
        if not running(name) then
            return false
        end
    end
    return true
end

local function itemType(uname)
    if typeCache[uname] == nil then
        if not running("data") then
            return nil -- not cached: asked again once data is back
        end
        typeCache[uname] = exports.data:itemType(uname) or false
    end
    return typeCache[uname] or nil
end

local function vehicleType(uname)
    if not uname then
        return nil
    end
    if vehicleTypeCache[uname] == nil then
        if not running("data") then
            return nil
        end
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

-- the camera follows another player for staff's spectate: the HUD shows that player's state then (buildView)
local function staffSpectating()
    local target = getCameraTarget()
    if target and target ~= localPlayer and getElementType(target) == "player" then
        return running("staff") and exports.staff:isSpectating() == true
    end
    return false
end

-- Shows or puts away the whole HUD as the state says: the page's layer, and GTA's stock components with it (only
-- the crosshair while the HUD shows). Nothing shows until the page is open. Staff spectating keep it: it shows the
-- spectated player's state then (buildView).
local function applyVisibility()
    local want = page.live and state.spawned and not state.dead and not state.hidden
    want = want == true
    if want == page.shown then
        return
    end
    page.shown = want
    if want then
        for component, visible in pairs(STOCK) do
            setPlayerHudComponentVisible(component, visible)
        end
        page.web.show(1, SHOW_MS)
    else
        -- the page's layout is kept: it still gets every update while faded out, and reports again when a part moves
        -- (getHudRect answers false while hidden)
        setPlayerHudComponentVisible("all", false)
        if page.web then
            page.web.show(0, HIDE_MS)
        end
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
        applyVisibility()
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
    end
    applyVisibility()
end)

addEventHandler("characterSkillsSynced", localPlayer, function(list)
    state.skills = type(list) == "table" and list or {}
end)

-- the skills not named after an item type (gainSkill callers: vehicles, items, crafting, world trees, character)
-- lang:begin
local SKILL_NAMES = {
    Construction = "common.category.construction",
    Endurance = "hud.skill.endurance",
    Fishing = "hud.skill.fishing",
    Forestry = "hud.skill.forestry",
    Hotwiring = "hud.skill.hotwiring",
    Lockpicking = "hud.skill.lockpicking",
    Medical = "hud.skill.medical",
    PoisonResistance = "hud.skill.poisonResistance",
    Repair = "hud.skill.repair",
    Strength = "hud.skill.strength",
}
-- lang:end

local function skillName(name)
    local t = lang.itemType(name)
    return t and t.name or lang.text(SKILL_NAMES[name] or name)
end

-- upstream skills.pwn: "+<skill>" for five seconds (the page times the slip); a skill named after an item type shows
-- its name. None for staff on duty, whose stats are frozen.
addEventHandler("skillGained", root, function(name)
    if page.live and running("data") and getElementData(localPlayer, "staff.duty") ~= true then
        page.web.event(SCREEN, "skill", { name = skillName(tostring(name)) })
    end
end)

-- The learned skills (they replace upstream's inventory "Skills" list), translated, each filled to its 0..1 amount;
-- more than MAX_SKILLS show the MAX_SKILLS highest
local function skillRows()
    local list = state.skills
    if #list > MAX_SKILLS then
        local sorted = {}
        for i, r in ipairs(list) do
            sorted[i] = r
        end
        table.sort(sorted, function(a, b)
            return (a.amount or 0) > (b.amount or 0)
        end)
        list = {}
        for i = 1, MAX_SKILLS do
            list[i] = sorted[i]
        end
    end
    local out = {}
    for i, r in ipairs(list) do
        out[i] = { name = skillName(r.name), value = math.floor(bars.fill(tonumber(r.amount) or 0, 1) * 100) / 100 }
    end
    return out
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
    return running("vehicles") and exports.vehicles:attachModeActive() == true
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

-- one meter slip (web/src/hud/types.ts MeterView): value 0..100 in whole numbers (so the view only changes when the
-- slip would), its tone from bars.lua. gas: the protection meter's exposed flag.
local function meter(id, value, gas)
    value = math.max(0, math.min(100, math.floor((tonumber(value) or 0) + 0.5)))
    return { id = id, label = lang.text(METER_LABELS[id]), value = value, tone = bars.tone(id, value, gas) }
end

-- breath, 0..100 of full lungs, or nil while they are full. The full level is learned rather than assumed (GTA's
-- 1000 grows with the stamina stats): it is the level the lungs settle at out of the water.
local function breathValue()
    local level = tonumber(getPedOxygenLevel(localPlayer))
    if not level then
        return nil
    end
    if not isElementInWater(localPlayer) and lungs.last and level <= lungs.last then
        lungs.full = math.max(1, level) -- steady (or falling) on dry land: that is full
    elseif level > lungs.full then
        lungs.full = level
    end
    lungs.last = level
    if level >= lungs.full - 1 then
        return nil
    end
    return level / lungs.full * 100
end

-- health, and armour while a vest is worn (its points, full from 100 up: the exact number stays in the inventory's
-- torso caption), of a player: both are on every client (element health, items' broadcast "items.armourPoints").
-- hp: the health to show instead of the element's (the character's own, from staff's spectate).
local function bodyMeters(player, list, hp)
    list[#list + 1] = meter("health", hp or getElementHealth(player))
    local points = tonumber(getElementData(player, "items.armourPoints"))
    if points then
        list[#list + 1] = meter("armour", math.min(100, points))
    end
    return list
end

-- The rest of the meters, after health and armour, top to bottom, only those that apply: food and water; breath
-- while the lungs are not full; the toxic cloud's protection while a mask is worn or a cloud is in the air (as full
-- as the player is protected: the worn mask and how airtight the place or the vehicle is, together; bad while gas
-- gets in); poison while there is any. The stamps: "Breathing gas" while gas gets in, "Bleeding" while bleeding.
-- v = { food, thirst, breath (nil: full or unknown), protection (0..1, nil: none shown), breathing (0..1),
-- toxic, bleeding }
local function needMeters(list, stamps, v)
    list[#list + 1] = meter("food", tonumber(v.food) or 100)
    list[#list + 1] = meter("water", tonumber(v.thirst) or 100)
    if v.breath then
        list[#list + 1] = meter("breath", v.breath)
    end
    if v.protection then
        local gas = bars.exposed(v.protection, v.breathing)
        list[#list + 1] = meter("protection", (tonumber(v.protection) or 0) * 100, gas)
        if gas then
            stamps[#stamps + 1] = { label = lang.text(TEXTS.gas), tone = "bad" }
        end
    end
    local toxic = tonumber(v.toxic) or 0
    if toxic >= bars.POISON_SHOWN then
        list[#list + 1] = meter("poison", toxic)
    end
    if v.bleeding then
        stamps[#stamps + 1] = { label = lang.text(TEXTS.bleeding), tone = "bad" }
    end
    return list, stamps
end

-- The local player's meters and stamps
local function meters()
    local p = running("toxic") and exports.toxic:protection()
    p = type(p) == "table" and p or nil
    return needMeters(bodyMeters(localPlayer, {}), {}, {
        food = state.stats.food,
        thirst = state.stats.thirst,
        breath = breathValue(),
        protection = p and (tonumber(p.total) or 0),
        breathing = p and p.breathing,
        toxic = state.stats.toxic,
        bleeding = (tonumber(state.stats.bleed) or 0) > 0,
    })
end

-- The spectated player's meters and stamps: with the values staff's spectate sent for them (setSpectateStats) the
-- whole set but breath, which only their own client knows; before those arrive, health and armour
local function spectatedMeters(player)
    local stats = spectate.target == player and spectate.stats or nil
    if not stats then
        return bodyMeters(player, {}), {}
    end
    return needMeters(bodyMeters(player, {}, tonumber(stats.hp)), {}, {
        food = stats.food,
        thirst = stats.thirst,
        protection = tonumber(stats.protection),
        breathing = tonumber(stats.gas),
        toxic = stats.toxic,
        bleeding = stats.bleeding == true,
    })
end

-- what a spectated player has in hand: the type and its rounds from staff's spectate values, else the type alone
-- from items' broadcast "items.held"
local function spectatedHeld(player)
    local stats = spectate.target == player and spectate.stats or nil
    local uname = stats and stats.held or getElementData(player, "items.held")
    if type(uname) ~= "string" or uname == "" then
        return nil
    end
    local out = { uname = uname, name = lang.itemName(uname) }
    local t = itemType(uname)
    local cd = t and t.categoryData
    if stats and stats.held == uname and t and t.category == "weapon" and cd and cd.calibre and not cd.liquid then
        out.ammo = { clip = tonumber(stats.mag) or 0, reserve = tonumber(stats.reserve) or 0 }
    end
    return out
end

-- what is in hand (HeldView): the type, its name, and the rounds for a firearm that takes a calibre (not a sprayer)
local function heldView()
    local held = state.held
    if not held then
        return nil
    end
    local out = { uname = held.uname, name = lang.itemName(held.uname) }
    if held.category == "weapon" and held.calibre and not held.liquid then
        out.ammo = {
            clip = tonumber(held.data and held.data.mag) or 0,
            reserve = tonumber(held.data and held.data.reserve) or 0,
        }
    end
    return out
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
    Hood = "hud.part.hood",
    Trunk = "common.part.trunk",
    Tailgate = "hud.part.tailgate",
    LeftDoor = "hud.part.leftDoor",
    RightDoor = "hud.part.rightDoor",
    RearLeftDoor = "hud.part.rearLeftDoor",
    RearRightDoor = "hud.part.rearRightDoor",
    FrontBumper = "hud.part.frontBumper",
    RearBumper = "hud.part.rearBumper",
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
            return loose and lang.format("hud.part.holdTighten", part) or lang.format("hud.part.holdRemove", part)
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
        return lang.format("hud.action.holdLabel", lang.text(labels[1]))
    end
    return lang.text("hud.bay.holdEngineMenu")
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
        return lang.text("hud.bay.fitBattery")
    end
    if held.uname == "StarterMotor" and starter == 0 then
        return lang.text("hud.bay.fitStarter")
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

local visibleKeyActions = {} -- the lines the last tick found, { key, text } top to bottom

-- export: the key-action lines as text, "F  Pick up" one a line (replay's recorder, staff's spectate panel)
function currentKeyActionText()
    local text = {}
    for i, line in ipairs(visibleKeyActions) do
        text[i] = line.key .. "  " .. line.text
    end
    return table.concat(text, "\n")
end

-- The key-action lines for the player's state and hand, with the interact key's and the engine bay key's own lines
-- on top; what they would work on (a Crowbar's target, the defence a panel is fitted to, the door E opens) goes into
-- `outlined`, drawn every frame until the next tick.
local function buildKeyActions(driver)
    outlined = {}
    if not keySourcesRunning() then
        visibleKeyActions = {}
        return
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
            outlined[#outlined + 1] = obj
            crowbarName, crowbarOpens = lang.itemName(uname), opens == true
        end
    elseif held and (held.uname == "Motor" or held.uname == "Keypad" or held.uname == "AdvancedKeypad") then
        -- the defence F fits it to (keys.lua) is outlined
        local id, obj = exports.items:nearbyPanelTarget()
        if id and obj then
            outlined[#outlined + 1] = obj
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
            { key = interactKey, text = #choices > 1 and lang.text("hud.action.chooseAction") or choices[1].label }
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
                outlined[#outlined + 1] = door.element
            end
        elseif engineCount > 1 then
            text = lang.text("hud.bay.engineActions")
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
    -- the same key and text twice (two sources offering "(Hold) Refuel") is one line: the first stays
    local out, seen = {}, {}
    for _, line in ipairs(lines) do
        local key, text = tostring(line.key), tostring(line.text)
        local id = key .. "\0" .. text
        if not seen[id] then
            seen[id] = true
            out[#out + 1] = { key = key, text = text }
        end
    end
    visibleKeyActions = out
end

-- the page ---------------------------------------------------------------------------------------------------------

-- the page's unit (its root font size over 16 px), from the whole screen: the page only sees its own strip. As the
-- chat's (chat/client/webchat.lua), so the two read alike.
local function unit()
    local w, h = guiGetScreenSize()
    return math.max(0.82, math.min(3, math.min(h / 1080, w / 1700)))
end

-- the strip down the right edge, WIDTH_REM wide and the screen's full height
local function rect(w, h)
    local width = math.min(w, WIDTH_REM * 16 * unit())
    return w - width, 0, width, h
end

-- the zone the player is in, named on a slip when it changes (and once after each spawn): not inside an interior
-- (whose coordinates name some far place), not while the HUD is put away or staff spectate, not in the tutorial room
-- (setAreaNameHidden). Each of those forgets the zone, so it is named again when they end.
local function checkArea(spectating)
    if area.hidden or not page.shown or spectating or getElementInterior(localPlayer) ~= 0 then
        area.last = nil
        return
    end
    local x, y, z = getElementPosition(localPlayer)
    local zone = getZoneName(x, y, z)
    if type(zone) ~= "string" or zone == area.last then
        return
    end
    area.last = zone
    if zone ~= "" and zone ~= "Unknown" then
        page.web.event(SCREEN, "area", { name = zone })
    end
end

-- The whole view (web/src/hud/types.ts HudView), from the same inputs the dx HUD read. Three ways:
--   a player          their own meters and stamps, clock, combat, keys, skills, hand and vehicle;
--   staff on duty     frozen stats, so no meters, stamps, clock or skills; their hand, keys and vehicle stay;
--   staff spectating  the spectated player's state: their meters and stamps (from the values staff's spectate
--                     sends, setSpectateStats; health and armour alone until those arrive), what is in their hand
--                     with its rounds, their combat window, the vehicle they drive and the clock; none of the
--                     spectator's own keys or skills.
local function buildView()
    local spectated = page.spectating and getCameraTarget() or nil
    local vehicle = getPedOccupiedVehicle(spectated or localPlayer)
    local driver = vehicle and getVehicleOccupant(vehicle, 0) == (spectated or localPlayer) or false
    local onDuty = getElementData(localPlayer, "staff.duty") == true
    if state.spawned and not state.dead and not state.hidden and not spectated then
        buildKeyActions(driver)
    else
        visibleKeyActions, outlined = {}, {}
    end
    local meterList, stamps, skills = {}, {}, {}
    local held, combat
    if spectated then
        meterList, stamps = spectatedMeters(spectated)
        held = spectatedHeld(spectated)
        combat = spectate.target == spectated and spectate.stats and spectate.stats.combat == true or nil
    else
        combat = not onDuty and state.combatUntil > getTickCount() or nil
        held = heldView()
        if not onDuty then
            meterList, stamps = meters()
            if not settingDefence() and not skillCornerTaken() then
                skills = skillRows()
            end
        end
    end
    local vehicleName = nil
    if driver then
        local vt = vehicleType(getElementData(vehicle, "vehicles.type"))
        vehicleName = { name = vt and vt.name or getVehicleName(vehicle) }
    end
    local texts = {}
    for _, key in ipairs(HUD_TEXTS) do
        texts[key] = lang.text(key)
    end
    local clock = nil
    if spectated or not onDuty then
        clock = watch.clock(getTime())
    end
    return {
        unit = unit(),
        held = held,
        meters = meterList,
        stamps = stamps,
        clock = clock,
        combat = combat,
        keys = visibleKeyActions,
        voice = voiceClient.view(),
        skills = skills,
        vehicle = vehicleName,
        url = SITE_URL,
        texts = texts,
    }
end

-- Every TICK_MS: the view, opened on the page once it is ready and sent again only when it changed; then whether
-- the HUD shows, and the zone
local function tick()
    local web = page.web
    -- nothing to show, and no other resource asked, before the character is spawned (hud starts before most of
    -- them) or while data, which every name comes from, is restarting
    if not state.spawned or not running("data") then
        page.spectating = false
        visibleKeyActions, outlined = {}, {}
        applyVisibility()
        return
    end
    page.spectating = staffSpectating()
    local view = buildView()
    if not web then
        return
    end
    if not web.isAvailable() then
        page.layout = {} -- a page (re)loading lays its parts out again
    end
    local ok, json = pcall(toJSON, view, true)
    json = ok and json or nil
    if not page.live then
        if web.isAvailable() and web.open(SCREEN, view) then
            page.live, page.sent = true, json
        end
    elseif json ~= page.sent and web.update(SCREEN, view) then
        page.sent = json
    end
    applyVisibility()
    checkArea(page.spectating)
end

-- the page reports where its parts are (CSS pixels from its top left, which are screen pixels: the browser is as
-- large as its rect): { held = { x, y, w, h }, meters = ..., keys = ... }, a part not on screen missing
local LAYOUT_PARTS = { held = true, meters = true, keys = true }

local function readRect(r)
    if type(r) ~= "table" then
        return nil
    end
    local x, y = tonumber(r[1] or r.x), tonumber(r[2] or r.y)
    local w, h = tonumber(r[3] or r.w), tonumber(r[4] or r.h)
    if not (x and y and w and h) or w < 0 or h < 0 or w > 100000 or h > 100000 then
        return nil
    end
    return { x, y, w, h }
end

local function onAction(screen, action, args)
    if screen ~= SCREEN or action ~= "layout" or type(args) ~= "table" then
        return
    end
    local layout = {}
    for part in pairs(LAYOUT_PARTS) do
        layout[part] = readRect(args[part])
    end
    page.layout = layout
end

lang.onChange(function()
    page.sent = nil -- every text again, in the new language
end)

-- drawing ----------------------------------------------------------------------------------------------------------

-- the vehicle the local player drives while its dashboard is due, and its data vehicle type: spawned, alive, the HUD
-- not put away, not spectating; nil otherwise (client/dashboard.lua then hides its page)
local function dashboardVehicle()
    if not state.spawned or state.dead or state.hidden or page.spectating then
        return nil
    end
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle or getVehicleOccupant(vehicle, 0) ~= localPlayer then
        return nil
    end
    local vt = vehicleType(getElementData(vehicle, "vehicles.type"))
    if not vt then
        return nil
    end
    return vehicle, vt
end

-- What stays dx: the low-health darkness, the outlines of what the last tick's key actions would work on and the
-- voice icons above talking players. Staff spectating get only the voice icons (the rest is their own, not the
-- spectated player's). The driver's dashboard is its own page (client/dashboard.lua), stepped here every frame and
-- shown under the same conditions; it does not wait for the HUD strip's page, so a slow or dead strip never costs
-- the driver the dashboard.
addEventHandler("onClientRender", root, function()
    dashboard.update(dashboardVehicle())
    if not state.spawned or state.dead or state.hidden then
        return
    end
    if page.spectating then
        voiceClient.render()
        return
    end
    -- duty staff have frozen stats, so no low-HP darkness
    local now = getTickCount()
    local dt = math.min(100, now - state.shownAt)
    state.shownAt = now
    state.shownBrightness = state.shownBrightness
        + (state.brightness - state.shownBrightness) * (1 - math.exp(-dt / DARK_EASE_MS))
    if math.abs(state.brightness - state.shownBrightness) < 0.5 then
        state.shownBrightness = state.brightness
    end
    if state.shownBrightness >= 1 and getElementData(localPlayer, "staff.duty") ~= true then
        dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, math.floor(state.shownBrightness + 0.5)))
    end
    for _, element in ipairs(outlined) do
        if isElement(element) then
            outline.draw(element)
        end
    end
    voiceClient.render()
end)

-- exports ----------------------------------------------------------------------------------------------------------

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
    applyVisibility()
end

-- export: where the HUD strip is on the screen, x, y, w, h in pixels, or false while it is not showing (the
-- tutorial points at it). part "held", "meters" or "keys": where that part of it is, false when the page has not
-- said (or it is not on screen).
function getHudRect(part)
    if not page.shown then
        return false
    end
    local x, y, w, h = page.web.rect()
    if part == nil then
        return x, y, w, h
    end
    local r = page.layout[part]
    if not r then
        return false
    end
    return x + r[1], y + r[2], r[3], r[4]
end

-- export (staff's spectate): the watched player and their HUD values as the server holds them (staff server
-- duty.lua spectateStats: hp, food, thirst, toxic, bleeding, combat, held, mag, reserve, protection, gas), shown
-- while the camera is on that player; false, false clears them
function setSpectateStats(target, stats)
    if isElement(target) and type(stats) == "table" then
        spectate.target, spectate.stats = target, stats
    else
        spectate.target, spectate.stats = false, false
    end
end

-- a stopped staff takes its values with it; a restarted one sends them again (its client's handStats)
addEventHandler("onClientResourceStop", root, function(res)
    if getResourceName(res) == "staff" then
        spectate.target, spectate.stats = false, false
    end
end)

-- export: no area name slip while true (the tutorial room stands over Las Venturas); kept until changed, for the
-- life of the resource
function setAreaNameHidden(hidden)
    area.hidden = hidden == true
    if area.hidden then
        area.last = nil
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
    local ok, made = pcall(function()
        local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
        return webview.create({ page = PAGE, passive = true, rect = rect, onAction = onAction })
    end)
    page.web = ok and made or nil
    dashboard.start() -- the dashboard's own page, beside the strip
    setTimer(tick, TICK_MS, 0)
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
