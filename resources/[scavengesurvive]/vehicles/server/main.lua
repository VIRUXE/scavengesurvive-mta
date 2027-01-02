local spatial = loadstring(exports.lib:getModule("spatial"), "=lib/spatial.lua")()
-- Loot vehicles: rolled once over the seeded vehicle_spawns points, persisted in MariaDB.
-- Fuel drain, engine/lights toggle, door locks (0/1/2), roadside repair, refuelling,
-- locksmith key crafting/usage, crowbar lock-breaking, trunk containers, and trailer hitching.
-- luacheck: globals tripVehicleAlarm deleteVehicle getVehicleById spawnVehicle
-- luacheck: globals spawnTransientVehicle destroyTransientVehicle getVehicleIgnitionState
-- luacheck: read_globals isVehicleOnGround isElementInWater pickupBeds
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
-- /replay show (replay resource, server/protect.lua): a player watching a replay of their own character carries
-- "replay.shield" ("held", then "grace" for a few seconds after), and so does their vehicle (its value is that player).
-- Nobody acts on them: every request this resource takes (all go through this net table, modules get it in their ctx)
-- is dropped when its sender is held, or sits in or names a shielded vehicle that is not their own. Ending something
-- already under way (a hold action, a push, an open trunk, a torch, a nozzle) still goes through.
do
    local register = net.handler
    local ENDINGS = {
        holdActionCancelRequested = true,
        trunkCloseRequested = true,
        vehiclePushEnded = true,
        weldTorchStowRequested = true,
        jetNozzleHangUpRequested = true,
    }
    local function foreign(el, player)
        local owner = isElement(el) and getElementType(el) == "vehicle" and getElementData(el, "replay.shield")
        return owner ~= nil and owner ~= false and owner ~= player
    end
    net.handler = function(name, fn, opts)
        if ENDINGS[name] then
            return register(name, fn, opts)
        end
        return register(name, function(player, ...)
            if getElementData(player, "replay.shield") == "held" or foreign(getPedOccupiedVehicle(player), player) then
                return
            end
            for i = 1, select("#", ...) do
                if foreign((select(i, ...)), player) then
                    return
                end
            end
            return fn(player, ...)
        end, opts)
    end
