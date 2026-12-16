-- Liquid containers (upstream itemtype/liquid-container.pwn + the DefineLiquidType table in server/init.pwn):
-- a container type lists the liquids it may spawn with and their chances; the item's data holds the amount in
-- litres and the liquid name. Drinking is a 1 s hold per sip: each sip takes 0.2 L and adds the liquid's thirst and
-- food values (negative for petrol and the like; a last sip of less than 0.2 L gives its share). Pure: no MTA calls
-- at file scope. Item data arrives as { amount, liquid } or MTA's wrapped form { { amount, liquid } }; a container
-- with one possible liquid (the Petrol Can) may carry only the amount, as vehicles write it.
local M = {}

-- M.tr(key): a label word in the reader's language; the client sets it to lib lang.text, the server to English
M.tr = function(s)
    return s
end
local function tr(s)
    return M.tr(s)
end

M.SIP_LITRES = 0.2
M.HOLD_MS = 1000
M.EMPTY_BELOW = 0.001 -- upstream: below this the label reads "Empty" and nothing can be drunk

-- name: the key of the name labels show (liquid.<id>), food and thirst per 0.2 L sip. A drink quenches thirst (a
-- 0.5 L Bottle of water gives 30, a 1 L carton of juice 50 and 10 food); milk and juices feed a little, spirits and
-- sea water dry the mouth, and what is no drink keeps upstream's food penalty.
M.LIQUIDS = {
    Water = { name = "liquid.Water", food = 0.0, thirst = 12.0 },
    Milk = { name = "liquid.Milk", food = 4.0, thirst = 8.0 },
    Orange = { name = "liquid.Orange", food = 2.0, thirst = 10.0 },
    Apple = { name = "liquid.Apple", food = 2.0, thirst = 10.0 },
    Whiskey = { name = "liquid.Whiskey", food = 0.1, thirst = -3.0 },
    WineRed = { name = "liquid.WineRed", food = 0.4, thirst = 4.0 },
    WineWhite = { name = "liquid.WineWhite", food = 0.4, thirst = 4.0 },
    Champagne = { name = "liquid.Champagne", food = 0.2, thirst = 4.0 },
    Ethanol = { name = "liquid.Ethanol", food = -44.1, thirst = 0.0 },
    Turpentine = { name = "liquid.Turpentine", food = -101.0, thirst = 0.0 },
    HydroAcid = { name = "liquid.HydroAcid", food = -101.0, thirst = 0.0 },
    CarbonatedWater = { name = "liquid.CarbonatedWater", food = 0.0, thirst = 11.0 },
    Lemon = { name = "liquid.Lemon", food = 1.0, thirst = 8.0 },
    Sugar = { name = "liquid.Sugar", food = 0.8, thirst = 0.0 },
    Petrol = { name = "liquid.Petrol", food = -8.0, thirst = 0.0 },
    Diesel = { name = "liquid.Diesel", food = -8.0, thirst = 0.0 },
    Oil = { name = "liquid.Oil", food = -8.0, thirst = 0.0 },
    BakingSoda = { name = "liquid.BakingSoda", food = 0.1, thirst = 0.0 },
    ProteinPowder = { name = "liquid.ProteinPowder", food = 4.5, thirst = 0.0 },
    IronPowder = { name = "liquid.IronPowder", food = 0.0, thirst = 0.0 },
    IronOxide = { name = "liquid.IronOxide", food = -5.0, thirst = 0.0 },
    CopperOxide = { name = "liquid.CopperOxide", food = -5.0, thirst = 0.0 },
    Magnesium = { name = "liquid.Magnesium", food = 0.0, thirst = 0.0 },
    StrongWhiskey = { name = "liquid.StrongWhiskey", food = -5.0, thirst = 0.0 },
    Fun = { name = "liquid.Fun", food = -7.0, thirst = 0.0 },
    Lemonade = { name = "liquid.Lemonade", food = 2.0, thirst = 10.0 },
    Orangeade = { name = "liquid.Orangeade", food = 2.5, thirst = 10.0 },
    Thermite = { name = "liquid.Thermite", food = -101.0, thirst = 0.0 },
    StrongThermite = { name = "liquid.StrongThermite", food = -101.0, thirst = 0.0 },
    InlandWater = { name = "liquid.InlandWater", food = 0.0, thirst = 4.0 },
    PoolWater = { name = "liquid.PoolWater", food = 0.0, thirst = -10.0 },
    SeaWater = { name = "liquid.SeaWater", food = 0.0, thirst = -40.0 },
}

M.UNTREATED = { SeaWater = true, InlandWater = true, PoolWater = true }

