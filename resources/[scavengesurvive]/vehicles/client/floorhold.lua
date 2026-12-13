-- Floor hold: an empty vehicle does not drop through a floor this client has not loaded yet.
--
-- MTA holds an empty vehicle in place while GTA's own collision for its spot has not loaded
-- (CClientVehicle::StreamedInPulse asks HasCollisionBeenLoaded), but not while the MTA objects under it are missing:
-- its check for objects around the vehicle (ObjectsAroundPointLoaded) is commented out, and the one in
-- HandleWaitingForGroundToLoad only runs for the local player's own vehicle. Map floors made of objects (SA-MP and
-- port models, maps/shared/logic/placement.lua) go missing far more often than GTA's collision does:
-- engineRestreamWorld (world, definitive and house_shell call it as they start and stop) streams every vehicle and
-- every object out, and the streamer brings them back six a frame each, nearest first, so a car can come back before
-- the floor it stands on; a restart of maps or a model pack takes the objects away for a moment; walking up to a
-- base, its cars can stream in before its floor. On 2026-12-13 a `world` restart dropped Marazo's Bullet, BF400 and
-- Ranger through their base (SA-MP model 19497, an object) into the void, and the under-map rescue put them on its
-- roof.
--
-- This client freezes such a vehicle where it is, as MTA does while GTA's collision loads:
-- - one that streams in with nothing under it while an object around it has not streamed in yet, or within ARM_MS
--   of a resource starting or stopping;
-- - one that stood still and starts to drop with nothing under it on the same terms: it goes back to the pose it
--   stood in first.
-- It lets go once something is under it, once every object around it is in and no resource has started or stopped
-- for ARM_MS (the floor is really gone: it falls, and server/ground.lua deals with it), when someone gets in, it is
-- towed, pushed or attached, it streams out, or after HOLD_MS. A vehicle frozen already is left alone, and one on four
-- flat tyres stays frozen (server/main.lua updateWheelFreeze), as client/push.lua does. The vehicle's syncer reports
-- each hold for the log (vehicleFloorHeld, server/ground.lua).

local UNIT = 1 / 50 -- getElementVelocity is metres per 1/50 s
local STILL = 0.5 * UNIT -- slower than this, it is standing
local SETTLE_MS = 500 -- standing this long, its pose is the one it goes back to
local DROP = 1.0 * UNIT -- sinking faster than this from where it stood: the floor may be gone
local SLIDE = 2.0 * UNIT -- moving sideways faster than this, it was rammed, pushed or rolled, not dropped
local FORGET = 2.0 -- metres under its pose that it has dropped for real (its pose no longer counts)
local BELOW = 1.0 -- metres under its lowest point that something still holds it up
local OBJECTS_R = 150 -- metres around it an object not streamed in yet may be its floor
local ARM_MS = 20000 -- after a resource starts or stops, a missing floor is held without missing objects
local HOLD_MS = 30000
local TICK_MS = 50

local streamed = {} -- vehicle -> true while streamed in
local poses = {} -- vehicle -> { x, y, z, rx, ry, rz } where it stands
local stillSince = {} -- vehicle -> tick it stopped moving
local held = {} -- vehicle -> { at, why } while this client holds it
local armedUntil = 0

local function isEmpty(v)
    if getVehicleController(v) then
        return false
    end
    return next(getVehicleOccupants(v) or {}) == nil
end

-- Its hull below the water surface: a floating boat bobs, there is no floor to wait for.
local function afloat(v)
    local x, y, z = getElementPosition(v)
    local level = getWaterLevel(x, y, z)
    if not level then
        return false
    end
    local _, _, minZ = getElementBoundingBox(v)
    return minZ ~= nil and z + minZ < level
end

local function allFlat(v)
    local vehicleType = getVehicleType(v)
    if vehicleType == "Plane" or vehicleType == "Helicopter" then
        return false
    end
    local a, b, c, d = getVehicleWheelStates(v)
    return a == 2 and b == 2 and c == 2 and d == 2
end

local function holdable(v)
    return not isElementLocal(v) -- the ghosts (client/ghosts.lua)
        and getVehicleType(v) ~= "Train"
        and isEmpty(v)
        and not isElementAttached(v)
        and not getVehicleTowingVehicle(v)
        and not isRopeTowed(v)
        and not getElementData(v, "vehicles.pushedBy")
        and not afloat(v)
end

