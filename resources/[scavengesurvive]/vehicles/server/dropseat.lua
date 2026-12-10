-- A player who drops while driving, flying or riding comes back in the same seat. WinFast lost their Police Maverick
-- flight twice on 2026-12-10, once in a host reboot and once in their own timeouts: they came back at the seat's place
-- 160 m up and fell, and the empty helicopter was set down as a wreck against a wall, where the rotor finished it.
--
-- The drop (character's characterLeft, raised while the player is still seated): any quit but a kick or a ban, the
-- character alive and not combat-logged. The seat is kept for TTL_S in memory and in drop_seats (procedure
-- drop_seat_save), so it outlives a vehicles restart and a reboot. The pilot of an aircraft in the air leaves it held
-- by airhold.lua: frozen where it is, which ground.lua's crash() and the anticheat's jump check both leave alone.
-- A vehicle loaded with a row of an airborne pilot (a restart or a reboot) is held again at the row's place: unfrozen,
-- it would fall and be set down as a wreck before the pilot is back.
--
-- The return (characterSpawned, the character spawned on the ground by character's landing): the vehicle still
-- exists, within MOVED metres of where it was left, and the seat is free, so they are warped into it (fall and ram
-- damage off for GRACE_MS, as a staff warp). A held aircraft's pilot gets it back as the restart handoff gives one:
-- engine on, SPIN_MS frozen, every client's rotor at flying speed (rotorSpeedRestored), ROTOR_MS later the freeze ends
-- with the speed it had at the drop (known only in this session: a plane without it would stall). No pilot by then:
-- back into airhold's hold. The row goes whether the seat is given back or not.
--
-- A hold whose pilot is not back after TTL_S: the aircraft is set down on an open spot (ground.lua's
-- setDownAircraft), not as a wreck. Over water or past the rigs it is let go.
--
-- A host reboot or a server crash raises no quit (WinFast's first loss that day): every SNAP_MS every seated player's
-- seat is also written as a live row (procedure drop_seat_snapshot, one call, only what changed: another vehicle or
-- seat, the airborne flag, SNAP_MOVED metres, or HEARTBEAT_S old so the TTL counts from about the crash), and a player
-- no longer seated loses theirs. A real drop overwrites it as live = 0. At the start a live row of a character not
-- online is a drop like any other (its airborne aircraft held again at the row's place); one of a character online
-- is a plain vehicles restart, where the restart handoff seats them, and goes.
return function(ctx)
    local db, info, log, vehicleLine = ctx.db, ctx.info, ctx.log, ctx.vehicleLine
    local TTL_S = 15 * 60
    local SWEEP_MS = 30000
    local SPIN_MS = 5000
    local ROTOR_MS = 500
    local GRACE_MS = 10000
    local MOVED = 50
    local AIRCRAFT = { Plane = true, Helicopter = true }
    local SNAP_MS = 10000
    local SNAP_MOVED = 20
    local HEARTBEAT_S = 60
    local SELECT_ROWS = "SELECT character_id, vehicle_id, seat, airborne, x, y, z, live,"
        .. " CAST(UNIX_TIMESTAMP(at) AS SIGNED) AS at FROM drop_seats"

    local pending = {} -- character id -> { vehicleId, seat, airborne, x, y, z, at (unix), vel }
    local live = {} -- character id -> { vehicleId, seat, airborne, x, y, z, at } as last written live
    local loaded = false -- the rows are read: the snapshot may write

    local function json(t)
        return toJSON(t, true):sub(2, -2)
    end

    local function now()
        return getRealTime().timestamp
    end

    local function forget(charId)
        pending[charId] = nil
        db.exec("DELETE FROM drop_seats WHERE character_id = ?", { charId })
    end

    -- the vehicle went back to airhold's hold (no pilot): it is known to be in the air, the test is skipped
    local function toAirhold(v)
        setElementFrozen(v, false)
        holdAirborneVehicle(v, true)
    end

    -- the pilot is back in a held aircraft: spin up, then let go
    local function release(v, rec)
        setVehicleEngineState(v, true)
        setTimer(function()
            if not isElement(v) then
                return
            end
            if not getVehicleController(v) then
                return toAirhold(v)
            end
            if getVehicleType(v) == "Helicopter" then
                triggerClientEvent(root, "rotorSpeedRestored", v, 0.2)
            end
            setTimer(function()
                if not isElement(v) then
                    return
                end
                if not getVehicleController(v) then
                    return toAirhold(v)
                end
                setElementFrozen(v, false)
                local m = rec.vel
                if m then
                    setElementVelocity(v, m[1], m[2], m[3])
                    setElementAngularVelocity(v, m[4], m[5], m[6])
                end
            end, ROTOR_MS, 1)
        end, SPIN_MS, 1)
    end

    -- true, code when the player sits in the seat again; false, code when not
    local function reseat(player, rec)
        if not isElement(player) or isPedDead(player) then
            return false, "DEAD"
        end
        if now() - rec.at > TTL_S then
            return false, "EXPIRED"
        end
        local v = getVehicleById(rec.vehicleId)
        if not v or isVehicleBlown(v) then
            return false, "NO_VEHICLE"
        end
        local held = rec.airborne and rec.seat == 0 and isElementFrozen(v)
        local cur = getPedOccupiedVehicle(player)
        if cur == v and getPedOccupiedVehicleSeat(player) == rec.seat then
            -- a logout without a quit: never out of it
            if held then
                takeAirHold(v)
                release(v, rec)
            end
            return true, "SEATED"
        end
        if cur then
            return false, "IN_VEHICLE"
        end
        local vx, vy, vz = getElementPosition(v)
        if getDistanceBetweenPoints3D(vx, vy, vz, rec.x, rec.y, rec.z) > MOVED then
            return false, "MOVED"
        end
        if rec.seat > (getVehicleMaxPassengers(v) or 0) or getVehicleOccupant(v, rec.seat) then
            return false, "SEAT_TAKEN"
        end
        -- taken over first: airhold's own release on the warp's onVehicleEnter would unfreeze it with the rotor still
        if held then
            takeAirHold(v)
        end
        setElementData(player, "staff.teleportGrace", getTickCount() + GRACE_MS, false)
        setElementInterior(player, getElementInterior(v))
        setElementDimension(player, getElementDimension(v))
        if not warpPedIntoVehicle(player, v, rec.seat) then
            if held then
                toAirhold(v)
            end
            return false, "WARP_FAILED"
        end
        if held then
            release(v, rec)
        end
        return true, "OK"
    end

    -- a vehicle loaded with an airborne pilot's row (restart, reboot): held again at the row's place
    local function rehold()
        for _, rec in pairs(pending) do
            if rec.airborne and rec.seat == 0 and not rec.reheld then
                local v = getVehicleById(rec.vehicleId)
                if v and not getVehicleController(v) and not isElementFrozen(v) then
                    rec.reheld = true
                    setElementVelocity(v, 0, 0, 0)
                    setElementAngularVelocity(v, 0, 0, 0)
                    setElementPosition(v, rec.x, rec.y, rec.z)
                    triggerEvent("vehicleRescued", v) -- the anticheat must not read the move as a teleport
                    holdAirborneVehicle(v, true)
                    log.event("vehicle.dropHeld", vehicleLine(v, { seat = rec.seat, age_s = now() - rec.at }))
                end
            end
        end
    end

    -- the live row of a character that is not a drop after all (kicked, combat-logged, dead, on foot)
    local function dropLive(charId)
        if live[charId] then
            live[charId] = nil
            db.exec("DELETE FROM drop_seats WHERE character_id = ? AND live = 1", { charId })
        end
    end

    local function snapshot()
        if not loaded then
            return
        end
        local t, seen, rows, gone = now(), {}, {}, {}
        for _, p in ipairs(getElementsByType("player")) do
            local v = getPedOccupiedVehicle(p)
            local i = v and info[v]
            local seat = i and not i.transient and getPedOccupiedVehicleSeat(p)
            local charId = seat and tonumber(exports.character:getCharacterId(p))
            if charId then
                seen[charId] = true
                local x, y, z = getElementPosition(v)
                local airborne = seat == 0
                    and AIRCRAFT[getVehicleType(v)] == true
                    and not isVehicleOnGround(v)
                    and not isElementInWater(v)
                local l = live[charId]
                if
                    not l
                    or l.vehicleId ~= i.id
                    or l.seat ~= seat
                    or l.airborne ~= airborne
                    or getDistanceBetweenPoints3D(x, y, z, l.x, l.y, l.z) > SNAP_MOVED
                    or t - l.at >= HEARTBEAT_S
                then
                    live[charId] = { vehicleId = i.id, seat = seat, airborne = airborne, x = x, y = y, z = z, at = t }
                    rows[#rows + 1] = { c = charId, v = i.id, s = seat, a = airborne and 1 or 0, x = x, y = y, z = z }
                end
            end
        end
        for charId in pairs(live) do
            if not seen[charId] then
                live[charId] = nil
                gone[#gone + 1] = charId
            end
        end
        if #rows > 0 or #gone > 0 then
            db.call("drop_seat_snapshot", { json(rows), json(gone) }, function() end)
        end
    end

    addEventHandler("characterLeft", root, function(charId, quitReason, alive)
        charId = tonumber(charId)
        if not charId then
            return
        end
        if not alive or quitReason == "Kicked" or quitReason == "Banned" then
            return dropLive(charId)
        end
        local v = getPedOccupiedVehicle(source)
        local i = v and info[v]
        local seat = i and getPedOccupiedVehicleSeat(source)
        if not seat or i.transient then
            return dropLive(charId)
        end
        live[charId] = nil -- drop_seat_save below turns the live row into the drop
        local x, y, z = getElementPosition(v)
        local airborne = seat == 0
            and AIRCRAFT[getVehicleType(v)] == true
            and not isVehicleOnGround(v)
            and not isElementInWater(v)
        local vx, vy, vz = getElementVelocity(v)
        local tx, ty, tz = getElementAngularVelocity(v)
        local rec = {
            vehicleId = i.id,
            seat = seat,
            airborne = airborne,
            x = x,
            y = y,
            z = z,
            at = now(),
            vel = { vx, vy, vz, tx, ty, tz },
        }
        pending[charId] = rec
        local holding = airborne and holdAirborneVehicle(v)
        db.call("drop_seat_save", { charId, i.id, seat, airborne and 1 or 0, x, y, z, TTL_S, n = 8 }, function(res)
            if not (res and res.ok) then
                log.event("vehicle.seatKept", { character_id = charId, vehicle_id = rec.vehicleId, ok = false }, "warn")
            end
        end)
        log.event(
            "vehicle.seatKept",
            vehicleLine(v, {
                player = source,
                seat = seat,
                airborne = airborne or nil,
                held = holding or nil,
                reason = quitReason,
            })
        )
    end)

    addEventHandler("characterSpawned", root, function(charId, isNew)
        charId = tonumber(charId)
        local rec = charId and pending[charId]
        if not rec then
            return
        end
        forget(charId)
        if isNew then
            return
        end
        local ok, code = reseat(source, rec)
        log.event("vehicle.seatReturned", {
            player = source,
            vehicle_id = rec.vehicleId,
            seat = rec.seat,
            airborne = rec.airborne or nil,
            away_s = now() - rec.at,
            ok = ok,
            code = code,
        }, ok and "info" or "warn")
    end)

    -- Holds whose pilot is not back: set down on an open spot (no wreck). Over water or past the rigs it is let go;
    -- while the world is not ready it stays held for the next sweep.
    setTimer(function()
        local t = now()
        for charId, rec in pairs(pending) do
            if t - rec.at > TTL_S then
                local v = rec.airborne and rec.seat == 0 and getVehicleById(rec.vehicleId)
                local keep = false
                if v and isElementFrozen(v) and not getVehicleController(v) and not info[v].replayHold then
                    takeAirHold(v)
                    setElementFrozen(v, false)
                    local done, code = setDownAircraft(v, "drop_expired")
                    if not done and code == "NOT_READY" then
                        holdAirborneVehicle(v, true)
                        keep = true
                    elseif not done then
                        log.event("vehicle.dropReleased", vehicleLine(v, { code = code }), "warn")
                    end
                end
                if not keep then
                    forget(charId)
                end
            end
        end
    end, SWEEP_MS, 0)

    -- after server/main.lua's own onResourceStart handler, which opens the connection (registered before this one)
    addEventHandler("onResourceStart", resourceRoot, function()
        db.query(SELECT_ROWS, {}, function(rows)
            local online = {}
            local character = getResourceFromName("character")
            if character and getResourceState(character) == "running" then
                for _, p in ipairs(getElementsByType("player")) do
                    local cid = tonumber(exports.character:getCharacterId(p))
                    if cid then
                        online[cid] = true
                    end
                end
            end
            for _, r in ipairs(rows or {}) do
                local charId = tonumber(r.character_id)
                if charId and (tonumber(r.live) or 0) > 0 and online[charId] then
                    db.exec("DELETE FROM drop_seats WHERE character_id = ? AND live = 1", { charId })
                elseif charId and not pending[charId] then
                    pending[charId] = {
                        vehicleId = tonumber(r.vehicle_id),
                        seat = tonumber(r.seat) or 0,
                        airborne = (tonumber(r.airborne) or 0) > 0,
                        x = tonumber(r.x) or 0,
                        y = tonumber(r.y) or 0,
                        z = tonumber(r.z) or 0,
                        at = tonumber(r.at) or 0,
                    }
                end
            end
            loaded = true
            rehold() -- the vehicles may be in already
        end)
    end)

    setTimer(snapshot, SNAP_MS, 0)

    addEventHandler("vehiclesSpawned", resourceRoot, rehold)
end
