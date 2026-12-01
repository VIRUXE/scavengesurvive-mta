-- Picking a lock, as the player sees and hears it. The lock is the server's: this side knows how many pins there
-- are, how far the wrench is turned and how the pin under the pick felt the last time it moved. Nothing drawn tells
-- where a pin sets; the click does.
--   mouse wheel (or W/S)  tension on the wrench
--   mouse, or A/D         the pin the pick sits under
--   hold the mouse button lift it; let go on the click to set it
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

-- the ui kit's files are read when the first lock is tried, not at start: they may still be downloading then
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
local SOUNDS = { click = true, ["false"] = true, set = true, overset = true, drop = true, creak = true, snap = true }
local SPRING_MS = 110

-- the lock on the 640x480 canvas
local BODY = { x = 190, y = 150, w = 260, h = 150 }
local PLUG_H = 62
local PIN_W = 13
local LIFT = 3.1 -- canvas units a notch raises a pin
local FACE = { x = 148, y = 232, r = 26 }
local GAUGE = { x = 470, y = 156, w = 9, h = 138 }

local COL = {
    shade = tocolor(0, 0, 0, 150),
    body = tocolor(92, 74, 40, 255),
    bodyEdge = tocolor(140, 116, 66, 255),
    plug = tocolor(168, 140, 78, 255),
    keyway = tocolor(18, 15, 10, 255),
    chamber = tocolor(34, 28, 18, 255),
    pin = tocolor(200, 200, 205, 255),
    pinKey = tocolor(222, 184, 92, 255),
    pinSet = tocolor(120, 220, 130, 255),
    pinJam = tocolor(225, 80, 70, 255),
    pinFalse = tocolor(240, 170, 60, 255),
    pinHint = tocolor(120, 190, 255, 255),
    spring = tocolor(150, 150, 150, 255),
    pick = tocolor(225, 225, 230, 255),
    pickWorn = tocolor(230, 120, 90, 255),
    wrench = tocolor(170, 170, 178, 255),
    white = tocolor(255, 255, 255, 240),
    dim = tocolor(200, 200, 200, 220),
}

local session = nil

-- lang:begin
local GRIP = { low = "Too loose", ok = "Holding", high = "Too tight" }
local NOTES = {
    spring = "Springy: this pin is not the one",
    bind = "This pin binds: keep lifting",
    click = "Click! Let go now",
    ["false"] = "A false click: ease the tension right down, then lift on",
    overset = "Lifted too far: it is jammed. Ease the tension off to free it",
    solid = "This pin is already up",
    set = "Set",
    fall = "It fell back",
    drop = "A set pin fell: more tension",
    freed = "The jammed pins are free",
}
-- lang:end

local function note(feel)
    if session and NOTES[feel] then
        session.note, session.noteUntil = NOTES[feel], getTickCount() + 2200
    end
end

local function sound(name, volume)
    if SOUNDS[name] or name == "open" then
        local s = playSound("files/" .. name .. ".wav")
        if s then
            setSoundVolume(s, volume or 1)
        end
    end
end

local function send(kind, value)
    session.seq = session.seq + 1
    triggerServerEvent("lockpickActed", localPlayer, session.seq, kind, value)
    return session.seq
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

local function pinX(index)
    local gap = (BODY.w - 40) / session.pins
    return BODY.x + 20 + gap * (index - 0.5)
end

local function setTension(value)
    if session.assisted then
        return
    end
    value = math.max(0, math.min(session.maxTension, value))
    if value ~= session.tension then
        session.tension = value
        send("tension", value)
    end
end

local function choosePin(index)
    index = math.max(1, math.min(session.pins, index))
    if index ~= session.selected and not session.lifting then
        session.selected = index
    end
end

