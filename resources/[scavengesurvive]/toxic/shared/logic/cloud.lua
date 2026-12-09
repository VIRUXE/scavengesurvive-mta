-- The toxic cloud as numbers (no MTA calls), shared by the server and every client so both get the same answers.
--
-- The path is a list of knots the server commits as the wind blows: knot i stands at age i * K and holds
-- { i, x, y, vx, vy, wind } (metres, metres a second, the wind strength then). Between two knots the velocity
-- changes linearly, so the path is smooth (C1) and the next knot's place follows from the two velocities:
--   p(age) = p_n + v_n * s + (v_{n+1} - v_n) * s^2 / (2K),  s = age - n * K;   p_{n+1} = p_n + K (v_n + v_{n+1}) / 2.
-- Past the last knot the last velocity carries on. Only the last WINDOW knots are kept (ages before the oldest one
-- clamp to it); that covers the longest lobe lag while the server keeps two knots ahead of the clock.
--
-- The cloud is a plume of LOBES trailing along that path: lobe k sits where the head was LAG[k] seconds ago,
-- pushed sideways by a seeded offset, smaller and weaker towards the tail. So the plume bends along the path it
-- travelled and stretches with the wind speed.
--
-- cloud = { seed, radius (head), lobes = { { lag, rf, strength, side, p1, p2, p3 } }, form = "cross" | "here",
--           target = { x, y, name } | nil, sx, sy (where it formed), endAt (set by the server when it fades) }
-- A terrain (shared/logic/terrain.lua) gives the gas its height (terrain.vertical) and its spread over the sea.
local K = 10 -- seconds between knots
local WINDOW = 19 -- knots kept: two ahead of the clock plus the longest lag (154 s)
local FALLOFF = 100 -- metres from a lobe's rim to its full-strength core
local FORM_S = 45 -- seconds a new cloud takes to thicken
local FADE_S = 60 -- seconds an ending cloud takes to thin out
local EDGE = 0.08 -- the rim wobbles by this share of the radius
local LAGS = { 0, 22, 45, 70, 95, 120, 150 } -- seconds behind the head
local LAG_JITTER = 4 -- seconds either way (not on the head)
local TAIL_RADIUS = 0.42 -- of the head radius, at the tail
local TAIL_STRENGTH = 0.6
local SIDE = 120 -- metres either way a lobe sits off the path (not the head)
local PUFFS = 90 -- billboards a client draws for the whole cloud
local BOX = 9500 -- metres: the world box a cloud leaves
local PASS_CLEAR = 300 -- metres a lobe's rim stays clear of the target once it has passed

local sqrt, floor, atan2, sin, cos, max, min = math.sqrt, math.floor, math.atan2, math.sin, math.cos, math.max, math.min

local function clamp01(v)
    if v < 0 then
        return 0
    elseif v > 1 then
        return 1
    end
    return v
end

-- Park-Miller, as the puffs always were: the same numbers from the same seed everywhere
local function generator(seed, salt)
    local state = ((seed + (salt or 0)) % 2147483646) + 1
    return function()
        state = (state * 16807) % 2147483647
        return state / 2147483647
    end
end

-- Knots ------------------------------------------------------------------------------------------------------
-- MTA sends a number with a fraction as a 32-bit float, so knot values are rounded to steps a float holds exactly
-- (places to 1/256 m up to 65 km, velocities and wind to 1/65536): the clients then hold the very numbers the server
-- computes with.

local function q(v, steps)
    return floor(v * steps + 0.5) / steps
end

local function knotOf(i, x, y, vx, vy, wind)
    return { i = i, x = q(x, 256), y = q(y, 256), vx = q(vx, 65536), vy = q(vy, 65536), wind = q(wind or 0, 65536) }
end

-- the first knot of a path (index 0)
local function newKnots(x, y, vx, vy, wind)
    return { knotOf(0, x, y, vx, vy, wind) }
end

local function trim(knots)
    local extra = #knots - WINDOW
    if extra > 0 then
        for k = 1, #knots - extra do
            knots[k] = knots[k + extra]
        end
        for k = #knots, #knots - extra + 1, -1 do
            knots[k] = nil
        end
    end
end

