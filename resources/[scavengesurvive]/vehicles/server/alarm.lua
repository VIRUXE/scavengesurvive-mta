-- Car alarms. Not every vehicle was built with one: none of the old cars, pickups, bikes and boats, some of the
-- trucks and ordinary cars, nearly every sports car (shared/logic/ignition.lua CLASSES). Whether a given vehicle has
-- one is fixed by its id. A fitted alarm may go off when a pick snaps in a lock, a lock or the ignition is forced, a
-- hotwire shorts or the immobiliser wire is touched. It needs a connected battery with charge, rings for RING_MS
-- and stops at once when the vehicle's own key works its lock or starts its engine (a forced start leaves it
-- ringing). Clients sound it and flash the lights from the element data "vehicles.alarm" (client/alarm.lua).
-- ctx = { ign, info, log, vehicleLine, batteryLevel, batteryConnected } built by server/main.lua.
return function(ctx)
    local ign, info, log, vehicleLine = ctx.ign, ctx.info, ctx.log, ctx.vehicleLine
    local M = {}
    local RING_MS = 25000
    M.CHANCE = { snapped = 0.35, forced = 0.6, spark = 0.15, immobiliser = 1 }
    local ringing = {} -- vehicle -> timer

    function M.fitted(vehicle, inf)
        local class = ign.class(exports.data:vehicleType(inf.uname), getElementModel(vehicle))
        return class.alarm > 0 and ((inf.id * 7919) % 100) / 100 < class.alarm
    end

    function M.stop(vehicle)
        local timer = ringing[vehicle]
        if not timer then
            return
        end
        ringing[vehicle] = nil
        if isTimer(timer) then
            killTimer(timer)
        end
        if isElement(vehicle) then
            setElementData(vehicle, "vehicles.alarm", false, "broadcast", "deny")
        end
    end

    -- why: a key of M.CHANCE; times: how many rolls (a hotwire's shorts). true when it went off.
    function M.trip(vehicle, why, player, times)
        local inf = isElement(vehicle) and info[vehicle]
        local chance = M.CHANCE[why]
        if not inf or not chance or ringing[vehicle] or not M.fitted(vehicle, inf) then
            return false
        end
        if inf.bay and (not ctx.batteryConnected(inf) or (ctx.batteryLevel(inf) or 0) <= 0) then
            return false -- no current, no siren
        end
        local miss = (1 - chance) ^ math.max(1, times or 1)
        if math.random() < miss then
            return false
        end
        setElementData(vehicle, "vehicles.alarm", true, "broadcast", "deny")
        ringing[vehicle] = setTimer(M.stop, RING_MS, 1, vehicle)
        log.event("vehicle.alarmTriggered", vehicleLine(vehicle, { player = player, why = why }))
        return true
    end

    addEventHandler("onElementDestroy", root, function()
        if ringing[source] then
            if isTimer(ringing[source]) then
                killTimer(ringing[source])
            end
            ringing[source] = nil
        end
    end)

    return M
end
