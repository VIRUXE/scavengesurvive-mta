-- The 4x4's dashboard (a vehicle type with dash = "offroad"): a squared-off cluster with a sand-coloured lip. The
-- speedometer on the left and the tachometer on the right, and between them two inclinometers: the vehicle seen
-- from behind leaning with its roll, and seen from the side tipping with its pitch, each against a scale of +-45
-- degrees with the angle in digits. Fuel and volts are bars under them, over the row of tell-tales.
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 206, 418, 228, 56
    -- the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
    local FIT = kit.radioFit(X - 20, X + W + 1, K)
    local L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local DIAL_R, DIAL_CY, SWEEP = 21, Y + 30, 120
    local SPEEDO_CX, TACHO_CX = X + 26, X + W - 26
    local INC_R, INC_CY = 12, Y + 17.5
    local ROLL_CX, PITCH_CX = 301, 339
    local INC_LIMIT = 45
    local BAR_Y, BAR_W, BAR_H = Y + 33.5, 30, 3.6
    local FUEL_X, VOLT_X = 286, 324
    local TELL_Y = Y + 48.5
    local TELL_X = { 285, 299, 313, 327, 341, 355 }
    local TELLTALES = { "bat", "chk", "fuel", "lgt", "dor", "hbk" }
    local SAND = { 196, 168, 110 }
    local LIP = tocolor(SAND[1], SAND[2], SAND[3], 255)
    -- outlines about the instrument's centre, x to the right and y down
    local REAR = { { -5, 2 }, { -5, -1 }, { -3, -4 }, { 3, -4 }, { 5, -1 }, { 5, 2 }, { -5, 2 } }
    local REAR_WHEELS = { { -4.4, 3.2 }, { 4.4, 3.2 } }
    local SIDE = { { -6.5, 2 }, { -6.5, -3.6 }, { 0.5, -3.6 }, { 2.6, -1 }, { 6.5, -1 }, { 6.5, 2 }, { -6.5, 2 } }
    local SIDE_WHEELS = { { -4, 2.6 }, { 4, 2.6 } }

    local function drawHousing()
        L.rect(X - 1, Y - 1, W + 2, H + 2, P.HOOD_RIM)
        L.rect(X, Y, W, H, P.HOOD)
        L.rect(X, Y - 1, W, 1.4, LIP)
    end

    local function drawSpeedo(f)
        local cx, cy, r = SPEEDO_CX, DIAL_CY, DIAL_R
        local top = f.speedTop
        local col = ink(f.glow)
        L.bezel(cx, cy, r)
        L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 2, col, 0.5)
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
        L.text("x1000", cx, cy - 6, col, 0.42, 2)
        L.text("RPM", cx, cy + 8.5, col, 0.46, 2)
        L.revs(cx, cy, r, SWEEP, logic.MAX_RPM / 1000, 1, f, col, ink(f.glow, logic.RED), 0.6)
    end

    -- an inclinometer: `outline` and its wheels turned `angle` degrees clockwise under a scale of +-45 degrees, a
    -- pointer at the rim, the angle in digits. It is a pendulum, so it reads with the key out; only the digits
    -- need the panel's power.
    local function drawTilt(f, cx, angle, outline, wheels)
        local cy, r = INC_CY, INC_R
        local col = ink(f.glow)
        L.bezel(cx, cy, r)
        for d = -INC_LIMIT, INC_LIMIT, 15 do
            local ax, ay = L.at(cx, cy, d, r - 0.8)
            local bx, by = L.at(cx, cy, d, r - (d % 45 == 0 and 3 or 2))
            L.stroke(ax, ay, bx, by, d == 0 and ink(f.glow, P.GREEN) or col, 0.6)
        end
        local shown = math.max(-INC_LIMIT, math.min(INC_LIMIT, angle))
        local a = math.rad(shown)
        local cosA, sinA = math.cos(a), math.sin(a)
        local oy = cy - 0.5
        local function point(p)
            return cx + p[1] * cosA - p[2] * sinA, oy + p[1] * sinA + p[2] * cosA
        end
        local body = ink(math.max(0.35, f.glow), SAND)
        for i = 1, #outline - 1 do
            local ax, ay = point(outline[i])
            local bx, by = point(outline[i + 1])
            L.stroke(ax, ay, bx, by, body, 0.8)
        end
        for _, wheel in ipairs(wheels) do
            local wx, wy = point(wheel)
            L.disc(wx, wy, 1.6, body)
        end
        L.hand(cx, cy, shown, r - 1, -(r - 3.6), 1, rgba(f.powered and P.NEEDLE_LIT or P.NEEDLE_DARK, 255))
        if f.powered then
            local digits = string.format("%d", math.min(99, math.floor(math.abs(angle) + 0.5)))
            L.text(digits, cx, cy + 8, rgba(P.LCD_INK, 255 * f.glow), 0.4)
        end
    end

    -- a bar gauge: the level filling a window left to right, red while it is under `redTo`
    local function drawBar(f, x, share, redTo, lowLabel, highLabel, name)
        local col = ink(f.glow)
        L.rect(x - 0.6, BAR_Y - 0.6, BAR_W + 1.2, BAR_H + 1.2, P.CHROME_DARK)
        L.rect(x, BAR_Y, BAR_W, BAR_H, P.LCD_BACK)
        if f.powered and share > 0 then
            local rgb = share <= redTo and logic.RED or P.LCD_INK
            L.rect(x, BAR_Y, BAR_W * math.min(1, share), BAR_H, rgba(rgb, 255 * f.glow))
        end
        L.text(lowLabel, x + 1.6, BAR_Y + BAR_H + 3.6, ink(f.glow, logic.RED), 0.32, 2)
        L.text(name, x + BAR_W / 2, BAR_Y + BAR_H + 3.6, col, 0.3, 2)
        L.text(highLabel, x + BAR_W - 1.6, BAR_Y + BAR_H + 3.6, col, 0.32, 2)
    end

    local function draw(f)
        local s = f.s
        drawHousing()
        drawSpeedo(f)
        drawTacho(f)
        drawTilt(f, ROLL_CX, s.roll, REAR, REAR_WHEELS)
        drawTilt(f, PITCH_CX, -s.pitch, SIDE, SIDE_WHEELS) -- the bonnet is on the right: it rises anticlockwise
        drawBar(f, FUEL_X, f.shown.fuel, logic.FUEL_LOW, "E", "F", "FUEL")
        drawBar(f, VOLT_X, f.shown.volts, logic.voltShare(logic.VOLTS_LOW), "8", "16", "VOLT")
        L.telltales(f, TELLTALES, TELL_X, TELL_Y)
        L.ignition(f, X - 20, Y + H - 17.5)
        L.radio("cb", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f)
    end

    return { top = BOTTOM - H * FIT.K, draw = draw }
end
