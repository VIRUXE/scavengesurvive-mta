-- luacheck: read globals playSound playSound3D setSoundMinDistance setSoundMaxDistance setSoundPosition
-- luacheck: read globals getSoundPosition setSoundVolume setSoundEffectEnabled stopSound isElementAttached
-- What radios sound like on this client. Every switched-on, working radio near the player that plays stations and
-- is tuned to one on air plays it as a GTA 3D sound on the device (a placed radio's object, the radio in a player's
-- hand or the player, the vehicle), as the cinema plays its soundtracks: the file from the radioBase URL, sought on
-- onClientSoundStream to where the clock-only schedule (shared/logic/stations.lua) is for the server's clock, put
-- back in step when it drifts, and the next track at the end of one. Its volume follows the radio's and the signal;
-- a looping static bed (client/static.wav) rises as the signal falls (signal.static), and a receive-only radio
-- between stations plays the static alone. A radio on its earpiece is heard by its owner only, not in the world.
--
-- Where the devices come from: element data the server publishes. "radio.playing" on a player (the radio they
-- carry: { kind, freq, vol }), "radio.placed" on this resource's root (placed radios: item id -> { kind, freq,
-- vol }), "vehicles.radio" on a vehicle ({ kind, on, freq, vol, powered }: played only while on and powered); the
-- first two only while the radio works and is on, "radio.playing" only for a radio on its speaker. For the
-- local player, until "radio.playing" says otherwise, the active radio of radioStateChanged with the settings of
-- radioDevicesSent.
--
-- Radio voice: radioVoiceHeard(speaker, quality) sets how loud the speaker's voice comes through and distorts it
-- under a clear signal, with static under it; both end when the speaker stops talking.
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    if not f then
        return nil
    end
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local chunk = src and loadstring(src, chunkName)
    return chunk and chunk() or nil
end
local devices = loadFile("shared/logic/devices.lua", "=radio/devices.lua")
local signal = loadFile("shared/logic/signal.lua", "=radio/signal.lua")
local stations = loadFile("shared/logic/stations.lua", "=radio/stations.lua")
local stationList = loadFile("data/stations.lua", "=radio/data/stations.lua") or {}
local mastList = loadFile("data/masts.lua", "=radio/data/masts.lua") or {}

local TICK_MS = 500 -- the sources are looked at this often
local STEP_EVERY = 4 -- ticks between drift checks (2 s)
local TOLERANCE = 0.5 -- seconds a station may be off the clock
local MARGIN = 5 -- metres past a radio's hearing at which its sound is made or dropped
local MAX_SOURCES = 8 -- the nearest radios that play at once
local CLEAR = signal.GARBLE_BELOW * 2 -- from this quality up a station or a voice is clean
local STATIC_FILE = "client/static.wav"
local STATIC_GAIN = 0.5 -- the bed under a station at full static
local VOICE_STATIC_GAIN = 0.35
local DEFAULT_BASE = "https://radio.scavengesurvive-reborn.com/"

local clock = { offset = nil, onAir = {}, base = nil }
local own = { state = nil, list = {} } -- radioStateChanged and radioDevicesSent, for the local player's fallback
local playing = {} -- key -> { music, static, file, element, ear }
local voices = {} -- speaker -> quality, while their radio voice reaches here
local voiceStatic = nil
local ticks = 0

local function serverNow()
    return clock.offset and clock.offset + getTickCount() / 1000 or nil
end

local function base()
    local b = clock.base or getElementData(resourceRoot, "radio.base")
    return type(b) == "string" and b ~= "" and b or DEFAULT_BASE
end

local function onAir(station)
    return station.site == nil or clock.onAir[station.id] == true or clock.onAir[tostring(station.id)] == true
end

local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

