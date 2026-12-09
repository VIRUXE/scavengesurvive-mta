-- The ground the toxic gas lies on (no MTA calls): a height grid over the mainland that the server samples from its
-- collision (server/terrain.lua) and sends to clients packed, so both read the same heights.
-- The grid covers x, y in [-3000, 3000] with a node every 25 m (241 x 241 nodes) and holds three layers:
--   G     the street-level ground: the 25th percentile of the 3 x 3 block of 12.5 m samples around the node, so a
--         roof in the block does not lift it (a sample is max(first surface from the sky, water level, 0));
--   F     the floor the gas settles on: G blurred (Gaussian, sigma 4 cells, about 100 m), so the gas follows the lie
--         of the land, not every building;
--   land  0..1: 1 where G stands more than LAND_ABOVE over the water there, blurred (sigma 6 cells, about 150 m) so
--         the coast is a gradual change. Lakes count as water (a smooth surface).
-- Outside the grid everything is open sea: G = F = land = 0.
--
-- Samples (what the server collects, in any order, so it can fill them a batch at a time):
--   samples[k], water[k] for k = j * N12 + i + 1 (i along x, j along y, both 0 .. N12 - 1, N12 = 481), the point
--   at x = ORIGIN + i * STEP12, y = ORIGIN + j * STEP12 (M.samplePoint(k) gives it). samples[k] is
--   max(ground z, water z, 0) (0 where the ray found nothing), water[k] the water level there or 0 where none.
--   Node (a, b) of the 25 m grid sits on sample (2a, 2b).
-- API:
--   M.builder(samples, water) -> b; b.step(rows) -> done, layers   (rows: grid rows of work this call; a full build
--     is 5 phases x 241 rows, so the server spreads it over ticks)
--   M.build(samples, water) -> layers   (all at once: offline use)
--   M.pack(layers) -> bytes;  M.packer(layers) -> p; p.step(rows) -> done, bytes   (time-sliced pack)
--   M.load(bytes [, params]) -> terrain | nil, reason
--   M.flat([params]) -> terrain with no grid (the old flat ceiling)
-- A terrain's methods are called with a dot: terrain.ground(x, y), terrain.floor(x, y), terrain.land(x, y),
-- terrain.top(x, y, wind), terrain.vertical(x, y, z, wind), terrain.spread(x, y), terrain.setParams(params),
-- terrain.params() (a copy), terrain.real (false for the flat one). wind is the wind strength (0..1, clamped).
-- params (all optional): { depthLand = 60, depthSea = 22, climbTop = 170, climbFade = 60 } (metres)
--   depth = lerp(depthSea, depthLand, land) * (0.8 + 0.6 * wind)       how deep the gas lies over the floor
--   top   = F + depth * clamp((climbTop - F) / climbFade, 0, 1)       the gas thins out on ground near climbTop
--   vertical: 1 up to top - fade, falling to 0 at top (fade = min(30, depth / 2), depth before the climb factor,
--   so on high ground where the sheet is thinner than fade the gas never reaches full strength)

