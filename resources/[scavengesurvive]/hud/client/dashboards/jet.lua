-- The jet's dashboard (a vehicle type with dash = "jet"): the plane's row of flight instruments on a blue-grey
-- panel, the airspeed indicator reading to 400 knots, and where a propeller aircraft shows its engine revs a
-- thrust gauge in percent. On the right the fuel gauge and the thrust over an annunciator panel: ENG, FUEL, LTS,
-- DOOR and a green GEAR caption while the undercarriage is down. An armed one (the Hydra: f.s.heat) has a panel
-- one caption wider, grown to the left so that its right edge stays clear of the skill bars: the weapons'
-- temperature gauge as a third small gauge, and a WPN OVHT caption beside GEAR that flashes red while they overheat.
return function(kit)
    local logic, P = kit.logic, kit.P

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 206, 426, 228, 48
    local ARMED_W = 18 -- the width an armed jet's panel gains: one more column of captions
    -- the radio face right of the panel, the whole shifted to stay centred (kit.radioFit); the armed panel's extra
    -- column pushes the face out by as much, and the fit shifts it back
    local FIT, FIT_ARMED = kit.radioFit(X - 20, X + W + 1, K), kit.radioFit(X - 20, X + W + ARMED_W + 1, K)
    local PLAIN = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local ARMED = kit.layout(FIT_ARMED.K, BOTTOM, Y + H, FIT_ARMED.shift)
    local R, CY, PITCH = 15, Y + 28, 33
    local CX = { X + 20, X + 20 + PITCH, X + 20 + 2 * PITCH, X + 20 + 3 * PITCH, X + 20 + 4 * PITCH }
    local SIDE = X + 171
    local KNOTS_TOP = 400
    local ARCS = { { 0.25, 0.7, P.GREEN }, { 0.7, 0.9, P.AMBER }, { 0.9, 1, P.RED } }
    local PLATE, RIM = tocolor(18, 24, 36, 250), tocolor(74, 88, 112, 250)
    local thrust = 0 -- the eased thrust, as a share of the gauge

    local function caption(L, f, col, row, label, key)
        local on, rgb = L.lampShows(f, key)
        L.caption(SIDE + col * 18, Y + 27.5 + row * 8.5, 17, 7.5, label, on, rgb, f.glow)
    end

    local function draw(f)
        local s = f.s
        if f.fresh then
            thrust = 0
        end
        local throttle = getPedControlState(localPlayer, "accelerate")
        local brake = getPedControlState(localPlayer, "brake_reverse")
        thrust = kit.ease(thrust, f.cranking and f.rpmShare or logic.thrustShare(s.engine, throttle, brake), f.dt, 700)

        local armed = s.heat ~= nil
        local L = armed and ARMED or PLAIN
        L.panel(X, Y, armed and W + ARMED_W or W, H, PLATE, RIM)
        L.airspeed(CX[1], CY, R, logic.knots(f.kmh), KNOTS_TOP, 100, ARCS, f)
        L.horizon(CX[2], CY, R, s.pitch, s.roll, f.glow)
        L.altimeter(CX[3], CY, R, s.altitude, f)
        L.gyro(CX[4], CY, R, s.heading, f)
        L.climb(CX[5], CY, R, s.climb, f)
        caption(L, f, 0, 0, "ENG", "chk")
        caption(L, f, 1, 0, "FUEL", "fuel")
        caption(L, f, 2, 0, "LTS", "lgt")
        local bulb = f.shot and f.shot.bulb
        local gear = f.powered and (s.gearDown or bulb) or false
        local thr = f.powered and thrust or 0
        if armed then
            L.small(SIDE + 10, Y + 16, 9, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f)
            L.small(SIDE + 33.5, Y + 16, 9, 55, thr, "0", "100", "THR %", 0, f)
            L.heat(SIDE + 60.5, Y + 16, 9, 55, f.shown.heat, "WPN", f)
            caption(L, f, 3, 0, "DOOR", "dor")
            L.caption(SIDE, Y + 36, 35, 7.5, "GEAR", gear, P.GREEN, f.glow)
            L.caption(SIDE + 36, Y + 36, 35, 7.5, "WPN OVHT", L.heatLamp(f), P.RED, f.glow)
        else
            L.small(SIDE + 12.5, Y + 16, 10, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f)
            L.small(SIDE + 40.5, Y + 16, 10, 55, thr, "0", "100", "THR %", 0, f)
            caption(L, f, 0, 1, "DOOR", "dor")
            L.caption(SIDE + 18, Y + 36, 35, 7.5, "GEAR", gear, P.GREEN, f.glow)
        end
        L.ignition(f, X - 20, Y + H - 17.5)
        local fit = armed and FIT_ARMED or FIT
        L.radio("air", fit.x, Y + H - 17.5 - fit.h / 2, fit.w, fit.h, f)
    end

    return { top = BOTTOM - H * math.max(FIT.K, FIT_ARMED.K), draw = draw }
end
