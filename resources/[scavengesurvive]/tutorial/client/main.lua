-- The tutorial's client side: the guide card (a passive web page, web/src/tutorial, built into web/), the yellow arrow
-- over what to touch next, the intro tips (those about the HUD point at it), and the tips for what the inventory
-- shows (items raises the rest on the server). The server decides the step, its hint, the tool and the progress
-- (tutorialStepChanged); what it cannot see (how far the player is, which spare lies where, the lug nut view) is
-- worked out here every TICK_MS, and the card is sent a view only when that view changed.
-- luacheck: globals checklistShown
-- luacheck: read_globals getVehicleWheelStates getVehicleComponentPosition
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()

local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=tutorial/" .. path))()
end
local logic = loadFile("shared/logic/tutorial.lua")
local guide = loadFile("shared/logic/guide.lua")

-- luacheck: push ignore 631
-- lang:begin
local BAG_ON_GROUND = "tutorial.hint.bagOnGround"
local TIP_NEXT = "tutorial.step.next"
-- a tip for the toast the game just showed, when a newcomer is likely to need more than the toast says
local TOAST_TIPS = {
    BONNET_SHUT = "tutorial.hint.bonnetShut",
    NEEDANOTOOL = "tutorial.hint.toolDone",
    -- the same toast once vehicles sends upstream's code under its new key
    ["vehicles.general.needOtherTool"] = "tutorial.hint.toolDone",
    WHEEL_LAY = "tutorial.hint.wheelLay",
    NO_FUEL = "tutorial.hint.noFuel",
}
-- the intro tips, in order, and the part of hud's strip each explains. The chat tips have none: the web chat is
-- loose slips that fade away when nobody talks, so there is no box to point at.
local TIPS = {
    { key = "tutorial.hint.handAmmo", part = "held" },
    { key = "tutorial.hint.bars", part = "meters" },
    { key = "tutorial.hint.keyPrompts", part = "keys" },
    { key = "tutorial.hint.chat" },
    { key = "tutorial.hint.radio" },
    { key = "tutorial.hint.help" },
}
-- lang:end
-- luacheck: pop

local SCREEN = "tutorial"
local TICK_MS = 250 -- how often the hint, the arrow and the view are worked out
local KEYS_MS = 1000 -- how often the player's bindings are read again (MTA tells nobody of a rebind)
local SHOW_MS, HIDE_MS = 90, 110 -- the card's fades (the tokens --motion-show and --motion-hide)
local TIP_KEY = "F2" -- onClientKey's name for the key that steps through the tips
local SPARE = "WheelLighttruck" -- the kit's spares (logic.ITEMS): the Bobcat's own wheel style, inflated
local SPARE_REACH = 2.5 -- vehicles' lugnuts fit a wheel lying within 3 m of the player; the hub stands in for them
local APPROACH_FAR, APPROACH_NEAR = 5, 4 -- metres from the front of the Bobcat: "walk to it" from, until
local NUTS_LEAVE = 1.5 -- metres from where the lug nut view opened: it is gone (it cancels itself at 0.8)
-- vehicle's own getVehicleWheelStates order (front-left, rear-left, front-right, rear-right)
local WHEELS = { "wheel_lf_dummy", "wheel_lb_dummy", "wheel_rf_dummy", "wheel_rb_dummy" }
-- hints with no arrow: nothing to walk to, a stowed tool, the hands to free, the work done from the seat
local NO_ARROW = {
    LOADING = true,
    DONE = true,
    NUTS = true,
    STORED = true,
    PUT_DOWN = true,
    EXIT_REPAIR = true,
    TYRES_ENGINE_OFF = true,
}

local session = {
    active = false,
    done = false,
    invOpen = false,
    lastClose = -10000,
    stage = 0, -- the server's: 0 before its first step, 1..6
    hint = nil,
    tool = nil,
    progress = nil,
    approach = false, -- the player was far from the Bobcat at the last look (APPROACH_FAR/NEAR)
    nuts = nil, -- { count, x, y, z } while the lug nut view is open
    tipIndex = 0, -- the intro tip on the card, 0 none
    tipBox = nil, -- { x, y, w, h } the tip's part of the screen, outlined
    keys = {},
    keysAt = nil,
}
local card = { web = nil, failed = false, opened = false, shown = false, sent = nil }
local arrow = { marker = nil, target = nil }
local timers = { tick = nil, bagTip = nil }
local tipAt = {} -- toast code -> when its tip was last shown

