-- The quad bike's dashboard (a vehicle type with dash = "quad"): one rubber-edged pod, all LCD. The speed in big
-- digits in the middle, the revs as an arc of segments over it (the last ones red), the fuel as a row of bars
-- under it, and four tell-tales along the bottom: check engine, fuel, headlight and the handbrake a quad has.
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 268, 420, 104, 54
    local L = kit.layout(K, BOTTOM, Y + H)
    local MID = X + W / 2
    local ARC_CY, ARC_R, ARC_HALF, ARC_SEGMENTS, ARC_RED = Y + 33, 28, 56, 14, 12 -- segments from ARC_RED are red
    local LCD_X, LCD_Y, LCD_W, LCD_H = MID - 17, Y + 15, 34, 13
    local BAR_X, BAR_Y, BAR_W, BAR_H, BARS = MID - 17, Y + 33, 34, 3.4, 8
    local TELL_Y = Y + 45.5
    local TELL_X = { MID - 21, MID - 7, MID + 7, MID + 21 }
    local TELLTALES = { "chk", "fuel", "lgt", "hbk" }
    local RUBBER, SHELL = tocolor(40, 40, 42, 255), tocolor(204, 96, 22, 255) -- an orange shell in a rubber edge
    local SEGMENT_OFF = tocolor(18, 30, 22, 255)

    local function drawPod()
        local r = H / 2
        for _, layer in ipairs({ { 1.6, RUBBER }, { 0, SHELL }, { -2.2, P.HOOD } }) do
            local grow, colour = layer[1], layer[2]
            L.disc(X + r, Y + r, r + grow, colour)
            L.disc(X + W - r, Y + r, r + grow, colour)
            L.rect(X + r, Y - grow, W - 2 * r, H + 2 * grow, colour)
        end
    end

    local function drawRevs(f)
        local lit = f.powered and math.ceil(f.rpmShare * ARC_SEGMENTS - 0.001) or 0
        L.segments(MID, ARC_CY, ARC_R, -ARC_HALF, ARC_HALF, ARC_SEGMENTS, function(i)
            if i > lit then
                return SEGMENT_OFF
            end
            return rgba(i >= ARC_RED and logic.RED or P.LCD_INK, 255 * f.glow)
        end, 2.6)
    end

    local function drawSpeed(f)
        L.rect(LCD_X - 0.8, LCD_Y - 0.8, LCD_W + 1.6, LCD_H + 1.6, P.CHROME_DARK)
        L.rect(LCD_X, LCD_Y, LCD_W, LCD_H, P.LCD_BACK)
        if f.powered then
            local lcd = rgba(P.LCD_INK, 255 * f.glow)
            L.text(string.format("%d", math.floor(f.kmh + 0.5)), MID - 3, LCD_Y + LCD_H / 2 + 0.3, lcd, 1.05)
            L.text("km/h", MID + 11.5, LCD_Y + LCD_H - 2.6, lcd, 0.3, 2)
        end
    end

    -- the fuel level: LCD bars filling left to right, the last one blinking on a low tank
    local function drawFuel(f)
        local share = f.shown.fuel
        local lit = math.ceil(share * BARS - 0.001)
        local low = share <= logic.FUEL_LOW
        local rgb = low and logic.RED or P.LCD_INK
        local w = BAR_W / BARS
        for i = 1, BARS do
            local on = f.powered and i <= lit and not (low and i == lit and not logic.lit("slow", f.now))
            L.rect(BAR_X + (i - 1) * w + 0.4, BAR_Y, w - 0.8, BAR_H, on and rgba(rgb, 255 * f.glow) or SEGMENT_OFF)
        end
        L.text("E", BAR_X - 3, BAR_Y + BAR_H / 2, ink(f.glow, logic.RED), 0.38, 2)
        L.text("F", BAR_X + BAR_W + 3, BAR_Y + BAR_H / 2, ink(f.glow), 0.38, 2)
    end

    local function draw(f)
        drawPod()
        drawRevs(f)
        drawSpeed(f)
        drawFuel(f)
        L.telltales(f, TELLTALES, TELL_X, TELL_Y)
        L.ignition(f, X - 20, Y + H - 17.5)
    end

    return { top = BOTTOM - H * K, draw = draw }
end
