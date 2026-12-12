-- Applies the server-side changes listed in shared/data.lua on start and undoes
-- them, newest first, on stop.

local applied = {} -- undo records

addEventHandler("onResourceStart", resourceRoot, function()
    local disabled = definitive.loadDisabled()
    local count = 0
    for _, change in ipairs(DEFINITIVE.handling) do
        if not disabled[change.id] then
            definitive.handling.apply(change, applied)
            count = count + 1
        end
    end
    for _, change in ipairs(DEFINITIVE.weapons) do
        if not disabled[change.id] then
            definitive.weapons.apply(change, applied)
            count = count + 1
        end
    end
    definitive.log(("%d server changes, %d values set"):format(count, #applied))
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for i = #applied, 1, -1 do
        local a = applied[i]
        if a.kind == "model" then
            definitive.handling.revert(a)
        else
            definitive.weapons.revert(a)
        end
    end
    applied = {}
end)
