-- /veh: upstream admin/level3.pwn /vehicle (get/goto/enter/owner/delete/respawn/reset/lock/unlock/removekey/destroy)
-- merged with the port's model spawn (/veh <name|model>, also in dev as /spawnveh) and reimagined as a window: /veh
-- alone opens the vehicle manager (client/vehicles.lua), which lists the fleet, shows one vehicle's state and history,
-- spawns any type and runs every action below. Level 3 like upstream; whatever changes a vehicle needs duty below lead
-- (upstream's rule; only the spawn and the read-only owner/info/history skip it), which also keeps the caller out of
-- anticheat's TELE/VTP checks.
-- Deviations: vehicles are picked by database id (the on-duty ESP label), the one the caller sits in or the nearest
-- within 10 m; "owner" shows the vehicle's state and "history" who used it (the port has no vehicle owners); "reset"
-- is "respawn" (upstream recreated the SA-MP element to clear desync, which MTA has no need for); "get" leaves the
-- caller in the driver seat. Everything past upstream's list (eject, flip, repair, refuel, health, fuel, engine,
-- freeze, battery, starter, colour, unlockall, trunk, glovebox) is the port's.
return function(ctx)
    local db, state = ctx.db, ctx.state

    local LOCK_OPEN, LOCK_EXTERNAL = 0, 1 -- vehicles/shared/logic/vehicle.lua
    local HEALTH_MAX = 990
    local NEAREST = 10
    local CARGO_REACH = 12 -- the trunk and glovebox open for staff standing by the vehicle
    local BATCH_MAX = 60
    local WATCH_MS = 15000 -- the window asks for the fleet every 5 s while it is open
    -- anticheat/server/vehicles.lua kicks the player standing within 10 m of an empty vehicle that jumps 15-500 m
    local VTP_RADIUS, VTP_MIN, VTP_MAX = 12, 15, 500

    local SPAWN_POINT_SQL = "SELECT s.id, s.x, s.y, s.z, s.rz FROM vehicles v"
        .. " JOIN vehicle_spawns s ON s.id = v.spawn_id WHERE v.id = ?"
    local INFO_SQL = "SELECT v.spawn_id, v.left_spawn, v.last_used_at, v.created_at,"
        .. " (SELECT COUNT(*) FROM items i JOIN containers c ON c.id = i.container_id"
        .. " WHERE c.owner_vehicle_id = v.id AND c.kind = 'vehicle') AS trunk_items,"
        .. " (SELECT COUNT(*) FROM items i JOIN containers c ON c.id = i.container_id"
        .. " WHERE c.owner_vehicle_id = v.id AND c.kind = 'glovebox') AS glovebox_items"
        .. " FROM vehicles v WHERE v.id = ?"
    local HISTORY_SQL =
        "SELECT name, seat, action, at FROM vehicle_events WHERE vehicle_id = ? ORDER BY id DESC LIMIT ?"
    local CAP_SQL = "SELECT cap FROM world_budget WHERE category = 'vehicles' AND zone = 'all'"

    local USAGE = "/veh (the window) | <name|model> | get|goto|enter|owner|history|delete|respawn|lock|unlock|removekey"
        .. "|unlockall|destroy|eject|flip|repair|refuel|engine|freeze|starter|trunk|glovebox [id]"
        .. " | health|fuel <n> [id] | battery <charge|flat> [id] | colour <a> <b> [id]"

    -- words a subcommand takes before the vehicle id
    local ARGC = { health = 1, fuel = 1, battery = 1, colour = 2, color = 2 }

    local watching = {} -- player -> tick of their window's last fleet request

    -- A /veh answer: the chat line, and the window's status line while that player has it open.
    local function say(p, fmt, ...)
        ctx.say(p, fmt, ...)
        local seen = watching[p]
        if seen and isElement(p) and getTickCount() - seen < WATCH_MS then
            local text = string.format(fmt, ...):gsub("^ >  ", ""):gsub("#%x%x%x%x%x%x", "")
            triggerClientEvent(p, "staffVehicleActionAnswered", p, text)
        end
    end

    local function needsDuty(p, lvl)
        if state.duty[p] or lvl >= 4 then -- Lead, upstream STAFF_LEVEL_LEAD
            return false
        end
        say(p, " >  You must be on duty (/duty) to do that.")
        return true
    end

    local function nearest(p)
        local v = getPedOccupiedVehicle(p)
        if not v then
            local x, y, z = getElementPosition(p)
            local best = NEAREST
            for _, o in ipairs(getElementsWithinRange(x, y, z, best, "vehicle")) do
                local d = getDistanceBetweenPoints3D(x, y, z, getElementPosition(o))
                if d <= best and getElementDimension(o) == getElementDimension(p) then
                    v, best = o, d
                end
            end
        end
        return v and exports.vehicles:getVehicleDbId(v) and v or nil
    end

    -- By database id, else the one the caller sits in, else the nearest within 10 m (as /delveh).
    local function pick(p, idArg)
        if idArg then
            local id = tonumber(idArg)
            local v = id and exports.vehicles:getVehicleById(id)
            if not v then
                say(p, " >  No vehicle with id %s.", idArg)
            end
            return v or nil
        end
        local v = nearest(p)
        if not v then
            say(p, " >  No world vehicle here: sit in one, stand within 10 m of one, or give its id.")
        end
        return v
    end

    local function vehicleType(v)
        local uname = getElementData(v, "vehicles.type")
        return uname and exports.data:vehicleType(uname) or nil
    end

    local function label(v)
        local t = vehicleType(v)
        return string.format(
            "%s #%d",
            t and t.name or getElementData(v, "vehicles.type") or tostring(getElementModel(v)),
            exports.vehicles:getVehicleDbId(v)
        )
    end

    -- Someone other than p in the vehicle (moving it would carry them along).
    local function otherOccupant(v, p)
        for seat = 0, getVehicleMaxPassengers(v) or 0 do
            local o = getVehicleOccupant(v, seat)
            if o and o ~= p then
                return o
            end
        end
        return nil
    end

    -- An off-duty player anticheat would blame for an empty vehicle jumping from (ax, ay, az) to (bx, by, bz).
    local function vtpBystander(ax, ay, az, bx, by, bz)
        local jump = getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz)
        if jump < VTP_MIN or jump >= VTP_MAX then
            return nil
        end
        for _, o in ipairs(getElementsByType("player")) do
            if not state.duty[o] then
                local x, y, z = getElementPosition(o)
                if
                    getDistanceBetweenPoints3D(x, y, z, ax, ay, az) <= VTP_RADIUS
                    or getDistanceBetweenPoints3D(x, y, z, bx, by, bz) <= VTP_RADIUS
                then
                    return o
                end
            end
        end
        return nil
    end

    local function freeSeat(v)
        for seat = 0, getVehicleMaxPassengers(v) or 0 do
            if not getVehicleOccupant(v, seat) then
                return seat
            end
        end
        return nil
    end

    local function respawn(p, v)
        local id = exports.vehicles:getVehicleDbId(v)
        db.query(SPAWN_POINT_SQL, { id }, function(rows)
            if not isElement(v) then
                return
            end
            local s = rows and rows[1]
            if not s then
                return say(p, " >  %s has no spawn point (spawned with /veh).", label(v))
            end
            local who = otherOccupant(v, nil)
            if who then
                return say(p, " >  %s is in it.", getPlayerName(who))
            end
            local x, y, z = getElementPosition(v)
            local sx, sy, sz, rz = tonumber(s.x), tonumber(s.y), tonumber(s.z), tonumber(s.rz)
            local bystander = vtpBystander(x, y, z, sx, sy, sz)
            if bystander then
                return say(
                    p,
                    " >  %s is next to it or its spawn point and off duty; move them first.",
                    getPlayerName(bystander)
                )
            end
            setElementVelocity(v, 0, 0, 0)
            setElementInterior(v, 0)
            setElementDimension(v, 0)
            setElementPosition(v, sx, sy, sz)
            setElementRotation(v, 0, 0, rz)
            say(p, " >  %s back on spawn point #%d", label(v), tonumber(s.id))
            ctx.log(p, "veh respawn", nil, nil, label(v))
        end)
    end

    local function info(p, v)
        local id = exports.vehicles:getVehicleDbId(v)
        db.query(INFO_SQL, { id }, function(rows)
            if not isElement(v) then
                return
            end
            local r = rows and rows[1] or {}
            local driver = getVehicleOccupant(v, 0)
            local locked = exports.vehicles:getVehicleLockState(v)
            say(
                p,
                " >  %s: health %.0f, fuel %.1f, %s, %s, driver %s",
                label(v),
                getElementHealth(v),
                tonumber(exports.vehicles:getVehicleFuel(v)) or 0,
                locked == LOCK_OPEN and "unlocked" or "locked",
                exports.vehicles:getVehicleKeyCode(v) and "has a key" or "no key",
                driver and getPlayerName(driver) or "none"
            )
            say(
                p,
                " >  spawn point %s%s, created %s, last used %s",
                r.spawn_id and ("#" .. tostring(r.spawn_id)) or "none",
                tonumber(r.left_spawn) == 1 and " (left it)" or "",
                tostring(r.created_at or "?"),
                tostring(r.last_used_at or "never")
            )
        end)
    end

    local function history(p, v)
        db.query(HISTORY_SQL, { exports.vehicles:getVehicleDbId(v), 8 }, function(rows)
            if not isElement(v) then
                return
            end
            if not rows or #rows == 0 then
                return say(p, " >  Nobody has used %s yet.", label(v))
            end
            say(p, " >  %s, newest first:", label(v))
            for _, r in ipairs(rows) do
                ctx.say(
                    p,
                    " >  %s  %s  %s seat %d",
                    tostring(r.at),
                    tostring(r.name),
                    tostring(r.action),
                    tonumber(r.seat)
                )
            end
        end)
    end

    -- actions[sub](p, v, lvl, args): true when the action ran and is to be logged as "veh <sub>"
    local actions = {}

    actions.get = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local who = otherOccupant(v, p)
        if who then
            return say(p, " >  %s is in it.", getPlayerName(who))
        end
        local x, y, z = getElementPosition(p)
        local _, _, rz = getElementRotation(p)
        local interior, dimension = getElementInterior(p), getElementDimension(p)
        if getPedOccupiedVehicle(p) ~= v then
            removePedFromVehicle(p)
        end
        -- seated first, so the jump is an occupied vehicle's (anticheat only checks empty ones)
        warpPedIntoVehicle(p, v, 0)
        setElementVelocity(v, 0, 0, 0)
        setElementInterior(v, interior)
        setElementDimension(v, dimension)
        setElementPosition(v, x, y, z + 0.5)
        setElementRotation(v, 0, 0, rz)
        say(p, " >  Brought %s to you", label(v))
        return true
    end

    actions["goto"] = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local x, y, z = getElementPosition(v)
        ctx.teleportGrace(p)
        removePedFromVehicle(p)
        setElementInterior(p, getElementInterior(v))
        setElementDimension(p, getElementDimension(v))
        setElementPosition(p, x, y, z + 2)
        say(p, " >  Teleported to %s", label(v))
        return true
    end

    -- args[1]: a seat number (the window's seat list); the first free seat without one
    actions.enter = function(p, v, lvl, args)
        if needsDuty(p, lvl) then
            return
        end
        local seat = tonumber(args[1])
        if seat then
            if seat < 0 or seat > (getVehicleMaxPassengers(v) or 0) or seat ~= math.floor(seat) then
                return say(p, " >  %s has no seat %s.", label(v), tostring(args[1]))
            end
            local who = getVehicleOccupant(v, seat)
            if who and who ~= p then
                return say(p, " >  %s is in that seat.", getPlayerName(who))
            end
        else
            seat = freeSeat(v)
        end
        if not seat then
            return say(p, " >  %s is full.", label(v))
        end
        ctx.teleportGrace(p)
        removePedFromVehicle(p)
        setElementInterior(p, getElementInterior(v))
        setElementDimension(p, getElementDimension(v))
        warpPedIntoVehicle(p, v, seat)
        say(p, " >  Entered %s (seat %d)", label(v), seat)
        return true
    end

    actions.owner = function(p, v)
        info(p, v)
    end
    actions.info = actions.owner

    actions.history = function(p, v)
        history(p, v)
    end

    actions.delete = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local id, name = exports.vehicles:deleteVehicle(v, p)
        if not id then
            return say(p, " >  That vehicle is not a world vehicle.")
        end
        say(p, " >  Deleted %s #%d", name, id)
        return true
    end

    actions.respawn = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        respawn(p, v) -- logs once the spawn point is known
    end
    actions.reset = actions.respawn

    actions.lock = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        exports.vehicles:setVehicleLockState(v, LOCK_EXTERNAL)
        say(p, " >  %s locked", label(v))
        return true
    end

    actions.unlock = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        exports.vehicles:setVehicleLockState(v, LOCK_OPEN)
        say(p, " >  %s unlocked", label(v))
        return true
    end

    -- the in-memory code goes now; the row is written here because the periodic flush does not carry key_code
    actions.removekey = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        exports.vehicles:setVehicleKeyCode(v, nil)
        db.exec("UPDATE vehicles SET key_code = NULL WHERE id = ?", { exports.vehicles:getVehicleDbId(v) })
        say(p, " >  %s key removed", label(v))
        return true
    end

    -- key, lock and chain, combination chain and door keypad: the Lock Breaker's result
    actions.unlockall = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        exports.vehicles:removeVehicleLocks(v, p)
        say(p, " >  %s has no lock left", label(v))
        return true
    end

    actions.destroy = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        setElementHealth(v, 0)
        say(p, " >  %s set on fire", label(v))
        return true
    end

    actions.eject = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local n = 0
        for seat = 0, getVehicleMaxPassengers(v) or 0 do
            local o = getVehicleOccupant(v, seat)
            if o then
                ctx.teleportGrace(o)
                removePedFromVehicle(o)
                n = n + 1
            end
        end
        if n == 0 then
            return say(p, " >  Nobody is in %s.", label(v))
        end
        say(p, " >  Emptied %s (%d out)", label(v), n)
        return true
    end

    actions.flip = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local x, y, z = getElementPosition(v)
        local _, _, rz = getElementRotation(v)
        setElementVelocity(v, 0, 0, 0)
        setElementAngularVelocity(v, 0, 0, 0)
        setElementPosition(v, x, y, z + 0.6)
        setElementRotation(v, 0, 0, rz)
        say(p, " >  %s back on its wheels", label(v))
        return true
    end

    actions.repair = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local ok, code = exports.vehicles:repairVehicle(v, p)
        if not ok then
            return say(p, " >  %s cannot be repaired (%s); delete a wreck instead.", label(v), tostring(code))
        end
        say(p, " >  %s repaired", label(v))
        return true
    end

    local function tank(v)
        local t = vehicleType(v)
        return t and tonumber(t.maxFuel) or 0
    end

    actions.refuel = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        exports.vehicles:setVehicleFuel(v, tank(v))
        say(p, " >  %s tank filled (%.1f L)", label(v), tank(v))
        return true
    end

    actions.fuel = function(p, v, lvl, args)
        if needsDuty(p, lvl) then
            return
        end
        local n = tonumber(args[1])
        if not n then
            return say(p, " >  Usage: /veh fuel <litres> [id]")
        end
        n = math.max(0, math.min(tank(v), n))
        exports.vehicles:setVehicleFuel(v, n)
        say(p, " >  %s fuel set to %.1f L", label(v), n)
        return true
    end

    actions.health = function(p, v, lvl, args)
        if needsDuty(p, lvl) then
            return
        end
        local n = tonumber(args[1])
        if not n then
            return say(p, " >  Usage: /veh health <0-%d> [id]", HEALTH_MAX)
        end
        n = math.max(0, math.min(HEALTH_MAX, n))
        setElementHealth(v, n)
        say(p, " >  %s health set to %.0f", label(v), n)
        return true
    end

    actions.engine = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local on = not getVehicleEngineState(v)
        setVehicleEngineState(v, on)
        say(p, " >  %s engine %s", label(v), on and "on" or "off")
        return true
    end

    actions.freeze = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        local frozen = not isElementFrozen(v)
        setElementFrozen(v, frozen)
        say(p, " >  %s %s", label(v), frozen and "frozen" or "released")
        return true
    end

    actions.battery = function(p, v, lvl, args)
        if needsDuty(p, lvl) then
            return
        end
        local how = tostring(args[1] or ""):lower()
        if how ~= "charge" and how ~= "flat" then
            return say(p, " >  Usage: /veh battery <charge|flat> [id]")
        end
        local ok
        if how == "charge" then
            ok = exports.vehicles:chargeVehicleBattery(v, p)
        else
            ok = exports.vehicles:flattenVehicleBattery(v)
        end
        if not ok then
            return say(p, " >  %s has no battery to %s.", label(v), how == "charge" and "charge" or "flatten")
        end
        say(p, " >  %s battery %s", label(v), how == "charge" and "charged" or "flattened")
        return true
    end

    actions.starter = function(p, v, lvl)
        if needsDuty(p, lvl) then
            return
        end
        if not exports.vehicles:renewVehicleStarter(v, p) then
            return say(p, " >  %s has no starter motor.", label(v))
        end
        say(p, " >  %s has a new starter motor", label(v))
        return true
    end

    -- two palette ids; the row keeps the four RGB colours the vehicles resource reads back
    actions.colour = function(p, v, lvl, args)
        if needsDuty(p, lvl) then
            return
        end
        local a, b = tonumber(args[1]), tonumber(args[2])
        if not a or not b or a < 0 or a > 255 or b < 0 or b > 255 then
            return say(p, " >  Usage: /veh colour <0-255> <0-255> [id]")
        end
        setVehicleColor(v, math.floor(a), math.floor(b), 0, 0)
        local rgb = table.concat({ getVehicleColor(v, true) }, ",")
        db.exec("UPDATE vehicles SET colors = ? WHERE id = ?", { rgb, exports.vehicles:getVehicleDbId(v) })
        say(p, " >  %s painted %d and %d", label(v), a, b)
        return true
    end
    actions.color = actions.colour

    local function byIt(p, v)
        if getElementDimension(p) ~= getElementDimension(v) then
            return false
        end
        local x, y, z = getElementPosition(p)
        return getDistanceBetweenPoints3D(x, y, z, getElementPosition(v)) <= CARGO_REACH
    end

    local function cargo(kind)
        return function(p, v, lvl)
            if needsDuty(p, lvl) then
                return
            end
            local d = exports.vehicles:getVehicleDetail(v)
            local cid = d and (kind == "trunk" and d.containerId or d.gloveboxId)
            if not cid then
                return say(p, " >  %s has no %s.", label(v), kind)
            end
            if not byIt(p, v) then
                return say(p, " >  Go to %s first; its %s opens from beside it.", label(v), kind)
            end
            local t = vehicleType(v)
            local name = t and t.name or "Vehicle"
            if kind == "trunk" then
                exports.items:openTrunkContainer(p, v, cid, name .. " Trunk", t and t.trunkSize or 40)
            else
                if getPedOccupiedVehicle(p) ~= v then
                    return say(p, " >  Sit in %s to open its glovebox (Enter).", label(v))
                end
                exports.items:openGlovebox(p, v, cid, name .. " Glovebox", t and t.glovebox or 4)
            end
            say(p, " >  Opened the %s of %s", kind, label(v))
            return true
        end
    end
    actions.trunk = cargo("trunk")
    actions.glovebox = cargo("glovebox")

    -- Runs one action on a list of vehicles and logs it once: the vehicle for one, the count and ids for more.
    local function run(p, sub, list, lvl, args)
        local act = actions[sub]
        local done = {}
        for _, v in ipairs(list) do
            if isElement(v) then
                local name = label(v) -- before the action: delete takes the vehicle with it
                if act(p, v, lvl, args) then
                    done[#done + 1] = name
                end
            end
        end
        if #done == 1 then
            ctx.log(p, "veh " .. sub, nil, nil, done[1])
        elseif #done > 1 then
            local ids = {}
            for i, name in ipairs(done) do
                ids[i] = name:match("#%d+$")
            end
            ctx.log(
                p,
                "veh " .. sub,
                nil,
                nil,
                string.format("%d vehicles: %s", #done, table.concat(ids, " ")):sub(1, 255)
            )
        end
        return #done
    end

    -- While spectating, the vehicle spawns in front of the watched player, never warping the parked staff member.
    local function spawn(p, query, opts)
        local watched = state.spectating[p]
        if watched and isElement(watched.target) then
            opts = opts or {}
            opts.at, opts.warp = watched.target, false
        end
        local ok, res = exports.vehicles:spawnVehicle(p, query, opts)
        if not ok then
            say(p, " >  /veh %s: %s", query, tostring(res))
            return false
        end
        return res
    end

    -- The fleet for the window: every vehicle's row, the caller's level and duty, the fleet cap, and on opening the
    -- vehicle the chat form would have picked.
    local function showFleet(p, open)
        watching[p] = getTickCount()
        local lvl = ctx.level(p)
        local rows = exports.vehicles:getFleetSnapshot() or {}
        local near = open and nearest(p)
        local meta = {
            level = lvl,
            duty = state.duty[p] ~= nil or lvl >= 4,
            open = open == true,
            pick = near and exports.vehicles:getVehicleDbId(near) or false,
            cap = false,
        }
        if not state.ready then
            return triggerClientEvent(p, "staffVehiclesShown", p, rows, meta)
        end
        db.query(CAP_SQL, {}, function(found)
            if isElement(p) then
                meta.cap = found and found[1] and tonumber(found[1].cap) or false
                triggerClientEvent(p, "staffVehiclesShown", p, rows, meta)
            end
        end)
    end

    ctx.command({
        name = "veh",
        aliases = { "vehicle" },
        level = 3,
        playerOnly = true,
        usage = "/veh [name|model] or /veh <get|goto|enter|owner|delete|respawn|lock|unlock|removekey|destroy> [id]",
        help = "Alone: the vehicle manager window. With a name or model: spawn it. With an action: control a vehicle",
        needsDb = false,
        fn = function(p, args, lvl)
            local sub = args[1] and args[1]:lower()
            if not sub then
                return showFleet(p, true)
            end
            if sub == "help" then
                return ctx.say(p, " >  Usage: %s", USAGE)
            end
            if not actions[sub] then
                if sub == "spawn" then
                    table.remove(args, 1)
                end
                local query = table.concat(args, " ")
                if query == "" then
                    return ctx.say(p, " >  Usage: %s", USAGE)
                end
                local uname = spawn(p, query)
                if uname then
                    ctx.log(p, "veh spawn", nil, nil, tostring(uname))
                end
                return
            end
            local extra = {}
            for i = 1, ARGC[sub] or 0 do
                extra[i] = args[1 + i]
            end
            local v = pick(p, args[2 + #extra])
            if v then
                run(p, sub, { v }, lvl, extra)
            end
        end,
    })

    -- The window's requests. net.handler authorises nothing: each one checks the level itself, the actions check duty.
    local function staffOf(player)
        local lvl = ctx.level(player)
        return lvl >= 3 and lvl or nil
    end

    ctx.net.handler("staffVehiclesRequested", function(player)
        if staffOf(player) then
            showFleet(player, false)
        end
    end, { rate = 3 })

    ctx.net.handler("staffVehiclesClosed", function(player)
        watching[player] = nil
    end, { rate = 3 })

    ctx.net.handler("staffVehicleInspectRequested", function(player, id)
        local v = staffOf(player) and tonumber(id) and exports.vehicles:getVehicleById(tonumber(id))
        local d = v and exports.vehicles:getVehicleDetail(v)
        if not d then
            return
        end
        if not state.ready then
            return triggerClientEvent(player, "staffVehicleInspected", player, d.id, d)
        end
        db.query(INFO_SQL, { d.id }, function(rows)
            local r = rows and rows[1] or {}
            d.createdAt, d.lastUsedAt = r.created_at or false, r.last_used_at or false
            d.trunkItems, d.gloveboxItems = tonumber(r.trunk_items) or 0, tonumber(r.glovebox_items) or 0
            db.query(HISTORY_SQL, { d.id, 30 }, function(events)
                d.history = {}
                for i, e in ipairs(events or {}) do
                    d.history[i] =
                        { at = tostring(e.at), name = tostring(e.name), action = e.action, seat = tonumber(e.seat) }
                end
                if isElement(player) then
                    triggerClientEvent(player, "staffVehicleInspected", player, d.id, d)
                end
            end)
        end)
    end, { rate = 4 })

    -- what asks before it runs when it comes from the window (the chat forms never asked)
    local CONFIRM = {
        delete = { "Delete", "Delete %s and everything in it?" },
        destroy = { "Set on fire", "Set %s on fire?" },
    }

    ctx.net.handler("staffVehicleActionIssued", function(player, ids, sub, args)
        local lvl = staffOf(player)
        sub = tostring(sub or ""):lower()
        if not lvl or not actions[sub] or type(ids) ~= "table" then
            return
        end
        local list = {}
        for i = 1, math.min(#ids, BATCH_MAX) do
            local v = tonumber(ids[i]) and exports.vehicles:getVehicleById(tonumber(ids[i]))
            if v then
                list[#list + 1] = v
            end
        end
        if #list == 0 then
            return say(player, " >  That vehicle is gone.")
        end
        local extra = {}
        if type(args) == "table" then
            for i = 1, math.min(#args, 2) do
                extra[i] = tostring(args[i])
            end
        end
        local ask = CONFIRM[sub]
        if not ask then
            return run(player, sub, list, lvl, extra)
        end
        local what = #list == 1 and label(list[1]) or string.format("%d vehicles", #list)
        local body = string.format(ask[2], what)
        ctx.openDialog(player, "vehConfirm", "msgbox", ask[1], body, { ask[1], "Cancel" }, function(accepted)
            if accepted and isElement(player) then
                run(player, sub, list, ctx.level(player), extra)
            end
        end)
    end, { rate = 5 })

    ctx.net.handler("staffVehicleSpawnIssued", function(player, uname, opts)
        if not staffOf(player) or type(uname) ~= "string" or not exports.data:vehicleType(uname) then
            return
        end
        opts = type(opts) == "table" and opts or {}
        local a, b = tonumber(opts.colourA), tonumber(opts.colourB)
        local count = math.max(1, math.min(5, math.floor(tonumber(opts.count) or 1)))
        local made = 0
        for i = 1, count do
            local ok = spawn(player, uname, {
                fuel = math.max(0, math.min(100, tonumber(opts.fuel) or 100)) / 100,
                health = tonumber(opts.health),
                locked = opts.locked == true,
                colors = a and b and a >= 0 and a <= 255 and b >= 0 and b <= 255 and { math.floor(a), math.floor(b) }
                    or nil,
                warp = opts.warp == true and i == 1,
                offset = i - 1,
            })
            if not ok then
                break
            end
            made = made + 1
        end
        if made > 0 then
            local t = exports.data:vehicleType(uname)
            say(player, " >  Spawned %d x %s", made, t.name or uname)
            ctx.log(player, "veh spawn", nil, nil, made > 1 and string.format("%s x%d", uname, made) or uname)
        end
    end, { rate = 2 })

    -- Fleet-wide actions (the World tab): each asks first.
    local function deleteWhere(player, sub, test)
        local n = 0
        for _, row in ipairs(exports.vehicles:getFleetSnapshot() or {}) do
            local v = test(row) and exports.vehicles:getVehicleById(row.id)
            if v and exports.vehicles:deleteVehicle(v, player) then
                n = n + 1
            end
        end
        say(player, " >  Deleted %d vehicles", n)
        if n > 0 then
            ctx.log(player, "veh " .. sub, nil, nil, string.format("%d vehicles", n))
        end
    end

    local FLEET = {
        fill = {
            level = 4,
            title = "Fill to cap",
            body = "Spawn vehicles until the fleet is at its cap?",
            run = function(player)
                if not exports.vehicles:fillToCap() then
                    return say(player, " >  The fleet is already being rolled or refilled.")
                end
                say(player, " >  Filling the fleet to its cap")
                ctx.log(player, "veh fill", nil, nil, nil)
            end,
        },
        wrecks = {
            level = 3,
            title = "Delete wrecks",
            body = "Delete every blown-up vehicle and what is in it?",
            run = function(player)
                deleteWhere(player, "wrecks", function(row)
                    return row.blown and row.occupants == 0
                end)
            end,
        },
        sunk = {
            level = 3,
            title = "Delete sunk",
            body = "Delete every sunk vehicle and what is in it?",
            run = function(player)
                deleteWhere(player, "sunk", function(row)
                    return row.sunk and row.occupants == 0
                end)
            end,
        },
        respawnall = {
            level = 5,
            title = "Respawn whole fleet",
            body = "This deletes EVERY vehicle with its cargo and rolls the fleet again.\nType RESPAWN to go ahead.",
            style = "input",
            word = "RESPAWN",
            run = function(player)
                if not exports.vehicles:respawnAll() then
                    return say(player, " >  The fleet is already being rolled.")
                end
                say(player, " >  Rolling the whole fleet again")
                ctx.log(player, "veh respawnall", nil, nil, nil)
            end,
        },
    }

    ctx.net.handler("staffFleetActionIssued", function(player, sub)
        local lvl = staffOf(player)
        local def = lvl and FLEET[tostring(sub)]
        if not def then
            return
        end
        if lvl < def.level then
            ctx.event(player, "veh " .. tostring(sub), nil, nil, nil, { ok = false, code = "LEVEL" })
            return say(player, " >  %s needs level %d.", def.title, def.level)
        end
        if needsDuty(player, lvl) then
            return
        end
        local buttons = { def.title, "Cancel" }
        ctx.openDialog(player, "vehFleet", def.style or "msgbox", def.title, def.body, buttons, function(accepted, text)
            if not accepted or not isElement(player) or ctx.level(player) < def.level then
                return
            end
            if def.word and text ~= def.word then
                return say(player, " >  Not confirmed.")
            end
            def.run(player)
        end)
    end, { rate = 1 })

    addEventHandler("onPlayerQuit", root, function()
        watching[source] = nil
    end)

    return {}
end
