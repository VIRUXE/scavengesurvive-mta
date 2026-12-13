-- luacheck: globals panelOpen interactionActions activeState faceOf
-- luacheck: read globals isElementAttached
-- The radio on the client: the settings panel of a device (moved here from chat/client/main.lua, which drew
-- upstream's core/ui/radio.pwn panel), the R key, the menu entry of a placed radio and the state the HUD readout
-- (client/hud.lua) and the dashboard's radio face draw.
--
-- The panel shows what the server sends (radioDevicesSent: every radio that is the player's, by the server's own
-- rule) and never its own guess: every press is a radioSettingChanged or radioBatteryMoved, and the answer redraws
-- it. Several radios are tabs along its top, left and right switch them, the choice is kept for the session. Each
-- kind has a face of its own (colours, an LCD or a dial) on one layout: power, frequency (knob 0.5, fine 0.01, click
-- the display to type it, the mouse wheel over it fine-tunes), three memories (hold to store, press to recall), seek
-- to the next station on air, volume, speaker or earpiece, two-way or broadcast on the Radio Set, the battery with
-- install and take out, and the signal. Drawn on the ui resource's 640x480 canvas, centred.
local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()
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
local signal = loadFile("shared/logic/signal.lua", "=radio/signal.lua")
local stations = loadFile("shared/logic/stations.lua", "=radio/stations.lua")
local stationList = loadFile("data/stations.lua", "=radio/data/stations.lua") or {}
local mastList = loadFile("data/masts.lua", "=radio/data/masts.lua") or {}
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local sw, sh = guiGetScreenSize()
local ctx = { canvas = canvas, c = canvas.new(sw, sh) }
local draw = loadFile(":ui/client/draw.lua", "=ui/draw.lua")(ctx)
local c = ctx.c
local L = lang.text

local RADIO_HOLD_MS = 600 -- R held this long with a reloadable gun in hand opens the radio (a tap reloads)
local MEM_HOLD_MS = 600 -- a memory button held this long stores the frequency
local REFRESH_MS = 3000 -- the open panel asks for the radios again this often (battery, signal, power)
local LINE_LIGHT_MS = 1500 -- the transmit light after a line sent on the radio
local DIALOG = "radio:freq"

-- lang:begin
local T = {
    USE = "radio.menu.useRadio",
    POWER = "radio.control.power",
    CLOSE = "common.help.close",
    VOLUME = "radio.control.volume",
    SPEAKER = "radio.mode.speaker",
    EARPIECE = "radio.mode.earpiece",
    TWO_WAY = "radio.mode.twoWay",
    BROADCAST = "radio.mode.broadcast",
    BATTERY = "common.inventory.batteryLevel",
    NO_BATTERY = "radio.power.noBattery",
    INSTALL = "radio.power.install",
    EJECT = "radio.power.eject",
    SUPPLY = "radio.power.mainsOrGenerator",
    VEHICLE = "radio.power.vehicle",
    MEM_HINT = "radio.hint.memory",
    TABS_HINT = "radio.hint.tabs",
    LISTEN_ONLY = "radio.hint.listenOnly",
    OFF = "radio.status.off",
    FREQUENCY = "radio.tune.frequency",
    ASK = "radio.tune.askFrequency",
    ACCEPT = "common.prompt.accept",
    CANCEL = "common.action.cancel",
}
-- lang:end

-- the faces: body and trim of the case, the display's glass and its ink, an LCD or a dial with a needle
local FACES = {
    handheld = { body = { 30, 32, 30 }, trim = { 84, 88, 84 }, glass = { 128, 156, 96 }, ink = { 22, 32, 16 } },
    satphone = { body = { 42, 42, 46 }, trim = { 96, 96, 104 }, glass = { 214, 150, 46 }, ink = { 44, 22, 0 } },
    field = { body = { 74, 82, 50 }, trim = { 122, 132, 82 }, glass = { 116, 146, 84 }, ink = { 16, 26, 10 } },
    boombox = { body = { 150, 152, 158 }, trim = { 205, 207, 212 }, glass = { 34, 60, 104 }, ink = { 140, 220, 255 } },
    set = {
        body = { 92, 60, 36 },
        trim = { 160, 118, 64 },
        glass = { 226, 196, 124 },
        ink = { 60, 30, 10 },
        dial = true,
    },
    car_classic = {
        body = { 58, 48, 40 },
        trim = { 204, 194, 164 },
        glass = { 236, 222, 182 },
        ink = { 52, 30, 20 },
        dial = true,
    },
    car_standard = { body = { 26, 26, 30 }, trim = { 84, 84, 92 }, glass = { 10, 30, 40 }, ink = { 80, 220, 255 } },
    car_sports = { body = { 18, 18, 20 }, trim = { 96, 28, 28 }, glass = { 22, 6, 6 }, ink = { 255, 64, 40 } },
    cb = { body = { 46, 49, 52 }, trim = { 104, 108, 112 }, glass = { 32, 10, 8 }, ink = { 255, 96, 40 } },
    marine = { body = { 224, 228, 232 }, trim = { 32, 52, 92 }, glass = { 150, 172, 122 }, ink = { 20, 32, 20 } },
    air = { body = { 52, 54, 50 }, trim = { 114, 116, 104 }, glass = { 22, 18, 6 }, ink = { 255, 184, 40 } },
    dispatch = { body = { 24, 30, 46 }, trim = { 74, 94, 134 }, glass = { 10, 30, 14 }, ink = { 90, 255, 120 } },
}

-- the face of a device kind, for the HUD readout (client/hud.lua)
function faceOf(kind)
    return FACES[kind] or FACES.handheld
end

-- the panel in canvas units, x measured from the canvas middle (320)
local PANEL = { x = 200, y = 112, w = 240, h = 208 }
local TABS = { y = 96, h = 14 }
local DISPLAY = { x = 208, y = 130, w = 224, h = 46 }

local WHITE = tocolor(255, 255, 255, 255)
local GREY = tocolor(150, 150, 150, 255)
local RED = tocolor(232, 84, 84, 255)
local GREEN = tocolor(80, 230, 90, 255)
local AMBER = tocolor(240, 180, 40, 255)
local SHADOW = tocolor(0, 0, 0, 120)
local BUTTON = tocolor(24, 24, 24, 235)
local HOVER = tocolor(255, 255, 255, 0x40)

local list = {} -- radioDevicesSent: { { ref, kind, data, working, code, vehicle, tune } }
local current = nil -- radioStateChanged: the active radio { ref, kind, on, freq, battery, quality }, false: none
local clock = { offset = nil, onAir = {} } -- the server's clock (seconds) minus getTickCount() / 1000, stations on air
local panel = { open = false, ref = nil, wanted = nil, widgets = {}, typing = false, memHold = nil }
local lastRef = nil -- the radio chosen last in the panel, this session
local talk = { voice = false, lineUntil = 0 }

local function rgba(t, a)
    return tocolor(t[1], t[2], t[3], a or 255)
end

local function running(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function onAir(station)
    return station.site == nil or clock.onAir[station.id] == true or clock.onAir[tostring(station.id)] == true
end

-- the station a device of this kind plays on freq, if one is there and on air
local function stationFor(kind, freq)
    local k = devices.KINDS[kind]
    if not k or not k.stations or not freq then
        return nil
    end
    local s = stations.at(stationList, freq)
    return s and onAir(s) and s or nil
end

-- the masts with whether their site is lit (power's own client view), built again at most every MASTS_MS
local MASTS_MS = 500
local mastsCache, mastsAt = nil, 0
local function litMasts()
    local now = getTickCount()
    if mastsCache and now - mastsAt < MASTS_MS then
        return mastsCache
    end
    local lit = running("power") and exports.power:litSites() or {}
    lit = type(lit) == "table" and lit or {}
    local masts = {}
    for i, m in ipairs(mastList) do
        masts[i] = { x = m.x, y = m.y, z = m.z, reach = m.reach, lit = lit[m.site] == true }
    end
    mastsCache, mastsAt = masts, now
    return masts
end

-- how well a station reaches a point, its powered masts helping (the same rule as the server's)
local function stationQuality(s, x, y, z)
    local masts = litMasts()
    local origin = { x = s.x, y = s.y, z = s.z, reach = s.reach }
    return signal.received({ x = x, y = y, z = z }, signal.sources(origin, masts))
end

-- tune == false: this radio's frequency changes only while it is in the hand (the server decided)
local function tuningLocked(e)
    return e ~= nil and e.tune == false
end

local function entryByRef(ref)
    for _, e in ipairs(list) do
        if e.ref == ref then
            return e
        end
    end
    return nil
end

local function dataOf(e)
    return devices.data(e and e.data)
end

-- the radio the panel opens on: the one asked for, else the one chosen last, else devices.active's
local function pick(wanted)
    if wanted and entryByRef(wanted) then
        return wanted
    end
    -- the talk radio (the server's pick: the first one switched on) is the one R opens
    if type(current) == "table" and current.ref and (current.on == true or current.on == 1) then
        if entryByRef(current.ref) then
            return current.ref
        end
    end
    local view = {}
    for i, e in ipairs(list) do
        view[i] = { ref = e.ref, kind = e.kind, on = dataOf(e).on == 1, vehicle = e.vehicle and true or false }
    end
    local a = devices.active(view, lastRef)
    return a and a.ref or nil
end

local function send(key, value)
    if not panel.ref then
        return
    end
    lastRef = panel.ref
    triggerServerEvent("radioSettingChanged", localPlayer, panel.ref, key, value)
end

local function requestDevices(open)
    triggerServerEvent("radioDevicesRequested", localPlayer, open == true)
end

local refreshTimer = nil

local function close()
    if not panel.open then
        return
    end
    if panel.typing then
        exports.ui:dialogClose()
        panel.typing = false
    end
    panel.open, panel.memHold = false, nil
    if refreshTimer and isTimer(refreshTimer) then
        killTimer(refreshTimer)
    end
    refreshTimer = nil
    showCursor(false)
end

local function open(ref)
    panel.ref = ref
    lastRef = ref
    if panel.open then
        return
    end
    panel.open = true
    showCursor(true)
    refreshTimer = setTimer(function()
        if panel.open then
            requestDevices(false)
        end
    end, REFRESH_MS, 0)
end

-- export: the panel of a device ("item:<id>", "vehicle:<id>"), or of the active radio (nil). The server sends the
-- player's radios back and the panel opens on that one.
function panelOpen(ref)
    panel.wanted = type(ref) == "string" and ref or nil
    requestDevices(true)
end

-- whether the local player is on the air right now: talking on voice, or a line just sent on a frequency
local function transmitting()
    if getTickCount() < talk.lineUntil then
        return true
    end
    return talk.voice
end

-- export: the active radio as the HUD readout and the dashboard draw it, false when the player has none
function activeState()
    if type(current) ~= "table" or not current.ref then
        return false
    end
    local on = current.on == true or current.on == 1
    local freq = tonumber(current.freq) or devices.FREQ_DEFAULT
    local station = on and stationFor(current.kind, freq)
    return {
        ref = current.ref,
        kind = current.kind,
        on = on,
        freq = freq,
        battery = tonumber(current.battery),
        quality = on and math.max(0, math.min(1, tonumber(current.quality) or 0)) or 0,
        station = station and L(station.name) or nil,
        transmitting = on and transmitting(),
    }
end

-- export (hud's interaction chooser): "Use radio" on every placed radio within reach
function interactionActions()
    local out = {}
    if isPedDead(localPlayer) or getPedOccupiedVehicle(localPlayer) or not running("items") then
        return out
    end
    local px, py, pz = getElementPosition(localPlayer)
    local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
    for uname in pairs(devices.ITEM_KIND) do
        local objects = exports.items:worldObjectsOfType(uname)
        for id, obj in pairs(type(objects) == "table" and objects or {}) do
            if
                isElement(obj)
                and getElementInterior(obj) == int
                and getElementDimension(obj) == dim
                and not isElementAttached(obj)
            then
                local x, y, z = getElementPosition(obj)
                if getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= devices.REACH then
                    out[#out + 1] = {
                        id = "radio:" .. tostring(id),
                        label = L(T.USE) .. " · " .. lang.itemName(uname),
                        clientResource = "radio",
                        clientFunction = "panelOpen",
                        target = "item:" .. tostring(id),
                        element = obj,
                        item = true,
                    }
                end
            end
        end
    end
    return out
end

addEventHandler("radioDevicesSent", root, function(devicesList, openIt)
    list = type(devicesList) == "table" and devicesList or {}
    if openIt then
        local ref = pick(panel.wanted)
        panel.wanted = nil
        if ref then
            open(ref)
        end
        return
    end
    if panel.open then
        if #list == 0 then
            return close()
        end
        if not entryByRef(panel.ref) then
            panel.ref = pick(lastRef)
        end
    end
end)

addEventHandler("radioStateChanged", root, function(state)
    current = type(state) == "table" and state or false
end)

addEventHandler("radioClockSent", root, function(now, air)
    now = tonumber(now)
    if now then
        clock.offset = now - getTickCount() / 1000
    end
    clock.onAir = type(air) == "table" and air or {}
end)

-- a refusal: a devices.TEXT key and, for the texts that name one, the frequency (false otherwise)
addEventHandler("radioRefused", root, function(key, value)
    local text = devices.TEXT[key]
    if not text then
        return
    end
    local line = L(text)
    if line:find("%%") then
        exports.ui:toast(lang.format(text, tonumber(value) or 0))
    else
        exports.ui:toast(line)
    end
end)

-- typing the frequency: upstream's input dialog (ShowFrequencyDialog), asked again until it is in the band
local function askFrequency()
    if tuningLocked(entryByRef(panel.ref)) then
        return
    end
    panel.typing = true
    local body = lang.format(T.ASK, devices.FREQ_MIN, devices.FREQ_MAX)
    exports.ui:dialogOpen(DIALOG, "input", L(T.FREQUENCY), body, L(T.ACCEPT), L(T.CANCEL))
end

addEventHandler("uiDialogResponded", root, function(id, accepted, text)
    if id ~= DIALOG then
        return
    end
    local f
    if accepted and panel.open and not tuningLocked(entryByRef(panel.ref)) then
        f = devices.parseFreq(text)
        if not f then
            return askFrequency()
        end
    end
    -- the Enter, Escape or click that answered the dialog must not reach the panel underneath this frame
    setTimer(function()
        panel.typing = false
    end, 50, 1)
    if f then
        send("freq", f)
    end
end)

-- cursor pixels -> canvas units, x measured from the canvas middle as the panel is
local function cursorUnits()
    if not isCursorShowing() then
        return nil
    end
    local px, py = getCursorPosition()
    if not px then
        return nil
    end
    return (px * sw - sw / 2) / c.s + 320, py * sh / c.s
end

local function hit()
    local ux, uy = cursorUnits()
    if not ux then
        return nil
    end
    for _, w in ipairs(panel.widgets) do
        if ux >= w.x and ux <= w.x + w.w and uy >= w.y and uy <= w.y + w.h then
            return w.id, w
        end
    end
    return nil
end

local function box(x, y, w, h, colour)
    draw.box(x, y, w, h, colour, "center")
end

local function frame(x, y, w, h, colour, t)
    t = t or 1
    box(x, y, w, t, colour)
    box(x, y + h - t, w, t, colour)
    box(x, y, t, h, colour)
    box(x + w - t, y, t, h, colour)
end

-- a line of font 1 text, centred in the rectangle unless align says otherwise
local function label(text, x, y, w, h, colour, align, ly)
    ly = ly or 1.0
    local tx = align == "left" and x or align == "right" and x + w or x + w / 2
    draw.text({
        text = text,
        x = tx,
        y = y + (h - ly * 9.8) / 2,
        font = 1,
        lx = ly * 0.2,
        ly = ly,
        colour = colour,
        align = align or "center",
        anchor = "center",
        outline = 1,
    })
end

-- The widgets of one device's face, every one a rectangle with an id; the display is one too (a click types the
-- frequency, the wheel fine-tunes). Rows: tuning, memories, volume and the speaker or mode switch, power source,
-- status, then power and close.
local function layout(e, d)
    local k = devices.KINDS[e.kind] or {}
    local out = {}
    local locked = tuningLocked(e)
    local function add(id, x, y, w, h, text, lit)
        local widget = { id = id, x = x, y = y, w = w, h = h, text = text, lit = lit }
        -- knob, fine, seek and the display open a frequency change; a memory's short press recalls one.
        -- Holding a memory still stores, so that button stays hoverable.
        if
            locked
            and (
                id == "display"
                or id == "knobDown"
                or id == "knobUp"
                or id == "fineDown"
                or id == "fineUp"
                or id == "seekDown"
                or id == "seekUp"
            )
        then
            widget.muted, widget.inert = true, true
        elseif locked and id:sub(1, 4) == "mem:" then
            widget.muted = true
        end
        out[#out + 1] = widget
    end
    if #list > 1 then
        local tw = PANEL.w / #list
        for i, other in ipairs(list) do
            local name = L(devices.KIND_NAMES[other.kind] or devices.KIND_NAMES.handheld)
            add("tab:" .. i, PANEL.x + (i - 1) * tw, TABS.y, tw - 1, TABS.h, name, other.ref == e.ref)
        end
    end
    add("close", 422, 115, 12, 11, "X")
    add("display", DISPLAY.x, DISPLAY.y, DISPLAY.w, DISPLAY.h)
    local ty = 184
    add("knobDown", 208, ty, 30, 15, "<<")
    add("fineDown", 242, ty, 30, 15, "<")
    add("fineUp", 276, ty, 30, 15, ">")
    add("knobUp", 310, ty, 30, 15, ">>")
    if k.stations then
        add("seekDown", 348, ty, 40, 15, "|<<")
        add("seekUp", 392, ty, 40, 15, ">>|")
    end
    for i = 1, devices.MEMORIES do
        local f = d.mem[i]
        local text = string.format("M%d  %s", i, f and string.format("%.2f", f) or "---")
        add("mem:" .. i, 208 + (i - 1) * 77, 206, 70, 15, text, f and devices.sameFrequency(f, d.freq))
    end
    add("volDown", 246, 228, 16, 15, "-")
    add("volUp", 342, 228, 16, 15, "+")
    if k.earpiece then
        add("ear", 364, 228, 68, 15, d.ear == 1 and L(T.EARPIECE) or L(T.SPEAKER), d.ear == 1)
    elseif k.broadcast then
        add("mode", 364, 228, 68, 15, d.mode == "broadcast" and L(T.BROADCAST) or L(T.TWO_WAY), d.mode == "broadcast")
    end
    if k.power == "battery" then
        add("battery", 322, 250, 110, 15, d.battery and L(T.EJECT) or L(T.INSTALL))
    end
    add("power", 208, 294, 92, 18, L(T.POWER), d.on == 1)
    add("closeBtn", 340, 294, 92, 18, L(T.CLOSE))
    return out
end

local function signalQuality(e, d)
    if d.on ~= 1 or not e.working then
        return 0
    end
    if type(current) == "table" and current.ref == e.ref and current.quality then
        return math.max(0, math.min(1, tonumber(current.quality) or 0))
    end
    local s = stationFor(e.kind, d.freq)
    if s then
        local x, y, z = getElementPosition(localPlayer)
        return stationQuality(s, x, y, z)
    end
    return devices.KINDS[e.kind] and devices.KINDS[e.kind].tx and 1 or 0
end

-- five rising bars, lit as far as the quality goes
local function signalBars(x, y, q, ink, dim)
    local lit = math.floor(q * 5 + 0.5)
    for i = 1, 5 do
        local h = 2 + i * 2.2
        box(x + (i - 1) * 5, y + 13 - h, 3.5, h, i <= lit and ink or dim)
    end
end

-- a battery outline filled to its charge, red when low
local function batteryIcon(x, y, pct, ink, dim)
    frame(x, y, 20, 8, ink, 1)
    box(x + 20, y + 2.5, 2, 3, ink)
    if pct then
        local colour = pct <= 20 and RED or ink
        box(x + 1.5, y + 1.5, 17 * math.max(0, math.min(100, pct)) / 100, 5, colour)
    else
        box(x + 2, y + 3.5, 16, 1, dim)
    end
end

-- the band as a dial: ticks every 0.5 MHz, a figure every 4, the red needle on the frequency
local function dial(d, ink, dim)
    local x0, x1, y = DISPLAY.x + 8, DISPLAY.x + DISPLAY.w - 34, DISPLAY.y + 6
    local span = devices.FREQ_MAX - devices.FREQ_MIN
    local f = devices.FREQ_MIN
    while f <= devices.FREQ_MAX + 0.001 do
        local x = x0 + (f - devices.FREQ_MIN) / span * (x1 - x0)
        local major = math.abs(f % 4) < 0.01
        box(x, y + (major and 0 or 4), 0.8, major and 10 or 6, d.on == 1 and ink or dim)
        if major then
            draw.text({
                text = string.format("%d", f),
                x = x,
                y = y + 11,
                font = 1,
                lx = 0.14,
                ly = 0.7,
                colour = d.on == 1 and ink or dim,
                align = "center",
                anchor = "center",
            })
        end
        f = f + 0.5
    end
    local nx = x0 + (d.freq - devices.FREQ_MIN) / span * (x1 - x0)
    box(nx - 0.6, y - 3, 1.6, 22, d.on == 1 and RED or dim)
end

local function drawDisplay(e, d, face)
    local on = d.on == 1
    -- switched on without power (no battery, no supply, the key out): the display is dead and shows nothing; the
    -- panel's status line under it says why. A Satellite Phone indoors has power, so it still reads NO_SKY.
    local dead = on and not e.working and e.code ~= "NO_SKY"
    local glass = face.glass
    local lightFactor = (on and not dead) and 1 or 0.35
    box(
        DISPLAY.x,
        DISPLAY.y,
        DISPLAY.w,
        DISPLAY.h,
        tocolor(glass[1] * lightFactor, glass[2] * lightFactor, glass[3] * lightFactor, 255)
    )
    frame(DISPLAY.x, DISPLAY.y, DISPLAY.w, DISPLAY.h, rgba(face.trim), 1.5)
    if dead then
        return
    end
    local ink = rgba(face.ink, on and 255 or 70)
    local dim = rgba(face.ink, on and 60 or 30)
    local station = on and stationFor(e.kind, d.freq)
    local k = devices.KINDS[e.kind] or {}
    local line
    if not on then
        line = L(T.OFF)
    elseif not e.working then
        line = L(devices.TEXT[e.code] or devices.TEXT.NO_POWER)
    elseif station then
        line = L(station.name)
    elseif k.tx then
        line = d.mode == "broadcast" and L(T.BROADCAST) or L(devices.TEXT.TWO_WAY)
    else
        line = L(devices.TEXT.STATIC)
    end
    if face.dial then
        dial(d, ink, dim)
        draw.text({
            text = string.format("%.2f MHz  %s", d.freq, line),
            x = DISPLAY.x + 8,
            y = DISPLAY.y + 33,
            font = 1,
            lx = 0.2,
            ly = 1.0,
            colour = ink,
            align = "left",
            anchor = "center",
            width = DISPLAY.w - 44,
        })
    else
        draw.text({
            text = string.format("%.2f", d.freq),
            x = DISPLAY.x + 8,
            y = DISPLAY.y + 3,
            font = 2,
            lx = 0.55,
            ly = 2.3,
            colour = ink,
            align = "left",
            anchor = "center",
        })
        draw.text({
            text = "MHZ",
            x = DISPLAY.x + 104,
            y = DISPLAY.y + 13,
            font = 2,
            lx = 0.22,
            ly = 1.0,
            colour = ink,
            align = "left",
            anchor = "center",
        })
        draw.text({
            text = line,
            x = DISPLAY.x + 8,
            y = DISPLAY.y + 32,
            font = 1,
            lx = 0.22,
            ly = 1.1,
            colour = ink,
            align = "left",
            anchor = "center",
        })
    end
    local rx = DISPLAY.x + DISPLAY.w - 30
    signalBars(rx, DISPLAY.y + 5, signalQuality(e, d), ink, dim)
    if k.power == "battery" then
        batteryIcon(rx, DISPLAY.y + 24, d.battery and devices.percent(d.battery) or nil, ink, dim)
    end
    if on and type(current) == "table" and current.ref == e.ref and transmitting() then
        box(rx + 1, DISPLAY.y + 36, 6, 4, RED)
    end
end

local function drawButton(w, hovered, face)
    box(w.x, w.y, w.w, w.h, BUTTON)
    frame(w.x, w.y, w.w, w.h, rgba(face.trim, 200), 1)
    if w.lit then
        box(w.x + 2, w.y + 2, 3, w.h - 4, w.id == "power" and GREEN or AMBER)
    end
    if hovered and not w.inert then
        box(w.x, w.y, w.w, w.h, HOVER)
    end
    local hold = panel.memHold
    if hold and w.id == "mem:" .. hold.slot and not hold.done then
        local share = math.min(1, (getTickCount() - hold.tick) / MEM_HOLD_MS)
        box(w.x, w.y + w.h - 2, w.w * share, 2, AMBER)
    end
    label(w.text, w.x, w.y, w.w, w.h, w.muted and GREY or WHITE)
end

local function drawTab(w, hovered)
    box(w.x, w.y, w.w, w.h, w.lit and tocolor(0, 0, 0, 220) or tocolor(0, 0, 0, 140))
    if w.lit then
        box(w.x, w.y + w.h - 1.5, w.w, 1.5, AMBER)
    end
    if hovered then
        box(w.x, w.y, w.w, w.h, HOVER)
    end
    label(w.text, w.x, w.y, w.w, w.h, w.lit and WHITE or GREY)
end

addEventHandler("onClientRender", root, function()
    if not panel.open or panel.typing then
        return
    end
    local e = entryByRef(panel.ref)
    if not e then
        panel.widgets = {}
        return
    end
    local d = dataOf(e)
    local face = FACES[e.kind] or FACES.handheld
    local k = devices.KINDS[e.kind] or {}
    panel.widgets = layout(e, d)
    local hovered = hit()
    local hold = panel.memHold
    if hold and not hold.done and getTickCount() - hold.tick >= MEM_HOLD_MS then
        hold.done = true
        send("mem", hold.slot)
    end
    box(PANEL.x + 3, PANEL.y + 3, PANEL.w, PANEL.h, SHADOW)
    box(PANEL.x, PANEL.y, PANEL.w, PANEL.h, rgba(face.body, 240))
    frame(PANEL.x, PANEL.y, PANEL.w, PANEL.h, rgba(face.trim), 2)
    draw.text({
        text = L(devices.KIND_NAMES[e.kind] or devices.KIND_NAMES.handheld),
        x = PANEL.x + 8,
        y = PANEL.y + 3,
        font = 2,
        lx = 0.26,
        ly = 1.2,
        colour = rgba(face.trim),
        align = "left",
        anchor = "center",
        outline = 1,
    })
    drawDisplay(e, d, face)
    for _, w in ipairs(panel.widgets) do
        if w.id:sub(1, 4) == "tab:" then
            drawTab(w, hovered == w.id)
        elseif w.id == "display" then
            if hovered == "display" and not w.inert then
                box(w.x, w.y, w.w, w.h, tocolor(255, 255, 255, 0x18))
            end
        else
            drawButton(w, hovered == w.id, face)
        end
    end
    -- volume: a word and ten segments between the buttons
    label(L(T.VOLUME), 208, 228, 36, 15, WHITE, "left", 0.9)
    for i = 1, devices.VOL_MAX do
        local lit = i <= d.vol
        box(266 + (i - 1) * 7.3, 231, 6, 9, lit and rgba(face.trim) or tocolor(0, 0, 0, 150))
    end
    -- where its power comes from
    local power
    if k.power == "battery" then
        power = d.battery and lang.format(T.BATTERY, devices.percent(d.battery)) or L(T.NO_BATTERY)
    elseif k.power == "supply" then
        power = L(T.SUPPLY)
    else
        power = L(T.VEHICLE)
    end
    label(power, 208, 250, 150, 15, WHITE, "left", 1.0)
    -- the status line: why it does not work, else that it must be held to tune, else a hint
    local status, colour
    if d.on == 1 and not e.working then
        status, colour = L(devices.TEXT[e.code] or devices.TEXT.NO_POWER), RED
    elseif d.on == 1 and e.talk == false and k.tx then
        status, colour = L(T.LISTEN_ONLY), AMBER
    elseif tuningLocked(e) then
        status, colour = L(devices.TEXT.NOT_HELD), GREY
    elseif #list > 1 then
        status, colour = L(T.TABS_HINT), GREY
    else
        status, colour = L(T.MEM_HINT), GREY
    end
    label(status, 208, 272, 224, 15, colour, "left", 0.9)
end)

local function tune(delta)
    local e = entryByRef(panel.ref)
    if not e or tuningLocked(e) then
        return
    end
    local f = devices.clampFreq(dataOf(e).freq + delta)
    send("freq", f)
end

local function seek(dir)
    local e = entryByRef(panel.ref)
    if not e or tuningLocked(e) then
        return
    end
    local f = stations.seek(stationList, dataOf(e).freq, dir, onAir)
    if f then
        send("freq", f)
    end
end

local function switchTab(step)
    if #list < 2 then
        return
    end
    local at = 1
    for i, e in ipairs(list) do
        if e.ref == panel.ref then
            at = i
        end
    end
    at = (at - 1 + step) % #list + 1
    panel.ref = list[at].ref
    lastRef = panel.ref
end

local ACTIONS = {
    knobDown = function()
        tune(-devices.KNOB_STEP)
    end,
    knobUp = function()
        tune(devices.KNOB_STEP)
    end,
    fineDown = function()
        tune(-devices.FINE_STEP)
    end,
    fineUp = function()
        tune(devices.FINE_STEP)
    end,
    seekDown = function()
        seek(-1)
    end,
    seekUp = function()
        seek(1)
    end,
    volDown = function(d)
        send("vol", math.max(0, d.vol - 1))
    end,
    volUp = function(d)
        send("vol", math.min(devices.VOL_MAX, d.vol + 1))
    end,
    ear = function(d)
        send("ear", d.ear ~= 1)
    end,
    mode = function(d)
        send("mode", d.mode == "broadcast" and "twoway" or "broadcast")
    end,
    power = function(d)
        send("on", d.on ~= 1)
    end,
    battery = function(d)
        lastRef = panel.ref
        triggerServerEvent("radioBatteryMoved", localPlayer, panel.ref, d.battery and "eject" or "install")
    end,
    display = function()
        askFrequency()
    end,
    close = close,
    closeBtn = close,
}

addEventHandler("onClientClick", root, function(button, state)
    if not panel.open or panel.typing or button ~= "left" then
        return
    end
    local id = hit()
    local hold = panel.memHold
    if state == "up" then
        panel.memHold = nil
        -- a short press recalls the memory, a long one stored it already
        if hold and not hold.done and id == "mem:" .. hold.slot then
            local e = entryByRef(panel.ref)
            if tuningLocked(e) then
                return
            end
            local f = e and dataOf(e).mem[hold.slot]
            if f then
                send("freq", f)
            end
        end
        return
    end
    if not id then
        return
    end
    local e = entryByRef(panel.ref)
    if not e then
        return
    end
    local tab = tonumber(id:match("^tab:(%d+)$"))
    local slot = tonumber(id:match("^mem:(%d+)$"))
    if tab then
        if list[tab] then
            panel.ref = list[tab].ref
            lastRef = panel.ref
        end
    elseif slot then
        panel.memHold = { slot = slot, tick = getTickCount(), done = false }
    elseif ACTIONS[id] then
        ACTIONS[id](dataOf(e))
    end
end)

addEventHandler("onClientKey", root, function(key, press)
    if not panel.open or panel.typing or not press then
        return
    end
    if key == "escape" then
        close()
        cancelEvent()
    elseif key == "arrow_l" or key == "arrow_r" then
        switchTab(key == "arrow_l" and -1 or 1)
        cancelEvent()
    elseif key == "mouse_wheel_up" or key == "mouse_wheel_down" then
        if hit() == "display" then
            tune(key == "mouse_wheel_up" and devices.FINE_STEP or -devices.FINE_STEP)
            cancelEvent()
        end
    end
end)

-- R opens the active radio's panel (in a vehicle, the vehicle's) and closes it again. With a reloadable firearm in
-- hand a tap reloads, so R must then be held (hud shows "R (Hold) Open radio"). Without a radio R does nothing here.
local holdTimer = false

local function stopHold()
    if holdTimer and isTimer(holdTimer) then
        killTimer(holdTimer)
    end
    holdTimer = false
end

local function openFromHold()
    holdTimer = false
    if not panel.open then
        panelOpen(nil)
    end
end

local function radioKey(_, keyState)
    if keyState == "up" then
        return stopHold()
    end
    if typing.active() or isConsoleActive() or isMainMenuActive() then
        return
    end
    if running("ui") and exports.ui:listIsOpen() == true then
        return
    end
    if panel.open then
        return close()
    end
    if current == false or isPedDead(localPlayer) then
        return
    end
    stopHold()
    if running("hud") and exports.hud:holdingReloadable() then
        holdTimer = setTimer(openFromHold, RADIO_HOLD_MS, 1)
    else
        panelOpen(nil)
    end
end

-- the transmit light: voice while the radio is on, or a line of one's own on a frequency (chat writes radio lines
-- as "[98.12] Name: text")
addEventHandler("onClientPlayerVoiceStart", localPlayer, function()
    talk.voice = true
end)
addEventHandler("onClientPlayerVoiceStop", localPlayer, function()
    talk.voice = false
end)

addEventHandler("onClientChatMessage", root, function(text)
    if type(text) ~= "string" or not text:find("^%[%d+%.%d%d%]") then
        return
    end
    local plain = text:gsub("#%x%x%x%x%x%x", "")
    if plain:find(getPlayerName(localPlayer), 1, true) then
        talk.lineUntil = getTickCount() + LINE_LIGHT_MS
    end
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    close()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    bindKey("r", "both", radioKey)
    requestDevices(false) -- the radios, the active one and the clock, without opening anything
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbindKey("r", "both", radioKey)
    stopHold()
    close()
end)