local function say(key)
    exports.ui:tipShow(logic.clean(lang.text(key)), false, logic.TIP_MS)
end

-- Every other resource's export is called only while it runs (a stopped one logs an error on every call).
local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function distance(x, y, z, p)
    return getDistanceBetweenPoints3D(x, y, z, p[1], p[2], p[3])
end

-- keys ---------------------------------------------------------------------------------------------------------------

-- the display name of a command's key, as hud's key tags show it
local function commandKey(command, default)
    return string.upper(getKeyBoundToCommand(command) or default)
end

-- the display name of a control's key: the preferred key when it is bound, else the first bound one (hud's)
local PRETTY = { num_add = "NUM+", num_sub = "NUM-", num_mul = "NUM*", num_div = "NUM/", num_dec = "NUM." }
local function controlKey(control, preferred)
    local bound = getBoundKeys(control) or {}
    local key = bound[preferred] and preferred or next(bound) or preferred
    return PRETTY[key] or (string.upper(key):gsub("^NUM_", "NUM"))
end

-- chat's: MTA binds "chatbox" to T (say) and Y (team say, which putaway answers here)
local function chatKey()
    local bound = getBoundKeys("chatbox") or {}
    bound.y = nil
    return string.upper(bound.t and "t" or next(bound) or "t")
end

-- the key names guide.lua's tokens stand for, from the player's own bindings (hud/client/keys.lua binds the commands)
local function readKeys()
    return {
        F = commandKey("interact", "f"),
        E = commandKey("enginebay", "e"),
        N = commandKey("dropitem", "n"),
        Y = commandKey("putaway", "y"), -- also the engine and the ignition in a vehicle
        TAB = commandKey("inventory", "tab"),
        G = commandKey("glovebox", "g"),
        W = controlKey("accelerate", "w"),
        T = chatKey(),
        ENTER_EXIT = controlKey("enter_exit", "f"),
        MOUSE1 = "MOUSE1", -- the lug nut view and the pickup list take the left button itself
    }
end

-- the HUD ----------------------------------------------------------------------------------------------------------

-- Pixel rectangle {x, y, w, h} hud reports for a part of its strip ("held", "meters", "keys"), or nil when hud is not
-- running, its page is not up or it does not know that part yet.
local function fetchHudRect(part)
    if not running("hud") then
        return nil
    end
    local ok, x, y, w, h = pcall(function()
        return exports.hud:getHudRect(part)
    end)
    if ok and tonumber(x) and tonumber(y) and tonumber(w) and tonumber(h) and tonumber(w) > 0 then
        return { x = x, y = y, w = w, h = h }
    end
    return nil
end

-- what a tip about one part of the strip points at: that part, else the meters; never the whole strip (nil: no box)
local function hudPartRect(part)
    return fetchHudRect(part) or (part ~= "meters" and fetchHudRect("meters")) or nil
end

local function tipRect(index)
    local tip = TIPS[index]
    if not tip or not tip.part then
        return nil
    end
    return hudPartRect(tip.part)
end

-- a tip's text: upstream's line breaks and its ">>" pointer (the outline shows the part) go
local function tipText(index)
    local text = logic.clean(lang.text(TIPS[index].key)):gsub("%s*>>%s*", " "):gsub("%s*\n%s*", " ")
    return guide.bind(text, session.keys)
end

-- the scene ----------------------------------------------------------------------------------------------------------

-- The Bobcat: the nearest vehicle in the tutorial's dimension.
local function bobcat()
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestD
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        if getElementDimension(v) == getElementDimension(localPlayer) then
            local d = getDistanceBetweenPoints3D(px, py, pz, getElementPosition(v))
            if not bestD or d < bestD then
                best, bestD = v, d
            end
        end
    end
    return best
end

local function atComponent(v, name, fx, fy, fz)
    local x, y, z = getVehicleComponentPosition(v, name, "world")
    if x then
        return x, y, z
    end
    local m = getElementMatrix(v)
    return fx * m[1][1] + fy * m[2][1] + fz * m[3][1] + m[4][1],
        fx * m[1][2] + fy * m[2][2] + fz * m[3][2] + m[4][2],
        fx * m[1][3] + fy * m[2][3] + fz * m[3][3] + m[4][3]
