-- luacheck: globals canTransmit audience frequencyOf devicesOf kindOfVehicle deviceData garble
-- luacheck: read globals removeElementData
-- Radio hardware on the server (the port's own; upstream had one free radio per character). shared/logic/devices.lua
-- has the kinds and the rules, signal.lua the reach, stations.lua the schedule, server/transmit.lua the masts, the
-- Antenna Mast and the Radio Set's broadcasts.
--
--   Each player's radios ("yours"): a radio item anywhere on them (hand, pockets, bag), the radio of the vehicle they
--   sit in (exports.vehicles:radioState) and a placed one within devices.REACH. Kept per player and read again on
--   spawn, item moves, vehicle enter and exit and every SCAN_MS (one query on the items type index per player, one
--   for every placed radio in the world); never per frame.
--   Settings live on the device: items.data (the held one through exports.items:updateHeldData, any other with an
--   optimistic write that only lands on the data it was read with) or vehicles.radio (exports.vehicles:radioWrite).
--   A Tool Battery goes in and out as the Flood Light's does; every devices.TICK_MS the switched-on battery radios
--   draw their charge in one radio_drain call and those that run flat switch off.
--   chat asks canTransmit and audience for /r, radio mode and radio voice; the HUD and panel get radioStateChanged,
--   radioDevicesSent, radioClockSent and radioVoiceHeard.
--   What every client's audio plays is published as element data (broadcast, only on change): "radio.placed" on
--   resourceRoot (item id -> { kind, freq, vol } for every working, switched-on placed radio that plays stations)
--   and "radio.playing" on each player (their working, switched-on carried radio on its speaker: { kind, freq, vol }).
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()

-- a file of this resource run as a chunk; optional ones answer nil while missing
local function loadFile(path, name, optional)
    local f = fileExists(path) and fileOpen(path, true)
    if not f then
        assert(optional, "radio: missing " .. path)
        return nil
    end
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, name))()
end

local devices = loadFile("shared/logic/devices.lua", "=radio/devices.lua")
local signal = loadFile("shared/logic/signal.lua", "=radio/signal.lua")
local stations = loadFile("shared/logic/stations.lua", "=radio/stations.lua")
local stationList = loadFile("data/stations.lua", "=radio/data/stations.lua", true) or {}
local mastList = loadFile("data/masts.lua", "=radio/data/masts.lua", true) or {}

local SCAN_MS = 5000 -- every player's radios and the placed ones are read again this often
local STATE_MS = 2000 -- the active radio's signal is worked out again (no query) this often
local FRESH_MS = 1500 -- a setting change trusts a list read this recently, else reads it again first
local SLACK = 1.5 -- metres over devices.REACH a placed radio still counts as in reach
local VOICE_STALE_MS = 1500 -- a speaker chat stopped asking about is heard no more

-- lang:begin
local TEXT = {
    USAGE = "Usage: /freq <%.1f-%.1f> (now %.2f)",
    NO_TOOL_BATTERY = "You need a Tool Battery in your hands, pockets or bag",
    NO_BATTERY_IN = "There is no battery in it",
    NO_ROOM = "No room for the Tool Battery: free your hands or make room in your pockets",
    CHANGED = "Someone changed the radio meanwhile: try again",
}
-- lang:end

local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function isPowered(siteId)
    return siteId ~= nil and running("power") and exports.power:isPowered(siteId) == true
end

local ready = db.connect("radio")

-- player -> true once client/main.lua has started and asked for its radios (radioDevicesRequested): a client still
-- downloading this resource has no handlers yet, so nothing is sent to it before then
local started = {}

local function tell(player, name, ...)
    if started[player] and isElement(player) then
        triggerClientEvent(player, name, player, ...)
    end
end

-- server/transmit.lua (masts, antenna, broadcasts); a stand-in that does nothing while it is missing
local transmit
do
    local stub = {
        masts = function()
            return {}
        end,
        antennaBoost = function()
            return 1
        end,
        broadcastStart = function()
            return false, "NO_RADIO"
        end,
        broadcastStop = function()
            return false
        end,
        broadcasterOn = function()
            return nil
        end,
        stationOnAir = function(s)
            return s ~= nil and s.site == nil
        end,
        onAirMap = function()
            return {}
        end,
        mainsLitChanged = function() end,
    }
    local ctor = loadFile("server/transmit.lua", "=radio/transmit.lua", true)
    transmit = type(ctor) == "function"
            and ctor({
                db = db,
                log = log,
                devices = devices,
                signal = signal,
                stations = stations,
                stationList = stationList,
                mastList = mastList,
                isPowered = isPowered,
            })
        or {}
    for k, fn in pairs(stub) do
        if type(transmit[k]) ~= "function" then
            transmit[k] = fn
        end
    end
end

