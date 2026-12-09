-- The toxic cloud (server half): one cloud at a time forms about once an hour, upwind of a target (a mainland point
-- or an offshore site), and rides the world wind (the wind resource) over it as a plume of lobes. The path is a list
-- of knots the server commits every K seconds, two knots ahead of the clock, and sends to every client, so both
-- sides compute the same plume from the same numbers (shared/logic/cloud.lua). The gas lies on the terrain grid
-- built from the server's collision (server/terrain.lua), which clients are sent once and cache.
-- A restart of this resource ends the cloud in the air: nothing of it is saved.
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local function loadFile(path)
    local f = assert(fileOpen(path, true), "toxic: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=toxic/" .. path))()
end
local geom = loadstring(exports.lib:getModule("geom"), "=lib/geom.lua")()
local cloudLogic = loadFile("shared/logic/cloud.lua")
local enclosure = loadFile("shared/logic/enclosure.lua")
local terrainLogic = loadFile("shared/logic/terrain.lua")

local K = cloudLogic.K
local SCHEDULE_TICK_MS = 60 * 1000
local STEER_TICK_MS = 500 -- how often the steer timer looks whether a knot is due (knots stay on the K grid)
local LOBES_MS = 250 -- concentrationAt recomputes the lobes at most this often
local WIND_WAIT_MS = 60 * 1000 -- a scheduled cloud waits this long for the wind's first answer, then uses the fallback
local TERRAIN_WAIT_MS = 10 * 60 * 1000 -- and this long for the terrain grid
local MAINLAND = 1500 -- a mainland target lies within this of the map centre
local SEND_BANDWIDTH = 100000 -- bytes a second for one grid transfer
local SENDS_AT_ONCE = 4 -- grid transfers running at the same time; the rest wait their turn
local SEND_PUMP_MS = 1000

local settings = {}
local active = nil -- { cloud, knots, startedTick, why, lobes, lobesTick, reason }
local nextAt = nil -- tick the next cloud may form at
local startedAt = getTickCount()
local exposure = nil -- server/exposure.lua, once the settings are in
local terrainMod = nil -- server/terrain.lua
local askedEarly = {} -- [player] = the hash it has, for requests that came before terrainMod existed
local terrain = terrainLogic.flat() -- the grid the gas lies on now (the flat rule until one is loaded)
local wind = { heading = math.random() * 360, strength = 0.3, answered = false }
local sending = {} -- player -> { handle, tick }: grid transfers in flight
local queue = {} -- players waiting for the grid

local function setting(key, default)
    return tonumber(settings[key]) or default
end

local function age()
    return (getTickCount() - active.startedTick) / 1000
end

local function scheduleNext()
    local wait = setting("toxic.interval_s", 2700) + math.random() * setting("toxic.jitter_s", 900)
    nextAt = getTickCount() + wait * 1000
end

-- The wind now (heading in degrees it blows towards, strength); while the wind resource is down or not ready the
-- last answer holds, and before any answer a random heading at 0.3.
local function readWind()
    local res = getResourceFromName("wind")
    if res and getResourceState(res) == "running" then
        local ok, heading, strength = pcall(function()
            return exports.wind:getWind()
        end)
        heading, strength = ok and tonumber(heading), tonumber(strength)
        if heading and strength and heading == heading and strength == strength then
            wind.heading, wind.strength, wind.answered = heading, strength, true
        end
    end
    return wind.heading, wind.strength
end

local function speedFor(strength, x, y)
    local lo, hi = setting("toxic.speed_min_ms", 4.5), setting("toxic.speed_max_ms", 11)
    return (lo + (hi - lo) * math.max(0, math.min(1, strength))) * terrain.spread(x, y)
end

-- velocity and wind strength for a knot that starts near x, y
local function velocityAt(x, y)
    local heading, strength = readWind()
    local speed = speedFor(strength, x, y)
    local a = math.rad(heading)
    return math.cos(a) * speed, math.sin(a) * speed, strength
end

