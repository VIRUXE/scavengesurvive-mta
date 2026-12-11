local util = loadstring(exports.lib:getModule("util"), "=lib/util.lua")()
local db = assert(loadstring(exports.lib:getModule("db"), "=lib/db.lua"))()
local net = assert(loadstring(exports.lib:getModule("net"), "=lib/net.lua"))()
local log = assert(loadstring(exports.lib:getModule("log"), "=lib/log.lua"))()
db.connect("world")

-- adds the pos fields (x y z int dim zone) of an element to a log line
local function logAt(fields, element)
    if isElement(element) then
        local x, y, z = getElementPosition(element)
        fields.x, fields.y, fields.z = x, y, z
        fields.int, fields.dim = getElementInterior(element), getElementDimension(element)
        local ok, zone = pcall(function()
            return exports.maps:getZoneAt(x, y)
        end)
        fields.zone = ok and zone or nil
    end
    return fields
end

local function loadFile(path, name)
    local f = assert(fileOpen(path, true), "world: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, name))()
end

local weather = loadFile("shared/logic/weather.lua", "=world/weather.lua")
local fixtures = loadFile("shared/logic/fixtures.lua", "=world/fixtures.lua")
local puzzles = loadFile("shared/logic/puzzles.lua", "=world/puzzles.lua")
local fixtureList = loadFile("data/features.lua", "=world/features_data.lua").fixtures
for _, f in ipairs(loadFile("data/puzzles.lua", "=world/puzzles_data.lua").fixtures) do
    fixtureList[#fixtureList + 1] = f
end
local buttonsSrv = loadFile("server/buttons.lua", "=world/server/buttons.lua")({
    db = db,
    net = net,
    util = util,
    log = log,
    logAt = logAt,
    buttons = loadFile("shared/logic/buttons.lua", "=world/buttons.lua"),
    doors = loadFile("shared/logic/doors.lua", "=world/doors.lua"),
    puzzles = puzzles,
    area69 = loadFile("shared/logic/area69.lua", "=world/area69.lua"),
})

local settings = {}
local boxesSrv = loadFile("server/boxes.lua", "=world/server/boxes.lua")({
    db = db,
    util = util,
    log = log,
    logic = loadFile("shared/logic/boxes.lua", "=world/boxes.lua"),
    spots = loadFile("data/boxes.lua", "=world/boxes_data.lua").spots,
    setting = function(key, default)
        return tonumber(settings[key]) or default
    end,
})

local vendingSrv = loadFile("server/vending.lua", "=world/server/vending.lua")({
    db = db,
    util = util,
    log = log,
    logic = loadFile("shared/logic/boxes.lua", "=world/boxes.lua"),
    spots = loadFile("data/vending.lua", "=world/vending_data.lua").spots,
    setting = function(key, default)
        return tonumber(settings[key]) or default
    end,
})

loadFile("server/trees.lua", "=world/server/trees.lua")({
    db = db,
    net = net,
    util = util,
    log = log,
    logAt = logAt,
    logic = loadFile("shared/logic/trees.lua", "=world/trees.lua"),
    data = loadFile("data/trees.lua", "=world/trees_data.lua"),
    setting = function(key, default)
        return tonumber(settings[key]) or default
    end,
})

-- the port's map objects in the server's collision (ml_sageom), for the lib module geom
loadFile("server/geom.lua", "=world/server/geom.lua")({ log = log })

-- the puzzles' static objects (data/puzzles.lua: the ranch's quarry, the caves, the metro), built here for every player
-- so the server's collision companion (lib sageom.lua) has them too; a SA-MP model is a stand-in that each client swaps
-- for its own (client/buttons.lua)
local standins = loadstring(exports.lib:getModule("standins"), "=lib/standins.lua")()
local function placePuzzleObjects()
    local count = 0
    for _, o in ipairs(loadFile("data/puzzles.lua", "=world/puzzles_data.lua").objects) do
        local obj
        if standins.isCustom(o[1]) then
            obj = standins.create(o[1], o[2], o[3], o[4], o[5], o[6], o[7])
        else
            obj = createObject(o[1], o[2], o[3], o[4], o[5], o[6], o[7])
        end
        if obj then
            setElementDimension(obj, o[8] > 0 and o[8] or 0)
            setElementFrozen(obj, true)
            count = count + 1
        end
    end
    util.log("world", "info", "puzzles: %d objects placed", count)
end

-- upstream creates the zone files' fixed items and the puzzle items on every start; here the ones gone from the
-- world are made again, with no despawn time, a puzzle item carrying its tag (shared/logic/fixtures.lua)
local function placeFixtures()
    local types = fixtures.types(fixtureList)
    local marks = string.rep("?, ", #types - 1) .. "?"
    local sql = "SELECT type_uname, x, y, data FROM items WHERE x IS NOT NULL AND type_uname IN (" .. marks .. ")"
    db.query(sql, types, function(rows)
        if not rows then
            return util.log("world", "warn", "fixtures: could not read the world items")
        end
        for _, r in ipairs(rows) do
            r.tag = puzzles.tagOf(type(r.data) == "string" and fromJSON(r.data))
        end
        local missing = fixtures.missing(fixtureList, rows)
        for _, f in ipairs(missing) do
            local args = { f[1], nil, buttonsSrv.fixtureData(f[7]), f[2], f[3], f[4], f[5], 0, 0, nil, nil, n = 11 }
            db.call("item_create", args, function(res)
                if not (res and res.ok) then
                    local why = res and res.code or "DB_ERROR"
                    util.log("world", "warn", "fixtures: %s at %f, %f: %s", f[1], f[2], f[3], why)
                end
            end)
        end
        local placed = #fixtureList - #missing
        util.log("world", "info", "fixtures: %d of %d in place, %d made again", placed, #fixtureList, #missing)
    end)
end

local current = 0
local lastChange = 0
local lockUntil = 0 -- tick until which a staff override holds the world weather (no natural rolls)
local lockTimer = nil
local personal = {} -- player -> { id, until, timer }: a weather only that player sees

local function personalLeft(entry)
    return math.max(0, entry.untilTick - getTickCount())
end

local function apply(id, why)
    current, lastChange = id, getTickCount()
    setWeather(id)
    log.event("world.weatherChanged", { weather_id = id, name = weather.name(id), why = why })
    triggerEvent("weatherChanged", resourceRoot, id)
    -- setWeather above reaches every client, so a personal sky is sent again over it
    for p, entry in pairs(personal) do
        if isElement(p) then
            triggerClientEvent(p, "playerWeatherChanged", p, entry.id)
        end
    end
end

local function dropPersonal(p, why)
    local entry = personal[p]
    if not entry then
        return false
    end
    if isTimer(entry.timer) then
        killTimer(entry.timer)
    end
    personal[p] = nil
    if isElement(p) then
        triggerClientEvent(p, "playerWeatherChanged", p, current)
        log.event("world.playerWeatherEnded", { player = p, weather_id = entry.id, why = why })
    end
    return true
end

-- MTA keeps every client's weather and clock in sync on its own (setWeather/setTime are global and sent to
-- joiners), so unlike upstream there is no per-player loop; the clock runs at GTA's speed from the host's hour at
-- start, and the server's own time is re-broadcast each minute to pull drifted clients back.
local function syncClock()
    setTime(getTime())
end

addEventHandler("onResourceStart", resourceRoot, function()
    placePuzzleObjects()
    placeFixtures()
    buttonsSrv.start()
    db.settings(function(map)
        settings = map
        boxesSrv.start()
        vendingSrv.start()
    end)
    setMinuteDuration(weather.MINUTE_MS)
    setTime(weather.clock(getRealTime()))
    apply(weather.initial(math.random), "at start")
    setTimer(syncClock, weather.CLOCK_SYNC_MS, 0)
    setTimer(function()
        if getTickCount() >= lockUntil and weather.shouldChange(getTickCount() - lastChange, math.random) then
            apply(weather.pick(math.random, current), "rolled")
        end
    end, weather.CHECK_INTERVAL_MS or 60000, 0)
end)

-- export: an item of this type at x, y stands on a static spawn (data/features.lua fixtures); items refuses to
-- pick those up
function isFixtureSpot(uname, x, y)
    return fixtures.isSpot(fixtureList, uname, x, y)
end

-- export: the contents a sealed box of this item type spawns with (a bin bag's rubbish), false for any other type
function sealedBoxFill(uname)
    return boxesSrv.sealedFill(uname)
end

function getWeather()
    return current
end

local function clampMinutes(minutes)
    local m = tonumber(minutes)
    return m and math.max(1, math.min(240, m)) or 15
end

-- id or name ("RAINY_SF"); false when unknown. For `minutes` (default 15) the world weather holds and no natural
-- roll happens; then the world rolls a new weather and carries on.
function setGlobalWeather(idOrName, minutes)
    local id = weather.parse(idOrName)
    if not id then
        return false
    end
    local m = clampMinutes(minutes)
    if isTimer(lockTimer) then
        killTimer(lockTimer)
    end
    apply(id, "set")
    lockUntil = getTickCount() + m * 60000
    lockTimer = setTimer(function()
        lockUntil, lockTimer = 0, nil
        apply(weather.pick(math.random, current), "override ended")
    end, m * 60000, 1)
    return id
end

-- drops the override and rolls a new weather now
function clearGlobalWeather()
    if isTimer(lockTimer) then
        killTimer(lockTimer)
    end
    lockUntil, lockTimer = 0, nil
    apply(weather.pick(math.random, current), "override cleared")
    return current
end

-- a weather only `player` sees, for `minutes` (default 15), then the world weather again
function setPlayerWeather(player, idOrName, minutes)
    local id = weather.parse(idOrName)
    if not id or not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local m = clampMinutes(minutes)
    dropPersonal(player, "replaced")
    personal[player] = {
        id = id,
        untilTick = getTickCount() + m * 60000,
        timer = setTimer(function()
            dropPersonal(player, "expired")
        end, m * 60000, 1),
    }
    triggerClientEvent(player, "playerWeatherChanged", player, id)
    log.event(
        "world.weatherChanged",
        { player = player, weather_id = id, name = weather.name(id), why = "set for player", minutes = m }
    )
    return id
end

function clearPlayerWeather(player)
    return dropPersonal(player, "cleared")
end

function getPlayerWeather(player)
    local entry = personal[player]
    return entry and entry.id or nil
end

-- what the weather window shows: the world weather, minutes left on a lock, and the player's own override
function getWeatherState(player)
    local entry = personal[player]
    local types = {}
    for _, t in ipairs(weather.TYPES) do
        types[#types + 1] = { id = t.id, name = t.name }
    end
    return {
        current = current,
        lockedMs = math.max(0, lockUntil - getTickCount()),
        own = entry and entry.id or nil,
        ownMs = entry and personalLeft(entry) or 0,
        types = types,
    }
end

addEventHandler("onPlayerQuit", root, function()
    local entry = personal[source]
    if entry then
        if isTimer(entry.timer) then
            killTimer(entry.timer)
        end
        personal[source] = nil
    end
end)
