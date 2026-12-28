-- Demo labels, server part (docs/dev-demo-labels.md): run with `lua <this file>`. Reads the pots every 3 s and sends
-- them to every player in potDemoViewers.
local HOST = "HostName" -- the player who sees the labels
local IDS = { 1, 2, 3 } -- item ids of the pots, in the order of their numbers
local LIST = table.concat(IDS, ",")
if potDemo then killTimer(potDemo.timer) destroyElement(potDemo.db.conn) potDemo = nil end
local player = getPlayerFromName(HOST)
potDemoViewers = { [player] = true }
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
if not db.connect("potdemo") then return "no db" end
local KINDS = { {"Tomato",4},{"Apple",5},{"Apple",5},{"Banana",6},{"Lemon",5},{"Orange",5} }
local function tick()
    if not isElement(player) then
        killTimer(potDemo.timer) destroyElement(db.conn) potDemo = nil
        return
    end
    db.query("SELECT id, data, x, y, z FROM items WHERE id IN (" .. LIST .. ") AND x IS NOT NULL ORDER BY FIELD(id," .. LIST .. ")", {}, function(rows)
        if not rows or not isElement(player) then return end
        local out = {}
        for i, r in ipairs(rows) do
            local d = r.data and fromJSON(r.data) or {}
            if type(d[1]) == "table" then d = d[1] end
            local p = d.pot or {}
            local kind = tonumber(p.kind) or 0
            local k = KINDS[kind] or { "Unknown", 0 }
            out[i] = { x = r.x, y = r.y, z = r.z, active = tonumber(p.active) == 1, name = k[1], grows = k[2], water = tonumber(p.water) or 0, growth = tonumber(p.growth) or 0 }
        end
        local since = getRealTime().timestamp - getResourceLastStartTime(getResourceFromName("items"))
        for v in pairs(potDemoViewers) do if isElement(v) then triggerClientEvent(v, "potDemoSynced", v, out, 600 - since % 600) end end
    end)
end
potDemo = { db = db, timer = setTimer(tick, 3000, 0) }
for _, id in ipairs(IDS) do exports.items:resendWorldItem(id) end
return "pot demo sync on"
