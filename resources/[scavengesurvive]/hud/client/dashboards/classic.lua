-- The classic car's dashboard (a vehicle type with dash = "classic"): a chrome-trimmed binnacle with ivory faces
-- and dark print. The speedometer is a strip: the scale printed along a long window, a red pointer sliding across
-- it. No tachometer, as these cars never had one. A round fuel gauge at the left end and a voltmeter at the right,
-- the tell-tales in a row under the strip. The faces glow ivory with the panel lit and go grey with it dark.
return function(kit)
    local logic, P, blend, rgba = kit.logic, kit.P, kit.blend, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 210, 428, 220, 48
    -- the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
    local FIT = kit.radioFit(X - 20, X + W + 1.6, K)
    local L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local STRIP_X, STRIP_Y, STRIP_W, STRIP_H, STRIP_PAD = 262, Y + 6, 116, 15, 7
    local GAUGE_R, GAUGE_CY = 17, Y + 24
    local FUEL_CX, VOLT_CX = X + 26, X + W - 26
    local TELL_Y = Y + 38.5
    local TELL_X = { 285, 299, 313, 327, 341, 355 }
    local TELLTALES = { "bat", "chk", "fuel", "lgt", "dor", "hbk" }
    local BODY = tocolor(30, 18, 16, 250) -- oxblood paint
    local FACE_LIT, FACE_DARK = { 236, 228, 200 }, { 96, 94, 88 }
    local PRINT_LIT, PRINT_DARK = { 28, 22, 18 }, { 34, 32, 30 }
    local PRINT_RED = { 176, 24, 20 }

    -- the binnacle: a painted box in a chrome frame, a chrome waistline across it
    local function drawBody()
        L.rect(X - 1.6, Y - 1.6, W + 3.2, H + 3.2, P.CHROME)
        L.rect(X - 0.6, Y - 0.6, W + 1.2, H + 1.2, P.CHROME_DARK)
        L.rect(X, Y, W, H, BODY)
        L.rect(X, Y + H - 4.4, W, 0.8, P.CHROME)
    end

    -- the strip speedometer: 0 .. speedTop km/h left to right, the pointer a red bar across the window
    local function drawStrip(f, face, print)
        local top = f.speedTop
        L.rect(STRIP_X - 1.4, STRIP_Y - 1.4, STRIP_W + 2.8, STRIP_H + 2.8, P.CHROME)
        L.rect(STRIP_X - 0.5, STRIP_Y - 0.5, STRIP_W + 1, STRIP_H + 1, P.CHROME_DARK)
        L.rect(STRIP_X, STRIP_Y, STRIP_W, STRIP_H, face)
        local x0, span = STRIP_X + STRIP_PAD, STRIP_W - 2 * STRIP_PAD
        local steps = top / (logic.speedStep(top) / 2)
        for i = 0, steps do
            local x = x0 + span * i / steps
            if i % 2 == 0 then
                L.stroke(x, STRIP_Y + STRIP_H - 5.5, x, STRIP_Y + STRIP_H, print, 0.7)
                L.text(tostring(math.floor(i / steps * top + 0.5)), x, STRIP_Y + 4.8, print, 0.5)
            else
                L.stroke(x, STRIP_Y + STRIP_H - 3, x, STRIP_Y + STRIP_H, print, 0.4)
            end
        end
        local x = x0 + span * math.min(f.shown.speed, top) / top
        L.rect(x - 0.6, STRIP_Y, 1.2, STRIP_H, rgba(f.powered and P.NEEDLE_LIT or P.NEEDLE_DARK, 255))
        L.text("KM/H", 320, STRIP_Y + STRIP_H + 5, blend(f.glow, FACE_LIT, FACE_DARK), 0.34, 2)
    end

    -- a round gauge with a printed face: the scale over a pivot low on the dial, its low end red up to `redTo`
    local function drawGauge(f, cx, frac, lowLabel, highLabel, name, redTo, face, print)
        local py, r, sweep = GAUGE_CY + 5, 13, 55
        local red = blend(f.glow, PRINT_RED, PRINT_DARK)
        L.bezel(cx, GAUGE_CY, GAUGE_R, face)
        L.arc(cx, py, sweep, 0, redTo, r, red, 0.7)
        L.arc(cx, py, sweep, redTo, 1, r, print, 0.7)
        for i = 0, 4 do
            local fr = i / 4
            L.tick(cx, py, sweep, fr, r, r - (i % 2 == 0 and 3 or 1.8), fr < redTo and red or print, 0.7)
        end
        local lx, ly = L.polar(cx, py, sweep, 0, r)
        L.text(lowLabel, lx - 0.6, ly + 4, red, 0.44, 2)
        local hx, hy = L.polar(cx, py, sweep, 1, r)
        L.text(highLabel, hx + 0.6, hy + 4, print, 0.44, 2)
        L.text(name, cx, py + 5, print, 0.36, 2)
        L.needleAt(cx, py, sweep, frac, r - 1.5, 2, 0.9, f.powered)
        L.hub(cx, py, 1.6)
    end

    local function draw(f)
        local face = blend(f.glow, FACE_LIT, FACE_DARK)
        local print = blend(f.glow, PRINT_LIT, PRINT_DARK)
        drawBody()
        drawStrip(f, face, print)
        drawGauge(f, FUEL_CX, f.shown.fuel, "E", "F", "FUEL", 0.125, face, print)
        drawGauge(f, VOLT_CX, f.shown.volts, "8", "16", "VOLT", logic.voltShare(logic.VOLTS_LOW), face, print)
        L.telltales(f, TELLTALES, TELL_X, TELL_Y)
        L.ignition(f, X - 20, Y + H - 17.5)
        L.radio("classic", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f)
    end

    return { top = BOTTOM - H * FIT.K, draw = draw }
end
