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
    wires = "Pry the cover off and trace the wires (hotwire)",
    bust = "Force the ignition barrel (it never takes a key again)",
    start = "Twist the wires to start",
    restore = "Put the wiring back (a key works again)",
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
    NO_KEY = "No key: look in the glovebox ([%s]), or hold [%s] with a Lock Pick Kit or a Screwdriver in hand",
    NO_KEY_NOBOX = "No key: hold [%s] with a Lock Pick Kit or a Screwdriver in hand",
    IGN_NEED_SCREWDRIVER = "The ignition has been forced: hold [%s] with a Screwdriver in hand to start it",
    IGN_SPARK = "The wires only sparked: hold [%s] to twist them again",
    NO_BATTERY = "No battery: fit a Car Battery in the engine bay ([%s]) and tighten it with a Ratchet",
    BATTERY_LOOSE = "The battery is loose: tighten it with a Ratchet in the engine bay ([%s])",
    BATTERY_FLAT = "The battery is flat: unbolt it with a Ratchet in the engine bay ([%s]) and fit a charged one",
    DAMAGED = "The engine is wrecked: repair it with a %s in the engine bay ([%s])",
    NO_FUEL = "The tank is empty: refuel it from a Petrol Can",
    STARTER_LOOSE = "The starter motor is loose: tighten it with a Ratchet in the engine bay ([%s])",
    STARTER_MISSING = "No starter motor: fit a Starter Motor in the engine bay ([%s]) and tighten it with a Ratchet",
    STARTER_BAD = "The starter motor is dead: unbolt it with a Ratchet in the engine bay ([%s]) and fit a new one",
    BONNET_OPEN = "The bonnet is open and hides the road: close it from the front of the vehicle ([%s])",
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