-- The server has already checked immersion. Water surfaces have no salinity flag.
-- Use horizontal bounds first so diving does not change a lake into sea water.
local inland = {
    { -1400, 2004, -448, 2824 }, -- Sherman reservoir
    { -848, -2082, -464, -1864 }, -- backcountry lake
    { -2048, -962, -2004, -758 }, -- mountain lake
    { -2522, -310, -2382, -234 }, -- San Fierro golf course
    { -2778, -522, -2662, -414 }, -- park pond
    { 1928, -1222, 2012, -1178 }, -- Glen Park
    { 1916, -233, 2131, 13 }, -- Fisher's Lagoon
    { -450, 250, 2759, 700 }, -- Red County river
    { -789, 1659, -599, 2004 }, -- below Sherman Dam
    { -1100, -1800, -100, 250 }, -- Flint County waterways
    { -450, 900, 100, 2004 }, -- Bone County river
}

function M.waterSource(x, y, z)
    for _, bounds in ipairs(inland) do
        if x >= bounds[1] and x <= bounds[3] and y >= bounds[2] and y <= bounds[4] then
            return "InlandWater"
        end
    end
    -- Remaining raised water surfaces are pools and ornamental basins.
    return z > 1.9 and "PoolWater" or "SeaWater"
end

function M.isContainer(t)
    return type(t) == "table" and t.category == "liquid"
end

local function unwrap(data)
    if type(data) ~= "table" then
        return {}
    end
    if type(data[1]) == "table" then
        return data[1]
    end
    return data
end

-- The only liquid a container type can hold, when it lists exactly one (nil otherwise).
local function soleLiquid(t)
    local list = t and t.categoryData and t.categoryData.liquids
    if type(list) == "table" and #list == 1 and type(list[1]) == "table" then
        return list[1][1]
    end
    return nil
end

-- amount (litres, 0 when unknown), liquid key (nil when the container is empty or unknown)
function M.decode(t, data)
    local d = unwrap(data)
    local amount = tonumber(d.amount or d[1]) or 0
    local liquid = type(d.liquid) == "string" and d.liquid or (type(d[2]) == "string" and d[2] or soleLiquid(t))
    if amount < M.EMPTY_BELOW or not liquid then
        return 0, nil -- an amount of an unknown liquid is nothing drinkable
    end
    return amount, liquid
end

-- Petrol cans refill at pumps and empty bottles refill in water.
M.REFILLABLE = { GasCan = true, Bottle = true }

-- An empty container that is only rubbish now: a liquid type that can hold something, that nothing refills, with
-- nothing drinkable left. Types with no liquids at all (Ketchup, Mustard) are never empty "after use" and stay.
function M.isLitter(t, data)
    if not M.isContainer(t) or M.REFILLABLE[t.uname] then
        return false
    end
    local list = t.categoryData and t.categoryData.liquids
    if type(list) ~= "table" or #list == 0 then
        return false
    end
    local _, liquid = M.decode(t, data)
    return liquid == nil
end

function M.capacity(t)
    return tonumber(t and t.categoryData and t.categoryData.capacity) or 0
end

-- the key of a liquid's name (pass it through tr), the id itself for an unknown liquid
function M.liquidName(key)
    local l = key and M.LIQUIDS[key]
    return l and l.name or tostring(key or "?")
end

-- OnItemNameRender: "Bottle (Water 0.4/0.50)" or "Bottle (Empty)"
function M.label(t, name, data)
    local amount, liquid = M.decode(t, data)
    if not liquid then
        return name .. " (" .. tr("items.inventory.empty") .. ")"
    end
    return string.format("%s (%s %.1f/%.2f)", name, tr(M.liquidName(liquid)), amount, M.capacity(t))
end

-- One sip: ok, next data, food delta, thirst delta; or false, "EMPTY".
function M.sip(t, data)
    local amount, liquid = M.decode(t, data)
    if not liquid then
        return false, "EMPTY"
    end
    local l = M.LIQUIDS[liquid]
    local drunk = math.min(amount, M.SIP_LITRES)
    local share = drunk / M.SIP_LITRES
    local next_ = { amount = math.max(0, amount - drunk), liquid = liquid }
    return true, next_, (l and l.food or 0) * share, (l and l.thirst or 0) * share
end

-- From FULL up a need counts as met: nothing is eaten or drunk for it.
M.FULL = 99

-- Whether a sip of the container would do the character any good, or is no drink at all (petrol, acid: always
-- allowed). False when it only gives what the character is already full of.
function M.wanted(t, data, food, thirst)
    local _, liquid = M.decode(t, data)
    local l = liquid and M.LIQUIDS[liquid]
    if not l or l.food < 0 or l.thirst < 0 or (l.food <= 0 and l.thirst <= 0) then
        return true
    end
    return (l.thirst > 0 and (tonumber(thirst) or 0) < M.FULL) or (l.food > 0 and (tonumber(food) or 0) < M.FULL)
end

return M
