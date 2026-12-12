-- Hotwiring, as the player sees it (shared/logic/wires.lua has the rules, the server the loom): bare wire ends
-- hanging from under the column. Click one end, then another, to touch them together. Putting the wiring back is
-- the same picture with the live wires twisted: click a twisted wire to pull it out.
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
-- insulation colours 1..10; 0 is a wire too grimy to tell
local INSULATION = {
    [0] = { 96, 92, 84 },
    { 200, 40, 40 },
    { 235, 200, 50 },
    { 60, 150, 70 },
    { 50, 90, 200 },
    { 235, 235, 235 },
    { 30, 30, 30 },
    { 230, 130, 40 },
    { 150, 70, 170 },
    { 130, 85, 50 },
    { 240, 150, 180 },
}
local LOOM = { x = 320, y = 150 }
local END_Y = 262
local SPREAD = 300

local session = nil
-- lang:begin
local ROLES = { battery = "battery", ignition = "ignition", starter = "starter", relay = "relay" }
-- lang:end

local function sound(name, volume)
    local s = playSound("files/" .. name .. ".wav")
    if s then
        setSoundVolume(s, volume or 1)
    end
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

local function endX(wire)
    local count = #session.wires
    if count == 1 then
        return LOOM.x
    end
    return LOOM.x - SPREAD / 2 + SPREAD * (wire - 1) / (count - 1)
end

-- where a wire's bare end is on screen, in pixels: a wire twisted into the live bundle is drawn in to the middle
local function endAt(wire)
    local x, y = canvas.x(c, endX(wire), "center"), canvas.y(c, END_Y)
    if session.joined[wire] then
        local lx = canvas.x(c, LOOM.x, "center")
        x = lx + (x - lx) * (session.mode == "restore" and 0.6 or 0.25)
        y = y - canvas.len(c, 26)
    end
    return x, y
end

local function wireAt(px, py)
    local best, bestDistance = nil, nil
    for wire = 1, #session.wires do
        local x, y = endAt(wire)
        y = y + canvas.len(c, 5)
        local distance = (px - x) ^ 2 + (py - y) ^ 2
        if distance <= canvas.len(c, 16) ^ 2 and (not bestDistance or distance < bestDistance) then
            best, bestDistance = wire, distance
        end
    end
    return best
end

local function label(text, y, big, colour)
    draw.text({
        text = text,
        x = 320,
        y = y,
        font = big and 2 or 1,
        lx = big and 0.32 or 0.22,
        ly = big and 1.5 or 1.0,
        colour = colour or (big and tocolor(255, 255, 255, 240) or tocolor(200, 200, 200, 220)),
        align = "center",
        outline = 1,
        width = 430,
    })
end