end
local util = loadstring(exports.lib:getModule("util"), "=lib/util.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local budget = loadstring(exports.lib:getModule("budget"), "=lib/budget.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()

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

local spawn
do
    local f = fileOpen("shared/logic/spawn.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    spawn = assert(loadstring(src, "=vehicles/spawn.lua"))()
end

local vlogic
do
    local f = fileOpen("shared/logic/vehicle.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    vlogic = assert(loadstring(src, "=vehicles/vehicle.lua"))()
end

-- locks and the ignition: pick/bust (a door or trunk lock), ign (shared/logic/ignition.lua), ignition
-- (server/ignition.lua), startEngine. One table: this file is at Lua's limit of 200 locals.
local lockwork = {}
do
    local f = fileOpen("shared/logic/ignition.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    lockwork.ign = assert(loadstring(src, "=vehicles/ignition.lua"))()
end

local wheels
do
    local f = fileOpen("shared/logic/wheels.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    wheels = assert(loadstring(src, "=vehicles/wheels.lua"))()
end

local battery
do
    local f = fileOpen("shared/logic/battery.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    battery = assert(loadstring(src, "=vehicles/battery.lua"))()
end

local starter
do
    local f = fileOpen("shared/logic/starter.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    starter = assert(loadstring(src, "=vehicles/starter.lua"))()
end

local bay
do
    local f = fileOpen("shared/logic/bay.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    bay = assert(loadstring(src, "=vehicles/bay.lua"))()
end

local jetLogic
do
    local f = fileOpen("shared/logic/jet-pumps.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    jetLogic = assert(loadstring(src, "=vehicles/jet-pumps.lua"))()
end

local fuelPumps
do
    local f = fileOpen("shared/logic/fuel-pumps.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    fuelPumps = assert(loadstring(src, "=vehicles/fuel-pumps.lua"))()
end

local carmour
do
    local f = fileOpen("shared/logic/carmour.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    carmour = assert(loadstring(src, "=vehicles/carmour.lua"))()
end

-- where defences go on a vehicle: the placement rules and the Airstream's shell and every defence's frame
local carmourPlace, carmourGeo
do
    local f = fileOpen("shared/logic/carmour_place.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    carmourPlace = assert(loadstring(src, "=vehicles/carmour_place.lua"))()
    f = fileOpen("shared/data/carmour_geometry.lua", true)
    src = fileRead(f, fileGetSize(f))
    fileClose(f)
    carmourGeo = carmourPlace.load(assert(loadstring(src, "=vehicles/carmour_geometry.lua"))())
end

local carmourSrv -- server/carmour.lua, built once the roadside helpers it needs exist
local bodySrv -- Bobcat salvage part installation
local lugSrv -- threading the lug nuts to take a wheel off or fit one
local gasSrv -- server/gasbottles.lua, built with it
local towSrv -- server/towing.lua: tow bars and ropes
local radioSrv -- server/radio.lua: the vehicle's radio set (exports radioState, radioWrite)

local rope
do
    local f = fileOpen("shared/logic/rope.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    rope = assert(loadstring(src, "=vehicles/rope.lua"))()
end

local FLUSH_MS = 60000
local WRECK_MS = 30000
local SIM_TICK_MS = 1000

local USED_TICK_MS = 300000

local GLOVEBOX_LOOT = "vehicle_glovebox" -- loot table of a fresh vehicle's glovebox (small items only)

local SELECT_VEHICLES = "SELECT v.id, v.spawn_id, v.type_uname, v.model, v.x, v.y, v.z, v.rx, v.ry, v.rz, v.colors, "
    .. "v.health, v.fuel, v.locked, v.lock_grade, v.trunk_grade, v.ignition, v.handbrake, v.damage, "
    .. "v.carmour, v.gas_bottles, v.key_code, v.keypad_code, "
    .. "v.trailer_id, v.towbar, v.rope_tow_id, v.left_spawn, "
    .. "v.battery, v.battery_since, v.battery_state, v.battery_capacity, v.starter, "
    .. "v.starter_state, v.sunk, v.last_used_at, v.radio, "
    .. "c.id AS container_id, g.id AS glovebox_id, "
    .. "s.x AS spawn_x, s.y AS spawn_y, s.z AS spawn_z, s.rz AS spawn_rz FROM vehicles v "
    .. "LEFT JOIN containers c ON c.owner_vehicle_id = v.id AND c.kind = 'vehicle' "
    .. "LEFT JOIN containers g ON g.owner_vehicle_id = v.id AND g.kind = 'glovebox' "
    .. "LEFT JOIN vehicle_spawns s ON s.id = v.spawn_id"

local INSERT_VEHICLE = "INSERT INTO vehicles (spawn_id, type_uname, model, x, y, z, rx, ry, rz, "
    .. "health, fuel, locked, damage, key_code, trailer_id, battery, battery_since, battery_state, battery_capacity, "
    .. "starter, starter_state) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"

-- Where each vehicle type stands on each point (vehicle_spawn_poses, tools/spawn_ground.py): wheels on the ground and
-- tilted to it, for both headings a point can face. key spawn id * 4096 + model * 2 + flip -> { x, y, z, rx, ry, rz }
-- in "ZXY" order. A point or type without one spawns at the point's own height, level, as upstream.
local poses = {}
local function poseKey(spawnId, model, flip)
    return spawnId * 4096 + (model - 400) * 2 + flip
end
-- (spawn id, model) pairs that fit the point neither way (vehicle_spawn_removed): the point never rolls them
local removed = {}
local function loadPoses(cb)
    -- every row of both tables is wanted, 280k poses and 10k removed pairs once per start: "slow-ok" keeps the two
    -- reads out of the slow query report
    local sql = "SELECT /* slow-ok: every spawn pose, once per start */ spawn_id, model, flip, x, y, z, rx, ry, rz "
        .. "FROM vehicle_spawn_poses"
    local goneSql = "SELECT /* slow-ok: removed pairs, once per start */ spawn_id, model FROM vehicle_spawn_removed"
    db.query(sql, {}, function(rows)
        poses = {}
        for _, r in ipairs(rows or {}) do
            poses[poseKey(r.spawn_id, r.model, r.flip)] = { r.x, r.y, r.z, r.rx, r.ry, r.rz }
        end
        db.query(goneSql, {}, function(gone)
            removed = {}
            for _, r in ipairs(gone or {}) do
                removed[poseKey(r.spawn_id, r.model, 0)] = true
            end
            cb(rows and #rows or 0, gone and #gone or 0)
        end)
    end)
end

-- A tutorial vehicle (spawnTransientVehicle): a real row, so its trunk is a container like any other, but marked
-- transient so it is never flushed, never counts toward the world budget and is deleted on every start.
local INSERT_TRANSIENT = "INSERT INTO vehicles (spawn_id, type_uname, model, x, y, z, rz, health, fuel, locked, "
    .. "damage, battery, battery_since, starter, left_spawn, transient) "
    .. "VALUES (NULL, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, 100, ?, ?, 1, 1)"

local SELECT_SPAWNS = "SELECT id, x, y, z, rz, group_name, type_name, categories, sizes "
    .. "FROM vehicle_spawns WHERE enabled = 1"

local UPDATE_REMAINDER = "UPDATE world_budget SET remainder = ? WHERE category = 'vehicles' AND zone = 'all'"

-- Cooled points with no vehicle still standing on them, in random order
local SELECT_COOLED_SPAWNS = SELECT_SPAWNS
    .. " AND NOT EXISTS (SELECT 1 FROM vehicle_spawn_state st"
    .. " WHERE st.spawn_id = vehicle_spawns.id AND st.next_roll_at > NOW())"
    .. " AND NOT EXISTS (SELECT 1 FROM vehicles v WHERE v.spawn_id = vehicle_spawns.id AND v.left_spawn = 0)"
    .. " ORDER BY RAND() LIMIT ?"

local COOL_SPAWN = "INSERT INTO vehicle_spawn_state (spawn_id, next_roll_at) "
    .. "VALUES (?, DATE_ADD(NOW(), INTERVAL ? SECOND)) ON DUPLICATE KEY UPDATE next_roll_at = VALUES(next_roll_at)"

-- a sunk vehicle (server/ground.lua) stays in the water until staff delete it, but no longer holds a place in the fleet
local SELECT_BUDGET = "SELECT cap, remainder, "
    .. "(SELECT COUNT(*) FROM vehicles WHERE transient = 0 AND sunk = 0) AS alive "
    .. "FROM world_budget WHERE category = 'vehicles' AND zone = 'all'"

local UPSERT_BUDGET = "INSERT INTO world_budget (category, zone, cap, remainder, allowance) "
    .. "VALUES ('vehicles', 'all', ?, 0, 0) ON DUPLICATE KEY UPDATE cap = VALUES(cap), remainder = 0"

-- retires every abandoned vehicle in one statement; RETURNING hands back the ids whose elements go too. A vehicle with
-- a lock fitted (a cut key or a lock and chain: key_code; a combination chain or a walk-in door keypad: keypad_code)
-- is someone's and never retired; nor is one whose custom lock somebody forced (custom_lock_forced), or breaking a lock
-- would also start the countdown (2026-12-25: Kaija's TowTruck, forced by another player a week before). A trailer
-- takes no key (only the Airstream's walk-in door takes a lock), so its age
-- runs from the last time it was hooked up: one hitched now is never retired, and every hitch, the one put back after
-- a restart included, and every unhitch stamps it (2026-12-04: Kaija's Artict1, hitched to her parked tanker through
-- every restart, was retired three days after she last hitched it by hand, with her cargo in it). The derived table
-- lets the DELETE read the hitches of the table it deletes from.
local DELETE_ABANDONED = "DELETE FROM vehicles WHERE left_spawn = 1 AND sunk = 0 "
    .. "AND lock_grade <> 3 AND custom_lock_forced = 0 AND keypad_code IS NULL "
    .. "AND COALESCE(last_used_at, updated_at) < DATE_SUB(NOW(), INTERVAL ? DAY) "
    .. "AND id NOT IN (SELECT trailer_id FROM (SELECT trailer_id FROM vehicles WHERE trailer_id IS NOT NULL) hooked) "
    .. "RETURNING id, type_uname, x, y, z"

-- Every vehicle row that is deleted leaves a row in vehicle_removals: which one, why, where, and who for a staff
-- removal. Written where the DELETE is issued, not where the element is destroyed, so a vehicle that has no element
-- (already destroyed, or retired by the abandoned sweep) is still recorded. Bulk removals pass count and no id.
local INSERT_REMOVAL = "INSERT INTO vehicle_removals (vehicle_id, type_uname, reason, actor, x, y, z, count) "
    .. "VALUES (?, ?, ?, ?, ?, ?, ?, ?)"

local function logRemoval(reason, id, uname, x, y, z, actor, count)
    local who = nil
    if actor ~= nil then
        who = isElement(actor) and getPlayerName(actor) or tostring(actor)
    end
    db.exec(INSERT_REMOVAL, { id, uname, reason, who, x, y, z, count or 1, n = 8 })
end

local settings = {}
local types = nil -- spawn.index(...) of the data resource's vehicle types
-- vehicle element -> { id, uname, fuel, locked, keyCode, trailerId, containerId, spawnId, spawnX, spawnY,
-- leftSpawn, rest, touched, drivenUntil }
local info = {}
local activeActions = {} -- player -> { actionType, vehicle, timer, extra }
local rolling = false
local refilling = false
local refillTimer = nil
for _, pump in ipairs(fuelPumps) do
    pump.stock = math.random() * pump.stockMax -- upstream frandom(startamount); not persisted
end

local function setting(key, default)
    return tonumber(settings[key]) or default
end

-- a vehicle's log line: its database id, model and position next to the given fields
local function vehicleLine(vehicle, fields)
    local i = info[vehicle]
    fields.vehicle_id = i and i.id
    if isElement(vehicle) then
        fields.model = getElementModel(vehicle)
    end
    return logAt(fields, vehicle)
end

-- Puts a spawn point on cooldown (its vehicle was destroyed or driven away): vehicles.cooldown_hours ± jitter.
local function coolPoint(spawnId)
    if not spawnId then
        return
    end
    local base = setting("vehicles.cooldown_hours", 6) * 3600
    local secs = budget.cooldown(base, setting("vehicles.cooldown_jitter", 0.33), math.random)
    db.exec(COOL_SPAWN, { spawnId, secs })
end

local function playerPositions()
    local out = {}
    for _, p in ipairs(getElementsByType("player")) do
        local x, y = getElementPosition(p)
        out[#out + 1] = { x = x, y = y }
    end
    return out
end

-- Entering a vehicle, opening its trunk, hitching it as a trailer, using its walk-in door or standing in or on it
-- stamps last_used_at (at most once per USED_TICK_MS); the abandon rule only removes vehicles nobody has touched that
-- way for vehicles.abandon_days. A trailer is never entered, so an Airstream lived in would otherwise look abandoned.
local function markUsed(v)
    local i = info[v]
    if not i then
        return
    end
    i.touched = true -- ground.lua keeps an unused car on its stall; once someone has used it, the anchor follows them
    local now = getTickCount()
    if now - i.usedTick >= USED_TICK_MS then
        i.usedTick = now
        db.exec("UPDATE vehicles SET last_used_at = NOW() WHERE id = ?", { i.id })
    end
end

local function unixNow()
    return getRealTime().timestamp
end

-- the battery's level now; nil: none in the bay
local function batteryLevel(inf)
    return battery.current(inf.battery, inf.batterySince, unixNow(), inf.batteryCapacity)
end

-- tight: the part is bolted and the car can use it. A loose part is in the bay but not connected.
local function batteryConnected(inf)
    return inf.batteryState == bay.TIGHT and inf.battery ~= nil
end

local function toast(player, code)
    if isElement(player) then
        triggerClientEvent(player, "toastShown", player, code)
    end
end

-- The battery's whole percent for the driver's dashboard (hud), false with none fitted; sent only when it changes.
local function publishBattery(v, inf)
    if not isElement(v) or not inf then
        return
    end
    local level = inf.bay and batteryLevel(inf)
    local shown = level and math.floor(level + 0.5) or false
    if inf.batteryShown ~= shown then
        inf.batteryShown = shown
        setElementData(v, "vehicles.battery", shown, "broadcast", "deny")
    end
end

-- The engine bay's part states for the HUD key hints (battery state * 10 + starter state: 22 = both tight).
local function publishBayState(inf)
    local v = inf and inf.vehicle
    if not isElement(v) or not inf.bay then
        return
    end
    local packed = inf.batteryState * 10 + inf.starterState
    if inf.bayShown ~= packed then
        inf.bayShown = packed
        setElementData(v, "vehicles.bayState", packed, "broadcast", "deny")
    end
end

-- The dashboard's performances (hud/client/dashboard.lua): the key turned (code false: it started, else why not) or
-- the engine died under the driver (NO_FUEL, DAMAGED, STALL, BATTERY_FLAT, NO_BATTERY).
-- code: false when it started, else why not. how: what turned it ("key", "twist", "screwdriver", "pick", "nokey"),
-- false for a vehicle with no ignition lock: the dashboard draws the ignition by it (hud/client/dashboard.lua)
-- A refusal (any code but false and ACC) also tells the driver why and what to do (engineHintShown,
-- client/ignition.lua) and logs vehicle.startRefused, the same refusal of the same vehicle at most once a minute.
-- why: the reason told, when finer than the dashboard's code (BATTERY_LOOSE, STARTER_MISSING, IGN_NEED_SCREWDRIVER);
-- false keeps it to the dashboard (work at the barrel began, or a toast already said why).
local function engineCranked(player, v, code, how, why)
    if not isElement(player) then
        return
    end
    triggerClientEvent(player, "engineCranked", v, code or false, how or false)
    if not code or code == "ACC" or why == false then
        return
    end
    why = why or code
    -- the tool that repairs a wrecked engine, named in the hint
    local tool = why == "DAMAGED" and vlogic.repairToolForHealth(getElementHealth(v)) or false
    triggerClientEvent(player, "engineHintShown", v, why, tool)
    local inf = info[v]
    local now = getTickCount()
    if inf and inf.refusedWhy == why and now - (inf.refusedAt or 0) < 60000 then
        return
    end
    if inf then
        inf.refusedWhy, inf.refusedAt = why, now
    end
    log.event("vehicle.startRefused", vehicleLine(v, { player = player, ok = false, code = why, how = how or nil }))
end

local function engineStalled(v, code)
    local driver = getVehicleController(v)
    log.event("vehicle.engineStalled", vehicleLine(v, { player = driver or nil, code = code }))
    if driver then
        triggerClientEvent(driver, "engineStalled", v, code)
    end
end

local function charId(player)
    return exports.character:getCharacterId(player)
end

local function loadTypes()
    local list = {}
    for _, uname in ipairs(exports.data:vehicleTypes()) do
        list[#list + 1] = exports.data:vehicleType(uname)
    end
    return spawn.index(list)
end

-- A vehicle on four bare hubs is frozen once it has dropped onto them. Only a syncing client's physics drops it: frozen
-- with no syncer (just created, or nobody near when the last wheel came off), it stayed at the height its wheels had
-- held it at and floated there for good, the frozen pose being what every restart restored (2026-12-05, Rancher Lure
-- #3434). So the freeze waits for a syncer, and comes as soon as the fall is over: unfrozen on a slope it slides, and
-- letting it go at every start of the resource walked it downhill. The pose it settled in is saved with its damage
-- (`hubs`); a row still at that pose is frozen at once, and one moved off it since drops again.
local updateWheelFreeze = (function()
    local POLL_MS = 100
    local MOVED = 0.05 -- metres from where it was let go: the syncer's physics has it
    local LANDED = 0.01 -- vertical speed (metres per 1/50 s) under which the fall is over
    local FALLING = 0.06 -- faster down than this it is still in the air, whatever the time
    local DROP_MS = 2000 -- from its first move to the freeze at the latest (a slide down a steep slope)
    local NUDGE_MS, NUDGE = 500, -0.005 -- a car just created can rest in the air until something wakes its physics
    local STILL_MS = 20000 -- never moved for all the nudges, with its syncer this close: it was on its hubs already
    local STILL_R = 50
    local OFF_POSE = 0.15 -- metres off its settled pose that something moved it

    local drops = {} -- vehicle -> { timer, x, y, z, at, movedAt }: unfrozen until it has dropped; no timer: no syncer
    local settled = {} -- vehicle -> { x, y, z } it was frozen at

    local function allHubs(v)
        local frontLeft, rearLeft, frontRight, rearRight = getVehicleWheelStates(v)
        return frontLeft == 2 and rearLeft == 2 and frontRight == 2 and rearRight == 2
    end

    local function offPose(v, pose)
        local x, y, z = getElementPosition(v)
        return getDistanceBetweenPoints3D(x, y, z, pose[1], pose[2], pose[3]) > OFF_POSE
    end

    local function stopTimer(d)
        if d and isTimer(d.timer) then
            killTimer(d.timer)
        end
    end

    -- The position is set again so the syncer, which slid on until the freeze reached it, goes back to this one.
    local function settle(v)
        local x, y, z = getElementPosition(v)
        local rx, ry, rz = getElementRotation(v)
        stopTimer(drops[v])
        drops[v] = nil
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementFrozen(v, true)
        setElementPosition(v, x, y, z)
        setElementRotation(v, rx, ry, rz)
        settled[v] = { x, y, z }
    end

    local function poll(v, d)
        if not isElement(v) or drops[v] ~= d or not allHubs(v) then
            return stopTimer(d)
        end
        local syncer = getElementSyncer(v)
        if not syncer then
            d.x = nil
            return stopTimer(d) -- onElementStartSync takes it up again
        end
        if isElementFrozen(v) then -- held by something else (a replay, staff): it drops once let go
            d.x = nil
            return
        end
        local now = getTickCount()
        local x, y, z = getElementPosition(v)
        if not d.x then
            d.x, d.y, d.z, d.at, d.movedAt, d.nudged = x, y, z, now, nil, 0
        end
        if not d.movedAt and getDistanceBetweenPoints3D(x, y, z, d.x, d.y, d.z) < MOVED then
            local px, py, pz = getElementPosition(syncer)
            if now - d.at >= STILL_MS and getDistanceBetweenPoints3D(x, y, z, px, py, pz) <= STILL_R then
                settle(v)
            elseif now - d.nudged >= NUDGE_MS then
                d.nudged = now
                setElementVelocity(v, 0, 0, NUDGE)
            end
            return
        end
        d.movedAt = d.movedAt or now
        local _, _, vz = getElementVelocity(v)
        if math.abs(vz) < LANDED or (now - d.movedAt >= DROP_MS and vz > -FALLING) then
            settle(v)
        end
    end

    local function watch(v)
        local d = drops[v]
        stopTimer(d)
        d.x = nil
        d.timer = setTimer(function() -- a closure: setTimer copies a table passed as an argument
            poll(v, d)
        end, POLL_MS, 0)
    end

    -- pose: where the saved row had settled, nil when it has not
    local function update(v, pose)
        stopTimer(drops[v])
        drops[v], settled[v] = nil, nil
        -- Restoring saved wheel states can run while the restart handoff puts an aircraft back in flight.
        local vehicleType = getVehicleType(v)
        if vehicleType == "Plane" or vehicleType == "Helicopter" then
            return
        end
        if allHubs(v) and type(pose) == "table" and #pose == 3 and not offPose(v, pose) then
            setElementFrozen(v, true)
            settled[v] = pose
            return
        end
        setElementFrozen(v, false)
        if allHubs(v) then
            drops[v] = {}
            if getElementSyncer(v) then
                watch(v)
            end
        end
    end

    lockwork.hubs = {
        pose = function(v)
            return settled[v]
        end,
        -- a client held it still while it should have dropped (client/floorhold.lua)
        dropAgain = function(v)
            if drops[v] or settled[v] then
                update(v)
            end
        end,
    }

    -- A settled one moved while frozen (staff, a rescue, a tow) would hang where it was put: it drops again there.
    setTimer(function()
        for v, pose in pairs(settled) do
            if
                isElementFrozen(v)
                and not (info[v] and info[v].replayHold)
                and not getVehicleTowingVehicle(v)
                and offPose(v, pose)
            then
                update(v)
            end
        end
    end, 1000, 0)

    addEventHandler("onElementStartSync", resourceRoot, function()
        if drops[source] then
            watch(source)
        end
    end)

    addEventHandler("onElementDestroy", resourceRoot, function()
        stopTimer(drops[source])
        drops[source], settled[source] = nil, nil
    end)

    return update
end)()

-- A locked vehicle stays locked when it loses a door, but the gap is an opening the lock does not cover: whoever gets
-- in through it (or drags the driver out through it) is let in, as GTA's own lock does. `door` is
-- onVehicleStartEnter's (0 front left, 1 front right, 2 rear left, 3 rear right, MTA door states 2 to 5). Only the
-- doors the model has count, and a doorless vehicle (a chained bike) has no gap whatever its door states say.
local function enteringThroughMissingDoor(vehicle, door)
    local state = tonumber(door) and door + 2
    local model = getElementModel(vehicle)
    local vt = info[vehicle] and exports.data:vehicleType(info[vehicle].uname)
    if not state or vlogic.isDoorless(model, vt and vt.notLockable) then
        return false
    end
    for _, d in ipairs(vlogic.sideDoors(model)) do
        if d == state then
            return getVehicleDoorState(vehicle, d) == 4
        end
    end
    return false
end

-- The boot lid the model has has come off (MTA door 1): its trunk lies open to anyone, locked or not. A trunk with no
-- lid in the model (a bus's side lockers, the Infernus's frunk, a box van's back) stays behind the lock.
local function bootLidGone(vehicle)
    return vlogic.hasBootLid(getElementModel(vehicle)) and getVehicleDoorState(vehicle, 1) == 4
end

-- Something a lock still closes: a side door the model has, or a trunk whose lid (if the model has one) is on. A
-- doorless vehicle's lock is its chain, so it always has one.
local function hasLockable(vehicle, inf)
    local model = getElementModel(vehicle)
    local vt = inf and exports.data:vehicleType(inf.uname)
    if vlogic.isDoorless(model, vt and vt.notLockable) then
        return true
    end
    for _, d in ipairs(vlogic.sideDoors(model)) do
        if getVehicleDoorState(vehicle, d) ~= 4 then
            return true
        end
    end
    return vt ~= nil and (vt.trunkSize or 0) > 0 and not bootLidGone(vehicle)
end

local function applyDamage(v, d)
    if type(d) ~= "table" then
        return
    end
    for i, s in ipairs(d.panels or {}) do
        setVehiclePanelState(v, i - 1, s)
    end
    for i, s in ipairs(d.doors or {}) do
        setVehicleDoorState(v, i + 1, s) -- MTA doors 2..5 are the side doors (0 bonnet, 1 boot)
    end
    if d.hood ~= nil then
        setVehicleDoorState(v, 0, d.hood, false)
    end
    if d.tailgate ~= nil then
        setVehicleDoorState(v, 1, d.tailgate, false)
    end
    for i, s in ipairs(d.lights or {}) do
        setVehicleLightState(v, i - 1, s)
    end
    local t = d.tires
    if t and #t == 4 then
        setVehicleWheelStates(v, t[1], t[2], t[3], t[4])
        updateWheelFreeze(v, d.hubs)
    end
end

-- Paint is stored as the 12 RGB values of getVehicleColor(v, true), comma separated; MTA picks random colours on
-- every createVehicle, so without this a resource restart repaints every vehicle.
local function parseColors(s)
    if type(s) ~= "string" or s == "" then
        return nil
    end
    local out = {}
    for n in s:gmatch("%d+") do
        n = tonumber(n)
        if n > 255 then
            return nil
        end
        out[#out + 1] = n
    end
    return #out == 12 and out or nil
end

-- Metres of XY. A GTA car-path node sits further out than suspension settle; ground.lua uses the same distance
-- when it puts a vehicle back. Driving, a push and a rope tow rewrite `rest` before that check.
local PARK_SNAP = 8

local function angDiff(a, b)
    return math.abs((((a - b) + 180) % 360) - 180)
end

-- The pose this type was given at this point (vehicle_spawn_poses), or nil. Both headings share the spot; the
-- one closer to the point's own heading wins when the stored heading was the road's, not the parking stall's.
local function parkedPose(row)
    local sid, model = tonumber(row.spawn_id), tonumber(row.model)
    if not sid or not model then
        return nil
    end
    local a, b = poses[poseKey(sid, model, 0)], poses[poseKey(sid, model, 1)]
    if not a then
        return b
    end
    if not b then
        return a
    end
    local base = tonumber(row.spawn_rz) or tonumber(row.rz) or 0
    if angDiff(a[6], base) <= angDiff(b[6], base) then
        return a
    end
    return b
end

-- A flush can already have stored the road node (see server/ground.lua). An untouched vehicle still at its
-- point is created on the pose instead, so a restart does not bring it back in the middle of the road.
local function healPark(row)
    if (tonumber(row.left_spawn) or 0) > 0 then
        return
    end
    if row.last_used_at and row.last_used_at ~= false then
        return
    end
    local sx, sy = tonumber(row.spawn_x), tonumber(row.spawn_y)
    if not sx or not sy then
        return
    end
    local x, y = tonumber(row.x) or 0, tonumber(row.y) or 0
    local dx, dy = x - sx, y - sy
    if dx * dx + dy * dy <= PARK_SNAP * PARK_SNAP then
        return
    end
    row._from = { x, y, tonumber(row.z) or 0 }
    local pose = parkedPose(row)
    if pose then
        row.x, row.y, row.z, row.rx, row.ry, row.rz = pose[1], pose[2], pose[3], pose[4], pose[5], pose[6]
    else
        row.x, row.y = sx, sy
        row.z = tonumber(row.spawn_z) or row.z
        row.rx, row.ry = 0, 0
        row.rz = tonumber(row.spawn_rz) or row.rz
    end
end

-- row: a vehicles table row joined with containers; fresh: a vehicle that has just spawned (its glovebox is stocked)
local function create(row, fresh)
    healPark(row)
    local v = createVehicle(row.model, row.x, row.y, row.z, 0, 0, row.rz)
    local rx, ry = tonumber(row.rx) or 0, tonumber(row.ry) or 0
    if v and (rx ~= 0 or ry ~= 0) then -- tilted to its slope; stored in "ZXY" order (the GTA object convention)
        setElementRotation(v, rx, ry, tonumber(row.rz) or 0, "ZXY")
    end
    if not v then
        log.event("vehicle.createFailed", { vehicle_id = row.id, uname = row.type_uname, model = row.model }, "warn")
        return nil
    end
    local paint = parseColors(row.colors)
    if paint then
        setVehicleColor(v, unpack(paint))
    else
        db.exec(
            "UPDATE vehicles SET colors = ? WHERE id = ?",
            { table.concat({ getVehicleColor(v, true) }, ","), row.id }
        )
    end
    setElementHealth(v, math.max(0, math.min(vlogic.HEALTH_MAX, tonumber(row.health) or vlogic.HEALTH_MAX)))
    setVehicleEngineState(v, false)
    local lockState = tonumber(row.locked) or 0
    setVehicleLocked(v, lockState > 0)
    if row.damage and row.damage ~= "" and row.damage ~= false then
        applyDamage(v, fromJSON(row.damage))
    end
    setElementData(v, "vehicles.id", row.id, "broadcast", "deny")
    setElementData(v, "vehicles.type", row.type_uname, "broadcast", "deny")
    setElementData(v, "vehicles.fuel", tonumber(row.fuel) or 0, "broadcast", "deny")
    setElementData(v, "vehicles.locked", lockState, "broadcast", "deny")
    -- the driver's handbrake: false never set (the clients' automatic hold), 1 set, 0 released
    local brake = row.handbrake ~= nil and row.handbrake ~= false and tonumber(row.handbrake) or nil
    setElementData(v, "vehicles.handbrake", brake or false, "broadcast", "deny")

    local lockType = exports.data:vehicleType(row.type_uname)
    if row.keypad_code and row.keypad_code ~= "" and not (lockType and lockType.door) then
        setElementData(v, "vehicles.combinationLock", true, "broadcast", "deny")
    end

    local cid = row.container_id and tonumber(row.container_id) or nil
    setElementData(v, "vehicles.containerId", cid or false, "broadcast", "deny")
    local gid = row.glovebox_id and tonumber(row.glovebox_id) or nil

    info[v] = {
        vehicle = v,
        id = row.id,
        uname = row.type_uname,
        fuel = tonumber(row.fuel) or 0,
        locked = lockState,
        handbrake = brake,
        keyCode = row.key_code and tonumber(row.key_code) or nil,
        lockGrade = tonumber(row.lock_grade) or vlogic.GRADE_FACTORY, -- 0 once a Screwdriver has forced the lock
        trunkGrade = tonumber(row.trunk_grade) or vlogic.GRADE_FACTORY, -- 0: the trunk's own lock forced, it opens
        -- 0 intact, 1 hotwired, 2 forced. A vehicle just spawned comes from a row made here, with no column yet:
        -- its ignition is whole (the column's default)
        ignition = tonumber(row.ignition) or (fresh and lockwork.ign.INTACT or lockwork.ign.HOTWIRED),
        keypad = row.keypad_code or nil, -- a walk-in door's keypad: "" installed, no code yet; "1234" its code
        trailerId = row.trailer_id and tonumber(row.trailer_id) or nil,
        containerId = cid,
        gloveboxId = gid,
        spawnId = row.spawn_id and tonumber(row.spawn_id) or nil,
        spawnX = row.spawn_x and tonumber(row.spawn_x) or nil,
        spawnY = row.spawn_y and tonumber(row.spawn_y) or nil,
        leftSpawn = (tonumber(row.left_spawn) or 0) > 0,
        -- where ground.lua puts it back when GTA drops it on a road node. Driving, a push or a rope rewrites this.
        rest = {
            x = tonumber(row.x) or 0,
            y = tonumber(row.y) or 0,
            z = tonumber(row.z) or 0,
            rx = tonumber(row.rx) or 0,
            ry = tonumber(row.ry) or 0,
            rz = tonumber(row.rz) or 0,
        },
        touched = row.last_used_at ~= nil and row.last_used_at ~= false,
        transient = row.transient == true,
        sunk = (tonumber(row.sunk) or 0) > 0,
        damage = row.damage and row.damage ~= "" and row.damage ~= false and fromJSON(row.damage) or {},
        usedTick = 0,
        bay = false,
        battery = nil,
        batterySince = row.battery_since and tonumber(row.battery_since) or unixNow(),
        batteryState = bay.MISSING,
        batteryCapacity = battery.capacityOf(row.battery_capacity), -- amp-hours; NULL is the default size
        -- starts left (0: dead). nil with a tight state is a fresh motor, including a row from before this was tracked.
        starter = nil,
        starterState = bay.TIGHT,
    }
    local charge = row.battery and tonumber(row.battery) or nil
    local life = (row.starter ~= nil and row.starter ~= false) and tonumber(row.starter) or nil
    info[v].battery, info[v].batteryState = bay.normalizeBattery(charge, row.battery_state)
    info[v].starter, info[v].starterState = bay.normalizeStarter(life, row.starter_state)
    local bayType = exports.data:vehicleType(row.type_uname)
    info[v].bay = battery.hasBay(row.model, bayType, vlogic.DOORLESS_MODELS)
    setElementData(v, "vehicles.bay", info[v].bay, "broadcast", "deny")
    local category = bayType and bayType.category
    if not bay.hasStarter(category) then
        info[v].starter, info[v].starterState = nil, bay.NONE
    end
    -- what lies over the engine: the bonnet (door 0), a cowl the clients turn (vehicles.cowl), or nothing
    info[v].cover = vlogic.engineCover(row.model, category)
    setElementData(v, "vehicles.cover", info[v].cover or false, "broadcast", "deny")
    if info[v].cover == "cowl" then
        info[v].cowlOpen = false
        setElementData(v, "vehicles.cowl", false, "broadcast", "deny")
    end
    publishBattery(v, info[v])
    publishBayState(info[v])

    carmourSrv.load(v, row.carmour)
    gasSrv.load(v, row.gas_bottles)
    towSrv.load(v, row)
    bodySrv.restore(v, info[v]) -- body parts fitted by hand and not yet tightened
    if radioSrv then
        radioSrv.load(v, row) -- the radio set's kind and settings, published for the clients
    end

    -- If the vehicle has trunk capacity but no container row yet, create one
    local vt = exports.data:vehicleType(row.type_uname)
    if vt and (vt.trunkSize or 0) > 0 and not cid then
        db.exec(
            "INSERT INTO containers (kind, size, owner_vehicle_id) VALUES ('vehicle', ?, ?)",
            { vt.trunkSize, row.id },
            function(ok, _, _, insertId)
                if ok and insertId and isElement(v) and info[v] then
                    info[v].containerId = insertId
                    setElementData(v, "vehicles.containerId", insertId, "broadcast", "deny")
                    -- upstream loot-vehicle.pwn: a vehicle that has just spawned gets random(trunksize / 3) items
                    -- from its type's loot table in the trunk
                    local most = math.floor(vt.trunkSize / 3) - 1
                    if fresh and vt.lootTable and most > 0 then
                        exports.loot:stockVehicleContainer(insertId, vt.lootTable, math.random(0, most))
                    end
                end
            end
        )
    end

    -- every client draws the ignition by it (hud dashboard): 0 intact, 1 hotwired, 2 forced; none on a vehicle with
    -- no ignition lock (a pushbike, an aircraft, a trailer)
    if lockwork.ign.needsKey(vt) then
        setElementData(v, "vehicles.ignition", info[v].ignition, "broadcast", "deny")
    end

    -- a cab has a glovebox (vehicle types: glovebox = its size) reached from the front seats; its row is made like the
    -- trunk's, and a vehicle that has just spawned gets a few small items in it
    if vt and (vt.glovebox or 0) > 0 then
        setElementData(v, "vehicles.glovebox", true, "broadcast", "deny")
        if not gid then
            db.exec(
                "INSERT INTO containers (kind, size, owner_vehicle_id) VALUES ('glovebox', ?, ?)",
                { vt.glovebox, row.id },
                function(ok, _, _, insertId)
                    if ok and insertId and isElement(v) and info[v] then
                        info[v].gloveboxId = insertId
                        if fresh then
                            exports.loot:stockVehicleContainer(insertId, GLOVEBOX_LOOT, math.random(0, 2))
                            if lockwork.ignition and not info[v].transient then
                                -- a staff spawn has no spawn point: its key is always in
                                lockwork.ignition.stockKey(v, info[v], insertId, not row.spawn_id)
                            end
                        end
                    end
                end
            )
        end
    end

    if row._from then
        log.event(
            "vehicle.rescued",
            vehicleLine(v, {
                from_x = row._from[1],
                from_y = row._from[2],
                from_z = row._from[3],
                to_x = info[v].rest.x,
                to_y = info[v].rest.y,
                to_z = info[v].rest.z,
                reason = "road_snap",
            }),
            "warn"
        )
    end

    return v
end

local function forget(v)
    towSrv.lost(v, "removed") -- a rope on it falls to the ground
    info[v] = nil
end

local function count()
    local n = 0
    for _, i in pairs(info) do
        if not i.transient and not i.sunk then
            n = n + 1
        end
    end
    return n
end

-- Rolls one spawn point (a vehicle_spawns row) with the given per-point chance. Returns true when a vehicle is
-- being inserted; cb(vehicle or nil) when the insert is in.
local function spawnAt(s, chance, cb)
    local r = spawn.roll(s, types, chance, math.random, function(t)
        return not removed[poseKey(s.id, t.model, 0)]
    end)
    if not r then
        return false
    end
    local t = r.type
    local damage = spawn.damage(t.category, math.random)
    local isLocked = spawn.locked(t, damage, math.random)
    local row = {
        spawn_id = s.id,
        spawn_x = s.x,
        spawn_y = s.y,
        type_uname = t.uname,
        model = t.model,
        x = s.x,
        y = s.y,
        z = s.z,
        rz = r.rz,
        health = spawn.health(math.random),
        fuel = spawn.fuel(t.maxFuel or 0, math.random),
        locked = isLocked and vlogic.LOCK_DEFAULT or vlogic.LOCK_OPEN,
        damage = damage and toJSON(damage) or nil,
        key_code = nil,
        trailer_id = nil,
        battery_since = unixNow(),
        -- deviation from upstream: many spawn with the battery and/or the starter motor already taken out
        battery_state = bay.TIGHT,
        starter = starter.spawnLife(math.random),
        starter_state = bay.TIGHT,
    }
    local flip = math.abs(((r.rz - s.rz) % 360) - 180) < 1 and 1 or 0
    -- a type that fits only one way always faces that way
    local pose = poses[poseKey(s.id, t.model, flip)] or poses[poseKey(s.id, t.model, 1 - flip)]
    if pose then
        row.x, row.y, row.z, row.rx, row.ry, row.rz = pose[1], pose[2], pose[3], pose[4], pose[5], pose[6]
    end
    row.battery, row.battery_capacity = battery.spawnBattery(math.random)
    if row.battery == nil then
        row.battery_state = bay.MISSING
    end
    if not bay.hasStarter(t.category) then
        row.starter = nil -- aircraft: no starter motor (the row's state is ignored on load)
    elseif starter.spawnMissing(math.random) then
        row.starter, row.starter_state = nil, bay.MISSING
    end
    local params = {
        row.spawn_id,
        row.type_uname,
        row.model,
        row.x,
        row.y,
        row.z,
        row.rx or 0,
        row.ry or 0,
        row.rz,
        row.health,
        row.fuel,
        row.locked,
        row.damage,
        row.key_code,
        row.trailer_id,
        row.battery,
        row.battery_since,
        row.battery_state,
        row.battery_capacity,
        row.starter,
        row.starter_state,
        n = 21,
    }
    db.exec(INSERT_VEHICLE, params, function(ok, ctx, _, insertId)
        local v = nil
        if ok and insertId then
            ctx.id = insertId
            v = create(ctx, true)
        end
        if cb then
            cb(v)
        end
    end, row)
    return true
end

-- Rolls every enabled spawn point once and stores the winners; the result sets the carrying capacity
-- (world_budget 'vehicles'/'all') and puts the used points on cooldown. cb(created) when all inserts are in.
local function rollAll(cb)
    if rolling then
        return false
    end
    rolling = true
    local chance = setting("vehicles.spawn_chance", spawn.DEFAULT_CHANCE)
    db.query(SELECT_SPAWNS, {}, function(rows)
        if not rows then
            rolling = false
            return
        end
        local pending, created = 0, 0
        local function done()
            if pending == 0 then
                rolling = false
                local cap = budget.cap(created, settings["vehicles.cap_multiplier"])
                db.exec(UPSERT_BUDGET, { cap }, function()
                    -- cap_multiplier above 1 leaves the roll short of the fleet target; place the rest now
                    if cap > created then
                        fillToCap()
                    end
                end)
                log.event("vehicle.rolled", { spawns = #rows, created = created, cap = cap })
                triggerEvent("vehiclesSpawned", resourceRoot, created)
                if cb then
                    cb(created)
                end
            end
        end
        for _, s in ipairs(rows) do
            local started = spawnAt(s, chance, function(v)
                pending = pending - 1
                if v then
                    created = created + 1
                    coolPoint(info[v].spawnId)
                end
                done()
            end)
            if started then
                pending = pending + 1
            end
        end
        done()
    end)
    return true
end

-- Spawns up to n vehicles on random cooled points clear of players.
-- quiet: a manual top-up, so nothing is posted per vehicle. cb(spawned) runs after the inserts land.
local function spawnBatch(n, quiet, cb)
    local minDist = setting("world.min_player_distance", 150)
    db.query(SELECT_COOLED_SPAWNS, { math.max(8, n * 8) }, function(rows)
        if not rows then
            return cb(0)
        end
        local pending, spawned, started = 0, 0, 0
        local function finish()
            if pending == 0 then
                cb(spawned)
            end
        end
        for _, s in ipairs(budget.pickClear(rows, playerPositions(), minDist, n * 4, math.random)) do
            if started >= n then
                break
            end
            local placed = spawnAt(s, 100, function(v)
                pending = pending - 1
                if v then
                    spawned = spawned + 1
                    coolPoint(info[v].spawnId)
                    if not quiet then
                        log.event("vehicle.spawned", vehicleLine(v, { uname = info[v].uname, reason = "refill" }))
                        triggerEvent("vehicleRefillSpawned", v)
                    end
                end
                finish()
            end)
            if placed then
                started = started + 1
                pending = pending + 1
            end
        end
        finish()
    end)
end

-- Spawns up to n vehicles on random cooled points clear of players; cb(spawned) when the rolls are started.
local function refillSpawns(n, cb)
    spawnBatch(n, false, cb)
end

-- The ADR 0001 refill tick: retire abandoned vehicles, then spend the refill the deficit earned this interval.
local function refillTick()
    if rolling or refilling then
        return
    end
    refilling = true
    local function finish()
        refilling = false
    end
    db.query(DELETE_ABANDONED, { setting("vehicles.abandon_days", 3) }, function(rows)
        local abandoned = 0
        for _, r in ipairs(rows or {}) do
            local id = tonumber(r.id)
            logRemoval("abandoned", id, r.type_uname, r.x, r.y, r.z)
            for v, i in pairs(info) do
                if i.id == id then
                    log.event("vehicle.removed", vehicleLine(v, { uname = i.uname, reason = "abandoned" }))
                    forget(v)
                    if isElement(v) then
                        destroyElement(v)
                    end
                end
            end
            abandoned = abandoned + 1
        end
        db.query(SELECT_BUDGET, {}, function(brows)
            local b = brows and brows[1]
            if not b then
                -- a world rolled before the budget existed: its current stock becomes the capacity
                local cap = budget.cap(count(), settings["vehicles.cap_multiplier"])
                db.exec(UPSERT_BUDGET, { cap })
                util.log("vehicles", "info", "refill: budget created from the %d vehicles alive, cap %d", count(), cap)
                return finish()
            end
            local cap, alive = tonumber(b.cap) or 0, (tonumber(b.alive) or 0) - abandoned
            local rate, floor = setting("vehicles.refill_rate", 0.10), setting("vehicles.refill_floor", 0.02)
            local interval = setting("world.refill_interval_s", 300)
            local spawns, remainder = budget.refill(cap, alive, tonumber(b.remainder) or 0, rate, floor, interval)
            local function store(spawned)
                db.exec(UPDATE_REMAINDER, { remainder })
                log.event("vehicle.refillTicked", { cap = cap, alive = alive, removed = abandoned, spawned = spawned })
                finish()
            end
            if spawns <= 0 then
                return store(0)
            end
            refillSpawns(spawns, store)
        end)
    end)
end

-- Restart handoff: stopping the resource destroys every vehicle element and the start rebuilds them from MariaDB,
-- which would drop drivers on the road with the engine off. The stop leaves each vehicle's live motion and switches
-- in root element data and each occupant's seat in their own, which outlive the resource; the load puts it all back.
local HANDOFF_KEY, SEAT_KEY, HANDOFF_TTL_S = "vehicles.handoff", "vehicles.handoffSeat", 120
local AIRCRAFT_HANDOFF_HOLD_MS = 10000

local function saveHandoff()
    local list, now = {}, unixNow()
    for v, i in pairs(info) do
        if isElement(v) and not i.transient then
            local x, y, z = getElementPosition(v)
            local rx, ry, rz = getElementRotation(v)
            local vx, vy, vz = getElementVelocity(v)
            local tx, ty, tz = getElementAngularVelocity(v)
            local kind = getVehicleType(v)
            list[tostring(i.id)] = {
                pos = { x, y, z, rx, ry, rz },
                vel = { vx, vy, vz, tx, ty, tz },
                engine = getVehicleEngineState(v),
                lights = getVehicleOverrideLights(v),
                acc = i.acc or false,
                airborne = (kind == "Helicopter" or kind == "Plane")
                    and not isVehicleOnGround(v)
                    and not isElementInWater(v),
            }
            for seat, ped in pairs(getVehicleOccupants(v) or {}) do
                if getElementType(ped) == "player" then
                    setElementData(ped, SEAT_KEY, { id = i.id, seat = seat, at = now }, false)
                end
            end
        end
    end
    setElementData(root, HANDOFF_KEY, { at = now, list = list }, false)
end

-- Takes the handoff a stop left (nil when there is none or it is stale) and clears it.
local function takeHandoff()
    local h = getElementData(root, HANDOFF_KEY)
    removeElementData(root, HANDOFF_KEY)
    if type(h) ~= "table" or type(h.list) ~= "table" or unixNow() - (tonumber(h.at) or 0) > HANDOFF_TTL_S then
        return nil
    end
    return h.list
end

local function applyHandoff(v, s)
    local p, m = s.pos, s.vel
    setElementPosition(v, p[1], p[2], p[3])
    setElementRotation(v, p[4], p[5], p[6])
    local i = info[v]
    -- create() puts an unused car back on its stall and that is the pose ground.lua keeps. A car someone has
    -- used keeps the live position from the stop, which can sit a flush ahead of the stored row.
    if i and i.rest and (i.touched or i.leftSpawn) then
        local rx, ry, rz = getElementRotation(v, "ZXY")
        i.rest = { x = p[1], y = p[2], z = p[3], rx = rx, ry = ry, rz = rz }
    end
    if s.engine then
        setVehicleEngineState(v, true)
    end
    if s.lights then
        setVehicleOverrideLights(v, s.lights)
    end
    if s.acc and info[v] then
        info[v].acc = true
        setElementData(v, "vehicles.acc", true, "broadcast", "deny")
    end
    return { velocity = m, airborne = s.airborne }
end

-- Seats the players the stop took out of their vehicles, then gives the vehicles back their speed.
local function reseatHandoff(byId, motion)
    -- The rebuilt helicopter's rotor stands still and a frozen one cannot spin it up, so unfrozen it dropped: every
    -- client gets the rotor at flying speed (0.2) first, by then they have the resource again, then the hold ends
    -- and the aircraft gets the speed it had at the stop (2026-12-06). Local here: the file is at Lua's 200 locals.
    local function releaseAircraft(v, m)
        if not isElement(v) then
            return
        end
        if getVehicleType(v) == "Helicopter" then
            triggerClientEvent(root, "rotorSpeedRestored", v, 0.2)
        end
        setTimer(function()
            if isElement(v) then
                setElementFrozen(v, false)
                setElementVelocity(v, m[1], m[2], m[3])
                setElementAngularVelocity(v, m[4], m[5], m[6])
            end
        end, 500, 1)
    end
    local now = unixNow()
    local held = {}
    for _, player in ipairs(getElementsByType("player")) do
        local s = getElementData(player, SEAT_KEY)
        if s ~= nil then
            removeElementData(player, SEAT_KEY)
        end
        local v = type(s) == "table" and now - (tonumber(s.at) or 0) <= HANDOFF_TTL_S and byId[tonumber(s.id)]
        if v and isElement(v) and not isPedDead(player) and not getPedOccupiedVehicle(player) then
            setElementDimension(player, getElementDimension(v))
            setElementInterior(player, getElementInterior(v))
            if
                warpPedIntoVehicle(player, v, s.seat)
                and motion[v]
                and motion[v].airborne
                and not held[v]
                and not isElementFrozen(v)
            then
                held[v] = setElementFrozen(v, true)
                if held[v] then
                    setTimer(releaseAircraft, AIRCRAFT_HANDOFF_HOLD_MS, 1, v, motion[v].velocity)
                end
            end
        end
    end
    for v, state in pairs(motion) do
        if isElement(v) and not held[v] then
            local m = state.velocity
            setElementVelocity(v, m[1], m[2], m[3])
            setElementAngularVelocity(v, m[4], m[5], m[6])
        end
    end
end

local function loadOrRoll()
    -- a tutorial vehicle left by a crash goes first (its trunk and contents cascade)
    db.exec("DELETE FROM vehicles WHERE transient = 1", {})
    db.query(SELECT_VEHICLES, {}, function(rows)
        if not rows then
            return
        end
        if #rows == 0 then
            return rollAll()
        end
        local n = 0
        local pendingTrailers = {}
        local handoff, byId, motion = takeHandoff(), {}, {}
        for _, row in ipairs(rows) do
            local v = create(row)
            if v then
                n = n + 1
                local s = handoff and handoff[tostring(row.id)]
                if s then
                    byId[tonumber(row.id)] = v
                    motion[v] = applyHandoff(v, s)
                end
                if row.trailer_id and tonumber(row.trailer_id) then
                    pendingTrailers[v] = tonumber(row.trailer_id)
                end
            end
        end
        -- Re-attach persisted trailers
        for truck, trailerDbId in pairs(pendingTrailers) do
            for otherV, inf in pairs(info) do
                if inf.id == trailerDbId and isElement(truck) and isElement(otherV) then
                    local fits = vlogic.canAttachTrailer(
                        towSrv.hitch(truck),
                        exports.data:vehicleType(inf.uname),
                        nil,
                        nil,
                        towSrv.only(truck)
                    )
                    if fits then
                        attachTrailerToVehicle(truck, otherV)
                    else
                        db.exec("UPDATE vehicles SET trailer_id = NULL WHERE id = ?", { info[truck].id })
                        info[truck].trailerId = nil
                    end
                    break
                end
            end
        end
        -- and the towing ropes
        towSrv.restore(function(id)
            for otherV, inf in pairs(info) do
                if inf.id == id and isElement(otherV) then
                    return otherV
                end
            end
        end)
        if handoff then
            reseatHandoff(byId, motion)
        end
        log.event("vehicle.loaded", { count = n, handoff = handoff and true or false })
        triggerEvent("vehiclesSpawned", resourceRoot, n)
    end)
end

-- Writes what changed since the last flush: a parked vehicle's row is the same every time, and sending all of them
-- was a 700 KB call for a couple of changed rows. i.flushSig is the row as last sent; a failed call forgets it.
local function flushAll()
    local rows, sent = {}, {}
    local leaveRadius = setting("vehicles.leave_radius", 100)
    for v, i in pairs(info) do
        if isElement(v) and not i.transient then
            local x, y, z = getElementPosition(v)
            local rx, ry, rz = getElementRotation(v, "ZXY")
            -- the first time a vehicle is driven away from its point, the point becomes free and cools down
            if not i.leftSpawn and i.spawnX and util.dist2(x, y, i.spawnX, i.spawnY) > leaveRadius then
                i.leftSpawn = true
                db.exec("UPDATE vehicles SET left_spawn = 1 WHERE id = ?", { i.id })
                coolPoint(i.spawnId)
            end
            local row = {
                id = i.id,
                battery = i.battery,
                since = i.battery and i.batterySince or nil,
                x = x,
                y = y,
                z = z,
                rx = rx,
                ry = ry,
                rz = rz,
                damage = bodySrv and not bodySrv.busy(v) and toJSON(bodySrv.snapshot(v), true):sub(2, -2) or nil,
                health = getElementHealth(v),
                fuel = i.fuel,
                locked = i.locked,
            }
            local sig = table.concat({
                tostring(row.battery),
                tostring(row.since),
                x,
                y,
                z,
                rx,
                ry,
                rz,
                tostring(row.damage),
                row.health,
                tostring(row.fuel),
                tostring(row.locked),
            }, "|")
            if i.flushSig ~= sig then
                i.flushSig = sig
                rows[#rows + 1] = row
                sent[#sent + 1] = i
            end
        end
    end
    if #rows == 0 then
        return
    end
    db.call("vehicle_flush", { toJSON(rows) }, function(res)
        if not res or not res.ok then
            util.log("vehicles", "error", "vehicle_flush failed: %s", res and res.code or "db")
            for _, i in ipairs(sent) do
                i.flushSig = nil
            end
        end
    end)
end

-- 1-second simulation tick for fuel consumption and low-health stalls
local function tickSimulation()
    for v, inf in pairs(info) do
        if isElement(v) then
            bodySrv.scan(v, inf) -- a body part a crash knocked off drops as an item
            if radioSrv then
                radioSrv.powerCheck(v, inf) -- the radio set's power (key, engine, battery, bay) republished on change
            end
        end
        if isElement(v) and inf.bay and getVehicleOverrideLights(v) == 0 then
            -- override 0 is GTA's own: it lights the headlights at night by itself, battery or not. The headlights of a
            -- vehicle with a battery are the driver's (lightsToggleRequested), off until switched on
            setVehicleOverrideLights(v, 1)
        end
        if isElement(v) and inf.bay and inf.batteryState ~= bay.TIGHT and getVehicleOverrideLights(v) == 2 then
            setVehicleOverrideLights(v, 1) -- a loose or missing battery is not connected
        end
        if
            isElement(v)
            and inf.bay
            and batteryConnected(inf)
            and getVehicleOverrideLights(v) == 2
            and batteryLevel(inf) <= 0
        then
            setVehicleOverrideLights(v, 1) -- a dead battery lights nothing, engine running or not
        end
        if
            isElement(v)
            and inf.bay
            and batteryConnected(inf)
            and not getVehicleEngineState(v)
            and getVehicleOverrideLights(v) == 2
        then
            -- headlights left on with the engine off flatten the battery; a flat one puts them out
            local level = battery.lightsDrain(batteryLevel(inf), 1.0, inf.batteryCapacity)
            inf.battery, inf.batterySince = level, unixNow()
            if level <= 0 then
                setVehicleOverrideLights(v, 1)
            end
        end
        if isElement(v) and inf.bay and batteryConnected(inf) and inf.acc and not getVehicleEngineState(v) then
            -- the key left in ACC with the engine off drains the battery on top of any headlights, more with the
            -- radio playing
            local level = battery.accDrain(batteryLevel(inf), 1.0, inf.batteryCapacity)
            if radioSrv and radioSrv.isOn(inf) then
                level = battery.radioDrain(level, 1.0, inf.batteryCapacity)
            end
            inf.battery, inf.batterySince = level, unixNow()
            publishBattery(v, inf)
        end
        if isElement(v) and getVehicleEngineState(v) then
            local vt = exports.data:vehicleType(inf.uname)
            if inf.bay and batteryConnected(inf) then
                local vx, vy, vz = getElementVelocity(v)
                local kmh = math.sqrt(vx * vx + vy * vy + vz * vz) * 150
                inf.battery = battery.recharge(batteryLevel(inf), 1.0, kmh, inf.batteryCapacity)
                inf.batterySince = unixNow()
            end
            -- a vehicle held for a replay (server/replayhold.lua) burns nothing and does not stall
            if vt and not vt.noEngine and (vt.maxFuel or 0) > 0 and not inf.replayHold then
                local vx, vy, vz = getElementVelocity(v)
                local speedKmh = math.sqrt(vx * vx + vy * vy + vz * vz) * 150
                local newFuel = vlogic.fuelDrain(inf.fuel, vt.fuelConsumption, speedKmh, 1.0)
                inf.fuel = newFuel
                setElementData(v, "vehicles.fuel", newFuel, "broadcast", "deny")

                local driver = getVehicleController(v)
                if newFuel <= 0 then
                    setVehicleEngineState(v, false)
                    engineStalled(v, "NO_FUEL")
                    if driver then
                        toast(driver, "NO_FUEL")
                    end
                elseif isVehicleOnGround(v) or (getVehicleType(v) ~= "Helicopter" and getVehicleType(v) ~= "Plane") then
                    -- a helicopter or plane in the air keeps its engine however broken it is: cutting it there
                    -- drops it out of the sky (WinFast's Hunter, 2026-12-04); it stalls once it is down
                    local hp = getElementHealth(v)
                    if hp <= vlogic.HEALTH_CHUNK_1 then
                        setVehicleEngineState(v, false)
                        engineStalled(v, "DAMAGED")
                        if driver then
                            toast(driver, "ENGINE_BROKEN")
                        end
                    elseif hp <= vlogic.HEALTH_CHUNK_2 and speedKmh > 30 then
                        if vlogic.checkStall(hp, speedKmh, math.random) then
                            setVehicleEngineState(v, false)
                            engineStalled(v, "STALL")
                            if driver then
                                toast(driver, "ENGINE_STALL")
                            end
                        end
                    end
                end
            end
        end
        publishBattery(v, inf)
    end
end

local function cancelHoldAction(player)
    local act = activeActions[player]
    if not act then
        return
    end
    if isTimer(act.timer) then
        killTimer(act.timer)
    end
    activeActions[player] = nil
    if act.onCancel then
        act.onCancel(player, act)
    end
    if isElement(player) then
        setPedAnimation(player, nil)
        triggerClientEvent(player, "vehicleHoldStopped", player)
    end
end

-- Refuelling from a Petrol Can pours REFUEL_LITRES_PER_TICK every tick while the player holds the key, standing at
-- the fuel cap and facing it (vlogic.atFuelCap). commitRefuel writes what has poured to the vehicle and the can (only
-- while that same can is still in hand: otherwise the petrol is dropped, never created).
local REFUEL_LITRES_PER_TICK, REFUEL_TICK_MS = 0.5, 100

-- The player stands at the vehicle's fuel cap (offset lx, ly, lz in its frame, from the client) and faces it.
local function atFuelCap(player, vehicle, lx, ly, lz, reach, faceDeg)
    local cx, cy, cz = vlogic.toWorld(getElementMatrix(vehicle), lx, ly, lz)
    local px, py, pz = getElementPosition(player)
    local _, _, prz = getElementRotation(player)
    return vlogic.atFuelCap(px, py, pz, prz, cx, cy, cz, reach, faceDeg)
end

local function commitRefuel(player, act)
    local moved = act.poured
    act.poured = 0
    if moved <= 0 or not isElement(player) then
        return
    end
    local veh = act.vehicle
    local vinf = isElement(veh) and info[veh]
    local current = exports.items:getHeld(player)
    if not vinf or not current or current.id ~= act.canId then
        return
    end
    local canNow = tonumber(current.data and current.data.amount) or 20.0
    moved = math.min(moved, canNow, act.maxFuel - vinf.fuel)
    if moved <= 0 then
        return
    end
    vinf.fuel = vinf.fuel + moved
    setElementData(veh, "vehicles.fuel", vinf.fuel, "broadcast", "deny")
    db.exec("UPDATE vehicles SET fuel = ? WHERE id = ?", { vinf.fuel, vinf.id })
    exports.items:updateHeldData(player, { amount = math.max(0, canNow - moved) })
    toast(player, "REFUELLED")
    log.event("vehicle.refuelled", vehicleLine(veh, { player = player, litres = moved, fuel = vinf.fuel }))
end

local function refuelTick(player)
    local act = activeActions[player]
    if not act or act.actionType ~= "refuel" then
        return
    end
    local veh = act.vehicle
    local vinf = isElement(veh) and info[veh]
    local current = isElement(player) and exports.items:getHeld(player)
    local ok = vinf and current and current.id == act.canId and not isPedDead(player)
    if ok then
        local cap = act.cap
        ok = atFuelCap(player, veh, cap[1], cap[2], cap[3], vlogic.FUEL_CAP_HOLD_REACH, vlogic.FUEL_CAP_HOLD_FACE_DEG)
    end
    if ok then
        local step = math.min(REFUEL_LITRES_PER_TICK, act.canLeft, act.maxFuel - vinf.fuel - act.poured)
        if step > 0 then
            act.poured = act.poured + step
            act.canLeft = act.canLeft - step
        end
        if step > 0 and act.canLeft > 0 and vinf.fuel + act.poured < act.maxFuel then
            return
        end
    end
    cancelHoldAction(player)
end

-- Jet fuel from an airfield pump's nozzle (server/jetpumps.lua holds who has which nozzle and each pump's stock): it
-- pours LITRES_PER_TICK a tick while the key is held at the cap, the pump powered and stocked. commitJetRefuel writes
-- what has poured to the vehicle and takes it out of the pump's tank.
local function commitJetRefuel(player, act)
    local moved = act.poured
    act.poured = 0
    local veh = act.vehicle
    local vinf = isElement(veh) and info[veh]
    if moved <= 0 or not vinf then
        return
    end
    moved = jetPumpDraw(act.pump, math.min(moved, act.maxFuel - vinf.fuel))
    if moved <= 0 then
        return
    end
    vinf.fuel = vinf.fuel + moved
    setElementData(veh, "vehicles.fuel", vinf.fuel, "broadcast", "deny")
    db.exec("UPDATE vehicles SET fuel = ? WHERE id = ?", { vinf.fuel, vinf.id })
    if isElement(player) then
        toast(player, "REFUELLED")
    end
    log.event(
        "vehicle.jetRefuelled",
        vehicleLine(veh, {
            player = isElement(player) and player or nil,
            litres = moved,
            fuel = vinf.fuel,
            site_id = act.pump,
            stock = math.floor(jetPumpStock(act.pump)),
        })
    )
end

local function jetRefuelTick(player)
    local act = activeActions[player]
    if not act or act.actionType ~= "jetrefuel" then
        return
    end
    local veh = act.vehicle
    local vinf = isElement(veh) and info[veh]
    local ok = vinf and isElement(player) and not isPedDead(player) and jetNozzleOf(player) == act.pump
    if ok then
        local cap = act.cap
        ok = atFuelCap(player, veh, cap[1], cap[2], cap[3], vlogic.FUEL_CAP_HOLD_REACH, vlogic.FUEL_CAP_HOLD_FACE_DEG)
    end
    if ok and not jetPumpPowered(act.pump) then
        ok = false
        toast(player, lang.textFor(player, "vehicles.fuel.pumpNoPower"))
    end
    if ok then
        local step = jetLogic.pourStep(act.maxFuel - vinf.fuel - act.poured, jetPumpStock(act.pump) - act.poured)
        act.poured = act.poured + step
        if step > 0 and vinf.fuel + act.poured < act.maxFuel and jetPumpStock(act.pump) - act.poured > 0 then
            return
        end
    end
    cancelHoldAction(player)
end

-- Fuel pumps (upstream world/fuel.pwn): holding interact at a pump with a Petrol Can fills it from the pump's stock.
-- Upstream moved 1.2 L per 100 ms hold tick; one hold here moves the whole amount over the same time.
local CAN_CAPACITY, PUMP_REACH, PUMP_LITRES_PER_TICK, PUMP_TICK_MS = 20.0, 2.0, 1.2, 100

net.handler("fuelPumpInteractRequested", function(player)
    local held = exports.items:getHeld(player)
    local heldType = held and exports.data:itemType(held.uname)
    local liquidWeapon = heldType
        and heldType.category == "weapon"
        and type(heldType.categoryData) == "table"
        and heldType.categoryData.liquid == "Petrol"
    if not held or (held.uname ~= "GasCan" and not liquidWeapon) or isPedDead(player) or activeActions[player] then
        return
    end
    local px, py, pz = getElementPosition(player)
    local pump, best = nil, PUMP_REACH
    for _, candidate in ipairs(fuelPumps) do
        local d = getDistanceBetweenPoints3D(px, py, pz, candidate.x, candidate.y, candidate.z)
        if d < best then
            pump, best = candidate, d
        end
    end
    if not pump then
        return
    end
    -- a Chainsaw or Flamer in hand is filled at once (items fillHeldFuel)
    if liquidWeapon then
        if pump.stock <= 0 then
            return toast(player, "EMPTY")
        end
        local moved = exports.items:fillHeldFuel(player, "Petrol", pump.stock)
        if not moved then
            return
        end
        if moved <= 0 then
            return toast(player, lang.textFor(player, "items.gear.weaponFuelFull"))
        end
        pump.stock = pump.stock - moved
        setPedAnimation(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
        toast(player, "REFUELLED")
        return log.event("item.weaponRefuelled", { player = player, item_id = held.id, ok = true, litres = moved })
    end
    local amount = math.max(0, tonumber(held.data and held.data.amount) or CAN_CAPACITY)
    if amount >= CAN_CAPACITY then
        return toast(player, "CANFULL")
    end
    if pump.stock <= 0 then
        return toast(player, "EMPTY")
    end
    local transfer = math.min(CAN_CAPACITY - amount, pump.stock)
    local ms = math.max(500, math.ceil(transfer / PUMP_LITRES_PER_TICK) * PUMP_TICK_MS)
    setPedAnimation(player, "PED", "DRIVE_BOAT", -1, true, false, false, false)
    triggerClientEvent(player, "vehicleHoldStarted", player, lang.textFor(player, "vehicles.fuel.fillCan"), ms)
    -- the pump comes in as an upvalue: a table passed as a setTimer argument arrives as a copy, and the stock
    -- taken from a copy never leaves the pump
    local canId, outlet = held.id, pump
    local timer = setTimer(function(p)
        activeActions[p] = nil
        if not isElement(p) then
            return
        end
        setPedAnimation(p, nil)
        local current = exports.items:getHeld(p)
        if not current or current.id ~= canId then
            return
        end
        local fuel = math.max(0, tonumber(current.data and current.data.amount) or CAN_CAPACITY)
        local moved = math.min(CAN_CAPACITY - fuel, outlet.stock)
        if moved > 0 then
            outlet.stock = outlet.stock - moved
            exports.items:updateHeldData(p, { amount = fuel + moved })
            toast(p, "REFUELLED")
        end
    end, ms, 1, player)
    activeActions[player] = { actionType = "pump", timer = timer }
end, { rate = 3 })

-- Entry enforcement: no entering during a roadside hold (repair, refuel, locksmith, lock-break), nor into locked
-- vehicles, nor with a carried item (wheel, box, panel: useCarryAnim) in hand. Upstream dropped the carried item on
-- the spot (OnPlayerEnterVehicle); the port refuses instead so nothing is left behind by accident (#120).
local openCombinationLock -- (player, vehicle) the code prompt of a combination-chained vehicle, set with the keypads

addEventHandler("onVehicleStartEnter", root, function(player, _, jacked, door)
    if activeActions[player] then
        cancelEvent()
        return
    end
    -- staff on duty are out of the game: their character's hands are hidden and touch nothing, so what it carries
    -- does not count
    local held = getElementData(player, "staff.duty") ~= true and exports.items:getHeld(player)
    local heldType = held and exports.data:itemType(held.uname)
    if heldType and heldType.useCarryAnim then
        cancelEvent()
        return toast(player, "CARRY_NO_VEHICLE")
    end
    local inf = info[source]
    if inf and inf.locked and inf.locked > 0 then
        if enteringThroughMissingDoor(source, door) then
            log.event(
                "vehicle.lockBypassed",
                vehicleLine(source, {
                    player = player,
                    target = isElement(jacked) and jacked or nil,
                    door = door,
                    locked = inf.locked,
                    via = "missingDoor",
                })
            )
            return
        end
        cancelEvent()
        local vt = exports.data:vehicleType(inf.uname)
        if (inf.keypad or "") ~= "" and not (vt and vt.door) then
            return openCombinationLock(player, source)
        end
        if inf.locked == vlogic.LOCK_EXTERNAL then
            toast(player, "LOCKCUSTOML")
        else
            toast(player, "LOCKUSECROW")
        end
    end
end)

-- The key's ACC position (dash and accessories on, engine off): a tap of Y toggles it, a hold cranks through it.
-- Kept in memory and in element data for the dashboard; it drains the battery slowly (battery.accDrain).
local function setAcc(v, inf, on)
    on = on and true or false
    if inf.acc == on then
        return
    end
    inf.acc = on
    setElementData(v, "vehicles.acc", on, "broadcast", "deny")
    if radioSrv then
        radioSrv.powerCheck(v, inf)
    end
end

net.handler("accessoryToggleRequested", function(player)
    local v = getPedOccupiedVehicle(player)
    if not v or getVehicleController(v) ~= player or getVehicleEngineState(v) then
        return
    end
    local inf = info[v]
    if not inf then
        return
    end
    local on = not inf.acc
    if not on then
        setAcc(v, inf, false)
        return log.event("vehicle.accToggled", vehicleLine(v, { player = player, acc = false }))
    end
    -- a barrel with no key in it does not turn at all, not even to ACC (server/ignition.lua)
    lockwork.ignition.turnable(player, v, inf, function(can, why)
        if not can then
            return engineCranked(player, v, "NO_KEY", "nokey", why)
        end
        setAcc(v, inf, true)
        log.event("vehicle.accToggled", vehicleLine(v, { player = player, acc = true }))
        engineCranked(player, v, "ACC")
    end)
end, { rate = 3 })

-- Engine toggle (driver Y key)
-- Cranks the engine once the ignition has let it (the key carried, the wires twisted, the barrel picked or forced):
-- the battery, the fuel, the engine's health and the starter motor decide the rest.
lockwork.startEngine = function(player, v, inf, how)
    if not isElement(v) or info[v] ~= inf or getVehicleEngineState(v) then
        return
    end
    setAcc(v, inf, true) -- cranking goes through ACC: a start that fails past the ignition leaves the key there
    local vt = exports.data:vehicleType(inf.uname)
    local hp = getElementHealth(v)
    -- the battery first: without one, with a loose one, or with a flat one, the starter never turns. Every refusal
    -- below is told to the driver by engineCranked (the hint says why and what to do).
    if inf.bay then
        if inf.batteryState == bay.LOOSE then
            return engineCranked(player, v, "NO_BATTERY", how, "BATTERY_LOOSE")
        end
        local started, why = battery.canStart(batteryLevel(inf))
        if not started then
            return engineCranked(player, v, why, how)
        end
        -- the starter draws current on every turn, whether or not the engine catches
        inf.battery, inf.batterySince = battery.crankDrain(batteryLevel(inf), inf.batteryCapacity), unixNow()
        publishBattery(v, inf)
    end
    local ok, err = vlogic.canStartEngine(hp, inf.fuel, vt and vt.noEngine, vt and vt.maxFuel)
    if not ok then
        if err == "NO_FUEL" and inf.transient then
            toast(player, "NO_FUEL") -- the tutorial's tip keys on it (tutorial/client/main.lua TOAST_TIPS)
        end
        return engineCranked(player, v, err, how)
    end
    if inf.bay and inf.starterState ~= bay.NONE then
        -- a loose motor is in the bay but not bolted; an empty slot clicks the same as a dead one
        if inf.starterState == bay.LOOSE then
            return engineCranked(player, v, "STARTER_BAD", how, "STARTER_LOOSE")
        end
        if inf.starterState == bay.MISSING then
            return engineCranked(player, v, "STARTER_BAD", how, "STARTER_MISSING")
        end
        -- every start wears the starter motor; once its life is spent it only clicks
        local cranked, left, bad = starter.crank(inf.starter)
        if not cranked then
            return engineCranked(player, v, bad, how)
        end
        inf.starter = left
        db.exec("UPDATE vehicles SET starter = ? WHERE id = ?", { left, inf.id })
        if left == 0 then
            log.event("vehicle.starterFailed", vehicleLine(v, { player = player }))
        end
    end
    setVehicleEngineState(v, true)
    engineCranked(player, v, false, how)
    -- it started with the bonnet standing open, which hides the road ahead: a word to shut it before driving off
    local bonnet = inf.cover == "bonnet" and getVehicleDoorState(v, 0) ~= 4
    if bonnet and isElement(player) and getVehicleDoorOpenRatio(v, 0) > 0.5 then
        triggerClientEvent(player, "engineHintShown", v, "BONNET_OPEN", false)
    end
end

-- Staff and live checks: sets a vehicle's alarm off, whatever its odds (false when it has none fitted, has no
-- current, or is ringing already).
function tripVehicleAlarm(vehicle)
    return isElement(vehicle) and info[vehicle] and lockwork.alarm.trip(vehicle, "immobiliser") or false
end

-- a twist of hotwired wires that only sparks: the battery pays for it
lockwork.sparkDrain = function(v, inf)
    if inf.bay and inf.battery then
        inf.battery = math.max(0, batteryLevel(inf) - lockwork.ign.SPARK_DRAIN)
        inf.batterySince = unixNow()
        publishBattery(v, inf)
    end
end

net.handler("engineToggleRequested", function(player)
    local v = getPedOccupiedVehicle(player)
    if not v or getVehicleController(v) ~= player then
        return
    end
    local inf = info[v]
    if not inf then
        return
    end
    local curr = getVehicleEngineState(v)
    if not curr then
        -- the ignition first: no key, no hotwire, no crank, and the barrel does not turn (server/ignition.lua)
        lockwork.ignition.gate(player, v, inf, function(how)
            lockwork.startEngine(player, v, inf, how)
        end)
    else
        setVehicleEngineState(v, false)
        setAcc(v, inf, false) -- the engine switched off by hand takes the key fully off
    end
end, { rate = 3 })

-- A dead battery gives the headlights a faint double flicker, then they stay off.
local flickering = {}
local function flickerLights(v)
    if flickering[v] then
        return
    end
    flickering[v] = true
    local r, g, b = getVehicleHeadLightColor(v)
    setVehicleHeadLightColor(v, 60, 50, 30)
    local step = 0
    setTimer(function()
        step = step + 1
        if not isElement(v) then
            flickering[v] = nil
            return
        end
        setVehicleOverrideLights(v, step % 2 == 1 and 2 or 1)
        if step >= 4 then
            flickering[v] = nil
            setVehicleHeadLightColor(v, r, g, b)
        end
    end, 120, 4)
end

-- Lights toggle (occupant N key)
net.handler("lightsToggleRequested", function(player)
    local v = getPedOccupiedVehicle(player)
    if not v then
        return
    end
    local curr = getVehicleOverrideLights(v)
    local inf = info[v]
    if curr ~= 2 and inf and inf.bay then
        -- the lights run off a tightened battery, engine or not: none, a loose one or a dead one gives nothing
        if inf.batteryState == bay.LOOSE then
            return toast(player, "TIGHTEN_BATTERY")
        end
        local ok, why = battery.canLight(batteryLevel(inf))
        if not ok then
            if why == "BATTERY_FLAT" then
                flickerLights(v)
                triggerClientEvent(player, "lightsFlickered", v) -- the relay click
            else
                toast(player, why)
            end
            return
        end
    end
    setVehicleOverrideLights(v, curr == 2 and 1 or 2)
end, { rate = 3 })

-- Lock toggle from inside the vehicle (/lock or the submission key, any occupant as upstream vehicle/lock.pwn)
net.handler("lockToggleRequested", function(player)
    local v = getPedOccupiedVehicle(player)
    if not v then
        return
    end
    local inf = info[v]
    if not inf then
        return
    end
    if inf.locked == vlogic.LOCK_OPEN and not hasLockable(v, inf) then
        return toast(player, lang.textFor(player, "vehicles.lock.nothingLeft"))
    end
    if inf.locked == vlogic.LOCK_OPEN and inf.lockGrade == vlogic.GRADE_BUSTED then
        return toast(player, "LOCKBUSTED")
    end
    if inf.locked > 0 then
        inf.locked = vlogic.LOCK_OPEN
        setVehicleLocked(v, false)
        toast(player, "UNLOCKED")
    else
        inf.locked = inf.lockGrade == vlogic.GRADE_KIT and vlogic.LOCK_EXTERNAL or vlogic.LOCK_DEFAULT
        setVehicleLocked(v, true)
        toast(player, "LOCKED")
    end
    setElementData(v, "vehicles.locked", inf.locked, "broadcast", "deny")
    db.exec("UPDATE vehicles SET locked = ? WHERE id = ?", { inf.locked, inf.id })
    log.event("vehicle.lockToggled", vehicleLine(v, { player = player, locked = inf.locked, via = "inside" }))
end, { rate = 3 })

-- Handbrake toggle (the driver's tap of the handbrake key at a standstill): set holds the vehicle, released lets it
-- roll as GTA has it; one nobody ever touched keeps the clients' automatic hold (client/push.lua)
local HANDBRAKE_TYPES = { Automobile = true, ["Monster Truck"] = true, Quad = true }
local HANDBRAKE_STILL = 2.5 / 50 -- the push rules' standstill, GTA velocity units
net.handler("handbrakeToggleRequested", function(player)
    local v = getPedOccupiedVehicle(player)
    local inf = v and info[v]
    if not inf or getVehicleController(v) ~= player or not HANDBRAKE_TYPES[getVehicleType(v)] then
        return
    end
    local vx, vy = getElementVelocity(v)
    if vx * vx + vy * vy > HANDBRAKE_STILL * HANDBRAKE_STILL then
        return
    end
    inf.handbrake = inf.handbrake == 1 and 0 or 1
    setElementData(v, "vehicles.handbrake", inf.handbrake, "broadcast", "deny")
    db.exec("UPDATE vehicles SET handbrake = ? WHERE id = ?", { inf.handbrake, inf.id })
    toast(
        player,
        inf.handbrake == 1 and lang.textFor(player, "vehicles.handbrake.on")
            or lang.textFor(player, "vehicles.handbrake.off")
    )
    log.event("vehicle.handbrakeToggled", vehicleLine(v, { player = player, handbrake = inf.handbrake }))
end, { rate = 3 })

-- Trailers (upstream vehicle/trailer.pwn): the driver of a vehicle with a hitch toggles it with upstream's KEY_ACTION
-- in a vehicle, LCtrl / Num0, which MTA calls vehicle_secondary_fire. The server picks the trailer and the driver's
-- client hitches or drops it (trailerHitchOrdered), so the driver's own sync carries the change; the record
-- (info.trailerId, vehicles.trailer_id) and the toast follow what the clients report through onTrailerAttach /
-- onTrailerDetach.
local TOW_KEY = "vehicle_secondary_fire"
local TOW_COOLDOWN_MS = 500
local HINT_MS = 500
-- A new driver's client may not have the hitch the server restored (a load, a desync) and its first sync drops it:
-- a detach this soon after a driver got in is that, and the driver's client is told to hitch it again.
local ENTER_GRACE_MS = 3000
local driverSince = {} -- vehicle -> tick its current driver got in
local lastTow = {} -- player -> tick of the last toggle
local hitchDrivers = {} -- player driving a vehicle with a hitch -> the HUD line sent ("hitch", "unhitch" or false)

local function vehicleById(id)
    for v, i in pairs(info) do
        if i.id == id and isElement(v) then
            return v
        end
    end
end

local function setTrailerRecord(truck, trailerId)
    local inf = info[truck]
    inf.trailerId = trailerId
    db.exec("UPDATE vehicles SET trailer_id = ? WHERE id = ?", { trailerId, inf.id, n = 2 })
end

-- Walk-in vehicles (vehicle types with door = true: the towable Airstream, the Bobcat Camper) carry what lies inside
-- them. While one is hitched, or driven, the world items in its room are its cargo: their spot in its frame goes to
-- every client as its "vehicles.cargo" element data ({ id, lx, ly, lz, lrz } rows; items hangs their objects on it),
-- and their stored positions follow it, in one item_world_move call: when it stops somewhere new, every
-- CARGO_STORE_MS on the road, and when it has come off the hitch (dropped, or torn off in a crash), or its driver has
-- got out, and it stands still. Standing where it was loaded, its cargo is looked for again every CARGO_TICK_MS, so
-- what is dropped, built or taken there in the meantime joins or leaves it. A walk-in vehicle that blows up takes
-- everything inside it along. (The names say trailer: the Airstream came first.)
local CARGO_TICK_MS = 2000
local CARGO_STORE_MS = 60000
local CARGO_MOVED, CARGO_TURNED = 0.3, 3.0 -- metres and degrees from where it was loaded that count as moved
local CARGO_STILL = 0.5 -- m/s under which a trailer counts as standing
local CARGO_SQL = "SELECT i.id, i.type_uname AS uname, i.x, i.y, i.z, i.rz, IFNULL(i.interior, 0) AS interior, "
    .. "IFNULL(i.dimension, 0) AS dimension FROM world_items_pos p JOIN items i ON i.id = p.item_id "
    .. "WHERE ST_Distance(p.pos, POINT(?, ?)) <= ?"
local CARGO_SKIP = { PlotPole = true } -- a plot pole's claim is a fixed server shape: it stays where it was planted
local CARGO_HITCH_MS = 5000 -- a cargo found for a hitch that never came is let go after this
-- trailer -> { items = { [id] = { lx, ly, lz, lrz } }, m, x, y, z, rz (the anchor: the trailer where the items'
-- stored positions put them, set when loaded and on every store), storedAt, hitched (it has been on a hitch) }
local cargo = {}

-- the walk-in door of a vehicle (vehicle.lua WALK_INS), nil for any other
local function walkInOf(v)
    local inf = info[v]
    local vt = inf and exports.data:vehicleType(inf.uname)
    return vt and vt.door == true and vlogic.walkIn(inf.uname) or nil
end

local function isWalkIn(v)
    return walkInOf(v) ~= nil
end

-- a walk-in vehicle on the move with its cargo: towed, or (one that drives itself) with someone at the wheel
local function underway(v)
    return getVehicleTowingVehicle(v) or getVehicleController(v) and true or false
end

-- getElementMatrix rows: right, forward, up, position
local function toLocal(m, x, y, z)
    local dx, dy, dz = x - m[4][1], y - m[4][2], z - m[4][3]
    local lx = dx * m[1][1] + dy * m[1][2] + dz * m[1][3]
    local ly = dx * m[2][1] + dy * m[2][2] + dz * m[2][3]
    local lz = dx * m[3][1] + dy * m[3][2] + dz * m[3][3]
    return lx, ly, lz
end

local function toWorld(m, lx, ly, lz)
    local x = lx * m[1][1] + ly * m[2][1] + lz * m[3][1] + m[4][1]
    local y = lx * m[1][2] + ly * m[2][2] + lz * m[3][2] + m[4][2]
    local z = lx * m[1][3] + ly * m[2][3] + lz * m[3][3] + m[4][3]
    return x, y, z
end

local function publishCargo(trailer)
    local c = cargo[trailer]
    local list = {}
    for id, l in pairs(c and c.items or {}) do
        list[#list + 1] = { id, l[1], l[2], l[3], l[4] }
    end
    setElementData(trailer, "vehicles.cargo", #list > 0 and list or false, "broadcast", "deny")
end

local function setAnchor(c, trailer)
    c.m = getElementMatrix(trailer)
    c.x, c.y, c.z = getElementPosition(trailer)
    local _, _, rz = getElementRotation(trailer)
    c.rz = rz
end

-- the items whose stored positions lie in the trailer's room at its anchor (a trailer creeping on the hitch must not
-- slide them: they are measured against where they were stored, not where it is now)
local function loadCargo(trailer)
    local c = cargo[trailer]
    local m, rz = c.m, c.rz
    local spec = walkInOf(trailer)
    local int, dim = getElementInterior(trailer), getElementDimension(trailer)
    db.query(
        CARGO_SQL .. " AND " .. spatial.bounds(c.x, c.y, vlogic.CARGO_RADIUS),
        { c.x, c.y, vlogic.CARGO_RADIUS },
        function(rows)
            if not rows or not spec or cargo[trailer] ~= c or not isElement(trailer) or c.m ~= m then
                return
            end
            local items = {}
            for _, r in ipairs(rows) do
                if not CARGO_SKIP[r.uname] and tonumber(r.interior) == int and tonumber(r.dimension) == dim then
                    local lx, ly, lz = toLocal(m, r.x, r.y, r.z)
                    if vlogic.inCargoBox(spec, lx, ly, lz) then
                        items[r.id] = { lx, ly, lz, ((tonumber(r.rz) or 0) - rz) % 360 }
                    end
                end
            end
            c.items = items
            publishCargo(trailer)
        end
    )
end

-- the cargo's stored positions where the trailer is now, and every client draws them there again
local function storeCargo(trailer)
    local c = cargo[trailer]
    if not c or not isElement(trailer) then
        return
    end
    if not next(c.items) then
        return setAnchor(c, trailer) -- nothing rides: what is dropped in it from here on is found here
    end
    local m = getElementMatrix(trailer)
    local _, _, rz = getElementRotation(trailer)
    local rows, ids = {}, {}
    for id, l in pairs(c.items) do
        local x, y, z = toWorld(m, l[1], l[2], l[3])
        rows[#rows + 1] = { id = id, x = x, y = y, z = z, rz = (rz + l[4]) % 360 }
        ids[#ids + 1] = id
    end
    c.storedAt = getTickCount()
    setAnchor(c, trailer)
    db.call("item_world_move", { toJSON(rows) }, function(res)
        if not res or not res.ok then
            return util.log("vehicles", "error", "item_world_move failed: %s", res and res.code or "db")
        end
        for _, id in ipairs(ids) do
            exports.items:resendWorldItem(id)
        end
    end)
end

local function startCargo(trailer)
    if not cargo[trailer] and isWalkIn(trailer) then
        cargo[trailer] = { items = {}, storedAt = getTickCount() }
        setAnchor(cargo[trailer], trailer)
        loadCargo(trailer)
    end
end

local function endCargo(trailer)
    if cargo[trailer] then
        storeCargo(trailer)
        cargo[trailer] = nil
        if isElement(trailer) then
            publishCargo(trailer)
        end
    end
end

-- a walk-in vehicle blew up: its cargo (whose stored positions may lag behind it) and whatever lies in its room as it
-- stands are destroyed, boxes with what they hold
local function destroyCargo(trailer)
    local spec = walkInOf(trailer)
    if not spec then
        return
    end
    local c = cargo[trailer]
    cargo[trailer] = nil
    local gone, lost = {}, 0
    for id in pairs(c and c.items or {}) do
        gone[id] = true
        lost = lost + 1
        exports.items:destroyWorldItem(id, "exploded", true)
    end
    publishCargo(trailer)
    local m = getElementMatrix(trailer)
    local x, y = getElementPosition(trailer)
    local int, dim = getElementInterior(trailer), getElementDimension(trailer)
    db.query(
        CARGO_SQL .. " AND " .. spatial.bounds(x, y, vlogic.CARGO_RADIUS),
        { x, y, vlogic.CARGO_RADIUS },
        function(rows)
            for _, r in ipairs(rows or {}) do
                local here = tonumber(r.interior) == int and tonumber(r.dimension) == dim
                if
                    here
                    and not gone[r.id]
                    and not CARGO_SKIP[r.uname]
                    and vlogic.inCargoBox(spec, toLocal(m, r.x, r.y, r.z))
                then
                    exports.items:destroyWorldItem(r.id, "exploded", true)
                end
            end
        end
    )
    return lost
end

local function angleOff(a, b)
    local d = math.abs((a - b) % 360)
    return math.min(d, 360 - d)
end

setTimer(function()
    for v in pairs(info) do
        if isElement(v) and not cargo[v] and underway(v) then
            startCargo(v) -- also the hitches restored at start (no attach event), and a walk-in vehicle driven off
        end
    end
    for trailer, c in pairs(cargo) do
        local towed = isElement(trailer) and underway(trailer)
        c.hitched = c.hitched or towed and true
        local speed = 0
        if isElement(trailer) then
            local vx, vy, vz = getElementVelocity(trailer)
            speed = math.sqrt(vx * vx + vy * vy + vz * vz) * 50 -- MTA velocity is per 1/50 s
        end
        if not isElement(trailer) then
            cargo[trailer] = nil
        elseif not towed and not c.hitched and getTickCount() - c.storedAt > CARGO_HITCH_MS then
            -- The hitch or driver this was stored for never arrived.
            cargo[trailer] = nil
            publishCargo(trailer)
        elseif not towed and c.hitched and speed < CARGO_STILL then
            -- Store the unhitched or abandoned cargo where it came to rest.
            endCargo(trailer)
        else
            local x, y, z = getElementPosition(trailer)
            local _, _, rz = getElementRotation(trailer)
            local moved = getDistanceBetweenPoints3D(x, y, z, c.x, c.y, c.z) > CARGO_MOVED
                or angleOff(rz, c.rz) > CARGO_TURNED
            if not moved then
                loadCargo(trailer)
            elseif speed < CARGO_STILL then
                storeCargo(trailer) -- stopped somewhere new: the cargo is stored there and anchored there
            elseif getTickCount() - c.storedAt >= CARGO_STORE_MS then
                storeCargo(trailer)
            end
        end
    end
end, CARGO_TICK_MS, 0)

addEventHandler("onResourceStop", resourceRoot, function()
    for trailer in pairs(cargo) do
        storeCargo(trailer)
    end
end)

-- The closest free trailer the truck can take within reach (upstream: both lengths and a metre), or nil.
local function trailerInReach(v, _)
    local hitch = not towSrv.roped(v) and towSrv.hitch(v) -- a rope on the hitch leaves no room for a trailer
    local only = hitch and towSrv.only(v)
    local px, py, pz = getElementPosition(v)
    local best, bestDist = nil, math.huge
    for otherV, otherInf in pairs(info) do
        local free = otherV ~= v and isElement(otherV) and not getVehicleTowingVehicle(otherV)
        if free and vlogic.canAttachTrailer(hitch, exports.data:vehicleType(otherInf.uname), nil, nil, only) then
            local tx, ty, tz = getElementPosition(otherV)
            local dist = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
            local reach = vlogic.towReach(getElementModel(v), getElementModel(otherV))
            if dist < reach and dist < bestDist then
                best, bestDist = otherV, dist
            end
        end
    end
    return best
end

local function toggleTrailer(player)
    local v = getPedOccupiedVehicle(player)
    local inf = v and info[v]
    if not inf or getVehicleController(v) ~= player then
        return
    end
    local now = getTickCount()
    if now - (lastTow[player] or 0) < TOW_COOLDOWN_MS then
        return
    end
    lastTow[player] = now
    if getVehicleTowedByVehicle(v) then
        return triggerClientEvent(player, "trailerHitchOrdered", player, v, false)
    end
    local best = trailerInReach(v, inf)
    if best then
        startCargo(best) -- what is inside is found where it stands: the hitch pulls the trailer onto the car's ball
        triggerClientEvent(player, "trailerHitchOrdered", player, v, best)
    end
end

-- The hitch line of a driver's key actions (hud): "unhitch" while towing, "hitch" with a trailer in reach; sent on
-- change.
local function updateHitchHint(player)
    local v = getPedOccupiedVehicle(player)
    local inf = v and info[v]
    local hint = false
    if inf and getVehicleController(v) == player then
        hint = getVehicleTowedByVehicle(v) and "unhitch" or (trailerInReach(v, inf) and "hitch") or false
    end
    if hitchDrivers[player] ~= hint then
        hitchDrivers[player] = hint
        triggerClientEvent(player, "trailerHitchHintChanged", player, hint)
    end
end

local function bindTow(player, v)
    if not towSrv.hitch(v) then -- the type's own hitch, or a fitted Tow Bar
        return
    end
    if not isKeyBound(player, TOW_KEY, "down", toggleTrailer) then
        bindKey(player, TOW_KEY, "down", toggleTrailer)
    end
    hitchDrivers[player] = false
    updateHitchHint(player)
end

local function unbindTow(player)
    if isKeyBound(player, TOW_KEY, "down", toggleTrailer) then
        unbindKey(player, TOW_KEY, "down", toggleTrailer)
    end
    if hitchDrivers[player] then
        triggerClientEvent(player, "trailerHitchHintChanged", player, false)
    end
    hitchDrivers[player] = nil
end

-- Who got in or out of which vehicle, for staff questions like "which Huntley did he use".
local function logSeat(vehicle, player, seat, action)
    local i = info[vehicle]
    if not i then
        return
    end
    local x, y, z = getElementPosition(vehicle)
    local kind = action == "enter" and "vehicle.entered" or "vehicle.exited"
    log.event(kind, vehicleLine(vehicle, { player = player, seat = seat }))
    local cols = "vehicle_id, character_id, name, seat, action, x, y, z"
    local sql = "INSERT INTO vehicle_events (" .. cols .. ") VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
    db.exec(sql, { i.id, charId(player) or nil, getPlayerName(player), seat, action, x, y, z })
end

addEventHandler("onVehicleEnter", resourceRoot, function(player, seat)
    logSeat(source, player, seat, "enter")
end)

addEventHandler("onVehicleExit", resourceRoot, function(player, seat)
    logSeat(source, player, seat, "exit")
end)

addEventHandler("onVehicleEnter", resourceRoot, function(player, seat)
    if seat ~= 0 then
        return
    end
    bindTow(player, source)
    driverSince[source] = getTickCount()
    -- the recorded trailer goes on in the driver's client too, so its sync carries the hitch from the start
    local inf = info[source]
    local trailer = inf and inf.trailerId and vehicleById(inf.trailerId)
    if trailer then
        triggerClientEvent(player, "trailerHitchOrdered", player, source, trailer)
    end
end)

addEventHandler("onVehicleExit", resourceRoot, function(player, seat)
    if seat == 0 then
        unbindTow(player)
        driverSince[source] = nil
    end
    local inf = info[source]
    local vt = inf and exports.data:vehicleType(inf.uname)
    if seat == 0 and inf and (inf.keypad or "") ~= "" and not (vt and vt.door) and inf.locked == vlogic.LOCK_OPEN then
        inf.locked = vlogic.LOCK_EXTERNAL
        setVehicleLocked(source, true)
        setElementData(source, "vehicles.locked", 1, "broadcast", "deny")
        db.exec("UPDATE vehicles SET locked = 1 WHERE id = ?", { inf.id })
        log.event("vehicle.lockToggled", vehicleLine(source, { player = player, locked = 1, via = "combination" }))
        toast(player, "LOCKCHN_LOCKED")
    end
end)

addEventHandler("onPlayerQuit", root, function()
    lastTow[source] = nil
    hitchDrivers[source] = nil
end)

setTimer(function()
    for player in pairs(hitchDrivers) do
        if isElement(player) then
            updateHitchHint(player)
        end
    end
end, HINT_MS, 0)

-- A trailer went on, by the hitch key or a truck backed into one: keep it when the pair fits, as upstream's sync task.
-- One line per hitch or unhitch: the truck's position and id, the trailer's id and model, the driver (if any) and what
-- the server made of it (result), so a crash or an explosion with a trailer in tow can be traced.
local function logTrailer(kind, truck, trailer, result)
    local tinf = info[trailer]
    local driver = getVehicleController(truck)
    local vx, vy, vz = getElementVelocity(truck)
    log.event(
        kind,
        vehicleLine(truck, {
            player = driver or nil,
            trailer_id = tinf and tinf.id or nil,
            trailer_model = isElement(trailer) and getElementModel(trailer) or nil,
            speed_kmh = math.floor(math.sqrt(vx * vx + vy * vy + vz * vz) * 150),
            result = result,
        })
    )
end

addEventHandler("onTrailerAttach", root, function(truck)
    startCargo(source)
    if cargo[source] then
        cargo[source].hitched = true
    end
    local inf, tinf = info[truck], info[source]
    if not inf or not tinf then
        return logTrailer("vehicle.trailerAttached", truck, source, "untracked")
    end
    -- the tower pulls the trailer's armour whether the hitch is new or a known one put back (a restart, a re-hitch)
    carmourSrv.refreshTow(source)
    if inf.trailerId == tinf.id then
        markUsed(source)
        return logTrailer("vehicle.trailerAttached", truck, source, "known")
    end
    if
        vlogic.canAttachTrailer(towSrv.hitch(truck), exports.data:vehicleType(tinf.uname), nil, nil, towSrv.only(truck))
    then
        setTrailerRecord(truck, tinf.id)
        markUsed(source)
        logTrailer("vehicle.trailerAttached", truck, source, "kept")
        local driver = getVehicleController(truck)
        if driver then
            toast(driver, "TRAILER_ATTACHED")
        end
    else
        -- GTA's own scan hooked a trailer to a vehicle with no hitch for it (only a Tow Bar or a tractor tows it)
        logTrailer("vehicle.trailerAttached", truck, source, "unfit")
        local driver = getVehicleController(truck)
        if driver then
            triggerClientEvent(driver, "trailerHitchOrdered", driver, truck, false)
        else
            detachTrailerFromVehicle(truck)
        end
    end
end)

-- A trailer came off on a client (the hitch key, a jackknife, a crash): with a driver the record goes, as upstream;
-- an unoccupied truck gets its trailer back (someone dragging it away, or desync). The cargo rides on until the
-- trailer stands still (the cargo timer): stored now, a trailer torn off in a crash would leave it mid-tumble.
addEventHandler("onTrailerDetach", root, function(truck)
    carmourSrv.towEnded(truck)
    local inf, tinf = info[truck], info[source]
    if not inf or not tinf or inf.trailerId ~= tinf.id then
        return logTrailer("vehicle.trailerDetached", truck, source, "untracked")
    end
    local driver = getVehicleController(truck)
    if driver and getTickCount() - (driverSince[truck] or 0) < ENTER_GRACE_MS then
        logTrailer("vehicle.trailerDetached", truck, source, "rehitched")
        return triggerClientEvent(driver, "trailerHitchOrdered", driver, truck, source)
    end
    if driver then
        logTrailer("vehicle.trailerDetached", truck, source, "dropped")
        setTrailerRecord(truck, nil)
        markUsed(source) -- the last time it was hooked: the abandon rule counts from here
        return toast(driver, "TRAILER_DETACHED")
    end
    logTrailer("vehicle.trailerDetached", truck, source, "restored")
    local trailer = source
    setTimer(function()
        if isElement(truck) and isElement(trailer) and info[truck] and info[truck].trailerId == info[trailer].id then
            attachTrailerToVehicle(truck, trailer)
        end
    end, 50, 1)
end)

-- Locking a walk-in vehicle (a Key turn, a finished Locksmith Kit hold) shuts its door; any other vehicle has none.
local function shutWalkInDoor(vehicle)
    local spec = walkInOf(vehicle)
    if spec and getVehicleDoorOpenRatio(vehicle, spec.door) > 0 then
        setVehicleDoorOpenRatio(vehicle, spec.door, 0, 600)
        markUsed(vehicle)
    end
end

-- A Keypad on a walk-in door (the towable Airstream): installed by a hold at the door, the owner then sets a 4 digit
-- code on the same keypad UI as a defence's (building client). The door stays locked; the right code opens it (it
-- locks again once it is shut), anyone inside opens it freely. A Lock Breaker takes the keypad out with the lock.
local BREAK_LOCK_SQL = "UPDATE vehicles SET locked = 0, lock_grade = 1, custom_lock_forced = 0, "
    .. "key_code = ?, keypad_code = NULL WHERE id = ?"
local KEYPAD_HOLD_MS = 6000
local KEYPAD_COOLDOWN_MS = 2000
-- via: what took it off ("broken" by a Lock Breaker, "staff" from the vehicle manager)
local function breakDoorLock(vehicle, player, via)
    local vinf = info[vehicle]
    if not vinf then
        return
    end
    vinf.locked = vlogic.LOCK_OPEN
    -- the fitted lock is gone and with it every key cut for it: the vehicle is back on a factory code nobody holds
    vinf.keyCode = math.random(100000, 999999)
    vinf.lockGrade = vlogic.GRADE_FACTORY
    setVehicleLocked(vehicle, false)
    setElementData(vehicle, "vehicles.locked", 0, "broadcast", "deny")
    vinf.keypad = nil
    removeElementData(vehicle, "vehicles.combinationLock")
    db.exec(BREAK_LOCK_SQL, { vinf.keyCode, vinf.id })
    log.event("vehicle.lockToggled", vehicleLine(vehicle, { player = player, locked = 0, via = via or "broken" }))
end

local pendingKeypad = {} -- player -> the vehicle whose keypad prompt is open (setup or entry)

-- A Combination Lock and Chain on a doorless vehicle keeps its padlock's code as the keypad code: getting on asks
-- for it, the right code takes the chain off for the ride, and it goes back on once the rider gets off.
openCombinationLock = function(player, vehicle)
    pendingKeypad[player] = vehicle
    triggerClientEvent(player, "vehicleKeypadOpened", player, vehicle, false)
end
local lastKeypadTry = {} -- player -> tick of the last wrong code
local keypadTries = {} -- player -> { vehicle, wrong codes since the last right one }

local function nearDoorOf(player, vehicle)
    if not isElement(vehicle) or not info[vehicle] or getPedOccupiedVehicle(player) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    return getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= vlogic.DOOR_SERVER_REACH
end

net.handler("vehicleKeypadSetupSubmitted", function(player, vehicle, code)
    if pendingKeypad[player] ~= vehicle or not nearDoorOf(player, vehicle) then
        return
    end
    pendingKeypad[player] = nil
    local inf = info[vehicle]
    if inf.keypad ~= "" then
        return
    end
    local digits = tostring(code or ""):match("^%d%d?%d?%d?$")
    if not digits or digits == "" then
        return
    end
    inf.keypad = string.format("%04d", tonumber(digits))
    inf.locked = vlogic.LOCK_EXTERNAL
    setVehicleLocked(vehicle, true)
    shutWalkInDoor(vehicle)
    setElementData(vehicle, "vehicles.locked", inf.locked, "broadcast", "deny")
    db.exec("UPDATE vehicles SET locked = 1, keypad_code = ? WHERE id = ?", { inf.keypad, inf.id })
    toast(player, "KEYPAD_INSTALLED")
end, { rate = 3 })

net.handler("vehicleKeypadSubmitted", function(player, vehicle, code)
    if pendingKeypad[player] ~= vehicle or not nearDoorOf(player, vehicle) then
        return
    end
    local inf = info[vehicle]
    if not inf.keypad or inf.keypad == "" then
        pendingKeypad[player] = nil
        return
    end
    local now = getTickCount()
    if now - (lastKeypadTry[player] or 0) < KEYPAD_COOLDOWN_MS then
        return
    end
    local digits = tostring(code or ""):match("^%d%d?%d?%d?$")
    if digits and string.format("%04d", tonumber(digits)) == inf.keypad then
        pendingKeypad[player] = nil
        lastKeypadTry[player] = nil
        triggerClientEvent(player, "keypadClosed", player)
        local spec = walkInOf(vehicle)
        if spec then
            setVehicleDoorOpenRatio(vehicle, spec.door, 1, 600)
        else
            inf.locked = vlogic.LOCK_OPEN
            setVehicleLocked(vehicle, false)
            setElementData(vehicle, "vehicles.locked", 0, "broadcast", "deny")
            db.exec("UPDATE vehicles SET locked = 0 WHERE id = ?", { inf.id })
            log.event("vehicle.lockToggled", vehicleLine(vehicle, { player = player, locked = 0, via = "combination" }))
            toast(player, "UNLOCKED")
        end
        markUsed(vehicle)
        local tries = keypadTries[player]
        local attempts = (tries and tries.vehicle == vehicle and tries.n or 0) + 1
        keypadTries[player] = nil
        log.event("vehicle.keypadOpened", vehicleLine(vehicle, { player = player, attempts = attempts }))
        return
    end
    lastKeypadTry[player] = now
    toast(player, "WRONG_PASSCODE")
    local tries = keypadTries[player]
    if not tries or tries.vehicle ~= vehicle then
        tries = { vehicle = vehicle, n = 0 }
        keypadTries[player] = tries
    end
    tries.n = tries.n + 1
    log.event("vehicle.keypadFailed", vehicleLine(vehicle, { player = player, attempts = tries.n }))
end, { rate = 3 })

addEventHandler("onPlayerQuit", root, function()
    pendingKeypad[source] = nil
    lastKeypadTry[source] = nil
    keypadTries[source] = nil
end)

-- A walk-in door (vehicle types with door = true, the towable Airstream): the engine-bay key (E) next to it opens or
-- shuts it (the interaction chooser's door entry, vehicles client interactionActions).
net.handler("trailerDoorToggleRequested", function(player, vehicle)
    local inf = isElement(vehicle) and info[vehicle]
    local vt = inf and exports.data:vehicleType(inf.uname)
    local cabinDoor = inf and vlogic.CABIN_DOOR_MODELS[getElementModel(vehicle)] == true
    if not (cabinDoor or (vt and vt.door)) or getPedOccupiedVehicle(player) then
        return
    end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) > vlogic.DOOR_SERVER_REACH then
        return
    end
    if cabinDoor then
        local shut = getElementData(vehicle, vlogic.CABIN_DOOR_DATA) ~= 1
        setElementData(vehicle, vlogic.CABIN_DOOR_DATA, shut and 1 or 0, "broadcast", "deny")
        markUsed(vehicle)
        return
    end
    local spec = walkInOf(vehicle)
    if not spec then
        return
    end
    local open = getVehicleDoorOpenRatio(vehicle, spec.door) < 0.5
    if open and inf.locked > 0 then
        -- a locked door opens from inside only: nobody is trapped in the room
        local lx, ly, lz = toLocal(getElementMatrix(vehicle), px, py, pz)
        if not vlogic.inCargoBox(spec, lx, ly, lz) then
            if inf.keypad and inf.keypad ~= "" then
                pendingKeypad[player] = vehicle
                return triggerClientEvent(player, "vehicleKeypadOpened", player, vehicle, false)
            end
            return toast(player, inf.locked == vlogic.LOCK_EXTERNAL and "LOCKCUSTOML" or "LOCKUSECROW")
        end
    end
    setVehicleDoorOpenRatio(vehicle, spec.door, open and 1 or 0, 600)
    markUsed(vehicle)
end, { rate = 3 })

-- Someone standing in or on a vehicle (inside an Airstream, on a flatbed) uses it: checked once a minute.
setTimer(function()
    for _, player in ipairs(getElementsByType("player")) do
        local under = not getPedOccupiedVehicle(player) and getPedContactElement(player)
        if under and info[under] then
            markUsed(under)
        end
    end
end, 60000, 0)

-- Engine bay: the bonnet opens with a tap (Case 1c). Empty hands lift a loose battery or a loose starter
-- motor (the two are independent), straight into the hands. A Battery or Starter Motor in hand goes
-- into its slot loose. Tightening, unbolting and the ratchet's engine repair are the hold-F menu
-- (vehicleBayMenuRequested). Nothing from this bay is dropped on the ground.
local BATTERY_HOLD_MS = 3000
local STARTER_HOLD_MS = 6000

-- An EMP flattens an installed battery immediately, loose or tight; taking it out later returns a flat one.
function flattenVehicleBattery(vehicle)
    local inf = info[vehicle]
    if not isElement(vehicle) or not inf or not inf.bay or not inf.battery then
        return false
    end
    inf.battery, inf.batterySince = 0, unixNow()
    if getVehicleEngineState(vehicle) then
        engineStalled(vehicle, "BATTERY_FLAT")
    end
    setVehicleEngineState(vehicle, false)
    setVehicleOverrideLights(vehicle, 1)
    publishBattery(vehicle, inf)
    if inf.batteryState ~= bay.MISSING then
        db.exec("UPDATE vehicles SET battery = ?, battery_since = ?, battery_state = ? WHERE id = ?", {
            inf.battery,
            inf.batterySince,
            inf.batteryState,
            inf.id,
        })
    end
    return true
end

-- the engine is reachable: a car's bonnet stands open or has been taken off (door state 4), a cowl stands open; a
-- vehicle without either (bikes, boats, the doorless utility models, aircraft other than the Maverick) always is
local function engineReachable(vehicle)
    local inf = info[vehicle]
    if not (inf and inf.bay and inf.cover) then
        return true
    end
    if inf.cover == "cowl" then
        return inf.cowlOpen == true
    end
    return getVehicleDoorState(vehicle, 0) == 4 or getVehicleDoorOpenRatio(vehicle, 0) > 0.5
end

-- a toast code for the engine's cover: BONNET_<what>, or COWL_<what> for a cowl (what: LOCKED, SHUT)
local function coverCode(inf, what)
    return (inf and inf.cover == "cowl" and "COWL_" or "BONNET_") .. what
end

-- nothing to open or shut: no cover at all, or a bonnet taken off
local function coverFixed(vehicle, inf)
    return not inf.cover or (inf.cover == "bonnet" and getVehicleDoorState(vehicle, 0) == 4)
end

-- opens or shuts the engine cover: a bonnet swings on door 0, a cowl's panels turn on each client (vehicles.cowl)
local function setCoverOpen(vehicle, inf, open)
    if coverFixed(vehicle, inf) then
        return
    end
    if inf.cover == "cowl" then
        inf.cowlOpen = open
        setElementData(vehicle, "vehicles.cowl", open, "broadcast", "deny")
    else
        setVehicleDoorOpenRatio(vehicle, 0, open and 1 or 0, 500)
    end
    markUsed(vehicle)
end

local function atBonnet(player, vehicle)
    local inf = info[vehicle]
    if not (isElement(vehicle) and inf and inf.bay) or isPedDead(player) or getPedOccupiedVehicle(player) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    local _, _, vrz = getElementRotation(vehicle)
    local near = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= vlogic.maxReachDistance("medium")
    return near and vlogic.atEngine(getElementModel(vehicle), px, py, vx, vy, vrz)
end

local function heldRecord(cur)
    if type(cur) ~= "table" or type(cur.data) ~= "table" then
        return {}
    end
    if type(cur.data[1]) == "table" then
        return cur.data[1]
    end
    return cur.data
end

local function saveBattery(inf)
    publishBayState(inf)
    if inf.battery == nil then
        db.exec("UPDATE vehicles SET battery = NULL, battery_state = ? WHERE id = ?", { inf.batteryState, inf.id })
    else
        db.exec(
            "UPDATE vehicles SET battery = ?, battery_since = ?, battery_state = ?, battery_capacity = ? WHERE id = ?",
            { inf.battery, inf.batterySince, inf.batteryState, inf.batteryCapacity, inf.id }
        )
    end
end

local function saveStarter(inf)
    publishBayState(inf)
    if inf.starter == nil then
        db.exec("UPDATE vehicles SET starter = NULL, starter_state = ? WHERE id = ?", { inf.starterState, inf.id })
    else
        db.exec(
            "UPDATE vehicles SET starter = ?, starter_state = ? WHERE id = ?",
            { inf.starter, inf.starterState, inf.id }
        )
    end
end

local function ratchetHeld(player, itemId)
    local cur = isElement(player) and exports.items:getHeld(player)
    return cur and cur.id == itemId and cur.uname == "Ratchet"
end

-- Still at the open bonnet, with the same ratchet, and (for the starter) the engine still off.
local function bayReady(player, vehicle, itemId, engineOff)
    local vinf = info[vehicle]
    if not vinf or vinf.locked > 0 or not engineReachable(vehicle) or not atBonnet(player, vehicle) then
        return false
    end
    if itemId and not ratchetHeld(player, itemId) then
        return false
    end
    if engineOff and getVehicleEngineState(vehicle) then
        return false
    end
    return true
end

local function disconnectBattery(vehicle, inf)
    if getVehicleEngineState(vehicle) then
        engineStalled(vehicle, "NO_BATTERY")
        setVehicleEngineState(vehicle, false)
    end
    setVehicleOverrideLights(vehicle, 1)
    publishBattery(vehicle, inf)
end

-- Empty hands, open bonnet, a loose part: it goes into the hands. The slot is claimed before the insert so a
-- second tap cannot take the same part.
local function pickupBattery(player, vehicle)
    local inf = info[vehicle]
    local cid = charId(player)
    if not inf or inf.batteryState ~= bay.LOOSE or not cid or exports.items:getHeld(player) then
        return
    end
    local level = math.floor((batteryLevel(inf) or 0) + 0.5)
    level = math.max(0, math.min(100, level))
    local capacity = inf.batteryCapacity
    inf.battery, inf.batteryState, inf.batterySince = nil, bay.MISSING, unixNow()
    saveBattery(inf)
    disconnectBattery(vehicle, inf)
    db.call("item_create_held", { "Battery", cid }, function(res, c)
        local vinf = isElement(c.v) and info[c.v]
        if res and res.ok and isElement(c.p) then
            local newId = res.payload and res.payload.item_id
            local data = { charge = level, capacity = capacity }
            db.exec("UPDATE items SET data = ? WHERE id = ?", { toJSON(data), newId })
            exports.items:setHeld(c.p, { id = newId, uname = "Battery", hp = 2, data = data })
            toast(c.p, string.format("BATTERY_LEVEL:%d", level))
            log.event("vehicle.partRemoved", vehicleLine(c.v, { player = c.p, part = "battery", item_id = newId }))
        else
            if vinf and vinf.batteryState == bay.MISSING and not vinf.battery then
                vinf.battery, vinf.batteryState, vinf.batterySince = level, bay.LOOSE, unixNow()
                vinf.batteryCapacity = capacity
                saveBattery(vinf)
                publishBattery(c.v, vinf)
            end
            local code = res and res.code or "DB_ERROR"
            local line = vehicleLine(c.v, { player = c.p, part = "battery", ok = false, code = code })
            log.event("vehicle.partRemoved", line, "warn")
        end
    end, { p = player, v = vehicle })
end

local function pickupStarter(player, vehicle)
    local inf = info[vehicle]
    local cid = charId(player)
    if not inf or inf.starterState ~= bay.LOOSE or not cid then
        return
    end
    if exports.items:getHeld(player) then
        return
    end
    if getVehicleEngineState(vehicle) then
        return toast(player, "STARTER_ENGINE_ON")
    end
    local life = inf.starter
    if life ~= nil then
        life = math.max(0, math.min(65535, math.floor(life)))
    end
    inf.starter, inf.starterState = nil, bay.MISSING
    saveStarter(inf)
    db.call("item_create_held", { "StarterMotor", cid }, function(res, c)
        local vinf = isElement(c.v) and info[c.v]
        if res and res.ok and isElement(c.p) then
            local newId = res.payload and res.payload.item_id
            local data = life ~= nil and { life = life } or nil
            if data then
                db.exec("UPDATE items SET data = ? WHERE id = ?", { toJSON(data), newId })
            end
            exports.items:setHeld(c.p, { id = newId, uname = "StarterMotor", hp = 2, data = data })
            toast(c.p, "STARTER_REMOVED")
            local line = vehicleLine(c.v, { player = c.p, part = "starter_motor", item_id = newId })
            log.event("vehicle.partRemoved", line)
        else
            if vinf and vinf.starterState == bay.MISSING and vinf.starter == nil then
                vinf.starter, vinf.starterState = life, bay.LOOSE
                saveStarter(vinf)
            end
            local code = res and res.code or "DB_ERROR"
            local line = vehicleLine(c.v, { player = c.p, part = "starter_motor", ok = false, code = code })
            log.event("vehicle.partRemoved", line, "warn")
        end
    end, { p = player, v = vehicle })
end

local function pickupLoose(player, vehicle)
    local inf = info[vehicle]
    local which = inf and bay.pickup(inf.batteryState, inf.starterState)
    if which == "battery" then
        return pickupBattery(player, vehicle)
    end
    if which == "starter" then
        return pickupStarter(player, vehicle)
    end
end

-- A part in hand goes into an empty slot loose. The slot is claimed first; if the item is not destroyed the
-- claim is given back.
-- Uses up the item `itemId` the player holds. exports.items:destroyItem takes no callback from another resource (a
-- function does not cross an export, it arrives as nil), so the destroy runs here and cb(ok, code) is called locally.
local function consumeHeld(player, itemId, reason, cb)
    local cid = charId(player)
    if not cid then
        return cb(false, "NO_CHARACTER")
    end
    db.call("item_destroy", { itemId, cid }, function(res, c)
        local ok = res and res.ok or false
        local code = res and res.code or "DB_ERROR"
        local fields = { player = c.p, item_id = c.id, reason = reason, ok = ok, code = code, by = "vehicles" }
        log.event("item.destroyed", fields, ok and "info" or "warn")
        if ok then
            triggerEvent("itemDestroyed", resourceRoot, c.id)
            local cur = isElement(c.p) and exports.items:getHeld(c.p)
            if cur and cur.id == c.id then
                exports.items:clearHeld(c.p)
            end
        end
        cb(ok, code)
    end, { p = player, id = itemId })
end

local function placeBattery(player, vehicle, held)
    local inf = info[vehicle]
    if not inf or not held or activeActions[player] then
        return
    end
    if inf.batteryState ~= bay.MISSING then
        return toast(player, "BATTERY_ALREADY")
    end
    local stored = heldRecord(held)
    local charge = math.max(0, math.min(100, tonumber(stored.charge) or battery.SPAWN_MIN))
    local itemId = held.id
    inf.battery, inf.batterySince, inf.batteryState = charge, unixNow(), bay.LOOSE
    inf.batteryCapacity = battery.capacityOf(stored.capacity)
    saveBattery(inf)
    publishBattery(vehicle, inf)
    consumeHeld(player, itemId, "used", function(gone, code)
        local vinf = isElement(vehicle) and info[vehicle]
        if not gone then
            if vinf and vinf.batteryState == bay.LOOSE and vinf.battery == charge then
                vinf.battery, vinf.batteryState = nil, bay.MISSING
                saveBattery(vinf)
                publishBattery(vehicle, vinf)
            end
            local line = vehicleLine(vehicle, { player = player, part = "battery", ok = false, code = code })
            return log.event("vehicle.partInstalled", line, "warn")
        end
        if isElement(player) then
            toast(player, "BATTERY_PLACED")
        end
        local line = vehicleLine(vehicle, { player = player, part = "battery", item_id = itemId })
        log.event("vehicle.partInstalled", line)
    end)
end

local function placeStarter(player, vehicle, held)
    local inf = info[vehicle]
    if not inf or not held or activeActions[player] then
        return
    end
    if getVehicleEngineState(vehicle) then
        return toast(player, "STARTER_ENGINE_ON")
    end
    if inf.starterState ~= bay.MISSING then
        return toast(player, "STARTER_IN")
    end
    local stored = heldRecord(held)
    local life = tonumber(stored.life)
    -- 0 is a dead motor and must stay dead; only a part with no life stored rolls a fresh one
    if life == nil or life < 0 then
        life = starter.freshLife(math.random)
    end
    life = math.max(0, math.min(65535, math.floor(life)))
    local itemId = held.id
    inf.starter, inf.starterState = life, bay.LOOSE
    saveStarter(inf)
    consumeHeld(player, itemId, "used", function(gone, code)
        local vinf = isElement(vehicle) and info[vehicle]
        if not gone then
            if vinf and vinf.starterState == bay.LOOSE and vinf.starter == life then
                vinf.starter, vinf.starterState = nil, bay.MISSING
                saveStarter(vinf)
            end
            local line = vehicleLine(vehicle, { player = player, part = "starter_motor", ok = false, code = code })
            return log.event("vehicle.partInstalled", line, "warn")
        end
        if isElement(player) then
            toast(player, "STARTER_PLACED")
        end
        local line = vehicleLine(vehicle, { player = player, part = "starter_motor", item_id = itemId })
        log.event("vehicle.partInstalled", line)
    end)
end

-- Engine repair: raising the vehicle's engine health. The bonnet only has to be open. Shared by a tap of
-- Spanner, Screwdriver, Hammer or Ratchet and by the ratchet menu.
local function startEngineRepair(player, vehicle, held)
    local toolNeeded = vlogic.repairToolForHealth(getElementHealth(vehicle))
    if not toolNeeded then
        return toast(player, "VEH_FULL_REPAIR")
    end
    if not held or held.uname ~= toolNeeded then
        return toast(player, "NEEDANOTOOL:" .. toolNeeded)
    end
    local inf = info[vehicle]
    if not engineReachable(vehicle) then
        return toast(player, coverCode(inf, inf and inf.locked > 0 and "LOCKED" or "SHUT"))
    end
    cancelHoldAction(player)
    setPedAnimation(player, "INT_SHOP", "SHOP_CASHIER", -1, true, false, false, false)
    -- upstream repair.pwn ran the Repair skill through the per-tick health step, so skill made repairs slower;
    -- the port shortens the hold instead
    local ms = exports.character:skillTimeModifier(player, 3000, "Repair")
    triggerClientEvent(player, "vehicleHoldStarted", player, lang.textFor(player, "vehicles.bay.repairing"), ms)
    local timer = setTimer(function(p, veh)
        activeActions[p] = nil
        if not isElement(p) or not isElement(veh) then
            return
        end
        setPedAnimation(p, nil)
        if not engineReachable(veh) then
            return toast(p, coverCode(info[veh], "SHUT")) -- shut on them mid-repair
        end
        local curHp = getElementHealth(veh)
        local nextHp = math.min(vlogic.HEALTH_MAX, curHp + 150)
        setElementHealth(veh, nextHp)
        exports.character:gainSkill(p, "Repair")
        toast(p, "REPAIRED")
    end, ms, 1, player, vehicle)
    activeActions[player] = { actionType = "repair", vehicle = vehicle, timer = timer }
end

local function beginBayHold(player, vehicle, itemId, ms, label, actionType, engineOff, anim, apply)
    cancelHoldAction(player)
    setPedAnimation(player, anim[1], anim[2], -1, true, false, false, false)
    local duration = exports.character:skillTimeModifier(player, ms, "Repair")
    triggerClientEvent(player, "vehicleHoldStarted", player, label, duration)
    local timer = setTimer(function(p, veh)
        activeActions[p] = nil
        if not isElement(p) or not isElement(veh) then
            return
        end
        setPedAnimation(p, nil)
        if not bayReady(p, veh, itemId, engineOff) then
            return
        end
        apply(p, veh)
    end, duration, 1, player, vehicle)
    activeActions[player] = { actionType = actionType, vehicle = vehicle, timer = timer }
end

local function bayEntries(vehicle, inf, emptyHands)
    return bay.menuEntries(
        vlogic.repairToolForHealth(getElementHealth(vehicle)),
        inf.batteryState,
        inf.starterState,
        emptyHands
    )
end

local function runBayAction(player, vehicle, actionId, held)
    local inf = info[vehicle]
    if not inf or not bay.hasEntry(bayEntries(vehicle, inf), actionId) then
        return
    end
    if actionId == bay.REPAIR then
        return startEngineRepair(player, vehicle, held)
    end
    local engineOff = actionId == bay.UNBOLT_STARTER or actionId == bay.TIGHTEN_STARTER
    if engineOff and getVehicleEngineState(vehicle) then
        return toast(player, "STARTER_ENGINE_ON")
    end
    local ms = engineOff and STARTER_HOLD_MS or BATTERY_HOLD_MS
    local label
    if actionId == bay.UNBOLT_BATTERY then
        label = lang.textFor(player, "vehicles.bay.unboltingBattery")
    elseif actionId == bay.TIGHTEN_BATTERY then
        label = lang.textFor(player, "vehicles.bay.tighteningBattery")
    elseif actionId == bay.UNBOLT_STARTER then
        label = lang.textFor(player, "vehicles.bay.unboltingStarter")
    else
        label = lang.textFor(player, "vehicles.bay.tighteningStarter")
    end
    beginBayHold(
        player,
        vehicle,
        held.id,
        ms,
        label,
        "bay",
        engineOff,
        { "COP_AMBIENT", "COPBROWSE_LOOP" },
        function(p, veh)
            local vinf = info[veh]
            if not vinf or not bay.hasEntry(bayEntries(veh, vinf), actionId) then
                return
            end
            if actionId == bay.UNBOLT_BATTERY then
                vinf.batteryState = bay.LOOSE
                saveBattery(vinf)
                disconnectBattery(veh, vinf)
                toast(p, "BATTERY_UNBOLTED")
            elseif actionId == bay.TIGHTEN_BATTERY then
                vinf.batteryState = bay.TIGHT
                saveBattery(vinf)
                publishBattery(veh, vinf)
                toast(p, "BATTERY_TIGHTENED")
            elseif actionId == bay.UNBOLT_STARTER then
                vinf.starterState = bay.LOOSE
                saveStarter(vinf)
                toast(p, "STARTER_UNBOLTED")
            else
                vinf.starterState = bay.TIGHT
                saveStarter(vinf)
                toast(p, "STARTER_TIGHTENED")
            end
            exports.character:gainSkill(p, "Repair")
            log.event("vehicle.bayChanged", vehicleLine(veh, { player = p, part = actionId }))
        end
    )
end

local function noBayWork(player, vehicle)
    local tool = vlogic.repairToolForHealth(getElementHealth(vehicle))
    if not tool then
        return toast(player, "VEH_FULL_REPAIR")
    end
    toast(player, "NEEDANOTOOL:" .. tool)
end

-- Hold F at the open bonnet. The server decides the list; empty hands can also select loose parts.
net.handler("vehicleBayMenuRequested", function(player, vehicle)
    local inf = info[vehicle]
    if not inf or not atBonnet(player, vehicle) or activeActions[player] then
        return
    end
    if inf.locked > 0 then
        return toast(player, coverCode(inf, "LOCKED"))
    end
    if not engineReachable(vehicle) then
        return toast(player, coverCode(inf, "SHUT"))
    end
    local held = exports.items:getHeld(player)
    if held and held.uname ~= "Ratchet" then
        return toast(player, "ENGINE_RATCHET")
    end
    local entries = bayEntries(vehicle, inf, not held)
    if #entries == 0 then
        return noBayWork(player, vehicle)
    end
    -- always the menu, even for one entry: a hold must never start a job the player did not pick
    local payload = {}
    for i, entry in ipairs(entries) do
        payload[i] = { id = entry.id, label = lang.textFor(player, entry.label) }
    end
    triggerClientEvent(player, "vehicleBayMenuShown", player, vehicle, payload)
end, { rate = 3 })

-- The chosen menu line. The client's list is not trusted: the entry has to still apply.
net.handler("vehicleBayActionRequested", function(player, vehicle, actionId)
    local inf = info[vehicle]
    if type(actionId) ~= "string" or not inf or not atBonnet(player, vehicle) or activeActions[player] then
        return
    end
    if inf.locked > 0 then
        return toast(player, coverCode(inf, "LOCKED"))
    end
    if actionId == "close_bonnet" or actionId == "open_bonnet" then
        return setCoverOpen(vehicle, inf, actionId == "open_bonnet")
    end
    if not engineReachable(vehicle) then
        return toast(player, coverCode(inf, "SHUT"))
    end
    local held = exports.items:getHeld(player)
    if actionId == "fit_battery" then
        if held and held.uname == "Battery" then
            return placeBattery(player, vehicle, held)
        end
        return
    elseif actionId == "fit_starter" then
        if held and held.uname == "StarterMotor" then
            return placeStarter(player, vehicle, held)
        end
        return
    end
    if not held and bay.hasEntry(bayEntries(vehicle, inf, true), actionId) then
        if actionId == "pickup_battery" then
            return pickupBattery(player, vehicle)
        elseif actionId == "pickup_starter" then
            return pickupStarter(player, vehicle)
        end
    end
    if not held or held.uname ~= "Ratchet" then
        return toast(player, "ENGINE_RATCHET")
    end
    if not bay.hasEntry(bayEntries(vehicle, inf), actionId) then
        return noBayWork(player, vehicle)
    end
    runBayAction(player, vehicle, actionId, held)
end, { rate = 3 })

-- A Ratchet held a moment at a body part takes it off the vehicle (server/bodyparts.lua)
net.handler("vehiclePartRemoveRequested", function(player, vehicle)
    if not isElement(vehicle) or not info[vehicle] or isPedDead(player) then
        return
    end
    bodySrv.remove(player, vehicle)
end, { rate = 3 })

-- Roadside interaction: repair, locksmith, lock-breaking, trunk container, refuelling, headlights, wheels.
-- capX/capY/capZ are the fuel cap the client aimed at, or capX = "trunk_open" from the interaction list.
-- Picking a lock (the lockpick resource plays it out): a Manual or Electronic Lock Pick Kit at the driver's door, a
-- walk-in door or the trunk. The lock is the same lock every time, until it is keyed anew. Picked, it is left as its
-- key leaves it: open, whole, the key still fitting.
do
    local picking = {} -- lock key -> { vehicle, keyCode, keypad } while someone works on it
    local PICK_REFUSED = { BUSY = "LOCKPICKBUSY", FLAT = "LOCKPICKFLAT", WALL = "LOCKPICKREACH" }

    local function lockpickRunning()
        local res = getResourceFromName("lockpick")
        return res and getResourceState(res) == "running"
    end

    local function startLockPick(player, vehicle, held, title)
        local inf = info[vehicle]
        local keypad = inf.keypad or ""
        local vt = exports.data:vehicleType(inf.uname)
        -- an electronic keypad sits on a walk-in door and only yields to the Electronic kit; a doorless vehicle's
        -- code is its chain's combination padlock, which is a mechanical lock like any other
        local electronic = keypad ~= "" and vt and vt.door == true
        local ok, err = vlogic.canPickLock(inf.locked, held.uname, electronic)
        if not ok then
            if err ~= "NOT_LOCKED" then
                toast(player, err)
            end
            return
        end
        if activeActions[player] or not lockpickRunning() then
            return
        end
        local doorless = vlogic.isDoorless(getElementModel(vehicle), vt and vt.notLockable)
        local key = "veh:" .. tostring(inf.id)
        local x, y, z = getElementPosition(vehicle)
        local started, code = exports.lockpick:startSession(player, {
            lockKey = key,
            tier = vlogic.lockTier(inf.locked, doorless),
            seed = tostring(inf.keyCode or 0) .. ":" .. keypad,
            title = title,
            element = vehicle,
            x = x,
            y = y,
            z = z + 0.3,
        })
        if not started then
            if PICK_REFUSED[code] then
                toast(player, PICK_REFUSED[code])
            end
            return
        end
        picking[key] = { vehicle = vehicle, keyCode = inf.keyCode, keypad = keypad }
    end

    addEvent("lockpickSessionEnded", false)
    addEventHandler("lockpickSessionEnded", root, function(key, result)
        local work = picking[key]
        if not work then
            return
        end
        picking[key] = nil
        local player, vehicle = source, work.vehicle
        local inf = isElement(vehicle) and info[vehicle]
        if inf and (result == "snapped" or result == "forced") then
            lockwork.alarm.trip(vehicle, result, player)
        end
        if result == "forced" and inf and inf.locked ~= vlogic.LOCK_OPEN then
            if work.part == "trunk" then
                inf.trunkGrade = vlogic.GRADE_BUSTED
                db.exec("UPDATE vehicles SET trunk_grade = 0 WHERE id = ?", { inf.id })
            else
                inf.locked = vlogic.LOCK_OPEN
                inf.lockGrade = vlogic.GRADE_BUSTED
                setVehicleLocked(vehicle, false)
                setElementData(vehicle, "vehicles.locked", 0, "broadcast", "deny")
                -- custom_lock_forced reads the grade before it is cleared: SET assigns left to right
                db.exec(
                    "UPDATE vehicles SET custom_lock_forced = IF(lock_grade = 3, 1, custom_lock_forced), "
                        .. "locked = 0, lock_grade = 0 WHERE id = ?",
                    { inf.id }
                )
            end
            markUsed(vehicle)
            log.event("vehicle.lockBusted", vehicleLine(vehicle, { player = player, part = work.part or "door" }))
            return toast(player, work.part == "trunk" and "TRUNKBUSTDONE" or "LOCKBUSTDONE")
        end
        -- the lock may have been opened, keyed anew or taken off while the pick was in it
        if
            result ~= "opened"
            or not inf
            or inf.locked == vlogic.LOCK_OPEN
            or inf.keyCode ~= work.keyCode
            or (inf.keypad or "") ~= work.keypad
        then
            return
        end
        local spec = walkInOf(vehicle)
        if work.keypad ~= "" and spec then
            -- a keypad door opens as the right code opens it: it locks again once it is shut
            setVehicleDoorOpenRatio(vehicle, spec.door, 1, 600)
        else
            inf.locked = vlogic.LOCK_OPEN
            setVehicleLocked(vehicle, false)
            setElementData(vehicle, "vehicles.locked", 0, "broadcast", "deny")
            db.exec("UPDATE vehicles SET locked = 0 WHERE id = ?", { inf.id })
        end
        markUsed(vehicle)
        log.event("vehicle.lockToggled", vehicleLine(vehicle, { player = player, locked = inf.locked, via = "picked" }))
        toast(player, "UNLOCKED")
    end)

    -- The lockpick resource plays out driving a Screwdriver into a lock and twisting it. Forcing a lock is loud and
    -- permanent. The door lock forced, the doors open and never lock again: not by a key, from inside or with a new
    -- Locksmith Kit. The trunk's lock is its own: forced, the trunk opens and the doors stay locked.
    local function startLockBust(player, vehicle, held, label, part)
        local inf = info[vehicle]
        local vt = exports.data:vehicleType(inf.uname)
        local doorless = vlogic.isDoorless(getElementModel(vehicle), vt and vt.notLockable)
        local ok, err = vlogic.canBustLock(inf.locked, held.uname, (inf.keypad or "") ~= "", doorless)
        if not ok then
            return toast(player, err)
        end
        if activeActions[player] or not lockpickRunning() then
            return
        end
        local key = "veh:" .. tostring(inf.id)
        local x, y, z = getElementPosition(vehicle)
        local started, code = exports.lockpick:startForce(player, {
            lockKey = key,
            level = vlogic.bustLevel(inf.locked),
            title = label,
            element = vehicle,
            x = x,
            y = y,
            z = z + 0.3,
        })
        if not started then
            if PICK_REFUSED[code] then
                toast(player, PICK_REFUSED[code])
            end
            return
        end
        picking[key] = { vehicle = vehicle, keyCode = inf.keyCode, keypad = inf.keypad or "", part = part }
    end

    lockwork.pick, lockwork.bust = startLockPick, startLockBust
end

net.handler("vehicleInteractRequested", function(player, vehicle, capX, capY, capZ)
    if not isElement(vehicle) or not info[vehicle] or isPedDead(player) then
        return
    end
    local inf = info[vehicle]
    local vt = exports.data:vehicleType(inf.uname)
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
    if dist > vlogic.maxReachDistance(vt and vt.size) then
        -- a long vehicle's fuel cap can lie past the reach from its centre (the Leviathan's, halfway down its tail
        -- boom): a Petrol Can or a jet fuel nozzle standing at the cap is near enough for Cases J and F
        local h = exports.items:getHeld(player)
        local pouring = (h and h.uname == "GasCan") or (not h and jetNozzleOf(player))
        local lx, ly, lz = vlogic.fuelCapOffset(capX, capY, capZ)
        if lx then
            local fx, fy, fz = vlogic.fixedFuelCapOffset(getElementModel(vehicle))
            if fx then
                lx, ly, lz = fx, fy, fz
            end
        end
        if
            not (
                pouring
                and lx
                and atFuelCap(player, vehicle, lx, ly, lz, vlogic.FUEL_CAP_HOLD_REACH, vlogic.FUEL_CAP_FACE_DEG)
            )
        then
            return
        end
    end

    local _, _, vrz = getElementRotation(vehicle)
    local angle = vlogic.angleToVehicle(px, py, vx, vy, vrz)
    -- a walk-in vehicle has its lock at the door and no trunk; a walk-in trailer (the towable Airstream) has no driver
    -- side, while one with a cab (the Bobcat Camper) locks there too, the same lock
    local walkIn = vt and vt.door == true
    local spec = walkIn and walkInOf(vehicle)
    local atDoor = false
    if spec then
        local dlx, dly = toLocal(getElementMatrix(vehicle), px, py, pz)
        atDoor = vlogic.nearWalkInDoor(spec, dlx, dly)
    end
    local atLock = atDoor or (not (walkIn and vt.trailer) and vlogic.isDriverSide(angle))
    local held = exports.items:getHeld(player)
    local uname = held and held.uname

    -- Case F: a Petrol Can at the fuel cap, facing it (the client also had the player looking at it) pours into the
    -- tank; it comes before the trunk, as some caps sit at the rear
    local capLx, capLy, capLz = vlogic.fuelCapOffset(capX, capY, capZ)
    if capLx then
        local fixedX, fixedY, fixedZ = vlogic.fixedFuelCapOffset(getElementModel(vehicle))
        if fixedX then
            capLx, capLy, capLz = fixedX, fixedY, fixedZ
        end
    end
    -- Case J: the nozzle of an airfield's jet fuel pump at the fuel cap (server/jetpumps.lua) pumps jet fuel in while
    -- the key is held, the pump powered and stocked; a petrol tank refuses it
    local jetPump = not held and jetNozzleOf(player)
    if
        jetPump
        and capLx
        and atFuelCap(player, vehicle, capLx, capLy, capLz, vlogic.FUEL_CAP_HOLD_REACH, vlogic.FUEL_CAP_FACE_DEG)
    then
        local function refused(code, text)
            log.event("vehicle.refuelRefused", vehicleLine(vehicle, { player = player, ok = false, code = code }))
            return toast(player, text)
        end
        if vlogic.fuelKind(vt and vt.model or getElementModel(vehicle)) ~= "jet" then
            return refused("PETROL_ONLY", lang.textFor(player, "vehicles.fuel.petrolOnly"))
        end
        local maxFuel = vt and vt.maxFuel or 60.0
        if inf.fuel >= maxFuel then
            return toast(player, "TANKFULL")
        end
        if not jetPumpPowered(jetPump) then
            return refused("PUMP_UNPOWERED", lang.textFor(player, "vehicles.fuel.pumpNoPower"))
        end
        if jetPumpStock(jetPump) <= 0 then
            return refused("PUMP_EMPTY", "EMPTY")
        end
        cancelHoldAction(player)
        setPedAnimation(player, "PED", "DRIVE_BOAT", -1, true, false, false, false)
        local total = math.min(jetPumpStock(jetPump), maxFuel - inf.fuel)
        local ms = math.max(500, math.ceil(total / jetLogic.LITRES_PER_TICK) * jetLogic.TICK_MS)
        triggerClientEvent(player, "vehicleHoldStarted", player, lang.textFor(player, "vehicles.fuel.refuelling"), ms)
        activeActions[player] = {
            actionType = "jetrefuel",
            vehicle = vehicle,
            timer = setTimer(jetRefuelTick, jetLogic.TICK_MS, 0, player),
            pump = jetPump,
            maxFuel = maxFuel,
            poured = 0,
            cap = { capLx, capLy, capLz },
            onCancel = commitJetRefuel,
        }
        return
    end

    if
        uname == "GasCan"
        and capLx
        and atFuelCap(player, vehicle, capLx, capLy, capLz, vlogic.FUEL_CAP_HOLD_REACH, vlogic.FUEL_CAP_FACE_DEG)
    then
        -- a turbine aircraft burns jet fuel: the Petrol Can's petrol never goes in
        if vlogic.fuelKind(vt and vt.model or getElementModel(vehicle)) == "jet" then
            log.event(
                "vehicle.refuelRefused",
                vehicleLine(vehicle, { player = player, ok = false, code = "JET_FUEL_ONLY" })
            )
            return toast(player, lang.textFor(player, "vehicles.fuel.jetOnly"))
        end
        local maxFuel = vt and vt.maxFuel or 60.0
        if inf.fuel >= maxFuel then
            return toast(player, "TANKFULL")
        end
        local canFuel = tonumber(held.data and held.data.amount) or 20.0
        if canFuel <= 0 then
            return toast(player, "EMPTY")
        end
        cancelHoldAction(player)
        setPedAnimation(player, "PED", "DRIVE_BOAT", -1, true, false, false, false)
        local total = math.min(canFuel, maxFuel - inf.fuel)
        local ms = math.max(500, math.ceil(total / REFUEL_LITRES_PER_TICK) * REFUEL_TICK_MS)
        triggerClientEvent(player, "vehicleHoldStarted", player, lang.textFor(player, "vehicles.fuel.refuelling"), ms)
        -- the petrol moves a tick at a time while the key is held; letting go keeps what has poured so far
        local timer = setTimer(refuelTick, REFUEL_TICK_MS, 0, player)
        activeActions[player] = {
            actionType = "refuel",
            vehicle = vehicle,
            timer = timer,
            canId = held.id,
            maxFuel = maxFuel,
            canLeft = canFuel,
            poured = 0,
            cap = { capLx, capLy, capLz },
            onCancel = commitRefuel,
        }
        return
    end

    -- a part that does not fit at the rear is carried cargo: it falls through to the trunk (Case 3)
    if bodySrv.isPart(uname) then
        local atTrunk = vlogic.isRear(angle) and not walkIn
        if not atTrunk or bodySrv.fits(player, vehicle, held) then
            return bodySrv.install(player, vehicle, held)
        end
    end

    -- Case W: the Welder's torch welds the nearest attached panel on (server/carmour.lua); the Welder itself has to
    -- be laid down first; an Angle Grinder grinds a welded panel off, pass by pass; a Crowbar pries an attached,
    -- unwelded panel off before it reaches for the door's lock
    if carmourSrv.hasTorch(player) then
        return carmourSrv.weld(player, vehicle)
    end
    if uname == "Welder" and carmourSrv.hasSlots(vehicle) then
        return toast(player, "WELD_TORCH")
    end
    if uname == "Grinder" and carmourSrv.hasSlots(vehicle) then
        return carmourSrv.grind(player, vehicle)
    end
    if uname == "Crowbar" and carmourSrv.canPry(player, vehicle) then
        return carmourSrv.pry(player, vehicle)
    end
    if uname == "Crowbar" and not atDoor and carmourSrv.weldedNear(player, vehicle) then
        return toast(player, "PRY_WELDED")
    end

    -- Case G: a Gas Bottle in hand goes onto a free A-frame mount of a trailer, empty hands take one off
    if vt and vt.trailer and vt.door and (uname == "GasBottle" or not held) then
        local mlx, mly = toLocal(getElementMatrix(vehicle), px, py, pz)
        local mount = vlogic.nearGasMount(mlx, mly)
        if mount then
            return gasSrv.interact(player, vehicle, mount, held or nil)
        end
    end

    -- Case T: a Tow Bar goes onto the rear, a Rope is tied to a hitch at the rear, then to another vehicle's front
    if towSrv.interact(player, vehicle, held, angle) then
        return
    end

    -- Wheels need a tyre wrench in hand; a replacement wheel is laid beside the vehicle.
    -- (at the rear it falls through to the trunk, Case 3)
    if wheels.isWheel(uname) and not vlogic.isRear(angle) then
        -- only the vehicle's own wheel style fits: a wheel of another style is refused here, in the hand
        local stem = wheels.styleFor(getElementModel(vehicle), getVehicleType(vehicle) == "Automobile")
        if not wheels.fitsStyle(uname, stem) then
            log.event(
                "vehicle.wheelRefused",
                vehicleLine(vehicle, { player = player, ok = false, code = "WRONG_STYLE", uname = uname })
            )
            return toast(player, lang.formatFor(player, "vehicles.wheel.takes", lang.itemName("Wheel" .. stem, player)))
        end
        return toast(player, "WHEEL_LAY")
    end
    if uname == "Wrench" then
        local function refuse(code, message)
            log.event("vehicle.wheelRefused", vehicleLine(vehicle, { player = player, ok = false, code = code }))
            toast(player, message)
        end
        if activeActions[player] or bodySrv.busy(vehicle) then
            return refuse("BUSY", lang.textFor(player, "vehicles.general.finishFirst"))
        end
        if getPedOccupiedVehicle(player) then
            return refuse("IN_VEHICLE", lang.textFor(player, "vehicles.general.getOutFirst"))
        end
        if vlogic.isFront(angle) or vlogic.isRear(angle) then
            return refuse("WHEEL_REACH", lang.textFor(player, "vehicles.wheel.standBeside"))
        end
        local lx, ly = toLocal(getElementMatrix(vehicle), px, py, pz)
        local wheel = vlogic.nearestDamagedWheel(lx, ly, { 2, 2, 2, 2 })
        local positions = { { -1, 1 }, { -1, -1 }, { 1, 1 }, { 1, -1 } }
        local pos = positions[wheel]
        if (lx - pos[1]) ^ 2 + (ly - pos[2]) ^ 2 > 2.25 then
            return refuse("WHEEL_REACH", lang.textFor(player, "vehicles.wheel.standBeside"))
        end
        local tires = { getVehicleWheelStates(vehicle) }
        local removing = tires[wheel] ~= 2
        if not lugSrv then
            return refuse("UNAVAILABLE", lang.textFor(player, "vehicles.wheel.unavailable"))
        end
        lugSrv.begin(player, vehicle, wheel, removing, held, px, py, pz, tires)
        log.event(
            "vehicle.wheelStarted",
            vehicleLine(vehicle, { player = player, wheel = wheel, removing = removing, item_id = held.id })
        )
        return
    end

    -- Case 1a: Front, Headlight item replaces the first broken light (upstream core/item/headlight.pwn)
    if vlogic.isFront(angle) and uname == "Headlight" then
        local brokenLight = nil
        for light = 0, 3 do
            if getVehicleLightState(vehicle, light) ~= 0 then
                brokenLight = light
                break
            end
        end
        if not brokenLight then
            return
        end

        setVehicleLightState(vehicle, brokenLight, 0)
        inf.damage = bodySrv.snapshot(vehicle)
        db.exec("UPDATE vehicles SET damage = ? WHERE id = ?", { toJSON(inf.damage), inf.id })
        exports.items:destroyItem(held.id, player)
        toast(player, "REPAIRED")
        return
    end

    -- Case 1c: the bonnet (or the Maverick's cowl) of an unlocked vehicle opens and shuts with empty hands. A tap
    -- on a loose battery or a loose starter motor lifts that part into the hands. A Car Battery in hand
    -- goes into an empty slot loose.
    local atEngine = vlogic.atEngine(getElementModel(vehicle), px, py, vx, vy, vrz)
    if atEngine and inf.bay and (not held or uname == "Battery") then
        if inf.locked > 0 then
            return toast(player, coverCode(inf, "LOCKED"))
        end
        local gone = coverFixed(vehicle, inf) -- no cover, or the bonnet taken off: nothing to open or shut
        local open = engineReachable(vehicle)
        if not held then
            if open and bay.pickup(inf.batteryState, inf.starterState) then
                if activeActions[player] or not atBonnet(player, vehicle) then
                    return
                end
                return pickupLoose(player, vehicle)
            end
            if gone then
                return
            end
            if not open then
                local _, _, prz = getElementRotation(player)
                if not vlogic.facingVehicle(px, py, prz, vx, vy) then
                    return
                end
            end
            return setCoverOpen(vehicle, inf, not open)
        end
        if not open then
            return toast(player, coverCode(inf, "SHUT"))
        end
        if activeActions[player] or not atBonnet(player, vehicle) then
            return
        end
        return placeBattery(player, vehicle, held)
    end

    -- Case 1d: a Starter Motor in hand goes in loose into an empty starter slot
    if atEngine and inf.bay and inf.starterState ~= bay.NONE and uname == "StarterMotor" then
        if inf.locked > 0 then
            return toast(player, coverCode(inf, "LOCKED"))
        end
        if not engineReachable(vehicle) then
            return toast(player, coverCode(inf, "SHUT"))
        end
        if activeActions[player] or not atBonnet(player, vehicle) then
            return
        end
        return placeStarter(player, vehicle, held)
    end

    -- Case 1b: engine repair at the front. The bonnet only has to be open.
    local repairTool = uname == "Spanner" or uname == "Screwdriver" or uname == "Hammer" or uname == "Ratchet"
    if atEngine and repairTool then
        return startEngineRepair(player, vehicle, held)
    end

    -- Case 2: Driver-side interactions (Key, LocksmithKit, a Lock Pick Kit, a Screwdriver on a locked door)
    if atLock then
        if uname == "Key" then
            if inf.locked == vlogic.LOCK_OPEN and not hasLockable(vehicle, inf) then
                return toast(player, lang.textFor(player, "vehicles.lock.nothingLeft"))
            end
            local ok, err = vlogic.canUseKey(held.data, inf.keyCode)
            if not ok then
                return toast(player, err)
            end
            if inf.locked == vlogic.LOCK_OPEN and inf.lockGrade == vlogic.GRADE_BUSTED then
                return toast(player, "LOCKBUSTED")
            end
            lockwork.alarm.stop(vehicle) -- its own key quiets it
            if inf.locked > 0 then
                inf.locked = vlogic.LOCK_OPEN
                setVehicleLocked(vehicle, false)
                toast(player, "UNLOCKED")
            else
                inf.locked = inf.lockGrade == vlogic.GRADE_KIT and vlogic.LOCK_EXTERNAL or vlogic.LOCK_DEFAULT
                setVehicleLocked(vehicle, true)
                shutWalkInDoor(vehicle)
                toast(player, "LOCKED")
            end
            setElementData(vehicle, "vehicles.locked", inf.locked, "broadcast", "deny")
            db.exec("UPDATE vehicles SET locked = ? WHERE id = ?", { inf.locked, inf.id })
            local line = vehicleLine(vehicle, { player = player, locked = inf.locked, via = "key", item_id = held.id })
            log.event("vehicle.lockToggled", line)
            return
        end

        if uname == "LocksmithKit" or uname == "WheelLock" or uname == "ComboLockChain" then
            if not hasLockable(vehicle, inf) then
                return toast(player, lang.textFor(player, "vehicles.lock.nothingLeft"))
            end
            local doorless = vlogic.isDoorless(getElementModel(vehicle), vt and vt.notLockable)
            -- every vehicle has a key code now (its ignition's): a lock is fitted when a kit or a chain put it there.
            -- A Locksmith Kit cuts a new key over an old one; only a keypad or a chain already on stops it.
            local kitFitted = inf.lockGrade == vlogic.GRADE_KIT and (inf.keyCode or 0) ~= 0
            local fitted = (inf.keypad or "") ~= "" and 1 or 0
            if uname ~= "LocksmithKit" and kitFitted then
                fitted = inf.keyCode
            end
            local ready = uname == "ComboLockChain" and vlogic.lockCombo(held.data) or vlogic.lockCode(held.data)
            local ok, err = vlogic.canCraftKey(
                uname == "LocksmithKit" and 0 or inf.locked,
                uname,
                doorless,
                fitted,
                ready,
                inf.lockGrade
            )
            if not ok then
                return toast(player, err)
            end
            cancelHoldAction(player)
            setPedAnimation(player, "COP_AMBIENT", "COPBROWSE_LOOP", -1, true, false, false, false)
            local chained = uname == "WheelLock" or uname == "ComboLockChain"
            local label = chained and lang.textFor(player, "vehicles.lock.fittingChain")
                or lang.textFor(player, "vehicles.lock.craftingKey")
            triggerClientEvent(player, "vehicleHoldStarted", player, label, 3000)
            local timer = setTimer(function(p, veh, kitId)
                activeActions[p] = nil
                if not isElement(p) or not isElement(veh) then
                    return
                end
                setPedAnimation(p, nil)
                local cid = charId(p)
                if not cid then
                    return
                end
                -- the kit (or the lock and chain) has to be in the hand still: one dropped during the hold would
                -- otherwise stay there and a key come out of nothing
                local cur = exports.items:getHeld(p)
                if not cur or cur.id ~= kitId then
                    return
                end
                local vinf = info[veh]
                if not vinf then
                    return
                end
                -- another player may have keyed the vehicle during the hold
                local kitNow = vinf.lockGrade == vlogic.GRADE_KIT and (vinf.keyCode or 0) ~= 0
                if (vinf.keypad or "") ~= "" or (cur.uname ~= "LocksmithKit" and kitNow) then
                    return toast(p, "LOCKALREADY")
                end
                -- a Lock and Chain is used up and locks the vehicle to its padlock: a Combination one's code becomes
                -- the vehicle's keypad code (asked for on getting on), a keyed one's code its key code (the
                -- padlock's key, which the player already has, opens it)
                if cur.uname == "ComboLockChain" then
                    local combo = vlogic.lockCombo(cur.data)
                    if not combo then
                        return toast(p, "LOCKCHNOKEY")
                    end
                    return consumeHeld(p, kitId, "used", function(done, failCode)
                        local vi = isElement(veh) and info[veh]
                        if not done then
                            if vi then
                                local line =
                                    vehicleLine(veh, { player = p, via = "combolock", ok = false, code = failCode })
                                log.event("vehicle.lockToggled", line, "warn")
                            end
                            return isElement(p) and toast(p, failCode)
                        end
                        if vi then
                            vi.locked = vlogic.LOCK_EXTERNAL
                            vi.keypad = combo
                            setElementData(veh, "vehicles.combinationLock", true, "broadcast", "deny")
                            setVehicleLocked(veh, true)
                            setElementData(veh, "vehicles.locked", 1, "broadcast", "deny")
                            db.exec("UPDATE vehicles SET locked = 1, keypad_code = ? WHERE id = ?", { combo, vi.id })
                            local line =
                                vehicleLine(veh, { player = p, locked = 1, via = "combolock", item_id = kitId })
                            log.event("vehicle.lockToggled", line)
                            toast(p, "LOCKCHN_COMBO:" .. combo)
                        end
                    end)
                end
                if cur.uname == "WheelLock" then
                    local chainCode = vlogic.lockCode(cur.data)
                    if not chainCode then
                        return toast(p, "LOCKCHNOKEY")
                    end
                    return consumeHeld(p, kitId, "used", function(done, failCode)
                        local vi = isElement(veh) and info[veh]
                        if not done then
                            if vi then
                                local line =
                                    vehicleLine(veh, { player = p, via = "lockchain", ok = false, code = failCode })
                                log.event("vehicle.lockToggled", line, "warn")
                            end
                            return isElement(p) and toast(p, failCode)
                        end
                        if vi then
                            vi.locked = vlogic.LOCK_EXTERNAL
                            vi.keyCode = chainCode
                            vi.lockGrade = vlogic.GRADE_KIT
                            setVehicleLocked(veh, true)
                            shutWalkInDoor(veh)
                            setElementData(veh, "vehicles.locked", 1, "broadcast", "deny")
                            db.exec(
                                "UPDATE vehicles SET locked = 1, lock_grade = 3, key_code = ? WHERE id = ?",
                                { chainCode, vi.id }
                            )
                            local line =
                                vehicleLine(veh, { player = p, locked = 1, via = "lockchain", item_id = kitId })
                            log.event("vehicle.lockToggled", line)
                        end
                        if isElement(p) then
                            toast(p, "LOCKCHN_LOCKED")
                        end
                    end)
                end
                local code = math.random(100000, 999999)
                local keyData = { code = code, model = vt and vt.model or 0 }
                -- The kit goes and the key arrives in one transaction (item_replace_held): the kit is never used
                -- up without a key. The vehicle is locked and given its code only once the key exists. (A callback
                -- handed to exports.items:destroyItem never runs: functions do not cross an export.)
                db.call("item_replace_held", { cid, kitId, "Key", toJSON(keyData) }, function(res, c)
                    local failCode = res and res.code or "DB_ERROR"
                    if not res or not res.ok then
                        local line = vehicleLine(c.v, { player = c.p, via = "locksmith", ok = false, code = failCode })
                        log.event("vehicle.keyCut", line, "warn")
                        if isElement(c.p) then
                            toast(c.p, failCode)
                        end
                        return
                    end
                    local newKeyId = res.payload.item_id
                    log.event("item.destroyed", {
                        player = c.p,
                        item_id = c.kitId,
                        uname = c.kitUname,
                        reason = "used",
                        ok = true,
                        code = "OK",
                        by = "vehicles",
                    })
                    log.event("item.created", {
                        player = c.p,
                        item_id = newKeyId,
                        uname = "Key",
                        source = "locksmith",
                        ok = true,
                        code = "OK",
                    })
                    triggerEvent("itemDestroyed", resourceRoot, c.kitId)
                    triggerEvent("itemCreated", resourceRoot, newKeyId)
                    local vi = isElement(c.v) and info[c.v]
                    if vi then
                        vi.locked = vlogic.LOCK_EXTERNAL
                        vi.keyCode = code
                        vi.lockGrade = vlogic.GRADE_KIT
                        setVehicleLocked(c.v, true)
                        shutWalkInDoor(c.v)
                        setElementData(c.v, "vehicles.locked", 1, "broadcast", "deny")
                        db.exec(
                            "UPDATE vehicles SET locked = 1, lock_grade = 3, key_code = ? WHERE id = ?",
                            { code, vi.id }
                        )
                        local line =
                            vehicleLine(c.v, { player = c.p, locked = 1, via = "locksmith", item_id = newKeyId })
                        log.event("vehicle.lockToggled", line)
                    end
                    if isElement(c.p) then
                        exports.items:setHeld(c.p, { id = newKeyId, uname = "Key", hp = 5, data = keyData })
                        toast(c.p, "KEY_CRAFTED")
                    end
                end, { p = p, v = veh, kitId = kitId, kitUname = cur.uname })
            end, 3000, 1, player, vehicle, held.id)
            activeActions[player] = { actionType = "locksmith", vehicle = vehicle, timer = timer }
            return
        end

        -- a keypad goes on a walk-in trailer's door only: on a vehicle with a cab it would keep the cab locked too
        if walkIn and vt.trailer and (uname == "Keypad" or uname == "AdvancedKeypad") then
            if inf.keypad then
                return toast(player, "KEYPAD_ALREADY")
            end
            cancelHoldAction(player)
            setPedAnimation(player, "COP_AMBIENT", "COPBROWSE_LOOP", -1, true, false, false, false)
            local ms = exports.character:skillTimeModifier(player, KEYPAD_HOLD_MS, "Construction")
            triggerClientEvent(
                player,
                "vehicleHoldStarted",
                player,
                lang.textFor(player, "vehicles.lock.installingKeypad"),
                ms
            )
            local timer = setTimer(function(p, veh, kitId)
                activeActions[p] = nil
                if not isElement(p) or not isElement(veh) then
                    return
                end
                setPedAnimation(p, nil)
                local vinf = info[veh]
                local cur = exports.items:getHeld(p)
                if not vinf or vinf.keypad or not cur or cur.id ~= kitId or not nearDoorOf(p, veh) then
                    return
                end
                vinf.keypad = ""
                db.exec("UPDATE vehicles SET keypad_code = '' WHERE id = ?", { vinf.id })
                exports.items:destroyItem(kitId, p)
                exports.character:gainSkill(p, "Construction")
                log.event("vehicle.keypadInstalled", vehicleLine(veh, { player = p, item_id = kitId }))
                pendingKeypad[p] = veh
                triggerClientEvent(p, "vehicleKeypadOpened", p, veh, true)
            end, ms, 1, player, vehicle, held.id)
            activeActions[player] = { actionType = "keypad", vehicle = vehicle, timer = timer }
            return
        end

        if vlogic.PICK_TOOLS[uname] then
            if carmourSrv.armoured(vehicle) then
                return toast(player, "DOORARMOURED")
            end
            return lockwork.pick(player, vehicle, held, lang.textFor(player, "vehicles.lock.pickDoor"))
        end
        if uname == "Screwdriver" and inf.locked > 0 then
            if carmourSrv.armoured(vehicle) then
                return toast(player, "DOORARMOURED")
            end
            return lockwork.bust(player, vehicle, held, lang.textFor(player, "vehicles.lock.forceDoor"), "door")
        end
    end

    -- Case 3: Rear (Trunk)
    if vlogic.isRear(angle) and not walkIn then
        -- Reach the trunk from beside the vehicle, not while standing on a car.
        local contact = getPedContactElement(player)
        if isElement(contact) and getElementType(contact) == "vehicle" then
            return
        end
        local _, _, prz = getElementRotation(player)
        if getPedOccupiedVehicle(player) or not vlogic.facingVehicle(px, py, prz, vx, vy) then
            return
        end
        local lidGone = bootLidGone(vehicle)
        local trunkShut = inf.locked > 0 and inf.trunkGrade ~= vlogic.GRADE_BUSTED and not lidGone
        if vlogic.PICK_TOOLS[uname] and trunkShut then
            return lockwork.pick(player, vehicle, held, lang.textFor(player, "vehicles.lock.pickTrunk"))
        end
        if uname == "Screwdriver" and trunkShut then
            return lockwork.bust(player, vehicle, held, lang.textFor(player, "vehicles.lock.forceTrunk"), "trunk")
        end

        if trunkShut then
            return toast(player, "TRUNKLOCKED")
        end
        if not inf.containerId then
            return toast(player, "NO_TRUNK")
        end
        if inf.locked > 0 then
            log.event(
                "vehicle.lockBypassed",
                vehicleLine(vehicle, { player = player, locked = inf.locked, via = "missingBootLid" })
            )
        end
        -- the trunk stays open once opened, like the bonnet: empty hands shut an open one (unless someone is still
        -- looking in it), and a carried Wheel only goes into one already open
        local trunkOpen = getVehicleDoorOpenRatio(vehicle, 1) > 0.5
        if wheels.isWheel(uname) and not trunkOpen and not lidGone then
            return toast(player, "TRUNK_SHUT")
        end
        -- the interaction list's "Open trunk" entry (capX == "trunk_open") only ever opens: on an open lid it brings
        -- the window back instead of shutting it
        if not held and trunkOpen and capX ~= "trunk_open" then
            local viewers = exports.items:trunkViewers(vehicle)
            if viewers ~= 0 then
                log.event(
                    "vehicle.trunkClosed",
                    vehicleLine(vehicle, { player = player, ok = false, code = "TRUNK_IN_USE", viewers = viewers })
                )
                return toast(player, lang.textFor(player, "vehicles.trunk.occupied"))
            end
            setVehicleDoorOpenRatio(vehicle, 1, 0, 500)
            markUsed(vehicle)
            log.event("vehicle.trunkClosed", vehicleLine(vehicle, { player = player, ok = true, viewers = 0 }))
            return
        end
        setVehicleDoorOpenRatio(vehicle, 1, 1, 500)
        markUsed(vehicle)
        local tname = lang.formatFor(
            player,
            "vehicles.trunk.title",
            vt and vt.name or lang.textFor(player, "common.kind.vehicle")
        )
        exports.items:openTrunkContainer(player, vehicle, inf.containerId, tname, vt and vt.trunkSize or 40)
        return
    end

    -- Case 4: a Petrol Can anywhere but at the fuel cap (Case F) refuels nothing; at a pump the pump's own request
    -- fills the can, so the hint stays quiet there
    if uname == "GasCan" then
        for _, pump in ipairs(fuelPumps) do
            if getDistanceBetweenPoints3D(px, py, pz, pump.x, pump.y, pump.z) < PUMP_REACH then
                return
            end
        end
        log.event("vehicle.refuelRefused", vehicleLine(vehicle, { player = player, ok = false, code = "FUEL_CAP" }))
        return toast(player, lang.textFor(player, "vehicles.fuel.standAtCap"))
    end
end, { rate = 3 })

net.handler("holdActionCancelRequested", function(player)
    cancelHoldAction(player)
end, { rate = 5 })

-- The glovebox: the interact key from a front seat (driver or front passenger) opens the container in the dash.
net.handler("gloveboxOpenRequested", function(player)
    local vehicle = getPedOccupiedVehicle(player)
    local inf = vehicle and info[vehicle]
    if not inf or isPedDead(player) or getPedOccupiedVehicleSeat(player) > 1 then
        return
    end
    if not inf.gloveboxId then
        return toast(player, "NO_GLOVEBOX")
    end
    local vt = exports.data:vehicleType(inf.uname)
    markUsed(vehicle)
    local title = lang.formatFor(
        player,
        "vehicles.trunk.gloveboxTitle",
        vt and vt.name or lang.textFor(player, "common.kind.vehicle")
    )
    exports.items:openGlovebox(player, vehicle, inf.gloveboxId, title, vt and vt.glovebox or 4)
    log.event("vehicle.gloveboxOpened", vehicleLine(vehicle, { player = player, container_id = inf.gloveboxId }))
end, { rate = 3 })

-- closing the trunk window leaves the trunk itself open (an empty-handed tap at the rear shuts it, Case 3)
net.handler("trunkCloseRequested", function(player)
    exports.items:closeTrunk(player)
end, { rate = 3 })

addEventHandler("onVehicleEnter", resourceRoot, function(player, seat)
    markUsed(source)
    -- a driver getting in shuts a trunk left open, unless someone is still looking in it
    if seat == 0 and getVehicleDoorOpenRatio(source, 1) > 0 and exports.items:trunkViewers(source) == 0 then
        setVehicleDoorOpenRatio(source, 1, 0, 500)
    end
    publishBattery(source, info[source]) -- a parked battery drains unseen: the dashboard gets today's level
    -- the tutorial's own guide says what to do with this Bobcat
    local key = seat == 0
        and getElementData(player, "tutorial.active") ~= true
        and vlogic.repairTipKey(getElementHealth(source))
    if key then
        exports.ui:showTip(player, lang.textFor(player, key), false, 20000)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    cancelHoldAction(source)
end)

addEventHandler("onPlayerWasted", root, function()
    cancelHoldAction(source)
end)

local overlay
do
    local f = fileOpen("server/overlay.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    overlay = assert(loadstring(src, "=vehicles/server/overlay.lua"))()({ db = db })
end

addEventHandler("onResourceStart", resourceRoot, function()
    -- MTA starts the engine whenever a driver gets in, skipping the Y-key checks (battery, fuel, damage, starter wear):
    -- the engine only starts from engineToggleRequested
    setWorldSpecialPropertyEnabled("vehicle_engine_autostart", false)
    if not db.connect("vehicles") then
        return
    end
    overlay.start()
    types = loadTypes()
    for _, t in ipairs(types.list) do
        for property, value in pairs(t.handling or {}) do
            setModelHandling(t.model, property, value)
        end
    end
    db.settings(function(map)
        settings = map
        loadPoses(function(n, gone)
            log.event("vehicle.posesLoaded", { count = n, removed = gone })
            loadOrRoll()
        end)
        if isTimer(refillTimer) then
            killTimer(refillTimer)
        end
        refillTimer = setTimer(refillTick, setting("world.refill_interval_s", 300) * 1000, 0)
    end)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    local ok, err = pcall(saveHandoff) -- never in the way of the flush
    if not ok then
        util.log("vehicles", "error", "restart handoff failed: %s", tostring(err))
    end
    flushAll()
end)

setTimer(flushAll, FLUSH_MS, 0)
setTimer(tickSimulation, SIM_TICK_MS, 0)

-- Wreck destruction: wreck stays for 30s, then removed and deleted from MariaDB
addEventHandler("onVehicleExplode", resourceRoot, function()
    local i = info[source]
    if not i then
        return
    end
    local lost = destroyCargo(source) -- what was inside a walk-in trailer goes up with it
    towSrv.lost(source, "exploded")
    if not i.leftSpawn then
        coolPoint(i.spawnId)
    end
    -- the log line and the ghost wait for who caused it (server/blasts.lua); the wreck stays WRECK_MS anyway
    local wreck = source
    lockwork.blasts.exploded(wreck, i.id, i.uname, function(cause, fields)
        if not isElement(wreck) then
            return
        end
        fields.uname, fields.cargo = i.uname, lost or 0
        log.event("vehicle.exploded", vehicleLine(wreck, fields))
        if lockwork.ghosts then
            lockwork.ghosts.record(wreck, "exploded", cause)
        end
    end)
    local wx, wy, wz = getElementPosition(source)
    setTimer(function(v, id)
        db.exec("DELETE FROM vehicles WHERE id = ?", { id })
        logRemoval("exploded", id, i.uname, wx, wy, wz)
        if isElement(v) then
            log.event("vehicle.removed", vehicleLine(v, { uname = i.uname, reason = "exploded" }))
            forget(v)
            destroyElement(v)
        end
    end, WRECK_MS, 1, source, i.id)
end)

-- A vehicle fully under water (server/ground.lua) is sunk: it stays where it lies, is never retired as abandoned, and
-- leaves the fleet budget so the refill replaces it. Coming back up (salvaged, or a wrong answer) puts it back in.
local function setSunk(v, sunk, player)
    local i = info[v]
    if not i or i.sunk == sunk then
        return
    end
    i.sunk = sunk
    local _, _, z = getElementPosition(v)
    if sunk and not i.leftSpawn then
        i.leftSpawn = true -- its spawn point is free again, after the cooldown a destroyed vehicle's would get
        coolPoint(i.spawnId)
        db.exec("UPDATE vehicles SET sunk = 1, left_spawn = 1 WHERE id = ?", { i.id })
    else
        db.exec("UPDATE vehicles SET sunk = ? WHERE id = ?", { sunk and 1 or 0, i.id })
    end
    -- player: who marked it, nil for the server's own ground check (server/ground.lua)
    log.event(
        sunk and "vehicle.sunk" or "vehicle.surfaced",
        vehicleLine(v, { uname = i.uname, player = player, z = z })
    )
    if lockwork.ghosts then
        if sunk then
            lockwork.ghosts.record(v, "sunk")
        else
            lockwork.ghosts.surfaced(v)
        end
    end
end

-- Staff removal of one vehicle (the only way a sunk one goes): row, trunk and element, as when a wreck is cleared.
-- Returns the vehicle's id and type uname, or false when it is not one of ours.
function deleteVehicle(vehicle, actor)
    local i = info[vehicle]
    if not i then
        return false
    end
    local lost = destroyCargo(vehicle)
    if not i.leftSpawn then
        coolPoint(i.spawnId)
    end
    log.event(
        "vehicle.removed",
        vehicleLine(vehicle, { uname = i.uname, reason = "staff", actor = actor, sunk = i.sunk, cargo = lost or 0 })
    )
    local sx, sy, sz = getElementPosition(vehicle)
    db.exec("DELETE FROM vehicles WHERE id = ?", { i.id })
    logRemoval("staff", i.id, i.uname, sx, sy, sz, actor)
    forget(vehicle)
    destroyElement(vehicle)
    return i.id, i.uname
end

-- The vehicle with database id id, or false.
function getVehicleById(id)
    id = tonumber(id)
    for v, i in pairs(info) do
        if i.id == id and isElement(v) then
            return v
        end
    end
    return false
end

local function loadCarmour()
    local f = fileOpen("server/carmour.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local make = assert(loadstring(src, "=vehicles/server/carmour.lua"))()
    local ctx = { db = db, info = info, toast = toast, activeActions = activeActions, carmour = carmour }
    ctx.log, ctx.vehicleLine = log, vehicleLine
    ctx.place, ctx.geo, ctx.cancelHoldAction, ctx.breakLock = carmourPlace, carmourGeo, cancelHoldAction, breakDoorLock
    return make(ctx)
end

carmourSrv = loadCarmour()

-- a held defence attached where the player aims at a vehicle: the camera ray in the vehicle's frame
net.handler("carmourAttachRequested", function(player, vehicle, o, d)
    if isElement(vehicle) and getElementType(vehicle) == "vehicle" then
        carmourSrv.attach(player, vehicle, o, d)
    end
end, { rate = 4 })

-- empty hands take the torch off a Welder lying near; N or F away from a vehicle puts it back
net.handler("weldTorchGrabRequested", function(player, welderId)
    carmourSrv.grabTorch(player, welderId)
end, { rate = 4 })

net.handler("weldTorchStowRequested", function(player)
    carmourSrv.stowTorch(player)
end, { rate = 4 })

-- empty hands at a Gas Cylinder lying near a Welder hook it up to the Welder, or unhook it
net.handler("weldCylinderHookRequested", function(player, cylinderId)
    carmourSrv.hookCylinder(player, cylinderId)
end, { rate = 4 })

local function loadGasBottles()
    local f = fileOpen("server/gasbottles.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local make = assert(loadstring(src, "=vehicles/server/gasbottles.lua"))()
    local ctx = { db = db, info = info, toast = toast, activeActions = activeActions }
    ctx.cancelHoldAction, ctx.vlogic, ctx.toLocal = cancelHoldAction, vlogic, toLocal
    return make(ctx)
end

gasSrv = loadGasBottles()

-- server/towing.lua: Tow Bars and towing ropes
do
    local f = fileOpen("server/towing.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local make = assert(loadstring(src, "=vehicles/server/towing.lua"))()
    local ctx = { db = db, info = info, toast = toast, activeActions = activeActions, log = log }
    ctx.cancelHoldAction, ctx.vlogic, ctx.rope, ctx.toLocal = cancelHoldAction, vlogic, rope, toLocal
    ctx.vehicleLine, ctx.charId, ctx.markUsed = vehicleLine, charId, markUsed
    -- a fitted or removed bar changes the hitch of whoever drives the vehicle
    ctx.rebindTow = function(v)
        local driver = getVehicleController(v)
        if driver then
            unbindTow(driver)
            bindTow(driver, v)
        end
    end
    towSrv = make(ctx)
end

-- The interaction list's tow entries (client/towing.lua): "remove_towbar" at a vehicle's rear, "untie_rope" at either
-- end of a rope.
net.handler("vehicleTowActionRequested", function(player, vehicle, action)
    if not isElement(vehicle) or not info[vehicle] or isPedDead(player) or type(action) ~= "string" then
        return
    end
    local vt = exports.data:vehicleType(info[vehicle].uname)
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) > vlogic.maxReachDistance(vt and vt.size) then
        return
    end
    local _, _, vrz = getElementRotation(vehicle)
    towSrv.action(player, vehicle, action, vlogic.angleToVehicle(px, py, vx, vy, vrz))
end, { rate = 3 })

-- server/push.lua: pushing a vehicle by hand ("Push" / "Stop pushing" in the interaction list)
local pushSrv
do
    local f = fileOpen("shared/logic/push.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local plogic = assert(loadstring(src, "=vehicles/push.lua"))()
    f = fileOpen("server/push.lua", true)
    src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local make = assert(loadstring(src, "=vehicles/server/push.lua"))()
    pushSrv = make({
        info = info,
        vlogic = vlogic,
        plogic = plogic,
        log = log,
        vehicleLine = vehicleLine,
        isTowed = function(v)
            return towSrv.towed(v)
        end,
        markUsed = markUsed,
    })
end

net.handler("vehiclePushRequested", function(player, vehicle)
    if isElement(vehicle) and getElementType(vehicle) == "vehicle" and info[vehicle] then
        pushSrv.start(player, vehicle)
    end
end, { rate = 3 })

net.handler("vehiclePushEnded", function(player)
    pushSrv.stop(player, "ended")
end, { rate = 5 })

-- The gas on a trailer's A-frame mounts, { l = { gas = kg, hp = n }, r = ... } with a key per occupied mount (false
-- for a vehicle without mounts): what a stove or heater draws from
function getGasBottles(vehicle)
    return gasSrv.get(vehicle)
end

-- Explosives: the blast's damage to a vehicle's armour (panels first, then the walk-in door's hitpoint); the number
-- of panels it shed
function damageCarmour(vehicle, dmg)
    return carmourSrv.damage(vehicle, dmg)
end

-- true while at least one panel is welded on: the vehicle takes no damage and cannot blow up
function isArmoured(vehicle)
    return carmourSrv.armoured(vehicle)
end

function hasCarmourSlots(vehicle)
    return carmourSrv.hasSlots(vehicle)
end

function getVehicleDbId(vehicle)
    local i = info[vehicle]
    return i and i.id or false
end

function countVehicles()
    return count()
end

-- Resolves a /veh query (model id, uname, display name, or a unique prefix of either) to a vehicle type.
local function findType(query)
    local q = tostring(query):lower()
    local byModel = tonumber(q) and exports.data:vehicleTypeByModel(tonumber(q))
    if byModel then
        return byModel
    end
    local prefix = {}
    for _, uname in ipairs(exports.data:vehicleTypes()) do
        local t = exports.data:vehicleType(uname)
        local u, n = t.uname:lower(), (t.name or t.uname):lower()
        if u == q or n == q then
            return t
        end
        if u:sub(1, #q) == q or n:sub(1, #q) == q then
            prefix[#prefix + 1] = t
        end
    end
    if #prefix == 1 then
        return prefix[1]
    end
    return nil, #prefix > 1 and "AMBIGUOUS" or "UNKNOWN_TYPE"
end

-- Dev command support (/veh): a pristine persisted vehicle 5 m in front of the player. It is marked left_spawn so it
-- never blocks a spawn point and the abandoned-vehicle cleanup can retire it. Returns ok, uname | code; the DB result
-- is reported to the player in chat. opts (the staff vehicle manager's Spawn tab): fuel (0-1 of the tank), health,
-- locked, colors { a, b } (palette ids), warp (the player takes the driver seat), offset (places to the right, for a
-- row of them).
function spawnVehicle(player, query, opts)
    opts = type(opts) == "table" and opts or {}
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "PLAYER_ONLY"
    end
    if not types then
        return false, "NOT_READY"
    end
    -- opts.at: spawn in front of that player instead (staff spectating someone); chat and the log stay the caller's.
    local at = isElement(opts.at) and getElementType(opts.at) == "player" and opts.at or player
    if getElementInterior(at) ~= 0 or getElementDimension(at) ~= 0 then
        return false, "IN_INTERIOR"
    end
    local t, code = findType(query)
    if not t then
        return false, code
    end
    local px, py, pz = getElementPosition(at)
    local _, _, prz = getElementRotation(at)
    local rad = math.rad(prz)
    local side = (tonumber(opts.offset) or 0) * 4
    local health = math.max(vlogic.HEALTH_MIN, math.min(vlogic.HEALTH_MAX, tonumber(opts.health) or vlogic.HEALTH_MAX))
    local row = {
        type_uname = t.uname,
        model = t.model,
        x = px - math.sin(rad) * 5 + math.cos(rad) * side,
        y = py + math.cos(rad) * 5 + math.sin(rad) * side,
        z = pz + 0.5,
        rz = prz,
        health = health,
        fuel = (t.maxFuel or 0) * math.max(0, math.min(1, tonumber(opts.fuel) or 1)),
        locked = opts.locked and vlogic.LOCK_EXTERNAL or vlogic.LOCK_OPEN,
        battery = 100,
        battery_since = unixNow(),
        starter = starter.freshLife(math.random),
        left_spawn = 1,
    }
    local params = {
        nil,
        row.type_uname,
        row.model,
        row.x,
        row.y,
        row.z,
        row.rx or 0,
        row.ry or 0,
        row.rz,
        row.health,
        row.fuel,
        row.locked,
        nil,
        nil,
        nil,
        row.battery,
        row.battery_since,
        bay.TIGHT,
        nil,
        row.starter,
        bay.TIGHT,
        n = 21,
    }
    db.exec(INSERT_VEHICLE, params, function(ok, ctx, _, insertId)
        if not ok or not insertId then
            if isElement(player) then
                outputChatBox("[dev] veh: db error (see logs/scripts.log)", player, 120, 200, 255)
            end
            return
        end
        ctx.id = insertId
        db.exec("UPDATE vehicles SET left_spawn = 1 WHERE id = ?", { insertId })
        local v = create(ctx, true)
        if not v then
            return
        end
        local paint = type(opts.colors) == "table" and opts.colors or {}
        if tonumber(paint[1]) and tonumber(paint[2]) then
            setVehicleColor(v, tonumber(paint[1]), tonumber(paint[2]), 0, 0)
            local rgb = table.concat({ getVehicleColor(v, true) }, ",")
            db.exec("UPDATE vehicles SET colors = ? WHERE id = ?", { rgb, insertId })
        end
        if opts.warp and isElement(player) and not getPedOccupiedVehicle(player) then
            warpPedIntoVehicle(player, v, 0)
        end
        log.event("vehicle.spawnedByCommand", {
            actor = isElement(player) and player or "Console",
            vehicle_id = insertId,
            uname = ctx.type_uname,
            x = ctx.x,
            y = ctx.y,
            z = ctx.z,
        }, "warn")
        if isElement(player) then
            outputChatBox(("[dev] spawned %s id=%d"):format(ctx.type_uname, insertId), player, 120, 200, 255)
        end
    end, row)
    return true, t.uname
end

-- The tutorial's vehicle: a transient row (INSERT_TRANSIENT) in a private dimension, kept out of the flush, the budget
-- and the next start. spec = { uname, x, y, z, rz, dimension, health, fuel, damage = {panels, doors, lights, tires},
-- loot = { table, count }, owner = element }. vehicleTransientSpawned(owner) is raised on the vehicle once it exists
-- (an export cannot carry a callback); its trunk is stocked once the container row is in.
function spawnTransientVehicle(spec)
    local t = type(spec) == "table" and exports.data:vehicleType(spec.uname)
    if not t or not types then
        return false, t and "NOT_READY" or "UNKNOWN_TYPE"
    end
    local params = {
        t.uname,
        t.model,
        spec.x,
        spec.y,
        spec.z,
        spec.rz or 0,
        spec.health or vlogic.HEALTH_MAX,
        math.min(tonumber(spec.fuel) or 0, t.maxFuel or 0),
        spec.damage and toJSON(spec.damage, true):sub(2, -2) or nil,
        unixNow(),
        starter.freshLife(math.random),
        n = 11,
    }
    db.exec(INSERT_TRANSIENT, params, function(ok, _, _, insertId)
        if not ok or not insertId then
            return util.log("vehicles", "warn", "transient %s not inserted", t.uname)
        end
        local row = {
            id = insertId,
            type_uname = t.uname,
            model = t.model,
            x = spec.x,
            y = spec.y,
            z = spec.z,
            rz = spec.rz or 0,
            health = params[7],
            fuel = params[8],
            locked = 0,
            damage = params[9],
            battery = 100,
            battery_since = params[10],
            starter = params[11],
            left_spawn = 1,
            transient = true,
        }
        local v = create(row, true)
        if not v then
            return db.exec("DELETE FROM vehicles WHERE id = ?", { insertId })
        end
        setElementDimension(v, tonumber(spec.dimension) or 0)
        log.event("vehicle.spawnedTransient", vehicleLine(v, { uname = t.uname, dim = spec.dimension }))
        local loot, tries = spec.loot, 0
        if loot then
            -- the trunk's container row is inserted by create(); wait for its id
            local function stock()
                tries = tries + 1
                if not isElement(v) or not info[v] then
                    return
                end
                if info[v].containerId then
                    return exports.loot:stockVehicleContainer(info[v].containerId, loot[1], loot[2])
                end
                if tries < 20 then
                    setTimer(stock, 250, 1)
                end
            end
            stock()
        end
        triggerEvent("vehicleTransientSpawned", v, spec.owner)
    end, spec)
    return true
end

-- Removes a transient vehicle, its row and (by cascade) its trunk and glovebox.
function destroyTransientVehicle(vehicle)
    local i = isElement(vehicle) and info[vehicle]
    if not i or not i.transient then
        return false
    end
    db.exec("DELETE FROM vehicles WHERE id = ? AND transient = 1", { i.id })
    log.event("vehicle.removed", vehicleLine(vehicle, { uname = i.uname, reason = "tutorial" }))
    forget(vehicle)
    destroyElement(vehicle)
    return true
end

function getVehicleIgnitionState(vehicle)
    local i = info[vehicle]
    if not i then
        return false
    elseif i.ignition == lockwork.ign.HOTWIRED then
        return "hotwired"
    elseif i.ignition == lockwork.ign.BUSTED then
        return "forced"
    end
    return "intact"
end

function getVehicleFuel(vehicle)
    local i = info[vehicle]
    return i and i.fuel or 0
end

function setVehicleFuel(vehicle, amount)
    local i = info[vehicle]
    if i and isElement(vehicle) then
        i.fuel = math.max(0, tonumber(amount) or 0)
        setElementData(vehicle, "vehicles.fuel", i.fuel, "broadcast", "deny")
        return true
    end
    return false
end

function getVehicleLockState(vehicle)
    local i = info[vehicle]
    return i and i.locked or 0
end

function setVehicleLockState(vehicle, stateVal)
    local i = info[vehicle]
    if i and isElement(vehicle) then
        i.locked = tonumber(stateVal) or 0
        setVehicleLocked(vehicle, i.locked > 0)
        setElementData(vehicle, "vehicles.locked", i.locked, "broadcast", "deny")
        return true
    end
    return false
end

function getVehicleKeyCode(vehicle)
    local i = info[vehicle]
    return i and i.keyCode or false
end

function setVehicleKeyCode(vehicle, code)
    local i = info[vehicle]
    if i and isElement(vehicle) then
        i.keyCode = tonumber(code) or nil
        return true
    end
    return false
end

function getVehicleContainerId(vehicle)
    local i = info[vehicle]
    return i and i.containerId or false
end

-- The staff vehicle manager (staff/server/vehicles.lua): what it lists, shows and changes lives in info[v].
local function staffRow(v, i)
    local x, y, z = getElementPosition(v)
    local driver = getVehicleOccupant(v, 0)
    local occupants = 0
    for _ in pairs(getVehicleOccupants(v) or {}) do
        occupants = occupants + 1
    end
    local level = i.bay and batteryLevel(i)
    return {
        id = i.id,
        uname = i.uname,
        x = x,
        y = y,
        z = z,
        int = getElementInterior(v),
        dim = getElementDimension(v),
        health = getElementHealth(v),
        fuel = i.fuel,
        locked = i.locked,
        key = i.keyCode ~= nil,
        keypad = i.keypad ~= nil,
        driver = driver and getPlayerName(driver) or false,
        occupants = occupants,
        blown = isVehicleBlown(v),
        sunk = i.sunk == true,
        leftSpawn = i.leftSpawn == true,
        spawnId = i.spawnId or false,
        transient = i.transient == true,
        touched = i.touched == true,
        battery = level and math.floor(level + 0.5) or false,
        armoured = carmourSrv.armoured(v) == true,
        towbar = i.towbar == true,
        trailer = i.trailerId or false,
    }
end

-- One row per vehicle of the fleet (never a key or keypad code, only whether one is fitted).
function getFleetSnapshot()
    local out = {}
    for v, i in pairs(info) do
        if isElement(v) then
            out[#out + 1] = staffRow(v, i)
        end
    end
    return out
end

-- A vehicle's row plus its engine bay, body and cargo containers; false when it is not one of ours.
function getVehicleDetail(vehicle)
    local i = isElement(vehicle) and info[vehicle]
    if not i then
        return false
    end
    local d = staffRow(vehicle, i)
    d.bay = i.bay == true
    d.batteryState, d.starterState = i.batteryState, i.starterState
    d.starter = i.starter or false
    d.engine = getVehicleEngineState(vehicle)
    d.frozen = isElementFrozen(vehicle)
    d.damage = bodySrv.snapshot(vehicle)
    d.gas = gasSrv.get(vehicle) or false
    d.containerId, d.gloveboxId = i.containerId or false, i.gloveboxId or false
    d.colors = table.concat({ getVehicleColor(vehicle) }, " ")
    return d
end

-- Staff repair: body, tyres and lights whole again, health at the cap. A wreck stays one. Returns ok, code.
function repairVehicle(vehicle, actor)
    local i = isElement(vehicle) and info[vehicle]
    if not i then
        return false, "NOT_OURS"
    end
    if isVehicleBlown(vehicle) then
        return false, "WRECK"
    end
    -- a wheel taken off stays hidden on every client until it is shown again, as fitting one does
    local before = { getVehicleWheelStates(vehicle) }
    fixVehicle(vehicle)
    for wheel = 1, 4 do
        if before[wheel] == 2 then
            triggerClientEvent(root, "vehicleWheelInstalled", vehicle, wheel)
        end
    end
    setElementHealth(vehicle, vlogic.HEALTH_MAX)
    updateWheelFreeze(vehicle)
    log.event("vehicle.repairedByStaff", vehicleLine(vehicle, { uname = i.uname, actor = actor }))
    return true
end

-- Staff: a full battery, bolted tight (one is fitted when the bay is empty). Returns ok, code.
function chargeVehicleBattery(vehicle, actor)
    local i = isElement(vehicle) and info[vehicle]
    if not i then
        return false, "NOT_OURS"
    end
    if not i.bay then
        return false, "NO_BAY"
    end
    i.battery, i.batterySince, i.batteryState = 100, unixNow(), bay.TIGHT
    publishBattery(vehicle, i)
    publishBayState(i)
    db.exec("UPDATE vehicles SET battery = ?, battery_since = ?, battery_state = ? WHERE id = ?", {
        i.battery,
        i.batterySince,
        i.batteryState,
        i.id,
    })
    log.event("vehicle.batteryChargedByStaff", vehicleLine(vehicle, { uname = i.uname, actor = actor }))
    return true
end

-- Staff: a fresh starter motor, bolted tight. Returns ok, code.
function renewVehicleStarter(vehicle, actor)
    local i = isElement(vehicle) and info[vehicle]
    if not i then
        return false, "NOT_OURS"
    end
    if not i.bay or i.starterState == bay.NONE then
        return false, "NO_STARTER"
    end
    i.starter, i.starterState = starter.freshLife(math.random), bay.TIGHT
    publishBayState(i)
    db.exec("UPDATE vehicles SET starter = ?, starter_state = ? WHERE id = ?", { i.starter, i.starterState, i.id })
    log.event("vehicle.starterRenewedByStaff", vehicleLine(vehicle, { uname = i.uname, actor = actor }))
    return true
end

-- Staff: the cut key, the lock and chain and the keypad all go, and the vehicle is left open.
function removeVehicleLocks(vehicle, actor)
    if not isElement(vehicle) or not info[vehicle] then
        return false
    end
    breakDoorLock(vehicle, actor, "staff")
    return true
end

-- Tops the fleet up to the stored carrying capacity. One-shot: the five-minute refill stays paced.
-- Returns false when a roll or refill is already running. The count lands in vehicle.filledToCap.
function fillToCap()
    if rolling or refilling or not types then
        return false
    end
    refilling = true
    local total = 0
    local function step()
        db.query(SELECT_BUDGET, {}, function(brows)
            local b = brows and brows[1]
            local cap = b and tonumber(b.cap) or 0
            local alive = b and tonumber(b.alive) or 0
            local need = cap - alive
            if not b or need <= 0 then
                refilling = false
                log.event("vehicle.filledToCap", { cap = cap, alive = alive, spawned = total })
                return
            end
            spawnBatch(need, true, function(n)
                total = total + n
                if n <= 0 then
                    refilling = false
                    log.event("vehicle.filledToCap", { cap = cap, alive = alive, spawned = total, short = need })
                    return
                end
                step()
            end)
        end)
    end
    step()
    return true
end

function respawnAll()
    if rolling then
        return false
    end
    local destroyed = 0
    for v in pairs(info) do
        if isElement(v) then
            destroyElement(v)
            destroyed = destroyed + 1
        end
    end
    log.event("vehicle.removed", { reason = "staff", count = destroyed })
    logRemoval("staff", nil, nil, nil, nil, nil, nil, destroyed)
    info = {}
    -- the dev reset: every point is free again and the roll writes a fresh budget row
    db.exec("DELETE FROM vehicle_spawn_state", {})
    db.exec("DELETE FROM vehicles", {}, function(ok)
        if ok then
            rollAll()
        end
    end)
    return true
end

-- server/radio.lua: the vehicle's radio set
do
    local f = fileOpen("server/radio.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    radioSrv = assert(loadstring(src, "=vehicles/radio_server.lua"))()({
        db = db,
        util = util,
        batteryLevel = batteryLevel,
        infoOf = function(v)
            return info[v]
        end,
    })
end

-- Shares the roadside action/cancellation lifecycle; the item and saved panel change commit together.
do
    local f = fileOpen("shared/logic/bodyparts.lua", true)
    local logic = fileRead(f, fileGetSize(f))
    fileClose(f)
    local bp = assert(loadstring(logic, "=vehicles/bodyparts_logic.lua"))()
    f = fileOpen("server/bodyparts.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local ctx = { bp = bp, db = db, util = util, info = info, activeActions = activeActions }
    ctx.log, ctx.vehicleLine, ctx.hubPose = log, vehicleLine, lockwork.hubs.pose
    ctx.cancel, ctx.toLocal, ctx.toWorld, ctx.toast = cancelHoldAction, toLocal, toWorld, toast
    bodySrv = assert(loadstring(src, "=vehicles/bodyparts.lua"))()(ctx)
end

do
    local f = fileOpen("server/alarm.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    lockwork.alarm = assert(loadstring(src, "=vehicles/alarm_server.lua"))()({
        ign = lockwork.ign,
        info = info,
        log = log,
        vehicleLine = vehicleLine,
        batteryLevel = batteryLevel,
        batteryConnected = batteryConnected,
    })
    f = fileOpen("server/ignition.lua", true)
    src = fileRead(f, fileGetSize(f))
    fileClose(f)
    lockwork.ignition = assert(loadstring(src, "=vehicles/ignition_server.lua"))()({
        ign = lockwork.ign,
        vlogic = vlogic,
        alarm = lockwork.alarm,
        setAcc = setAcc,
        db = db,
        net = net,
        log = log,
        lang = lang,
        info = info,
        toast = toast,
        vehicleLine = vehicleLine,
        engineCranked = engineCranked,
        startEngine = lockwork.startEngine,
        sparkDrain = lockwork.sparkDrain,
    })
end

-- who blew a vehicle up, and the chain it was in (server/blasts.lua)
do
    local f = fileOpen("server/blasts.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    lockwork.blasts = assert(loadstring(src, "=vehicles/blasts_server.lua"))()({ net = net, log = log })
end

-- ghosts of lost keyed vehicles (server/ghosts.lua)
do
    local f = fileOpen("server/ghosts.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    lockwork.ghosts = assert(loadstring(src, "=vehicles/ghosts_server.lua"))()({
        db = db,
        net = net,
        log = log,
        info = info,
    })
end

do
    local f = fileOpen("shared/logic/lugnuts.lua", true)
    local logic = fileRead(f, fileGetSize(f))
    fileClose(f)
    local rules = assert(loadstring(logic, "=vehicles/lugnuts.lua"))()
    f = fileOpen("server/lugnuts.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    lugSrv = assert(loadstring(src, "=vehicles/lugnuts_server.lua"))()({
        lug = rules,
        wheels = wheels,
        log = log,
        vehicleLine = vehicleLine,
        db = db,
        info = info,
        activeActions = activeActions,
        cancel = cancelHoldAction,
        toast = toast,
        lang = lang,
        net = net,
        updateWheelFreeze = updateWheelFreeze,
        lugCount = vlogic.lugNutCount,
        snapshot = function(vehicle)
            return bodySrv.snapshot(vehicle)
        end,
    })
end

-- Under-map rescue: the server tests its vehicle positions against its own copy of the world (server/ground.lua)
do
    local f = fileOpen("server/ground.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    assert(loadstring(src, "=vehicles/server/ground.lua"))()({
        info = info,
        geom = assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))(),
        log = log,
        net = net,
        vehicleLine = vehicleLine,
        setSunk = setSunk,
        wreckHealth = vlogic.HEALTH_MIN,
        dropAgain = lockwork.hubs.dropAgain,
        isTowed = function(v)
            return towSrv.towed(v)
        end,
        isRoped = function(v)
            return towSrv.roped(v)
        end,
    })
end

-- Aircraft whose pilot staff teleported out stay frozen in the air until a driver is back (server/airhold.lua)
do
    local f = fileOpen("server/airhold.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    assert(loadstring(src, "=vehicles/server/airhold.lua"))()({
        info = info,
        log = log,
        vehicleLine = vehicleLine,
        holdMs = AIRCRAFT_HANDOFF_HOLD_MS,
    })
end

-- The vehicle of a player watching a replay of their own character (/replay show), held and let go
-- (server/replayhold.lua)
do
    local f = fileOpen("server/replayhold.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    assert(loadstring(src, "=vehicles/server/replayhold.lua"))()({
        info = info,
        log = log,
        vehicleLine = vehicleLine,
        holdMs = AIRCRAFT_HANDOFF_HOLD_MS,
    })
end

-- A player who drops while driving, flying or riding gets the seat back when they return; an aircraft in the air
-- waits for its pilot (server/dropseat.lua)
do
    local f = fileOpen("server/dropseat.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    assert(loadstring(src, "=vehicles/server/dropseat.lua"))()({
        db = db,
        info = info,
        log = log,
        vehicleLine = vehicleLine,
    })
end

-- Read all active pickup bed trunks together so saved, seeded and player-loaded cargo share one display.
do
    local pending = false
    setTimer(function()
        if pending then
            return
        end
        local trucks, ids, placeholders = {}, {}, {}
        for vehicle, record in pairs(info) do
            local id = tonumber(record.containerId)
            local vt = record.uname and exports.data:vehicleType(record.uname)
            if id and isElement(vehicle) and pickupBeds[getElementModel(vehicle)] and not (vt and vt.bedCovered) then
                trucks[id] = vehicle
                ids[#ids + 1] = id
                placeholders[#ids] = "?"
            end
        end
        if #ids == 0 then
            return
        end
        pending = true
        local sql = "SELECT container_id, type_uname FROM items WHERE container_id IN ("
            .. table.concat(placeholders, ",")
            .. ") ORDER BY id"
        if
            not db.query(sql, ids, function(rows)
                pending = false
                if not rows then
                    return
                end
                local loads = {}
                for _, row in ipairs(rows) do
                    local id = tonumber(row.container_id)
                    loads[id] = loads[id] or {}
                    table.insert(loads[id], row.type_uname)
                end
                for id, vehicle in pairs(trucks) do
                    local record = info[vehicle]
                    if record and tonumber(record.containerId) == id and isElement(vehicle) then
                        local load = loads[id] and table.concat(loads[id], ",") or false
                        if getElementData(vehicle, "vehicles.bedLoad") ~= load then
                            setElementData(vehicle, "vehicles.bedLoad", load, "broadcast", "deny")
                        end
                    end
                end
            end)
        then
            pending = false
        end
    end, 2000, 0)
end
