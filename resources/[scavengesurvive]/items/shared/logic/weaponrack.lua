-- The Weapon Rack (port item, prop_models 20349): five long guns stand upright side by side, each in a bay of its own
-- that it keeps while the others come and go. A gun is an item in the rack's container, its slot the bay (0-4); the
-- rack's item data lists what stands where, { rack = { s0 = uname, i0 = item id, ... } } (weapon_rack_sync writes it).
-- Pure: no MTA calls at file scope.
local UNAME = "WeaponRack"
local SLOTS = 5
local MAX_SIZE = 5 -- a gun's size: the launchers and the Minigun do not go in

-- tools/make_props.py build_weapon_rack: the bays' x, the shelf the butts stand on, how the guns lean on the rail
local BAYS = { -0.44, -0.22, 0.0, 0.22, 0.44 }
local SHELF_Z = 0.087
local FOOT_Y = -0.03
local LEAN = math.rad(6) -- back, onto the rail
-- No two guns stand alike: each bay turns its gun its own way (degrees, 0 = the magazine straight out to the front,
-- positive = to the right), and the gun's item id adds a little turn and sideways lean, the same on every client. Two
-- neighbours turned at each other stay under what makes their magazines touch.
local TURNS = { 26, -12, 32, -18, 12 }
local TURN_JITTER = 6
local TIP = 1.2 -- sideways, inside the notch

-- Per gun model, measured on its mesh: GTA builds a gun askew in its own frame (nose up by tilt, sideways by skew,
-- degrees); straightened, its butt ends at x = foot and its barrel runs along y = side, z = bore. back is how much
-- further from the front lip it stands. Metres.
local GUNS = {
    [349] = { tilt = 6.5, skew = -7.0, foot = -0.271, side = 0.044, bore = 0.101 }, -- pump shotgun
    [351] = { tilt = 6.0, skew = -6.4, foot = 0.009, side = 0.044, bore = 0.134, back = 0.05 }, -- SPAS-12
    [353] = { tilt = 8.0, skew = -6.4, foot = -0.081, side = 0.030, bore = 0.151 }, -- MP5
    [355] = { tilt = 5.5, skew = -5.9, foot = -0.308, side = 0.035, bore = 0.062 }, -- AK-47, WASR-3
    [356] = { tilt = 5.5, skew = -5.3, foot = -0.255, side = 0.026, bore = 0.044 }, -- M16
    [357] = { tilt = 7.0, skew = -7.1, foot = -0.282, side = 0.045, bore = 0.107 }, -- Rifle, M77-RM
    [358] = { tilt = 6.5, skew = -6.4, foot = -0.315, side = 0.037, bore = 0.077 }, -- the scoped rifles
}

local function is(uname)
    return uname == UNAME
end

-- whether an item type (its row in data) is a gun the rack holds
local function takes(itemType)
    return itemType ~= nil
        and itemType.category == "weapon"
        and GUNS[itemType.model] ~= nil
        and (tonumber(itemType.size) or 99) <= MAX_SIZE
end

-- what stands in the rack: bay (0-4) -> { uname, id }, from its item data in either JSON shape
local function guns(data)
    local d = type(data) == "table" and (data.rack or (type(data[1]) == "table" and data[1].rack)) or nil
    local out = {}
    for slot = 0, SLOTS - 1 do
        local uname = type(d) == "table" and d["s" .. slot]
        if type(uname) == "string" and uname ~= "" then
            out[slot] = { uname = uname, id = tonumber(d["i" .. slot]) or 0 }
        end
    end
    return out
end

-- The bays from the one a player looks at outwards: where their line of sight (heading, degrees) crosses the rack, or
-- the bay they stand next to when they look away or along it.
local function bayOrder(row, px, py, heading)
    local a = math.rad(row.rz or 0)
    local c, s = math.cos(a), math.sin(a)
    local dx, dy = px - row.x, py - row.y
    local lx, ly = dx * c + dy * s, -dx * s + dy * c
    local h = math.rad(heading) - a
    local fx, fy = -math.sin(h), math.cos(h)
    local x = lx
    if math.abs(fy) > 0.2 and -ly / fy > 0 then
        x = lx + fx * (-ly / fy)
    end
    local order = {}
    for slot = 0, SLOTS - 1 do
        order[slot + 1] = slot
    end
    table.sort(order, function(p, q)
        local dp, dq = math.abs(BAYS[p + 1] - x), math.abs(BAYS[q + 1] - x)
        if dp == dq then
            return p < q
        end
        return dp < dq
    end)
    return order
end

local function combine(axes, x, y, z)
    local v = {}
    for i = 1, 3 do
        v[i] = axes[1][i] * x + axes[2][i] * y + axes[3][i] * z
    end
    return v
end

-- how a gun stands in a bay: its turn and its sideways lean, radians
local function stance(slot, id)
    local a, b = (id * 7 + slot * 5) % 13 / 6 - 1, (id * 5 + slot * 3) % 11 / 5 - 1
    return math.rad(TURNS[slot + 1] + a * TURN_JITTER), math.rad(b * TIP)
end

-- A gun's matrix (rows right, forward, up, position, as setElementMatrix takes it) in a bay, from the rack's own.
-- nil for a model the rack does not hold.
local function gunMatrix(rack, slot, model, id)
    local g, bay = GUNS[model], BAYS[slot + 1]
    if not g or not bay then
        return nil
    end
    -- the straightened gun's axes in the rack's frame: barrel up, the side, the sights
    local turn, tip = stance(slot, id)
    local sl, cl, st, ct = math.sin(LEAN), math.cos(LEAN), math.sin(turn), math.cos(turn)
    local barrel = { 0, sl, cl }
    local sights = { -st, ct * cl, -ct * sl }
    local side = { ct, st * cl, -st * sl }
    local straight = { barrel, side, sights }
    local cp, sp = math.cos(tip), math.sin(tip)
    for _, v in ipairs(straight) do
        v[1], v[3] = v[1] * cp + v[3] * sp, v[3] * cp - v[1] * sp
    end
    -- the mesh's axes: tilted level, then turned straight
    local tilt, skew = math.rad(g.tilt), math.rad(-g.skew)
    local cT, sT, cS, sS = math.cos(tilt), math.sin(tilt), math.cos(skew), math.sin(skew)
    local rows = {
        combine(straight, cS * cT, sS * cT, -sT),
        combine(straight, -sS, cS, 0),
        combine(straight, cS * sT, sS * sT, cT),
    }
    local off = combine(straight, g.foot, g.side, g.bore)
    local out = {}
    for i = 1, 3 do
        out[i] = combine(rack, rows[i][1], rows[i][2], rows[i][3])
        out[i][4] = 0
    end
    local p = combine(rack, bay - off[1], FOOT_Y + (g.back or 0) - off[2], SHELF_Z - off[3])
    out[4] = { p[1] + rack[4][1], p[2] + rack[4][2], p[3] + rack[4][3], 1 }
    return out
end

return {
    UNAME = UNAME,
    SLOTS = SLOTS,
    -- lang:begin
    TEXT = { refused = "items.furniture.rackRefused", full = "items.furniture.rackFull" },
    -- lang:end
    is = is,
    takes = takes,
    guns = guns,
    bayOrder = bayOrder,
    gunMatrix = gunMatrix,
}
