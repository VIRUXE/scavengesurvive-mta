local diff = {}

-- sent: {[id]=true} for the ids the client draws, or "stale" for one it draws from an older row (world.lua
-- resendEverywhere): a stale id is sent again while it is visible and removed like any other once it is not.
-- rows: current visible rows from the DB
function diff.compute(sent, rows)
    local add, remove, newSent = {}, {}, {}
    for _, row in ipairs(rows) do
        newSent[row.id] = true
        if sent[row.id] ~= true then
            add[#add + 1] = row
        end
    end
    for id in pairs(sent) do
        if not newSent[id] then
            remove[#remove + 1] = id
        end
    end
    table.sort(remove)
    return add, remove, newSent
end

return diff