-- the offshore sites of maps ({ name, x, y, radius, ... }), or {} while maps (or its export) is not there
local function offshoreSites()
    local res = getResourceFromName("maps")
    if not res or getResourceState(res) ~= "running" then
        return {}
    end
    local ok, list = pcall(function()
        return exports.maps:offshoreSites()
    end)
    return ok and type(list) == "table" and list or {}
end

local function lobesNow()
    local now = getTickCount()
    if not active.lobesTick or now - active.lobesTick >= LOBES_MS then
        cloudLogic.lobesAt(active.cloud, active.knots, age(), terrain, active.lobes)
        active.lobesTick = now
    end
    return active.lobes
end

local function finish(reason, why)
    if not active then
        return false
    end
    local hx, hy = cloudLogic.centre(active.knots, age())
    local cloud = active.cloud
    log.event("toxic.cloudEnded", {
        seed = cloud.seed,
        form = cloud.form,
        target = cloud.target and cloud.target.name or nil,
        x = math.floor(hx),
        y = math.floor(hy),
        age_s = math.floor(age()),
        reason = reason or "passed",
        why = why,
    })
    active = nil
    triggerClientEvent(root, "toxicCloudEnded", resourceRoot)
    scheduleNext()
    return true
end

local function sendKnot(knot)
    triggerClientEvent(
        root,
        "toxicCloudSteered",
        resourceRoot,
        knot.i,
        knot.x,
        knot.y,
        knot.vx,
        knot.vy,
        knot.wind,
        age(),
        active.cloud.endAt or false
    )
end