-- Something under it: rays straight down through its middle and four points near the corners of its footprint,
-- from half its height to BELOW under its lowest point.
local function floored(v)
    local minX, minY, minZ, maxX, maxY, maxZ = getElementBoundingBox(v)
    local m = getElementMatrix(v)
    if not minX or not m then
        return true -- cannot tell: leave it to GTA
    end
    local top, bottom = (minZ + maxZ) / 2, minZ - BELOW
    for _, p in ipairs({
        { 0, 0 },
        { minX * 0.7, minY * 0.7 },
        { maxX * 0.7, minY * 0.7 },
        { minX * 0.7, maxY * 0.7 },
        { maxX * 0.7, maxY * 0.7 },
    }) do
        local ox = m[4][1] + p[1] * m[1][1] + p[2] * m[2][1]
        local oy = m[4][2] + p[1] * m[1][2] + p[2] * m[2][2]
        local oz = m[4][3] + p[1] * m[1][3] + p[2] * m[2][3]
        if
            processLineOfSight(
                ox + top * m[3][1],
                oy + top * m[3][2],
                oz + top * m[3][3],
                ox + bottom * m[3][1],
                oy + bottom * m[3][2],
                oz + bottom * m[3][3],
                true,
                true,
                false,
                true,
                false,
                false,
                false,
                false,
                v
            )
        then
            return true
        end
    end
    return false
end

-- An object around it, in its dimension and interior, that this client has not streamed in (yet).
local function objectsMissing(v)
    local x, y, z = getElementPosition(v)
    local dim, int = getElementDimension(v), getElementInterior(v)
    for _, o in ipairs(getElementsWithinRange(x, y, z, OBJECTS_R, "object")) do
        local od = getElementDimension(o)
        if not isElementStreamedIn(o) and (od == dim or od == -1) and getElementInterior(o) == int then
            return true
        end
    end
    return false
end

local function waiting(v)
    return getTickCount() < armedUntil or objectsMissing(v)
end

local function hold(v, why, pose)
    if pose then
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementPosition(v, pose.x, pose.y, pose.z)
        setElementRotation(v, pose.rx, pose.ry, pose.rz, "ZXY")
    end
    setElementFrozen(v, true)
    held[v] = { at = getTickCount(), why = why }
end

local function release(v, how)
    local h = held[v]
    held[v] = nil
    stillSince[v] = nil
    if not h or not isElement(v) then
        return
    end
    if isElementFrozen(v) and not allFlat(v) then
        setElementFrozen(v, false)
    end
    if isElementSyncer(v) then
        triggerServerEvent("vehicleFloorHeld", localPlayer, v, getTickCount() - h.at, h.why, how)
    end
end

local function forget(v)
    streamed[v] = nil
    poses[v] = nil
    stillSince[v] = nil
end

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    streamed[source] = true
    poses[source] = nil
    stillSince[source] = nil
    if not held[source] and not isElementFrozen(source) and holdable(source) and not floored(source) then
        if waiting(source) then
            hold(source, "streamed")
        end
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    if held[source] then
        release(source, "streamed_out")
    end
    forget(source)
end)

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "vehicle" then
        held[source] = nil
        forget(source)
    end
end)

-- Any resource: a restream, a map or model pack coming or going takes floors away for a moment.
local function arm()
    armedUntil = getTickCount() + ARM_MS
end
addEventHandler("onClientResourceStart", root, arm)
addEventHandler("onClientResourceStop", root, arm)

setTimer(function()
    local now = getTickCount()
    for v in pairs(streamed) do
        if not isElement(v) then
            held[v] = nil
            forget(v)
        elseif held[v] then
            local h = held[v]
            if not isElementFrozen(v) then
                held[v] = nil -- someone else let it go
            elseif not holdable(v) then
                release(v, "taken")
            elseif floored(v) then
                release(v, "floor")
            elseif now - h.at >= HOLD_MS then
                release(v, "timeout")
            elseif not waiting(v) then
                release(v, "no_floor")
            end
        elseif not isElementFrozen(v) then
            local vx, vy, vz = getElementVelocity(v)
            local flat = vx * vx + vy * vy
            if flat + vz * vz < STILL * STILL then
                stillSince[v] = stillSince[v] or now
                if now - stillSince[v] >= SETTLE_MS then
                    local x, y, z = getElementPosition(v)
                    local rx, ry, rz = getElementRotation(v, "ZXY")
                    poses[v] = { x = x, y = y, z = z, rx = rx, ry = ry, rz = rz }
                end
            else
                stillSince[v] = nil
                local p = poses[v]
                if p then
                    local _, _, z = getElementPosition(v)
                    if flat >= SLIDE * SLIDE or z < p.z - FORGET then
                        poses[v] = nil
                    elseif vz < -DROP and z < p.z and holdable(v) and not floored(v) and waiting(v) then
                        hold(v, "dropped", p)
                    end
                end
            end
        end
    end
end, TICK_MS, 0)

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        streamed[v] = true
    end
end)
