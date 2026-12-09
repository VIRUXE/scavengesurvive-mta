-- Broadcast stations, pure logic. A station is a frequency and a playlist that loops for ever; what it plays at
-- any moment follows from the clock alone (seconds since the Unix epoch, the server's, sent to clients as an
-- offset), so nothing about playback is stored or synced and every radio in the world is at the same second.
--
-- station = { id, name, freq, site = transmitter site id | nil (always on air), reach,
--     tracks = { { file, seconds, title } } }

-- the length of one pass of the playlist
local function cycle(station)
    local total = 0
    for _, t in ipairs(station.tracks) do
        total = total + t.seconds
    end
    return total
end

-- The track on air at `now` (seconds) and how far into it: track, offset, index. nil for an empty playlist.
local function nowPlaying(station, now)
    local total = cycle(station)
    if total <= 0 then
        return nil
    end
    local at = now % total
    for i, t in ipairs(station.tracks) do
        if at < t.seconds then
            return t, at, i
        end
        at = at - t.seconds
    end
    return nil
end

-- the station on a frequency (within 0.05 MHz), or nil
local function at(list, freq)
    for _, s in ipairs(list) do
        if math.abs(s.freq - freq) < 0.05 then
            return s
        end
    end
    return nil
end

-- Seek: the next station frequency above (dir 1) or below (dir -1) freq among those on air, wrapping round the band.
-- onAir(station) -> bool. Returns a frequency or nil when none is on air.
local function seek(list, freq, dir, onAir)
    local best, wrap
    for _, s in ipairs(list) do
        if not onAir or onAir(s) then
            local delta = (s.freq - freq) * dir
            if delta > 0.05 and (not best or delta < (best.freq - freq) * dir) then
                best = s
            end
            if not wrap or (s.freq - wrap.freq) * dir < 0 then
                wrap = s
            end
        end
    end
    local found = best or wrap
    return found and found.freq or nil
end

-- A frequency a player may not broadcast on: any station's.
local function reserved(list, freq)
    return at(list, freq) ~= nil
end

return {
    cycle = cycle,
    nowPlaying = nowPlaying,
    at = at,
    seek = seek,
    reserved = reserved,
}
