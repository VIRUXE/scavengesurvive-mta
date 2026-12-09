-- Where the contents of a sealed box land when it is torn open (server/spill.lua): a ring of spots around the box,
-- one per item, evenly spread from a random heading with each spot nudged a little, so no two bags spill alike.
-- A spot behind a wall is pulled in towards the box; the ground under each is the server's to measure.
-- Pure logic: no MTA calls.
local TEAR_MS = 1800 -- how long the tearing takes
local REACH = 3.0 -- metres from the box the player may stand when the tearing ends
local NEAR, FAR = 0.75, 1.15 -- metres from the box's centre: clear of a bin bag's own footprint
local PULL = { 1, 0.7, 0.45 } -- fractions of a spot's distance tried, outermost first
local MARGIN = 0.2 -- the way must be clear this far past a spot
local MAX_STEP = 0.8 -- ground further than this above or below the box is a ledge or a miss: the box's own height
local MAX_TILT = 45 -- degrees; a steeper surface is not something an item lies on

-- n spots around (x, y): { { x, y, rz }, ... }; rng() answers a number in [0, 1)
local function spots(n, x, y, rng)
    local out, first = {}, rng() * 2 * math.pi
    for i = 1, n do
        local a = first + ((i - 1) + (rng() - 0.5) * 0.6) * 2 * math.pi / n
        local r = NEAR + rng() * (FAR - NEAR)
        out[i] = { x + r * math.cos(a), y + r * math.sin(a), rng() * 360 }
    end
    return out
end

-- pulls each spot in towards (x, y) until blocked(px, py) no longer says a wall stands between; one nothing clears
-- stays at the innermost fraction, next to the box
local function pullIn(list, x, y, blocked)
    for _, s in ipairs(list) do
        local dx, dy = s[1] - x, s[2] - y
        local d = math.sqrt(dx * dx + dy * dy)
        if d > 1e-6 then
            local ux, uy = dx / d, dy / d
            local r = d * PULL[#PULL]
            for _, f in ipairs(PULL) do
                if not blocked(x + ux * (d * f + MARGIN), y + uy * (d * f + MARGIN)) then
                    r = d * f
                    break
                end
            end
            s[1], s[2] = x + ux * r, y + uy * r
        end
    end
    return list
end

-- the height and slope an item takes at a spot from a measured surface (hz, nx, ny, nz; hz nil for none) next to a
-- box lying at boxZ: z, nx, ny (0, 0 = flat)
local function ground(boxZ, hz, nx, ny, nz)
    if not hz or math.abs(hz - boxZ) > MAX_STEP then
        return boxZ, 0, 0
    end
    nx, ny, nz = tonumber(nx), tonumber(ny), tonumber(nz)
    if not (nx and ny and nz) then
        return hz, 0, 0
    end
    local len = math.sqrt(nx * nx + ny * ny + nz * nz)
    if len < 1e-6 or nz / len < math.cos(math.rad(MAX_TILT)) then
        return hz, 0, 0
    end
    return hz, nx / len, ny / len
end

return {
    TEAR_MS = TEAR_MS,
    REACH = REACH,
    FAR = FAR,
    spots = spots,
    pullIn = pullIn,
    ground = ground,
}
