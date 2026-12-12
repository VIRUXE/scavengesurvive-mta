-- Forcing a lock with a Screwdriver, as the player sees it (shared/logic/force.lua has the rules, the server the say).
--   driving   click (or Space) as the marker crosses the middle of the bar: each blow sinks the blade further
--   twisting  hold the button to wind torque on, ease off to let it fall: keep the needle inside the moving band
local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()
local lang
local canvas, draw, c

local function strings()
    if not lang then
        lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    end
    return lang
end

local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    if not f then
        return nil
    end
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local chunk = src and loadstring(src, chunkName)
    return chunk and chunk()
end

local force = loadFile("shared/logic/force.lua", "=lockpick/force.lua")

local function kit()
    if draw then
        return true
    end
    canvas = canvas or loadFile(":ui/shared/logic/canvas.lua", "=ui/canvas.lua")
    if not canvas then
        return false
    end
    local sw, sh = guiGetScreenSize()
    c = canvas.new(sw, sh)
    local make = loadFile(":ui/client/draw.lua", "=ui/draw.lua")
    draw = make and make({ canvas = canvas, c = c })
    return draw ~= nil
end

local CONTROLS =
    { "forwards", "backwards", "left", "right", "jump", "sprint", "crouch", "fire", "aim_weapon", "enter_exit" }
local BAR = { x = 200, y = 250, w = 240, h = 12 }
local GAUGE = { x = 300, y = 150, w = 40, h = 150 }
local FACE = { x = 320, y = 190, r = 34 }

local COL = {
    shade = tocolor(0, 0, 0, 150),
    track = tocolor(40, 40, 44, 255),
    edge = tocolor(0, 0, 0, 230),
    weak = tocolor(120, 96, 60, 255),
    good = tocolor(196, 150, 60, 255),
    sweet = tocolor(120, 220, 130, 255),
    marker = tocolor(255, 255, 255, 255),
    band = tocolor(120, 220, 130, 200),
    needle = tocolor(255, 255, 255, 255),
    over = tocolor(230, 110, 70, 255),
    brass = tocolor(168, 140, 78, 255),
    brassEdge = tocolor(110, 90, 50, 255),
    slot = tocolor(18, 15, 10, 255),
    blade = tocolor(205, 205, 210, 255),
    white = tocolor(255, 255, 255, 240),
    dim = tocolor(200, 200, 200, 220),
}

local session = nil

local function sound(name, volume)
    local s = playSound("files/" .. name .. ".wav")
    if s then
        setSoundVolume(s, volume or 1)
    end
end

local function send(kind, value)
    session.seq = session.seq + 1
    triggerServerEvent("lockforceActed", localPlayer, session.seq, kind, value)
end

local function close()
    if not session then
        return
    end
    showCursor(false)
    guiSetInputMode("allow_binds")
    for _, control in ipairs(CONTROLS) do
        toggleControl(control, true)
    end
    session = nil
end

local function leave()
    if session then
        triggerServerEvent("lockpickLeft", localPlayer)
        close()
    end
end

local function title(text, y, big)
    draw.text({
        text = text,
        x = 320,
        y = y,
        font = big and 2 or 1,
        lx = big and 0.32 or 0.22,
        ly = big and 1.5 or 1.0,
        colour = big and COL.white or COL.dim,
        align = "center",
        outline = 1,
        width = 420,
    })
end

-- the lock's face with the blade in its slot: the slot turns as the lock gives
local function drawFace(turned, shake)
    local sx, sy = canvas.x(c, FACE.x, "center") + shake, canvas.y(c, FACE.y)
    local r = canvas.len(c, FACE.r)
    dxDrawCircle(sx, sy, r + canvas.len(c, 5), 0, 360, COL.brassEdge, COL.brassEdge, 48)
    dxDrawCircle(sx, sy, r, 0, 360, COL.brass, COL.brass, 48)
    local angle = math.rad(turned * 70)
    local dx, dy = math.sin(angle), -math.cos(angle)
    dxDrawLine(sx - dx * r * 0.7, sy - dy * r * 0.7, sx + dx * r * 0.7, sy + dy * r * 0.7, COL.slot, canvas.len(c, 7))
    local reach = r * (0.25 + 0.45 * session.depth)
    dxDrawLine(sx - dx * reach, sy - dy * reach, sx + dx * reach, sy + dy * reach, COL.blade, canvas.len(c, 3))
end

local function drawDriving(now)
    local p = session.params
    local b = BAR
    draw.box(b.x - 1, b.y - 1, b.w + 2, b.h + 2, COL.edge, "center")
    draw.box(b.x, b.y, b.w, b.h, COL.track, "center")
    local function zone(half, colour)
        draw.box(b.x + b.w * (0.5 - half / 2), b.y, b.w * half, b.h, colour, "center")
    end
    zone(0.78, COL.weak)
    zone(p.good, COL.good)
    zone(p.sweet, COL.sweet)
    local pos = force.marker(now - session.startedAt, p)
    draw.box(b.x + b.w * pos - 1.2, b.y - 4, 2.4, b.h + 8, COL.marker, "center")
    draw.progressBar(b.x, b.y + 26, b.w, 5, session.depth, 205, 205, 210, 235, "center")
    title(strings().text("Drive the blade in: strike as the marker crosses the middle"), b.y + 40)
end

