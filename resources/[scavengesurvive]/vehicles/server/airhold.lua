-- Staff teleporting the pilot out of an aircraft in flight (/goto, /get, /tp, seated elsewhere): it stays where it is,
-- frozen, instead of falling and being set down as a wreck. When a driver is back in (/takeback) the engine comes on
-- and it is let go after the hold the restart handoff uses, enough for the engine and rotors to come up.
return function(ctx)
    local info, log, vehicleLine = ctx.info, ctx.log, ctx.vehicleLine
    local HOLD_MS = ctx.holdMs

    local held = {} -- vehicle -> { engine = bool }

    local function airborne(v)
        local kind = getVehicleType(v)
        return (kind == "Helicopter" or kind == "Plane") and not isVehicleOnGround(v) and not isElementInWater(v)
    end

    -- export (staff): true when the aircraft was airborne and is held now. force (dropseat.lua, a vehicle just loaded
    -- from its row) skips the airborne test: the server has no ground contact for a vehicle no client has synced yet.
    function holdAirborneVehicle(vehicle, force)
        if not isElement(vehicle) or not info[vehicle] or isElementFrozen(vehicle) then
            return false
        end
        if not force and not airborne(vehicle) then
            return false
        end
        held[vehicle] = { engine = getVehicleEngineState(vehicle) }
        setElementVelocity(vehicle, 0, 0, 0)
        setElementAngularVelocity(vehicle, 0, 0, 0)
        setElementFrozen(vehicle, true)
        log.event("vehicle.airHeld", vehicleLine(vehicle, {}))
        return true
    end

    -- server/dropseat.lua lets a held aircraft go its own way when its pilot is back from a disconnect (the rotor spun
    -- up first): it takes the hold over, so the release on the warp's onVehicleEnter below does not run as well.
    -- Returns the hold ({ engine }) or nil when the aircraft was not held here.
    function takeAirHold(vehicle)
        local h = held[vehicle]
        held[vehicle] = nil
        return h
    end

    addEventHandler("onVehicleEnter", resourceRoot, function(_, seat)
        local h = held[source]
        if seat ~= 0 or not h then
            return
        end
        held[source] = nil
        if h.engine then
            setVehicleEngineState(source, true)
        end
        setTimer(function(vehicle)
            if isElement(vehicle) then
                setElementFrozen(vehicle, false)
            end
        end, HOLD_MS, 1, source)
    end)

    addEventHandler("onElementDestroy", resourceRoot, function()
        held[source] = nil
    end)
end
