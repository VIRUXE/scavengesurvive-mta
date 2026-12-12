-- luacheck: globals hudPreview
-- luacheck: read globals activeState faceOf utf8 isPlayerHudComponentVisible
-- The radio's own readout: the face of the set in use, drawn on the HUD. Each kind of radio has a face of its
-- own (a rubber walkie-talkie, an army manpack with a drum counter and a meter, a brick satellite phone with its
-- keypad, a boombox with its cones and cassette door, a wooden base station with a slide-rule dial, a dashboard
-- deck for a passenger), in the colours the panel gives that kind (faceOf in client/main.lua). Every face shows the
-- frequency, the station's name or TWO-WAY, the signal and, on battery sets, the charge; a lamp turns red while the
-- player transmits. Shown only while the player's active radio is switched on (activeState, from
-- radioStateChanged), so seeing it says the player is on the air. Left-anchored just above the watch
-- (33..141 x 338..427), clear of the voice list (hud ends it above TOP) and of the right-hand key actions; while
-- the driver's dashboard draws its radio face (exports.hud:radioFaceShown) it stays hidden, so the set shows in
-- one place.
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    if not f then
        return nil
    end
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local chunk = src and loadstring(src, chunkName)
    return chunk and chunk() or nil
end
local canvas = loadFile(":ui/shared/logic/canvas.lua", "=ui/canvas.lua")
local devices = loadFile("shared/logic/devices.lua", "=radio/devices.lua")
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local sw, sh = guiGetScreenSize()
local ctx = { canvas = canvas, c = canvas.new(sw, sh) }
local draw = loadFile(":ui/client/draw.lua", "=ui/draw.lua")(ctx)
local c = ctx.c

-- whether hud's dashboard draws its radio face now (exports.hud:radioFaceShown), asked at most every FACE_MS
local FACE_MS = 250
local faceCache, faceAt = false, -FACE_MS
local function faceShown()
    local now = getTickCount()
    if now - faceAt >= FACE_MS then
        faceAt = now
        local res = getResourceFromName("hud")
        local ok, v = false, false
        if res and getResourceState(res) == "running" then
            ok, v = pcall(function()
                return exports.hud:radioFaceShown()
            end)
        end
        faceCache = ok and v == true
    end
    return faceCache
end

local function shown()
    if isPedDead(localPlayer) or not isPlayerHudComponentVisible("health") then
        return nil -- hud hides the stock components while it is off (dead, the studio, not spawned)
    end
    local st = activeState()
    if not st or not st.on then
        return nil
    end
    if faceShown() then
        return nil -- the dashboard's radio face shows it
    end
    return st
end

-- canvas units, left-anchored; TOP is the top of the corner the on-foot readout keeps bottom left (the HUD page's
-- strip is down the right edge, so nothing of the HUD lies there). A face is the set's case
-- (X..X+W, Y..Y+H); what stands on the case (antenna, knobs, a handle) is drawn between TOP and Y.
local TOP = 272
local X, Y, W, H = 35, 286, 104, 48
local LOW_BATTERY = 20 -- percent: the battery turns red
local MAX_CHARS = 13 -- a station's name is cut to stay on the display

local BLACK = tocolor(0, 0, 0, 255)
local RED = tocolor(232, 60, 50, 255)
local LAMP_OFF = tocolor(70, 14, 14, 255)
local GREEN = tocolor(70, 220, 90, 255)
local CREAM = { 232, 222, 190 }
local STEEL = { 150, 152, 158 }

local function rgba(t, a, k)
    k = k or 1
    return tocolor(math.min(255, t[1] * k), math.min(255, t[2] * k), math.min(255, t[3] * k), a or 255)
end

local function px(x)
    return canvas.x(c, x, "left")
end

local function py(y)
    return canvas.y(c, y)
end

local function len(n)
    return canvas.len(c, n)
end

local function box(x, y, w, h, colour)
    draw.box(x, y, w, h, colour, "left")
end

local function disc(x, y, r, colour)
    dxDrawCircle(px(x), py(y), len(r), 0, 360, colour, colour, 24)
end

local function line(x1, y1, x2, y2, colour, width)
    dxDrawLine(px(x1), py(y1), px(x2), py(y2), colour, math.max(1, len(width or 0.8)))
end