local function startLift()
    local pin = session.selected
    if session.lifting or session.set[pin] or session.jam[pin] then
        return
    end
    session.lifting =
        { pin = pin, notch = 0, stepMs = SPRING_MS, sentAt = getTickCount(), waiting = true, stuck = false }
    session.lifting.seq = send("lift", pin)
end

local function endLift()
    local lifting = session.lifting
    if not lifting then
        return
    end
    session.lifting = nil
    session.falling[lifting.pin] = { from = lifting.notch, at = getTickCount() }
    send("release")
end

-- how high a pin is drawn, in notches
local function shownNotch(index, now)
    local lifting = session.lifting
    if lifting and lifting.pin == index then
        local progress = 0
        if not lifting.stuck and lifting.waiting == false then
            progress = math.min(1, (now - lifting.sentAt) / lifting.stepMs)
        end
        return lifting.notch + progress * 0.9
    end
    local falling = session.falling[index]
    if falling then
        local left = falling.from - (now - falling.at) / 12
        if left <= 0 then
            session.falling[index] = nil
            return 0
        end
        return left
    end
    return 0
end

local function drawLock(now)
    local shake = 0
    if session.creak > 0 then
        shake = math.sin(now / 23) * math.min(1.6, session.creak * 0.6)
    end
    local bx, by = BODY.x + shake, BODY.y
    local shear = by + BODY.h - PLUG_H
    draw.box(bx - 3, by - 3, BODY.w + 6, BODY.h + 6, COL.bodyEdge, "center")
    draw.box(bx, by, BODY.w, BODY.h, COL.body, "center")
    -- the plug gives a little with every pin that stays up
    local give = #session.setOrder * 1.2 + (session.falseSet and 2 or 0)
    draw.box(bx, shear + give * 0.4, BODY.w, PLUG_H - give * 0.4, COL.plug, "center")
    draw.box(bx, shear + PLUG_H * 0.55, BODY.w, PLUG_H * 0.3, COL.keyway, "center")
    local keywayTop = shear + PLUG_H * 0.55
    for index = 1, session.pins do
        local x = pinX(index) + shake
        local notch = shownNotch(index, now)
        local up = notch * LIFT
        draw.box(x - PIN_W / 2 - 1, by + 8, PIN_W + 2, keywayTop - by - 8, COL.chamber, "center")
        local colour = COL.pin
        if session.set[index] then
            colour = COL.pinSet
        elseif session.jam[index] then
            colour = COL.pinJam
        elseif session.falseAt == index and session.tint then
            colour = COL.pinFalse
        elseif session.hint == index then
            colour = COL.pinHint
        end
        local rest = session.set[index] and 16 or (session.jam[index] and 26 or 0)
        local keyTop = keywayTop - 30 - math.max(up, rest)
        -- the spring, squeezed as the stack rises
        local springTop, springBottom = by + 10, keyTop - 22
        local coils = 5
        for coil = 0, coils - 1 do
            local y = springTop + (springBottom - springTop) * coil / coils
            draw.box(x - PIN_W / 2 + 1, y, PIN_W - 2, 1.2, COL.spring, "center")
        end
        draw.box(x - PIN_W / 2, keyTop - 22, PIN_W, 21, colour, "center")
        local keyUp = (session.set[index] or session.jam[index]) and 0 or up
        draw.box(x - PIN_W / 2, keywayTop - 30 - keyUp, PIN_W, 30, COL.pinKey, "center")
    end
    -- the pick: a shank along the keyway and a tip under the chosen pin
    local tipX = pinX(session.selected) + shake
    local tipUp = shownNotch(session.selected, now) * LIFT
    local shankY = keywayTop + PLUG_H * 0.16
    local pickColour = session.wear > 0.66 and COL.pickWorn or COL.pick
    draw.box(bx - 70, shankY, tipX - bx + 70, 2.4, pickColour, "center")
    draw.box(tipX - 1.4, keywayTop - tipUp, 2.8, shankY - keywayTop + tipUp + 2.4, pickColour, "center")
    draw.box(bx - 96, shankY - 3, 28, 8.4, pickColour, "center")
    -- the wrench in the bottom of the keyway
    draw.box(bx - 40, shear + PLUG_H * 0.80, 62, 3, COL.wrench, "center")
    draw.box(bx - 40, shear + PLUG_H * 0.80, 3, 44 + session.tension * 1.5, COL.wrench, "center")