-- the masts with whether their site has power now (power's own client view), read once per tick
local function litMasts()
    local lit = running("power") and exports.power:litSites() or {}
    local out = {}
    for i, m in ipairs(mastList) do
        out[i] = { x = m.x, y = m.y, z = m.z, reach = m.reach, lit = type(lit) == "table" and lit[m.site] == true }
    end
    return out
end

local function quality(s, masts, x, y, z)
    local origin = { x = s.x, y = s.y, z = s.z, reach = s.reach }
    return signal.received({ x = x, y = y, z = z }, signal.sources(origin, masts))
end

local function on(v)
    return v == true or v == 1 or v == "1"
end

local function destroy(el)
    if el and isElement(el) then
        destroyElement(el)
    end
end

local function drop(key)
    local p = playing[key]
    if p then
        destroy(p.music)
        destroy(p.static)
        playing[key] = nil
    end
end

-- where a player's radio sounds from: the radio in their hand, else the player
local function carrierOf(player)
    if running("items") then
        local obj, uname = exports.items:heldObjectOf(player)
        if obj and isElement(obj) and devices.kindOfItem(uname) then
            return obj
        end
    end
    return player
end

-- the local player's radio from the radio's own events, when the server publishes nothing on them
local function ownFallback()
    local st = own.state
    if type(st) ~= "table" or not on(st.on) or type(st.ref) ~= "string" or st.ref:sub(1, 8) == "vehicle:" then
        return nil
    end
    -- a placed radio plays from its object ("radio.placed"), never from the player
    local placed = getElementData(resourceRoot, "radio.placed")
    local id = tonumber(st.ref:match("^item:(%d+)$"))
    if id and type(placed) == "table" and (placed[id] or placed[tostring(id)]) then
        return nil
    end
    local data
    for _, e in ipairs(own.list) do
        if e.ref == st.ref then
            if not e.working then
                return nil
            end
            data = devices.data(e.data)
        end
    end
    data = data or devices.data({})
    return { kind = st.kind, freq = tonumber(st.freq) or data.freq, vol = data.vol, ear = data.ear == 1 }
end

-- every radio that may be heard: { key, element, kind, freq, vol, ear, mine }
local function candidates()
    local out = {}
    local function add(key, element, d, mine)
        if type(d) == "table" and isElement(element) and devices.KINDS[d.kind] then
            out[#out + 1] = {
                key = key,
                element = element,
                kind = d.kind,
                freq = tonumber(d.freq) or devices.FREQ_DEFAULT,
                vol = math.max(0, math.min(devices.VOL_MAX, tonumber(d.vol) or 6)),
                ear = on(d.ear),
                mine = mine,
            }
        end
    end
    local players, sawLocal = getElementsByType("player", root, true), false
    for _, p in ipairs(players) do
        sawLocal = sawLocal or p == localPlayer
    end
    if not sawLocal then
        players[#players + 1] = localPlayer
    end
    for _, p in ipairs(players) do
        local d = getElementData(p, "radio.playing")
        if p == localPlayer and type(d) ~= "table" then
            d = ownFallback()
        end
        if type(d) == "table" and (p == localPlayer or not on(d.ear)) then
            add("player:" .. tostring(p), carrierOf(p), d, p == localPlayer)
        end
    end
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        local d = getElementData(v, "vehicles.radio")
        if type(d) == "table" and on(d.on) and d.powered == true then
            add("vehicle:" .. tostring(getElementData(v, "vehicles.id") or v), v, d, false)
        end
    end
    local placed = getElementData(resourceRoot, "radio.placed")
    if type(placed) == "table" and running("items") then
        for id, d in pairs(placed) do
            local itemId = tonumber(id) or tonumber(tostring(id):match("(%d+)$"))
            local obj = itemId and exports.items:itemObject(itemId)
            if obj then
                add("item:" .. itemId, obj, d, false)
            end
        end
    end
    return out
end

local function place(sound, element, ear)
    if ear or not isElement(sound) then
        return
    end
    setElementInterior(sound, getElementInterior(element))
    setElementDimension(sound, getElementDimension(element))
    local x, y, z = getElementPosition(element)
    setElementPosition(sound, x, y, z)
    if not isElementAttached(sound) then
        attachElements(sound, element)
    end
end

local function newSound(path, c, hear, looped)
    local s
    if c.ear then
        s = playSound(path, looped)
    else
        local x, y, z = getElementPosition(c.element)
        s = playSound3D(path, x, y, z, looped)
        if s then
            setSoundMinDistance(s, math.max(1, hear * 0.15))
            setSoundMaxDistance(s, math.max(2, hear))
        end
    end
    if s then
        place(s, c.element, c.ear)
    end
    return s
end

-- the station's track at the server's clock: track, offset
local function trackNow(station)
    local now = serverNow()
    if not now then
        return nil
    end
    return stations.nowPlaying(station, now)
end

local function startMusic(p, c, station, track, hear)
    destroy(p.music)
    p.music, p.file, p.station = nil, nil, nil
    local s = newSound(base() .. track.file, c, hear, false)
    if not s then
        return
    end
    p.music, p.file, p.station = s, track.file, station
    -- the station files are constant-bitrate, so a seek into the stream lands on the right moment
    addEventHandler("onClientSoundStream", s, function(ok)
        if not ok or playing[c.key] ~= p or p.music ~= source then
            return
        end
        local t, at = trackNow(station)
        if t and t.file == p.file then
            setSoundPosition(source, at)
        end
    end)
end

local function keepInStep(p)
    if not isElement(p.music) or not p.station then
        return
    end
    local t, at = trackNow(p.station)
    if not t or t.file ~= p.file then
        return
    end
    local pos = getSoundPosition(p.music)
    if pos and pos > 0 and math.abs(pos - at) > TOLERANCE then
        setSoundPosition(p.music, at)
    end
end

-- one radio: the station's music and the static under it, both at the radio's volume and the signal's share
local function update(c, masts)
    local k = devices.KINDS[c.kind]
    local hear = devices.audible(c.kind, { vol = c.vol, ear = c.ear and 1 or nil })
    local p = playing[c.key]
    if p and p.ear ~= c.ear then -- moved between speaker and earpiece: rebuilt as the other kind of sound
        drop(c.key)
        p = nil
    end
    p = p or { ear = c.ear }
    playing[c.key] = p
    local x, y, z = getElementPosition(c.element)
    local station = stations.at(stationList, c.freq)
    local live = station and onAir(station) and serverNow() and station or nil
    local q = live and quality(live, masts, x, y, z) or 0
    local gain = c.vol / devices.VOL_MAX
    local music, hiss = 0, 0
    if live then
        music = gain * math.min(1, q / CLEAR)
        hiss = gain * signal.static(q) * STATIC_GAIN
    elseif not k.tx then
        hiss = gain * STATIC_GAIN -- a receive-only radio between stations: static alone
    end
    local track = live and q > 0 and trackNow(live) or nil
    if track then
        if not isElement(p.music) or p.file ~= track.file or p.station ~= live then
            startMusic(p, c, live, track, c.ear and 1 or hear)
        end
        if isElement(p.music) then
            setSoundVolume(p.music, music)
            place(p.music, c.element, c.ear)
        end
    elseif p.music then
        destroy(p.music)
        p.music, p.file, p.station = nil, nil, nil
    end
    if hiss > 0.01 then
        if not isElement(p.static) then
            p.static = newSound(STATIC_FILE, c, c.ear and 1 or hear, true)
        end
        if isElement(p.static) then
            setSoundVolume(p.static, hiss)
            place(p.static, c.element, c.ear)
        end
    elseif p.static then
        destroy(p.static)
        p.static = nil
    end
end

local function tick()
    ticks = ticks + 1
    local px, py, pz = getElementPosition(localPlayer)
    local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local near = {}
    for _, c in ipairs(candidates()) do
        local k = devices.KINDS[c.kind]
        if k and k.stations then
            local hear = devices.audible(c.kind, { vol = c.vol, ear = c.ear and 1 or nil })
            local x, y, z = getElementPosition(c.element)
            local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            local sameWorld = getElementInterior(c.element) == int and getElementDimension(c.element) == dim
            local inReach = c.ear and c.mine or (sameWorld and d <= hear + MARGIN)
            if inReach then
                c.d = c.ear and 0 or d
                near[#near + 1] = c
            end
        end
    end
    table.sort(near, function(a, b)
        return a.d < b.d
    end)
    local keep = {}
    local masts = #near > 0 and litMasts() or {}
    for i = 1, math.min(#near, MAX_SOURCES) do
        local c = near[i]
        keep[c.key] = true
        update(c, masts)
    end
    for key in pairs(playing) do
        if not keep[key] then
            drop(key)
        end
    end
    if ticks % STEP_EVERY == 0 then
        for _, p in pairs(playing) do
            keepInStep(p)
        end
    end
end

-- the static under radio voices: as loud as the worst signal of anyone heard now
local function updateVoiceStatic()
    local worst = nil
    for speaker, q in pairs(voices) do
        if not isElement(speaker) then
            voices[speaker] = nil
        elseif not worst or q < worst then
            worst = q
        end
    end
    local level = worst and signal.static(worst) * VOICE_STATIC_GAIN or 0
    if level > 0.01 then
        if not isElement(voiceStatic) then
            voiceStatic = playSound(STATIC_FILE, true)
        end
        if isElement(voiceStatic) then
            setSoundVolume(voiceStatic, level)
        end
    else
        destroy(voiceStatic)
        voiceStatic = nil
    end
end

local function voiceEnded(speaker)
    if voices[speaker] == nil then
        return
    end
    voices[speaker] = nil
    if isElement(speaker) then
        setSoundVolume(speaker, 1)
        setSoundEffectEnabled(speaker, "distortion", false)
    end
    updateVoiceStatic()
end

addEventHandler("radioVoiceHeard", root, function(speaker, q)
    if not isElement(speaker) or getElementType(speaker) ~= "player" or speaker == localPlayer then
        return
    end
    q = math.max(0, math.min(1, tonumber(q) or 0))
    voices[speaker] = q
    setSoundVolume(speaker, 0.35 + 0.65 * q)
    setSoundEffectEnabled(speaker, "distortion", q < CLEAR)
    updateVoiceStatic()
end)

addEventHandler("onClientPlayerVoiceStop", root, function()
    voiceEnded(source)
end)

addEventHandler("onClientPlayerQuit", root, function()
    voiceEnded(source)
end)

addEventHandler("radioClockSent", root, function(now, air, url)
    now = tonumber(now)
    if now then
        clock.offset = now - getTickCount() / 1000
    end
    clock.onAir = type(air) == "table" and air or {}
    if type(url) == "string" and url ~= "" then
        clock.base = url
    end
end)

addEventHandler("radioStateChanged", root, function(state)
    own.state = type(state) == "table" and state or false
end)

addEventHandler("radioDevicesSent", root, function(list)
    own.list = type(list) == "table" and list or {}
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(tick, TICK_MS, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for key in pairs(playing) do
        drop(key)
    end
    for speaker in pairs(voices) do
        voiceEnded(speaker)
    end
    destroy(voiceStatic)
end)