local function text(t, x, y, lx, ly, colour, font)
    draw.text({
        text = t,
        x = x,
        y = y,
        font = font or 1,
        lx = lx,
        ly = ly,
        colour = colour,
        align = "left",
        anchor = "left",
    })
end

-- a case: a black edge, the body, a lighter bevel along the top and a darker one along the bottom
local function case(body, x, y, w, h)
    x, y, w, h = x or X, y or Y, w or W, h or H
    box(x - 1, y - 1, w + 2, h + 2, BLACK)
    box(x, y, w, h, rgba(body))
    box(x, y, w, 1.5, rgba(body, 255, 1.7))
    box(x, y + h - 1.5, w, 1.5, rgba(body, 255, 0.55))
end

-- a round knob with its pointer; turn is 0..1 across 270 degrees
local function knob(x, y, r, body, turn)
    disc(x, y, r + 0.9, BLACK)
    disc(x, y, r, rgba(body, 255, 0.75))
    disc(x, y, r * 0.72, rgba(body))
    local a = math.rad(-225 + 270 * math.max(0, math.min(1, turn or 0.5)))
    line(x, y, x + math.cos(a) * r * 0.95, y + math.sin(a) * r * 0.95, tocolor(245, 245, 245, 255), 0.9)
end

local function screw(x, y)
    disc(x, y, 1.3, tocolor(20, 20, 20, 255))
    disc(x, y, 0.9, tocolor(150, 150, 150, 255))
    line(x - 0.7, y - 0.5, x + 0.7, y + 0.5, tocolor(40, 40, 40, 255), 0.4)
end

-- a recessed display: the bezel, then the glass
local function glass(x, y, w, h, colour, bezel)
    box(x - 1, y - 1, w + 2, h + 2, bezel or BLACK)
    box(x, y, w, h, colour)
    box(x, y, w, 0.8, tocolor(0, 0, 0, 70))
end

-- five rising signal bars, lit as far as the signal goes; bottom-left at x, y
local function bars(x, y, q, ink, dim)
    local lit = math.floor((q or 0) * 5 + 0.5)
    for i = 1, 5 do
        local bh = 1.5 + i * 2
        box(x + (i - 1) * 4.2, y - bh, 3, bh, i <= lit and ink or dim)
    end
end

-- a battery outline filled to its charge, red when low
local function battery(x, y, pct, ink, back)
    if not pct then
        return
    end
    pct = math.max(0, math.min(100, pct))
    box(x, y, 17, 7, ink)
    box(x + 17, y + 2, 1.8, 3, ink)
    box(x + 1, y + 1, 15, 5, back)
    box(x + 1.8, y + 1.8, 13.4 * pct / 100, 3.4, pct <= LOW_BATTERY and RED or ink)
end

-- a moving-coil meter: a cream face, an arc of ticks and a needle swung by frac
local function meter(x, y, w, h, frac)
    glass(x, y, w, h, rgba(CREAM))
    local cx, cy, r = x + w / 2, y + h + 2, h * 0.95
    for i = 0, 4 do
        local a = math.rad(-140 + i * 25)
        local r0 = r * 0.82
        line(cx + math.cos(a) * r0, cy + math.sin(a) * r0, cx + math.cos(a) * r, cy + math.sin(a) * r, BLACK, 0.5)
    end
    box(x + w - 7, y + 1.5, 5, 1.6, RED)
    local a = math.rad(-140 + 100 * math.max(0, math.min(1, frac or 0)))
    line(
        cx + math.cos(a) * 3,
        cy + math.sin(a) * 3,
        cx + math.cos(a) * r,
        cy + math.sin(a) * r,
        tocolor(170, 20, 20, 255),
        0.7
    )
end

-- the FM band as a slide-rule dial: ticks, a figure every 4 MHz and the red needle on the frequency
local function slideRule(x, y, w, h, freq, ink)
    local span = devices.FREQ_MAX - devices.FREQ_MIN
    local f = 88
    while f <= devices.FREQ_MAX do
        local tx = x + 3 + (f - devices.FREQ_MIN) / span * (w - 6)
        local major = f % 4 == 0
        box(tx, y + h - (major and 5 or 3), 0.6, major and 5 or 3, ink)
        if major and h >= 10 then
            text(tostring(f), tx - 3, y + 0.5, 0.11, 0.5, ink)
        end
        f = f + 1
    end
    local nx = x + 3 + (freq - devices.FREQ_MIN) / span * (w - 6)
    box(nx - 0.5, y, 1.2, h, RED)
