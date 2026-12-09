-- The wind's pure half: the strength each weather asks for, how the heading and strength drift, and GTA's own
-- wind vector rebuilt from a heading. No MTA calls: the server steps the state, every client turns it into a vector.
-- heading is in degrees, mathematical: the wind blows towards (cos heading, sin heading) in world x, y, so 45 is
-- towards +X +Y, the one direction vanilla GTA has.
local M = {}

-- GTA's wind strength for each weather id
M.TABLE = {
    [0] = 0,
    [1] = 0.25,
    [2] = 0,
    [3] = 0.2,
    [4] = 0.7,
    [5] = 0.25,
    [6] = 0,
    [7] = 0.7,
    [8] = 1,
    [9] = 0,
    [10] = 0.2,
    [11] = 0,
    [12] = 0.4,
    [13] = 0,
    [14] = 0.3,
    [15] = 0.7,
    [16] = 1,
    [17] = 0,
    [18] = 0.3,
    [19] = 1.5,
    [20] = 0,
    [21] = 0,
    [22] = 0,
}

local OFF = { 0.5, -0.3, 0.8, 0.0, -0.4, -0.8, 0.3, -0.1, -0.9, -0.5, 0.7, 0.7, 0.3, 0.7, 0.0, -0.5 }
local SCALES = { 1, 0.5, 1, 0.2, 0.4, 1, 1, 1, 1, 0.8, 0, 1, 1, 0.7, 1, 1 }

local RATE_TAU = 300 -- seconds: how long a turn of the wind lasts
local RATE_RMS = 0.0556 -- degrees a second at veer 1: about 25 degrees rms of change over 10 minutes
local RATE_CAP = 0.3 -- degrees a second
local STRENGTH_TAU = 90 -- seconds: how fast the strength follows the target

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

-- the strength a weather asks for, never below the floor
function M.target(weatherId, floor)
    return math.max(floor or 0, M.TABLE[weatherId] or 0)
end

-- a roughly normal sample (mean 0, deviation 1) from a 0..1 generator
local function normal(rng)
    local sum = 0
    for _ = 1, 12 do
        sum = sum + rng()
    end
    return sum - 6
end

-- state { heading, rate, strength } after dt seconds: the rate is a mean-reverting random walk (Ornstein-Uhlenbeck)
-- and turns the heading, the strength eases towards the target
function M.step(state, dt, target, rng, veer)
    local decay = math.exp(-dt / RATE_TAU)
    local rate = state.rate * decay + RATE_RMS * (veer or 1) * math.sqrt(1 - decay * decay) * normal(rng)
    rate = clamp(rate, -RATE_CAP, RATE_CAP)
    return {
        heading = (state.heading + rate * dt) % 360,
        rate = rate,
        strength = state.strength + (target - state.strength) * (1 - math.exp(-dt / STRENGTH_TAU)),
    }
end

-- metres a second, for the toxic cloud
function M.speed(strength, min, max)
    return min + (max - min) * clamp(strength, 0, 1)
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

-- a 0-indexed lookup into a 16 entry table, wrapping, lerped to the next entry
local function sample(tbl, i, t)
    return lerp(tbl[i % 16 + 1], tbl[(i + 1) % 16 + 1], t)
end

-- GTA SA's CWeather wind vector for a game clock in ms, turned so that heading 45 is exactly vanilla
function M.gameVector(ms, heading, strength)
    local wc = math.min(strength, 1)
    local x, y = wc * 0.7, wc * 0.7
    local slowIdx = math.floor(ms / 1024) % 16
    local slowT = 0.5 - math.cos(((ms % 1024) / 1024) * math.pi) * 0.5
    x = x + sample(OFF, slowIdx, slowT) * wc * 0.4
    y = y + sample(OFF, slowIdx + 3, slowT) * wc * 0.4
    local z = sample(OFF, slowIdx + 6, slowT) * wc * 0.2
    local gust = (wc - 0.5) * 0.4
    if gust > 0 then
        local fastIdx = math.floor(ms / 256) % 16
        local fastT = (ms % 256) / 256
        x = x + sample(OFF, fastIdx, fastT) * gust
        y = y + sample(OFF, fastIdx + 3, fastT) * gust
        z = z + sample(OFF, fastIdx + 6, fastT) * gust
    end
    local scaleIdx = math.floor(ms / 2048) % 16
    local scaleT = 0.5 - math.cos(((ms % 2048) / 2048) * math.pi) * 0.5
    local s = sample(SCALES, scaleIdx, scaleT)
    x, y, z = s * x, s * y, s * z
    local a = math.rad(heading - 45)
    local c, sn = math.cos(a), math.sin(a)
    return x * c - y * sn, x * sn + y * c, z
end

return M
