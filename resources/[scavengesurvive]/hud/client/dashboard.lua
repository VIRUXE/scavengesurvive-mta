-- The driver's dashboard, bottom centre (rules in hud/shared/logic/dashboard.lua). It is drawn by a web page of its
-- own (web/src/dash, built into hud/dash/): a second passive browser of this resource beside the HUD strip, covering
-- the bottom centre of the screen. Each class of vehicle has a design there (logic.design picks it): the car's
-- analog cluster, a sports cluster, a classic's strip speedometer, a 4x4's cluster with its inclinometers, a heavy
-- truck's panel, a plant machine's plate, a tank's, a motorbike's pods, a scooter's and a quad's single pod, a
-- boat's console, a hovercraft's, and the panels of a helicopter, a plane and a jet.
-- This file stays the source of truth for everything that is a rule: the vehicle's state, which lamp is lit and when
-- it flashes, the key's performances and their sounds, the rev needle, the eased needles, the key's angle and the
-- swing of a hotwired column's wires. They are stepped every frame; at most every SEND_MS the view (the DashView of
-- web/src/dash) is built from them and sent when it changed. The page only draws what it is told, and smooths the
-- needles between two views. The armed vehicles (the Rhino, the Hunter, the Hydra) send their weapon's heat too:
-- heat is its share of the scale, missing in a vehicle with no weapon, and their designs make room for a
-- temperature gauge and an overheat caption.
-- The page reports the top edge of the design showing and the box of its radio face (the layout action): the skill
-- notice, ui's notes band and items' goggle battery line stay above that top while a dashboard shows (the
-- bottomSafeY export), and a click on the face opens the set's panel.
-- ctx = { canvas, logic }; start() makes the browser (once, at resource start), update(vehicle, vt) runs every frame.
-- luacheck: globals bottomSafeY radioFaceShown
return function(ctx)
    local canvas, logic = ctx.canvas, ctx.logic

    -- the designs the page knows (web/src/dash DesignName); a dev preview naming another shows none
    local DESIGNS = {
        standard = true,
        sports = true,
        classic = true,
        offroad = true,
        truck = true,
        plant = true,
        tank = true,
        motorbike = true,
        scooter = true,
        quad = true,
        boat = true,
        hovercraft = true,
        helicopter = true,
        plane = true,
        jet = true,
    }

    local PAGE, SCREEN = "dash/index.html", "dash"
    local SEND_MS = 33 -- the view is built and compared at most this often
    local SHOW_MS, HIDE_MS = 180, 220
    -- The page's place on hud's 640 x 480 canvas (x "center" anchored, so the designs keep their numbers): from 30
    -- units left of the left corner the on-foot radio readout keeps (117, where a design's ignition barrel stops) to
    -- 6 right of the edge the armed panels keep short of the HUD strip (485), a wider screen adding its extra half
    -- width to both; from Y_TOP down to the screen's bottom edge. Y_TOP is a few units over the tallest design (the
    -- 4x4's, top 392.8 with its lip at 391.4), room for rims and glows.
    local LEFT_CLEAR, RIGHT_CLEAR = 117 - 30, 485 + 6
    local Y_TOP = 384
    -- bottomSafeY while a dashboard shows and the page has not yet said where its top is: the tallest design's top,
    -- so nothing sits under it meanwhile; NO_TOP when none shows
    local DEFAULT_TOP, NO_TOP = 392, 480

    local LAMP = { fuel = logic.FUEL_LAMP }
    for _, lamp in ipairs(logic.LAMPS) do
        LAMP[lamp.key] = lamp
    end

    local web = nil -- the webview (nil until start, and for good when the browser cannot be made)
    -- what went to the page: whether the screen is open on it, the JSON sent last, the vehicle and design it showed,
    -- when the view was last built, the radio ref of that vehicle (for a click on the face) and the serial of the
    -- vehicle driven (DashView.vehicle: it changes with each vehicle sat in)
    local out = { opened = false, json = nil, vehicle = nil, design = nil, checkedAt = nil, ref = nil, serial = 0 }
    local shown = false -- the layer is showing (web.show)
    -- what the page reported for a design (the layout action): its top edge (canvas y) and the radio face's box
    -- ({ x, y, w, h } in page pixels, nil when that design shows none)
    local layout = { design = nil, top = nil, radio = nil }

    local performance = nil -- { kind = "crank" | "stall", code, vehicle, start }
    local preview = nil -- dashboardPreview overrides of the vehicle's state
    local needle, lastTick, lastVehicle, handling = 0, nil, nil, nil
    local keyAngle, keyVehicle = 0, nil -- the key's shown angle and the vehicle it was set for
    local keyKnown = { vehicle = nil, has = false } -- vehicles' ignitionKeyKnown: the driver carries its key
    local ignAct = nil -- how the ignition is being turned: { vehicle, how, code, start } (logic.ignitionAct)
    -- the loose wires of the hotwired vehicle driven: their colours, the two swings, the velocity last frame
    local wires = { vehicle = nil, colours = nil, sway = { logic.swayState(), logic.swayState() }, last = nil }
    local SWAY_HZ = { 1.5, 1.95 } -- the two swing rates of the wires (the page's wires follow one or the other)
    -- the eased needles of the speedometer and the small gauges
    local eased = { speed = 0, fuel = 0, volts = 0, heat = 0 }
    local weaponHeat = 0 -- vehicles' overheatChanged: the driver's weapon heat as a share of its maximum
    local speedTop = 160

    local function ease(current, target, dt, ms)
        return current + (target - current) * math.min(1, dt / ms)
    end

    -- v rounded to `places` decimals (none: whole), 0 for a number that is not one (NaN would break the page's JSON)
    local function round(v, places)
        v = tonumber(v) or 0
        if v ~= v or v == math.huge or v == -math.huge then
            return 0
        end
        local m = 10 ^ (places or 0)
        return math.floor(v * m + 0.5) / m
    end

    -- a colour as a table of its own: toJSON writes a table met a second time in one message as "^T^n", and the
    -- lamps share their colour tables (logic.RED, the lamp's own)
    local function rgbOf(rgb)
        return { rgb[1], rgb[2], rgb[3] }
    end

    local SOUND_VOLUME = 0.8
    local performanceSound = nil -- the sound of the performance playing, cut short when a new one starts

    local function cutSound()
        if isElement(performanceSound) then
            stopSound(performanceSound)
        end
        performanceSound = nil
    end

    -- how: the way the ignition was turned (engineCranked's second argument). Twisting hotwired wires together
    -- comes first: the performance and its sound start logic.leadMs(how) late, on the spark
    local function perform(kind, vehicle, code, how)
        if not isElement(vehicle) or vehicle ~= getPedOccupiedVehicle(localPlayer) then
            return
        end
        local lead = kind == "crank" and logic.leadMs(how) or 0
        local p = { kind = kind, code = code or nil, vehicle = vehicle, start = getTickCount() + lead }
        performance = p
        ignAct = kind == "crank"
                and how
                and { vehicle = vehicle, how = how, code = code or nil, start = getTickCount() }
            or nil
        cutSound()
        local function sound()
            if performance ~= p or getPedOccupiedVehicle(localPlayer) ~= vehicle then
                return -- another turn of the key, or the driver got out, during the lead-in
            end
            if lead > 0 then
                local spark = playSound("sounds/" .. logic.SPARK_SOUND .. ".wav", false)
                if spark then
                    setSoundVolume(spark, SOUND_VOLUME)
                end
            end
            local name = logic.soundFor(p)
            if name then
                performanceSound = playSound("sounds/" .. name .. ".wav", false)
                if performanceSound then
                    setSoundVolume(performanceSound, SOUND_VOLUME)
                end
            end
        end
        if lead > 0 then
            setTimer(sound, lead, 1)
        else
            sound()
        end
    end

    -- getting out cuts the key's sound off with the dashboard
    addEventHandler("onClientPlayerVehicleExit", localPlayer, cutSound)

    -- vehicles: the driver turned the key (code false: it started) or the engine died under them
    addEventHandler("engineCranked", root, function(code, how)
        perform("crank", source, code, how)
    end)
    -- vehicles: whether the driver carries this vehicle's key, on getting in and on every turn of the ignition
    addEventHandler("ignitionKeyKnown", root, function(has)
        keyKnown.vehicle, keyKnown.has = source, has == true
    end)
    -- vehicles: the lights were asked for on a dead battery: a relay click (the dim flicker is the server's)
    addEventHandler("lightsFlickered", root, function()
        if source ~= getPedOccupiedVehicle(localPlayer) then
            return
        end
        local click = playSound("sounds/crank_dead.wav", false)
        if click then
            setSoundVolume(click, SOUND_VOLUME)
        end
    end)
    addEventHandler("engineStalled", root, function(code)
        perform("stall", source, code)
    end)
    -- vehicles: the heat of the armed vehicle's weapon, whenever it changes while its driver sits in it
    addEventHandler("overheatChanged", localPlayer, function(heat, max)
        weaponHeat = logic.heatShare(heat, max)
    end)
    addEventHandler("overheatEnded", localPlayer, function()
        weaponHeat = 0
    end)

    local function stateOf(vehicle, vt)
        local kind = getVehicleType(vehicle)
        local matrix = getElementMatrix(vehicle)
        local _, _, z = getElementPosition(vehicle)
        local vx, vy, vz = getElementVelocity(vehicle)
        local pitch, roll, heading = logic.attitude(matrix[1], matrix[2], matrix[3])
        local s = {
            bay = getElementData(vehicle, "vehicles.bay") == true,
            battery = tonumber(getElementData(vehicle, "vehicles.battery")),
            engine = getVehicleEngineState(vehicle),
            acc = getElementData(vehicle, "vehicles.acc") == true,
            lights = getVehicleOverrideLights(vehicle) == 2,
            locked = (tonumber(getElementData(vehicle, "vehicles.locked")) or 0) ~= 0,
            handbrake = getElementData(vehicle, "vehicles.handbrake") == 1,
            health = getElementHealth(vehicle),
            fuel = tonumber(getElementData(vehicle, "vehicles.fuel")) or 0,
            maxFuel = vt and vt.maxFuel or 0,
            kmh = logic.kmh(vx, vy, vz),
            -- what the flight and marine instruments read
            pitch = pitch,
            roll = roll,
            heading = heading,
            altitude = logic.feet(z),
            climb = logic.verticalFpm(vz),
            rotor = kind == "Helicopter" and logic.rotorShare(getVehicleRotorSpeed(vehicle)) or 0,
            gearDown = kind ~= "Plane" or getVehicleLandingGearDown(vehicle) ~= false,
            -- the ignition lock: 0 intact, 1 hotwired, 2 forced, nil on a vehicle that has none
            ignition = tonumber(getElementData(vehicle, "vehicles.ignition")),
            hasKey = keyKnown.vehicle == vehicle and keyKnown.has,
            -- the weapon's heat as a share of what it stands, nil in a vehicle that has no weapon
            heat = logic.ARMED_MODELS[vt and vt.model or getElementModel(vehicle)] and weaponHeat or nil,
        }
        for k, v in pairs(preview or {}) do
            s[k] = v
        end
        return s
    end

    -- a new vehicle under the driver: its handling (gears, top speed), the needles back at rest and a new serial,
    -- which tells the page to put its own needles back at rest too
    local function track(vehicle)
        if vehicle ~= lastVehicle then
            lastVehicle, handling, needle = vehicle, getVehicleHandling(vehicle), 0
            speedTop = logic.speedScale(handling and handling.maxVelocity)
            eased.speed, eased.fuel, eased.volts, eased.heat = 0, 0, 0, 0
            out.serial = out.serial + 1
        end
    end

    -- The needle follows the engine sound, not the gearbox (shared/logic/dashboard.lua revStep): its state is
    -- stepped here every frame from the throttle, the speed and the real gear.
    local rev, revVehicle, lastKmh = logic.revState(), nil, 0
    local revModel = nil -- the model its engine sound belongs to: the type's own, an addon mesh has another id

    local function targetRpm(vehicle, s, dt)
        if not s.engine or vehicle ~= revVehicle then
            if vehicle ~= revVehicle then
                local uname = getElementData(vehicle, "vehicles.type")
                local vt = uname and exports.data:vehicleType(uname)
                revModel = type(vt) == "table" and vt.model or getElementModel(vehicle)
            end
            rev, revVehicle, lastKmh = logic.revState(), vehicle, s.kmh or 0
            if not s.engine then
                return 0
            end
        end
        local gear = getVehicleCurrentGear(vehicle)
        local vx, vy, vz = getElementVelocity(vehicle)
        local speed = math.sqrt(vx * vx + vy * vy + vz * vz)
        logic.revStep(rev, dt or 0, {
            throttle = getPedControlState(localPlayer, "accelerate") and gear ~= 0,
            kmh = s.kmh,
            rising = (s.kmh or 0) > lastKmh,
            climbing = speed > 0 and vz / speed > 0.2,
            realGear = gear,
            gears = handling and handling.numberOfGears,
            model = revModel,
        })
        lastKmh = s.kmh or 0
        return logic.rpm(rev, s.kmh, handling and handling.maxVelocity)
    end

    -- the first time this player drives a hotwired vehicle: the server shows the tip, if /tooltips is on
    local HOTWIRE_TIP_FLAG = "@hotwire_tip_seen"
    local hotwireTipDue = not fileExists(HOTWIRE_TIP_FLAG)
    local function hotwireTip()
        hotwireTipDue = false
        local flag = fileCreate(HOTWIRE_TIP_FLAG)
        if flag then
            fileClose(flag)
        end
        triggerServerEvent("hotwireTipRequested", localPlayer)
    end

    -- What the ignition shows this frame (the view's `ign`): look ("key" | "empty" | "wires" | "forced"), and from
    -- the way it is being turned: join (the two wire ends, 0 apart .. 1 touching), spark (ms since they touched)
    -- with its flash 0..1, jiggle (degrees the barrel shakes), tool ("screwdriver" | "pick"); for the wires their
    -- colours, sway (the two swings) and buzz (the engine shaking them).
    local function ignitionOf(vehicle, s, now, dt)
        local res = { look = logic.ignitionLook(s.ignition, s.hasKey), join = 0, jiggle = 0, now = now }
        local act = nil
        if ignAct and ignAct.vehicle == vehicle then
            act = logic.ignitionAct(ignAct.how, ignAct.code, now - ignAct.start)
        end
        if act then
            res.join, res.jiggle = act.join or 0, act.jiggle or 0
            res.spark, res.flash, res.tool, res.seed = act.spark, act.flash, act.tool, ignAct.start % 89
        else
            ignAct = nil
        end
        if res.look ~= "wires" then
            wires.vehicle = nil
            return res
        end
        local vx, vy, vz = getElementVelocity(vehicle)
        if wires.vehicle ~= vehicle then
            local seed = tonumber(getElementData(vehicle, "vehicles.id")) or getElementModel(vehicle)
            wires.vehicle, wires.colours, wires.last = vehicle, logic.wireColours(seed), nil
            wires.sway = { logic.swayState(), logic.swayState() }
        end
        -- sideways acceleration in m/s2 from the change in velocity (0.02 s units) along the vehicle's right
        local accel, last = 0, wires.last
        if last and dt > 0 then
            local right = getElementMatrix(vehicle)[1]
            local dv = (vx - last[1]) * right[1] + (vy - last[2]) * right[2] + (vz - last[3]) * right[3]
            accel = dv * 50 / (dt / 1000)
        end
        wires.last = { vx, vy, vz }
        for i, st in ipairs(wires.sway) do
            logic.swayStep(st, s.sway or accel, dt, SWAY_HZ[i]) -- s.sway: dev preview, m/s2
        end
        res.colours, res.sway, res.buzz = wires.colours, wires.sway, s.engine
        if hotwireTipDue and not preview then
            hotwireTip()
        end
        return res
    end

    -- whether lamp `key` shows lit in frame f and in which colour, a performance's shot laid over its state
    local function lampShows(f, key)
        local lamp, st, shot = LAMP[key], f.lamps[key], f.shot
        local on = logic.lit(st.mode, f.now)
        local rgb = st.colour or lamp.colour
        if shot then
            if shot.bulb or (shot.solid and shot.solid[key]) then
                on = true
            end
            if shot.flash == key then
                on, rgb = logic.lit("fast", f.now), logic.RED
            end
        end
        return (on and f.powered and f.glow > 0) == true, rgb
    end

    -- whether the overheat caption shows lit: flashing fast while the weapon is over the warning mark, lit
    -- in the bulb check
    local function heatLamp(f)
        if not f.powered or f.glow <= 0 then
            return false
        end
        if f.shot and f.shot.bulb then
            return true
        end
        return (logic.heatWarning(f.s.heat) and logic.lit("fast", f.now)) == true
    end

    local function radioRunning()
        local res = getResourceFromName("radio")
        return res and getResourceState(res) == "running"
    end

    -- the radio resource's activeState, asked at most every ACTIVE_MS
    local ACTIVE_MS = 250
    local activeCache, activeAt = false, nil
    local function activeRadio()
        local now = getTickCount()
        if activeAt and now - activeAt < ACTIVE_MS then
            return activeCache
        end
        activeAt = now
        activeCache = false
        if radioRunning() then
            local ok, st = pcall(function()
                return exports.radio:activeState()
            end)
            activeCache = ok and type(st) == "table" and st or false
        end
        return activeCache
    end

    -- What the radio face shows: { ref, kind, on, freq, quality, station, transmitting }. From the radio resource's
    -- activeState when the driver's active radio is this vehicle's (with the signal), else from the vehicles.radio
    -- element data the vehicles server publishes (no signal known). The dev preview's `radio` table is laid over it.
    local function radioOf(vehicle, s)
        local id = tonumber(getElementData(vehicle, "vehicles.id"))
        local ref = id and ("vehicle:" .. id) or nil
        local pub = getElementData(vehicle, "vehicles.radio")
        pub = type(pub) == "table" and pub or {}
        local r = { ref = ref, kind = pub.kind, on = pub.on == true or pub.on == 1, freq = tonumber(pub.freq) }
        if ref then
            local st = activeRadio()
            if st and st.ref == ref then
                r.kind = st.kind or r.kind
                r.on = st.on == true or st.on == 1
                r.freq = tonumber(st.freq) or r.freq
                r.quality = tonumber(st.quality)
                r.station = st.station
                r.transmitting = st.transmitting == true
            end
        end
        if type(s.radio) == "table" then
            for k, v in pairs(s.radio) do
                r[k] = v
            end
        end
        return r
    end

    -- a ui list or dialog is open (the inventory, a menu, a question): a click on the face is theirs
    local function uiBusy()
        local res = getResourceFromName("ui")
        if not res or getResourceState(res) ~= "running" then
            return false
        end
        local ok, busy = pcall(function()
            return exports.ui:listIsOpen() == true or exports.ui:dialogIsOpen() == true
        end)
        return ok and busy
    end

    -- the design a vehicle type's driver sees, or nil for none (the dev preview can force one)
    local function designOf(vt)
        local name = logic.design(vt)
        if name and preview and preview.design then
            name = preview.design
        end
        return name and DESIGNS[name] and name or nil
    end

    -- The page's rect for a screen sw x sh in whole pixels (see LEFT_CLEAR): at 4:3 or any other aspect that is
    -- 87 canvas units from the left edge to 149 from the right, Y_TOP to the bottom.
    local function rect(sw, sh)
        local c = canvas.new(sw, sh)
        local half = sw / c.s / 2
        local x1 = math.floor(canvas.x(c, LEFT_CLEAR - (half - 320), "center"))
        local x2 = math.ceil(canvas.x(c, RIGHT_CLEAR + (half - 320), "center"))
        local y1 = math.floor(canvas.y(c, Y_TOP))
        return x1, y1, x2 - x1, sh - y1
    end

    -- a box the page reported, { x, y, w, h } in page pixels, or nil
    local function readBox(r)
        if type(r) ~= "table" then
            return nil
        end
        local x, y = tonumber(r.x or r[1]), tonumber(r.y or r[2])
        local w, h = tonumber(r.w or r[3]), tonumber(r.h or r[4])
        if not (x and y and w and h) or w <= 0 or h <= 0 or w > 100000 or h > 100000 then
            return nil
        end
        return { x, y, w, h }
    end

    -- the page lays the design out and says where its top edge is (canvas y) and its radio face (page pixels).
    -- A report naming another design than the one sent last (args.design, when the page sends it) is a late one.
    local function onAction(screen, action, args)
        if screen ~= SCREEN or action ~= "layout" or type(args) ~= "table" or not out.design then
            return
        end
        local top = tonumber(args.top)
        if not top or top ~= top or top < 0 or top > 480 then
            return
        end
        if args.design ~= nil and args.design ~= out.design then
            return
        end
        layout = { design = out.design, top = top, radio = readBox(args.radio) }
    end

    -- the layer shows or goes (the page keeps its last picture while it fades out)
    local function setShown(want)
        if want == shown or not web then
            return
        end
        shown = want
        if want then
            web.show(1, SHOW_MS)
        else
            web.show(0, HIDE_MS)
        end
    end

    -- the radio face's box the page reported for the design showing, or nil
    local function faceBox()
        if not shown or layout.design ~= out.design then
            return nil
        end
        return layout.radio
    end

    -- One frame of the dashboard of `vehicle` (vt: its data vehicle type, name its design): the vehicle's state, the
    -- performance's shot, the backlight, the needles, the key and the ignition, all stepped by the time since the
    -- last frame. Returns the frame the view is built from.
    local function step(vehicle, vt, name)
        local now = getTickCount()
        local dt = lastTick and math.max(0, math.min(100, now - lastTick)) or 0
        lastTick = now
        track(vehicle)
        local s = stateOf(vehicle, vt)
        local powered = logic.powered(s)
        local shot = nil
        if performance and performance.vehicle == vehicle then
            if now < performance.start then
                shot = {} -- the lead-in of a hotwired start: the wires swing together, nothing else has begun
            else
                shot = logic.sample(performance, now - performance.start, math.random)
            end
        end
        if not shot then
            performance = nil
        end
        local glow = powered and (s.engine and 1 or 0.75) or 0
        if shot and (shot.bulb or shot.rpm) then
            glow = powered and 1 or 0 -- the key is turned: full backlight while the starter runs
        end
        if shot and shot.glow then
            glow = powered and shot.glow or 0
        end
        if shot and shot.rpm then
            needle = shot.rpm
        elseif s.rpmShare then
            needle = s.rpmShare * logic.MAX_RPM -- dev preview
        else
            needle = logic.needle(needle, targetRpm(vehicle, s, dt), dt)
        end
        local volts = shot and shot.volts or logic.volts(s)
        eased.speed = ease(eased.speed, powered and s.kmh or 0, dt, 120)
        eased.fuel = ease(eased.fuel, powered and logic.fuelShare(s.fuel, s.maxFuel) or 0, dt, 350)
        eased.volts = ease(eased.volts, logic.voltShare(volts), dt, shot and 60 or 250)
        eased.heat = ease(eased.heat, powered and s.heat or 0, dt, 180)

        local pos = logic.keyPosition(s, shot)
        local keyTarget = logic.KEY_ANGLES[pos]
        if vehicle ~= keyVehicle then
            keyVehicle, keyAngle = vehicle, keyTarget -- the key is already where it is on getting in
        end
        keyAngle = logic.keyStep(keyAngle, keyTarget, dt)

        return {
            vehicle = vehicle,
            vt = vt,
            design = name,
            s = s,
            powered = powered,
            glow = glow,
            shot = shot,
            now = now,
            rpmShare = powered and math.max(0, math.min(1, needle / logic.MAX_RPM)) or 0,
            keyPos = pos,
            keyAngle = keyAngle,
            ign = ignitionOf(vehicle, s, now, dt),
        }
    end

    -- The view of frame f (web/src/dash DashView), rounded so that a parked vehicle sends nothing new: shares to 3
    -- decimals, km/h and degrees to 1, feet whole, feet per minute to tens, the backlight to 2. Every table in it is
    -- its own (rgbOf); nil fields are left out of the JSON (the page reads them as null, an empty list as []).
    local function viewOf(f)
        local s, ign = f.s, f.ign
        local sw, sh = guiGetScreenSize()
        local c = canvas.new(sw, sh)
        local left, top = web.rect()
        f.lamps = logic.lamps(s)
        local lamps = {}
        for key in pairs(LAMP) do
            local on, rgb = lampShows(f, key)
            lamps[key] = { on = on, rgb = rgbOf(rgb) }
        end
        local colours = nil
        if ign.colours then
            colours = {}
            for i, rgb in ipairs(ign.colours) do
                colours[i] = rgbOf(rgb)
            end
        end
        local sway = ign.sway
        local r = radioOf(f.vehicle, s)
        out.ref = r.ref
        local model = f.vt and f.vt.model or getElementModel(f.vehicle)
        return {
            px = round(canvas.len(c, 1), 4),
            half = round(sw / c.s / 2, 3),
            x0 = round(320 + (left - sw / 2) / c.s, 3),
            y0 = round(top / c.s, 3),
            design = f.design,
            vehicle = out.serial,
            model = tonumber(model) or 0,
            speedTop = speedTop,
            topKmh = round(handling and handling.maxVelocity, 1),
            powered = f.powered == true,
            glow = round(f.glow, 2),
            bulb = (f.shot and f.shot.bulb) == true,
            slow = logic.lit("slow", f.now),
            fast = logic.lit("fast", f.now),
            kmh = round(s.kmh, 1),
            speed = round(eased.speed, 1),
            rpm = round(f.rpmShare, 3),
            fuel = round(eased.fuel, 3),
            volts = round(eased.volts, 3),
            heat = s.heat ~= nil and round(eased.heat, 3) or nil,
            heatLamp = heatLamp(f),
            cranking = f.shot ~= nil and f.shot.rpm ~= nil,
            gear = tonumber(getVehicleCurrentGear(f.vehicle)) or 0,
            lamps = lamps,
            key = { pos = f.keyPos, angle = round(f.keyAngle, 1) },
            ign = {
                look = ign.look,
                join = round(ign.join, 3),
                jiggle = round(ign.jiggle, 1),
                spark = ign.spark and round(ign.spark) or nil,
                flash = round(ign.flash, 3),
                tool = ign.tool,
                seed = ign.seed or 0,
                colours = colours,
                sway = sway and { round(sway[1].x, 2), round(sway[2].x, 2) } or { 0, 0 },
                buzz = ign.buzz == true,
            },
            radio = {
                kind = type(r.kind) == "string" and r.kind or "",
                on = r.on == true,
                freq = tonumber(r.freq),
                quality = r.quality and round(r.quality, 3) or nil,
                transmitting = r.transmitting == true,
            },
            engine = s.engine == true,
            lights = s.lights == true,
            locked = s.locked == true,
            handbrake = s.handbrake == true,
            throttle = getPedControlState(localPlayer, "accelerate") == true,
            brake = getPedControlState(localPlayer, "brake_reverse") == true,
            pitch = round(s.pitch, 1),
            roll = round(s.roll, 1),
            heading = round(s.heading, 1),
            altitude = round(s.altitude),
            climb = round((tonumber(s.climb) or 0) / 10) * 10,
            rotor = round(s.rotor, 3),
            gearDown = s.gearDown ~= false,
        }
    end

    -- the view sent: opened on the page the first time (once it is ready), an update after, only when its JSON
    -- differs from the last one sent
    local function send(view, vehicle, name)
        local ok, json = pcall(toJSON, view, true)
        if not ok or type(json) ~= "string" or json == out.json then
            return
        end
        if not out.opened then
            if not (web.isAvailable() and web.open(SCREEN, view)) then
                return
            end
            out.opened = true
        elseif not web.update(SCREEN, view) then
            return
        end
        out.json, out.vehicle, out.design = json, vehicle, name
    end

    -- Every frame, from hud's onClientRender: `vehicle` is the vehicle the local player drives while a dashboard
    -- is due (spawned, alive, not hidden, not spectating; nil otherwise), vt its data vehicle type. Steps the frame,
    -- sends the view when it is time (at once for a new vehicle or design) and shows the layer; with no vehicle, or
    -- one whose type has no dashboard (a bicycle, a trailer), the layer goes and nothing is built.
    local function update(vehicle, vt)
        local name = web and vehicle and isElement(vehicle) and designOf(vt) or nil
        if not name then
            setShown(false)
            return
        end
        local f = step(vehicle, vt, name)
        local changed = out.opened and (vehicle ~= out.vehicle or name ~= out.design)
        if changed or not out.checkedAt or f.now - out.checkedAt >= SEND_MS then
            out.checkedAt = f.now
            send(viewOf(f), vehicle, name)
        end
        setShown(out.opened)
    end

    -- the browser, once at resource start; kept for the life of the resource, shown and hidden by update
    local function start()
        if web then
            return
        end
        local ok, made = pcall(function()
            local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
            return webview.create({ page = PAGE, passive = true, rect = rect, onAction = onAction })
        end)
        web = ok and made or nil
    end

    -- a click on the radio face with the cursor up opens the vehicle's radio panel (not while a ui list or dialog
    -- is open over it): the box the page reported, from the browser's place on the screen
    addEventHandler("onClientClick", root, function(button, state, x, y)
        if button ~= "left" or state ~= "down" or not isCursorShowing() then
            return
        end
        local box, ref = faceBox(), out.ref
        if not box or not ref then
            return
        end
        local left, top = web.rect()
        local x1, y1 = left + box[1], top + box[2]
        if x < x1 or x > x1 + box[3] or y < y1 or y > y1 + box[4] then
            return
        end
        if uiBusy() then
            return
        end
        if radioRunning() then
            pcall(function()
                exports.radio:panelOpen(ref)
            end)
        end
    end)

    -- export: the canvas y of the top of whatever holds the bottom centre of the screen: the dashboard's top edge
    -- as its page reported it while one shows for this driver (DEFAULT_TOP until it has), 480 otherwise. ui's notes
    -- band and items' goggle battery line end above it.
    function bottomSafeY()
        if not shown then
            return NO_TOP
        end
        if layout.design == out.design and layout.top then
            return layout.top
        end
        return DEFAULT_TOP
    end

    -- export: the driver's dashboard is showing its radio face: the radio resource's own readout stays hidden then,
    -- so the set shows in one place. A passenger, or a driver of a design with no face (motorbike, scooter, quad,
    -- even with a dispatch set), gets false.
    function radioFaceShown()
        return faceBox() ~= nil
    end

    -- dev preview: overrides (a table of state fields: battery, bay, engine, acc, lights, locked, health, fuel,
    -- maxFuel, kmh, rpmShare, pitch, roll, heading, altitude, climb, rotor, gearDown, heat (the weapon's, 0 .. 1; only
    -- an armed vehicle's dashboard shows it), radio = { on, freq, quality, kind, transmitting } over what the radio
    -- face shows (kind "dispatch" shows the dispatch set), and design = the name of a
    -- design to show instead of the vehicle's own) replace the vehicle's own until cleared with false (nil keeps
    -- them); kind "crank" | "stall" with a code plays that performance on the vehicle driven, as if vehicles had
    -- sent it. The ignition: ignition = 0 intact | 1 hotwired | 2 forced | false (no lock), hasKey = true | false,
    -- sway = a sideways acceleration in m/s2 held on the hotwired wires; `how` is engineCranked's second argument
    -- ("key" | "twist" | "screwdriver" | "pick" | "nokey"), e.g. ({ ignition = 1 }, "crank", "SPARK", "twist")
    local function setPreview(overrides, kind, code, how)
        if overrides == false then
            preview = nil
        elseif type(overrides) == "table" then
            preview = overrides
        end
        if kind == "crank" or kind == "stall" then
            perform(kind, getPedOccupiedVehicle(localPlayer), code, how)
        end
        return true
    end

    return { start = start, update = update, preview = setPreview }
end
