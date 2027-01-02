-- Under-map rescue. A vehicle that falls through the world (spawned into a slope, or before its syncer's collision had
-- loaded) keeps that position on the server even after GTA puts the client's copy back on a road, so F on what the
-- player sees is refused (2026-11-15, Sandking #318 at z -93). Every SCAN_MS the server tests each empty vehicle it
-- has not yet seen standing on something against its own copy of the world (lib geom.lua, ml_sageom):
--   ok      a surface within BELOW metres under it, or a known gap in the server's parking-floor collision
--   sunk    fully under water: its top (TOP_ABOVE by size class over its origin) under the water surface, nothing
--           solid between it and that surface, and a bed under it; it stays there for staff to delete and the fleet
--           refill replaces it (ctx.setSunk); a later ok or rescue clears the mark
--   under   nothing at all under it, a surface over it: it goes back on the pose it last stood in when that is within
--           REST_XY of it and the server's world has a floor under that pose, and otherwise on the lowest surface
--           over it (the floor it fell through; the topmost one set Marazo's Bullet on the roof of the base it was
--           parked in, 2026-12-13, and a Mesa on the roof of the SF building whose ground floor holds its spawn),
--           unless water lies within WATER metres of it (a boat or a sinking car under a bridge must not be lifted
--           onto the bridge; GTA's water areas run on under the land along the coasts, so a car under the coastal
--           ground has water far above it)
--   hanging an empty aeroplane or helicopter with nothing within BELOW metres under it, land further down, no
--           water there and no client simulating it (the pilot bailed out and left: with no syncer it hung there
--           until someone came near, then fell on them, 2026-11-30). Seen so on two scans running, it has
--           crashed: it is set down as a wreck (ctx.wreckHealth: it will not start until it is repaired) on the
--           nearest flat, open spot for a rotor around the ground under it, or on that ground when there is none
--           (aircraftSpot). Past ±3000 (the rigs) it is left alone. A frozen one (airhold.lua, dropseat.lua) is held.
--   anything else (open sky over deep water) is left alone.
-- Main world only. While the server's world is not ready (lib geom.lua) nothing is tested.
--
-- Separately, once a second: GTA puts an empty vehicle that fell through the world on the nearest car path
-- node (the middle of the road; the node's XY, then the suspension drops it onto the surface). The syncer
-- reports that point and vehicle_flush would keep it, with left_spawn still 0 because the jump is under the
-- leave radius. The vehicle is put back on the pose create() stored. Driving, a hand push and a rope tow
-- rewrite that pose first, so where a player left it stays, and an unused car stays on its stall. A drop nearly
-- straight down out of a pose it stood in is not taken over until it stands again (a fall is not a place it was
-- left), and an empty vehicle that drops more than FALL metres so (within FLOOR_XY) out of the water goes back on
-- its pose when the server's world has a floor under it: a floor its syncer had not loaded (client/floorhold.lua
-- holds most of those on the client). After FLOOR_TRIES of those in FLOOR_WINDOW_MS it is left to fall: that floor
-- is gone on every client.
--
-- Past ±3000 the floor is streamed objects (the ocean rigs; createBuilding refuses those coordinates). A new
-- syncer whose objects have not loaded has no deck, and a helicopter falls through it, empty or with someone
-- in it (getting in used to drop the freeze and the park pose followed the slide). The deck it was left on,
-- above the water, is kept until it climbs away or flies clear. An empty one is frozen there. A drop under
-- that deck, occupied or not, is put back. A jump out of one that is still moving does not move the deck.
return function(ctx)
    local geom = ctx.geom
    local SCAN_MS = 10000
    local MOVED = 1.0 -- metres a vehicle may drift before its last "ok" stops counting
    local LIFT = 1.0 -- metres above the surface the vehicle is put back at
    local BELOW = 60
    local TOP = 1500
    local WATER = 10
    local BED = 200 -- how deep under a sunk vehicle the sea or lake bed is looked for
    local EAST_BEACH_GARAGE = 17679 -- lae2_bigblock
    local GARAGE_LEVEL_MIN_Z, GARAGE_LEVEL_MAX_Z = 33.5, 36.5
    -- how far a vehicle's highest point sits over its origin, by vehicle_types size; generous, so a vehicle half in
    -- the water is never called sunk
    local TOP_ABOVE = { small = 1.5, medium = 2.0, large = 3.0 }
    local PARK_SNAP = 8 -- metres of XY; the same distance create() uses when a stored row is already on a node
    local DRIVE_GRACE_MS = 3000 -- after someone gets out, the car is still braking; that stop is not a snap
    local SNAP_LOG_MS = 60000 -- a client that snaps again every second must not flood the log
    local OCEAN = 3000 -- createBuilding's limit; beyond it the world is objects a late syncer may not have yet
    local FALL = 3 -- metres under a settled pose that is a missing floor, not the suspension settling
    local STILL = 0.0004 -- getElementVelocity is metres per 1/50 s; this is 1 m/s, a parked vehicle
    local DECK_MIN_Z = 2 -- a rest under this is the sea; it must not become the deck a restart "saves"
    local DECK_R = 45 -- metres of XY that still count as the same rig
    local DECK_DROP = 8 -- metres under the deck that is a fall through it, not a lower platform
    local DECK_CLIMB = 20 -- metres over the deck that is a real takeoff
    local DECK_MS = 200 -- the 1 s park pass is too slow once the freeze is released and the syncer has no floor
    local FLOOR_XY = 3 -- metres of XY a fall through a missing floor may drift from the pose it stood in
    local REST_XY = 6 -- the same for one already under the world (it tumbles further on the way down)
    local FLOOR_TRIES, FLOOR_WINDOW_MS = 3, 600000
    local OVER_STEP = 3 -- metres per probe looking up from under the world for the lowest surface
    local HOLD_REPORT_M = 300 -- client/floorhold.lua: the reporter must have had the vehicle streamed in

    local verified = setmetatable({}, { __mode = "k" }) -- vehicle -> { x, y, z } of its last "ok"
    local sizes = {} -- type uname -> size class
    local putBack -- defined with the park pass below; the scan's rescue uses it too

    local function near(a, x, y, z)
        return a and math.abs(a.x - x) <= MOVED and math.abs(a.y - y) <= MOVED and math.abs(a.z - z) <= MOVED
    end

    local function empty(v)
        return next(getVehicleOccupants(v) or {}) == nil and not getVehicleTowingVehicle(v)
    end

    local function topAbove(v)
        local uname = ctx.info[v] and ctx.info[v].uname
        if uname and sizes[uname] == nil then
            local vt = exports.data:vehicleType(uname)
            sizes[uname] = type(vt) == "table" and vt.size or false
        end
        return TOP_ABOVE[uname and sizes[uname] or "medium"] or TOP_ABOVE.medium
    end

    local function sunk(v, x, y, z)
        local wz = geom.water(x, y)
        local top = z + topAbove(v)
        return wz ~= nil and wz > top and geom.clear(x, y, z, x, y, wz) == true and geom.below(x, y, z, 0, BED) ~= nil
    end

    local function verdict(v, x, y, z)
        if sunk(v, x, y, z) then
            return "sunk"
        end
        if geom.below(x, y, z, 0.5, BELOW) then
            return "ok"
        end
        -- Ground further down: it is over the world, not under it. Looking down from the sky for a surface over it
        -- found the abattoir interior floating at z 1014 and lifted WinFast's empty Maverick onto it (2026-12-06).
        if geom.below(x, y, z, 0.5, TOP) then
            return "unknown"
        end
        local surface, _, _, _, model = geom.below(x, y, TOP, 0, TOP - z - 0.5)
        -- Server rays can miss this drive-in level. A parked vehicle there would be lifted onto the roof.
        if model == EAST_BEACH_GARAGE and z >= GARAGE_LEVEL_MIN_Z and z <= GARAGE_LEVEL_MAX_Z then
            return "ok"
        end
        local wz = geom.water(x, y)
        if not surface or (wz and math.abs(wz - z) <= WATER) then
            return "unknown"
        end
        -- the floor it fell through: the lowest surface over it, looked for OVER_STEP metres at a time up to the top
        local from = z
        while from < surface - 0.5 do
            local to = math.min(from + OVER_STEP, surface)
            local hz = geom.below(x, y, to, 0, to - from)
            if hz then
                return "under", hz
            end
            from = to
        end
        return "under", surface
    end

    -- The pose it last stood in, when it fell nearly straight down from there (within `xy` metres) and the server's
    -- world has a floor under that pose. A pose written while it moved (a bail-out in flight) does not count.
    local function standing(v, x, y, z, xy)
        local i = ctx.info[v]
        local r = i and i.rest
        if not r or r.still == false or r.z <= z + FALL then
            return nil
        end
        local dx, dy = x - r.x, y - r.y
        if dx * dx + dy * dy > xy * xy then
            return nil
        end
        if geom.ready() and not geom.below(r.x, r.y, r.z, 0.5, FALL) then
            return nil
        end
        return r
    end

    -- One more put-back onto its pose, unless it had FLOOR_TRIES in FLOOR_WINDOW_MS: then the floor is gone on every
    -- client, and it is left to fall.
    local function floorTry(i)
        local now = getTickCount()
        local tries = i.floorFalls or {}
        for n = #tries, 1, -1 do
            if now - tries[n] > FLOOR_WINDOW_MS then
                table.remove(tries, n)
            end
        end
        i.floorFalls = tries
        if #tries >= FLOOR_TRIES then
            return false
        end
        tries[#tries + 1] = now
        return true
    end

    local function rescue(v, x, y, z, surface)
        if standing(v, x, y, z, REST_XY) and floorTry(ctx.info[v]) then
            putBack(v, ctx.info[v], x, y, z, "under_map")
            return
        end
        local _, _, rz = getElementRotation(v)
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementPosition(v, x, y, surface + LIFT)
        setElementRotation(v, 0, 0, rz)
        triggerEvent("vehicleRescued", v) -- the anticheat must not read the lift as a teleport by whoever stands near
        ctx.log.event(
            "vehicle.rescued",
            ctx.vehicleLine(v, { from_z = z, to_z = surface + LIFT, reason = "under_map" }),
            "warn"
        )
    end

    local hanging = setmetatable({}, { __mode = "k" }) -- aircraft -> { x, y, z } where the last scan saw it hang
    local AIRCRAFT = { Plane = true, Helicopter = true }

    -- An aircraft set down where it hung went down against a wall, and the rotor wrecked it the moment the engine
    -- started (WinFast's Maverick, 2026-12-10). The spot it is set on is flat and open for a rotor: rings every
    -- SPOT_STEP metres out to SPOT_R around the point under it, SPOT_ANGLES points a ring; at each the ground (looked
    -- for from SPOT_UP over the ground under the drop down SPOT_DOWN) has no water over it, ground within SPOT_LEVEL
    -- of it under eight points SPOT_RING metres around, nothing between the centre and those points at 1.5 m and 3 m,
    -- and nothing for SPOT_SKY metres straight up. The search found WinFast's helicopter its spot by hand that day.
    local SPOT_R, SPOT_STEP, SPOT_ANGLES = 120, 8, 12
    local SPOT_UP, SPOT_DOWN, SPOT_LEVEL, SPOT_RING, SPOT_SKY = 60, 200, 0.8, 9, 40
    local RING = {
        { SPOT_RING, 0 },
        { -SPOT_RING, 0 },
        { 0, SPOT_RING },
        { 0, -SPOT_RING },
        { 6, 6 },
        { 6, -6 },
        { -6, 6 },
        { -6, -6 },
    }

    local function openSpot(px, py, ground)
        local gz = geom.below(px, py, ground + SPOT_UP, 0, SPOT_DOWN)
        if not gz then
            return nil
        end
        local wz = geom.water(px, py)
        if wz and wz > gz then
            return nil
        end
        if geom.clear(px, py, gz + 1, px, py, gz + SPOT_SKY) ~= true then
            return nil
        end
        for _, d in ipairs(RING) do
            local ox, oy = px + d[1], py + d[2]
            local oz = geom.below(ox, oy, gz, SPOT_LEVEL, 2 * SPOT_LEVEL)
            if
                not oz
                or math.abs(oz - gz) > SPOT_LEVEL
                or geom.clear(px, py, gz + 1.5, ox, oy, gz + 1.5) ~= true
                or geom.clear(px, py, gz + 3, ox, oy, gz + 3) ~= true
            then
                return nil
            end
        end
        return gz
    end

    -- the nearest open spot for an aircraft around (x, y), whose ground is at `ground`: x, y, z of its ground or nil
    local function aircraftSpot(x, y, ground)
        for r = 0, SPOT_R, SPOT_STEP do
            local n = r == 0 and 1 or SPOT_ANGLES
            for k = 0, n - 1 do
                local a = (k / n) * 2 * math.pi
                local px, py = x + math.cos(a) * r, y + math.sin(a) * r
                local gz = openSpot(px, py, ground)
                if gz then
                    return px, py, gz
                end
            end
        end
        return nil
    end

    -- Puts an aircraft hanging at (x, y, z) down on an open spot near the ground under it (`surface`), or straight
    -- down on that ground when there is none within SPOT_R. wreck: a bail-out, set down as a wreck (ctx.wreckHealth:
    -- it will not start until it is repaired); without it the health stays (dropseat.lua: a pilot who never came back).
    local function setDown(v, x, y, z, surface, wreck, reason)
        local sx, sy, sz = aircraftSpot(x, y, surface)
        local found = sx ~= nil
        if not found then
            sx, sy, sz = x, y, surface
        end
        local _, _, rz = getElementRotation(v)
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementPosition(v, sx, sy, sz + LIFT)
        setElementRotation(v, 0, 0, rz)
        if wreck then
            setElementHealth(v, math.min(getElementHealth(v), ctx.wreckHealth))
        end
        setVehicleEngineState(v, false)
        local i = ctx.info[v]
        if i and i.rest then
            i.rest = { x = sx, y = sy, z = sz + LIFT, rx = 0, ry = 0, rz = rz, still = true }
        end
        triggerEvent("vehicleRescued", v)
        ctx.log.event(
            "vehicle.rescued",
            ctx.vehicleLine(v, {
                from_x = x,
                from_y = y,
                from_z = z,
                to_x = sx,
                to_y = sy,
                to_z = sz + LIFT,
                open_spot = found,
                wreck = wreck or nil,
                reason = reason,
            }),
            "warn"
        )
    end

    -- dropseat.lua: an aircraft held in the air for a pilot who did not come back goes down on an open spot, not as a
    -- wreck. true, or false and why not now: NOT_READY (the world not loaded yet: try again later), OUTSIDE (in an
    -- interior or another dimension), WATER (over water or past the rigs), NO_GROUND
    function setDownAircraft(v, reason)
        if not isElement(v) or not geom.ready() then
            return false, "NOT_READY"
        end
        if getElementInterior(v) ~= 0 or getElementDimension(v) ~= 0 then
            return false, "OUTSIDE"
        end
        local x, y, z = getElementPosition(v)
        if math.abs(x) > OCEAN or math.abs(y) > OCEAN or geom.water(x, y) then
            return false, "WATER"
        end
        local surface = geom.below(x, y, z, 0, TOP)
        if not surface then
            return false, "NO_GROUND"
        end
        hanging[v] = nil
        setDown(v, x, y, z, surface, false, reason)
        return true
    end

    local function crash(v, x, y, z)
        if
            not AIRCRAFT[getVehicleType(v)]
            or getElementSyncer(v)
            or isElementFrozen(v)
            or math.abs(x) > OCEAN
            or math.abs(y) > OCEAN
            or geom.water(x, y)
        then
            hanging[v] = nil
            return
        end
        local surface = geom.below(x, y, z, 0, TOP)
        if not surface or z - surface <= BELOW then
            hanging[v] = nil
            return
        end
        if not near(hanging[v], x, y, z) then
            hanging[v] = { x = x, y = y, z = z }
            return
        end
        hanging[v] = nil
        setDown(v, x, y, z, surface, true, "crashed")
    end

    local function scan()
        if not geom.ready() then
            return
        end
        for v in pairs(ctx.info) do
            if isElement(v) and getElementInterior(v) == 0 and getElementDimension(v) == 0 then
                local x, y, z = getElementPosition(v)
                if not near(verified[v], x, y, z) and empty(v) then
                    local what, surface = verdict(v, x, y, z)
                    if what == "sunk" then
                        verified[v] = { x = x, y = y, z = z }
                        ctx.setSunk(v, true)
                    elseif what == "ok" then
                        verified[v] = { x = x, y = y, z = z }
                        ctx.setSunk(v, false)
                    elseif what == "under" and surface > z + 2 then
                        verified[v] = nil
                        ctx.setSunk(v, false)
                        rescue(v, x, y, z, surface)
                    elseif what == "unknown" then
                        crash(v, x, y, z)
                    end
                end
            end
        end
    end

    setTimer(scan, SCAN_MS, 0)

    -- The road-node reset. Not part of the geom scan: it does not need the world, and a minute's flush must not
    -- win the race. `rest` is the last place the server accepted. A player moving the vehicle (in it, pushing
    -- it, towing it) rewrites `rest`; an empty vehicle that jumps further than PARK_SNAP is put back.
    local function still(v)
        local vx, vy, vz = getElementVelocity(v)
        return vx * vx + vy * vy + vz * vz < STILL
    end

    local function ocean(x, y)
        return math.abs(x) > OCEAN or math.abs(y) > OCEAN
    end

    -- A pose loaded from a row has no `still` and was parked. One written while someone moves the vehicle records
    -- whether it was actually sitting still, so a jump out of a flying helicopter is not pinned in the air.
    local function acceptRest(v, i, x, y, z)
        local rx, ry, rz = getElementRotation(v, "ZXY")
        i.rest = { x = x, y = y, z = z, rx = rx, ry = ry, rz = rz, still = still(v) }
    end

    local function held(v)
        return getElementData(v, "vehicles.pushedBy") or ctx.isTowed(v) or ctx.isRoped(v)
    end

    -- The deck the helicopter was left on. Only a settled pose counts: `still == false` is a bail-out in flight.
    local function anchored(r)
        return r.still ~= false and ocean(r.x, r.y)
    end

    local function rememberDeck(v, i)
        if getVehicleType(v) ~= "Helicopter" then
            return
        end
        local r = i.rest
        if not r or r.z <= DECK_MIN_Z or not anchored(r) then
            return
        end
        i.deck = { x = r.x, y = r.y, z = r.z, rx = r.rx, ry = r.ry, rz = r.rz }
    end

    local function throughDeck(d, x, y, z)
        local dx, dy = x - d.x, y - d.y
        return dx * dx + dy * dy <= DECK_R * DECK_R and z < d.z - DECK_DROP
    end

    -- Clear the deck only once they have actually left it. A drop in place is the missing floor.
    local function departed(d, x, y, z)
        if z > d.z + DECK_CLIMB then
            return true
        end
        local dx, dy = x - d.x, y - d.y
        return dx * dx + dy * dy > DECK_R * DECK_R and z >= d.z - FALL
    end

    local function releaseOcean(v, i)
        if i.oceanHold and isElementFrozen(v) then
            setElementFrozen(v, false)
        end
        i.oceanHold = nil
    end

    local function holdOcean(v, i)
        if getVehicleType(v) ~= "Helicopter" or not anchored(i.rest) then
            return
        end
        if not isElementFrozen(v) then
            setElementVelocity(v, 0, 0, 0)
            setElementAngularVelocity(v, 0, 0, 0)
            setElementFrozen(v, true)
        end
        i.oceanHold = true
        rememberDeck(v, i)
    end

    putBack = function(v, i, x, y, z, reason, pose)
        local r = pose or i.rest
        if pose then
            i.rest = { x = r.x, y = r.y, z = r.z, rx = r.rx, ry = r.ry, rz = r.rz, still = true }
        end
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementPosition(v, r.x, r.y, r.z)
        setElementRotation(v, r.rx or 0, r.ry or 0, r.rz or 0, "ZXY")
        verified[v] = { x = r.x, y = r.y, z = r.z }
        triggerEvent("vehicleRescued", v)
        if empty(v) then
            holdOcean(v, i)
        end
        local now = getTickCount()
        if not i.snapLogged or now - i.snapLogged >= SNAP_LOG_MS then
            i.snapLogged = now
            ctx.log.event(
                "vehicle.rescued",
                ctx.vehicleLine(v, {
                    from_x = x,
                    from_y = y,
                    from_z = z,
                    to_x = r.x,
                    to_y = r.y,
                    to_z = r.z,
                    reason = reason,
                }),
                "warn"
            )
        end
    end

    local function restorePark(v, i, x, y, z)
        if not i.rest or i.transient or i.sunk then
            return
        end
        local now = getTickCount()
        if not empty(v) then
            releaseOcean(v, i)
            i.drivenUntil = now + DRIVE_GRACE_MS
            local d = i.deck
            if d then
                if throughDeck(d, x, y, z) then
                    putBack(v, i, x, y, z, "deck_fall", d)
                    return
                end
                if departed(d, x, y, z) then
                    i.deck = nil
                    acceptRest(v, i, x, y, z)
                end
                return
            end
            acceptRest(v, i, x, y, z)
            return
        end
        local r = i.rest
        -- A missing deck drops the vehicle almost in place. Adopting that as the new pose is how the Cargobob
        -- walked off the west rig into the sea (2026-11-28). Put it back, and do not follow the slide down.
        if i.deck and throughDeck(i.deck, x, y, z) then
            putBack(v, i, x, y, z, "deck_fall", i.deck)
            return
        end
        if anchored(r) and z < r.z - FALL then
            putBack(v, i, x, y, z, "ocean_fall")
            return
        end
        if held(v) or (i.drivenUntil and now < i.drivenUntil) then
            if not (anchored(r) and z < r.z - 0.5) then
                acceptRest(v, i, x, y, z)
            end
            return
        end
        -- The pose of an aircraft its pilot jumped out of in flight is a point in the air: snapping it back there
        -- hung it in the sky (2026-12-06). It falls where it falls; the scan sets a hanging one down as a wreck.
        if r.still == false and AIRCRAFT[getVehicleType(v)] then
            acceptRest(v, i, x, y, z)
            return
        end
        local dx, dy = x - r.x, y - r.y
        if dx * dx + dy * dy > PARK_SNAP * PARK_SNAP then
            putBack(v, i, x, y, z, "road_snap")
            return
        end
        -- A floor its syncer had not loaded (a restream, a map restart: client/floorhold.lua) dropped it almost in
        -- place. A car sinking in water is left to sink.
        if standing(v, x, y, z, FLOOR_XY) and not isElementInWater(v) and floorTry(i) then
            putBack(v, i, x, y, z, "floor_fall")
            return
        end
        if anchored(r) and getVehicleType(v) == "Helicopter" and still(v) then
            holdOcean(v, i)
        end
        -- an unused car stays on the stall it was given; a used one may settle or be nudged a short way. A drop
        -- nearly straight down out of a pose it stood in is not taken over while it is still moving: that pose
        -- would be a point in the air to put it back on. A car rolling away, downhill too, is followed as before.
        if (i.touched or i.leftSpawn) and dx * dx + dy * dy > 0.01 then
            if anchored(r) and z < r.z - 0.5 then
                return
            end
            local drop = r.z - z
            if r.still ~= false and drop > 0.5 and drop * drop > 4 * (dx * dx + dy * dy) and not still(v) then
                return
            end
            acceptRest(v, i, x, y, z)
        end
    end

    -- Freeze at the moment the last person steps out, not a second later when the next client is already simulating it.
    -- The exiting player can still be listed as an occupant while this runs, so they do not count.
    addEventHandler("onVehicleExit", resourceRoot, function(player)
        local i = ctx.info[source]
        if not i or not i.rest or getVehicleType(source) ~= "Helicopter" then
            return
        end
        for _, ped in pairs(getVehicleOccupants(source) or {}) do
            if ped ~= player then
                return
            end
        end
        local x, y, z = getElementPosition(source)
        if not ocean(x, y) or not still(source) then
            return
        end
        -- Settling in the sea must not replace the rig the helicopter just fell off.
        if z <= DECK_MIN_Z and i.deck then
            return
        end
        acceptRest(source, i, x, y, z)
        holdOcean(source, i)
    end)

    addEventHandler("onVehicleEnter", resourceRoot, function()
        local i = ctx.info[source]
        if i then
            releaseOcean(source, i)
        end
    end)

    setTimer(function()
        for v, i in pairs(ctx.info) do
            if isElement(v) and getElementInterior(v) == 0 and getElementDimension(v) == 0 then
                local x, y, z = getElementPosition(v)
                restorePark(v, i, x, y, z)
            end
        end
    end, 1000, 0)

    -- Occupied, the freeze is off so they can fly, and the syncer can drop the helicopter in one tick.
    setTimer(function()
        for v, i in pairs(ctx.info) do
            local d = i.deck
            if d and isElement(v) and getElementInterior(v) == 0 and getElementDimension(v) == 0 then
                local x, y, z = getElementPosition(v)
                if throughDeck(d, x, y, z) then
                    putBack(v, i, x, y, z, "deck_fall", d)
                elseif not empty(v) and departed(d, x, y, z) then
                    i.deck = nil
                end
            end
        end
    end, DECK_MS, 0)

    for v, i in pairs(ctx.info) do
        if isElement(v) then
            rememberDeck(v, i)
            if empty(v) then
                holdOcean(v, i)
            end
        end
    end

    -- client/floorhold.lua: the syncer held an empty vehicle frozen while its floor had not loaded. Logged only:
    -- why it was held (streamed in or dropped with nothing under it) and how it was let go (floor: it came back;
    -- no_floor: every object around it was in and it was left to fall; timeout; taken: someone got in, towed or
    -- pushed it; streamed_out).
    local HOLD_WHY = { streamed = true, dropped = true }
    local HOLD_HOW = { floor = true, no_floor = true, timeout = true, taken = true, streamed_out = true }
    ctx.net.handler("vehicleFloorHeld", function(p, v, ms, why, how)
        if not isElement(v) or getElementType(v) ~= "vehicle" or not ctx.info[v] then
            return
        end
        if not HOLD_WHY[why] or not HOLD_HOW[how] or type(ms) ~= "number" then
            return
        end
        local x, y, z = getElementPosition(v)
        local px, py, pz = getElementPosition(p)
        if getDistanceBetweenPoints3D(x, y, z, px, py, pz) > HOLD_REPORT_M then
            return
        end
        ctx.log.event(
            "vehicle.floorHeld",
            ctx.vehicleLine(v, {
                player = p,
                held_ms = math.max(0, math.min(math.floor(ms), 120000)),
                why = why,
                how = how,
            })
        )
        -- on four bare hubs it is still frozen on that client at the height it was held at
        if how == "floor" and getElementSyncer(v) == p then
            ctx.dropAgain(v)
        end
    end, { rate = 60 })
end