end

-- the plug seen end on: it turns a few degrees with every pin set
local function drawFace()
    local sx, sy = canvas.x(c, FACE.x, "center"), canvas.y(c, FACE.y)
    local r = canvas.len(c, FACE.r)
    dxDrawCircle(sx, sy, r + canvas.len(c, 4), 0, 360, COL.bodyEdge, COL.bodyEdge, 48)
    dxDrawCircle(sx, sy, r, 0, 360, COL.plug, COL.plug, 48)
    local angle = math.rad(#session.setOrder * 4 + (session.falseSet and 7 or 0) + session.turn)
    local dx, dy = math.sin(angle), -math.cos(angle)
    dxDrawLine(sx - dx * r * 0.7, sy - dy * r * 0.7, sx + dx * r * 0.7, sy + dy * r * 0.7, COL.keyway, canvas.len(c, 5))
end

local function drawGauge(now)
    local g = GAUGE
    local wobble = session.creak > 0 and math.sin(now / 19) * 0.8 or 0
    draw.box(g.x - 1, g.y - 1, g.w + 2, g.h + 2, tocolor(0, 0, 0, 230), "center")
    draw.box(g.x, g.y, g.w, g.h, tocolor(46, 46, 50, 255), "center")
    local frac = session.tension / session.maxTension
    local colour = session.creak > 0 and tocolor(230, 110, 70, 255) or tocolor(210, 210, 215, 255)
    draw.box(g.x + wobble, g.y + g.h * (1 - frac), g.w, g.h * frac, colour, "center")
    for notch = 1, session.maxTension - 1 do
        draw.box(g.x, g.y + g.h * (1 - notch / session.maxTension), g.w, 0.5, tocolor(0, 0, 0, 160), "center")
    end
end

local function drawTexts()
    local l = strings()
    draw.text({
        text = session.title,
        x = 320,
        y = 112,
        font = 2,
        lx = 0.32,
        ly = 1.5,
        colour = COL.white,
        align = "center",
        outline = 1,
    })
    draw.text({
        text = l.format("%d / %d pins set", #session.setOrder, session.pins),
        x = 320,
        y = 130,
        lx = 0.24,
        ly = 1.1,
        colour = COL.dim,
        align = "center",
        outline = 1,
    })
    draw.text({
        text = l.text("Tension"),
        x = GAUGE.x + GAUGE.w / 2,
        y = GAUGE.y + GAUGE.h + 4,
        lx = 0.2,
        ly = 0.95,
        colour = COL.dim,
        align = "center",
        outline = 1,
    })
    -- a simple lock says how the wrench sits
    if session.grip and GRIP[session.grip] then
        draw.text({
            text = l.text(GRIP[session.grip]),
            x = GAUGE.x + GAUGE.w / 2,
            y = GAUGE.y + GAUGE.h + 14,
            lx = 0.2,
            ly = 0.95,
            colour = session.grip == "ok" and COL.pinSet or COL.pinFalse,
            align = "center",
            outline = 1,
        })
    end
    -- what the pin under the pick just did, in words as well as in sound
    if session.note and getTickCount() < session.noteUntil then
        draw.text({
            text = l.text(session.note),
            x = 320,
            y = 304,
            lx = 0.24,
            ly = 1.1,
            colour = tocolor(255, 220, 130, 240),
            align = "center",
            outline = 1,
        })
    end
    local hint = session.assisted
            and l.text(
                "The kit holds the tension and lights the binding pin. Hold the mouse button, let go on the click."
            )
        or l.text(
            "Mouse wheel: tension. Move to a pin and hold the mouse button to lift it; let go on the click to set it."
        )
    draw.text({
        text = hint,
        x = 320,
        y = 322,
        lx = 0.22,
        ly = 1.0,
        colour = COL.dim,
        align = "center",
        outline = 1,
        width = 420,
    })
    draw.text({
        text = l.text("Escape: stop"),
        x = 320,
        y = 352,
        lx = 0.2,
        ly = 0.95,
        colour = tocolor(190, 190, 190, 220),
        align = "center",
        outline = 1,
    })
    if not session.assisted then
        draw.text({
            text = l.text("Picks"),
            x = 190,
            y = 304,
            lx = 0.2,
            ly = 0.95,
            colour = COL.dim,
            outline = 1,
            anchor = "center",
        })
        draw.progressBar(222, 307, 60, 4, 1 - session.wear, 200, 200, 205, 235, "center")
    end
end

addEventHandler("onClientRender", root, function()
    if not session then
        return
    end
    local now = getTickCount()
    -- the pick follows the cursor along the pins
    local cx = getCursorPosition()
    if cx and not session.lifting and session.cursorX ~= cx then
        session.cursorX = cx
        local px = cx * c.sw
        local best, bestDistance = session.selected, nil
        for index = 1, session.pins do
            local distance = math.abs(px - canvas.x(c, pinX(index), "center"))
            if not bestDistance or distance < bestDistance then
                best, bestDistance = index, distance
            end
        end
        choosePin(best)
    end
    -- the hand keeps lifting while the button is down: the next notch goes once this one has had its time
    local lifting = session.lifting
    if lifting and lifting.waiting and now - lifting.sentAt > 1500 then
        lifting.waiting = false -- a report went astray
    end
    if lifting and not lifting.waiting and not lifting.stuck and now - lifting.sentAt >= lifting.stepMs then
        lifting.waiting = true
        lifting.sentAt = now
        lifting.seq = send("lift", lifting.pin)
    end
    if session.turn > 0 then
        session.turn = math.max(0, session.turn - 0.6)
    end
    dxDrawRectangle(0, 0, c.sw, c.sh, COL.shade)
    drawLock(now)
    drawFace()
    drawGauge(now)
    drawTexts()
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
        if press and not isChatBoxInputActive() and not isConsoleActive() then
            cancelEvent()
            leave()
        end
        return
    end
    if (button == "mouse1" or button == "space") and not press then
        return endLift()
    end
    if not press or isChatBoxInputActive() or isConsoleActive() or isMainMenuActive() then
        return
    end
    if button == "mouse_wheel_up" or button == "w" or button == "arrow_u" then
        setTension(session.tension + 1)
    elseif button == "mouse_wheel_down" or button == "s" or button == "arrow_d" then
        setTension(session.tension - 1)
    elseif button == "a" or button == "arrow_l" then
        choosePin(session.selected - 1)
    elseif button == "d" or button == "arrow_r" then
        choosePin(session.selected + 1)
    elseif button == "mouse1" or button == "space" then
        startLift()
    end
end)

addEventHandler("onClientMinimize", root, function()
    if session and session.lifting then
        endLift()
    end
end)

addEventHandler("lockpickStarted", localPlayer, function(title, tool, state)
    close()
    if type(state) ~= "table" or not kit() then
        return triggerServerEvent("lockpickLeft", localPlayer)
    end
    local x, y, z = getElementPosition(localPlayer)
    session = {
        title = tostring(title or ""),
        tool = tool,
        pins = tonumber(state.pins) or 3,
        tension = tonumber(state.tension) or 0,
        maxTension = tonumber(state.maxTension) or 12,
        assisted = state.assisted == true,
        tint = state.tint == true,
        hint = tonumber(state.hint) or false,
        wear = tonumber(state.wear) or 0,
        grip = state.grip or false,
        noteUntil = 0,
        set = {},
        setOrder = {},
        jam = {},
        falling = {},
        selected = 1,
        seq = 0,
        creak = 0,
        turn = 0,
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

addEventHandler("lockpickFelt", localPlayer, function(seq, feel, pin, notch, stepMs, creak, hint, grip)
    if not session then
        return
    end
    if
        feel ~= "tension"
        and (feel ~= "spring" or tonumber(notch) == 1)
        and (feel ~= "bind" or tonumber(notch) == 1)
    then
        note(feel)
    end
    if feel ~= "drop" then
        session.grip = grip or false
    end
    pin, notch = tonumber(pin) or 0, tonumber(notch) or 0
    if feel == "drop" then
        -- a pin set earlier fell back: the tension was let too far off
        if session.set[pin] then
            session.set[pin] = nil
            for index = #session.setOrder, 1, -1 do
                if session.setOrder[index] == pin then
                    table.remove(session.setOrder, index)
                end
            end
            session.falling[pin] = { from = 5, at = getTickCount() }
            sound("drop")
        end
        return
    end
    session.creak = tonumber(creak) or 0
    session.hint = tonumber(hint) or false
    if feel == "tension" or feel == "freed" then
        if feel == "freed" then
            session.jam = {}
        end
        session.tension = notch
        session.falseSet = false
        session.falseAt = nil
        if session.creak > 0 then
            sound("creak", math.min(1, 0.4 + session.creak * 0.2))
        end
        local lifting = session.lifting
        if lifting and lifting.stuck == "false" then
            lifting.stuck = false -- the wrench moved: the spool may pass now
            lifting.sentAt = getTickCount()
            lifting.waiting = false
        end
        return
    end
    if feel == "set" then
        session.set[pin] = true
        session.setOrder[#session.setOrder + 1] = pin
        session.falling[pin] = nil
        session.turn = 5
        session.falseSet = false
        session.falseAt = nil
        return sound("set")
    elseif feel == "fall" then
        return
    end
    local lifting = session.lifting
    if not lifting or lifting.pin ~= pin or lifting.seq ~= seq then
        return
    end
    lifting.waiting = false
    lifting.notch = notch
    lifting.stepMs = tonumber(stepMs) or SPRING_MS
    if feel == "click" then
        session.turn = 3
        sound("click")
    elseif feel == "false" then
        if not lifting.stuck then
            sound("false")
        end
        lifting.stuck = "false"
        session.falseSet = true
        session.falseAt = pin
    elseif feel == "overset" then
        session.jam[pin] = true
        session.lifting = nil
        sound("overset")
    elseif feel == "solid" then
        session.lifting = nil
    elseif feel == "snap" then
        session.lifting = nil
        sound("snap")
    end
end)

addEventHandler("lockpickEnded", localPlayer, function(result)
    if not session then
        return
    end
    close()
    local l = strings()
    if result == "opened" then
        sound("open")
    elseif result == "snapped" then
        exports.ui:actionTextShow(l.text("The pick snapped in the lock"), 3000)
    end
end)

-- what the people nearby hear of a Screwdriver at work, in the sounds there are
local FORCE_SOUNDS = { blow = "overset", slip = "false", give = "snap" }
addEventHandler("lockpickNoiseMade", root, function(x, y, z, name, reach)
    name = FORCE_SOUNDS[name] or name
    if not SOUNDS[name] then
        return
    end
    local s = playSound3D("files/" .. name .. ".wav", x, y, z)
    if s then
        setElementInterior(s, getElementInterior(localPlayer))
        setElementDimension(s, getElementDimension(localPlayer))
        setSoundMaxDistance(s, tonumber(reach) or 10)
        setSoundVolume(s, 0.8)
    end
end)

function isOpen()
    return session ~= nil
end

addEventHandler("onClientResourceStop", resourceRoot, close)
