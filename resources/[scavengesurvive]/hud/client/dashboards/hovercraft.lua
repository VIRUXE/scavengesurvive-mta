-- The hovercraft's dashboard (a vehicle type with dash = "hovercraft"): a grey console with an orange rim, as
-- rescue craft are painted. It crosses land as well as water, so its speed reads in km/h on the left; on the
-- right the lift fan's speed in percent, with the green band it must sit in to stay on its cushion. Between them a
-- compass strip over the fuel gauge and three tell-tales (check engine, fuel, lights).
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 214, 428, 212, 50
    -- the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
    local FIT = kit.radioFit(X - 20, X + W + 1, K)
    local L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local DIAL_R, DIAL_CY, SWEEP = 21, Y + 25.5, 120
    local SPEEDO_CX, LIFT_CX = X + 27, X + W - 27
    local FUEL_CY, FUEL_R = Y + 27, 11
    local TELL_Y = Y + 42
    local TELL_X = { 303.5, 320, 336.5 }
    local TELLTALES = { "chk", "fuel", "lgt" }
    local GREY, ORANGE = tocolor(46, 50, 54, 250), tocolor(226, 108, 20, 255)
    local LIFT_TOP, LIFT_IDLE = 100, 0.6 -- percent; the fan's share with the engine idling
    local lift = 0 -- the eased fan speed, as a share of the gauge

    local function drawSpeedo(f)
        local cx, cy, r = SPEEDO_CX, DIAL_CY, DIAL_R
        local top = f.speedTop
        local col = ink(f.glow)
        L.bezel(cx, cy, r, nil, ORANGE)
        L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 2, col, 0.5)
        L.text("km/h", cx, cy - 6, col, 0.42, 2)
        L.rect(cx - 6.5, cy + 6, 13, 5.6, P.LCD_BACK)
        if f.powered then
            L.text(string.format("%d", math.floor(f.kmh + 0.5)), cx, cy + 8.9, rgba(P.LCD_INK, 255 * f.glow), 0.55)
        end
        L.needleAt(cx, cy, SWEEP, math.min(f.shown.speed, top) / top, r - 2, 3.5, 1.1, f.powered)
        L.hub(cx, cy, 2.4)
    end

    local function drawLift(f)
        local cx, cy, r = LIFT_CX, DIAL_CY, DIAL_R
        local col = ink(f.glow)
        L.bezel(cx, cy, r, nil, ORANGE)
        L.arc(cx, cy, SWEEP, 0, 0.5, r - 1.6, ink(f.glow, P.RED), 1.8)
        L.arc(cx, cy, SWEEP, LIFT_IDLE, 1, r - 1.6, ink(f.glow, P.GREEN), 1.8)
        L.scale(cx, cy, r, SWEEP, LIFT_TOP, 20, 2, col, 0.5)
        L.text("LIFT", cx, cy - 6, col, 0.42, 2)
        L.text("%", cx, cy + 8.5, col, 0.46, 2)
        L.needleAt(cx, cy, SWEEP, f.powered and lift or 0, r - 2, 3.5, 1.1, f.powered)
        L.hub(cx, cy, 2.4)
    end

    local function draw(f)
        if f.fresh then
            lift = 0
        end
        local target = f.s.engine and LIFT_IDLE + (1 - LIFT_IDLE) * f.rpmShare or 0
        lift = kit.ease(lift, f.cranking and f.rpmShare or target, f.dt, 500)

        L.panel(X, Y, W, H, GREY, ORANGE)
        drawSpeedo(f)
        drawLift(f)
        L.tape(320, Y + 3.5, 78, 8.5, f.s.heading, f.glow, f.powered)
        L.small(320, FUEL_CY, FUEL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f)
        L.telltales(f, TELLTALES, TELL_X, TELL_Y)
        L.ignition(f, X - 20, Y + H - 17.5)
        L.radio("marine", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f)
    end

    return { top = BOTTOM - H * FIT.K, draw = draw }
end