-- Keeps the knots two ahead of the clock (knot n + 2 exists from age n * K on, so clients never extrapolate while
-- the message travels), then sees whether the cloud is done.
local function steer()
    if not active then
        return
    end
    local t = age()
    local knots = active.knots
    while knots[#knots].i < math.floor(t / K) + 2 do
        local last = knots[#knots]
        local vx, vy, strength = velocityAt(last.x, last.y)
        sendKnot(cloudLogic.appendKnot(knots, vx, vy, strength))
    end
    local cloud = active.cloud
    if cloud.endAt then
        if t >= cloud.endAt then
            finish(active.reason)
        end
        return
    end
    local reason = cloudLogic.finished(cloud, knots, t, lobesNow(), {
        approach = setting("toxic.approach_m", 4500),
        maxLife = setting("toxic.max_life_s", 2700),
    })
    if reason then
        cloud.endAt = math.floor((t + cloudLogic.FADE_S) * 64 + 0.5) / 64 -- exact as a 32-bit float
        active.reason = reason
        sendKnot(knots[#knots]) -- a repeat of the last knot: clients take the new endAt from it
    end
end

-- the site whose name matches (any case), or nil
local function siteNamed(name)
    name = tostring(name):lower()
    for _, s in ipairs(offshoreSites()) do
        if tostring(s.name):lower() == name then
            return s
        end
    end
    return nil
end

local function pickTarget(site)
    if site then
        local s = siteNamed(site)
        if not s then
            return nil, "no offshore site called " .. tostring(site)
        end
        return { x = s.x, y = s.y, name = s.name }
    end
    local sites = offshoreSites()
    if #sites > 0 and math.random() < setting("toxic.offshore_share", 0.3) then
        local s = sites[math.random(#sites)]
        return { x = s.x, y = s.y, name = s.name }
    end
    return {
        x = (math.random() * 2 - 1) * MAINLAND,
        y = (math.random() * 2 - 1) * MAINLAND,
        name = "mainland",
    }
end

-- x, y nil: a cloud that forms upwind of a target and rides over it (site: an offshore site by name); given: one
-- that forms there and drifts off with the wind.
local function begin(x, y, why, site)
    if active then
        return false, "a cloud is already in the air"
    end
    local radius = setting("toxic.radius_m", 520)
    local seed = math.random(1, 2 ^ 30)
    local heading = readWind()
    local cloud
    if tonumber(x) and tonumber(y) then
        cloud = cloudLogic.planHere(math.random, radius, seed, tonumber(x), tonumber(y))
    else
        local target, err = pickTarget(site)
        if not target then
            return false, err
        end
        cloud = cloudLogic.planCross(math.random, radius, seed, target, heading, setting("toxic.approach_m", 4500))
    end
    cloud.terrain = terrain.params() -- the gas-height rules, so clients use the server's settings
    local vx, vy, strength = velocityAt(cloud.sx, cloud.sy)
    local knots = cloudLogic.newKnots(cloud.sx, cloud.sy, vx, vy, strength)
    active = { cloud = cloud, knots = knots, startedTick = getTickCount(), why = why, lobes = {} }
    for _ = 1, 2 do
        local last = knots[#knots]
        local nx, ny, ns = velocityAt(last.x, last.y)
        cloudLogic.appendKnot(knots, nx, ny, ns)
    end
    triggerClientEvent(root, "toxicCloudStarted", resourceRoot, cloud, knots, 0)
    log.event("toxic.cloudStarted", {
        seed = seed,
        form = cloud.form,
        target = cloud.target and cloud.target.name or nil,
        x = math.floor(cloud.sx),
        y = math.floor(cloud.sy),
        target_x = cloud.target and math.floor(cloud.target.x) or nil,
        target_y = cloud.target and math.floor(cloud.target.y) or nil,
        radius = radius,
        heading = math.floor(heading % 360),
        wind = math.floor(strength * 100) / 100,
        why = why or "schedule",
    })
    return true
end

-- Terrain grid delivery -------------------------------------------------------------------------------------

local function transferring(player)
    local s = sending[player]
    if not s then
        return false
    end
    if not isElement(player) or not s.handle or not getLatentEventStatus(player, s.handle) then
        sending[player] = nil
        return false
    end
    return true
end

local function inFlight()
    local n = 0
    for player in pairs(sending) do
        if transferring(player) then
            n = n + 1
        end
    end
    return n
end

local function sendGrid(player)
    local bytes, h = terrainMod.bytes(), terrainMod.hash()
    if not bytes or not isElement(player) then
        return
    end
    if triggerLatentClientEvent(player, "toxicTerrainSent", SEND_BANDWIDTH, false, resourceRoot, bytes, h) then
        local handles = getLatentEventHandles(player)
        sending[player] = { handle = handles and handles[#handles] or nil, tick = getTickCount() }
    end
end

local function pump()
    if not terrainMod or not terrainMod.ready() then
        return
    end
    local free = SENDS_AT_ONCE - inFlight()
    while free > 0 and #queue > 0 do
        local player = table.remove(queue, 1)
        if isElement(player) and not transferring(player) then
            sendGrid(player)
            free = free - 1
        end
    end
end

local function enqueue(player)
    for _, p in ipairs(queue) do
        if p == player then
            return
        end
    end
    queue[#queue + 1] = player
    pump()
end

-- a rebuilt grid: transfers of the old one stop, every client is told the new hash and asks again if it differs
local function terrainReady(t, changed)
    terrain = t
    if active then
        active.lobesTick = nil
    end
    if changed then
        for player, s in pairs(sending) do
            if isElement(player) and s.handle then
                cancelLatentEvent(player, s.handle)
            end
        end
        sending, queue = {}, {}
        -- the factory calls this synchronously (changed = false) before terrainMod is set; a change comes later
        triggerClientEvent(root, "toxicTerrainChanged", resourceRoot, terrainMod and terrainMod.hash() or false)
    end
end

net.handler("toxicTerrainRequested", function(player, h)
    if not terrainMod then
        askedEarly[player] = h or false -- the settings are not in yet: answered once they are
        return
    end
    if not terrainMod.ready() then
        return -- toxicTerrainChanged goes out once a grid exists
    end
    if h == terrainMod.hash() or transferring(player) then
        return
    end
    enqueue(player)
end, { rate = 1 })

addEventHandler("onPlayerQuit", root, function()
    sending[source] = nil
    askedEarly[source] = nil
    for i = #queue, 1, -1 do
        if queue[i] == source then
            table.remove(queue, i)
        end
    end
end)

-- Exports ------------------------------------------------------------------------------------------------------

function startCloud(x, y, why, site)
    return begin(x, y, why, site)
end

function stopCloud(why)
    return finish("staff", why or "staff")
end

-- Gas strength 0..1 at a point right now (0 with no cloud in the air).
function concentrationAt(x, y, z)
    if not active then
        return 0
    end
    local t = age()
    local life = cloudLogic.life(active.cloud, t)
    if life <= 0 then
        return 0
    end
    local _, _, _, _, strength = cloudLogic.centre(active.knots, t)
    return cloudLogic.concentration(lobesNow(), life, terrain, strength, x, y, z)
end

-- For staff: the cloud in the air ({ x, y, radius, left_s, heading, speed, target, over, form }) or nil, then the
-- seconds until the next may form.
function cloudStatus()
    if not active then
        return nil, nextAt and math.max(0, math.floor((nextAt - getTickCount()) / 1000)) or nil
    end
    local t = age()
    local cloud = active.cloud
    local hx, hy, vx, vy = cloudLogic.centre(active.knots, t)
    local speed = math.sqrt(vx * vx + vy * vy)
    local left
    if cloud.endAt then
        left = cloud.endAt - t
    else
        -- the head still has to cover 2 x approach from where it formed, then the tail clears and it fades
        local approach = setting("toxic.approach_m", 4500)
        local gone = math.sqrt((hx - cloud.sx) ^ 2 + (hy - cloud.sy) ^ 2)
        left = math.max(0, 2 * approach - gone) / math.max(speed, 0.1) + cloudLogic.MAX_LAG + cloudLogic.FADE_S
        left = math.min(left, setting("toxic.max_life_s", 2700) + cloudLogic.FADE_S - t)
    end
    return {
        x = hx,
        y = hy,
        radius = cloud.radius,
        left_s = math.max(0, math.floor(left)),
        heading = math.deg(math.atan2(vy, vx)) % 360,
        speed = speed,
        target = cloud.target and cloud.target.name or nil,
        form = cloud.form,
        over = terrain.land(hx, hy),
        ending = cloud.endAt ~= nil,
    }
end

-- For staff and tests: the gas strength around a player and the openness of where they stand, or nil when clear.
function exposureOf(player)
    if not exposure or not isElement(player) then
        return nil
    end
    return exposure.of(player)
end

net.handler("toxicCloudRequested", function(player)
    if active then
        triggerClientEvent(player, "toxicCloudStarted", resourceRoot, active.cloud, active.knots, age())
    end
end, { rate = 2 })

addEventHandler("onResourceStart", resourceRoot, function()
    if not db.connect("toxic") then
        return
    end
    db.settings(function(map)
        settings = map or {}
        scheduleNext()
        terrainMod = loadFile("server/terrain.lua")({
            geom = geom,
            logic = terrainLogic,
            log = log,
            setting = setting,
            onReady = terrainReady,
        })
        -- clients that asked before this point got no answer: answer them now
        for player, h in pairs(askedEarly) do
            if isElement(player) and terrainMod.ready() and h ~= terrainMod.hash() then
                enqueue(player)
            end
        end
        askedEarly = {}
        exposure = loadFile("server/exposure.lua")({
            geom = geom,
            enclosure = enclosure,
            net = net,
            concentrationAt = concentrationAt,
            setting = setting,
        })
        setTimer(steer, STEER_TICK_MS, 0)
        setTimer(pump, SEND_PUMP_MS, 0)
        setTimer(function()
            readWind()
            if active or getTickCount() < nextAt then
                return
            end
            if getPlayerCount() < setting("toxic.min_players", 1) then
                return
            end
            local waited = getTickCount() - startedAt
            -- the first cloud waits (not for ever) for the wind's heading and for the terrain grid
            if not wind.answered and waited < WIND_WAIT_MS then
                return
            end
            if not terrainMod.ready() and waited < TERRAIN_WAIT_MS then
                return
            end
            begin()
        end, SCHEDULE_TICK_MS, 0)
    end)
end)