end

-- the positions of the items of a type lying in the tutorial's dimension
local function lying(uname)
    local out = {}
    if not running("items") then
        return out
    end
    local dim = getElementDimension(localPlayer)
    for _, obj in pairs(exports.items:worldObjectsOfType(uname) or {}) do
        if isElement(obj) and getElementDimension(obj) == dim then
            out[#out + 1] = { getElementPosition(obj) }
        end
    end
    return out
end

local function nearest(list)
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestD
    for _, p in ipairs(list) do
        local d = distance(px, py, pz, p)
        if not bestD or d < bestD then
            best, bestD = p, d
        end
    end
    return best
end

-- What the server cannot see, around the Bobcat: the front (stage 1), and in stage 3 the flat wheels, the empty hubs,
-- the spares lying about and which empty hub has one within reach.
local function survey(v)
    local scene = {}
    if session.stage <= 2 then
        scene.bonnet = { atComponent(v, "bonnet_dummy", 0, 2.4, 0.6) }
    end
    if session.stage == 3 then
        local states = { getVehicleWheelStates(v) }
        local flats, empty, fit = {}, {}, {}
        scene.spares = lying(SPARE)
        for i, name in ipairs(WHEELS) do
            local state = states[i]
            if state == 1 or state == 2 then
                local x, y, z = getVehicleComponentPosition(v, name, "world")
                if x then
                    local hub = { x, y, z }
                    if state == 1 then
                        flats[#flats + 1] = hub
                    else
                        empty[#empty + 1] = hub
                        for _, s in ipairs(scene.spares) do
                            if distance(x, y, z, s) < SPARE_REACH then
                                fit[#fit + 1] = hub
                                break
                            end
                        end
                    end
                end
            end
        end
        scene.flat, scene.empty, scene.fit = nearest(flats), nearest(empty), nearest(fit)
    end
    return scene
end

-- The hint and tool the card shows: the server's, with what only the client knows filled in. A bare hub is worked
-- on in this order: a spare laid beside it, then the Tyre Wrench to fit it.
local function resolve(scene)
    local s = session
    if s.done then
        return "DONE", nil
    elseif s.stage < 1 or not s.hint then
        return "LOADING", nil
    elseif s.nuts then
        return "NUTS", s.nuts.count
    end
    local hint, tool = s.hint, s.tool
    local spareAtHub = scene.fit ~= nil
    if hint == "BONNET_OPEN" and scene.bonnet and scene.bonnet[1] then
        local px, py, pz = getElementPosition(localPlayer)
        local d = distance(px, py, pz, scene.bonnet)
        s.approach = d > (s.approach and APPROACH_NEAR or APPROACH_FAR)
        if s.approach then
            return "APPROACH", nil
        end
    elseif hint == "TYRES_FIT" and not spareAtHub then
        -- the Wrench in hand and no spare at the hub: fitting would put the flat just taken off back on
        return "SPARE_DROP", "Wrench"
    elseif hint == "TYRES_HUB" then
        if spareAtHub then
            return "TYRES_HUB", "Wrench" -- "the spare is in place, bring the wrench back"
        end
        return "SPARE_PICK", SPARE
    elseif hint == "TYRES_STORED" then
        if spareAtHub then
            return "STORED", "Wrench"
        end
        return "SPARE_PICK", SPARE
    elseif hint == "TYRES_WRONG" then
        return "PUT_DOWN", spareAtHub and "Wrench" or SPARE
    end
    return hint, tool
end

-- Where the arrow goes for a hint, or nothing.
local function targetFor(hint, tool, v, scene)
    if not v or NO_ARROW[hint] or session.tipIndex > 0 then
        return nil
    end
    -- seated: nothing to walk to, except the driver's door from the passenger seat
    if getPedOccupiedVehicle(localPlayer) and hint ~= "START_EXIT_SEAT" then
        return nil
    end
    if hint == "PICK_UP" or hint == "TYRES_HUB" then
        return tool and nearest(lying(tool))
    elseif hint == "SPARE_PICK" then
        return nearest(scene.spares or lying(SPARE))
    elseif hint == "TYRES_PLACE" or hint == "SPARE_DROP" then
        return scene.empty
    elseif hint == "TYRES_FIT" then
        return scene.fit or scene.empty
    elseif hint == "TYRES_REMOVE" then
        return scene.flat
    elseif hint == "FUEL_POUR" then
        if running("vehicles") then
            local x, y, z = exports.vehicles:getVehicleFuelCapPosition(v)
            return x and { x, y, z } or nil
        end
        return nil
    elseif hint == "START_ENTER" or hint == "START_EMPTY" or hint == "START_EXIT_SEAT" then
        return { atComponent(v, "door_lf_dummy", -1.2, 0.4, 0.4) }
    elseif session.stage <= 2 then
        return scene.bonnet -- APPROACH, BONNET_OPEN, BONNET_EMPTY, ENGINE_FIX
    end
    return nil
end

local function hideArrow()
    if isElement(arrow.marker) then
        destroyElement(arrow.marker)
    end
    arrow.marker, arrow.target = nil, nil
end

local function placeArrow(target)
    if not target or not target[1] then
        return hideArrow()
    end
    arrow.target = target
    if not isElement(arrow.marker) then
        arrow.marker = createMarker(target[1], target[2], target[3] + 1.2, "arrow", 0.9, 255, 230, 60, 220)
    end
    setElementDimension(arrow.marker, getElementDimension(localPlayer))
end

-- the card ----------------------------------------------------------------------------------------------------------

-- the page's unit (its root font size over 16 px), as the chat's and hud's (web/src/preview/frame.ts unitFor)
local function unit()
    local sw, sh = guiGetScreenSize()
    return math.max(0.82, math.min(3, math.min(sh / 1080, sw / 1700)))
end

-- the card's place, as web/src/tutorial/Preview.svelte puts it: the lower left, kept within 2.2:1 of the middle. The
-- chat owns the upper left and the driver's dashboard the bottom fifth, so the layer ends at 80% of the height and
-- the card stands on its bottom edge.
local function rect(sw, sh)
    local px = 16 * math.max(0.82, math.min(3, math.min(sh / 1080, sw / 1700)))
    local h = math.floor(31 * px)
    return math.max(0, (sw - 2.2 * sh) / 2), math.max(0, math.floor(0.8 * sh - h)), math.floor(29 * px), h
end

-- web/src/tutorial/types.ts TutorialView
local function buildView(hint, tool)
    local s = session
    local view = guide.build(lang, hint, tool, s.keys)
    view.unit = unit()
    view.hint = hint
    view.stage = s.done and 7 or s.stage
    if hint ~= "NUTS" and type(tool) == "string" then
        view.tool, view.toolName = tool, lang.itemName(tool)
    end
    if not s.done then
        view.progress = s.progress
    end
    view.tipIndex, view.tipCount = s.tipIndex, #TIPS
    view.tipKey, view.tipNext = TIP_KEY, lang.text(TIP_NEXT)
    if s.tipIndex > 0 then
        view.tip = tipText(s.tipIndex)
    end
    return view
end

local function send(view)
    local web = card.web
    if not web then
        return
    end
    local ok, json = pcall(toJSON, view, true)
    if not ok or json == card.sent then
        return
    end
    if card.opened then
        if web.update(SCREEN, view) then
            card.sent = json
        end
    elseif web.open(SCREEN, view) then
        card.opened, card.sent = true, json
    end
end

-- the card shows while the tutorial runs, its page is up and the inventory is shut
local function applyVisibility()
    local web = card.web
    -- away while the chat is typed into: its open scrollback and command list reach down over the card
    local want = session.active and not session.invOpen and not typing.active()
    want = want and web ~= nil and card.opened and web.isAvailable()
    want = want == true
    if want == card.shown then
        return
    end
    card.shown = want
    web.show(want and 1 or 0, want and SHOW_MS or HIDE_MS)
end

-- made on the first tutorialStarted only: players who never enter the tutorial get no browser
local function ensureCard()
    if card.web or card.failed then
        return
    end
    local ok, made = pcall(function()
        local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
        return webview.create({ page = "web/index.html", passive = true, rect = rect })
    end)
    card.web = ok and made or nil
    card.failed = card.web == nil
end

-- Every TICK_MS while the tutorial runs, and at once on every change: what to show, where the arrow goes, the view.
local function tick()
    local s = session
    if not s.active then
        return
    end
    local now = getTickCount()
    if not s.keysAt or now - s.keysAt >= KEYS_MS then
        s.keys, s.keysAt = readKeys(), now
    end
    if s.nuts then
        local x, y, z = getElementPosition(localPlayer)
        if distance(x, y, z, { s.nuts.x, s.nuts.y, s.nuts.z }) > NUTS_LEAVE then
            s.nuts = nil -- the view closed without vehicleHoldStopped reaching us
        end
    end
    local v = not s.done and s.stage >= 1 and bobcat() or nil
    local scene = v and survey(v) or {}
    local hint, tool = resolve(scene)
    placeArrow(targetFor(hint, tool, v, scene))
    s.tipBox = s.tipIndex > 0 and tipRect(s.tipIndex) or nil
    send(buildView(hint, tool))
    applyVisibility()
end

-- export: the card is on screen
function checklistShown()
    return card.shown == true
end

-- The marker bobs, and the part a tip explains pulses; nothing else is drawn per frame.
addEventHandler("onClientRender", root, function()
    if arrow.marker and arrow.target then
        local t = arrow.target
        setElementPosition(arrow.marker, t[1], t[2], t[3] + 1.2 + 0.15 * math.sin(getTickCount() / 250))
    end
    local r = session.tipBox
    if not r or not card.shown then
        return
    end
    local _, sh = guiGetScreenSize()
    local alpha = 155 + 100 * math.abs(math.sin(getTickCount() / 300))
    local colour = tocolor(0xE8, 0xE8, 0x90, alpha)
    local thick = math.max(3, sh / 480 * 2) -- the HUD canvas's units, as the old intro drew it
    local pad = sh / 480 * 3
    local x1, y1, x2, y2 = r.x - pad, r.y - pad, r.x + r.w + pad, r.y + r.h + pad
    dxDrawLine(x1, y1, x2, y1, colour, thick, true)
    dxDrawLine(x2, y1, x2, y2, colour, thick, true)
    dxDrawLine(x2, y2, x1, y2, colour, thick, true)
    dxDrawLine(x1, y2, x1, y1, colour, thick, true)
end)

-- F2 steps through the intro tips at the player's pace; after the last the card shows the job again, and a press
-- then starts them over
addEventHandler("onClientKey", root, function(key, press)
    if key ~= TIP_KEY or not press or not session.active or not card.shown then
        return
    end
    if typing.active() or isConsoleActive() or isMainMenuActive() or isMTAWindowActive() or isCursorShowing() then
        return
    end
    session.tipIndex = (session.tipIndex + 1) % (#TIPS + 1)
    tick()
end)

lang.onChange(function()
    card.sent = nil
    tick()
end)

-- The camera behind the newcomer, looking at the Bobcat: the first thing they see is the truck. A frame later, so the
-- server's setCameraTarget has landed (the point form needs the camera already on the local player).
local function faceBobcat()
    setTimer(function()
        local v = logic.VEHICLE
        setCameraTarget(localPlayer)
        setCameraTarget(v.x, v.y, v.z)
    end, 50, 1)
end

local function killTimers()
    for name, timer in pairs(timers) do
        if isTimer(timer) then
            killTimer(timer)
        end
        timers[name] = nil
    end
end

-- in the room (again, after a client restart): the card says the Bobcat is being got ready until the first step,
-- and opens on the first intro tip
addEventHandler("tutorialStarted", root, function()
    local s = session
    if not s.active then
        s.active, s.done, s.invOpen = true, false, false
        s.stage, s.hint, s.tool, s.progress, s.nuts, s.approach = 0, nil, nil, nil, nil, false
        s.tipIndex, s.keysAt = 1, nil
    end
    faceBobcat()
    ensureCard()
    if not isTimer(timers.tick) then
        timers.tick = setTimer(tick, TICK_MS, 0)
    end
    tick()
end)

-- respawned in the room after a death
addEventHandler("onClientPlayerSpawn", localPlayer, function()
    if session.active then
        faceBobcat()
    end
end)

addEventHandler("tutorialStepChanged", root, function(newStep, newHint, newTool, newProgress)
    local s = session
    if not s.active or s.done then
        return
    end
    s.stage, s.hint, s.tool = tonumber(newStep) or 0, newHint, newTool
    s.progress = tonumber(newProgress)
    s.nuts = nil -- a wheel came off or went on (or the job changed): the lug nut view is over
    tick()
end)

addEventHandler("tutorialCompleted", root, function()
    session.done, session.nuts = true, nil
    tick()
end)

addEventHandler("tutorialEnded", root, function()
    local s = session
    s.active, s.done, s.invOpen = false, false, false
    s.stage, s.hint, s.tool, s.progress, s.nuts = 0, nil, nil, nil, nil
    s.tipIndex, s.tipBox = 0, nil
    killTimers()
    hideArrow()
    if card.web then
        card.web.close(SCREEN, true)
        card.web.show(0)
    end
    card.opened, card.shown, card.sent = false, false, nil
    exports.ui:listClose()
    exports.ui:tipHide()
end)

-- the lug nut view opens (vehicles): how it is worked, until it closes
addEventHandler("lugnutsStarted", root, function(count)
    if session.active and not session.done then
        local x, y, z = getElementPosition(localPlayer)
        session.nuts = { count = tonumber(count) or 6, x = x, y = y, z = z }
        tick()
    end
end)

-- vehicles: the hold action ended (the nuts all turned, or cancelled)
addEventHandler("vehicleHoldStopped", localPlayer, function()
    if session.nuts then
        session.nuts = nil
        tick()
    end
end)

-- a refusal or a result the newcomer may not understand: say what to do about it
addEventHandler("toastShown", localPlayer, function(code)
    code = type(code) == "string" and code:match("^[^:]+") or code
    local text = session.active and not session.done and TOAST_TIPS[code]
    local now = getTickCount()
    if text and now - (tipAt[code] or -10000) > 8000 then
        tipAt[code] = now
        exports.ui:tipShow(lang.text(text), false, logic.TIP_MS)
    end
end)

local function setInventoryOpen(open)
    session.invOpen = open
    if not open then
        session.lastClose = getTickCount()
    end
    applyVisibility()
end

-- the card steps aside while a dialog is open (upstream hid it for the inventory and containers); a refresh the
-- server pushes after Equip or Use, right after the dialog closed, is not an opening
addEventHandler("inventoryOpened", localPlayer, function(p)
    local s = session
    if not s.active or s.invOpen or p.refresh or getTickCount() - s.lastClose < 2000 then
        return
    end
    setInventoryOpen(true)
    if not p.trunk then
        say("tutorial.hint.introPockets")
    elseif p.carryable then
        exports.ui:tipShow(lang.text(BAG_ON_GROUND), false, logic.TIP_MS)
    end
end)

addEventHandler("uiListClosed", root, function(listId)
    if listId == "inventory" then
        setInventoryOpen(false)
    end
end)

-- The web inventory (items) shows the pockets and the bag side by side, and offers an item's actions on a right
-- click the page keeps to itself: the bag's tip follows the pockets' one when a bag is worn (the list had it on the
-- bag tab), and the actions' tip comes with the first action chosen (the list had it when the actions opened).
local BAG_TIP_AFTER_MS = 6000 -- the pockets' tip read first

addEventHandler("webInventoryOpened", localPlayer, function(hasBag)
    if isTimer(timers.bagTip) then
        killTimer(timers.bagTip)
    end
    timers.bagTip = nil
    if not session.active then
        return
    end
    setInventoryOpen(true)
    if not hasBag then
        return
    end
    timers.bagTip = setTimer(function()
        timers.bagTip = nil
        if session.active and session.invOpen then
            say("tutorial.hint.introBag")
        end
    end, BAG_TIP_AFTER_MS, 1)
end)

addEventHandler("webInventoryClosed", localPlayer, function()
    if isTimer(timers.bagTip) then
        killTimer(timers.bagTip)
    end
    timers.bagTip = nil
    setInventoryOpen(false)
end)

addEventHandler("webInventoryItemActed", localPlayer, function()
    if session.active then
        say("tutorial.hint.itemOptions")
    end
end)

addEventHandler("uiListActionSelected", root, function(listId, rowId, actionId)
    if session.active and listId == "inventory" and actionId == "select" and rowId == "nav:bag" then
        say("tutorial.hint.introBag")
    end
end)

addEventHandler("uiListActionsOpened", root, function(listId)
    if session.active and listId == "inventory" then
        say("tutorial.hint.itemOptions")
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("tutorialStateRequested", localPlayer)
end)