-- the next knot from its velocity (the server): its place follows from the last one (to the 1/256 m rounding)
local function appendKnot(knots, vx, vy, wind)
    local last = knots[#knots]
    vx, vy = q(vx, 65536), q(vy, 65536)
    local knot = knotOf(last.i + 1, last.x + K * (last.vx + vx) / 2, last.y + K * (last.vy + vy) / 2, vx, vy, wind)
    knots[#knots + 1] = knot
    trim(knots)
    return knot
end

-- a knot as received (a client): true when added, false for a duplicate or an old one, nil when one is missing
local function addKnot(knots, knot)
    local last = knots[#knots]
    if last and knot.i <= last.i then
        return false
    end
    if last and knot.i ~= last.i + 1 then
        return nil
    end
    knots[#knots + 1] = { i = knot.i, x = knot.x, y = knot.y, vx = knot.vx, vy = knot.vy, wind = knot.wind or 0 }
    trim(knots)
    return true
end

-- the head at an age: x, y, vx, vy, wind
local function centre(knots, age)
    local first, last = knots[1], knots[#knots]
    local n = floor(age / K)
    if n < first.i then
        return first.x, first.y, first.vx, first.vy, first.wind
    end
    if n >= last.i then
        local s = age - last.i * K
        return last.x + last.vx * s, last.y + last.vy * s, last.vx, last.vy, last.wind
    end
    local a = knots[n - first.i + 1]
    local b = knots[n - first.i + 2]
    local s = age - n * K
    local f = s / K
    local h = s * s / (2 * K)
    return a.x + a.vx * s + (b.vx - a.vx) * h,
        a.y + a.vy * s + (b.vy - a.vy) * h,
        a.vx + (b.vx - a.vx) * f,
        a.vy + (b.vy - a.vy) * f,
        a.wind + (b.wind - a.wind) * f
end

-- Plan -------------------------------------------------------------------------------------------------------

local function lobesOf(seed)
    local rnd = generator(seed, 7919)
    local list = {}
    local n = #LAGS
    for k = 1, n do
        local t = (k - 1) / (n - 1)
        list[k] = {
            lag = k == 1 and 0 or LAGS[k] + (rnd() * 2 - 1) * LAG_JITTER,
            rf = 1 + (TAIL_RADIUS - 1) * t,
            strength = 1 + (TAIL_STRENGTH - 1) * t,
            side = k == 1 and 0 or (rnd() * 2 - 1) * SIDE,
            p1 = rnd() * 6.2832,
            p2 = rnd() * 6.2832,
            p3 = rnd() * 6.2832,
        }
    end
    return list
end

local function newPlan(radius, seed, form, target, sx, sy)
    return {
        seed = seed,
        radius = radius,
        lobes = lobesOf(seed),
        form = form,
        target = target,
        sx = sx,
        sy = sy,
    }
end

-- a cloud that forms approach metres upwind of target ({ x, y, name }) and rides the wind over it; heading in
-- degrees, the way the wind blows
local function planCross(_, radius, seed, target, heading, approach)
    local a = math.rad(heading)
    local sx, sy = target.x - cos(a) * approach, target.y - sin(a) * approach
    return newPlan(radius, seed, "cross", target, sx, sy)
end

-- a cloud that forms over a point (staff)
local function planHere(_, radius, seed, x, y)
    return newPlan(radius, seed, "here", { x = x, y = y, name = "here" }, x, y)
end

-- How formed the cloud is, 0..1: it thickens over FORM_S and, once the server set endAt, thins out over FADE_S.
local function life(cloud, age)
    local v = min(1, age / FORM_S)
    if cloud.endAt then
        v = min(v, (cloud.endAt - age) / FADE_S)
    end
    return clamp01(v)
end

-- Lobes ------------------------------------------------------------------------------------------------------

-- out[k] = { x, y, r, strength, vx, vy, p1, p2, p3 } for every lobe now (out is reused; returns it)
local function lobesAt(cloud, knots, age, terrain, out)
    out = out or {}
    local radius = cloud.radius
    for k, lobe in ipairs(cloud.lobes) do
        local x, y, vx, vy = centre(knots, max(0, age - lobe.lag))
        if lobe.side ~= 0 then
            local v = sqrt(vx * vx + vy * vy)
            if v > 1e-6 then
                x, y = x - vy / v * lobe.side, y + vx / v * lobe.side
            end
        end
        local o = out[k]
        if not o then
            o = {}
            out[k] = o
        end
        o.x, o.y, o.vx, o.vy = x, y, vx, vy
        o.r = radius * lobe.rf * (terrain and terrain.spread(x, y) or 1)
        o.strength = lobe.strength
        o.p1, o.p2, o.p3 = lobe.p1, lobe.p2, lobe.p3
    end
    for k = #cloud.lobes + 1, #out do
        out[k] = nil
    end
    return out
end

-- Gas strength 0..1 at a point; z nil = at ground level. wind = the wind strength (the knots carry it).
local function concentration(lobes, lifeNow, terrain, wind, x, y, z)
    if lifeNow <= 0 then
        return 0
    end
    local best = 0
    for k = 1, #lobes do
        local o = lobes[k]
        local dx, dy = x - o.x, y - o.y
        local reach = o.r * (1 + EDGE)
        local d2 = dx * dx + dy * dy
        if d2 < reach * reach and o.strength > best then
            local d = sqrt(d2)
            local b = atan2(dy, dx)
            local edge = 1 + EDGE * (0.5 * sin(2 * b + o.p1) + 0.3 * sin(3 * b + o.p2) + 0.2 * sin(5 * b + o.p3))
            local c = o.strength * clamp01((o.r * edge - d) / FALLOFF)
            if c > best then
                best = c
            end
        end
    end
    if best <= 0 then
        return 0
    end
    local v = terrain and terrain.vertical(x, y, z, wind) or 1
    return best * lifeNow * v
end

-- The plume on a map: n horizontal bands, one x-interval each, absolute { left, bottom, width, height }; a band no
-- lobe crosses has width 0.
local function rows(lobes, n, out)
    out = out or {}
    local lo, hi = math.huge, -math.huge
    for k = 1, #lobes do
        local o = lobes[k]
        lo, hi = min(lo, o.y - o.r), max(hi, o.y + o.r)
    end
    if lo >= hi then
        for i = 1, n do
            out[i] = out[i] or {}
            out[i][1], out[i][2], out[i][3], out[i][4] = 0, 0, 0, 0
        end
        return out
    end
    local h = (hi - lo) / n
    for i = 1, n do
        local b0 = lo + (i - 1) * h
        local b1 = b0 + h
        local left, right = math.huge, -math.huge
        for k = 1, #lobes do
            local o = lobes[k]
            local dy = 0
            if o.y < b0 then
                dy = b0 - o.y
            elseif o.y > b1 then
                dy = o.y - b1
            end
            if dy < o.r then
                local half = sqrt(o.r * o.r - dy * dy)
                left, right = min(left, o.x - half), max(right, o.x + half)
            end
        end
        local row = out[i] or {}
        out[i] = row
        if left < right then
            row[1], row[2], row[3], row[4] = left, b0, right - left, h
        else
            row[1], row[2], row[3], row[4] = 0, b0, 0, h
        end
    end
    for i = n + 1, #out do
        out[i] = nil
    end
    return out
end

-- The same puffs on every client, each tied to a lobe: { lobe, ox, oy (shares of that lobe's radius), width,
-- height (metres at the plan radius), base (z offset of its foot), phase (0..1), shade (0..1) }. They are spread
-- over the lobes by area.
local function puffs(cloud)
    local rnd = generator(cloud.seed)
    local area = 0
    for _, lobe in ipairs(cloud.lobes) do
        area = area + lobe.rf * lobe.rf
    end
    local list = {}
    local made = 0
    for k, lobe in ipairs(cloud.lobes) do
        local share = lobe.rf * lobe.rf / area
        local count = k == #cloud.lobes and (PUFFS - made) or floor(PUFFS * share + 0.5)
        local r = cloud.radius * lobe.rf
        for i = 1, count do
            -- a third on the rim, so the edge reads as a wall; the rest fill the lobe
            local at = i % 3 == 0 and (0.82 + rnd() * 0.16) or sqrt(rnd()) * 0.85
            local a = rnd() * 2 * math.pi
            local width = r * (0.4 + rnd() * 0.34)
            list[#list + 1] = {
                lobe = k,
                ox = cos(a) * at,
                oy = sin(a) * at,
                width = width,
                height = width * (0.45 + rnd() * 0.25),
                base = -15 + rnd() * 25,
                phase = rnd(),
                shade = rnd(),
            }
        end
        made = made + count
    end
    return list
end

-- End ----------------------------------------------------------------------------------------------------------

-- Why the cloud should end now, or nil. cfg = { approach, maxLife }. "passed": the head has gone 2 * approach and
-- every lobe is clear of the target and moving away from it (a "here" cloud: just the distance); "left": every lobe
-- is outside the world box, heading out; "expired": it lived maxLife seconds.
local function finished(cloud, knots, age, lobes, cfg)
    if cfg.maxLife and age >= cfg.maxLife then
        return "expired"
    end
    local hx, hy = centre(knots, age)
    local travelled = sqrt((hx - cloud.sx) ^ 2 + (hy - cloud.sy) ^ 2)
    if travelled >= 2 * cfg.approach then
        if cloud.form == "here" or not cloud.target then
            return "passed"
        end
        local tx, ty = cloud.target.x, cloud.target.y
        local past = true
        for k = 1, #lobes do
            local o = lobes[k]
            local dx, dy = o.x - tx, o.y - ty
            if dx * dx + dy * dy <= (o.r + PASS_CLEAR) ^ 2 or dx * o.vx + dy * o.vy <= 0 then
                past = false
                break
            end
        end
        if past then
            return "passed"
        end
    end
    local out = #lobes > 0
    for k = 1, #lobes do
        local o = lobes[k]
        local outside = math.abs(o.x) - o.r > BOX or math.abs(o.y) - o.r > BOX
        if not outside or o.x * o.vx + o.y * o.vy <= 0 then
            out = false
            break
        end
    end
    if out then
        return "left"
    end
    return nil
end

return {
    K = K,
    WINDOW = WINDOW,
    FORM_S = FORM_S,
    FADE_S = FADE_S,
    FALLOFF = FALLOFF,
    BOX = BOX,
    MAX_LAG = LAGS[#LAGS] + LAG_JITTER,
    newKnots = newKnots,
    appendKnot = appendKnot,
    addKnot = addKnot,
    centre = centre,
    lobesOf = lobesOf,
    planCross = planCross,
    planHere = planHere,
    life = life,
    lobesAt = lobesAt,
    concentration = concentration,
    rows = rows,
    puffs = puffs,
    finished = finished,
}
