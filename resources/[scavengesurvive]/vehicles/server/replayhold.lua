-- /replay show (the replay resource's server/protect.lua): the vehicle a player sits in, driving or as a passenger,
-- while staff show them a replay of their own character. Held = stopped, frozen and damage-proof, its fuel not
-- burning (tickSimulation skips a vehicle with info.replayHold). A ground vehicle's engine goes off and comes back on
-- at the release; an aircraft in the air keeps its engine and stays frozen where it is, as airhold.lua and the
-- restart handoff hold one.
-- Release, the viewer still in it: the engine as it was; an aircraft in the air gets the handoff's treatment: every
-- client spins a helicopter's rotor up to flying speed (rotorSpeedRestored), and after holdMs the freeze ends and the
-- aircraft gets back the velocity it had when it was held (a plane would stall and drop without it). The release
-- returns how long the vehicle stays frozen, so the replay's grace counts from when it can move.
-- Release because the viewer quit: left as an empty vehicle is left, engine off; an aircraft in the air goes into
-- airhold.lua's hold (frozen until a pilot is back), never let fall as a wreck. A held aircraft whose pilot is gone by
-- the end of the spin-up goes there too.
-- Damage-proofing outlasts the release by the replay's grace: endVehicleReplayProof puts back what it was (a welded
-- carmour keeps its own). Freeze and damage-proofing are live state only; nothing here is saved.
return function(ctx)
    local info, log, vehicleLine, holdMs = ctx.info, ctx.log, ctx.vehicleLine, ctx.holdMs
    local AIRCRAFT = { Plane = true, Helicopter = true }
    local held = {} -- vehicle -> { frozen, engine, aircraft, airborne, vel }
    local proof = {} -- vehicle -> damage-proof state before the hold, until endVehicleReplayProof

    local function inAir(v)
        return AIRCRAFT[getVehicleType(v)] == true and not isVehicleOnGround(v) and not isElementInWater(v)
    end

    -- the aircraft has no pilot: airhold keeps it frozen in the air until one is back
    local function toAirhold(v)
        setElementFrozen(v, false)
        -- false when it is not in the air after all (it settled on something): then it is a parked aircraft
        holdAirborneVehicle(v)
    end

    -- export: true when the vehicle is held now (or was already)
    function holdVehicleForReplay(v)
        if not isElement(v) or not info[v] then
            return false
        end
        if held[v] then
            return true
        end
        local vx, vy, vz = getElementVelocity(v)
        local tx, ty, tz = getElementAngularVelocity(v)
        local h = {
            frozen = isElementFrozen(v),
            engine = getVehicleEngineState(v),
            aircraft = AIRCRAFT[getVehicleType(v)] == true,
            airborne = inAir(v),
            vel = { vx, vy, vz, tx, ty, tz },
        }
        held[v] = h
        if proof[v] == nil then
            proof[v] = isVehicleDamageProof(v)
        end
        info[v].replayHold = true
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementFrozen(v, true)
        setVehicleDamageProof(v, true)
        if h.engine and not h.airborne then
            setVehicleEngineState(v, false)
        end
        log.event("vehicle.replayHeld", vehicleLine(v, { airborne = h.airborne or nil, engine = h.engine }))
        return true
    end

    -- export: lets a held vehicle go; quitter = the viewer when they are leaving the server (they are still seated
    -- while onPlayerQuit runs). Returns the ms it stays frozen (the aircraft spin-up), false when it was not held.
    function releaseVehicleFromReplay(v, quitter)
        local h = held[v]
        if not h then
            return false
        end
        held[v] = nil
        if not isElement(v) then
            proof[v] = nil
            return false
        end
        if info[v] then
            info[v].replayHold = nil
        end
        local quit = isElement(quitter)
        local controller = getVehicleController(v)
        local pilot = controller and controller ~= quitter -- someone stays at the wheel
        log.event("vehicle.replayReleased", vehicleLine(v, { quit = quit or nil, airborne = h.airborne or nil }))
        if h.airborne then
            if quit and not pilot then
                toAirhold(v)
                return 0
            end
            if h.engine then
                setVehicleEngineState(v, true)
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
                local m = h.vel
                setElementVelocity(v, m[1], m[2], m[3])
                setElementAngularVelocity(v, m[4], m[5], m[6])
            end, holdMs, 1)
            return holdMs
        end
        setElementFrozen(v, h.frozen)
        if h.engine and not isVehicleBlown(v) and (pilot or not quit) then
            setVehicleEngineState(v, true)
        end
        return 0
    end

    -- export: the replay's grace is over (or the viewer quit): the damage-proofing goes back to what it was
    function endVehicleReplayProof(v)
        local was = proof[v]
        proof[v] = nil
        if was ~= nil and isElement(v) and not held[v] then
            setVehicleDamageProof(v, was)
        end
    end

    addEventHandler("onElementDestroy", resourceRoot, function()
        held[source], proof[source] = nil, nil
    end)
end
