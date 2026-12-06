-- The heavy truck's and the bus's dashboard (a vehicle type with dash = "truck"): a wide flat panel screwed to the
-- cab, brown-grey. A big speedometer on the left, a diesel's slow tachometer on the right reading to 3000 with a
-- green economy band, a fuel gauge and a voltmeter between them, and under those the warnings in a row of square
-- windows, as a lorry has them.
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 206, 424, 228, 50
    -- the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
    local FIT = kit.radioFit(X - 20, X + W + 1, K)
    local L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local DIAL_R, DIAL_CY, SWEEP = 21, Y + 25.5, 120
    local SPEEDO_CX, TACHO_CX = X + 29, X + W - 29
    local FUEL_CX, VOLT_CX, SMALL_CY, SMALL_R = 297, 343, Y + 20, 13
    local LAMP_Y, LAMP_W, LAMP_H = Y + 40.5, 13.2, 11.4
    local LAMP_X = { 285, 299, 313, 327, 341, 355 }
    local LAMPS = { "bat", "chk", "fuel", "lgt", "dor", "hbk" }
    local PLATE, RIM = tocolor(34, 30, 26, 250), tocolor(86, 78, 68, 250)
    local TACHO_TOP = 30 -- hundreds of revs
    local ECONOMY_FROM, ECONOMY_TO = 0.35, 0.6

    local function drawSpeedo(f)
        local cx, cy, r = SPEEDO_CX, DIAL_CY, DIAL_R
        local top = f.speedTop
        local col = ink(f.glow)
        L.bezel(cx, cy, r)
        L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 4, col, 0.5)
        L.text("km/h", cx, cy - 6, col, 0.42, 2)
        L.rect(cx - 6.5, cy + 6, 13, 5.6, P.LCD_BACK)
        if f.powered then
            L.text(string.format("%d", math.floor(f.kmh + 0.5)), cx, cy + 8.9, rgba(P.LCD_INK, 255 * f.glow), 0.55)
        end
        L.needleAt(cx, cy, SWEEP, math.min(f.shown.speed, top) / top, r - 2, 3.5, 1.1, f.powered)
        L.hub(cx, cy, 2.4)
    end

    local function drawTacho(f)
        local cx, cy, r = TACHO_CX, DIAL_CY, DIAL_R
        local col = ink(f.glow)
        L.bezel(cx, cy, r)
        L.arc(cx, cy, SWEEP, ECONOMY_FROM, ECONOMY_TO, r - 1.6, ink(f.glow, P.GREEN), 1.8)
        L.text("x100", cx, cy - 6, col, 0.42, 2)
        L.text("RPM", cx, cy + 8.5, col, 0.46, 2)
        L.revs(cx, cy, r, SWEEP, TACHO_TOP, 5, f, col, ink(f.glow, logic.RED), 0.5)
    end

    -- the warning lamps: each symbol behind its own square window
    local function drawLamps(f)
        for _, x in ipairs(LAMP_X) do
            L.rect(x - LAMP_W / 2, LAMP_Y - LAMP_H / 2, LAMP_W, LAMP_H, P.CHROME_DARK)
            L.rect(x - LAMP_W / 2 + 0.5, LAMP_Y - LAMP_H / 2 + 0.5, LAMP_W - 1, LAMP_H - 1, P.FACE)
        end
        L.telltales(f, LAMPS, LAMP_X, LAMP_Y)
    end

    local function draw(f)
        L.panel(X, Y, W, H, PLATE, RIM)
        drawSpeedo(f)
        drawTacho(f)
        L.small(FUEL_CX, SMALL_CY, SMALL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f)
        L.small(VOLT_CX, SMALL_CY, SMALL_R, 55, f.shown.volts, "8", "16", "VOLT", logic.voltShare(logic.VOLTS_LOW), f)
        drawLamps(f)
        L.ignition(f, X - 20, Y + H - 17.5)
        L.radio("cb", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f)
    end

    return { top = BOTTOM - H * FIT.K, draw = draw }
end