end

-- a speaker cone
local function cone(x, y, r)
    disc(x, y, r + 1.2, BLACK)
    disc(x, y, r, tocolor(96, 98, 104, 255))
    disc(x, y, r * 0.86, tocolor(26, 26, 28, 255))
    disc(x, y, r * 0.58, tocolor(44, 44, 48, 255))
    disc(x, y, r * 0.26, tocolor(16, 16, 18, 255))
end

local function lamp(x, y, on, colour)
    disc(x, y, 2.2, BLACK)
    disc(x, y, 1.6, on and (colour or RED) or LAMP_OFF)
end

-- what a face shows: f.freq "99.10", f.line (the station's name, TWO-WAY or STATIC), f.q, f.battery, f.tx
local FACE = {}

-- a rubber walkie-talkie: the stub antenna and two knobs on top, the talk bar on its side, speaker slots, a
-- green display and a row of keys
function FACE.handheld(f, p)
    box(X + 5, TOP + 1, 5, Y - TOP, BLACK)
    box(X + 6, TOP + 2, 3, Y - TOP - 1, tocolor(46, 46, 46, 255))
    for i = 0, 1 do
        box(X + 15 + i * 9, Y - 5, 6, 5, BLACK)
        box(X + 16 + i * 9, Y - 4, 4, 4, rgba(p.trim))
    end
    box(X + W - 18, Y - 3, 7, 3, BLACK)
    box(X + W - 17, Y - 2, 5, 2, tocolor(236, 120, 20, 255))
    box(X - 3, Y + 9, 3, 18, BLACK)
    box(X - 2, Y + 10, 2, 16, tocolor(60, 60, 60, 255))
    box(X - 2, Y + 16, 2, 3, tocolor(236, 120, 20, 255))
    case(p.body)
    lamp(X + W - 5, Y + 4.5, f.tx)
    for i = 0, 5 do
        box(X + 4, Y + 8 + i * 4.2, 13, 1.6, BLACK)
    end
    local ink, dim = rgba(p.ink), rgba(p.ink, 60)
    glass(X + 21, Y + 8, 77, 26, rgba(p.glass), rgba(p.trim))
    text(f.freq, X + 24, Y + 9, 0.3, 1.5, ink, 2)
    text(f.line, X + 24, Y + 25, 0.19, 0.9, ink)
    bars(X + 76, Y + 21, f.q, ink, dim)
    battery(X + 77, Y + 25, f.battery, ink, rgba(p.glass))
    for i = 0, 4 do
        box(X + 21 + i * 15.6, Y + 38, 14.6, 6, BLACK)
        box(X + 22 + i * 15.6, Y + 39, 12.6, 4, rgba(p.trim, 255, 0.8))
    end
end

-- an army manpack set: a whip antenna, an olive case with bolts, a channel knob, the frequency on a drum
-- counter, a signal meter and a battery lamp
function FACE.field(f, p)
    box(X + 8, TOP, 2.4, Y - TOP, BLACK)
    box(X + 5, Y - 4, 8, 4, BLACK)
    box(X + 6, Y - 3, 6, 3, rgba(p.trim, 255, 0.7))
    box(X + W - 26, Y - 3, 16, 3, BLACK)
    case(p.body)
    for _, s in ipairs({ { 3.5, 3.5 }, { W - 3.5, 3.5 }, { 3.5, H - 3.5 }, { W - 3.5, H - 3.5 } }) do
        screw(X + s[1], Y + s[2])
    end
    knob(
        X + 15,
        Y + 17,
        7.5,
        { 40, 44, 34 },
        (tonumber(f.freq) - devices.FREQ_MIN) / (devices.FREQ_MAX - devices.FREQ_MIN)
    )
    text("CHAN", X + 9, Y + 27, 0.12, 0.55, rgba(CREAM))
    box(X + 9, Y + 35, 4, 8, BLACK)
    box(X + 10, Y + 35, 2, 4, tocolor(190, 190, 190, 255))
    text("PWR", X + 15, Y + 37, 0.12, 0.55, rgba(CREAM))
    -- the drum counter: one black cell a figure
    local digits = f.freq
    local cx = X + 30
    box(cx - 1, Y + 6, #digits * 8.2 + 2, 16, BLACK)
    for i = 1, #digits do
        local ch = digits:sub(i, i)
        if ch ~= "." then
            box(cx + (i - 1) * 8.2 + 0.5, Y + 7, 7.2, 14, tocolor(24, 24, 22, 255))
        end
        text(ch, cx + (i - 1) * 8.2 + 1.6, Y + 8.5, 0.24, 1.15, rgba(CREAM), 2)
    end
    text("MHZ", cx, Y + 23, 0.11, 0.5, rgba(CREAM))
    text(f.line, cx, Y + 31, 0.17, 0.85, rgba(CREAM))
    meter(X + 75, Y + 6, 24, 15, f.q)
    text("SIG", X + 82, Y + 23, 0.11, 0.5, rgba(CREAM))
    lamp(X + 79, Y + 36, f.battery ~= nil, (f.battery or 100) <= LOW_BATTERY and RED or GREEN)
    text("BATT", X + 83, Y + 33.5, 0.11, 0.5, rgba(CREAM))
    lamp(X + 79, Y + 43, f.tx)
    text("XMIT", X + 83, Y + 40.5, 0.11, 0.5, rgba(CREAM))
end

-- a brick satellite phone: the fat antenna folded up at its side, an amber display and the keypad
function FACE.satphone(f, p)
    box(X + W - 13, TOP, 9, Y - TOP, BLACK)
    box(X + W - 12, TOP + 1, 7, Y - TOP - 1, tocolor(52, 52, 56, 255))
    box(X + W - 12, TOP + 5, 7, 1, BLACK)
    case(p.body)
    for i = 0, 3 do
        box(X + 22 + i * 5, Y + 3, 3, 1.4, BLACK)
    end
    lamp(X + 7, Y + 4.5, f.tx)
    local ink, dim = rgba(p.ink), rgba(p.ink, 70)
    glass(X + 5, Y + 9, 60, 32, rgba(p.glass), rgba(p.trim))
    text(f.freq, X + 8, Y + 10, 0.27, 1.4, ink, 2)
    text(f.line, X + 8, Y + 25, 0.17, 0.85, ink)
    text("SAT", X + 8, Y + 34, 0.11, 0.5, ink)
    bars(X + 43, Y + 40, f.q, ink, dim)
    battery(X + 21, Y + 33, f.battery, ink, rgba(p.glass))
    for row = 0, 3 do
        for col = 0, 2 do
            local kx, ky = X + 70 + col * 10.4, Y + 9 + row * 8.4
            box(kx, ky, 9.2, 7, BLACK)
            box(kx + 0.8, ky + 0.8, 7.6, 5.4, rgba(p.trim, 255, row == 3 and col ~= 1 and 0.6 or 1))
        end
    end
end

-- a boombox: the carrying handle, two speaker cones, a tuning dial, a small display and the cassette door
function FACE.boombox(f, p)
    box(X + 22, TOP + 4, W - 44, 3, BLACK)
    box(X + 22, TOP + 4, 3, Y - TOP - 4, BLACK)
    box(X + W - 25, TOP + 4, 3, Y - TOP - 4, BLACK)
    box(X + 23, TOP + 5, W - 46, 1, rgba(STEEL))
    case(p.body)
    cone(X + 15, Y + 25, 12)
    cone(X + W - 15, Y + 25, 12)
    lamp(X + 6, Y + 5, true, GREEN)
    local ink, dim = rgba(p.ink), rgba(p.ink, 70)
    glass(X + 30, Y + 4, 44, 8, rgba(CREAM))
    slideRule(X + 30, Y + 4, 44, 8, tonumber(f.freq), BLACK)
    glass(X + 30, Y + 15, 44, 13, rgba(p.glass), rgba(p.trim))
    text(f.freq, X + 32, Y + 17, 0.16, 0.85, ink, 2)
    bars(X + 53, Y + 26.5, f.q, ink, dim)
    text(f.line, X + 30, Y + 29.5, 0.14, 0.7, BLACK)
    -- the cassette door and its two reels
    box(X + 30, Y + 37, 44, 9, BLACK)
    box(X + 31, Y + 38, 42, 7, tocolor(52, 54, 60, 255))
    disc(X + 42, Y + 41.5, 2.4, rgba(CREAM))
    disc(X + 62, Y + 41.5, 2.4, rgba(CREAM))
    if f.battery and f.battery <= LOW_BATTERY then
        lamp(X + W - 6, Y + 5, true, RED)
    end
end

-- a base station in a wooden case: a lit slide-rule dial, a signal meter, two knobs and lamps
function FACE.set(f, p)
    box(X + 4, TOP + 2, 2.4, Y - TOP - 2, BLACK)
    case(p.body)
    box(X + 3, Y + 3, W - 6, H - 6, BLACK)
    box(X + 4, Y + 4, W - 8, H - 8, tocolor(58, 56, 52, 255))
    local ink = rgba(p.ink)
    glass(X + 8, Y + 7, 60, 14, rgba(p.glass), rgba(p.trim))
    slideRule(X + 8, Y + 7, 60, 14, tonumber(f.freq), ink)
    meter(X + 73, Y + 7, 23, 14, f.q)
    knob(X + 15, Y + 33, 6, { 30, 28, 26 }, 0.7)
    knob(
        X + 89,
        Y + 33,
        6,
        { 30, 28, 26 },
        (tonumber(f.freq) - devices.FREQ_MIN) / (devices.FREQ_MAX - devices.FREQ_MIN)
    )
    text(f.freq .. " MHZ", X + 26, Y + 24, 0.2, 1.0, rgba(CREAM), 2)
    text(f.line, X + 26, Y + 34, 0.16, 0.8, rgba(p.trim))
    lamp(X + 77, Y + 27, true, tocolor(240, 180, 40, 255))
    lamp(X + 77, Y + 39, f.tx)
end

-- a set in a dashboard (what a passenger sees): two knobs, the display or the dial between them, preset keys
function FACE.deck(f, p)
    case(p.body, X, Y + 8, W, H - 8)
    local y = Y + 8
    box(X + 2, y + 2, W - 4, H - 12, rgba(p.trim, 255, 0.35))
    knob(X + 12, y + 14, 6.5, { 34, 34, 36 }, 0.6)
    knob(
        X + W - 12,
        y + 14,
        6.5,
        { 34, 34, 36 },
        (tonumber(f.freq) - devices.FREQ_MIN) / (devices.FREQ_MAX - devices.FREQ_MIN)
    )
    local ink, dim = rgba(p.ink), rgba(p.ink, 70)
    glass(X + 23, y + 4, 58, 20, rgba(p.glass), rgba(p.trim))
    if p.dial then
        slideRule(X + 23, y + 4, 58, 11, tonumber(f.freq), ink)
        text(f.line, X + 25, y + 15.5, 0.15, 0.75, ink)
    else
        text(f.freq, X + 25, y + 5, 0.22, 1.1, ink, 2)
        bars(X + 58, y + 14, f.q, ink, dim)
        text(f.line, X + 25, y + 16, 0.15, 0.75, ink)
    end
    for i = 0, 4 do
        box(X + 23 + i * 11.8, y + 28, 10.6, 7, BLACK)
        box(X + 24 + i * 11.8, y + 29, 8.6, 5, rgba(p.trim, 255, 0.9))
    end
    lamp(X + 12, y + 31, f.tx)
end

local FACE_OF = { handheld = "handheld", field = "field", satphone = "satphone", boombox = "boombox", set = "set" }

local previewKind = nil -- hudPreview: a device kind shown with made-up readings, for looking at the faces

-- export (dev): show the readout of a device kind with made-up readings; false ends it
function hudPreview(kind)
    previewKind = type(kind) == "string" and devices.KINDS[kind] and kind or nil
    return true
end

addEventHandler("onClientRender", root, function()
    local st = shown()
    if previewKind then
        st = { kind = previewKind, on = true, freq = 99.1, quality = 0.8, battery = 62, transmitting = false }
    end
    if not st then
        return
    end
    local k = devices.KINDS[st.kind] or {}
    local label = st.station or (k.tx and lang.text(devices.TEXT.TWO_WAY)) or lang.text(devices.TEXT.STATIC)
    if utf8.len(label) > MAX_CHARS then
        label = utf8.sub(label, 1, MAX_CHARS - 1) .. "."
    end
    FACE[FACE_OF[st.kind] or "deck"]({
        freq = string.format("%.2f", st.freq),
        line = label,
        q = st.quality or 0,
        battery = st.battery,
        tx = st.transmitting == true,
    }, faceOf(st.kind))
end)
