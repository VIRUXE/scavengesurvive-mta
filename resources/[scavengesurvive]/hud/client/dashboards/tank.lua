-- The armoured vehicle's dashboard (a vehicle type with dash = "tank"): an olive-drab plate riveted along its
-- edges. The hull's heading on a tape across the top, as the driver sees little else through the slit; the
-- speedometer on the left and the tachometer on the right, their print a pale service green; the fuel gauge between
-- them over a row of warning captions: ENG, FUEL, LTS, BATT and BRK. An armed one (the Rhino: f.s.heat) has the
-- gun's temperature gauge beside the fuel gauge and a sixth caption, OVHT, flashing red while the gun overheats.
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 210, 420, 220, 54
    -- the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
    local FIT = kit.radioFit(X - 20, X + W + 1.4, K)
    local L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local DIAL_R, DIAL_CY, SWEEP = 17, Y + 33, 120
    local SPEEDO_CX, TACHO_CX = X + 27, X + W - 27
    local FUEL_CY, FUEL_R = Y + 28, 11
    local PAIR = 16 -- with the gun's gauge: how far the two small gauges sit either side of the middle
    local CAPTION_X, CAPTION_Y, CAPTION_W, CAPTION_H, CAPTION_PITCH = 275.5, Y + 40.5, 17, 7.5, 18
    local CAPTIONS = { { "ENG", "chk" }, { "FUEL", "fuel" }, { "LTS", "lgt" }, { "BATT", "bat" }, { "BRK", "hbk" } }
    local OLIVE, OLIVE_RIM = tocolor(54, 62, 36, 252), tocolor(30, 36, 20, 255)
    local OLIVE_EDGE, RIVET = tocolor(96, 108, 66, 255), tocolor(82, 92, 56, 255)
    local SERVICE = { 196, 214, 150 } -- the dials' print, lit
    local RIVETS = 12

    -- the plate: a row of rivets along its top and bottom edges
    local function drawPlate()
        L.rect(X - 1.4, Y - 1.4, W + 2.8, H + 2.8, OLIVE_RIM)
        L.rect(X, Y, W, H, OLIVE)
        L.rect(X, Y, W, 0.6, OLIVE_EDGE)
        for i = 0, RIVETS do
            local x = X + 4 + (W - 8) * i / RIVETS
            for _, y in ipairs({ Y + 2.6, Y + H - 2.6 }) do
                L.disc(x, y, 1.3, OLIVE_RIM)
                L.disc(x - 0.2, y - 0.2, 0.9, RIVET)
            end
        end
    end

    local function drawSpeedo(f)
        local cx, cy, r = SPEEDO_CX, DIAL_CY, DIAL_R
        local top = f.speedTop
        local col = ink(f.glow, SERVICE)
        L.bezel(cx, cy, r, nil, P.CHROME_DARK)
        L.scale(cx, cy, r, SWEEP, top, logic.speedStep(top), 2, col, 0.44)
        L.text("KM/H", cx, cy - 5, col, 0.36, 2)
        L.rect(cx - 5.5, cy + 4.6, 11, 5, P.LCD_BACK)
        if f.powered then
            L.text(string.format("%d", math.floor(f.kmh + 0.5)), cx, cy + 7.2, rgba(P.LCD_INK, 255 * f.glow), 0.48)
        end
        L.needleAt(cx, cy, SWEEP, math.min(f.shown.speed, top) / top, r - 2, 3, 1, f.powered)
        L.hub(cx, cy, 2)
    end

    local function drawTacho(f)
        local cx, cy, r = TACHO_CX, DIAL_CY, DIAL_R
        local col = ink(f.glow, SERVICE)
        L.bezel(cx, cy, r, nil, P.CHROME_DARK)
        L.text("RPM", cx, cy + 7, col, 0.38, 2)
        L.revs(cx, cy, r, SWEEP, logic.MAX_RPM / 1000, 1, f, col, ink(f.glow, logic.RED), 0.46)
    end

    local function draw(f)
        drawPlate()
        L.tape(320, Y + 5.5, 104, 8.5, f.s.heading, f.glow, f.powered)
        drawSpeedo(f)
        drawTacho(f)
        local armed = f.s.heat ~= nil
        local captionX = armed and CAPTION_X - CAPTION_PITCH / 2 or CAPTION_X
        L.small(armed and 320 - PAIR or 320, FUEL_CY, FUEL_R, 55, f.shown.fuel, "E", "F", "FUEL", 0.125, f)
        for i, entry in ipairs(CAPTIONS) do
            local on, rgb = L.lampShows(f, entry[2])
            local x = captionX + (i - 1) * CAPTION_PITCH
            L.caption(x, CAPTION_Y, CAPTION_W, CAPTION_H, entry[1], on, rgb, f.glow)
        end
        if armed then
            L.heat(320 + PAIR, FUEL_CY, FUEL_R, 55, f.shown.heat, "GUN", f)
            local x = captionX + #CAPTIONS * CAPTION_PITCH
            L.caption(x, CAPTION_Y, CAPTION_W, CAPTION_H, "OVHT", L.heatLamp(f), P.RED, f.glow)
        end
        L.ignition(f, X - 20, Y + H - 17.5)
        L.radio("air", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f)
    end

    return { top = BOTTOM - H * FIT.K, draw = draw }
end
