-- Vehicle radios: the set built into a vehicle (the radio resource's device kinds, radio/shared/logic/devices.lua).
-- Which vehicles have one and of what kind follows the driver's dashboard design: exports.radio:kindOfVehicle of
-- the type and exports.hud:dashboardDesign of it (a server never reads another resource's files). Its settings
-- { on, freq, vol, mem } live in the vehicles.radio JSON column (NULL: a fresh set, devices.data defaults) and are
-- published as the "vehicles.radio" element data { kind, on (1 | false), freq, vol, powered } for every client (the
-- radio resource plays stations on the vehicle from it while on and powered, the dashboard's radio face reads it);
-- powered is published again when it changes (powerCheck: the key in ACC, the engine, the battery and its bay). A
-- vehicle created while radio or hud is not running yet waits in `pending` and is resolved once both run (on their
-- start and every RETRY_MS while any wait). The radio resource changes the settings through radioWrite and logs
-- them; nothing is logged here.
-- ctx = { db, util, batteryLevel, infoOf = fn(vehicle) -> its info row }
-- luacheck: globals radioState radioWrite
return function(ctx)
    local db, batteryLevel, infoOf = ctx.db, ctx.batteryLevel, ctx.infoOf
    local RETRY_MS = 10000
    local pending = {} -- vehicle -> its vehicles.radio column (JSON text, or false for NULL)
    local retryTimer = nil

    local function running(name)
        local res = getResourceFromName(name)
        return res and getResourceState(res) == "running"
    end

    -- the radio and hud exports both answer now
    local function ready()
        return running("radio") and running("hud")
    end

    -- a device's stored state, every field valid (radio's devices.data); nil while radio is not running
    local function deviceData(t)
        if not running("radio") then
            return nil
        end
        local d = exports.radio:deviceData(t)
        if type(d) ~= "table" then
            return nil
        end
        d.mem = type(d.mem) == "table" and d.mem or {}
        return d
    end

    -- what the column keeps: the memories as a full array (0 for an empty one) so that JSON keeps them in order
    local function stored(d)
        return {
            on = d.on == 1 and 1 or 0,
            freq = d.freq,
            vol = d.vol,
            mem = { d.mem[1] or 0, d.mem[2] or 0, d.mem[3] or 0 },
        }
    end

    -- the same rule as the dashboard's lamps (hud dashboard logic powered): the key in ACC or the engine running,
    -- and a battery in the bay of a vehicle that has one
    local function powered(v, inf)
        return (getVehicleEngineState(v) or inf.acc or false) and (not inf.bay or batteryLevel(inf) ~= nil) or false
    end

    -- the element data, set only when something in it changed
    local function publish(v, inf)
        local on = inf.radio.on == 1 and 1 or false
        local pw = powered(v, inf) and true or false
        local key =
            string.format("%s|%s|%.2f|%d|%s", inf.radioKind, tostring(on), inf.radio.freq, inf.radio.vol, tostring(pw))
        if key == inf.radioPublished then
            return
        end
        inf.radioPublished = key
        setElementData(v, "vehicles.radio", {
            kind = inf.radioKind,
            on = on,
            freq = inf.radio.freq,
            vol = inf.radio.vol,
            powered = pw,
        }, "broadcast", "deny")
    end

    -- the set's kind and state from its column; false while radio or hud is not running (try again later)
    local function resolve(v, raw)
        local inf = isElement(v) and infoOf(v)
        if not inf then
            return true -- gone: nothing to wait for
        end
        if not ready() then
            return false
        end
        local vt = exports.data:vehicleType(inf.uname)
        local fields = type(vt) == "table"
                and {
                    uname = vt.uname,
                    category = vt.category,
                    dash = vt.dash,
                    noEngine = vt.noEngine,
                    maxFuel = vt.maxFuel,
                }
            or inf.uname
        local design = exports.hud:dashboardDesign(fields)
        local kind = exports.radio:kindOfVehicle(inf.uname, design or false)
        if kind == nil then
            return false -- the call failed (radio is starting or broke): not the same as a vehicle without a set
        end
        inf.radioKind = type(kind) == "string" and kind or nil
        if not inf.radioKind then
            return true
        end
        local data = type(raw) == "string" and raw ~= "" and fromJSON(raw) or nil
        local d = deviceData(data)
        if not d then
            inf.radioKind = nil
            return false
        end
        inf.radio = d
        inf.radioSaved = toJSON(stored(d), true)
        inf.radioPublished = nil
        publish(v, inf)
        return true
    end

    local function retryPending()
        for v, raw in pairs(pending) do
            if not isElement(v) or resolve(v, raw) then
                pending[v] = nil
            end
        end
        if next(pending) == nil and retryTimer then
            if isTimer(retryTimer) then
                killTimer(retryTimer)
            end
            retryTimer = nil
        end
    end

    -- the set's state from the vehicles.radio column (JSON text, or nil/false for NULL), at create
    local function load(v, row)
        local raw = type(row.radio) == "string" and row.radio or false
        if resolve(v, raw) then
            pending[v] = nil
            return
        end
        pending[v] = raw
        if not retryTimer then
            retryTimer = setTimer(retryPending, RETRY_MS, 0)
        end
    end

    -- radio or hud (re)started: the vehicles that waited for them get their set now (a moment later, once its
    -- exports answer)
    addEventHandler("onResourceStart", root, function(res)
        local name = getResourceName(res)
        if (name == "radio" or name == "hud") and next(pending) ~= nil then
            setTimer(retryPending, 1000, 1)
        end
    end)

    -- the set's power may have changed (key, engine, battery, bay): published again when it did. Cheap when not.
    local function powerCheck(v, inf)
        if inf and inf.radioKind and inf.radio and isElement(v) then
            publish(v, inf)
        end
    end

    -- the set is switched on: with the key in ACC and the engine off it draws on the battery (battery.radioDrain)
    local function isOn(inf)
        return inf.radioKind ~= nil and inf.radio ~= nil and inf.radio.on == 1
    end

    -- export: the vehicle's radio, false when it has none: { kind, data (devices.data shape), powered, id }
    function radioState(v)
        local inf = isElement(v) and infoOf(v)
        if not inf or not inf.radioKind or not inf.radio then
            return false
        end
        local d = inf.radio
        local data = { on = d.on, freq = d.freq, vol = d.vol, mem = { d.mem[1], d.mem[2], d.mem[3] } }
        return { kind = inf.radioKind, data = data, powered = powered(v, inf), id = inf.id }
    end

    -- export: new settings for the vehicle's radio (devices.data shape; only on, freq, vol and mem are kept), saved
    -- to the vehicles.radio column and published. false when the vehicle has no radio.
    function radioWrite(v, data)
        local inf = isElement(v) and infoOf(v)
        if not inf or not inf.radioKind or type(data) ~= "table" then
            return false
        end
        local d = deviceData(data)
        if not d then
            return false
        end
        d.battery, d.ear, d.mode = nil, nil, nil -- a vehicle's set runs off the vehicle, has no earpiece, no broadcast
        inf.radio = d
        publish(v, inf)
        local json = toJSON(stored(d), true)
        if json ~= inf.radioSaved then
            inf.radioSaved = json
            -- toJSON wraps the object in an array: the column keeps the bare object
            db.exec("UPDATE vehicles SET radio = ? WHERE id = ?", { json:sub(2, -2), inf.id })
        end
        return true
    end

    return { load = load, isOn = isOn, powerCheck = powerCheck }
end