local N = 241 -- nodes a side
local CELL = 25 -- metres between nodes
local ORIGIN = -3000 -- x and y of node (0, 0)
local N12 = 2 * (N - 1) + 1 -- samples a side (481)
local STEP12 = CELL / 2
local MAGIC = "SSTG"
local VERSION = 1
local HEADER = 13 -- MAGIC, version u8, nodes u16, cell u16 (decimetres), origin x u16, origin y u16 (metres + 32768)
local Z_OFFSET, Z_SCALE = 100, 10 -- uint16 = (z + 100) * 10
local LAND_ABOVE = 0.5 -- metres over the water level that count as land
local SIGMA_F, SIGMA_LAND = 4, 6 -- blur radii in cells
local FADE_MAX = 30
local FLAT_CEILING, FLAT_FADE = 110, 40 -- the old rule: full strength up to 110 m, nothing from 150 m
local DEFAULTS = { depthLand = 60, depthSea = 22, climbTop = 170, climbFade = 60 }
local CHUNK = 4000 -- bytes per string.char / string.byte call (Lua's C stack takes about 8000)

local floor = math.floor

local function clamp(v, lo, hi)
    if v < lo then
        return lo
    elseif v > hi then
        return hi
    end
    return v
end

local function mergeParams(into, p)
    for k, v in pairs(DEFAULTS) do
        into[k] = into[k] or v
    end
    if type(p) == "table" then
        for k in pairs(DEFAULTS) do
            if tonumber(p[k]) then
                into[k] = tonumber(p[k])
            end
        end
    end
    return into
end

local function samplePoint(k)
    local idx = k - 1
    local j = floor(idx / N12)
    local i = idx - j * N12
    return ORIGIN + i * STEP12, ORIGIN + j * STEP12
end

-- normalised Gaussian weights for offsets -r .. r (stored 1 .. 2r + 1)
local function kernel(sigma)
    local r = math.ceil(3 * sigma)
    local w, sum = {}, 0
    for o = -r, r do
        local v = math.exp(-(o * o) / (2 * sigma * sigma))
        w[o + r + 1] = v
        sum = sum + v
    end
    for i = 1, #w do
        w[i] = w[i] / sum
    end
    return w, r
end

-- One output row j of a separable blur, with zeros outside the grid (the open sea). The horizontal pass reads row j
-- of src, the vertical one rows j - r .. j + r, so both passes can be sliced by output rows.
local function blurRowH(src, dst, j, w, r)
    local base = j * N
    for i = 0, N - 1 do
        local lo, hi = i - r, i + r
        if lo < 0 then
            lo = 0
        end
        if hi > N - 1 then
            hi = N - 1
        end
        local s = 0
        local off = r + 1 - i
        for t = lo, hi do
            s = s + w[t + off] * src[base + t + 1]
        end
        dst[base + i + 1] = s
    end
end

local function blurRowV(src, dst, j, w, r)
    local lo, hi = j - r, j + r
    if lo < 0 then
        lo = 0
    end
    if hi > N - 1 then
        hi = N - 1
    end
    local base = j * N
    for i = 1, N do
        dst[base + i] = 0
    end
    for t = lo, hi do
        local wt = w[t - j + r + 1]
        local sb = t * N
        for i = 1, N do
            dst[base + i] = dst[base + i] + wt * src[sb + i]
        end
    end
end

-- G and the raw land mask for grid row b
local function groundRow(samples, water, G, rawLand, b)
    local vals = {}
    for a = 0, N - 1 do
        local ci, cj = 2 * a, 2 * b
        local m = 0
        for dj = -1, 1 do
            local sj = cj + dj
            if sj >= 0 and sj < N12 then
                for di = -1, 1 do
                    local si = ci + di
                    if si >= 0 and si < N12 then
                        local v = samples[sj * N12 + si + 1] or 0
                        -- insertion into the sorted vals[1 .. m]
                        local p = m
                        while p > 0 and vals[p] > v do
                            vals[p + 1] = vals[p]
                            p = p - 1
                        end
                        vals[p + 1] = v
                        m = m + 1
                    end
                end
            end
        end
        local g = vals[floor((m - 1) * 0.25 + 0.5) + 1]
        local k = b * N + a + 1
        G[k] = g
        local wz = water[cj * N12 + ci + 1] or 0
        rawLand[k] = (g - wz > LAND_ABOVE) and 1 or 0
    end
end

local function builder(samples, water)
    water = water or {}
    local G, F, land, rawLand, tmp = {}, {}, {}, {}, {}
    local wF, rF = kernel(SIGMA_F)
    local wL, rL = kernel(SIGMA_LAND)
    local phases = {
        function(j)
            groundRow(samples, water, G, rawLand, j)
        end,
        function(j)
            blurRowH(G, tmp, j, wF, rF)
        end,
        function(j)
            blurRowV(tmp, F, j, wF, rF)
        end,
        function(j)
            blurRowH(rawLand, tmp, j, wL, rL)
        end,
        function(j)
            blurRowV(tmp, land, j, wL, rL)
        end,
    }
    local phase, row = 1, 0
    local layers = nil
    local b = {}
    function b.step(rows)
        rows = rows or N
        while rows > 0 and not layers do
            phases[phase](row)
            row = row + 1
            rows = rows - 1
            if row >= N then
                row = 0
                phase = phase + 1
                if phase > #phases then
                    layers = { n = N, cell = CELL, origin = ORIGIN, G = G, F = F, land = land }
                end
            end
        end
        return layers ~= nil, layers
    end
    return b
end

local function build(samples, water)
    local b = builder(samples, water)
    local _, layers = b.step(5 * N)
    return layers
end

local function u16(v)
    v = floor(v + 0.5)
    v = clamp(v, 0, 65535)
    return v % 256, floor(v / 256)
end

local function header(layers)
    local n, cell, origin = layers.n or N, layers.cell or CELL, layers.origin or ORIGIN
    local b = { MAGIC:byte(1, 4) }
    b[5] = VERSION
    b[6], b[7] = u16(n)
    b[8], b[9] = u16(cell * 10)
    b[10], b[11] = u16(origin + 32768)
    b[12], b[13] = u16(origin + 32768)
    return string.char(unpack(b))
end

-- the packed layers row by row: rows 0 .. n-1 of G, then of F, then of land
local function packer(layers)
    local n = layers.n or N
    local parts = { header(layers) }
    local layer, row = 1, 0
    local bytes = nil
    local function packRow()
        local buf, m = {}, 0
        local base = row * n
        if layer <= 2 then
            local src = layer == 1 and layers.G or layers.F
            for i = 1, n do
                local lo, hi = u16(((src[base + i] or 0) + Z_OFFSET) * Z_SCALE)
                buf[m + 1], buf[m + 2] = lo, hi
                m = m + 2
            end
        else
            local src = layers.land
            for i = 1, n do
                m = m + 1
                buf[m] = clamp(floor((src[base + i] or 0) * 255 + 0.5), 0, 255)
            end
        end
        parts[#parts + 1] = string.char(unpack(buf, 1, m))
    end
    local p = {}
    function p.step(rows)
        rows = rows or 3 * n
        while rows > 0 and not bytes do
            packRow()
            row = row + 1
            rows = rows - 1
            if row >= n then
                row = 0
                layer = layer + 1
                if layer > 3 then
                    bytes = table.concat(parts)
                end
            end
        end
        return bytes ~= nil, bytes
    end
    return p
end

local function pack(layers)
    local _, bytes = packer(layers).step()
    return bytes
end

-- bilinear read of a node array, zero outside the grid
local function makeSampler(arr, n, cell, ox, oy)
    local last = n - 1
    local function node(i, j)
        if i < 0 or j < 0 or i > last or j > last then
            return 0
        end
        return arr[j * n + i + 1]
    end
    return function(x, y)
        local fx, fy = (x - ox) / cell, (y - oy) / cell
        if fx ~= fx or fy ~= fy then
            return 0 -- a NaN position has no ground
        end
        local i, j = floor(fx), floor(fy)
        local tx, ty = fx - i, fy - j
        if i >= 0 and j >= 0 and i < last and j < last then
            local k = j * n + i + 1
            local a, b = arr[k], arr[k + 1]
            local c, d = arr[k + n], arr[k + n + 1]
            return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty
        end
        if fx < -1 or fy < -1 or fx > n or fy > n then
            return 0
        end
        local a, b = node(i, j), node(i + 1, j)
        local c, d = node(i, j + 1), node(i + 1, j + 1)
        return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty
    end
end

-- the gas-height rules on top of three samplers (shared by the grid and the flat fallback)
local function terrainOf(ground, floorAt, landAt, params, real)
    local P = mergeParams({}, params)
    local t = { real = real, ground = ground, floor = floorAt, land = landAt }

    local function depthAt(x, y, wind)
        local l = landAt(x, y)
        return (P.depthSea + (P.depthLand - P.depthSea) * l) * (0.8 + 0.6 * clamp(wind or 0, 0, 1))
    end

    -- top, floor, depth (before the climb factor)
    local function topAt(x, y, wind)
        local f = floorAt(x, y)
        local depth = depthAt(x, y, wind)
        local climb = P.climbFade > 0 and clamp((P.climbTop - f) / P.climbFade, 0, 1) or (f < P.climbTop and 1 or 0)
        return f + depth * climb, f, depth
    end

    function t.top(x, y, wind)
        return (topAt(x, y, wind))
    end

    function t.vertical(x, y, z, wind)
        local top, f, depth = topAt(x, y, wind)
        if z == nil then
            return top > f and 1 or 0
        end
        local fade = math.min(FADE_MAX, depth / 2)
        if z >= top then
            return 0
        end
        if fade <= 0 or z <= top - fade then
            return 1
        end
        return (top - z) / fade
    end

    function t.spread(x, y)
        return 1.25 - 0.25 * landAt(x, y)
    end

    function t.setParams(p)
        P = mergeParams({}, p)
    end

    function t.params()
        return mergeParams({}, P)
    end

    return t
end

local function load(bytes, params)
    if type(bytes) ~= "string" or #bytes < HEADER then
        return nil, "short"
    end
    if bytes:sub(1, 4) ~= MAGIC then
        return nil, "magic"
    end
    local h = { bytes:byte(5, HEADER) }
    if h[1] ~= VERSION then
        return nil, "version"
    end
    local n = h[2] + h[3] * 256
    local cell = (h[4] + h[5] * 256) / 10
    local ox = h[6] + h[7] * 256 - 32768
    local oy = h[8] + h[9] * 256 - 32768
    local count = n * n
    if n < 2 or cell <= 0 or #bytes ~= HEADER + count * 5 then
        return nil, "size"
    end
    local G, F, L = {}, {}, {}
    local byte = string.byte
    -- the two uint16 layers, read CHUNK bytes at a time
    local pos = HEADER + 1
    for _, dst in ipairs({ G, F }) do
        local k = 0
        local stop = pos + count * 2 - 1
        while pos <= stop do
            local last = math.min(pos + CHUNK - 1, stop)
            local b = { byte(bytes, pos, last) }
            for q = 1, #b, 2 do
                k = k + 1
                dst[k] = (b[q] + b[q + 1] * 256) / Z_SCALE - Z_OFFSET
            end
            pos = last + 1
        end
    end
    local k = 0
    local stop = pos + count - 1
    while pos <= stop do
        local last = math.min(pos + CHUNK - 1, stop)
        local b = { byte(bytes, pos, last) }
        for q = 1, #b do
            k = k + 1
            L[k] = b[q] / 255
        end
        pos = last + 1
    end
    local t = terrainOf(
        makeSampler(G, n, cell, ox, oy),
        makeSampler(F, n, cell, ox, oy),
        makeSampler(L, n, cell, ox, oy),
        params,
        true
    )
    t.n, t.cell, t.originX, t.originY = n, cell, ox, oy
    return t
end

local function zero()
    return 0
end

local function one()
    return 1
end

-- no grid yet: ground and floor at sea level, land everywhere, and the gas as it was before the grid (full up to
-- FLAT_CEILING, nothing from FLAT_CEILING + FLAT_FADE)
local function flat(params)
    local t = terrainOf(zero, zero, one, params, false)
    function t.top()
        return FLAT_CEILING + FLAT_FADE
    end
    function t.vertical(_, _, z)
        if z == nil or z <= FLAT_CEILING then
            return 1
        end
        return math.max(0, 1 - (z - FLAT_CEILING) / FLAT_FADE)
    end
    return t
end

return {
    N = N,
    CELL = CELL,
    ORIGIN = ORIGIN,
    N12 = N12,
    STEP12 = STEP12,
    SAMPLES = N12 * N12,
    DEFAULTS = DEFAULTS,
    samplePoint = samplePoint,
    builder = builder,
    build = build,
    packer = packer,
    pack = pack,
    load = load,
    flat = flat,
}
