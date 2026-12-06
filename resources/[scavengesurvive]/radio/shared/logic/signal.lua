-- Radio signal, pure logic: who a transmission reaches and how well.
--
-- A transmission starts at one point with the reach of the device that sends it. Every powered mast that hears it
-- sends it on with the mast's own reach, and masts hear each other the same way, so a chain of lit masts carries a
-- handheld across the map. A receiver gets the best of all those sources. Quality runs from 1 beside the source to 0
-- at the edge of its reach; under GARBLE_BELOW text starts losing characters and voice turns to static.
local GARBLE_BELOW = 0.3
local GARBLE_MOST = 0.7 -- share of characters lost at quality 0
local UNLIMITED = math.huge

local function distance(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, (a.z or 0) - (b.z or 0)
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- 0 .. 1 for a receiver `d` metres from a source of this reach
local function quality(d, reach)
    if reach == UNLIMITED then
        return 1
    end
    if not reach or reach <= 0 or d >= reach then
        return 0
    end
    return 1 - d / reach
end

-- An aircraft's set carries further the higher it flies: reach grows by a metre for every metre above the ground
-- level given, up to double.
local function altitudeReach(reach, z, ground)
    local lift = math.max(0, (z or 0) - (ground or 0))
    return reach + math.min(reach, lift * 5)
end

-- The sources a transmission is heard from: the transmitter, then every mast it reaches directly or through other
-- masts. origin = { x, y, z, reach }, masts = { { x, y, z, reach, lit = bool } }. Returns a list of { x, y, z, reach }.
local function sources(origin, masts)
    local out = { origin }
    if origin.reach == UNLIMITED then
        return out
    end
    local taken = {}
    local grew = true
    while grew do
        grew = false
        for i, m in ipairs(masts) do
            if m.lit and not taken[i] then
                for _, s in ipairs(out) do
                    if distance(s, m) < s.reach then
                        taken[i] = true
                        out[#out + 1] = { x = m.x, y = m.y, z = m.z, reach = m.reach }
                        grew = true
                        break
                    end
                end
            end
        end
    end
    return out
end

-- the best quality a receiver at pos gets from a list of sources
local function received(pos, list)
    local best = 0
    for _, s in ipairs(list) do
        local q = quality(distance(s, pos), s.reach)
        if q > best then
            best = q
            if best >= 1 then
                break
            end
        end
    end
    return best
end

-- A line as a weak signal delivers it: under GARBLE_BELOW some characters become dots, more as quality falls.
-- seed makes the loss the same for every reader of one line at one quality step. Colour codes (#RRGGBB) are kept.
local function garble(text, q, seed)
    if q >= GARBLE_BELOW then
        return text
    end
    local share = GARBLE_MOST * (1 - q / GARBLE_BELOW)
    local state = (tonumber(seed) or 1) % 2147483647
    if state <= 0 then
        state = 1
    end
    local out, i, n = {}, 1, #text
    while i <= n do
        local c = text:sub(i, i)
        if c == "#" and text:sub(i + 1, i + 6):match("^%x%x%x%x%x%x$") then
            out[#out + 1] = text:sub(i, i + 6)
            i = i + 7
        else
            state = (state * 16807) % 2147483647
            if c ~= " " and state / 2147483647 < share then
                c = "."
            end
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

-- 0 .. 1: how loud the static bed is under a signal of this quality
local function static(q)
    if q >= GARBLE_BELOW * 2 then
        return 0
    end
    return 1 - q / (GARBLE_BELOW * 2)
end

return {
    GARBLE_BELOW = GARBLE_BELOW,
    UNLIMITED = UNLIMITED,
    MAST_REACH = 3500, -- a lit world mast
    ANTENNA_BOOST = 1.5, -- a Radio Set with an Antenna Mast beside it
    ANTENNA_NEAR = 6.0,
    distance = distance,
    quality = quality,
    altitudeReach = altitudeReach,
    sources = sources,
    received = received,
    garble = garble,
    static = static,
}