-- the radio item types, for SQL (constants, never placeholders) and the battery ones the drain reads
local UNAMES, BATTERY_UNAMES
do
    local all, bat = {}, {}
    for uname, kind in pairs(devices.ITEM_KIND) do
        all[#all + 1] = "'" .. uname .. "'"
        if devices.KINDS[kind].power == "battery" then
            bat[#bat + 1] = "'" .. uname .. "'"
        end
    end
    table.sort(all)
    table.sort(bat)
    UNAMES, BATTERY_UNAMES = table.concat(all, ", "), table.concat(bat, ", ")
end

-- on the character: held or worn, in their inventory, or in a container whose item they hold or wear (the bag)
local ON_CHARACTER = " FROM items i LEFT JOIN containers c ON c.id = i.container_id "
    .. "LEFT JOIN items o ON o.id = c.owner_item_id "
    .. "WHERE (i.holder_char_id = ? OR c.owner_char_id = ? OR o.holder_char_id = ?) AND i.type_uname "
local CARRIED_SQL = "SELECT i.id, i.type_uname AS uname, i.data, i.holder_kind AS kind"
    .. ON_CHARACTER
    .. "IN ("
    .. UNAMES
    .. ")"
local BATTERY_SQL = "SELECT i.id, i.data, i.holder_kind AS kind"
    .. ON_CHARACTER
    .. "= '"
    .. devices.BATTERY_UNAME
    .. "' ORDER BY i.id"
local PLACED_SQL = "SELECT id, type_uname AS uname, data, x, y, z, interior, dimension FROM items "
    .. "WHERE type_uname IN ("
    .. UNAMES
    .. ") AND x IS NOT NULL AND container_id IS NULL AND holder_char_id IS NULL"
local GENERATORS_SQL = "SELECT data, x, y, z, interior, dimension FROM items WHERE type_uname = 'Generator' "
    .. "AND x IS NOT NULL AND container_id IS NULL AND holder_char_id IS NULL"
local PLACED_UPDATE_SQL = "UPDATE items SET data = ? WHERE id = ? AND IFNULL(data, '') = ? AND x IS NOT NULL "
    .. "AND container_id IS NULL AND holder_char_id IS NULL"
local CARRIED_UPDATE_SQL = "UPDATE items i LEFT JOIN containers c ON c.id = i.container_id "
    .. "LEFT JOIN items o ON o.id = c.owner_item_id SET i.data = ? "
    .. "WHERE i.id = ? AND IFNULL(i.data, '') = ? AND i.x IS NULL "
    .. "AND (i.holder_kind IS NULL OR i.holder_kind <> 'held') "
    .. "AND (i.holder_char_id = ? OR c.owner_char_id = ? OR o.holder_char_id = ?)"
local DRAIN_SQL = "SELECT id, type_uname AS uname, data FROM items WHERE type_uname IN ("
    .. BATTERY_UNAMES
    .. ") "
    .. "AND (JSON_VALUE(data, '$.on') = 1 OR JSON_VALUE(data, '$[0].on') = 1)"

-- Data -----------------------------------------------------------------------------------------------------

local function decode(data)
    if type(data) == "table" then
        return data
    end
    if type(data) ~= "string" or data == "" then
        return {}
    end
    local t = fromJSON(data)
    return type(t) == "table" and t or {}
end

local function raw(data)
    return (type(data) == "string") and data or ""
end

local function encode(t)
    return toJSON(t, true):sub(2, -2)
end

local function first(data)
    return (type(data) == "table" and type(data[1]) == "table") and data[1] or (type(data) == "table" and data or {})
end

-- the stored table: the item's other keys kept, the device state written over them, the memories as a full list
-- (a list with holes would come back from JSON as string keys)
local function stored(orig, d)
    local out = {}
    for k, v in pairs(first(orig)) do
        if type(k) == "string" then
            out[k] = v
        end
    end
    out.on, out.freq, out.vol, out.battery, out.ear, out.mode = d.on, d.freq, d.vol, d.battery, d.ear, d.mode
    local mem = {}
    for i = 1, devices.MEMORIES do
        mem[i] = d.mem[i] or false
    end
    out.mem = mem
    return out
end

local function copyData(d)
    local mem = {}
    for i = 1, devices.MEMORIES do
        mem[i] = d.mem[i]
    end
    return { on = d.on, freq = d.freq, vol = d.vol, battery = d.battery, ear = d.ear, mode = d.mode, mem = mem }
end

local function itemId(ref)
    return tonumber(tostring(ref):match("^item:(%d+)$"))
end

-- the ids a log event of this device carries
local function fields(player, d, extra)
    extra = extra or {}
    extra.player = player
    extra.item_id = d.id
    extra.vehicle_id = d.vid
    extra.device = d.kind
    return extra
end

local function refuse(player, key, arg)
    tell(player, "radioRefused", key, arg or false)
end

-- a line in the chat in the player's language (commands and battery work, which no panel shows)
local function say(player, key, ...)
    if isElement(player) then
        local text = devices.TEXT[key] or TEXT[key] or key
        outputChatBox(" >  " .. lang.formatFor(player, text, ...), player, 255, 255, 0)
    end
end

-- Devices ----------------------------------------------------------------------------------------------------
-- A device: { ref, kind, where = "held" | "carried" | "placed" | "vehicle", id (item) | vid (vehicle db id),
-- data (devices.data), orig (the stored table), raw (the stored text, items only), x, y, z, interior, dimension
-- (placed), vehicle (element), supply (placed set), powered (vehicle), working, code }.

local reg = {} -- player -> { list, lastRef, at (tick of the last read), sentList, sentState, timer }
local placed = {} -- item id -> device: every radio lying in the world, shared by the lists that hold it

local function judge(d, interior)
    local ok, code = devices.working(d.kind, d.data, {
        supply = d.supply == true,
        vehiclePower = d.powered == true,
        interior = interior or d.interior or 0,
    })
    d.working = ok == true
    d.code = (not ok) and code or nil
end

-- where a device is: x, y, z, interior, dimension (a carried one is where its owner is)
local function devicePos(d, owner)
    if d.where == "placed" then
        return d.x, d.y, d.z, d.interior or 0, d.dimension or 0
    end
    local e = (d.where == "vehicle" and isElement(d.vehicle)) and d.vehicle or owner
    if not isElement(e) then
        return nil
    end
    local x, y, z = getElementPosition(e)
    return x, y, z, getElementInterior(e), getElementDimension(e)
end

local function vehicleDevice(v)
    if not isElement(v) or not running("vehicles") then
        return nil
    end
    local st = exports.vehicles:radioState(v)
    if type(st) ~= "table" or not devices.KINDS[st.kind] or not tonumber(st.id) then
        return nil
    end
    local orig = type(st.data) == "table" and st.data or {}
    return {
        ref = "vehicle:" .. tonumber(st.id),
        kind = st.kind,
        where = "vehicle",
        vid = tonumber(st.id),
        vehicle = v,
        data = devices.data(orig),
        orig = orig,
        powered = st.powered == true,
    }
end

-- a placed set's supply: a running Generator within devices.SUPPLY_REACH, or a lit mains site whose room holds it
local function generatorRunning(data)
    local m = first(decode(data)).machine
    return type(m) == "table" and tonumber(m.running) == 1 and (tonumber(m.fuel) or 0) > 0
end

local function supplied(d, gens, sites)
    for _, g in ipairs(gens) do
        if
            (tonumber(g.interior) or 0) == d.interior
            and (tonumber(g.dimension) or 0) == d.dimension
            and getDistanceBetweenPoints3D(g.x, g.y, g.z, d.x, d.y, d.z) <= devices.SUPPLY_REACH
            and generatorRunning(g.data)
        then
            return true
        end
    end
    for _, s in ipairs(sites) do
        local r = s.room
        if
            r
            and (s.interior or 0) == d.interior
            and (s.dimension or 0) == d.dimension
            and d.x >= r[1]
            and d.x <= r[4]
            and d.y >= r[2]
            and d.y <= r[5]
            and d.z >= r[3]
            and d.z <= r[6]
            and isPowered(s.id)
        then
            return true
        end
    end
    return false
end

-- every device holding this ref (the lists and the placed map) takes the data just written
local function sync(ref, orig, text)
    local function take(d)
        if d.ref == ref then
            d.orig, d.data = orig, devices.data(orig)
            if text then
                d.raw = text
            end
        end
    end
    for _, r in pairs(reg) do
        for _, d in ipairs(r.list) do
            take(d)
        end
    end
    local id = itemId(ref)
    if id and placed[id] then
        take(placed[id])
    end
end

-- Reading the lists ------------------------------------------------------------------------------------------

-- The radio a player talks on and sees on the HUD: of the radios that are theirs and switched on, the one that was
-- on first (r.onSeq: ref -> the order it was first seen on, forgotten when it goes off or stops being theirs).
-- Carrying a second radio never moves the talk radio; switching the first one off hands it to the next.
local function talkOf(player)
    local r = reg[player]
    if not r or #r.list == 0 then
        return nil
    end
    r.onSeq, r.onCount = r.onSeq or {}, r.onCount or 0
    local seen, best = {}, nil
    for _, d in ipairs(r.list) do
        if d.data.on == 1 then
            seen[d.ref] = true
            if not r.onSeq[d.ref] then
                r.onCount = r.onCount + 1
                r.onSeq[d.ref] = r.onCount
            end
            if not best or r.onSeq[d.ref] < r.onSeq[best.ref] then
                best = d
            end
        end
    end
    for ref in pairs(r.onSeq) do
        if not seen[ref] then
            r.onSeq[ref] = nil
        end
    end
    return best
end

-- the talk radio, or with none switched on the radio R opens (devices.active)
local function activeOf(player)
    local r = reg[player]
    if not r or #r.list == 0 then
        return nil
    end
    local talk = talkOf(player)
    if talk then
        return talk
    end
    local view = {}
    for i, d in ipairs(r.list) do
        view[i] = { ref = d.ref, kind = d.kind, on = d.data.on == 1, vehicle = d.where == "vehicle", dev = d }
    end
    local a = devices.active(view, r.lastRef)
    return a and a.dev or nil
end

-- what the client gets of a list
local function publicList(r, talk)
    local out = {}
    for i, d in ipairs(r and r.list or {}) do
        out[i] = { ref = d.ref, kind = d.kind, data = copyData(d.data), working = d.working, code = d.code }
        out[i].vehicle = d.where == "vehicle"
        out[i].tune = devices.canTune(d.kind, d.where) == true
        out[i].talk = talk ~= nil and talk.ref == d.ref
    end
    return out
end

local function sendDevices(player, open)
    local r = reg[player]
    if not r or not isElement(player) then
        return
    end
    local list = publicList(r, talkOf(player))
    r.sentList = toJSON(list)
    tell(player, "radioDevicesSent", list, open == true)
end

-- the signal a radio gets from what is on its frequency: a broadcaster, else a station on air; with neither, a
-- radio that transmits is on a free channel and shows full bars (1), one that only receives gets nothing (0)
local function qualityAt(d, owner)
    local x, y, z = devicePos(d, owner)
    if not x then
        return 0
    end
    local pos = { x = x, y = y, z = z }
    local masts = transmit.masts()
    local b = transmit.broadcasterOn(d.data.freq)
    if b and b.ref ~= d.ref then
        return signal.received(pos, signal.sources({ x = b.x, y = b.y, z = b.z, reach = b.reach }, masts))
    end
    local st = devices.KINDS[d.kind].stations and stations.at(stationList, d.data.freq)
    if st and transmit.stationOnAir(st) then
        return signal.received(pos, signal.sources({ x = st.x, y = st.y, z = st.z, reach = st.reach }, masts))
    end
    return devices.KINDS[d.kind].tx and 1 or 0
end

local function stateOf(player)
    local a = activeOf(player)
    if not a then
        return false
    end
    if a.where == "held" or a.where == "carried" then
        judge(a, getElementInterior(player))
    end
    local battery = nil
    if devices.KINDS[a.kind].power == "battery" then
        battery = devices.percent(a.data.battery or 0)
    end
    local q = a.working and qualityAt(a, player) or 0
    return { ref = a.ref, kind = a.kind, on = a.working, freq = a.data.freq, battery = battery, quality = q }
end

-- What the clients' audio plays (see the top): a radio is published while it works, is switched on, plays stations
-- and is on its speaker. Each value is set only when it changed.
local function audible(d)
    return d.working and d.data.on == 1 and devices.KINDS[d.kind].stations and d.data.ear ~= 1
end

local placedKey = nil
local function publishPlaced()
    local out, keys = {}, {}
    for id, d in pairs(placed) do
        if audible(d) then
            out[id] = { kind = d.kind, freq = d.data.freq, vol = d.data.vol }
            keys[#keys + 1] = string.format("%d:%s:%.2f:%d", id, d.kind, d.data.freq, d.data.vol)
        end
    end
    table.sort(keys)
    local key = table.concat(keys, ",")
    if key ~= placedKey then
        placedKey = key
        setElementData(resourceRoot, "radio.placed", out, "broadcast", "deny")
    end
end

local function publishPlaying(player)
    local r = reg[player]
    if not r or not isElement(player) then
        return
    end
    local pick = nil
    local a = activeOf(player)
    if a and (a.where == "held" or a.where == "carried") and audible(a) then
        pick = a
    else
        for _, d in ipairs(r.list) do
            if (d.where == "held" or d.where == "carried") and audible(d) then
                pick = d
                break
            end
        end
    end
    local key = pick and string.format("%s:%.2f:%d", pick.kind, pick.data.freq, pick.data.vol) or "none"
    if key == r.playingKey then
        return
    end
    r.playingKey = key
    if pick then
        local t = { kind = pick.kind, freq = pick.data.freq, vol = pick.data.vol }
        setElementData(player, "radio.playing", t, "broadcast", "deny")
    else
        removeElementData(player, "radio.playing")
    end
end

-- radioStateChanged and radioDevicesSent, each only when it differs from what the client has
local function push(player)
    local r = reg[player]
    if not r or not isElement(player) then
        return
    end
    local list = publicList(r, talkOf(player))
    local listKey = toJSON(list)
    if listKey ~= r.sentList then
        r.sentList = listKey
        tell(player, "radioDevicesSent", list, false)
    end
    local st = stateOf(player)
    local key = st
            and string.format(
                "%s|%s|%.2f|%s|%s|%d",
                st.ref,
                tostring(st.on),
                st.freq,
                tostring(st.battery),
                st.kind,
                math.floor(st.quality * 20 + 0.5)
            )
        or "none"
    if key ~= r.sentState then
        r.sentState = key
        tell(player, "radioStateChanged", st)
    end
    publishPlaying(player)
end

-- A Radio Set in Broadcast mode goes on air when it works and someone is at it; off air when it stops working.
local function reconcileBroadcast(d, player)
    if d.kind ~= "set" then
        return
    end
    local b = transmit.broadcasterOn(d.data.freq)
    local mine = b and b.ref == d.ref
    local want = d.working and d.data.mode == "broadcast"
    if not want then
        transmit.broadcastStop(d.ref, d.working and "mode" or "power")
    elseif not mine and not b and isElement(player) then
        -- the operator stands at the set (transmit stops a broadcast whose operator walks off)
        local px, py, pz = getElementPosition(player)
        if getDistanceBetweenPoints3D(px, py, pz, d.x, d.y, d.z) > devices.REACH then
            return
        end
        transmit.broadcastStart(player, d.ref, d.data.freq, {
            x = d.x,
            y = d.y,
            z = d.z,
            interior = d.interior,
            dimension = d.dimension,
        })
    end
end

-- Reads the player's radios again; cb(ok) once the list is current.
local function refresh(player, cb)
    local r = reg[player]
    local cid = r and isElement(player) and exports.character:getCharacterId(player)
    if not cid then
        if r then
            r.list = {}
            push(player)
        end
        if cb then
            cb(false)
        end
        return
    end
    db.query(CARRIED_SQL, { cid, cid, cid }, function(rows)
        if not isElement(player) or reg[player] ~= r then
            return
        end
        if rows == false then
            if cb then
                cb(false)
            end
            return
        end
        local list = {}
        local interior = getElementInterior(player)
        local vd = vehicleDevice(getPedOccupiedVehicle(player))
        if vd then
            list[#list + 1] = vd
        end
        local held = exports.items:getHeld(player)
        for _, row in ipairs(rows) do
            local kind = devices.kindOfItem(row.uname)
            local id = tonumber(row.id)
            if kind and id then
                local d = { ref = "item:" .. id, kind = kind, id = id, where = "carried", raw = raw(row.data) }
                local orig = decode(row.data)
                if row.kind == "held" and type(held) == "table" and tonumber(held.id) == id then
                    d.where = "held"
                    orig = decode(held.data)
                end
                d.orig, d.data = orig, devices.data(orig)
                list[#list + 1] = d
            end
        end
        local px, py, pz = getElementPosition(player)
        local dim = getElementDimension(player)
        for _, d in pairs(placed) do
            if
                d.interior == interior
                and d.dimension == dim
                and getDistanceBetweenPoints3D(px, py, pz, d.x, d.y, d.z) <= devices.REACH + SLACK
            then
                list[#list + 1] = d
            end
        end
        for _, d in ipairs(list) do
            if d.where ~= "placed" then
                judge(d, d.where == "vehicle" and getElementInterior(d.vehicle) or interior)
            end
        end
        r.list, r.at = list, getTickCount()
        for _, d in ipairs(list) do
            if d.where == "placed" then
                reconcileBroadcast(d, player)
            end
        end
        push(player)
        if cb then
            cb(true)
        end
    end)
end

-- a refresh soon, once however many reasons arrive together
local function refreshSoon(player)
    local r = reg[player]
    if not r or (r.timer and isTimer(r.timer)) then
        return
    end
    r.timer = setTimer(function()
        r.timer = nil
        refresh(player)
    end, 300, 1)
end

-- Reads every radio lying in the world (and, when a set is among them, the Generators) again; cb() after.
local scanning = false
local function scan(cb)
    if scanning then
        return cb and cb()
    end
    scanning = true
    db.query(PLACED_SQL, {}, function(rows)
        if rows == false then
            scanning = false
            return cb and cb()
        end
        local function finish(gens)
            local sites = running("power") and exports.power:getSites() or {}
            sites = type(sites) == "table" and sites or {}
            local seen = {}
            for _, row in ipairs(rows) do
                local id = tonumber(row.id)
                local kind = devices.kindOfItem(row.uname)
                if id and kind then
                    seen[id] = true
                    local d = placed[id] or { ref = "item:" .. id, id = id, where = "placed" }
                    placed[id] = d
                    d.kind = kind
                    d.raw = raw(row.data)
                    d.orig = decode(row.data)
                    d.data = devices.data(d.orig)
                    d.x, d.y, d.z = tonumber(row.x), tonumber(row.y), tonumber(row.z)
                    d.interior, d.dimension = tonumber(row.interior) or 0, tonumber(row.dimension) or 0
                    d.supply = devices.KINDS[kind].power == "supply" and supplied(d, gens, sites) or false
                    judge(d)
                    if not d.working or d.data.mode ~= "broadcast" then
                        reconcileBroadcast(d)
                    end
                end
            end
            for id, d in pairs(placed) do
                if not seen[id] then
                    placed[id] = nil
                    transmit.broadcastStop(d.ref, "picked_up")
                end
            end
            publishPlaced()
            scanning = false
            if cb then
                cb()
            end
        end
        for _, row in ipairs(rows) do
            if devices.kindOfItem(row.uname) == "set" then
                return db.query(GENERATORS_SQL, {}, function(gens)
                    finish(gens or {})
                end)
            end
        end
        finish({})
    end)
end

-- the stations on air, sent to every client when they change (and to each on spawn)
local onAirKey = nil
local function onAirNow()
    local map = transmit.onAirMap()
    local keys = {}
    for id in pairs(type(map) == "table" and map or {}) do
        keys[#keys + 1] = tostring(id)
    end
    table.sort(keys)
    return map, table.concat(keys, ",")
end

-- to one player, or (nil) to every client whose radio scripts are running
local function sendClock(to)
    local map, key = onAirNow()
    onAirKey = key
    local base = get("radioBase")
    base = type(base) == "string" and base or false
    if to then
        return tell(to, "radioClockSent", os.time(), map, base)
    end
    local list = {}
    for p in pairs(started) do
        if isElement(p) then
            list[#list + 1] = p
        end
    end
    if #list > 0 then
        triggerClientEvent(list, "radioClockSent", resourceRoot, os.time(), map, base)
    end
end

local function clockCheck()
    local _, key = onAirNow()
    if key ~= onAirKey then
        sendClock()
    end
end

local function refreshAll()
    scan(function()
        for p in pairs(reg) do
            if isElement(p) then
                refresh(p)
            end
        end
        clockCheck()
    end)
end

-- Transmitting and hearing ------------------------------------------------------------------------------------

-- The radio the player talks on: the active one if it works and transmits, else another of theirs that does.
-- Returns the device, or nil and a devices.TEXT key.
local function transmitter(player)
    local r = reg[player]
    if not r or #r.list == 0 then
        return nil, "NO_RADIO"
    end
    local interior = getElementInterior(player)
    local px, py, pz = getElementPosition(player)
    local function still(d)
        if d.where == "vehicle" then
            return getPedOccupiedVehicle(player) == d.vehicle
        elseif d.where == "placed" then
            return placed[d.id] == d and getDistanceBetweenPoints3D(px, py, pz, d.x, d.y, d.z) <= devices.REACH + SLACK
        end
        judge(d, interior)
        return true
    end
    local function usable(d)
        return d.working and devices.KINDS[d.kind].tx and still(d)
    end
    local a = activeOf(player)
    if a and usable(a) then
        return a
    end
    -- the talk radio cannot send (a Boombox, a dead battery): the next one that was switched on and can
    local nextOne
    for _, d in ipairs(r.list) do
        local seq = r.onSeq and r.onSeq[d.ref]
        if seq and usable(d) and (not nextOne or seq < r.onSeq[nextOne.ref]) then
            nextOne = d
        end
    end
    if nextOne then
        return nextOne
    end
    if a and a.working then
        return nil, "NO_TRANSMIT"
    end
    return nil, (a and a.code) or "NO_RADIO"
end

-- where a transmission from this device starts and how far it carries
local function originOf(d, player)
    local b = transmit.broadcasterOn(d.data.freq)
    local x, y, z, _, dim = devicePos(d, player)
    if b and b.ref == d.ref then
        return { x = b.x, y = b.y, z = b.z, reach = b.reach }, dim
    end
    local k = devices.KINDS[d.kind]
    local reach = k.reach
    if k.altitude then
        reach = signal.altitudeReach(reach, z, 0) -- no ground height on the server: above sea level
    end
    if d.kind == "set" then
        reach = reach * (tonumber(transmit.antennaBoost(x, y, z)) or 1)
    end
    return { x = x, y = y, z = z, reach = reach }, dim
end

-- every working radio tuned to freq: ref -> { d, x, y, z, interior, dimension, owners = { player = true } }
local function listeners(freq)
    local out = {}
    local function add(d, owner)
        if not d.working or not devices.sameFrequency(d.data.freq, freq) then
            return
        end
        local e = out[d.ref]
        if not e then
            local x, y, z, int, dim = devicePos(d, owner)
            if not x then
                return
            end
            e = { d = d, x = x, y = y, z = z, interior = int, dimension = dim, owners = {} }
            out[d.ref] = e
        end
        if owner then
            e.owners[owner] = true
        end
    end
    for p, r in pairs(reg) do
        if isElement(p) then
            for _, d in ipairs(r.list) do
                add(d, p)
            end
        end
    end
    for _, d in pairs(placed) do
        add(d)
    end
    -- parked vehicles left with the radio on (occupants have it in their own list already)
    for _, v in ipairs(getElementsByType("vehicle")) do
        local t = getElementData(v, "vehicles.radio")
        if
            type(t) == "table"
            and (t.on == 1 or t.on == true)
            and t.powered == true
            and devices.sameFrequency(tonumber(t.freq), freq)
            and not getVehicleOccupant(v, 0)
        then
            local d = vehicleDevice(v)
            if d and not out[d.ref] then
                judge(d, getElementInterior(v))
                add(d)
            end
        end
    end
    return out
end

-- radioVoiceHeard: each listener of a talking speaker told how well they hear them, and 0 once they no longer do
local voice = {} -- speaker -> { heard = { listener = quality }, at = tick }

local function voiceUpdate(speaker, list)
    local v = voice[speaker] or { heard = {} }
    voice[speaker] = v
    v.at = getTickCount()
    local now = {}
    for _, e in ipairs(list) do
        now[e.player] = true
        local was = v.heard[e.player]
        if not was or math.abs(was - e.quality) >= 0.05 then
            v.heard[e.player] = e.quality
            tell(e.player, "radioVoiceHeard", speaker, e.quality)
        end
    end
    for o in pairs(v.heard) do
        if not now[o] then
            v.heard[o] = nil
            tell(o, "radioVoiceHeard", speaker, 0)
        end
    end
end

local function voiceEnd(speaker)
    local v = voice[speaker]
    voice[speaker] = nil
    if not v then
        return
    end
    for o in pairs(v.heard) do
        tell(o, "radioVoiceHeard", speaker, 0)
    end
end

-- Exports --------------------------------------------------------------------------------------------------

-- chat: whether the player can talk on the radio now: true, nil, freq; or false, a devices.TEXT key (and the
-- frequency when someone else holds it with a broadcast)
function canTransmit(player)
    if not isElement(player) then
        return false, "NO_RADIO"
    end
    local d, code = transmitter(player)
    if not d then
        return false, code
    end
    local b = transmit.broadcasterOn(d.data.freq)
    if b and b.ref ~= d.ref then
        return false, "BUSY", d.data.freq
    end
    return true, nil, d.data.freq
end

-- chat: who hears the player on the radio: { { player, quality } }, everyone whose working radio is tuned to the
-- speaker's and gets a signal, and whoever stands within earshot of such a radio; the speaker left out. forVoice
-- (optional): the voice refresh asks, so the listeners' clients are told (radioVoiceHeard).
function audience(player, forVoice)
    local out = {}
    local d = isElement(player) and transmitter(player) or nil
    if d then
        local b = transmit.broadcasterOn(d.data.freq)
        if b and b.ref ~= d.ref then
            d = nil
        end
    end
    if d then
        local origin, dim = originOf(d, player)
        local sources = signal.sources(origin, transmit.masts())
        local best = {}
        for ref, e in pairs(listeners(d.data.freq)) do
            if ref ~= d.ref and e.dimension == dim then
                local q = signal.received({ x = e.x, y = e.y, z = e.z }, sources)
                if q > 0 then
                    for o in pairs(e.owners) do
                        best[o] = math.max(best[o] or 0, q)
                    end
                    local radius = devices.audible(e.d.kind, e.d.data)
                    if radius > 0 then
                        for o in pairs(reg) do
                            if
                                isElement(o)
                                and getElementDimension(o) == e.dimension
                                and getElementInterior(o) == e.interior
                            then
                                local ox, oy, oz = getElementPosition(o)
                                if getDistanceBetweenPoints3D(ox, oy, oz, e.x, e.y, e.z) <= radius then
                                    best[o] = math.max(best[o] or 0, q)
                                end
                            end
                        end
                    end
                end
            end
        end
        best[player] = nil
        for o, q in pairs(best) do
            if isElement(o) then
                out[#out + 1] = { player = o, quality = q }
            end
        end
    end
    if forVoice and isElement(player) then
        voiceUpdate(player, out)
    end
    return out
end

-- the frequency the player talks on, else the one their active radio is switched on to, else false
function frequencyOf(player)
    if not isElement(player) then
        return false
    end
    local d = transmitter(player)
    if d then
        return d.data.freq
    end
    local a = activeOf(player)
    return (a and a.data.on == 1) and a.data.freq or false
end

-- the player's radios: { { ref, kind, data, working, code, vehicle } }
function devicesOf(player)
    return publicList(isElement(player) and reg[player] or nil)
end

-- vehicles: the kind of radio set a vehicle type carries (design: hud's dashboardDesign of it), nil for none
function kindOfVehicle(uname, design)
    return devices.kindOfVehicle(uname, design) or false -- false: no radio (nil is a call that failed)
end

-- vehicles: a device's stored state as a plain table, every field valid (devices.data)
function deviceData(data)
    return devices.data(data)
end

-- chat: a radio line as a signal of quality q (0..1) delivers it, the dropped characters fixed by seed
function garble(text, q, seed)
    return signal.garble(text, q, seed)
end

-- Writing a device -----------------------------------------------------------------------------------------

-- one write at a time per device: the next one starts from what the last one wrote
local inflight = {} -- ref -> queue of fn(done)
local function serial(ref, fn)
    local q = inflight[ref]
    if q then
        q[#q + 1] = fn
        return
    end
    inflight[ref] = {}
    local step
    step = function(f)
        f(function()
            local nq = inflight[ref]
            local nxt = nq and table.remove(nq, 1)
            if nxt then
                step(nxt)
            else
                inflight[ref] = nil
            end
        end)
    end
    step(fn)
end

-- writes the device's next state (devices.data shape); cb(done)
local function write(player, d, nextData, cb)
    local full = stored(d.orig, nextData)
    if d.where == "vehicle" then
        local done = isElement(d.vehicle) and running("vehicles") and exports.vehicles:radioWrite(d.vehicle, full)
        if done == true then
            d.orig, d.data = full, devices.data(full)
            sync(d.ref, full)
        end
        return cb(done == true)
    end
    if d.where == "held" then
        local held = isElement(player) and exports.items:getHeld(player)
        local done = type(held) == "table" and tonumber(held.id) == d.id and exports.items:updateHeldData(player, full)
        if done == true then
            d.orig, d.data = full, devices.data(full)
            sync(d.ref, full)
        end
        return cb(done == true)
    end
    local text = encode(full)
    local sql, params
    if d.where == "placed" then
        sql = PLACED_UPDATE_SQL
        params = { text, d.id, d.raw or "" }
    else
        -- still on this character and not in their hand (items keeps a held one in memory)
        local cid = isElement(player) and exports.character:getCharacterId(player)
        if not cid then
            return cb(false)
        end
        sql = CARRIED_UPDATE_SQL
        params = { text, d.id, d.raw or "", cid, cid, cid }
    end
    db.exec(sql, params, function(ok, _, affected)
        local done = ok and tonumber(affected) == 1
        if done then
            d.orig, d.data, d.raw = full, devices.data(full), text
            sync(d.ref, full, text)
            if d.where == "placed" then
                exports.items:resendWorldItem(d.id)
            elseif isElement(player) then
                exports.items:sendInventory(player)
            end
        end
        cb(done)
    end)
end

-- every player whose list holds this device sees it again (and the clients' audio hears a placed one's change)
local function pushRef(ref)
    if placed[itemId(ref)] then
        publishPlaced()
    end
    for p, r in pairs(reg) do
        for _, d in ipairs(r.list) do
            if d.ref == ref then
                if d.where == "placed" then
                    judge(d)
                else
                    local _, _, _, int = devicePos(d, p)
                    judge(d, int)
                end
                push(p)
                break
            end
        end
    end
end

-- One setting from the panel or a command (devices.apply checks it). say: confirm in the chat (commands).
local function change(player, d, key, value, say_)
    serial(d.ref, function(done)
        -- the server's own where: a pocket, bag or placed radio of a hand-tuned kind cannot change frequency
        if key == "freq" then
            local allowed, code = devices.canTune(d.kind, d.where)
            if allowed == false then
                refuse(player, code)
                log.event("radio.settingChanged", fields(player, d, { key = key, ok = false, code = code }))
                return done()
            end
        end
        local nextData = devices.apply(d.kind, d.data, key, value)
        if not nextData then
            return done()
        end
        if d.kind == "set" and nextData.mode == "broadcast" and (key == "mode" or key == "freq") then
            local b = transmit.broadcasterOn(nextData.freq)
            if stations.reserved(stationList, nextData.freq) then
                refuse(player, "RESERVED", nextData.freq)
                log.event("radio.settingChanged", fields(player, d, { key = key, ok = false, code = "RESERVED" }))
                return done()
            elseif b and b.ref ~= d.ref then
                refuse(player, "BUSY", nextData.freq)
                log.event("radio.settingChanged", fields(player, d, { key = key, ok = false, code = "BUSY" }))
                return done()
            end
        end
        local before = copyData(d.data)
        write(player, d, nextData, function(ok)
            if not ok then
                say(player, "CHANGED")
                log.event("radio.settingChanged", fields(player, d, { key = key, ok = false, code = "CHANGED" }))
                refreshSoon(player)
                return done()
            end
            if key == "freq" then
                log.event("radio.tuned", fields(player, d, { freq = d.data.freq, from = before.freq, ok = true }))
            elseif key == "on" then
                log.event("radio.powerToggled", fields(player, d, { on = d.data.on == 1 and 1 or 0, ok = true }))
            else
                local v = key == "mem" and d.data.freq or value
                log.event("radio.settingChanged", fields(player, d, { key = key, value = tostring(v), ok = true }))
            end
            if d.where == "placed" then
                judge(d)
            elseif isElement(player) then
                judge(d, d.where == "vehicle" and getElementInterior(d.vehicle) or getElementInterior(player))
            end
            if d.kind == "set" then
                if
                    before.mode == "broadcast"
                    and (d.data.mode ~= "broadcast" or not devices.sameFrequency(before.freq, d.data.freq))
                then
                    transmit.broadcastStop(d.ref, d.data.mode ~= "broadcast" and "mode" or "retuned")
                end
                if d.data.on ~= 1 then
                    transmit.broadcastStop(d.ref, "off")
                end
                reconcileBroadcast(d, player)
                local b = transmit.broadcasterOn(d.data.freq)
                if d.data.mode == "broadcast" and d.working and b and b.ref == d.ref and key ~= "vol" then
                    say(player, "BROADCASTING", d.data.freq)
                end
            end
            if say_ then
                if key == "freq" then
                    say(player, "TUNED", d.data.freq)
                elseif key == "on" then
                    if d.data.on == 1 then
                        say(player, "ON", d.data.freq)
                    else
                        say(player, "OFF")
                    end
                end
            elseif key == "mem" then
                say(player, "STORED", tonumber(value) or 0, d.data.freq)
            end
            if key == "on" and d.data.on == 1 and not d.working and d.code then
                refuse(player, d.code)
            end
            pushRef(d.ref)
            done()
        end)
    end)
end

-- the player's device by ref, from a list read within FRESH_MS (read again first otherwise); cb(device | nil)
local function owned(player, ref, cb)
    local function find()
        local r = reg[player]
        for _, d in ipairs(r and r.list or {}) do
            if d.ref == ref then
                if d.where == "vehicle" and getPedOccupiedVehicle(player) ~= d.vehicle then
                    return nil
                end
                if d.where == "placed" then
                    local px, py, pz = getElementPosition(player)
                    if getDistanceBetweenPoints3D(px, py, pz, d.x, d.y, d.z) > devices.REACH + SLACK then
                        return nil
                    end
                end
                return d
            end
        end
        return nil
    end
    local r = reg[player]
    if not r then
        return cb(nil)
    end
    if r.at and getTickCount() - r.at <= FRESH_MS then
        return cb(find())
    end
    refresh(player, function(ok)
        cb(ok and find() or nil)
    end)
end

-- Tool Battery ---------------------------------------------------------------------------------------------

-- a Tool Battery in the hand first, else the first one in the inventory or bag: { id, data, held } or nil; cb
local function findBattery(player, cb)
    local held = exports.items:getHeld(player)
    if type(held) == "table" and held.uname == devices.BATTERY_UNAME then
        return cb({ id = tonumber(held.id), data = decode(held.data), held = true })
    end
    local cid = exports.character:getCharacterId(player)
    if not cid then
        return cb(nil)
    end
    db.query(BATTERY_SQL, { cid, cid, cid }, function(rows)
        for _, row in ipairs(rows or {}) do
            if row.kind ~= "held" then
                return cb({ id = tonumber(row.id), data = decode(row.data), held = false })
            end
        end
        cb(nil)
    end)
end

local function patchBattery(player, d, charge)
    serial(d.ref, function(done)
        local back = copyData(d.data)
        back.battery = charge
        write(player, d, back, function()
            pushRef(d.ref)
            done()
        end)
    end)
end

-- The battery goes into the radio first, so a radio someone changed meanwhile costs no battery; the battery item
-- then goes, and if it cannot (gone meanwhile) the radio gives the charge back.
local function install(player, d)
    if devices.KINDS[d.kind].power ~= "battery" then
        return refuse(player, "NO_POWER")
    end
    if d.data.battery then
        return refuse(player, "HAS_BATTERY")
    end
    findBattery(player, function(bat)
        if not isElement(player) then
            return
        end
        if not bat or not bat.id then
            return say(player, "NO_TOOL_BATTERY")
        end
        local charge = devices.toolCharge(bat.data)
        if charge <= 0 then
            return refuse(player, "FLAT")
        end
        serial(d.ref, function(done)
            if d.data.battery then
                refuse(player, "HAS_BATTERY")
                return done()
            end
            local nextData = copyData(d.data)
            nextData.battery = charge
            write(player, d, nextData, function(ok)
                done()
                if not ok then
                    refreshSoon(player)
                    return say(player, "CHANGED")
                end
                local cid = isElement(player) and exports.character:getCharacterId(player)
                db.call("item_destroy", { bat.id, cid or false }, function(res)
                    local gone = res and res.ok or false
                    log.event(
                        "radio.batteryMoved",
                        fields(player, d, {
                            action = "install",
                            battery_id = bat.id,
                            charge = charge,
                            ok = gone,
                            code = res and res.code or "DB_ERROR",
                        })
                    )
                    if not gone then
                        return patchBattery(player, d, nil)
                    end
                    if not isElement(player) then
                        return
                    end
                    local held = exports.items:getHeld(player)
                    if bat.held and type(held) == "table" and tonumber(held.id) == bat.id then
                        exports.items:clearHeld(player)
                    else
                        exports.items:sendInventory(player)
                    end
                    setPedAnimation(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
                    say(player, "INSTALLED", devices.percent(charge))
                    pushRef(d.ref)
                end)
            end)
        end)
    end)
end

-- The battery comes out into the empty hands, else into the inventory; if neither has room it goes back in.
local function eject(player, d)
    local cid = exports.character:getCharacterId(player)
    if not cid then
        return
    end
    serial(d.ref, function(done)
        local charge = d.data.battery
        if not charge then
            say(player, "NO_BATTERY_IN")
            return done()
        end
        local nextData = copyData(d.data)
        nextData.battery = nil
        write(player, d, nextData, function(ok)
            done()
            if not ok then
                refreshSoon(player)
                return say(player, "CHANGED")
            end
            transmit.broadcastStop(d.ref, "power")
            local held = exports.items:getHeld(player)
            local toHand = type(held) ~= "table"
            local inv = (not toHand) and exports.character:getInventoryContainerId(player)
            local proc, params = "item_create_held", { devices.BATTERY_UNAME, cid }
            if not toHand then
                proc, params = "item_create_in_container", { devices.BATTERY_UNAME, inv or false }
            end
            db.call(proc, params, function(res)
                local newId = res and res.ok and res.payload and tonumber(res.payload.item_id)
                log.event(
                    "radio.batteryMoved",
                    fields(player, d, {
                        action = "eject",
                        battery_id = newId or nil,
                        charge = charge,
                        dest = toHand and "hand" or "inventory",
                        ok = newId ~= nil,
                        code = res and res.code or "DB_ERROR",
                    })
                )
                if not newId then
                    patchBattery(player, d, charge)
                    return say(player, "NO_ROOM")
                end
                local data = { charge = charge }
                db.exec("UPDATE items SET data = ? WHERE id = ?", { encode(data), newId })
                if not isElement(player) then
                    return
                end
                if toHand then
                    exports.items:setHeld(player, { id = newId, uname = devices.BATTERY_UNAME, hp = 2, data = data })
                else
                    exports.items:sendInventory(player)
                end
                say(player, "REMOVED", devices.percent(charge))
                pushRef(d.ref)
            end)
        end)
    end)
end

-- Requests from the client -----------------------------------------------------------------------------------

local KEYS = { on = true, freq = true, vol = true, ear = true, mem = true, mode = true }

net.handler("radioDevicesRequested", function(player, open)
    -- also the client's start request (client/main.lua asks once its scripts run): from now on it gets radio events
    started[player] = true
    if not reg[player] then
        return
    end
    -- a client that (re)started its scripts has no clock and no state yet: both are sent again
    sendClock(player)
    refresh(player, function()
        sendDevices(player, open == true)
        if reg[player] then
            reg[player].sentState = nil
            push(player)
        end
    end)
end, { rate = 3 })

-- a move between containers (inventory, bag, a box) raises no itemMoved: the mover's radios are read again
net.handler("itemContainerMoveRequested", function(player)
    refreshSoon(player)
end, { rate = 10 })

net.handler("radioSettingChanged", function(player, ref, key, value)
    local vt = type(value)
    if type(ref) ~= "string" or not KEYS[key] or (vt ~= "number" and vt ~= "string" and vt ~= "boolean") then
        return
    end
    owned(player, ref, function(d)
        if not d or not isElement(player) then
            return
        end
        reg[player].lastRef = ref
        change(player, d, key, value)
    end)
end, { rate = 10 })

net.handler("radioBatteryMoved", function(player, ref, action)
    if type(ref) ~= "string" or (action ~= "install" and action ~= "eject") or not reg[player] then
        return
    end
    refresh(player, function(ok)
        if not ok or not isElement(player) then
            return
        end
        owned(player, ref, function(d)
            if not d then
                return
            end
            if d.where == "vehicle" then
                return refuse(player, "NO_POWER")
            end
            reg[player].lastRef = ref
            if action == "install" then
                install(player, d)
            else
                eject(player, d)
            end
        end)
    end)
end, { rate = 2 })

-- Use on a radio item opens its panel (as the Mobile Phone's Use is the explosives resource's)
addEventHandler("itemUseAttempted", root, function(id, uname)
    if not devices.kindOfItem(uname) then
        return
    end
    cancelEvent()
    local player = source
    local r = reg[player]
    if not r then
        return
    end
    r.lastRef = "item:" .. tostring(id)
    refresh(player, function()
        sendDevices(player, true)
    end)
end)

-- Commands: /radio opens the active radio's panel, /radio on|off switches it, /freq <n> tunes it.
local function withActive(player, fn)
    if getElementType(player) ~= "player" or not reg[player] then
        return
    end
    refresh(player, function()
        if not isElement(player) then
            return
        end
        local d = activeOf(player)
        if not d then
            return refuse(player, "NO_RADIO")
        end
        fn(d)
    end)
end

addCommandHandler("radio", function(player, _, arg)
    arg = type(arg) == "string" and arg:lower() or nil
    withActive(player, function(d)
        if arg == "on" or arg == "off" then
            return change(player, d, "on", arg == "on" and 1 or 0, true)
        end
        sendDevices(player, true)
    end)
end)

addCommandHandler("freq", function(player, _, value)
    withActive(player, function(d)
        local f = devices.parseFreq(value)
        if not f then
            return say(player, "USAGE", devices.FREQ_MIN, devices.FREQ_MAX, d.data.freq)
        end
        reg[player].lastRef = d.ref
        change(player, d, "freq", f, true)
    end)
end)

-- Battery drain --------------------------------------------------------------------------------------------

local function drain()
    if not ready then
        return
    end
    local seconds = devices.TICK_MS / 1000
    local heldIds = {}
    local flatHeld = 0
    -- the radio in someone's hand lives in the items resource's memory: drained there
    for _, p in ipairs(getElementsByType("player")) do
        local held = exports.items:getHeld(p)
        local kind = type(held) == "table" and devices.kindOfItem(held.uname)
        if kind and devices.KINDS[kind].power == "battery" then
            heldIds[tonumber(held.id)] = true
            local orig = decode(held.data)
            local d = devices.data(orig)
            local battery = d.battery or 0
            if d.on == 1 and battery > 0 then
                local draw = devices.batteryDraw(kind, seconds)
                if battery > draw then
                    d.battery = battery - draw
                else
                    d.battery, d.on = 0, nil
                    flatHeld = flatHeld + 1
                end
                local full = stored(orig, d)
                exports.items:updateHeldData(p, full)
                sync("item:" .. tonumber(held.id), full)
            end
        end
    end
    db.query(DRAIN_SQL, {}, function(rows)
        if rows == false then
            return
        end
        local list, flat = {}, {}
        for _, row in ipairs(rows) do
            local id = tonumber(row.id)
            local kind = devices.kindOfItem(row.uname)
            if id and kind and not heldIds[id] then
                local orig = decode(row.data)
                local d = devices.data(orig)
                local battery = d.battery or 0
                if d.on == 1 and battery > 0 then
                    local draw = devices.batteryDraw(kind, seconds)
                    if battery > draw then
                        d.battery = battery - draw
                    else
                        d.battery, d.on = 0, nil
                        flat[#flat + 1] = id
                    end
                    list[#list + 1] = { id = id, o = raw(row.data), d = encode(stored(orig, d)) }
                end
            end
        end
        if #list == 0 then
            if flatHeld > 0 then
                log.event("radio.batteriesDrained", { count = 0, held = flatHeld, flat = flatHeld, ok = true })
            end
            return
        end
        db.call("radio_drain", { encode(list) }, function(res)
            local ok = res and res.ok or false
            log.event("radio.batteriesDrained", {
                count = #list,
                drained = ok and res.payload and tonumber(res.payload.drained) or 0,
                flat = #flat + flatHeld,
                ok = ok,
                code = res and res.code or "DB_ERROR",
            }, ok and "info" or "warn")
            if not ok then
                return
            end
            for _, id in ipairs(flat) do
                if placed[id] then
                    exports.items:resendWorldItem(id)
                end
            end
            refreshAll()
        end)
    end)
end

-- Players ------------------------------------------------------------------------------------------------

local function forget(player)
    local r = reg[player]
    if r and r.timer and isTimer(r.timer) then
        killTimer(r.timer)
    end
    reg[player] = nil
    if isElement(player) and getElementData(player, "radio.playing") then
        removeElementData(player, "radio.playing")
    end
    voiceEnd(player)
    for _, v in pairs(voice) do
        v.heard[player] = nil
    end
end

local function joined(player)
    reg[player] = reg[player] or { list = {} }
    refresh(player)
    sendClock(player)
end

addEventHandler("characterSpawned", root, function()
    joined(source)
end)

addEventHandler("playerLoggedOut", root, function()
    forget(source)
end)

addEventHandler("onPlayerQuit", root, function()
    forget(source)
    started[source] = nil
end)

addEventHandler("onPlayerWasted", root, function()
    refreshSoon(source)
end)

addEventHandler("onPlayerVehicleEnter", root, function()
    refreshSoon(source)
end)

addEventHandler("onPlayerVehicleExit", root, function()
    refreshSoon(source)
end)

-- items: an item went from one place to another (source: the player who moved it)
addEventHandler("itemMoved", root, function()
    if getElementType(source) == "player" then
        refreshSoon(source)
    end
end)

addEventHandler("onPlayerVoiceStop", root, function()
    voiceEnd(source)
end)

addEventHandler("mainsLitChanged", root, function(siteId, lit)
    transmit.mainsLitChanged(siteId, lit)
    refreshAll()
end)

addEventHandler("onResourceStart", resourceRoot, function()
    scan(function()
        for _, p in ipairs(getElementsByType("player")) do
            if exports.character:getCharacterId(p) then
                joined(p)
            end
        end
        local _, key = onAirNow()
        onAirKey = key
    end)
    setTimer(refreshAll, SCAN_MS, 0)
    setTimer(function()
        for p in pairs(reg) do
            push(p)
        end
    end, STATE_MS, 0)
    setTimer(function()
        local now = getTickCount()
        local stale = {}
        for speaker, v in pairs(voice) do
            if not isElement(speaker) or now - v.at > VOICE_STALE_MS then
                stale[#stale + 1] = speaker
            end
        end
        for _, speaker in ipairs(stale) do
            voiceEnd(speaker)
        end
    end, 1000, 0)
    setTimer(drain, devices.TICK_MS, 0)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for speaker in pairs(voice) do
        voiceEnd(speaker)
    end
    for _, p in ipairs(getElementsByType("player")) do
        if getElementData(p, "radio.playing") then
            removeElementData(p, "radio.playing")
        end
    end
    removeElementData(resourceRoot, "radio.placed")
end)