local function drawTwisting(now)
    local p = session.params
    local g = GAUGE
    local t = now - session.twistAt
    local centre = force.zoneCentre(t, p, session.phase)
    local gx = g.x + 150
    draw.box(gx - 1, g.y - 1, g.w + 2, g.h + 2, COL.edge, "center")
    draw.box(gx, g.y, g.w, g.h, COL.track, "center")
    local top = math.max(0, math.min(1, centre + p.zone))
    local bottom = math.max(0, math.min(1, centre - p.zone))
    draw.box(gx, g.y + g.h * (1 - top), g.w, g.h * (top - bottom), COL.band, "center")
    local torque = math.max(0, math.min(1, session.torque))
    local over = session.torque > centre + p.zone
    draw.box(gx - 4, g.y + g.h * (1 - torque) - 1.2, g.w + 8, 2.4, over and COL.over or COL.needle, "center")
    draw.progressBar(BAR.x, BAR.y + 26, BAR.w, 5, session.twisted, 120, 220, 130, 235, "center")
    title(strings().text("Twist: hold to wind it on, ease off to stay inside the band"), BAR.y + 40)
end

addEventHandler("onClientRender", root, function()
    if not session then
        return
    end
    local now = getTickCount()
    local elapsed = now - session.frameAt
    session.frameAt = now
    if session.depth >= 1 then
        local rate = session.holding and session.extra.rise or -session.extra.fall
        session.torque = math.max(0, math.min(1.2, session.torque + rate * elapsed / 1000))
        if now >= session.nextReport then
            session.nextReport = now + session.extra.reportMs
            send("twist", session.torque)
        end
    end
    local shake = 0
    if now < session.shakeUntil then
        shake = math.sin(now / 14) * canvas.len(c, 2.5)
    end
    dxDrawRectangle(0, 0, c.sw, c.sh, COL.shade)
    title(session.title, 112, true)
    drawFace(session.depth >= 1 and session.twisted or 0, shake)
    if session.depth < 1 then
        drawDriving(now)
    else
        drawTwisting(now)
    end
    local l = strings()
    draw.text({
        text = l.text("Tip"),
        x = 200,
        y = 304,
        lx = 0.2,
        ly = 0.95,
        colour = COL.dim,
        outline = 1,
        anchor = "center",
    })
    local left = math.max(0, 1 - session.wear - session.slips * 0.5 / force.WEAR_MAX)
    draw.progressBar(222, 307, 60, 4, left, 200, 200, 205, 235, "center")
    title(l.text("Escape: stop"), 330)
    if isPedDead(localPlayer) then
        return leave()
    end
    if not session.inVehicle then
        local x, y, z = getElementPosition(localPlayer)
        if getDistanceBetweenPoints3D(x, y, z, session.x, session.y, session.z) > 0.8 then
            leave()
        end
    end
end)

addEventHandler("onClientKey", root, function(button, press)
    if not session then
        return
    end
    if button == "escape" or button == "backspace" then
        if press and not typing.active() and not isConsoleActive() then
            cancelEvent()
            leave()
        end
        return
    end
    if button ~= "mouse1" and button ~= "space" then
        return
    end
    if not press then
        session.holding = false
        return
    end
    if typing.active() or isConsoleActive() or isMainMenuActive() then
        return
    end
    if session.depth < 1 then
        local now = getTickCount()
        if now - session.blowAt >= 260 then
            session.blowAt = now
            send("blow", now - session.startedAt)
        end
    else
        session.holding = true
    end
end)

addEventHandler("onClientMinimize", root, function()
    if session then
        session.holding = false
    end
end)

addEventHandler("lockforceStarted", localPlayer, function(text, params, phase, extra)
    close()
    if type(params) ~= "table" or type(extra) ~= "table" or not force or not kit() then
        return triggerServerEvent("lockpickLeft", localPlayer)
    end
    local x, y, z = getElementPosition(localPlayer)
    local now = getTickCount()
    session = {
        title = tostring(text or ""),
        params = params,
        phase = tonumber(phase) or 0,
        extra = extra,
        wear = tonumber(extra.wear) or 0,
        depth = 0,
        twisted = 0,
        torque = 0,
        slips = 0,
        seq = 0,
        blowAt = 0,
        shakeUntil = 0,
        startedAt = now,
        frameAt = now,
        nextReport = now,
        twistAt = now,
        holding = false,
        x = x,
        y = y,
        z = z,
        inVehicle = getPedOccupiedVehicle(localPlayer) and true or false,
    }
    showCursor(true)
    guiSetInputMode("no_binds")
    for _, control in ipairs(CONTROLS) do
        toggleControl(control, false)
    end
end)

addEventHandler("lockforceFelt", localPlayer, function(feel, depth, twisted, slips)
    if not session then
        return
    end
    local wasDriving = session.depth < 1
    session.depth = tonumber(depth) or session.depth
    session.twisted = tonumber(twisted) or session.twisted
    session.slips = tonumber(slips) or session.slips
    local now = getTickCount()
    if feel == "sweet" or feel == "good" or feel == "weak" then
        sound("overset", feel == "sweet" and 1 or (feel == "good" and 0.8 or 0.5))
        session.shakeUntil = now + 120
    elseif feel == "slip" or feel == "cam" then
        sound("false", 1)
        session.shakeUntil = now + 350
        if feel == "cam" then
            session.torque = 0
            session.holding = false
        end
    end
    if wasDriving and session.depth >= 1 then
        -- the blade is home: the twisting starts from this moment, as the server counts it
        session.twistAt = now
        session.torque = 0
        session.holding = false
    end
end)

addEventHandler("lockpickEnded", localPlayer, function(result)
    if not session then
        return
    end
    close()
    if result == "forced" then
        sound("snap", 0.8)
        sound("open")
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, close)
