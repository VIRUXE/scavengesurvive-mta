-- The map's places out at sea (no MTA calls): the objects in the main world beyond the mainland box (|x| or |y| >
-- 3000) grouped into clusters, so the toxic cloud can aim at the oil rigs, the freighter and the island without a
-- list of its own (a new offshore map shows up here by itself). Read by server/build.lua from the rows it places.
-- The rows do not keep the .map file they came from, so the clusters are spatial (single linkage: an object within
-- LINK of another joins its cluster) and take the name of a known upstream map whose centre is near, else a name
-- made from their position. Objects deep under water (seabed decoration) and clusters of a handful of objects
-- (stray props) are left out.
-- rows: { { model, x, y, z, rx, ry, rz, world, interior, ... }, ... } (maps/data/<ZONE>.lua objects)
-- sites(rows) -> { { name, x, y, radius, top, objects }, ... } sorted by name; x, y the centre of the cluster's
-- bounding box, radius the farthest object from it plus MARGIN, top the highest object origin z (not the top of
-- its mesh).
local BOX = 3000
local LINK = 150 -- metres: rig_northfar and the waterworld town stand some 200 m apart
local MIN_OBJECTS = 10
local SEABED = -5 -- objects lower than this are under water
local MARGIN = 20
local NAME_NEAR = 400 -- metres from a known map's centre that takes its name

-- upstream ScavengeSurvive scriptfiles/maps/OCEAN/*.map centres (object mean). The rigs are named after where they
-- stand: upstream's Rig_southeast.map is in the south-west and Rig_southwest.map in the south-east. The two
-- WaterworldTown maps (the old one too) are both in OCEAN.lua, on top of each other.
local KNOWN = {
    { "freighter", 3199, 3212 },
    { "island", 2027, -5397 },
    { "peninsula", -1114, -3664 },
    { "sinking_ship", 879, -3408 },
    { "stack_base", 1475, 7007 },
    { "waterworld", -93, 7545 },
    { "rig_east", 4003, -9 },
    { "rig_eastfar", 8003, -9 },
    { "rig_eastmidnorth", 6003, 1491 },
    { "rig_eastmidsouth", 6003, -1509 },
    { "rig_north", 3, 3991 },
    { "rig_northeast", 4003, 3991 },
    { "rig_northfar", 3, 7991 },
    { "rig_northmideast", 1503, 5991 },
    { "rig_northmidwest", -1497, 5991 },
    { "rig_northwest", -3997, 3991 },
    { "rig_south", 3, -4009 },
    { "rig_southwest", -3997, -4009 },
    { "rig_southeast", 4003, -4009 },
    { "rig_southfar", 3, -8009 },
    { "rig_southmideast", 1503, -6009 },
    { "rig_southmidwest", -1497, -6009 },
    { "rig_west", -3997, -9 },
    { "rig_westfar", -7997, -9 },
    { "rig_westmidnorth", -5997, 1491 },
    { "rig_westmidsouth", -5997, -1509 },
}

local function inMainWorld(o)
    local world, interior = o[8] or -1, o[9] or -1
    return (world == -1 or world == 0) and (interior == -1 or interior == 0)
end

local function nameFor(x, y, taken)
    local best, bestD = nil, NAME_NEAR * NAME_NEAR
    for _, k in ipairs(KNOWN) do
        local dx, dy = k[2] - x, k[3] - y
        local d = dx * dx + dy * dy
        if d < bestD then
            best, bestD = k[1], d
        end
    end
    local name = best or string.format("sea_%d_%d", math.floor(x / 10 + 0.5) * 10, math.floor(y / 10 + 0.5) * 10)
    local n, unique = 2, name
    while taken[unique] do
        unique = name .. "_" .. n
        n = n + 1
    end
    taken[unique] = true
    return unique
end

local function sites(rows)
    local pts = {}
    for _, o in ipairs(rows) do
        local x, y, z = o[2], o[3], o[4]
        if (math.abs(x) > BOX or math.abs(y) > BOX) and z >= SEABED and inMainWorld(o) then
            pts[#pts + 1] = o
        end
    end
    -- union-find over a hash grid of LINK / 2 cells: everything in one cell is within LINK of each other (the
    -- diagonal is 0.71 LINK), so a cell is one group at once, and two cells up to 2 apart are joined as soon as one
    -- pair of their objects is close enough (the rigs pack hundreds of objects into a few cells)
    local parent, cells, cellList = {}, {}, {}
    local function find(i)
        while parent[i] ~= i do
            parent[i] = parent[parent[i]]
            i = parent[i]
        end
        return i
    end
    local function union(a, b)
        a, b = find(a), find(b)
        if a ~= b then
            parent[a] = b
        end
    end
    local size = LINK / 2
    for i, o in ipairs(pts) do
        parent[i] = i
        local cx, cy = math.floor(o[2] / size), math.floor(o[3] / size)
        local k = cx * 65536 + cy
        local cell = cells[k]
        if not cell then
            cell = { cx = cx, cy = cy }
            cells[k] = cell
            cellList[#cellList + 1] = cell
        else
            union(cell[1], i)
        end
        cell[#cell + 1] = i
    end
    local link2 = LINK * LINK
    local function near(a, b)
        for _, i in ipairs(a) do
            local o = pts[i]
            for _, j in ipairs(b) do
                local p = pts[j]
                local ex, ey = p[2] - o[2], p[3] - o[3]
                if ex * ex + ey * ey <= link2 then
                    return true
                end
            end
        end
        return false
    end
    for _, a in ipairs(cellList) do
        for dx = -2, 2 do
            for dy = -2, 2 do
                local b = cells[(a.cx + dx) * 65536 + a.cy + dy]
                if b and b ~= a and find(a[1]) ~= find(b[1]) and near(a, b) then
                    union(a[1], b[1])
                end
            end
        end
    end
    local clusters, order = {}, {}
    for i, o in ipairs(pts) do
        local r = find(i)
        local c = clusters[r]
        if not c then
            c = { members = {}, minX = o[2], maxX = o[2], minY = o[3], maxY = o[3], top = o[4] }
            clusters[r] = c
            order[#order + 1] = c
        end
        c.members[#c.members + 1] = o
        c.minX, c.maxX = math.min(c.minX, o[2]), math.max(c.maxX, o[2])
        c.minY, c.maxY = math.min(c.minY, o[3]), math.max(c.maxY, o[3])
        c.top = math.max(c.top, o[4])
    end
    local out, taken = {}, {}
    for _, c in ipairs(order) do
        local x, y = (c.minX + c.maxX) / 2, (c.minY + c.maxY) / 2
        if #c.members >= MIN_OBJECTS and (math.abs(x) > BOX or math.abs(y) > BOX) then
            local r2 = 0
            for _, o in ipairs(c.members) do
                local dx, dy = o[2] - x, o[3] - y
                r2 = math.max(r2, dx * dx + dy * dy)
            end
            out[#out + 1] = {
                name = nameFor(x, y, taken),
                x = x,
                y = y,
                radius = math.sqrt(r2) + MARGIN,
                top = c.top,
                objects = #c.members,
            }
        end
    end
    table.sort(out, function(a, b)
        return a.name < b.name
    end)
    return out
end

return { sites = sites, BOX = BOX }
