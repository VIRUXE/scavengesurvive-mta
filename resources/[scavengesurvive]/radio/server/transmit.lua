-- Player transmitters and the world's masts (server). Loaded by server/main.lua with loadstring; returns a
-- constructor that takes ctx = { db, log, devices, signal, stations, stationList, mastList, isPowered(siteId),
-- onBroadcastStopped (optional: fn(entry, reason), told after a broadcast ends, whoever ended it) }.
--
--   masts: data/masts.lua with each one's lit state, kept by mainsLitChanged, in the shape signal.sources takes.
--   antenna: an Antenna Mast lying in the world within signal.ANTENNA_NEAR of a Radio Set multiplies its reach by
--     signal.ANTENNA_BOOST. Every Antenna Mast in the world is read in one query (the items type index) at most every
--     ANTENNA_TTL_MS, when someone asks, so a placed or picked-up mast counts within a few seconds.
--   broadcast: a Radio Set in Broadcast mode sends its operator's voice and radio lines one way to every receiver
--     tuned to its frequency (chat asks radio:audience, which asks broadcasterOn). One broadcaster per frequency
--     (within 0.05 MHz), never on a station's. A broadcast ends when the operator leaves devices.REACH of the set,
--     logs out or quits (checked here every CHECK_MS), or when main.lua calls broadcastStop: the set lost its power,
--     was picked up, switched off, retuned or left Broadcast mode.
--   stations: one is on air while it has no site or its site is lit.
return function(ctx)
    local db, log, devices, signal, stations = ctx.db, ctx.log, ctx.devices, ctx.signal, ctx.stations
    local stationList, mastList = ctx.stationList or {}, ctx.mastList or {}

    local ANTENNA_TTL_MS = 5000
    local CHECK_MS = 1000
    local ANTENNAS = "SELECT x, y, z FROM items WHERE type_uname = 'AntennaMast' AND x IS NOT NULL "
        .. "AND container_id IS NULL AND holder_char_id IS NULL"

    -- site id -> lit, for the masts' and the stations' sites
    local lit = {}

    local function powered(siteId)
        local ok, on = pcall(ctx.isPowered, siteId)
        return ok and on == true
    end

    local function remember(siteId)
        if siteId and lit[siteId] == nil then
            lit[siteId] = powered(siteId)
        end
    end

    -- the masts as signal.sources takes them; the same tables every time, read-only for callers
    local masts = {}
    for _, m in ipairs(mastList) do
        remember(m.site)
        masts[#masts + 1] = {
            id = m.id,
            site = m.site,
            x = m.x,
            y = m.y,
            z = m.z,
            reach = m.reach or signal.MAST_REACH,
            lit = m.site ~= nil and lit[m.site] == true,
        }
    end
    for _, s in ipairs(stationList) do
        remember(s.site)
    end

    local function mastsList()
        return masts
    end

    local function mainsLitChanged(siteId, isLit)
        if siteId == nil then
            return
        end
        lit[siteId] = isLit == true
        for _, m in ipairs(masts) do
            if m.site == siteId then
                m.lit = lit[siteId]
            end
        end
    end

    local function stationOnAir(station)
        if not station then
            return false
        end
        if not station.site then
            return true
        end
        if lit[station.site] == nil then
            lit[station.site] = powered(station.site)
        end
        return lit[station.site] == true
    end

    local function onAirMap()
        local out = {}
        for _, s in ipairs(stationList) do
            if stationOnAir(s) then
                out[s.id] = true
            end
        end
        return out
    end

    -- Antenna Masts in the world: { { x, y, z } }, refreshed when older than ANTENNA_TTL_MS
    local antennas, antennasAt, antennasLoading = {}, nil, false

    local function antennaRefresh()
        if antennasLoading then
            return
        end
        antennasLoading = true
        db.query(ANTENNAS, {}, function(rows)
            antennasLoading = false
            antennasAt = getTickCount()
            if rows == false then
                return
            end
            local list = {}
            for _, r in ipairs(rows) do
                local x, y, z = tonumber(r.x), tonumber(r.y), tonumber(r.z)
                if x and y and z then
                    list[#list + 1] = { x = x, y = y, z = z }
                end
            end
            antennas = list
        end)
    end

    -- signal.ANTENNA_BOOST when an Antenna Mast lies within signal.ANTENNA_NEAR of x, y, z, else 1. Answers from
    -- what was last read; a stale read starts a new one for the next ask.
    local function antennaBoost(x, y, z)
        if not antennasAt or getTickCount() - antennasAt > ANTENNA_TTL_MS then
            antennaRefresh()
        end
        local here = { x = x, y = y, z = z }
        for _, a in ipairs(antennas) do
            if signal.distance(a, here) <= signal.ANTENNA_NEAR then
                return signal.ANTENNA_BOOST
            end
        end
        return 1
    end
    antennaRefresh()

    -- ref -> { ref, player, freq, x, y, z, interior, dimension, started }
    local broadcasters = {}

    local function itemIdOf(ref)
        return tonumber(tostring(ref):match("^item:(%d+)$"))
    end

    local function setReach(b)
        return devices.KINDS.set.reach * antennaBoost(b.x, b.y, b.z)
    end

    local function public(b)
        return { ref = b.ref, player = b.player, x = b.x, y = b.y, z = b.z, reach = setReach(b), freq = b.freq }
    end

    -- reason: "left" | "logout" | "quit" | "power" | "picked_up" | "off" | "retuned" | "mode" | ... (main.lua's)
    local function broadcastStop(ref, reason)
        local b = broadcasters[ref]
        if not b then
            return false
        end
        broadcasters[ref] = nil
        log.event("radio.broadcastStopped", {
            player = isElement(b.player) and b.player or nil,
            ref = b.ref,
            item_id = itemIdOf(b.ref),
            freq = b.freq,
            seconds = math.floor((getTickCount() - b.started) / 1000),
            reason = reason or "stopped",
        })
        if ctx.onBroadcastStopped then
            ctx.onBroadcastStopped(public(b), reason or "stopped")
        end
        return true
    end

    -- pos = { x, y, z, interior, dimension } of the set. Returns true, or false and a devices.TEXT key.
    local function broadcastStart(player, ref, freq, pos)
        if not isElement(player) or type(ref) ~= "string" or type(pos) ~= "table" then
            return false, "NO_RADIO"
        end
        local f = devices.parseFreq(freq)
        if not f then
            return false, "NO_RADIO"
        end
        if stations.reserved(stationList, f) then
            return false, "RESERVED"
        end
        for other, b in pairs(broadcasters) do
            if other ~= ref and devices.sameFrequency(b.freq, f) then
                return false, "BUSY"
            end
        end
        local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
        if not (x and y and z) then
            return false, "NO_RADIO"
        end
        local was = broadcasters[ref]
        if was and was.freq == f and was.player == player then
            was.x, was.y, was.z = x, y, z
            return true
        end
        if was then
            broadcastStop(ref, "retuned")
        end
        local b = {
            ref = ref,
            player = player,
            freq = f,
            x = x,
            y = y,
            z = z,
            interior = tonumber(pos.interior) or 0,
            dimension = tonumber(pos.dimension) or 0,
            started = getTickCount(),
        }
        broadcasters[ref] = b
        log.event("radio.broadcastStarted", {
            player = player,
            ref = ref,
            item_id = itemIdOf(ref),
            freq = f,
            reach = math.floor(setReach(b)),
            x = math.floor(x),
            y = math.floor(y),
            z = math.floor(z),
        })
        return true
    end

    -- the broadcaster on a frequency (within 0.05 MHz): { ref, player, x, y, z, reach, freq } or nil
    local function broadcasterOn(freq)
        local f = tonumber(freq)
        if not f then
            return nil
        end
        for _, b in pairs(broadcasters) do
            if devices.sameFrequency(b.freq, f) and isElement(b.player) then
                return public(b)
            end
        end
        return nil
    end

    local function broadcastOf(ref)
        local b = broadcasters[ref]
        return b and public(b) or nil
    end

    local function broadcastersList()
        local out = {}
        for _, b in pairs(broadcasters) do
            out[#out + 1] = public(b)
        end
        return out
    end

    -- the operator still at the set: there, in its world, within devices.REACH
    local function operatorAt(b)
        local p = b.player
        if not isElement(p) then
            return false, "quit"
        end
        if getElementInterior(p) ~= b.interior or getElementDimension(p) ~= b.dimension then
            return false, "left"
        end
        local px, py, pz = getElementPosition(p)
        if getDistanceBetweenPoints3D(px, py, pz, b.x, b.y, b.z) > devices.REACH then
            return false, "left"
        end
        return true
    end

    setTimer(function()
        local gone = {}
        for ref, b in pairs(broadcasters) do
            local ok, reason = operatorAt(b)
            if not ok then
                gone[#gone + 1] = { ref, reason }
            end
        end
        for _, g in ipairs(gone) do
            broadcastStop(g[1], g[2])
        end
    end, CHECK_MS, 0)

    local function stopFor(player, reason)
        local refs = {}
        for ref, b in pairs(broadcasters) do
            if b.player == player then
                refs[#refs + 1] = ref
            end
        end
        for _, ref in ipairs(refs) do
            broadcastStop(ref, reason)
        end
    end

    addEventHandler("playerLoggedOut", root, function()
        stopFor(source, "logout")
    end)
    addEventHandler("onPlayerQuit", root, function()
        stopFor(source, "quit")
    end)

    return {
        masts = mastsList,
        antennaBoost = antennaBoost,
        antennaRefresh = antennaRefresh,
        broadcastStart = broadcastStart,
        broadcastStop = broadcastStop,
        broadcasterOn = broadcasterOn,
        broadcastOf = broadcastOf,
        broadcasters = broadcastersList,
        stationOnAir = stationOnAir,
        onAirMap = onAirMap,
        mainsLitChanged = mainsLitChanged,
    }
end
