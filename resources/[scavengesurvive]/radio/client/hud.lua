-- luacheck: read globals activeState faceOf utf8 isPlayerHudComponentVisible
-- The radio's own readout: a small radio set drawn on the HUD in the colours of the device in use (faceOf in
-- client/main.lua, the same faces the panel has): the case with its antenna, knobs and speaker slots, and a lit
-- display with the frequency, the station's name or TWO-WAY, the signal bars and the battery. A lamp on the case
-- turns red while the player transmits. Shown only while the player's active radio is switched on (activeState,
-- from radioStateChanged), so seeing it says the player is on the air. Left-anchored just above the watch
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

-- canvas units, left-anchored; TOP is hud/shared/logic/voice.lua RADIO_READOUT_TOP
local TOP = 286
local SET = { x = 35, y = TOP + 9, w = 104, h = 39 } -- the case; the antenna and the knobs stand on it
local LCD = { x = SET.x + 21, y = SET.y + 6, w = 79, h = 28 }
local LOW = tocolor(232, 84, 84, 255)
local BLACK = tocolor(0, 0, 0, 255)
local TX_ON = tocolor(255, 40, 40, 255)
local TX_OFF = tocolor(70, 14, 14, 255)
local LOW_BATTERY = 20 -- percent: the battery turns red
local MAX_CHARS = 13 -- a station's name is cut to stay on the display

local function rgba(t, a, k)
    k = k or 1
    return tocolor(math.min(255, t[1] * k), math.min(255, t[2] * k), math.min(255, t[3] * k), a or 255)
end

local function box(x, y, w, h, colour)
    draw.box(x, y, w, h, colour, "left")
end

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

addEventHandler("onClientRender", root, function()
    local st = shown()
    if not st then
        return
    end
    local face = faceOf(st.kind)
    local k = devices.KINDS[st.kind] or {}
    local x, y, w, h = SET.x, SET.y, SET.w, SET.h
    local trim, case = rgba(face.trim), rgba(face.body)
    -- the antenna (a set that transmits has one) and the two knobs, standing on the case
    if k.tx then
        box(x + 5.5, TOP - 1, 4, y - TOP + 1, BLACK)
        box(x + 6.5, TOP, 2, y - TOP, rgba(face.trim, 255, 0.55))
    end
    for i = 0, 1 do
        box(x + 15 + i * 9, y - 4, 6, 4, BLACK)
        box(x + 16 + i * 9, y - 3, 4, 3, trim)
    end
    -- the case: a black edge, the body, a lighter top strip with the transmit lamp
    box(x - 1, y - 1, w + 2, h + 2, BLACK)
    box(x, y, w, h, case)
    box(x, y, w, 3.5, rgba(face.body, 255, 1.6))
    box(x + w - 9, y + 0.5, 6, 2.5, st.transmitting and TX_ON or TX_OFF)
    -- the speaker's slots
    for i = 0, 5 do
        box(x + 4, LCD.y + 2 + i * 4.3, 13, 1.6, BLACK)
    end
    -- the display, lit
    box(LCD.x - 1, LCD.y - 1, LCD.w + 2, LCD.h + 2, trim)
    box(LCD.x, LCD.y, LCD.w, LCD.h, rgba(face.glass))
    local ink, dim = rgba(face.ink), rgba(face.ink, 60)
    draw.text({
        text = string.format("%.2f", st.freq),
        x = LCD.x + 3,
        y = LCD.y + 1,
        font = 2,
        lx = 0.3,
        ly = 1.55,
        colour = ink,
        align = "left",
        anchor = "left",
    })
    local line = st.station or (k.tx and lang.text(devices.TEXT.TWO_WAY)) or lang.text(devices.TEXT.STATIC)
    if utf8.len(line) > MAX_CHARS then
        line = utf8.sub(line, 1, MAX_CHARS - 1) .. "."
    end
    draw.text({
        text = line,
        x = LCD.x + 3,
        y = LCD.y + 18,
        font = 1,
        lx = 0.19,
        ly = 0.95,
        colour = ink,
        align = "left",
        anchor = "left",
    })
    -- five rising signal bars, lit as far as the signal goes
    local lit = math.floor((st.quality or 0) * 5 + 0.5)
    local bx = LCD.x + LCD.w - 24
    for i = 1, 5 do
        local bh = 1.5 + i * 2
        box(bx + (i - 1) * 4.4, LCD.y + 14 - bh, 3, bh, i <= lit and ink or dim)
    end
    -- the battery: an outline filled to its charge, red when low
    if st.battery then
        local ax, ay = LCD.x + LCD.w - 22, LCD.y + 18
        box(ax, ay, 17, 7, ink)
        box(ax + 17, ay + 2, 1.8, 3, ink)
        box(ax + 1, ay + 1, 15, 5, rgba(face.glass))
        local pct = math.max(0, math.min(100, st.battery))
        box(ax + 1.8, ay + 1.8, 13.4 * pct / 100, 3.4, pct <= LOW_BATTERY and LOW or ink)
    end
end)
