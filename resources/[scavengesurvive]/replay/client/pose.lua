-- luacheck: read_globals isPedInVehicle isElementInWater getPedMoveState getPedAnimation getPedTargetEnd
-- luacheck: read_globals getBoundKeys getKeyBoundToCommand isMainMenuActive isMTAWindowActive
-- luacheck: read_globals getResourceExportedFunctions
-- Recorder, client half: the server cannot read a player's walk/run state, animation or aim point, so each client
-- reports them (only when they change, at most 5 a second) for server/recorder.lua to write into the flight record.
-- The same report says what the player pressed (shared/logic/keys.lua's actions: held now, or tapped since the last
-- report), the HUD's key-action lines (hud) and the text of the window they have open (ui's list or dialog, or the
-- word Keypad: never what is typed into it). Nothing is recorded while the chat, console or a dialog takes the keys.
-- Cosmetic metadata for the replay; the server clamps it and nothing in the game reads it back.
local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local keys
do
    local f = fileOpen("shared/logic/keys.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    keys = assert(loadstring(src, "=replay/shared/logic/keys.lua"))()
end

local TICK_MS = 200
local KEYMAP_MS = 5000 -- binds can change in MTA's settings: the key -> action map is rebuilt this often
local AIM_MIN_MOVE = 0.3 -- metres the aim point has to move to be worth a report
local STATES = {
    stand = "stand",
    walk = "walk",
    powerwalk = "walk",
    jog = "run",
    sprint = "sprint",
    crouch = "crouch",
    crawl = "crouch",
    jump = "jump",
    fall = "fall",
    climb = "climb",
}

local last = { mv = nil, an = nil, ax = nil, ay = nil, az = nil, aiming = false, k = 0, kt = "", vt = "" }

-- ---------------------------------------------------------------- keys
local keyActions = {} -- key name -> { action index, ... }
local keymapAt = 0
local tapped = {} -- action index -> true, pressed since the last report

local function addKey(key, i)
    key = string.lower(tostring(key))
    local list = keyActions[key] or {}
    keyActions[key] = list
    list[#list + 1] = i
end

local function buildKeymap()
    keyActions = {}
    for i, a in ipairs(keys.ACTIONS) do
        if a.control then
            for key in pairs(getBoundKeys(a.name) or {}) do
                addKey(key, i)
            end
        else
            local key = getKeyBoundToCommand(a.name) or a.key
            if key then
                addKey(key, i)
            end
        end
    end
    keymapAt = getTickCount()
end

local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

-- whether a running resource exports fn: an older copy of ui or building (before dialogViewText / keypadIsOpen)
-- must not be called five times a second for a function it lacks. Re-read every KEYMAP_MS.
local exportCache, exportCacheAt = {}, 0
local function hasExport(name, fn)
    if getTickCount() - exportCacheAt >= KEYMAP_MS then
        exportCache, exportCacheAt = {}, getTickCount()
    end
    local key = name .. ":" .. fn
    if exportCache[key] == nil then
        local found = false
        local res = getResourceFromName(name)
        if res and getResourceState(res) == "running" then
            for _, f in ipairs(getResourceExportedFunctions(res) or {}) do
                if f == fn then
                    found = true
                    break
                end
            end
        end
        exportCache[key] = found
    end
    -- the cache outlives a restart of that resource: it must be running now, not only when it was read
    return exportCache[key] and running(name)
end

-- the keys go to something else than the game: typing in the chat, a dialog's text box or the keypad
local function keysElsewhere()
    return typing.active()
        or isConsoleActive()
        or isMainMenuActive()
        or isMTAWindowActive()
        or (running("ui") and exports.ui:dialogIsOpen() == true)
        or (hasExport("building", "keypadIsOpen") and exports.building:keypadIsOpen() == true)
end

addEventHandler("onClientKey", root, function(key, press)
    if not press or keysElsewhere() then
        return
    end
    for _, i in ipairs(keyActions[string.lower(key)] or {}) do
        tapped[i] = true
    end
end)

local function keyMask()
    if getTickCount() - keymapAt >= KEYMAP_MS then
        buildKeymap()
    end
    local set = tapped
    tapped = {}
    if keysElsewhere() then
        return 0
    end
    for key, list in pairs(keyActions) do
        if getKeyState(key) then
            for _, i in ipairs(list) do
                set[i] = true
            end
        end
    end
    return keys.maskOf(set)
end

-- the window the player has open, as text: an item list, a dialog, or the keypad (its name only)
local function viewText()
    if running("ui") then
        local list = exports.ui:inventoryViewText(true)
        if type(list) == "string" and list ~= "" then
            return list
        end
        local dialog = hasExport("ui", "dialogViewText") and exports.ui:dialogViewText()
        if type(dialog) == "string" and dialog ~= "" then
            return dialog
        end
    end
    if hasExport("building", "keypadIsOpen") and exports.building:keypadIsOpen() == true then
        return lang.itemName("Keypad")
    end
    return ""
end

local function keyText()
    if not running("hud") then
        return ""
    end
    local text = exports.hud:currentKeyActionText()
    return type(text) == "string" and text or ""
end

local function currentMove()
    if isPedInVehicle(localPlayer) then
        return "vehicle"
    end
    if isElementInWater(localPlayer) then
        return "swim"
    end
    return STATES[getPedMoveState(localPlayer) or "stand"] or "stand"
end

local function tick()
    if not isElement(localPlayer) or isPedDead(localPlayer) then
        return
    end
    local mv = currentMove()
    local block, name = getPedAnimation(localPlayer)
    local an = block and name and (block .. "|" .. name) or nil
    local ax, ay, az
    if getPedControlState(localPlayer, "aim_weapon") and (getPedWeapon(localPlayer) or 0) > 0 then
        ax, ay, az = getPedTargetEnd(localPlayer)
    end
    local aimMoved = false
    if ax then
        aimMoved = not last.ax
            or (ax - last.ax) ^ 2 + (ay - last.ay) ^ 2 + (az - last.az) ^ 2 >= AIM_MIN_MOVE * AIM_MIN_MOVE
    elseif last.aiming then
        aimMoved = true
    end
    local k, kt, vt = keyMask(), keyText(), viewText()
    if mv ~= last.mv or an ~= last.an or aimMoved or k ~= last.k or kt ~= last.kt or vt ~= last.vt then
        last.mv, last.an, last.aiming = mv, an, ax ~= nil
        last.k, last.kt, last.vt = k, kt, vt
        if ax then
            last.ax, last.ay, last.az = ax, ay, az
        else
            last.ax, last.ay, last.az = nil, nil, nil
        end
        triggerServerEvent("replayPoseReported", localPlayer, mv, an, ax or false, ay or false, az or false, k, kt, vt)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(tick, TICK_MS, 0)
end)
