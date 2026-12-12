-- Asks the server for the *disabled list, applies the client-side changes listed
-- in shared/data.lua, and undoes them on stop.

local started = false

addEvent("definitive:disabled", true)
addEventHandler("definitive:disabled", resourceRoot, function(list)
    if started then
        return
    end
    started = true
    local disabled = {}
    for _, id in ipairs(type(list) == "table" and list or {}) do
        disabled[tostring(id)] = true
    end
    definitive.objects.apply(disabled)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("definitive:requestDisabled", resourceRoot)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    definitive.objects.revert()
    started = false
end)
