-- Gardening (upstream core/item/plantpot.pwn and seedbag.pwn, #142): what a bag of Seeds holds, how a Plant Pot
-- takes seeds, water and the knife, how the plant grows step by step and what the pot shows meanwhile.
-- Pure rules; the client draws the plant. What changes a pot's row (seeds, water, the growth step, the harvest) is
-- applied to it by the procedures pot_add, pot_grow and pot_harvest in sql/schema.sql.
local M = {}

-- M.tr(key): a label word in the reader's language; the client sets it to lib lang.text, the server to English
M.tr = function(s)
    return s
end
local function tr(s)
    return M.tr(s)
end

-- upstream DefineSeedType in init.pwn's order (the bag's kind is 1-based here): the crop item, the growth steps,
-- the grown plant's model and how far above the pot it stands; name is the key of the kind's name (seed.<kind>).
-- "Unknown" kinds grow a bush and no crop.
M.SEEDS = {
    { name = "seed.tomato", crop = "Tomato", grows = 4, model = 631, offset = 0.90649 },
    { name = "seed.apple", crop = "RedApple", grows = 5, model = 802, offset = 0.72044 },
    { name = "seed.apple", crop = "GrnApple", grows = 5, model = 802, offset = 0.72044 },
    { name = "seed.banana", crop = "Banana", grows = 6, model = 804, offset = 1.31168 },
    { name = "seed.lemon", crop = "Lemon", grows = 5, model = 810, offset = 0.72044 },
    { name = "seed.orange", crop = "Orange", grows = 5, model = 810, offset = 0.72044 },
    { name = "seed.unknown", grows = 0, model = 692, offset = 0.31308 },
    { name = "seed.unknown", grows = 0, model = 728, offset = 0.34546 },
    { name = "seed.unknown", grows = 0, model = 801, offset = 0.2129 },
    { name = "seed.unknown", grows = 0, model = 857, offset = 0.50507 },
    { name = "seed.unknown", grows = 0, model = 861, offset = -0.12961 },
    { name = "seed.unknown", grows = 0, model = 863, offset = 0.33455 },
    { name = "seed.unknown", grows = 0, model = 2194, offset = 0.25344 },
    { name = "seed.unknown", grows = 0, model = 2238, offset = 0.58121 },
}
M.SPROUT_MODEL, M.SPROUT_RISE = 2194, 0.1966 -- the sprout climbs this far over the growth
M.MAX_SEEDS = 4 -- a looted bag holds random(5) = 0..4 seeds
M.POUR_LITRES = 0.1 -- one pour from a bottle; 1 water per 0.1 L
-- One growth step (upstream: one per server start). Its rule is the procedure pot_grow in sql/schema.sql: watered,
-- the plant drinks 1 and grows 1; dry, it shrinks 1 and dies at 0.
M.GROW_MS = 600000
M.POT, M.BAG = "PlantPot", "SeedBag"

local function unwrap(data)
    if type(data) ~= "table" then
        return {}
    end
    if type(data[1]) == "table" then
        return data[1]
    end
    return data
end

-- the same small generator the clothes use: a bag's seeds follow from its id until they are written. Its first
-- draws from a small seed are small too, so a few are thrown away first.
function M.seeded(seed)
    local s = (math.floor(tonumber(seed) or 0) % 2147483646) + 1
    local function rand()
        s = (16807 * s) % 2147483647
        return (s - 1) / 2147483646
    end
    local function randInt(n)
        return math.min(n, math.floor(rand() * n) + 1)
    end
    for _ = 1, 4 do
        rand()
    end
    return rand, randInt
end

-- { amount, kind } of a Seeds bag: its stored data.seeds, else rolled from its id (0..4 seeds of any kind)
function M.seedsFor(itemId, data)
    local stored = unwrap(data).seeds
    if type(stored) == "table" then
        return { amount = tonumber(stored.amount) or 0, kind = tonumber(stored.kind) or 1 }
    end
    local _, randInt = M.seeded(itemId)
    return { amount = randInt(M.MAX_SEEDS + 1) - 1, kind = randInt(#M.SEEDS) }
end

-- OnItemNameRender: "Seeds (3, Tomato)" or "Seeds (Empty)"
function M.seedLabel(name, seeds)
    local kind = seeds and M.SEEDS[seeds.kind]
    if seeds and seeds.amount > 0 and kind then
        return string.format("%s (%d, %s)", name, seeds.amount, tr(kind.name))
    end
    return name .. " (" .. tr("items.inventory.empty") .. ")"
end

-- a pot's state from its data: { active, kind, water, growth }
function M.pot(data)
    local d = unwrap(data).pot
    d = type(d) == "table" and d or {}
    return {
        active = tonumber(d.active) == 1,
        kind = tonumber(d.kind) or 0,
        water = tonumber(d.water) or 0,
        growth = tonumber(d.growth) or 0,
    }
end

function M.empty()
    return { active = false, kind = 0, water = 0, growth = 0 }
end

-- Seeds on a pot: ok, next seeds (one of their kind goes into the pot); false when the bag is empty
function M.plant(seeds)
    if not seeds or seeds.amount <= 0 or not M.SEEDS[seeds.kind] then
        return false
    end
    return true, { amount = seeds.amount - 1, kind = seeds.kind }
end

-- A liquid container on a pot: ok, the water units for the pot, the container's next data; or false and the toast
-- code. liquids = items/shared/logic/liquids.lua, t = the container's type, data its data.
function M.water(liquids, t, data)
    local amount, liquid = liquids.decode(t, data)
    if not liquid or amount <= 0 then
        return false, "items.plant.bottleEmpty"
    end
    if liquid ~= "Water" then
        return false, "items.plant.bottleNoWater"
    end
    local pour = math.min(M.POUR_LITRES, amount)
    return true, math.floor(pour * 10 + 0.5), { amount = amount - pour, liquid = liquid }
end

-- A knife on a pot: ok, the crop uname (nil for a bush), the emptied pot; or false and the toast code.
function M.harvest(pot)
    if not pot.active then
        return false, "items.plant.noActivePlant"
    end
    local kind = M.SEEDS[pot.kind]
    if not kind then
        return false, "items.plant.invalidSeed"
    end
    if pot.growth < kind.grows then
        return false, "items.plant.notGrown"
    end
    return true, kind.crop, M.empty()
end

-- What stands on the pot: model and height above the pot's origin, or nil for nothing (empty, or just planted)
function M.plantObject(pot)
    local kind = pot.active and M.SEEDS[pot.kind]
    if not kind then
        return nil
    end
    if pot.growth >= kind.grows then
        return kind.model, kind.offset
    end
    if pot.growth > 0 then
        return M.SPROUT_MODEL, (M.SPROUT_RISE / kind.grows) * pot.growth
    end
    return nil
end

-- upstream's status dialog lines; trFor translates for the reader (the server passes the player's), else M.tr
-- lang:begin
local STATUS = "items.plant.status"
local YES, NO = "items.plant.yes", "items.plant.no"
-- lang:end
function M.status(pot, trFor)
    local t = trFor or tr
    local kind = M.SEEDS[pot.kind]
    local args = {
        pot.active and t(YES) or t(NO),
        kind and t(kind.name) or "-",
        pot.water,
        pot.growth,
        kind and kind.grows or 0,
    }
    local ok, out = pcall(string.format, t(STATUS), unpack(args))
    return ok and out or t(STATUS)
end

return M
