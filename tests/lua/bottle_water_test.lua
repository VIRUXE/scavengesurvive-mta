-- Run from the repository root with Lua 5.1.
local dir = "resources/[scavengesurvive]/items/"
local liquids = dofile(dir .. "shared/logic/liquids.lua")
local machines = dofile(dir .. "shared/logic/machines.lua")
local bottle = { uname = "Bottle", category = "liquid", categoryData = { capacity = 0.5, liquids = { { "Water" } } } }
local held = { id = 42, uname = "Bottle", data = {} }
local wet, x, y, z, message
function addEventHandler() end
function getPedOccupiedVehicle()
    return false
end
function isElementInWater()
    return wet
end
function getElementPosition()
    return x, y, z
end
exports = { character = {
    isKnockedOut = function()
        return false
    end,
} }
local function itemType()
    return bottle
end
local drinking = dofile(dir .. "server/drinking.lua")({
    state = { held = { player = held } },
    liquids = liquids,
    type = itemType,
    toast = function(_, code)
        message = code
    end,
    writeHeldData = function(_, id, data)
        assert(id == held.id)
        held.data = data
    end,
})
assert(not liquids.isLitter(bottle, {}))
drinking.start("player", held)
assert(message == "LIQUID_EMPTY" and not held.data.liquid)
wet = true
for _, case in ipairs({
    { 500, -2900, 0, "SeaWater", -40 },
    { 1094, -671, 111, "PoolWater", -10 },
    { -965, 2438, 38, "InlandWater", 4 },
    { 1990, -120, 0, "InlandWater", 4 },
    { 400, 500, 0, "InlandWater", 4 },
    { 1970, -1200, 17, "InlandWater", 4 },
}) do
    x, y, z = case[1], case[2], case[3]
    held.data = { { amount = 0, liquid = "Water" } }
    drinking.start("player", held)
    assert(held.data.liquid == case[4] and held.data.amount == 0.5)
    assert(message == "BOTTLE_FILLED_" .. case[4])
    local ok, partial, _, thirst = liquids.sip(bottle, held.data)
    assert(ok and thirst == case[5])
    assert(machines.accepts("water", bottle, partial, liquids))
    local _, out = machines.finish("water", { fuel = 10 }, { { uname = "Bottle", data = partial } }, liquids, itemType)
    assert(out[1].data.liquid == "Water" and out[1].data.amount == partial.amount)
    assert(not machines.accepts("water", bottle, out[1].data, liquids))
end
held.uname, held.data = "Can", {}
drinking.start("player", held)
assert(message == "LIQUID_EMPTY" and not held.data.liquid)
print("Bottle refill and purification passed")
