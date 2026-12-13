-- The ignition (shared/logic/ignition.lua has the rules): the key a start needs, the ways round it, and the key a
-- fresh vehicle may have in its glovebox.
-- ctx = { ign, vlogic, db, net, log, lang, info, toast, vehicleLine, engineCranked, startEngine, sparkDrain }
-- built by server/main.lua.
return function(ctx)
    local ign, vlogic, db, net, log, lang = ctx.ign, ctx.vlogic, ctx.db, ctx.net, ctx.log, ctx.lang
    local info, toast, vehicleLine = ctx.info, ctx.toast, ctx.vehicleLine
    local M = {}

    -- the keys a character carries: in the inventory or a worn bag
    local CARRIED_KEYS = "SELECT i.data FROM items i JOIN containers c ON c.id = i.container_id "
        .. "WHERE i.type_uname = 'Key' AND (c.owner_char_id = ? OR c.owner_item_id IN "
        .. "(SELECT id FROM items WHERE holder_char_id = ? AND holder_kind = 'bag'))"

    local function codeOf(data)
        if type(data) == "string" then
            data = fromJSON(data)
        end
        return type(data) == "table" and tonumber(data.code) or nil
    end

    local function lockpickRunning()
        local res = getResourceFromName("lockpick")
        return res and getResourceState(res) == "running"
    end

    -- Every vehicle with an ignition has a key code, whether or not a key was ever cut for it: one that has none
    -- yet (it was made before ignitions, or by a path that sets none) is given its code the first time it matters.
    local function ensureKeyCode(inf)
        if not inf.keyCode or inf.keyCode == 0 then
            inf.keyCode = math.random(100000, 999999)
            db.exec(
                "UPDATE vehicles SET key_code = ? WHERE id = ? AND COALESCE(key_code, 0) = 0",
                { inf.keyCode, inf.id }
            )
        end
        return inf.keyCode
    end

    -- cb(true) when the player has this vehicle's key in hand or on them
    local function hasKey(player, inf, cb)
        ensureKeyCode(inf)
        local held = exports.items:getHeld(player)
        if held and held.uname == "Key" and codeOf(held.data) == inf.keyCode then
            return cb(true)
        end
        local cid = exports.character:getCharacterId(player)
        if not cid then
            return cb(false)
        end
        db.query(CARRIED_KEYS, { cid, cid }, function(rows)
            for _, row in ipairs(rows or {}) do
                if codeOf(row.data) == inf.keyCode then
                    return cb(true)
                end
            end
            cb(false)
        end)
    end

    local function stillDriving(player, vehicle, inf)
        return isElement(player)
            and isElement(vehicle)
            and info[vehicle] == inf
            and getVehicleController(vehicle) == player
            and not getVehicleEngineState(vehicle)
    end

    -- Work at the barrel: holding START with no key and a tool in hand begins it. A Lock Pick Kit picks the barrel
    -- for one start, a Screwdriver forces it for good.
    local working = {} -- lock key -> { vehicle, keyCode, what }

    -- the toast for a piece of work the lock pick resource would not begin
    local REFUSED_TOASTS = {
        BUSY = "LOCKPICKBUSY",
        FLAT = "LOCKPICKFLAT",
        FUSED = "IGN_FUSED",
        NO_TOOL = "IGN_NEED_COVER",
    }

    -- Starts one piece of work at the ignition: "pick" (a Lock Pick Kit on the barrel, one start), "bust" (a
    -- Screwdriver forces the barrel for good), "wires" (the loom is traced and joined: hotwired) or "restore" (the
    -- hotwired loom is put back). true when it began; else false, and true when a toast said why.
    local function beginWork(player, vehicle, inf, what)
        if not lockpickRunning() then
            return false
        end
        local vt = exports.data:vehicleType(inf.uname)
        local className = ign.classOf(vt, getElementModel(vehicle))
        local class = ign.CLASSES[className]
        local key = "ign:" .. tostring(inf.id)
        local spec = { lockKey = key, seed = tostring(inf.keyCode or 0), element = vehicle }
        spec.x, spec.y, spec.z = getElementPosition(vehicle)
        local started, code
        if what == "pick" then
            spec.tier, spec.title = class.tier, lang.textFor(player, "vehicles.ignition.pickProgress")
            started, code = exports.lockpick:startSession(player, spec)
        elseif what == "bust" then
            spec.level, spec.title = class.bust, lang.textFor(player, "vehicles.ignition.forceProgress")
            spec.keepBlade = inf.transient -- the tutorial kit has only one Screwdriver
            started, code = exports.lockpick:startForce(player, spec)
        elseif what == "wires" or what == "restore" then
            spec.wires, spec.decoys, spec.alarm = class.wires, class.decoys, className == "sports"
            spec.mode = what == "restore" and "restore" or "hotwire"
            -- a bike's loom hangs behind the headlamp; anything else has a column cover to pry off first
            spec.needTool = className ~= "bike" and "Screwdriver" or nil
            spec.title = what == "restore" and lang.textFor(player, "vehicles.ignition.restoreProgress")
                or lang.textFor(player, "vehicles.ignition.hotwireProgress")
            started, code = exports.lockpick:startWires(player, spec)
        end
        if not started then
            local said = REFUSED_TOASTS[code]
            if said then
                toast(player, said)
            end
            return false, said ~= nil
        end
        working[key] = { vehicle = vehicle, keyCode = inf.keyCode, what = what }
        return true
    end

    -- A Locksmith Kit at the barrel, from the driver's seat: three seconds, the kit becomes one new key for the whole
    -- vehicle, and every key cut before stops fitting. A hotwired ignition stays hotwired (the key will not start it
    -- until the wiring is put back); a door lock that was forced stays forced.
    local CUT_MS = 3000
    local cutting = {} -- player -> timer
    local function cutKey(player, vehicle, inf, held)
        local ok, err = ign.canRekey(inf.lockGrade, inf.ignition, true)
        if not ok then
            return toast(player, err)
        end
        if cutting[player] and isTimer(cutting[player]) then
            return
        end
        toast(player, "IGN_CUTTING")
        cutting[player] = setTimer(function()
            cutting[player] = nil
            local cur = isElement(player) and exports.items:getHeld(player)
            local cid = cur and exports.character:getCharacterId(player)
            if not cid or cur.id ~= held.id or not isElement(vehicle) or info[vehicle] ~= inf then
                return
            end
            if getPedOccupiedVehicle(player) ~= vehicle or getVehicleController(vehicle) ~= player then
                return
            end
            local vt = exports.data:vehicleType(inf.uname)
            local code = math.random(100000, 999999)
            local keyData = { code = code, model = vt and vt.model or getElementModel(vehicle) }
            -- the kit goes and the key arrives in one transaction, as at the door (server/main.lua)
            db.call("item_replace_held", { cid, cur.id, "Key", toJSON(keyData) }, function(res)
                if not res or not res.ok then
                    log.event(
                        "vehicle.keyCut",
                        vehicleLine(vehicle, { player = player, via = "barrel", ok = false, code = res and res.code }),
                        "warn"
                    )
                    return toast(player, res and res.code or "DB_ERROR")
                end
                local keyId = res.payload.item_id
                log.event(
                    "item.destroyed",
                    { player = player, item_id = cur.id, uname = cur.uname, reason = "used", ok = true }
                )
                log.event(
                    "item.created",
                    { player = player, item_id = keyId, uname = "Key", source = "locksmith", ok = true }
                )
                triggerEvent("itemDestroyed", resourceRoot, cur.id)
                triggerEvent("itemCreated", resourceRoot, keyId)
                if isElement(vehicle) and info[vehicle] == inf then
                    inf.keyCode = code
                    if inf.lockGrade ~= vlogic.GRADE_BUSTED then
                        inf.lockGrade = vlogic.GRADE_KIT
                    end
                    db.exec(
                        "UPDATE vehicles SET key_code = ?, lock_grade = ? WHERE id = ?",
                        { code, inf.lockGrade, inf.id }
                    )
                    log.event(
                        "vehicle.keyCut",
                        vehicleLine(vehicle, { player = player, via = "barrel", item_id = keyId })
                    )
                end
                if isElement(player) then
                    exports.items:setHeld(player, { id = keyId, uname = "Key", hp = 5, data = keyData })
                    triggerClientEvent(player, "ignitionKeyKnown", vehicle, inf.ignition ~= ign.HOTWIRED)
                    toast(player, inf.ignition == ign.HOTWIRED and "KEY_CRAFTED_HOTWIRED" or "KEY_CRAFTED")
                end
            end)
        end, CUT_MS, 1)
    end

    -- What the hands can do at an ignition that will not turn, by what they hold: nil when nothing, one piece of
    -- work to begin at once, or a list for the driver to choose from.
    local function workFor(vehicle, inf, uname)
        local className = ign.classOf(exports.data:vehicleType(inf.uname), getElementModel(vehicle))
        if inf.ignition == ign.INTACT then
            if vlogic.PICK_TOOLS[uname] then
                return "pick"
            elseif uname == "Screwdriver" then
                return { "wires", "bust" }
            elseif className == "bike" then
                return "wires"
            end
        elseif inf.ignition == ign.HOTWIRED and uname == "Screwdriver" then
            return { "start", "restore" }
        end
        return nil
    end

    local pendingChoice = {} -- player -> { vehicle, options } while the chooser is open

    -- hotwired: the wires are twisted together on every start, and do not always catch
    local function twist(player, vehicle, inf, crank)
        if math.random() < ign.twistChance(exports.character:getSkill(player, "Hotwiring")) then
            return crank("twist")
        end
        ctx.sparkDrain(vehicle, inf)
        ctx.setAcc(vehicle, inf, true) -- the wires touched: the dash has current even though nothing cranked
        ctx.engineCranked(player, vehicle, "SPARK", "twist", "IGN_SPARK") -- the hint: twist them again
    end

    net.handler("ignitionWorkRequested", function(player, choice)
        local pending = pendingChoice[player]
        pendingChoice[player] = nil
        local vehicle = pending and pending.vehicle
        local inf = vehicle and isElement(vehicle) and info[vehicle]
        if not inf or not stillDriving(player, vehicle, inf) then
            return
        end
        local allowed = false
        for _, option in ipairs(pending.options) do
            allowed = allowed or option == choice
        end
        -- the tool that made the offer has to be the one still in hand
        local held = exports.items:getHeld(player)
        local now = workFor(vehicle, inf, held and held.uname)
        if not allowed or type(now) ~= "table" then
            return
        end
        if choice == "start" then
            return twist(player, vehicle, inf, function(how)
                ctx.startEngine(player, vehicle, inf, how)
            end)
        end
        beginWork(player, vehicle, inf, choice)
    end, { rate = 3 })

    addEventHandler("onPlayerQuit", root, function()
        pendingChoice[source] = nil
    end)

    -- Whether the barrel turns at all for this driver, to ACC or further: cb(true) with the key carried, with the
    -- wires hotwired, with a Screwdriver in a forced barrel, or on a vehicle with no ignition lock; else cb(false,
    -- why): NO_KEY, or IGN_NEED_SCREWDRIVER for a forced barrel.
    function M.turnable(player, vehicle, inf, cb)
        if
            not ign.needsKey(exports.data:vehicleType(inf.uname))
            or (getElementDimension(vehicle) ~= 0 and not inf.transient)
        then
            return cb(true)
        end
        hasKey(player, inf, function(has)
            if not isElement(player) or not isElement(vehicle) or info[vehicle] ~= inf then
                return
            end
            if getVehicleController(vehicle) ~= player or getVehicleEngineState(vehicle) then
                return
            end
            triggerClientEvent(player, "ignitionKeyKnown", vehicle, has)
            local held = exports.items:getHeld(player)
            local what, why = ign.turn(inf.ignition, has, held and held.uname)
            cb(what ~= false, why)
        end)
    end

    -- The driver turned the key to START: crank() runs when the ignition lets it. A vehicle with no ignition lock
    -- (a pushbike, an aircraft) cranks at once.
    function M.gate(player, vehicle, inf, crank)
        local vt = exports.data:vehicleType(inf.uname)
        -- The tutorial's transient Bobcat uses the ignition even in a private dimension.
        if not ign.needsKey(vt) or (getElementDimension(vehicle) ~= 0 and not inf.transient) then
            return crank()
        end
        hasKey(player, inf, function(has)
            if not stillDriving(player, vehicle, inf) then
                return
            end
            triggerClientEvent(player, "ignitionKeyKnown", vehicle, has)
            local held = exports.items:getHeld(player)
            local uname = held and held.uname
            local what, code = ign.turn(inf.ignition, has, uname)
            if what == "start" then
                if has then
                    ctx.alarm.stop(vehicle) -- its own key in the barrel quiets the alarm; a forced start does not
                    return crank("key")
                end
                return crank("screwdriver")
            end
            if uname == "LocksmithKit" then
                return cutKey(player, vehicle, inf, held)
            end
            local work = workFor(vehicle, inf, uname)
            if type(work) == "table" then
                -- more than one thing the tool could do here: the driver picks (client/ignition.lua)
                pendingChoice[player] = { vehicle = vehicle, options = work }
                return triggerClientEvent(player, "ignitionChoiceAsked", vehicle, work)
            end
            if what == "twist" then
                return twist(player, vehicle, inf, crank)
            end
            -- the tool in hand began its work (or a toast said why it could not): the dashboard alone shows the
            -- turn; else the driver is told what the barrel needs (engineCranked's hint)
            local begun, said = false, false
            if work then
                begun, said = beginWork(player, vehicle, inf, work)
            end
            ctx.engineCranked(player, vehicle, "NO_KEY", "nokey", not (begun or said) and code)
        end)
    end

    -- the dashboard draws the key in the barrel only when the driver carries it (hud/client/dashboard.lua)
    addEventHandler("onVehicleEnter", root, function(player, seat)
        local inf = info[source]
        if seat ~= 0 or not inf or not ign.needsKey(exports.data:vehicleType(inf.uname)) then
            return
        end
        local vehicle = source
        hasKey(player, inf, function(has)
            if isElement(player) and getPedOccupiedVehicle(player) == vehicle then
                triggerClientEvent(player, "ignitionKeyKnown", vehicle, has)
            end
        end)
    end)

    addEventHandler("lockpickSessionEnded", root, function(key, result, extra)
        local work = working[key]
        if not work then
            return
        end
        working[key] = nil
        local player, vehicle = source, work.vehicle
        local inf = isElement(vehicle) and info[vehicle]
        if not inf or inf.keyCode ~= work.keyCode or not stillDriving(player, vehicle, inf) then
            return
        end
        local function setIgnition(value)
            inf.ignition = value
            setElementData(vehicle, "vehicles.ignition", value, "broadcast", "deny")
            db.exec("UPDATE vehicles SET ignition = ? WHERE id = ?", { value, inf.id })
        end
        -- every short the loom took came out of the battery
        for _ = 1, tonumber(type(extra) == "table" and extra.sparks) or 0 do
            ctx.sparkDrain(vehicle, inf)
        end
        local sparks = tonumber(type(extra) == "table" and extra.sparks) or 0
        if type(extra) == "table" and extra.alarm then
            log.event("vehicle.immobiliserTripped", vehicleLine(vehicle, { player = player }))
            ctx.alarm.trip(vehicle, "immobiliser", player)
        elseif sparks > 0 then
            ctx.alarm.trip(vehicle, "spark", player, sparks)
        end
        if result == "snapped" or (result == "forced" and work.what == "bust") then
            ctx.alarm.trip(vehicle, result, player)
        end
        if result == "forced" and work.what == "bust" then
            setIgnition(ign.BUSTED)
            log.event("vehicle.ignitionBusted", vehicleLine(vehicle, { player = player }))
            toast(player, "IGN_BUSTDONE")
            return ctx.startEngine(player, vehicle, inf, "screwdriver")
        elseif result == "opened" and work.what == "pick" then
            log.event("vehicle.ignitionPicked", vehicleLine(vehicle, { player = player }))
            return ctx.startEngine(player, vehicle, inf, "pick")
        elseif result == "hotwired" and work.what == "wires" then
            setIgnition(ign.HOTWIRED)
            log.event("vehicle.hotwired", vehicleLine(vehicle, { player = player }))
            toast(player, "IGN_HOTWIRED")
            return ctx.startEngine(player, vehicle, inf, "twist")
        elseif result == "restored" and work.what == "restore" then
            setIgnition(ign.INTACT)
            log.event("vehicle.wiringRestored", vehicleLine(vehicle, { player = player }))
            return toast(player, "IGN_RESTORED")
        end
    end)

    -- A fresh vehicle with a glovebox may have its key in it (always, when `always`: a staff spawn).
    function M.stockKey(vehicle, inf, gloveboxId, always)
        local vt = exports.data:vehicleType(inf.uname)
        if not ign.needsKey(vt) then
            return
        end
        ensureKeyCode(inf)
        if not always and math.random() >= ign.KEY_IN_GLOVEBOX then
            return
        end
        local data = toJSON({ code = inf.keyCode, model = vt and vt.model or getElementModel(vehicle) })
        db.call("item_create_in_container", { "Key", gloveboxId }, function(res)
            local itemId = res and res.ok and res.payload and tonumber(res.payload.id or res.payload.item_id)
            if not itemId then
                return
            end
            db.exec("UPDATE items SET data = ? WHERE id = ?", { data, itemId })
            log.event("vehicle.keyLeftInGlovebox", { vehicle_id = inf.id, item_id = itemId })
        end)
    end

    return M
end
