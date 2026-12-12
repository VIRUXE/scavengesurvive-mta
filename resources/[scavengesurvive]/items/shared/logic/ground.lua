-- Pure logic for the web inventory's "on the ground" surface: the ground kind a material id stands for. MTA's
-- processLineOfSight returns the id of the surface material hit (0..178), the row index of the game's
-- data/surfinfo.dat (179 rows, DEFAULT first, RAILTRACK last). Each kind has a texture
-- web/src/assets/ground/<kind>.webp (tools/ui_ground_textures.py).

local KINDS = {
    "default",
    "tarmac",
    "concrete",
    "gravel",
    "dirt",
    "mud",
    "grass",
    "sand",
    "rock",
    "wood",
    "metal",
    "carpet",
    "tiles",
    "water",
}

-- kind -> ids and inclusive {from, to} ranges of surfinfo.dat rows; every id not listed here is "default" (glass,
-- vehicle and ped parts, shelves, rubber, plastic, hay, gore ...)
local IDS = {
    -- TARMAC, TARMAC_FUCKED, TARMAC_REALLYFUCKED, PAINTED_GROUND, P_AIRPORTGRND
    tarmac = { { 1, 3 }, 8, 144 },
    -- PAVEMENT(_FUCKED), FUCKED_CONCRETE, CONCRETE_BEACH, P_CONCRETE, P_RUBBLE, P_POOLSIDE, P_BUILDINGSITE ..
    -- P_ALLEYRUBISH, STAIRSSTONE, FLOORCONCRETE
    concrete = { { 4, 5 }, 7, 34, 89, 101, 127, { 134, 139 }, 161, 165 },
    -- GRAVEL, P_ROADSIDE(DES), P_RIVERBEDSTONE, P_RIVERBEDSHALLOW, P_JUNKYARDPILES, RAILTRACK
    gravel = { 6, { 85, 86 }, 140, { 154, 155 }, 178 },
    -- WASTEGROUND, WOODLANDGROUND, DIRT, DIRTTRACK, P_WOODLAND(DENSE), P_WASTEGROUND, P_DIRTROCKY, P_DIRTWEEDS,
    -- P_FORESTSTUMPS .. P_FORRESTLEAVES, P_FORRESTDRY, P_JUNKYARDGRND, P_DUMP
    dirt = { { 21, 22 }, { 26, 27 }, { 83, 84 }, 88, { 123, 124 }, { 128, 130 }, 132, { 141, 142 } },
    -- MUD_WET, MUD_DRY, P_RIVERBED, P_MARSH, P_RIVEREDGE, P_RIVERBEDWEEDS
    mud = { { 24, 25 }, 100, 110, 126, 156 },
    -- every GRASS_*, GOLFGRASS_*, STEEP_SLIDYGRASS, FLOWERBED, MEADOW, VEGETATION, CORNFIELD, HEDGE, the P_GRASS* and
    -- P_BUSHY* rows, P_FLOWERBED, P_SPARSEFLOWERS, P_CORNFIELD, PARKGRASS
    grass = { { 9, 17 }, 19, 20, 23, 40, 41, { 80, 82 }, 87, { 111, 122 }, 125, 133, { 145, 153 }, 160 },
    -- SAND_*, P_SAND*, P_DESERTROCKS, P_CACTUSDENSE
    sand = { { 28, 33 }, { 74, 79 }, 131, 143 },
    -- STEEP_CLIFF, ROCK_DRY, ROCK_WET, ROCK_CLIFF, P_MOUNTAIN
    rock = { 18, { 35, 37 }, 109 },
    -- WOOD_*, WOOD_BENCH, FLOORBOARD, STAIRSWOOD, P_OFFICEDESK, P_RESTUARANTTABLE, P_BARTABLE, DOOR, the fences
    wood = { { 42, 44 }, 70, 72, 73, 90, { 94, 95 }, 158, { 172, 174 } },
    -- GARAGE_DOOR .. NEWS_VENDOR, CAR, CAR_PANEL, CAR_MOVINGCOMPONENT, STAIRSMETAL, FLOORMETAL, THIN_METAL_SHEET,
    -- METAL_BARREL, the dumpsters
    metal = { { 50, 59 }, { 63, 65 }, 162, 164, { 167, 168 }, { 170, 171 } },
    -- CARPET, the bedroom and living room floors, STAIRSCARPET
    carpet = { 71, 102, 104, 163 },
    -- the kitchen, corridor, 7-11, fast food and skanky floors
    tiles = { 103, { 105, 108 } },
    -- WATER_RIVERBED, WATER_SHALLOW, P_UNDERWATER*, P_SEAWEED
    water = { { 38, 39 }, { 96, 99 }, 157 },
}

local kindById = {}
for kind, list in pairs(IDS) do
    for _, entry in ipairs(list) do
        local from, to
        if type(entry) == "table" then
            from, to = entry[1], entry[2]
        else
            from, to = entry, entry
        end
        for id = from, to do
            kindById[id] = kind
        end
    end
end

-- Ground kind of a processLineOfSight material id; "default" for nil, a non-number or an id outside 0..178.
local function kindOf(materialId)
    return kindById[materialId] or "default"
end

return { kindOf = kindOf, KINDS = KINDS }
