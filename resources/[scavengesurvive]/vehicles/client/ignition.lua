-- The ignition chooser: with a Screwdriver in hand and no key, the engine key offers what the Screwdriver can do
-- (server/ignition.lua asks, the ui kit's list shows it, the answer goes back).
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
