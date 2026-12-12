-- The driver's dashboard, bottom centre (rules in hud/shared/logic/dashboard.lua). Each class of vehicle has a
-- design of its own in client/dashboards/<name>.lua (logic.design picks it): the car's analog cluster, a sports
-- cluster, a classic's strip speedometer, a 4x4's cluster with its inclinometers, a heavy truck's panel, a plant
-- machine's plate, a tank's, a motorbike's pods, a scooter's and a quad's single pod, a boat's console, a
-- hovercraft's, and the panels of a helicopter, a plane and a jet. This file is what they
-- share: the vehicle's state, the key's performances and sounds, the eased needles and a kit of drawing parts
-- (dials, needles, lamps, the ignition barrel, an artificial horizon, a heading tape). The armed vehicles (the
-- Rhino, the Hunter, the Hydra) read their weapon's heat here too: f.s.heat is its share of the scale, nil in a
-- vehicle with no weapon, and their designs make room for a temperature gauge and an overheat caption.
-- A design is `function(kit) return { top = <canvas y of its top edge>, draw = function(f) end } end`; f is the
-- frame built in M.draw. The skill notice moves above `top` while a dashboard shows, and so do ui's action text and
-- help tip and items' goggle battery line (the bottomSafeY export). Every design with a vehicle radio (radio
-- resource devices.DESIGN_KIND) draws the set's face right of its cluster (kit.radioFit, L.radio).
-- ctx = { canvas, c, logic, load }.
-- luacheck: globals bottomSafeY radioFaceShown
return function(ctx)
    local canvas, c, logic = ctx.canvas, ctx.c, ctx.logic
    local M = {}

    local DESIGNS = {
        "standard",
        "sports",
        "classic",
        "offroad",
        "truck",
        "plant",
        "tank",
        "motorbike",
        "scooter",
        "quad",
        "boat",
        "hovercraft",
        "helicopter",
        "plane",
        "jet",
    }

    -- the ignition switch: a chrome barrel on its own plate, the key turning through its positions
    local IGN_R, IGN_TICK_R = 8.5, 14.5

    local P = {
        HOOD = tocolor(14, 14, 16, 250),
        HOOD_RIM = tocolor(58, 58, 62, 250),
        HOOD_EDGE = tocolor(90, 90, 96, 255),
        FACE = tocolor(6, 6, 8, 255),
        CHROME = tocolor(150, 150, 156, 255),
        CHROME_DARK = tocolor(48, 48, 52, 255),
        UNLIT_LAMP = tocolor(38, 38, 40, 255),
        UNLIT_INK = { 70, 70, 72 }, -- printed markings with the backlight off
        LIT_INK = { 236, 232, 220 }, -- warm white backlight
        NEEDLE_LIT = { 255, 72, 30 },
        NEEDLE_DARK = { 120, 50, 30 },
        LCD_BACK = tocolor(10, 16, 12, 255),
        LCD_INK = { 120, 255, 170 },
        AMBER = { 0xFF, 0xA8, 0x00 },
        GREEN = { 0x33, 0xFF, 0x33 },
        RED = logic.RED,
        SKY = { 60, 130, 210 },
        GROUND = { 120, 78, 40 },
    }
    local TICK = { off = { 170, 170, 170 }, acc = P.AMBER, start = { 0xFF, 0x22, 0x22 } }
    local KEY = tocolor(235, 200, 95, 255) -- the key's brass bow
    local KEY_EDGE = tocolor(110, 85, 30, 255)
    local KEY_SHINE = tocolor(255, 240, 190, 255)
    local SLOT = tocolor(0, 0, 0, 255)
    -- the ignition without its key: bare copper wire ends, the spark between them, bright gouges in a forced
    -- barrel, the steel and the handle of the tool turning it
    local IGN = {
        WIRE_EDGE = tocolor(12, 12, 14, 255),
        COPPER = tocolor(214, 128, 62, 255),
        COPPER_TIP = tocolor(255, 196, 120, 255),
        SPARK_CORE = { 255, 250, 225 },
        SPARK_HALO = { 150, 190, 255 },
        SPARK_FLY = { 255, 200, 70 },
        GOUGE = tocolor(206, 206, 212, 255),
        STEEL = tocolor(176, 180, 188, 255),
        STEEL_EDGE = tocolor(60, 62, 68, 255),
        HANDLE = tocolor(190, 44, 34, 255),
        HANDLE_EDGE = tocolor(84, 18, 14, 255),
        HANDLE_SHINE = tocolor(240, 130, 110, 255),
        -- the four wires, left to right: where each leaves the column (x from the barrel's centre), how far its
        -- end hangs to the side and below, which way it swings to meet the other (the middle two are the ones
        -- twisted together), and which of the two swing rates it follows
        WIRES = {
            { x = -4.6, dx = -2.4, len = 10, sway = 1 },
            { x = -1.6, dx = -1.3, len = 11.3, sway = 2, join = -1 },
            { x = 1.6, dx = 1.3, len = 10.8, sway = 1, join = 1 },
            { x = 4.6, dx = 2.4, len = 9.2, sway = 2 },
        },
        MEET_Y = 16.4, -- under the barrel's centre: where the two ends touch
        BARE = 2, -- length of a stripped end
        SWAY_HZ = { 1.5, 1.95 },
    }

    local LAMP = { fuel = logic.FUEL_LAMP }
    for _, lamp in ipairs(logic.LAMPS) do
        LAMP[lamp.key] = lamp
    end

    -- The radio face (the vehicle's set, radio resource devices.lua kinds): a design places it right of its cluster,
    -- mirroring the ignition barrel on the left, and shifts the whole left so that it stays centred. Room for it in
    -- canvas units at 4:3: the barrel's centre stays right of IGN_CLEAR (the left corner the on-foot radio
    -- readout keeps, with a unit to spare; the dx watch that once sat there is gone) and the right end left of
    -- RIGHT_CLEAR (the edge the armed panels already keep, short of the HUD page's strip down the right edge). A
    -- wider screen adds its extra half width to both. A face that does not fit gets narrower down to MIN; past that
    -- the design is drawn smaller (its top edge only goes down).
    local FACE = { GAP = 3, W = 40, MIN = 20, H = 31, IGN_CLEAR = 117, RIGHT_CLEAR = 485 }
    local RADIO_FACE = {
        CLASSIC_BODY = tocolor(30, 18, 16, 250),
        IVORY_LIT = { 236, 228, 200 },
        IVORY_DARK = { 96, 94, 88 },
        PRINT = tocolor(34, 28, 24, 255),
        CASSETTE = tocolor(34, 34, 38, 255),
        REEL = tocolor(70, 70, 76, 255),
        SPORTS_INK = { 120, 200, 255 },
        CB_BODY = tocolor(58, 60, 62, 252),
        LED_RED = { 255, 44, 30 },
        LED_BACK = tocolor(22, 4, 4, 255),
        MARINE_BODY = tocolor(16, 20, 30, 252),
        MARINE_BACK = tocolor(40, 26, 6, 255),
        MARINE_INK = { 255, 176, 40 },
        AIR_BODY = tocolor(40, 44, 48, 252),
        DISPATCH_BODY = tocolor(20, 22, 26, 252),
        DISPATCH_RED = { 220, 30, 30 },
        DISPATCH_BLUE = { 40, 80, 230 },
        SIGNAL = { 0x33, 0xFF, 0x33 },
    }
    local faceHit = nil -- where the face was drawn last, in pixels: { x1, y1, x2, y2, at, ref }
    local drawnTop, drawnAt = nil, 0 -- the top edge of the dashboard drawn last, and when (bottomSafeY)

    local performance = nil -- { kind = "crank" | "stall", code, vehicle, start }
    local preview = nil -- dashboardPreview overrides of the vehicle's state
    local needle, lastTick, lastVehicle, handling = 0, nil, nil, nil
    local keyAngle, keyVehicle = 0, nil -- the key's shown angle and the vehicle it was set for
    local keyKnown = { vehicle = nil, has = false } -- vehicles' ignitionKeyKnown: the driver carries its key
    local ignAct = nil -- how the ignition is being turned: { vehicle, how, code, start } (logic.ignitionAct)
    -- the loose wires of the hotwired vehicle driven: their colours, the two swings, the velocity last frame
    local wires = { vehicle = nil, colours = nil, sway = { logic.swayState(), logic.swayState() }, last = nil }
    -- the eased needles of the speedometer and the small gauges
    local shown = { speed = 0, fuel = 0, volts = 0, heat = 0 }
    local weaponHeat = 0 -- vehicles' overheatChanged: the driver's weapon heat as a share of its maximum
    local speedTop = 160

    local function rgba(rgb, a)
        return tocolor(rgb[1], rgb[2], rgb[3], math.floor(math.max(0, math.min(255, a)) + 0.5))
    end

    -- the colour `from` blended up to `to` by glow 0..1
    local function blend(glow, to, from)
        local g = math.max(0, math.min(1, glow))
        return tocolor(
            from[1] + (to[1] - from[1]) * g,
            from[2] + (to[2] - from[2]) * g,
            from[3] + (to[3] - from[3]) * g,
            255
        )
    end

    -- the backlit ink: the unlit print blended up to the warm backlight (or `rgb`) by glow 0..1
    local function ink(glow, rgb)
        return blend(glow, rgb or P.LIT_INK, P.UNLIT_INK)
    end

    local function ease(current, target, dt, ms)
        return current + (target - current) * math.min(1, dt / ms)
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

    -- a new vehicle under the driver: its handling (gears, top speed) and the needles back at rest
    local function track(vehicle)
        if vehicle ~= lastVehicle then
            lastVehicle, handling, needle = vehicle, getVehicleHandling(vehicle), 0
            speedTop = logic.speedScale(handling and handling.maxVelocity)
            shown.speed, shown.fuel, shown.volts, shown.heat = 0, 0, 0, 0
            return true
        end
        return false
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

    -- What the ignition shows this frame (the `ign` of a design's frame): look ("key" | "empty" | "wires" |
    -- "forced"), and from the way it is being turned: join (the two wire ends, 0 apart .. 1 touching), spark (ms
    -- since they touched) with its flash 0..1, jiggle (degrees the barrel shakes), tool ("screwdriver" | "pick");
    -- for the wires their colours, sway (the two swings) and buzz (the engine shaking them).
    local function ignitionOf(vehicle, s, now, dt)
        local out = { look = logic.ignitionLook(s.ignition, s.hasKey), join = 0, jiggle = 0, now = now }
        local act = nil
        if ignAct and ignAct.vehicle == vehicle then
            act = logic.ignitionAct(ignAct.how, ignAct.code, now - ignAct.start)
        end
        if act then
            out.join, out.jiggle = act.join or 0, act.jiggle or 0
            out.spark, out.flash, out.tool, out.seed = act.spark, act.flash, act.tool, ignAct.start % 89
        else
            ignAct = nil
        end
        if out.look ~= "wires" then
            wires.vehicle = nil
            return out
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
            logic.swayStep(st, s.sway or accel, dt, IGN.SWAY_HZ[i]) -- s.sway: dev preview, m/s2
        end
        out.colours, out.sway, out.buzz = wires.colours, wires.sway, s.engine
        if hotwireTipDue and not preview then
            hotwireTip()
        end
        return out
    end

    -- The drawing parts in a design's own units: a design is laid out about canvas x 320 at its natural size and
    -- drawn K times that, scaled about its bottom centre so that its edge `base` sits at canvas y `bottom`;
    -- `shift` moves it that many of its own units to the right (a design that grows on one side stays in place
    -- on the other).
    local function layout(K, bottom, base, shift)
        local L = {}
        shift = shift or 0

        local function px(x)
            return canvas.x(c, 320 + (x + shift - 320) * K, "center")
        end

        local function py(y)
            return canvas.y(c, bottom + (y - base) * K)
        end

        local function len(u)
            return canvas.len(c, u * K)
        end

        -- text centred on (x, y), letter height ly; font 1 (Tahoma Bold) for the numerals, 2 for the labels
        local function text(s, x, y, colour, ly, font)
            font = font or 1
            local scaleY = canvas.textScale(c, ly * K, font)
            local scaleX = scaleY * canvas.xScale(font, ly * 0.22, ly)
            local h = ly * 10
            dxDrawText(
                s,
                px(x - 20),
                py(y - h / 2),
                px(x + 20),
                py(y + h / 2),
                colour,
                scaleX,
                scaleY,
                canvas.font(font),
                "center",
                "center"
            )
        end

        local function rect(x, y, w, h, colour)
            dxDrawRectangle(px(x), py(y), len(w), len(h), colour)
        end

        local function stroke(x1, y1, x2, y2, colour, width)
            dxDrawLine(px(x1), py(y1), px(x2), py(y2), colour, math.max(1, len(width)))
        end

        local function disc(x, y, r, colour)
            dxDrawCircle(px(x), py(y), len(r), 0, 360, colour, colour, 48)
        end

        local function frame(x, y, w, h, col, t)
            rect(x, y, w, t, col)
            rect(x, y + h - t, w, t, col)
            rect(x, y, t, h, col)
            rect(x + w - t, y, t, h, col)
        end

        -- the point `r` out from (cx, cy) at `deg` degrees clockwise from straight up
        local function at(cx, cy, deg, r)
            local a = math.rad(deg)
            return cx + math.sin(a) * r, cy - math.cos(a) * r
        end

        -- a dial's geometry: the point at `frac` (0 .. 1 along a sweep of +-`sweep` degrees from straight up)
        local function polar(cx, cy, sweep, frac, r)
            return at(cx, cy, -sweep + 2 * sweep * frac, r)
        end

        local function tick(cx, cy, sweep, frac, r1, r2, colour, width)
            local ax, ay = polar(cx, cy, sweep, frac, r1)
            local bx, by = polar(cx, cy, sweep, frac, r2)
            stroke(ax, ay, bx, by, colour, width)
        end

        -- an arc band from f1 to f2 at radius r
        local function arc(cx, cy, sweep, f1, f2, r, colour, width)
            local steps = math.max(2, math.ceil((f2 - f1) * sweep / 6))
            for i = 0, steps - 1 do
                local a, b = f1 + (f2 - f1) * i / steps, f1 + (f2 - f1) * (i + 1) / steps
                local ax, ay = polar(cx, cy, sweep, a, r)
                local bx, by = polar(cx, cy, sweep, b, r)
                stroke(ax, ay, bx, by, colour, width)
            end
        end

        -- a hand from `tail` behind the pivot out to `reach`, pointing `deg` clockwise from straight up
        local function hand(cx, cy, deg, reach, tail, width, colour)
            local tx, ty = at(cx, cy, deg, reach)
            local sx, sy = at(cx, cy, deg, -tail)
            stroke(sx, sy, tx, ty, colour, width)
        end

        local function needleAt(cx, cy, sweep, frac, reach, tail, width, powered, rgb)
            hand(
                cx,
                cy,
                -sweep + 2 * sweep * frac,
                reach,
                tail,
                width,
                rgba(powered and (rgb or P.NEEDLE_LIT) or P.NEEDLE_DARK, 255)
            )
        end

        local function hub(cx, cy, r)
            disc(cx, cy, r, P.CHROME_DARK)
            disc(cx, cy, r * 0.55, P.CHROME)
        end

        -- a dial's bezel and face
        local function bezel(cx, cy, r, face, ring)
            disc(cx, cy, r + 1.8, P.CHROME_DARK)
            disc(cx, cy, r + 1.1, ring or P.CHROME)
            disc(cx, cy, r + 0.4, P.CHROME_DARK)
            disc(cx, cy, r, face or P.FACE)
        end

        -- a dial's markings: 0 .. top over +-sweep degrees, a numbered tick every `major` (printed divided by
        -- `div`), `minors` divisions between them; `size` scales the ticks for a dial of another radius than 21
        local function scale(cx, cy, r, sweep, top, major, minors, col, ly, div)
            local size = r / 21
            local steps = top / major * minors
            for i = 0, steps do
                local frac = i / steps
                if i % minors == 0 then
                    tick(cx, cy, sweep, frac, r - 0.8, r - 4 * size, col, 0.8)
                    local lx, lyy = polar(cx, cy, sweep, frac, r - 7.6 * size)
                    text(tostring(math.floor(frac * top / (div or 1) + 0.5)), lx, lyy, col, ly)
                else
                    tick(cx, cy, sweep, frac, r - 0.8, r - 2.4 * size, col, 0.5)
                end
            end
        end

        -- a car battery: the case outline, two terminal posts on top, a + and a - on its face
        local function batteryIcon(cx, cy, col)
            local x, y, w, h, t = cx - 5.5, cy - 2.2, 11, 6.6, 0.9
            frame(x, y, w, h, col, t)
            rect(x + 1.6, y - 1.5, 2.2, 1.5, col)
            rect(x + w - 3.8, y - 1.5, 2.2, 1.5, col)
            rect(x + 2, y + 3.0, 2.4, 0.8, col) -- the minus
            rect(x + w - 4.4, y + 3.0, 2.4, 0.8, col) -- the plus: bar and upright
            rect(x + w - 3.6, y + 2.2, 0.8, 2.4, col)
        end

        -- the check-engine symbol: an engine seen from the side in outline, the air cleaner on its stem over the
        -- intake, the block with two cylinders, the fan end on the left, the exhaust end on the right, the oil pan
        local function engineIcon(cx, cy, col)
            local t = 0.8
            rect(cx - 2.6, cy - 4.8, 3.6, t, col) -- air cleaner
            rect(cx - 0.9, cy - 4.0, t, 1.2, col) -- its stem
            frame(cx - 3.2, cy - 2.9, 5.6, 2.3, col, t) -- intake manifold
            frame(cx - 4.2, cy - 1.0, 8.4, 4.6, col, t) -- block
            rect(cx - 1.5, cy + 0.2, t, 2.4, col) -- cylinders
            rect(cx + 1.2, cy + 0.2, t, 2.4, col)
            frame(cx - 6.4, cy + 0.2, 2.2, 2.8, col, t) -- fan end
            rect(cx - 7.4, cy + 1.2, 1.0, t, col) -- its shaft
            frame(cx + 4.2, cy + 0.6, 2.0, 3.0, col, t) -- exhaust end
            frame(cx - 3.0, cy + 3.6, 6.0, 1.3, col, t) -- oil pan
        end

        -- a headlamp: the rounded lens on the right, three beams streaming left
        local function lightIcon(cx, cy, col)
            local rx, ry, steps = 3.6, 4.2, 10
            for i = 0, steps - 1 do
                local u = (i + 0.5) / steps
                local half = ry * math.sqrt(1 - u * u)
                rect(cx - 0.6 + u * rx, cy - half, rx / steps + 0.15, half * 2, col)
            end
            rect(cx - 1.3, cy - ry, 0.8, ry * 2, col) -- the flat back of the lens
            for k = -1, 1 do
                stroke(cx - 2.4, cy + k * 2.6, cx - 6.4, cy + k * 2.6 + 0.9, col, 0.8)
            end
        end

        -- a side-on car door: the roofline, the stepped A-pillar over the window, the sill, the lower panel, a handle
        local function doorIcon(cx, cy, col)
            local x, y, t = cx - 4.2, cy - 4.5, 0.8
            rect(x + 2.2, y, 6.2, t, col)
            rect(x + 7.6, y, t, 9, col)
            rect(x, y + 8.2, 8.4, t, col)
            rect(x, y + 2.8, t, 6.4, col)
            rect(x, y + 3.6, 8.4, t, col)
            rect(x + 1.7, y + 0.8, t, 1.1, col)
            rect(x + 0.9, y + 1.9, t, 1.0, col)
            rect(x + 2.0, y + 5.8, 2.8, t, col)
        end

        -- a fuel pump: the column with its window, the base, the hose hooked over the side to the nozzle
        local function fuelIcon(cx, cy, col)
            local t = 0.8
            frame(cx - 3.6, cy - 4.4, 5.2, 8.6, col, t)
            rect(cx - 2.8, cy - 3.6, 3.6, 2.4, col) -- the window
            rect(cx - 4.6, cy + 4.2, 7.2, t, col) -- the base
            rect(cx + 1.6, cy - 1.6, 1.6, t, col) -- the hose out of the column
            rect(cx + 2.8, cy - 1.6, t, 4.2, col) -- down the side
            rect(cx + 2.8, cy - 3.8, t, 1.6, col) -- the nozzle hung up top
            rect(cx + 1.8, cy - 4.4, 1.8, t, col)
        end

        -- the parking brake symbol: a ring with an exclamation mark in it, a bracket of an arc either side
        local function brakeIcon(cx, cy, col)
            local function bow(r, from, to)
                local steps = 5
                for i = 0, steps - 1 do
                    local a1 = math.rad(from + (to - from) * i / steps)
                    local a2 = math.rad(from + (to - from) * (i + 1) / steps)
                    stroke(
                        cx + math.cos(a1) * r,
                        cy + math.sin(a1) * r,
                        cx + math.cos(a2) * r,
                        cy + math.sin(a2) * r,
                        col,
                        0.8
                    )
                end
            end
            bow(3.2, 0, 360)
            bow(5.6, 130, 230)
            bow(5.6, -50, 50)
            rect(cx - 0.4, cy - 1.8, 0.8, 2.2, col)
            rect(cx - 0.4, cy + 0.9, 0.8, 0.8, col)
        end

        local ICONS = {
            bat = batteryIcon,
            chk = engineIcon,
            lgt = lightIcon,
            dor = doorIcon,
            fuel = fuelIcon,
            hbk = brakeIcon,
        }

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
            return on and f.powered and f.glow > 0, rgb
        end

        -- a row of tell-tale symbols: lamp `keys` at the x positions `xs`
        local function telltales(f, keys, xs, y)
            for i, key in ipairs(keys) do
                local on, rgb = lampShows(f, key)
                local x = xs[i]
                if on then
                    disc(x, y, 6, rgba(rgb, 40 * f.glow)) -- the glow bleeding round the symbol
                    ICONS[key](x, y, rgba(rgb, 255 * math.max(0.5, f.glow)))
                else
                    ICONS[key](x, y, P.UNLIT_LAMP)
                end
            end
        end

        -- an annunciator caption, as an aircraft's warning panel has them: a legend in a window, lit from behind
        local function caption(x, y, w, h, label, on, rgb, glow)
            local back = P.FACE
            if on then
                local dim = 0.2 + 0.12 * glow -- the window glows faintly in the legend's colour
                back = tocolor(rgb[1] * dim, rgb[2] * dim, rgb[3] * dim, 255)
            end
            rect(x, y, w, h, P.CHROME_DARK)
            rect(x + 0.4, y + 0.4, w - 0.8, h - 0.8, back)
            text(label, x + w / 2, y + h / 2, on and rgba(rgb, 255) or P.UNLIT_LAMP, 0.36, 2)
        end

        -- the bare keyway of a barrel with no key in it, turned to `deg`
        local function keyway(cx, cy, deg)
            local ax, ay = at(cx, cy, deg, IGN_R - 2.6)
            local bx, by = at(cx, cy, deg + 180, IGN_R - 2.6)
            stroke(ax, ay, bx, by, SLOT, 1.6)
        end

        -- a forced barrel's keyway: levered wide and bent out of line, the middle reamed out, bright gouges where
        -- the blade slipped across the face and chips out of the chrome ring
        local function forcedKeyway(cx, cy, deg)
            local ax, ay = at(cx, cy, deg, IGN_R - 2.3)
            local bx, by = at(cx, cy, deg + 196, IGN_R - 2.1)
            -- each gouge runs from one point to another, both as { degrees round from the slot, distance out }:
            -- slanting slips off to either side of the slot, not spokes
            for _, g in ipairs({
                { 150, 5, 68, 5.2 },
                { 128, 4.2, 48, 5.6 },
                { 338, 5, 262, 5 },
                { 312, 4, 232, 5.6 },
            }) do
                local gx, gy = at(cx, cy, deg + g[1], g[2])
                local hx, hy = at(cx, cy, deg + g[3], g[4])
                stroke(gx, gy, hx, hy, IGN.GOUGE, 0.45)
            end
            for _, chip in ipairs({ 24, 171, 213 }) do
                local px2, py2 = at(cx, cy, deg + chip, IGN_R - 0.6)
                disc(px2, py2, 0.95, P.CHROME_DARK)
            end
            stroke(ax, ay, cx, cy, SLOT, 2.5)
            stroke(cx, cy, bx, by, SLOT, 2.1)
            disc(cx, cy, 1.9, SLOT)
            local sx, sy = at(cx, cy, deg + 90, 1.5) -- a bright burr along one lip of the slot
            local tx, ty = at(sx, sy, deg, IGN_R - 3.4)
            stroke(sx, sy, tx, ty, IGN.GOUGE, 0.4)
        end

        -- the tool turning a barrel that has no key: a Screwdriver lying in the forced slot, its handle towards
        -- the position it points at, or a lock pick and its tension wrench in the keyway
        local function ignitionTool(tool, cx, cy, deg)
            if tool == "pick" then
                local wx, wy = at(cx, cy, deg, 10.5)
                stroke(cx, cy, wx, wy, IGN.STEEL_EDGE, 1.3)
                stroke(cx, cy, wx, wy, IGN.STEEL, 0.7)
                local ex, ey = at(wx, wy, deg + 90, 2.6) -- the wrench's bent end, where the finger pushes
                stroke(wx, wy, ex, ey, IGN.STEEL, 0.7)
                local hx, hy = at(cx, cy, deg + 158, 5.5)
                local kx, ky = at(cx, cy, deg + 158, 11.5)
                stroke(cx, cy, hx, hy, IGN.STEEL, 0.6)
                stroke(hx, hy, kx, ky, IGN.STEEL_EDGE, 1.9) -- the pick's handle
                return
            end
            local tipX, tipY = at(cx, cy, deg + 180, IGN_R - 3)
            local neckX, neckY = at(cx, cy, deg, 4.2)
            local endX, endY = at(cx, cy, deg, 10.6)
            stroke(tipX, tipY, neckX, neckY, IGN.STEEL_EDGE, 2)
            stroke(tipX, tipY, neckX, neckY, IGN.STEEL, 1.2)
            stroke(neckX, neckY, endX, endY, IGN.HANDLE_EDGE, 5.4)
            disc(neckX, neckY, 2.7, IGN.HANDLE_EDGE)
            disc(endX, endY, 2.7, IGN.HANDLE_EDGE)
            stroke(neckX, neckY, endX, endY, IGN.HANDLE, 4.2)
            disc(neckX, neckY, 2.1, IGN.HANDLE)
            disc(endX, endY, 2.1, IGN.HANDLE)
            for _, side in ipairs({ -1, 0.1 }) do -- the flutes of the grip
                local ox, oy = at(0, 0, deg + 90, side)
                stroke(
                    neckX + ox,
                    neckY + oy,
                    endX + ox,
                    endY + oy,
                    side < 0 and IGN.HANDLE_SHINE or IGN.HANDLE_EDGE,
                    0.5
                )
            end
        end

        -- a pseudo-random share 0 .. 1 for spark `i` of the act seeded `seed`: the same every frame
        local function scatter(i, seed)
            local v = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453
            return v - math.floor(v)
        end

        -- the loose wires of a hotwired ignition, drawn before the barrel so that they come out from behind it:
        -- each hangs in a curve from the column to a stripped copper end, swinging with ign.sway; the middle two
        -- swing together by ign.join. Returns where their ends meet.
        local function looseWires(ign, cx, cy)
            local top = cy + IGN_R - 3
            local meetX, meetY = cx, cy + IGN.MEET_Y
            for i, w in ipairs(IGN.WIRES) do
                local sway = ign.sway[w.sway].x * (0.75 + w.len / 40)
                if ign.buzz then
                    sway = sway + 0.16 * math.sin(ign.now / 19 + i * 1.7) -- the running engine shakes them
                end
                local rootX = cx + w.x
                local endX, endY = rootX + w.dx + sway, top + w.len - math.abs(sway) * 0.14
                if w.join then
                    endX = endX + (meetX - w.join * 1.5 - endX) * ign.join
                    endY = endY + (meetY - 1.5 - endY) * ign.join
                end
                local bendX, bendY = rootX, top + w.len * 0.6 -- it leaves the column straight down, then bends
                local rgb = ign.colours[i]
                for pass = 1, 2 do
                    local lastX, lastY = rootX, top
                    for step = 1, 5 do
                        local t = step / 5
                        local a, b, d = (1 - t) * (1 - t), 2 * (1 - t) * t, t * t
                        local x, y = a * rootX + b * bendX + d * endX, a * top + b * bendY + d * endY
                        stroke(
                            lastX,
                            lastY,
                            x,
                            y,
                            pass == 1 and IGN.WIRE_EDGE or rgba(rgb, 255),
                            pass == 1 and 2 or 1.3
                        )
                        lastX, lastY = x, y
                    end
                end
                -- the stripped end carries on the way the wire points (the joining two turn in to touch)
                local dirX, dirY = endX - bendX, endY - bendY
                if w.join then
                    dirX = dirX + (meetX - endX - dirX) * math.max(0, ign.join)
                    dirY = dirY + (meetY - endY - dirY) * math.max(0, ign.join)
                end
                local n = math.max(0.001, math.sqrt(dirX * dirX + dirY * dirY))
                local tipX, tipY = endX + dirX / n * IGN.BARE, endY + dirY / n * IGN.BARE
                stroke(endX, endY, tipX, tipY, IGN.COPPER, 0.8)
                disc(tipX, tipY, 0.45, IGN.COPPER_TIP)
            end
            return meetX, meetY
        end

        -- the spark where two wire ends touch: a white core in a blue halo, and bright flecks thrown off that
        -- fall as they fade. ign.spark is ms since the touch, ign.flash its brightness 1 .. 0.
        local function sparks(ign, x, y)
            local flash, secs = ign.flash or 0, ign.spark / 1000
            disc(x, y, 3.4 + 2.6 * flash, rgba(IGN.SPARK_HALO, 110 * flash))
            disc(x, y, 1.6 + 1.6 * flash, rgba(IGN.SPARK_CORE, 255 * flash))
            for ray = 0, 3 do -- the star of the arc itself
                local reach = (2.6 + 3 * scatter(ray + 20, ign.seed)) * flash
                local rx, ry = at(x, y, ray * 90 + 45 * scatter(ray + 30, ign.seed), reach)
                stroke(x, y, rx, ry, rgba(IGN.SPARK_CORE, 255 * flash), 0.5)
            end
            for i = 1, 7 do
                local deg = -150 + 300 * scatter(i, ign.seed) -- thrown up and to the sides, not into the column
                local speed = 26 + 44 * scatter(i + 9, ign.seed)
                local dx, dy = at(0, 0, deg, speed)
                local fx, fy = x + dx * secs, y + dy * secs + 130 * secs * secs
                local bx, by = fx - dx * 0.018, fy - (dy + 260 * secs) * 0.018
                stroke(bx, by, fx, fy, rgba(IGN.SPARK_FLY, 255 * math.min(1, flash * 1.6)), 0.5)
            end
        end

        -- the ignition cylinder at (cx, cy): the three positions as ticks (the one the key is in lit, green for ACC
        -- with the engine running), the key pointing at its angle. Without its key (f.ign.look, see ignitionOf) it
        -- shows why: an empty keyway, the loose wires of a hotwired column under it, or a forced, gouged slot.
        local function ignition(f, cx, cy)
            local pos, angle, running = f.keyPos, f.keyAngle, f.s.engine
            local ign = f.ign
            disc(cx, cy, IGN_TICK_R + 3, P.HOOD_RIM)
            disc(cx, cy, IGN_TICK_R + 2.4, P.HOOD)
            local meetX, meetY
            if ign.look == "wires" then
                meetX, meetY = looseWires(ign, cx, cy)
            end
            for _, name in ipairs(logic.KEY_ORDER) do
                local a = math.rad(logic.KEY_ANGLES[name])
                local lit = name == pos
                disc(
                    cx + math.sin(a) * IGN_TICK_R,
                    cy - math.cos(a) * IGN_TICK_R,
                    lit and 1.5 or 1.1,
                    lit and rgba(running and name == "acc" and P.GREEN or TICK[name], 255) or P.UNLIT_LAMP
                )
            end
            disc(cx, cy, IGN_R + 0.6, P.CHROME_DARK)
            disc(cx, cy, IGN_R, P.CHROME)
            disc(cx, cy, IGN_R - 1.4, P.CHROME_DARK)
            if ign.look ~= "key" then
                if ign.look == "wires" then
                    keyway(cx, cy, logic.KEY_ANGLES.off) -- nothing turns the barrel any more
                    if ign.spark then
                        sparks(ign, meetX, meetY)
                    end
                    return
                end
                -- the slot turns with whatever turns it, and shakes when it is tried without a key
                local deg = angle + ign.jiggle
                if ign.look == "forced" then
                    forcedKeyway(cx, cy, deg)
                else
                    keyway(cx, cy, deg)
                end
                if ign.tool then
                    ignitionTool(ign.tool, cx, cy, deg)
                end
                return
            end
            -- key out (OFF, once it has turned back there): the bare cylinder, its black keyway at the OFF angle
            local out = pos == "off" and math.abs(angle - logic.KEY_ANGLES.off) < 1
            if out then
                local o = math.rad(logic.KEY_ANGLES.off)
                local ox, oy = math.sin(o), -math.cos(o)
                stroke(
                    cx - ox * (IGN_R - 2.6),
                    cy - oy * (IGN_R - 2.6),
                    cx + ox * (IGN_R - 2.6),
                    cy + oy * (IGN_R - 2.6),
                    SLOT,
                    1.6
                )
                return
            end
            -- key in: its brass bow across the barrel, overhanging it, turning with the key; the ring hole at the
            -- end that points at the position
            local a = math.rad(angle)
            local dx, dy = math.sin(a), -math.cos(a)
            local tipX, tipY = cx + dx * (IGN_R + 1.5), cy + dy * (IGN_R + 1.5)
            local tailX, tailY = cx - dx * (IGN_R - 1), cy - dy * (IGN_R - 1)
            stroke(tailX, tailY, tipX, tipY, KEY_EDGE, 6)
            disc(tipX, tipY, 3, KEY_EDGE)
            disc(tailX, tailY, 3, KEY_EDGE)
            stroke(tailX, tailY, tipX, tipY, KEY, 4.6)
            disc(tipX, tipY, 2.3, KEY)
            disc(tailX, tailY, 2.3, KEY)
            stroke(tailX + dy * 1, tailY - dx * 1, tipX + dy * 1, tipY - dx * 1, KEY_SHINE, 0.6) -- light on one edge
            disc(tipX - dx * 0.6, tipY - dy * 0.6, 1.1, P.HOOD) -- the ring hole
        end

        -- an artificial horizon of radius r: the sky over the ground behind a fixed aircraft symbol, the horizon
        -- sinking as the nose rises (`pitch` degrees) and tilting against the bank (`roll` degrees, right positive).
        -- Drawn as columns across the ball, each split where the horizon crosses it.
        local function horizon(cx, cy, r, pitch, roll, glow)
            bezel(cx, cy, r)
            local lit = 0.35 + 0.65 * math.max(0, math.min(1, glow))
            local sky = tocolor(P.SKY[1] * lit, P.SKY[2] * lit, P.SKY[3] * lit, 255)
            local ground = tocolor(P.GROUND[1] * lit, P.GROUND[2] * lit, P.GROUND[3] * lit, 255)
            local a = math.rad(roll)
            local cosA, sinA = math.cos(a), math.sin(a)
            if cosA < 0 then
                sky, ground = ground, sky -- on its back: the ground is overhead
            end
            local slope = math.abs(cosA) < 0.02 and (sinA * cosA < 0 and -50 or 50) or sinA / cosA
            local drop = math.max(-r, math.min(r, pitch / 30 * r)) * (cosA < 0 and -1 or 1)
            local columns = 30
            local w = 2 * r / columns
            for i = 0, columns - 1 do
                local x = -r + (i + 0.5) * w
                local half = math.sqrt(math.max(0, r * r - x * x))
                local yh = math.max(-half, math.min(half, drop - x * slope))
                rect(cx + x - w / 2, cy - half, w + 0.05, yh + half, sky)
                rect(cx + x - w / 2, cy + yh, w + 0.05, half - yh, ground)
            end
            -- the aircraft: two wings and a dot, fixed to the panel
            local mark = ink(glow, P.AMBER)
            stroke(cx - r * 0.62, cy, cx - r * 0.22, cy, mark, 1)
            stroke(cx + r * 0.22, cy, cx + r * 0.62, cy, mark, 1)
            disc(cx, cy, 0.9, mark)
            arc(cx, cy, 180, 0, 1, r + 0.2, P.CHROME_DARK, 1.2) -- the ring tidies the ball's stepped edge
        end

        -- a heading tape w wide centred on (cx, y): 90 degrees of the compass sliding under a fixed lubber line
        local CARDINAL = { [0] = "N", [90] = "E", [180] = "S", [270] = "W" }
        local function tape(cx, y, w, h, heading, glow, powered)
            rect(cx - w / 2 - 0.6, y - 0.6, w + 1.2, h + 1.2, P.CHROME_DARK)
            rect(cx - w / 2, y, w, h, P.FACE)
            local col = ink(glow)
            local span = 45
            for d = math.floor((heading - span) / 10) * 10, heading + span, 10 do
                local off = d - heading
                if math.abs(off) <= span - 4 then
                    local x = cx + off / span * (w / 2)
                    local deg = d % 360
                    if deg % 30 == 0 then
                        stroke(x, y, x, y + h * 0.3, col, 0.6)
                        text(CARDINAL[deg] or tostring(deg / 10), x, y + h * 0.66, col, 0.42, CARDINAL[deg] and 2 or 1)
                    else
                        stroke(x, y, x, y + h * 0.2, col, 0.4)
                    end
                end
            end
            stroke(cx, y - 0.6, cx, y + h + 0.6, rgba(powered and P.NEEDLE_LIT or P.NEEDLE_DARK, 255), 0.8)
        end

        -- a small gauge: a scale of +-sweep degrees, its low end red up to `redTo`, labels at both ends and a
        -- name under the pivot
        local function small(cx, cy, r, sweep, frac, lowLabel, highLabel, name, redTo, f)
            local col, red = ink(f.glow), ink(f.glow, logic.RED)
            arc(cx, cy, sweep, 0, redTo, r, red, 0.6)
            arc(cx, cy, sweep, redTo, 1, r, col, 0.6)
            for i = 0, 4 do
                local fr = i / 4
                tick(cx, cy, sweep, fr, r, r - (i % 2 == 0 and 3 or 1.8), fr < redTo and red or col, 0.6)
            end
            -- the end labels just under the arc's ends and the name under the pivot, clear of the needle's sweep
            local lx, ly = polar(cx, cy, sweep, 0, r)
            text(lowLabel, lx - 0.6, ly + 4, red, 0.44, 2)
            local hx, hy = polar(cx, cy, sweep, 1, r)
            text(highLabel, hx + 0.6, hy + 4, col, 0.44, 2)
            text(name, cx, cy + 4.6, col, 0.36, 2)
            needleAt(cx, cy, sweep, frac, r - 1.5, 2, 0.8, f.powered)
            hub(cx, cy, 1.5)
        end

        -- a weapon temperature gauge, the small gauge read the other way: cold at the left end, the scale red
        -- from where the overheat warning starts up to the hot end
        local function heat(cx, cy, r, sweep, frac, name, f)
            local col, red = ink(f.glow), ink(f.glow, logic.RED)
            local warn = logic.HEAT_WARN
            arc(cx, cy, sweep, 0, warn, r, col, 0.6)
            arc(cx, cy, sweep, warn, 1, r - 0.5, red, 1.6)
            for i = 0, 5 do
                local fr = i / 5
                tick(cx, cy, sweep, fr, r, r - (i % 5 == 0 and 3 or 1.8), fr >= warn and red or col, 0.6)
            end
            local lx, ly = polar(cx, cy, sweep, 0, r)
            text("C", lx - 0.6, ly + 4, col, 0.44, 2)
            local hx, hy = polar(cx, cy, sweep, 1, r)
            text("H", hx + 0.6, hy + 4, red, 0.44, 2)
            text(name, cx, cy + 4.6, col, 0.36, 2)
            needleAt(cx, cy, sweep, frac, r - 1.5, 2, 0.8, f.powered)
            hub(cx, cy, 1.5)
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
            return logic.heatWarning(f.s.heat) and logic.lit("fast", f.now)
        end

        -- a flat instrument panel: a plate with a lighter rim, a bright top lip and a screw in each corner
        local function panel(x, y, w, h, plate, rim)
            rect(x - 1, y - 1, w + 2, h + 2, rim or P.HOOD_RIM)
            rect(x, y, w, h, plate or P.HOOD)
            rect(x, y - 1, w, 0.5, P.HOOD_EDGE)
            for _, sx in ipairs({ x + 3, x + w - 3 }) do
                for _, sy in ipairs({ y + 3, y + h - 3 }) do
                    disc(sx, sy, 1.1, P.CHROME_DARK)
                    stroke(sx - 0.7, sy - 0.7, sx + 0.7, sy + 0.7, P.HOOD_EDGE, 0.3)
                end
            end
        end

        -- an airspeed indicator: 0 .. top knots, numbered every `major`, with coloured range arcs
        -- ({ from, to, rgb } as shares of the scale) inside the ticks
        local function airspeed(cx, cy, r, knots, top, major, arcs, f)
            local sweep = 150
            bezel(cx, cy, r)
            for _, band in ipairs(arcs) do
                arc(cx, cy, sweep, band[1], band[2], r - 1.4, ink(f.glow, band[3]), 1.4)
            end
            local col = ink(f.glow)
            scale(cx, cy, r, sweep, top, major, 2, col, 0.36)
            text("KT", cx, cy + 5.5, col, 0.36, 2)
            needleAt(
                cx,
                cy,
                sweep,
                math.max(0, math.min(1, knots / top)),
                r - 2,
                2.5,
                0.9,
                true,
                f.powered and P.LIT_INK or P.UNLIT_INK
            )
            hub(cx, cy, 1.8)
        end

        -- an altimeter: a long hand turning once per 1000 ft, a short one once per 10000 ft, the height in digits
        local function altimeter(cx, cy, r, feet, f)
            feet = math.max(0, feet)
            bezel(cx, cy, r)
            local col = ink(f.glow)
            for i = 0, 49 do
                local deg = i * 7.2
                local ax, ay = at(cx, cy, deg, r - 0.8)
                local bx, by = at(cx, cy, deg, r - (i % 5 == 0 and 3 or 1.8))
                stroke(ax, ay, bx, by, col, i % 5 == 0 and 0.7 or 0.4)
                if i % 5 == 0 then
                    local lx, lyy = at(cx, cy, deg, r - 5.4)
                    text(tostring(i / 5), lx, lyy, col, 0.36)
                end
            end
            text("ALT", cx, cy - 4.2, col, 0.32, 2)
            rect(cx - 5.2, cy + 2, 10.4, 3.8, P.LCD_BACK)
            if f.powered then
                text(
                    string.format("%d", math.floor(feet / 10 + 0.5) * 10),
                    cx,
                    cy + 3.9,
                    rgba(P.LCD_INK, 255 * f.glow),
                    0.4
                )
            end
            local white = rgba(f.powered and P.LIT_INK or P.UNLIT_INK, 255)
            hand(cx, cy, feet % 10000 / 10000 * 360, r * 0.5, 1.5, 1.4, white)
            hand(cx, cy, feet % 1000 / 1000 * 360, r - 2.5, 2.5, 0.7, white)
            hub(cx, cy, 1.6)
        end

        -- a vertical speed indicator: level at nine o'clock, the hand rising for a climb, +-2000 ft/min
        local function climb(cx, cy, r, fpm, f)
            bezel(cx, cy, r)
            local col = ink(f.glow)
            for i = -4, 4 do
                local deg = -90 + i * 40
                local ax, ay = at(cx, cy, deg, r - 0.8)
                local bx, by = at(cx, cy, deg, r - (i % 2 == 0 and 3 or 1.8))
                stroke(ax, ay, bx, by, col, i % 2 == 0 and 0.7 or 0.4)
                if i % 2 == 0 then
                    local lx, lyy = at(cx, cy, deg, r - 5.4)
                    text(tostring(math.abs(i) / 2), lx, lyy, col, 0.36)
                end
            end
            text("UP", cx + 3, cy - 4.4, col, 0.3, 2)
            text("DN", cx + 3, cy + 4.4, col, 0.3, 2)
            local share = math.max(-1, math.min(1, fpm / 2000))
            hand(cx, cy, -90 + share * 160, r - 2.5, 2.5, 0.8, rgba(f.powered and P.LIT_INK or P.UNLIT_INK, 255))
            hub(cx, cy, 1.6)
        end

        -- a directional gyro: the compass card turning under a fixed aircraft and lubber line
        local function gyro(cx, cy, r, heading, f)
            bezel(cx, cy, r)
            local col = ink(f.glow)
            for d = 0, 350, 10 do
                local deg = d - heading
                local ax, ay = at(cx, cy, deg, r - 0.8)
                local bx, by = at(cx, cy, deg, r - (d % 30 == 0 and 3 or 1.8))
                stroke(ax, ay, bx, by, col, d % 30 == 0 and 0.7 or 0.4)
                if d % 90 == 0 then
                    local lx, lyy = at(cx, cy, deg, r - 6)
                    text(CARDINAL[d], lx, lyy, col, 0.46, 2)
                end
            end
            local mark = ink(f.glow, P.AMBER)
            stroke(cx, cy - 3.6, cx, cy + 3.4, mark, 0.8) -- the aircraft from above: fuselage, wings, tailplane
            stroke(cx - 3.4, cy - 0.4, cx + 3.4, cy - 0.4, mark, 0.8)
            stroke(cx - 1.4, cy + 2.8, cx + 1.4, cy + 2.8, mark, 0.6)
            stroke(cx, cy - r + 0.6, cx, cy - r + 3.4, rgba(f.powered and P.NEEDLE_LIT or P.NEEDLE_DARK, 255), 1)
        end

        -- a rev counter's markings and needle on a dial already drawn: 0 .. top (in the dial's own unit), a number
        -- every `major` with a tick halfway between, the red band from the redline
        local function revs(cx, cy, r, sweep, top, major, f, col, red, ly)
            local size = r / 21
            arc(cx, cy, sweep, logic.REDLINE, 1, r - 1.6 * size, red, 1.8 * size)
            local steps = top / major * 2
            for i = 0, steps do
                local frac = i / steps
                local tc = frac >= logic.REDLINE and red or col
                if i % 2 == 0 then
                    tick(cx, cy, sweep, frac, r - 0.8, r - 4 * size, tc, 0.8)
                    local lx, lyy = polar(cx, cy, sweep, frac, r - 7.6 * size)
                    text(tostring(i / 2 * major), lx, lyy, tc, ly)
                else
                    tick(cx, cy, sweep, frac, r - 0.8, r - 2.6 * size, tc, 0.5)
                end
            end
            needleAt(cx, cy, sweep, f.rpmShare, r - 2, 3.5 * size, 1.1 * size, f.powered)
            hub(cx, cy, 2.4 * size)
        end

        -- an arc of `n` separate segments at radius r, from `from` to `to` degrees clockwise from straight up,
        -- segment i drawn in colourOf(i): an LCD bar graph bent round a dial
        local function segments(cx, cy, r, from, to, n, colourOf, width)
            local step = (to - from) / n
            for i = 1, n do
                local ax, ay = at(cx, cy, from + (i - 1) * step + step * 0.14, r)
                local bx, by = at(cx, cy, from + i * step - step * 0.14, r)
                stroke(ax, ay, bx, by, colourOf(i), width)
            end
        end

        -- four signal bars rising left to right in the box (x, y, w, h), as many lit as the quality 0 .. 1 earns;
        -- none lit when the quality is not known (the radio resource is not running)
        local function signalBars(x, y, w, h, quality, lit, glow)
            local pitch = w / 4
            for i = 1, 4 do
                local bh = h * (0.25 + 0.75 * i / 4)
                local on = lit and quality and quality >= (i - 0.5) / 4
                rect(
                    x + (i - 1) * pitch,
                    y + h - bh,
                    pitch * 0.62,
                    bh,
                    on and rgba(RADIO_FACE.SIGNAL, 255 * glow) or P.UNLIT_LAMP
                )
            end
        end

        -- the frequency as the face prints it: two decimals where there is room, one where not
        local function freqLabel(r, w)
            local fmt = w >= 30 and "%.2f" or "%.1f"
            return r.freq and string.format(fmt, r.freq) or "--.-"
        end

        -- letter height for `s` to fit `width` units in font 1, at most `most`
        local function fitLy(s, width, most)
            return math.min(most, width / (#s * 6.2))
        end

        local function lamp(x, y, r, on, rgb, glow)
            if on then
                disc(x, y, r * 2, rgba(rgb, 40 * glow))
                disc(x, y, r, rgba(rgb, 255 * math.max(0.5, glow)))
            else
                disc(x, y, r, P.UNLIT_LAMP)
            end
        end

        -- a digit window: `back` behind the frequency in `rgb`, lit with the set
        local function readout(x, y, w, h, back, rgb, r, lit, glow)
            rect(x - 0.4, y - 0.4, w + 0.8, h + 0.8, P.CHROME_DARK)
            rect(x, y, w, h, back)
            if lit then
                local s = freqLabel(r, w)
                text(s, x + w / 2, y + h / 2, rgba(rgb, 255 * glow), fitLy(s, w - 2, h / 13))
            end
        end

        -- a plain plate with a lighter rim and a bright top lip (the panel part without its corner screws)
        local function panelPlate(x, y, w, h, plate)
            rect(x - 1, y - 1, w + 2, h + 2, P.HOOD_RIM)
            rect(x, y, w, h, plate or P.HOOD)
            rect(x, y - 1, w, 0.5, P.HOOD_EDGE)
        end

        -- Each family's face in the box (x, y, w, h). r = f.radio (see radioOf); lit: the set is on and has power.
        local FACES = {}

        -- the classic's: an ivory dial window with a needle sliding along the band, a pilot lamp, two knobs and
        -- the green tuning eye between them that opens with the signal
        function FACES.classic(x, y, w, h, r, lit, glow)
            rect(x - 1.4, y - 1.4, w + 2.8, h + 2.8, P.CHROME)
            rect(x - 0.5, y - 0.5, w + 1, h + 1, P.CHROME_DARK)
            rect(x, y, w, h, RADIO_FACE.CLASSIC_BODY)
            local wx, wy, ww, wh = x + 2.2, y + 2.4, w - 4.4, h * 0.42
            rect(wx, wy, ww, wh, blend(lit and glow or 0, RADIO_FACE.IVORY_LIT, RADIO_FACE.IVORY_DARK))
            local band = ww - 3
            for i = 0, 10 do
                local tx = wx + 1.5 + band * i / 10
                stroke(tx, wy + wh, tx, wy + wh - (i % 5 == 0 and 2.6 or 1.4), RADIO_FACE.PRINT, 0.4)
            end
            if w >= 30 then
                text("88", wx + 3, wy + 3, RADIO_FACE.PRINT, 0.3)
                text("98", wx + ww / 2, wy + 3, RADIO_FACE.PRINT, 0.3)
                text("108", wx + ww - 3.4, wy + 3, RADIO_FACE.PRINT, 0.3)
            end
            local share = r.freq and (r.freq - 87.5) / 20.5 or 0
            local nx = wx + 1.5 + band * math.max(0, math.min(1, share))
            rect(nx - 0.45, wy, 0.9, wh, rgba(lit and P.NEEDLE_LIT or P.NEEDLE_DARK, 255))
            lamp(x + w - 2.4, y + h * 0.42 + 4.6, 0.8, lit, P.AMBER, glow)
            local ky, kr = y + h - 7.4, math.min(4.4, w * 0.17)
            for _, kx in ipairs({ x + kr + 1.4, x + w - kr - 1.4 }) do
                disc(kx, ky, kr, P.CHROME)
                disc(kx, ky, kr * 0.6, P.CHROME_DARK)
            end
            local q, er = lit and (r.quality or 0) or 0, math.min(2.6, w * 0.1)
            disc(x + w / 2, ky, er, P.CHROME_DARK)
            disc(x + w / 2, ky, er - 0.6, lit and rgba(RADIO_FACE.SIGNAL, 60 + 195 * q * glow) or P.UNLIT_LAMP)
            disc(x + w / 2, ky, (er - 0.6) * (1 - 0.8 * q), P.FACE) -- the eye closes as the signal firms up
        end

        -- the standard car's: a cassette deck, its door with the two reels, a small green LCD under it with the
        -- frequency and the signal, a row of buttons and the power LED
        function FACES.standard(x, y, w, h, r, lit, glow)
            panelPlate(x, y, w, h)
            local dy, dh = y + 2.2, h * 0.34
            rect(x + 2, dy, w - 4, dh, RADIO_FACE.CASSETTE)
            rect(x + w * 0.22, dy + dh * 0.3, w * 0.56, dh * 0.4, P.FACE)
            for _, rx in ipairs({ x + w * 0.36, x + w * 0.64 }) do
                disc(rx, dy + dh / 2, dh * 0.17, RADIO_FACE.REEL)
            end
            local ly, lh = y + h * 0.47, h * 0.28
            local lw = w >= 30 and w - 13 or w - 4
            readout(x + 2, ly, lw, lh, P.LCD_BACK, P.LCD_INK, r, lit, glow)
            local by = y + h - 4.2
            if w >= 30 then
                signalBars(x + w - 9.5, ly + 1, 7.5, lh - 2, r.quality, lit, glow)
                for i = 0, 3 do
                    rect(x + 6 + i * (w - 10) / 4, by - 1, (w - 10) / 4 - 1, 2.2, P.CHROME_DARK)
                end
            else
                signalBars(x + 6, by - 1.8, w - 9, 3.6, r.quality, lit, glow) -- no room for the buttons
            end
            lamp(x + 3, by, 0.8, lit, P.GREEN, glow)
        end

        -- the sports car's: a digital head unit, one wide blue display with the band, the frequency and the signal,
        -- a volume knob beside it where there is room, the power LED
        function FACES.sports(x, y, w, h, r, lit, glow)
            rect(x - 0.8, y - 0.8, w + 1.6, h + 1.6, P.CHROME_DARK)
            rect(x, y, w, h, P.FACE)
            local knob = w >= 34
            local dx = knob and x + 11 or x + 2
            local dw = (x + w - 2) - dx
            rect(dx, y + 3, dw, h - 9, P.LCD_BACK)
            local ink2 = rgba(RADIO_FACE.SPORTS_INK, 255 * glow)
            if lit then
                text("FM", dx + 3, y + 5.6, ink2, 0.3, 2)
                local s = freqLabel(r, dw)
                text(s, dx + dw / 2, y + 3 + (h - 9) * 0.6, ink2, fitLy(s, dw - 2, 0.62))
            end
            signalBars(dx + dw - 7.5, y + 4.2, 6, 3.6, r.quality, lit, glow)
            if knob then
                disc(x + 5.5, y + h / 2 - 2, 4.2, P.CHROME_DARK)
                disc(x + 5.5, y + h / 2 - 2, 3.4, P.HOOD)
                stroke(
                    x + 5.5,
                    y + h / 2 - 5,
                    x + 5.5,
                    y + h / 2 - 3.6,
                    ink(lit and glow or 0, RADIO_FACE.SPORTS_INK),
                    0.5
                )
            end
            lamp(x + w / 2, y + h - 3, 0.8, lit, RADIO_FACE.SPORTS_INK, glow)
        end

        -- the CB set: a grey box, red LED digits, an S-meter whose needle reads the signal, RX and TX lamps
        function FACES.cb(x, y, w, h, r, lit, glow)
            rect(x - 1, y - 1, w + 2, h + 2, P.HOOD_RIM)
            rect(x, y, w, h, RADIO_FACE.CB_BODY)
            readout(x + 2, y + 2.4, w - 4, h * 0.3, RADIO_FACE.LED_BACK, RADIO_FACE.LED_RED, r, lit, glow)
            local mcx, mcy, mr = x + w / 2, y + h - 3, math.min(9, w * 0.3)
            rect(mcx - mr - 1, mcy - mr - 1, 2 * mr + 2, mr + 1.6, blend(lit and glow or 0, P.LIT_INK, P.UNLIT_INK))
            arc(mcx, mcy, 60, 0, 1, mr - 1, P.FACE, 0.5)
            arc(mcx, mcy, 60, 0.7, 1, mr - 1, ink(lit and glow or 0, P.RED), 0.8)
            needleAt(mcx, mcy, 60, lit and (r.quality or 0) or 0, mr - 1.2, 0, 0.5, lit, { 20, 20, 20 })
            text("S", mcx, mcy - 2.2, P.FACE, 0.3, 2)
            lamp(x + 2.6, y + h - 3, 0.8, lit, P.GREEN, glow)
            lamp(x + w - 2.6, y + h - 3, 0.8, lit and r.transmitting, P.RED, glow)
        end

        -- the marine VHF: an amber LCD with the frequency, the signal and VHF printed over it, the red channel 16 key
        function FACES.marine(x, y, w, h, r, lit, glow)
            rect(x - 1, y - 1, w + 2, h + 2, P.HOOD_RIM)
            rect(x, y, w, h, RADIO_FACE.MARINE_BODY)
            text("VHF", x + w / 2, y + 3.4, ink(lit and glow or 0), 0.3, 2)
            local ly, lh = y + 6, h * 0.42
            rect(x + 2, ly, w - 4, lh, RADIO_FACE.MARINE_BACK)
            if lit then
                local s = freqLabel(r, w - 4)
                local col = rgba(RADIO_FACE.MARINE_INK, 255 * glow)
                text(s, x + w / 2, ly + lh * 0.42, col, fitLy(s, w - 6, lh / 13))
            end
            signalBars(x + w - 9, ly + lh - 3.6, 6, 3, r.quality, lit, glow)
            local by = y + h - 4.4
            rect(x + 2.4, by - 1.6, 6, 3.4, tocolor(150, 24, 20, 255))
            if w >= 26 then
                text("16", x + 5.4, by + 0.1, rgba(P.LIT_INK, 220), 0.3)
            end
            lamp(x + w - 3, by, 0.8, lit and r.transmitting, P.RED, glow)
        end

        -- the comms panel of an aircraft or a tank: COM over an amber digit window, the signal, a TX caption
        function FACES.air(x, y, w, h, r, lit, glow)
            panelPlate(x, y, w, h, RADIO_FACE.AIR_BODY)
            text("COM", x + 6, y + 3.6, ink(lit and glow or 0), 0.3, 2)
            signalBars(x + w - 9, y + 2, 6, 3.4, r.quality, lit, glow)
            readout(x + 2, y + 6.6, w - 4, h * 0.34, P.FACE, P.AMBER, r, lit, glow)
            caption(x + 2.4, y + h - 9.4, w - 4.8, 6.4, "TX", lit and r.transmitting, P.RED, glow)
        end

        -- the dispatch set: a light bar of red and blue over a green LCD, the signal and the TX lamp
        function FACES.dispatch(x, y, w, h, r, lit, glow)
            rect(x - 1, y - 1, w + 2, h + 2, P.HOOD_RIM)
            rect(x, y, w, h, RADIO_FACE.DISPATCH_BODY)
            rect(x + 2, y + 2, w / 2 - 2, 2.2, ink(lit and glow or 0, RADIO_FACE.DISPATCH_RED))
            rect(x + w / 2, y + 2, w / 2 - 2, 2.2, ink(lit and glow or 0, RADIO_FACE.DISPATCH_BLUE))
            text(w >= 34 and "DISPATCH" or "PD", x + w / 2, y + 7, ink(lit and glow or 0), 0.28, 2)
            readout(x + 2, y + 10, w - 4, h * 0.3, P.LCD_BACK, P.LCD_INK, r, lit, glow)
            signalBars(x + 2.4, y + h - 6.4, 7, 4, r.quality, lit, glow)
            lamp(x + w - 3, y + h - 4, 0.9, lit and r.transmitting, P.RED, glow)
        end

        -- The vehicle's radio as a face of `family` ("classic" | "standard" | "sports" | "cb" | "marine" | "air";
        -- a dispatch vehicle's set shows its own whatever the design) in the box (x, y, w, h): the frequency, the
        -- on light and the signal, lit like the lamps (the panel powered) and only while the set is on. Clicking it
        -- with the cursor up opens the set's panel (see the onClientClick handler).
        local function radio(family, x, y, w, h, f)
            local r = f.radio
            local face = FACES[r.kind == "dispatch" and "dispatch" or family] or FACES.standard
            local lit = f.powered and r.on and f.glow > 0 or false
            face(x, y, w, h, r, lit, lit and f.glow or 0)
            faceHit = { px(x), py(y), px(x + w), py(y + h), getTickCount(), r.ref }
        end

        L.radio = radio
        L.revs, L.segments = revs, segments
        L.heat, L.heatLamp = heat, heatLamp
        L.panel, L.airspeed, L.altimeter, L.climb, L.gyro = panel, airspeed, altimeter, climb, gyro
        L.text, L.rect, L.stroke, L.disc, L.frame = text, rect, stroke, disc, frame
        L.at, L.polar, L.tick, L.arc, L.hand, L.needleAt, L.hub, L.bezel, L.scale =
            at, polar, tick, arc, hand, needleAt, hub, bezel, scale
        L.lampShows, L.telltales, L.caption, L.ignition, L.horizon, L.tape, L.small =
            lampShows, telltales, caption, ignition, horizon, tape, small
        return L
    end

    -- Where a design with a radio face draws it, and at what scale: ign is the x of its ignition barrel's centre
    -- and right the x of its right edge, both in the design's units before any shift; K its natural scale.
    -- Returns { K, shift, x, w, h }: the scale and shift for its layout, the face's left edge and width (its height
    -- is h, standing on the design's bottom edge like the barrel's plate). The face takes FACE.W where the screen
    -- has room, narrows down to FACE.MIN where not, and below that the design shrinks to fit (FACE note above).
    local canvasHalf = c.sw / c.s / 2 -- 320 at 4:3, about 427 at 16:9
    local function radioFit(ign, right, K)
        local leftOff = FACE.IGN_CLEAR - 640 / 2 - (canvasHalf - 320) -- screen offsets from the middle
        local rightOff = FACE.RIGHT_CLEAR - 640 / 2 + (canvasHalf - 320)
        local base = right + FACE.GAP - ign -- barrel centre to the face's left edge
        local w = math.min(FACE.W, (rightOff - leftOff) / K - base)
        if w < FACE.MIN then
            w = FACE.MIN
            K = (rightOff - leftOff) / (base + w)
        end
        local left, faceRight = ign - (IGN_TICK_R + 3), right + FACE.GAP + w
        local centred = 320 - (left + faceRight) / 2
        local lo, hi = leftOff / K - (ign - 320), rightOff / K - (faceRight - 320)
        return { K = K, shift = math.max(lo, math.min(hi, centred)), x = right + FACE.GAP, w = w, h = FACE.H }
    end

    local kit = { logic = logic, P = P, layout = layout, ink = ink, blend = blend, rgba = rgba, ease = ease }
    kit.radioFit = radioFit
    local designs = {}
    for _, name in ipairs(DESIGNS) do
        designs[name] = ctx.load("client/dashboards/" .. name .. ".lua", "=hud/dashboards/" .. name .. ".lua")(kit)
    end

    -- the design a vehicle type's driver sees, or nil for none (the dev preview can force one)
    local function designOf(vt)
        local name = logic.design(vt)
        if name and preview and preview.design then
            name = preview.design
        end
        return name and designs[name] or nil
    end

    -- canvas y of the top edge of vt's dashboard, nil when it has none (a bicycle, a trailer)
    function M.top(vt)
        local design = designOf(vt)
        return design and design.top or nil
    end

    local function radioRunning()
        local res = getResourceFromName("radio")
        return res and getResourceState(res) == "running"
    end

    -- the radio resource's activeState, asked at most every ACTIVE_MS (the face is drawn every frame)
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

    -- What the radio face shows (f.radio): { ref, kind, on, freq, quality, station, transmitting }. From the radio
    -- resource's activeState when the driver's active radio is this vehicle's (with the signal), else from the
    -- vehicles.radio element data the vehicles server publishes (no signal known). The dev preview's `radio`
    -- table is laid over it.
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

    -- a click on the radio face with the cursor up opens the vehicle's radio panel (not while a ui list or dialog
    -- is open over it)
    addEventHandler("onClientClick", root, function(button, state, x, y)
        local hit = faceHit
        if button ~= "left" or state ~= "down" or not hit or not hit[6] or not isCursorShowing() then
            return
        end
        if getTickCount() - hit[5] > 250 or x < hit[1] or x > hit[3] or y < hit[2] or y > hit[4] then
            return
        end
        if uiBusy() then
            return
        end
        if radioRunning() then
            pcall(function()
                exports.radio:panelOpen(hit[6])
            end)
        end
    end)

    -- export: the canvas y of the top of whatever holds the bottom centre of the screen: the dashboard's top edge
    -- while one is drawn for this driver (M.top of the vehicle's design), 480 otherwise. ui's action text and help
    -- tip and items' goggle battery line end above it.
    function bottomSafeY()
        if drawnTop and getTickCount() - drawnAt < 250 then
            return drawnTop
        end
        return 480
    end

    -- export: the driver's dashboard is showing its radio face (drawn this last quarter second): the radio
    -- resource's own readout stays hidden then, so the set shows in one place. A passenger, or a driver of a design
    -- with no face (motorbike, scooter, quad, even with a dispatch set), gets false.
    function radioFaceShown()
        return faceHit ~= nil and getTickCount() - faceHit[5] < 250
    end

    -- the dashboard of `vehicle` (vt: its data vehicle type) for its driver; every frame
    function M.draw(vehicle, vt)
        local design = designOf(vt)
        if not design then
            return
        end
        local now = getTickCount()
        drawnTop, drawnAt = design.top, now
        local dt = lastTick and math.max(0, math.min(100, now - lastTick)) or 0
        lastTick = now
        local fresh = track(vehicle)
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
        shown.speed = ease(shown.speed, powered and s.kmh or 0, dt, 120)
        shown.fuel = ease(shown.fuel, powered and logic.fuelShare(s.fuel, s.maxFuel) or 0, dt, 350)
        shown.volts = ease(shown.volts, logic.voltShare(volts), dt, shot and 60 or 250)
        shown.heat = ease(shown.heat, powered and s.heat or 0, dt, 180)

        local pos = logic.keyPosition(s, shot)
        local keyTarget = logic.KEY_ANGLES[pos]
        if vehicle ~= keyVehicle then
            keyVehicle, keyAngle = vehicle, keyTarget -- the key is already where it is on getting in
        end
        keyAngle = logic.keyStep(keyAngle, keyTarget, dt)

        design.draw({
            vehicle = vehicle,
            vt = vt,
            fresh = fresh, -- the first frame in this vehicle: a design's own needles go back to rest
            s = s,
            powered = powered,
            glow = glow,
            shot = shot,
            now = now,
            dt = dt,
            kmh = s.kmh,
            rpmShare = powered and math.max(0, math.min(1, needle / logic.MAX_RPM)) or 0,
            cranking = shot ~= nil and shot.rpm ~= nil,
            gear = getVehicleCurrentGear(vehicle),
            shown = shown,
            speedTop = speedTop, -- km/h, from the handling's top speed
            topKmh = handling and handling.maxVelocity,
            lamps = logic.lamps(s),
            keyPos = pos,
            keyAngle = keyAngle,
            ign = ignitionOf(vehicle, s, now, dt),
            radio = radioOf(vehicle, s),
        })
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
    function M.preview(overrides, kind, code, how)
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

    return M
end
