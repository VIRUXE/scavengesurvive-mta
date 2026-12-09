-- The scooter's dashboard (a vehicle type with dash = "scooter"): one round pod in a mint-green rim. The
-- speedometer fills it; the fuel level is an arc of LCD segments round the bottom of the dial, with the low-fuel
-- lamp on the face above it, and a lamp either side of the pod for check engine and the headlight. No tachometer.
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 274, 422, 92, 54
    local L = kit.layout(K, BOTTOM, Y + H)
    local CX, CY, R, SWEEP = X + W / 2, Y + 27, 22, 120
    local SIDE_DX, SIDE_Y, SIDE_R = 37, Y + 36, 8
    local FUEL_SEGMENTS, FUEL_FROM, FUEL_TO = 6, 228, 132 -- clockwise from straight up: empty on the left
    local MINT = tocolor(150, 208, 190, 255)
    local SEGMENT_OFF = tocolor(18, 30, 22, 255)

    -- the pod's housing and the two lamp ears on their bracket
    local function drawPod()
        L.rect(CX - SIDE_DX, SIDE_Y - 3, SIDE_DX * 2, 6, P.HOOD_RIM)
        for _, dx in ipairs({ -SIDE_DX, SIDE_DX }) do
            L.disc(CX + dx, SIDE_Y, SIDE_R + 1, P.HOOD_RIM)
            L.disc(CX + dx, SIDE_Y, SIDE_R, P.HOOD)
        end
        L.disc(CX, CY, R + 4.4, P.HOOD_RIM)
        L.disc(CX, CY, R + 3.4, P.HOOD)
    end

    local function drawSpeedo(f)
        local top = f.speedTop
        local col = ink(f.glow)
        L.bezel(CX, CY, R, nil, MINT)
        L.scale(CX, CY, R, SWEEP, top, logic.speedStep(top), 2, col, 0.5)
        L.text("km/h", CX, CY - 7, col, 0.42, 2)
        L.needleAt(CX, CY, SWEEP, math.min(f.shown.speed, top) / top, R - 2, 3.5, 1.1, f.powered)
        L.hub(CX, CY, 2.4)
    end

    -- the fuel level: segments lighting from the left, the last one blinking on a low tank
    local function drawFuel(f)
        local share = f.shown.fuel
        local lit = math.ceil(share * FUEL_SEGMENTS - 0.001)
        local low = share <= logic.FUEL_LOW
        local rgb = low and logic.RED or P.LCD_INK
        L.segments(CX, CY, R - 3.4, FUEL_FROM, FUEL_TO, FUEL_SEGMENTS, function(i)
            local on = f.powered and i <= lit and not (low and i == lit and not logic.lit("slow", f.now))
            return on and rgba(rgb, 255 * f.glow) or SEGMENT_OFF
        end, 2.6)
        local ex, ey = L.at(CX, CY, FUEL_FROM + 9, R - 3.4)
        L.text("E", ex, ey, ink(f.glow, logic.RED), 0.4, 2)
        local fx, fy = L.at(CX, CY, FUEL_TO - 9, R - 3.4)
        L.text("F", fx, fy, ink(f.glow), 0.4, 2)
    end

    local function draw(f)
        drawPod()
        drawSpeedo(f)
        drawFuel(f)
        L.telltales(f, { "fuel" }, { CX }, CY + 8.6)
        L.telltales(f, { "chk", "lgt" }, { CX - SIDE_DX, CX + SIDE_DX }, SIDE_Y)
        L.ignition(f, X - 20, Y + H - 17.5)
    end

    return { top = BOTTOM - H * K, draw = draw }
end
