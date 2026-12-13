-- The ignition chooser: with a Screwdriver in hand and no key, the engine key offers what the Screwdriver can do
-- (server/ignition.lua asks, the ui kit's list shows it, the answer goes back). And the engine hints: why a start
-- was refused and what to do about it, once per turn of the key (server/main.lua engineCranked decides the reason).
local lang

local function strings()
    if not lang then
        lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    end
    return lang
end

local LIST = "ignitionChoice"
-- lang:begin
local LABELS = {
    wires = "vehicles.ignition.hotwireOption",
    bust = "vehicles.ignition.forceOption",
    start = "common.step.twistWires",
    restore = "vehicles.ignition.restoreOption",
}
-- lang:end

addEventHandler("ignitionChoiceAsked", root, function(options)
    if type(options) ~= "table" then
        return
    end
    local l = strings()
    local rows = {}
    for _, option in ipairs(options) do
        if LABELS[option] then
            rows[#rows + 1] = { id = option, label = l.text(LABELS[option]) }
        end
    end
    if #rows > 0 then
        exports.ui:listOpen(LIST, l.text("Ignition"), rows)
    end
end)

addEventHandler("uiListActionSelected", root, function(listId, rowId)
    if listId ~= LIST then
        return
    end
    exports.ui:listClose()
    triggerServerEvent("ignitionWorkRequested", localPlayer, rowId)
end)

-- The engine hints by reason (engineHintShown): the [%s] are the bound keys, the engine key (Y), the engine bay key
-- (E) or the glovebox key (G); DAMAGED names the repair tool first.
-- lang:begin
local HINTS = {
    NO_KEY = "vehicles.ignition.noKeyBox",
    NO_KEY_NOBOX = "vehicles.ignition.noKeyHold",
    IGN_NEED_SCREWDRIVER = "vehicles.ignition.forcedNeedsScrewdriver",
    IGN_SPARK = "vehicles.ignition.wiresSparked",
    NO_BATTERY = "vehicles.ignition.noBattery",
    BATTERY_LOOSE = "vehicles.ignition.batteryLoose",
    BATTERY_FLAT = "vehicles.ignition.batteryFlat",
    DAMAGED = "vehicles.ignition.engineWrecked",
    NO_FUEL = "vehicles.ignition.tankEmpty",
    STARTER_LOOSE = "vehicles.ignition.starterLoose",
    STARTER_MISSING = "vehicles.ignition.starterMissing",
    STARTER_BAD = "vehicles.ignition.starterDead",
    BONNET_OPEN = "vehicles.ignition.bonnetOpen",
}
-- lang:end

local function boundKey(command, default)
    return string.upper(getKeyBoundToCommand(command) or default)
end

-- the hint's text in the player's language, nil for a reason with none
local function hintText(why, tool, vehicle)
    local l = strings()
    local engineKey, bayKey = boundKey("putaway", "y"), boundKey("enginebay", "e")
    if why == "NO_KEY" then
        if getElementData(vehicle, "vehicles.glovebox") == true then
            return l.format(HINTS.NO_KEY, boundKey("glovebox", "g"), engineKey)
        end
        return l.format(HINTS.NO_KEY_NOBOX, engineKey)
    elseif why == "IGN_NEED_SCREWDRIVER" or why == "IGN_SPARK" then
        return l.format(HINTS[why], engineKey)
    elseif why == "DAMAGED" then
        local toolName = tool and l.itemName(tool)
        return toolName and l.format(HINTS.DAMAGED, toolName, bayKey) or nil
    elseif why == "NO_FUEL" then
        return l.text(HINTS.NO_FUEL)
    elseif HINTS[why] then
        return l.format(HINTS[why], bayKey)
    end
    return nil
end

addEventHandler("engineHintShown", root, function(why, tool)
    local ui = getResourceFromName("ui")
    if not ui or getResourceState(ui) ~= "running" or not isElement(source) then
        return
    end
    local text = hintText(why, tool, source)
    if text then
        -- a refusal reads as one (red); the open bonnet is only a word of advice
        exports.ui:actionTextShow(text, 4000, why ~= "BONNET_OPEN" and "bad" or nil)
    end
end)
