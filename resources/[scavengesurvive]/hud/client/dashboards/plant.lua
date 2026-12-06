-- The plant machine's dashboard (a vehicle type with dash = "plant": a tractor, a forklift, a mower, a kart): a
-- small bare steel plate under a strip of hazard tape. One dial, the tachometer, with the speed in digits on its
-- face; the fuel level in a sight tube beside it; four tell-tales (check engine, fuel, lights, handbrake). No
-- voltmeter and no door lamp: most of these have neither a battery bay nor a door.
return function(kit)
    local logic, P, ink, rgba = kit.logic, kit.P, kit.ink, kit.rgba

    local K, BOTTOM = 1.45, 474
    local X, Y, W, H = 260, 426, 120, 48
    -- the radio face right of the cluster, the whole shifted to stay centred (kit.radioFit)
    local FIT = kit.radioFit(X - 20, X + W + 1, K)
    local L = kit.layout(FIT.K, BOTTOM, Y + H, FIT.shift)
    local DIAL_CX, DIAL_CY, DIAL_R, SWEEP = X + 30, Y + 27, 18.5, 120
    local TUBE_X, TUBE_Y, TUBE_W, TUBE_H = X + 62, Y + 12, 8, 28
    local LAMP_X = { X + 89, X + 106 }
    local LAMP_Y = { Y + 18, Y + 36 }
    local LAMPS = { { "chk", "fuel" }, { "lgt", "hbk" } }
    local STEEL, STEEL_RIM = tocolor(52, 56, 60, 250), tocolor(104, 110, 116, 250)
    local TAPE_YELLOW, TAPE_BLACK = tocolor(236, 190, 20, 255), tocolor(16, 16, 16, 255)
    local TACHO_TOP = 40 -- hundreds of revs

    -- the hazard tape along the plate's top edge, between the screws
    local function drawTape()
        local x, w, n = X + 7, W - 14, 14
        for i = 0, n - 1 do
            L.rect(x + i * w / n, Y + 1.6, w / n + 0.05, 3, i % 2 == 0 and TAPE_YELLOW or TAPE_BLACK)
        end
    end

    local function drawTacho(f)
        local cx, cy, r = DIAL_CX, DIAL_CY, DIAL_R
        local col = ink(f.glow)
        L.bezel(cx, cy, r)
        L.text("RPM x100", cx, cy - 5.6, col, 0.36, 2)
        L.rect(cx - 6, cy + 5.2, 12, 5.4, P.LCD_BACK)
        if f.powered then
            L.text(string.format("%d", math.floor(f.kmh + 0.5)), cx, cy + 8, rgba(P.LCD_INK, 255 * f.glow), 0.52)
        end
        L.text("km/h", cx, cy + 13.4, col, 0.32, 2)
        L.revs(cx, cy, r, SWEEP, TACHO_TOP, 10, f, col, ink(f.glow, logic.RED), 0.46)
    end

    -- the fuel sight tube: the level rising in a window, marked at each quarter, red when it runs low
    local function drawFuel(f)
        local col = ink(f.glow)
        local share = f.shown.fuel
        L.rect(TUBE_X - 1, TUBE_Y - 1, TUBE_W + 2, TUBE_H + 2, P.CHROME_DARK)
        L.rect(TUBE_X, TUBE_Y, TUBE_W, TUBE_H, P.LCD_BACK)
        if f.powered and share > 0 then
            local rgb = share <= logic.FUEL_LOW and logic.RED or P.AMBER
            local h = TUBE_H * share
            L.rect(TUBE_X + 1, TUBE_Y + TUBE_H - h, TUBE_W - 2, h, rgba(rgb, 255 * f.glow))
        end
        for i = 0, 4 do
            local y = TUBE_Y + TUBE_H * i / 4
            L.stroke(TUBE_X + TUBE_W + 1, y, TUBE_X + TUBE_W + (i % 2 == 0 and 4 or 2.6), y, col, 0.5)
        end
        L.text("F", TUBE_X + TUBE_W + 7, TUBE_Y + 1, col, 0.42, 2)
        L.text("E", TUBE_X + TUBE_W + 7, TUBE_Y + TUBE_H - 1, ink(f.glow, logic.RED), 0.42, 2)
        L.text("FUEL", TUBE_X + TUBE_W / 2, TUBE_Y - 3.6, col, 0.32, 2)
    end

    local function draw(f)
        L.panel(X, Y, W, H, STEEL, STEEL_RIM)
        drawTape()
        drawTacho(f)
        drawFuel(f)
        for row, keys in ipairs(LAMPS) do
            L.telltales(f, keys, LAMP_X, LAMP_Y[row])
        end
        L.ignition(f, X - 20, Y + H - 17.5)
        L.radio("cb", FIT.x, Y + H - 17.5 - FIT.h / 2, FIT.w, FIT.h, f)
    end

    return { top = BOTTOM - H * FIT.K, draw = draw }
end