addEventHandler("onClientRender", root, function()
    if not session then
        return
    end
    local now = getTickCount()
    dxDrawRectangle(0, 0, c.sw, c.sh, tocolor(0, 0, 0, 160))
    -- the dash glows once the ignition feed is live
    if session.dash then
        draw.box(180, 96, 280, 6, tocolor(255, 190, 70, 150 + 60 * math.sin(now / 180)), "center")
    end
    label(session.title, 108, true)
    local lx, ly = canvas.x(c, LOOM.x, "center"), canvas.y(c, LOOM.y)
    local thick = canvas.len(c, 3.4)
    draw.box(LOOM.x - 22, LOOM.y - 16, 44, 18, tocolor(28, 28, 30, 255), "center")
    local cursorX, cursorY = getCursorPosition()
    local hover = cursorX and wireAt(cursorX * c.sw, cursorY * c.sh)
    for wire, shown in ipairs(session.wires) do
        local rgb = INSULATION[shown.colour] or INSULATION[0]
        local alpha = shown.dead and 110 or 255
        local ex, ey = endAt(wire)
        if session.picked == wire then
            ey = ey - canvas.len(c, 10)
        end
        if now < session.shakeUntil and (wire == session.lastA or wire == session.lastB) then
            ex = ex + math.sin(now / 12) * canvas.len(c, 2)
        end
        dxDrawLine(lx, ly, ex, ey, tocolor(rgb[1], rgb[2], rgb[3], alpha), thick)
        -- the stripped copper end
        dxDrawLine(ex, ey, ex, ey + canvas.len(c, 9), tocolor(200, 120, 60, alpha), thick * 0.7)
        if shown.role and session.joined[wire] and ROLES[shown.role] then
            dxDrawText(
                strings().text(ROLES[shown.role]),
                ex - 60,
                ey + canvas.len(c, 12),
                ex + 60,
                ey + canvas.len(c, 26),
                tocolor(235, 235, 235, 230),
                canvas.len(c, 1) * 0.55,
                "default-bold",
                "center",
                "top"
            )
        end
        if wire == hover or wire == session.picked then
            dxDrawCircle(ex, ey + canvas.len(c, 5), canvas.len(c, 9), 0, 360, tocolor(255, 255, 255, 60))
        end
    end
    if now < session.flashUntil then
        dxDrawRectangle(0, 0, c.sw, c.sh, tocolor(255, 240, 200, 70))
    end
    local l = strings()
    label(
        session.mode == "restore" and l.text("Pull the twisted wires apart: starter first, battery last")
            or l.text("Click one bare end, then another, to touch them together"),
        300
    )
    label(l.format("Fuses left: %d", math.max(0, session.fuses - session.sparks)), 322)
    label(l.text("Escape: stop"), 340)
    if session.note and now < session.noteUntil then
        label(session.note, 282, false, tocolor(255, 220, 130, 240))
    end
    if isPedDead(localPlayer) then
        leave()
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
    if button ~= "mouse1" or not press or typing.active() or isConsoleActive() or isMainMenuActive() then
        return
    end
    local cursorX, cursorY = getCursorPosition()
    local wire = cursorX and wireAt(cursorX * c.sw, cursorY * c.sh)
    if not wire then
        session.picked = nil
        return
    end
    if session.mode == "restore" then
        session.seq = session.seq + 1
        return triggerServerEvent("lockwiresActed", localPlayer, session.seq, wire)
    end
    if not session.picked then
        session.picked = wire
        return playSoundFrontEnd(3)
    end
    if session.picked ~= wire then
        session.seq = session.seq + 1
        triggerServerEvent("lockwiresActed", localPlayer, session.seq, session.picked, wire)
    end
    session.picked = nil
end)

local function setJoined(list)
    session.joined = {}
    for _, wire in ipairs(type(list) == "table" and list or {}) do
        session.joined[tonumber(wire)] = true
    end
end

addEventHandler("lockwiresStarted", localPlayer, function(text, mode, wires, joined, fuses)
    close()
    if type(wires) ~= "table" or not kit() then
        return triggerServerEvent("lockpickLeft", localPlayer)
    end
    session = {
        title = tostring(text or ""),
        mode = mode,
        wires = wires,
        fuses = tonumber(fuses) or 3,
        sparks = 0,
        seq = 0,
        dash = mode == "restore",
        shakeUntil = 0,
        flashUntil = 0,
        noteUntil = 0,
    }
    setJoined(joined)
    showCursor(true)
    guiSetInputMode("no_binds")
    for _, control in ipairs(CONTROLS) do
        toggleControl(control, false)
    end
end)

-- lang:begin
local NOTES = {
    relay = "A relay clacks",
    dash = "The dash lights up",
    whirr = "The starter whirrs, but nothing fires",
    spark = "A short! Sparks fly",
    alarm = "That was the immobiliser",
    out = "The wire comes free",
}
-- lang:end

addEventHandler("lockwiresFelt", localPlayer, function(feel, a, b, sparks, joined, dash)
    if not session then
        return
    end
    local now = getTickCount()
    session.lastA, session.lastB = tonumber(a), tonumber(b)
    session.sparks = tonumber(sparks) or session.sparks
    session.dash = dash == true
    setJoined(joined)
    if NOTES[feel] then
        session.note, session.noteUntil = strings().text(NOTES[feel]), now + 2500
    end
    if feel == "spark" or feel == "fused" or feel == "alarm" then
        sound("snap", 0.7)
        session.shakeUntil, session.flashUntil = now + 400, now + 90
    elseif feel == "relay" or feel == "out" then
        sound("click")
    elseif feel == "dash" then
        sound("set")
    elseif feel == "whirr" then
        sound("creak", 0.7)
    end
end)

addEventHandler("lockpickEnded", localPlayer, function(result)
    if not session then
        return
    end
    close()
    if result == "fused" then
        exports.ui:actionTextShow(strings().text("A fuse blew. The loom is dead for a few minutes"), 3500)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, close)
