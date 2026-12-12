-- The *disabled setting: change IDs to leave out. Settings are server-only, so the
-- client asks for the list once its scripts have loaded (element data set in
-- onResourceStart may not have reached it yet).

local disabled = {}

function definitive.loadDisabled()
    disabled = {}
    for id in tostring(get("disabled") or ""):gmatch("[^,%s]+") do
        disabled[id:lower()] = true
    end
    return disabled
end

addEvent("definitive:requestDisabled", true)
addEventHandler("definitive:requestDisabled", resourceRoot, function()
    if not client then
        return
    end
    local list = {}
    for id in pairs(disabled) do
        list[#list + 1] = id
    end
    triggerClientEvent(client, "definitive:disabled", resourceRoot, list)
end)
