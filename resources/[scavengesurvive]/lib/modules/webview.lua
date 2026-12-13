-- A full-screen transparent local browser showing one of the calling resource's own web pages (a Svelte app built
-- from web/), with screens opened on it. Client-side; runs in the caller's Lua VM, so its browser, events, handlers
-- and cursor are the caller's.
--   local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
--   local web = webview.create({
--       page = "web/index.html", -- a <file> of the calling resource: http://mta/local/<page>
--       onAction = function(screen, action, args) end, -- the player asked for something on an open screen
--       onClosed = function(screen) end, -- the player closed the screen on the page (never for web.close)
--       walk = true, -- the player keeps the ped and the camera while a screen is open (below, "walking")
--       waitForFrame = true, -- leave a newly opened texture hidden until web.reveal()
--       rect = function(sw, sh) return x, y, w, h end, -- the part of the screen the page covers (default: all of it)
--       passive = true, -- a layer that is always there and takes no input until asked (below, "passive")
--   }) -- nil when createBrowser fails (CEF unavailable or disabled)
--   web.open("inventory", view) / web.update(...) / web.event(screen, "refuse", data) / web.close(screen[, instant])
-- The messages are web/src/bridge/protocol.ts. Lua to page: encoded when posted, queued, and sent as one JSON array
-- through a single executeBrowserJavascript a frame, only once the page said { t = "ready" } (a call made before the
-- page exists is dropped silently). Page to Lua: mta.triggerEvent("webuiMessageSent", <one message as JSON>), source
-- = the browser. The calling resource lists webuiMessageSent (client-local) in its shared/events.lua; the page tells
-- the game log it started, and its errors, through lib (server/webview.lua).
-- Passive (the chat): the page is on screen all the time beside the game, so opening a screen takes neither the cursor
-- nor the keyboard and dims nothing, and the view does not fade by itself. The caller says how visible the layer is
-- (web.show(level, ms): the fade is drawn here, the page repaints nothing) and when the player types into it
-- (web.input(true): cursor, mouse and keyboard go to the page, and every key press is kept from the game's and the
-- scripts' binds, which a focused browser does not do by itself; web.input(false) gives them back). Escape is
-- forwarded to the page as { t = "key" } and never closes anything here. A passive page keeps to its rect: every
-- repaint copies the whole browser texture twice (CWebView::OnPaint ignores dirty rectangles), so it is only as large
-- as what it shows.
-- luacheck: read globals createBrowser loadBrowserURL resizeBrowser focusBrowser toggleBrowserDevTools
-- luacheck: read globals executeBrowserJavascript setDevelopmentMode
-- luacheck: read globals injectBrowserMouseMove injectBrowserMouseDown injectBrowserMouseUp injectBrowserMouseWheel
-- luacheck: read globals guiGetInputEnabled getCameraTarget getPedCameraRotation setPedCameraRotation

local MESSAGE_EVENT = "webuiMessageSent" -- the page's name for it (web/src/bridge)
local REPORT_EVENT = "webviewPageReported" -- lib/server/webview.lua
local MAX_QUEUE = 256 -- messages kept while the page is not ready; the oldest go first (opens are re-sent anyway)
local MAX_INCOMING = 65536 -- bytes of one message from the page
local RELOAD_MS = 20000 -- a created browser whose page is not ready by now loads it once more
local UNAVAILABLE_MS = 60000 -- not ready / not created by now: the client cannot show the page, the server kicks it
local MAX_REARMS = 3 -- times a deadline waits again because the menu is up or the game is minimised
local MAX_ERRORS = 5 -- page errors a view sends to the server
local REPORT_BYTES = 1000 -- of one report sent to the server (which keeps 300 characters)

-- Drawn after MTA's own GUI (CEGUI windows, chat box), so the page covers them. takePlayerScreenShot clears browser
-- textures before it grabs the frame, so whether this shows in staff screenshots is still to be confirmed in game.
local POST_GUI = true
local DIM_ALPHA = 89 -- of 255: about 35 % black over the game while a screen is open

local WHEEL_STEP = 40 -- pixels the page scrolls per wheel notch
-- the same rule MTA uses for onClientDoubleClick (CClientGame.cpp): a press within 330 ms of the last one, 10 px away
local DOUBLE_CLICK_MS = 330
local DOUBLE_CLICK_PX = 10
local BUTTONS = { left = true, right = true, middle = true }
local ESCAPE_GRACE_MS = 600 -- a page told of Escape has this long to report its screens closed
-- The layer comes and goes by fading the drawn texture (and the dim under it), which costs the page no repaint: the
-- page itself only lays its things down once on open (docs/ui-style.md, "Motion"). Equal to the tokens --motion-show
-- and --motion-hide of web/src/design/tokens.css; keep them in step by hand.
local FADE_IN_MS = 90
local FADE_OUT_MS = 110
local LIFT_SCALE = 0.015 -- the layer grows this much while it fades out: lifted toward the eye, picked up

-- walking (opts.walk): the controls whose keys only reach the page while a screen is open, besides every mouse button
-- and the wheel (a click on the page must not punch, fire, aim or change weapon)
local WALK_BLOCKED = {
    "fire",
    "aim_weapon",
    "action",
    "next_weapon",
    "previous_weapon",
    "vehicle_fire",
    "vehicle_secondary_fire",
}
local TURN_DEG_PER_SCREEN = 90 -- the camera turns this far for a cursor move across the whole screen width
local TURN_MAX_JUMP = 0.25 -- of the screen width in one cursor event: a bigger jump (cursor set elsewhere) is no turn
local EDGE_PX = 2 -- the cursor this close to the left or right screen edge keeps turning the camera
local EDGE_DEG_PER_S = 90 -- how fast it turns there; 0 turns only with cursor moves
local TURN_IN_VEHICLE = false -- the camera stays where the vehicle camera puts it
-- setPedCameraRotation grows to the left: GTA's own mouse look lowers the camera's horizontal angle for a move to the
-- right (CCam::Process_FollowPed_SA), and MTA sets that angle to the rotation minus 90 degrees (CClientPed.cpp)
local CAMERA_RIGHT = -1

local LINE_SEPARATOR, PARAGRAPH_SEPARATOR = "\226\128\168", "\226\128\169" -- U+2028, U+2029 in UTF-8
local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

-- text as a double-quoted JavaScript string literal
local function jsString(text)
    text = text:gsub('[%c"\\]', function(c)
        return ESCAPES[c] or string.format("\\u%04x", c:byte())
    end)
    text = text:gsub(LINE_SEPARATOR, "\\u2028")
    text = text:gsub(PARAGRAPH_SEPARATOR, "\\u2029")
    return '"' .. text .. '"'
end

-- one message as a JSON object text, or nil. toJSON wraps its value in an array ("[{...}]"): that layer is cut off.
local function encode(msg)
    local ok, text = pcall(toJSON, msg, true)
    if not ok or type(text) ~= "string" then
        return nil
    end
    local inner = text:match("^%s*%[(.*)%]%s*$")
    if not inner or not inner:find("^%s*{") then
        return nil
    end
    return inner
end

-- one FromPage table from the page's JSON text, or nil. fromJSON gives the object for "{...}" and, for "[{...}]",
-- the object as its first value; both are taken.
local function decode(text)
    if type(text) ~= "string" or #text > MAX_INCOMING then
        return nil
    end
    local ok, value = pcall(fromJSON, text)
    if not ok or type(value) ~= "table" then
        return nil
    end
    if value.t == nil and type(value[1]) == "table" then
        value = value[1]
    end
    if type(value.t) ~= "string" then
        return nil
    end
    return value
end

local function create(opts)
    opts = type(opts) == "table" and opts or {}
    if type(opts.page) ~= "string" or opts.page == "" then
        outputDebugString("webview: create needs a page", 2)
        return nil
    end
    local url = "http://mta/local/" .. opts.page
    local onAction = type(opts.onAction) == "function" and opts.onAction or function() end
    local onClosed = type(opts.onClosed) == "function" and opts.onClosed or function() end
    local walk = opts.walk == true
    local passive = opts.passive == true
    local resourceName = getResourceName(getThisResource())

    -- where the page is on the screen, in whole pixels; the browser is exactly that large
    local function place()
        local sw, sh = guiGetScreenSize()
        if type(opts.rect) ~= "function" then
            return 0, 0, sw, sh
        end
        local x, y, w, h = opts.rect(sw, sh)
        return math.floor(x), math.floor(y), math.max(1, math.floor(w)), math.max(1, math.floor(h))
    end
    local left, top, width, height = place()
    local browser = createBrowser(width, height, true, true)
    if not browser then
        outputDebugString("webview: createBrowser failed, " .. opts.page .. " is unavailable", 2)
        -- the server kicks a client that cannot show the pages (lib/server/webview.lua); once per page and session
        triggerServerEvent(REPORT_EVENT, localPlayer, resourceName, "unavailable", "create")
        return nil
    end
    addEvent(MESSAGE_EVENT, false) -- every view's resource may add it; adding a name again changes nothing

    local created = false -- the browser exists in CEF (loadBrowserURL fails before)
    local ready = false -- the page now loaded said { t = "ready" }
    local screens = {} -- screen -> { data = the data of its last open or update }
    local queue = {} -- { kind = msg.t, screen = msg.screen, text = its JSON } in sending order
    local reported = { started = false, errors = 0 }
    -- the layer's fade: level is how visible it is (0..1) as of the last look, fade the ramp it is on, if any
    local level = 0
    local fade = nil -- { from, to, start, ms }
    local lifting = false -- the last fade was a close: the layer grows as it goes, and shrinks back if reopened
    local still = false -- the page asked for less motion (ready.reducedMotion): fades only, no lift
    local leaving = {} -- screen -> true: closed, its close message waits until the layer has faded out

    local function anyOpen()
        return next(screens) ~= nil
    end

    -- the queue -------------------------------------------------------------------------------------------------

    local function push(entry)
        if #queue >= MAX_QUEUE then
            table.remove(queue, 1)
        end
        queue[#queue + 1] = entry
    end

    -- queues one ToPage message; false when it cannot be encoded (a function or element in its data)
    local function post(msg)
        local text = encode(msg)
        if not text then
            outputDebugString(string.format("webview: cannot encode a %s message", tostring(msg.t)), 2)
            return false
        end
        push({ kind = msg.t, screen = msg.screen, text = text })
        return true
    end

    -- sends everything queued, in one call; run once a frame
    local function flush()
        if not ready or #queue == 0 then
            return
        end
        local parts = {}
        for i, entry in ipairs(queue) do
            parts[i] = entry.text
        end
        queue = {}
        local json = "[" .. table.concat(parts, ",") .. "]"
        executeBrowserJavascript(browser, "window.webui&&window.webui.receive(" .. jsString(json) .. ")")
    end

    -- a fresh page (first load or a reload) knows nothing: it gets an open for every screen open now, with its latest
    -- data, then the events still queued for those screens. Queued opens, updates, closes and keys are stale.
    local function reopen()
        local kept = {}
        for _, entry in ipairs(queue) do
            if entry.kind == "event" and screens[entry.screen] then
                kept[#kept + 1] = entry
            end
        end
        queue = {}
        for screen, state in pairs(screens) do
            post({ t = "open", screen = screen, data = state.data })
        end
        for _, entry in ipairs(kept) do
            push(entry)
        end
    end

    -- drawing ---------------------------------------------------------------------------------------------------

    -- how visible the layer is now (0..1): eased out when it comes, eased in when it goes
    local function visibility(now)
        if not fade then
            return level
        end
        local t = math.min(1, math.max(0, (now - fade.start) / fade.ms))
        local e = fade.to > fade.from and 1 - (1 - t) ^ 3 or t * t
        level = fade.from + (fade.to - fade.from) * e
        if t >= 1 then
            level, fade = fade.to, nil
        end
        return level
    end

    -- starts a fade from wherever the layer is now (a reopen in the middle of a close turns it back); ms is the time
    -- of a whole fade, a part of the way takes its share
    local function fadeTo(target, ms)
        local now = getTickCount()
        local current = visibility(now)
        if math.abs(target - current) < 0.001 then
            level, fade = target, nil
            return
        end
        fade = { from = current, to = target, start = now, ms = math.max(1, ms * math.abs(target - current)) }
    end

    -- what sits between the game and the page. A blur of the game (a screen source and a shader) goes here, drawn
    -- before the dim layer.
    local function drawBackdrop(a)
        dxDrawRectangle(left, top, width, height, tocolor(0, 0, 0, DIM_ALPHA * a), POST_GUI)
    end

    -- the page full screen, a = how visible; its texture holds premultiplied alpha, which MTA's "add" blend mode
    -- draws (source one, destination one minus source alpha), so it fades by scaling all four channels alike
    local function draw(a)
        if isMainMenuActive() or isConsoleActive() then
            return
        end
        local x, y, w, h = left, top, width, height
        if not passive then
            drawBackdrop(a)
            if lifting and not still then
                local grow = LIFT_SCALE * (1 - a)
                x, y, w, h = x - width * grow / 2, y - height * grow / 2, width * (1 + grow), height * (1 + grow)
            end
        end
        local v = math.floor(a * 255 + 0.5)
        dxSetBlendMode("add")
        dxDrawImage(x, y, w, h, browser, 0, 0, 0, tocolor(v, v, v, v), POST_GUI)
        dxSetBlendMode("blend")
    end

    -- input -----------------------------------------------------------------------------------------------------
    -- MTA does not feed a browser drawn with dx, so every mouse move, click and wheel step is injected while a screen
    -- is open. The keyboard reaches the focused local browser by itself, except Escape: it is cancelled (the main menu
    -- stays shut) and the page is told. MTA lets a script cancel Escape only once in a row, so a second press opens
    -- the menu anyway.

    local attached = false
    local awaitingFrame = false
    local held = {} -- button -> true while the page has it down
    local lastPress = {} -- button -> { tick, x, y } of its last press

    local function onCursorMove(_, _, x, y)
        injectBrowserMouseMove(browser, x - left, y - top)
    end

    -- a press counts as a double click when it follows the last one quickly and nearby: the page then gets a mousedown
    -- with a click count of 2 (event.detail === 2). The matching mouseup always carries a count of 1 (MTA's
    -- InjectMouseUp), so the page should not depend on the DOM dblclick event.
    local function isDoubleClick(button, x, y)
        local now, last = getTickCount(), lastPress[button]
        lastPress[button] = { tick = now, x = x, y = y }
        if not last or now - last.tick >= DOUBLE_CLICK_MS then
            return false
        end
        local dx, dy = x - last.x, y - last.y
        return dx * dx + dy * dy <= DOUBLE_CLICK_PX * DOUBLE_CLICK_PX
    end

    local function onClick(button, state, x, y)
        if awaitingFrame or not BUTTONS[button] then
            return
        end
        injectBrowserMouseMove(browser, x - left, y - top)
        if state == "down" then
            held[button] = true
            injectBrowserMouseDown(browser, button, isDoubleClick(button, x, y))
        elseif held[button] then
            held[button] = nil
            injectBrowserMouseUp(browser, button)
        end
    end

    local markClosed -- below: Escape with no page closes the screens itself
    local escapeTimer = nil

    -- the screens open now, closed here as if the page had closed them (told to the page as well, in case it is
    -- still there); only: screen -> its state when Escape was pressed, a screen opened again since stays
    local function closeAll(only)
        local names = {}
        for screen, state in pairs(screens) do
            if not only or only[screen] == state then
                names[#names + 1] = screen
            end
        end
        for _, screen in ipairs(names) do
            markClosed(screen) -- tells the page once the layer has faded
            onClosed(screen)
        end
    end

    -- Escape goes to a ready page, which closes what it shows and says so; when it has not within ESCAPE_GRACE_MS
    -- (a page that crashed or hung), the screens open at the press are closed here, so a dead page never keeps the
    -- cursor. With no page loaded nothing would ever close, so the screens are closed at once.
    local function onEscape()
        if passive then
            post({ t = "key", key = "escape" }) -- the caller closes what it opened (web.input(false))
            return
        end
        if not ready then
            return closeAll()
        end
        post({ t = "key", key = "escape" })
        if isTimer(escapeTimer) then
            return
        end
        local open = {}
        for screen, state in pairs(screens) do
            open[screen] = state
        end
        escapeTimer = setTimer(function()
            escapeTimer = nil
            closeAll(open)
        end, ESCAPE_GRACE_MS, 1)
    end

    local function onKey(key, press)
        if not press then
            return
        end
        -- passive: the player is typing. A focused browser gets every key before this event is raised, and cancelling
        -- the event keeps the key from the controls and every bind (CKeyBinds::ProcessMessage), so nothing the player
        -- types walks, shoots or opens a window. The function keys stay the game's (console, screenshot).
        if passive and not key:find("^F%d") then
            cancelEvent()
        end
        if key == "escape" then
            cancelEvent()
            onEscape()
        elseif key == "mouse_wheel_up" then
            injectBrowserMouseWheel(browser, WHEEL_STEP, 0)
        elseif key == "mouse_wheel_down" then
            injectBrowserMouseWheel(browser, -WHEEL_STEP, 0)
        end
    end

    -- walking (opts.walk) ---------------------------------------------------------------------------------------------
    -- The cursor is shown without taking the controls (showCursor(true, false)), so the player keeps the ped: a key
    -- reaches both the focused local browser and the game's binds (CKeyBinds::ProcessMessage), and chat input or the
    -- console still keep keys from the ped as they always do. What a click or a wheel step on the page would also do
    -- in the game is stopped by cancelling the press in onClientKey, which keeps it from every GTA control bind and
    -- script bind (CKeyBinds::ProcessKeyStroke) but not from onClientClick: every mouse button, the wheel and any key
    -- bound to WALK_BLOCKED. Nothing is toggled, so nothing is restored: a release always passes (a button held before
    -- the open lets go normally), the server's own toggleControl (knock-out, poses) is never undone, and a forced close
    -- or a stopped resource leaves the controls as they are.
    -- A visible cursor keeps the mouse from GTA (CProxyDirectInputDevice8 drops its data), so the camera is turned
    -- here: a sideways cursor move turns it by the move's share of the screen width, and the cursor resting against
    -- the left or right edge keeps turning it. setPedCameraRotation is horizontal only (MTA has nothing for the pitch
    -- of the follow camera), and it is used only while the camera follows the local player (getCameraTarget: no
    -- scripted matrix, spectating, death view or cutscene), on foot, with no mouse button down (a drag on the page) and
    -- no MTA window or CEGUI edit taking the input. A still mouse never touches the camera.
    local walkBlocked = {} -- key -> true: bound to a WALK_BLOCKED control when the screen opened
    local turnBy = 0 -- degrees to the right the camera turns on the next frame
    local lastCursorX = nil -- relative x of the last cursor move while open

    local function onWalkKey(key, press)
        if press and (key:sub(1, 5) == "mouse" or walkBlocked[key]) then
            cancelEvent()
        end
    end

    local function onWalkCursorMove(cursorX)
        if lastCursorX and math.abs(cursorX - lastCursorX) <= TURN_MAX_JUMP then
            turnBy = turnBy + (cursorX - lastCursorX) * TURN_DEG_PER_SCREEN
        end
        lastCursorX = cursorX
    end

    local function canTurn()
        if next(held) ~= nil or isMTAWindowActive() or guiGetInputEnabled() then
            return false
        end
        if getCameraTarget() ~= localPlayer or isPedDead(localPlayer) then
            return false
        end
        return TURN_IN_VEHICLE or not getPedOccupiedVehicle(localPlayer)
    end

    -- once a frame: the turn gathered since the last one (the rotation read back is last frame's camera, so two
    -- turns in one frame would lose the first). getPedCameraRotation gives the negated angle (wiki), hence the minus.
    local function onWalkFrame(timeSlice)
        local turn = turnBy
        turnBy = 0
        if not canTurn() then
            return
        end
        local cursorX = getCursorPosition()
        if cursorX and EDGE_DEG_PER_S > 0 then
            local x, step = cursorX * width, EDGE_DEG_PER_S * (tonumber(timeSlice) or 0) / 1000
            if x <= EDGE_PX then
                turn = turn - step
            elseif x >= width - 1 - EDGE_PX then
                turn = turn + step
            end
        end
        local rotation = turn ~= 0 and getPedCameraRotation(localPlayer)
        if rotation then
            setPedCameraRotation(localPlayer, -rotation + CAMERA_RIGHT * turn)
        end
    end

    local function walkAttach()
        walkBlocked, turnBy, lastCursorX = {}, 0, nil
        for _, control in ipairs(WALK_BLOCKED) do
            for key in pairs(getBoundKeys(control) or {}) do
                walkBlocked[key] = true
            end
        end
        addEventHandler("onClientKey", root, onWalkKey)
        addEventHandler("onClientCursorMove", root, onWalkCursorMove)
        addEventHandler("onClientPreRender", root, onWalkFrame)
    end

    local function walkDetach()
        removeEventHandler("onClientKey", root, onWalkKey)
        removeEventHandler("onClientCursorMove", root, onWalkCursorMove)
        removeEventHandler("onClientPreRender", root, onWalkFrame)
        walkBlocked, turnBy, lastCursorX = {}, 0, nil
    end

    -- the first screen opened: the cursor, keyboard focus and mouse go to the page
    local function activate()
        if attached then
            return
        end
        attached = true
        showCursor(true, not walk) -- walk: the controls stay the player's
        focusBrowser(browser)
        addEventHandler("onClientCursorMove", root, onCursorMove)
        addEventHandler("onClientClick", root, onClick)
        addEventHandler("onClientKey", root, onKey)
        if walk then
            walkAttach()
        end
    end

    -- the last screen closed; a button still down is let go, so the page is not left dragging. The cursor is this
    -- resource's own request (MTA counts them per resource); another resource's view or window keeps its own, but
    -- this view cannot tell whether other views of the same resource still want it.
    local function deactivate()
        if not attached then
            return
        end
        attached = false
        removeEventHandler("onClientCursorMove", root, onCursorMove)
        removeEventHandler("onClientClick", root, onClick)
        removeEventHandler("onClientKey", root, onKey)
        if walk then
            walkDetach()
        end
        for button in pairs(held) do
            injectBrowserMouseUp(browser, button)
        end
        held, lastPress = {}, {}
        focusBrowser(nil)
        showCursor(false)
    end

    -- screens ---------------------------------------------------------------------------------------------------

    -- the close messages kept back for the fade, sent now
    local function sendLeaving()
        for screen in pairs(leaving) do
            post({ t = "close", screen = screen })
        end
        leaving = {}
    end

    -- opened (again): a screen fading out is shown again as it is (its "open" replaces what it shows, the page never
    -- got a close), any other screen still fading out is gone for good, and the layer fades in from where it is
    local function markOpen(screen, data)
        screens[screen] = { data = data }
        if passive then
            return -- shown and given input only when the caller says (web.show, web.input)
        end
        -- A cold open may still have the previous session's texture. A mid-fade
        -- reopen already has a visible page and should simply reverse the fade.
        awaitingFrame = opts.waitForFrame == true and not (leaving[screen] and level > 0)
        leaving[screen] = nil
        sendLeaving()
        if not awaitingFrame then
            fadeTo(1, FADE_IN_MS)
        end
        activate()
    end

    -- Closed: input goes back to the game at once. The last screen's close message waits until the layer has faded
    -- out (onClientRender), so the page keeps its last picture while it fades; instant (knocked out, dead) hides the
    -- layer and tells the page now. false when the screen was not open.
    markClosed = function(screen, instant)
        if not screens[screen] then
            return false
        end
        screens[screen] = nil
        if anyOpen() then
            post({ t = "close", screen = screen })
            return true
        end
        deactivate()
        awaitingFrame = false
        leaving[screen] = true
        if instant then
            level, fade, lifting = 0, nil, false
            sendLeaving()
        else
            lifting = true
            fadeTo(0, FADE_OUT_MS)
        end
        return true
    end

    -- the page ------------------------------------------------------------------------------------------------

    local function report(kind, text)
        local cut = tostring(text or ""):sub(1, REPORT_BYTES)
        triggerServerEvent(REPORT_EVENT, localPlayer, resourceName, kind, cut)
    end

    -- A client whose browser cannot show the page does not play: the server kicks on "unavailable". At most once per
    -- view; a ready page cancels every timer. Only the clock decides, never a single failure: createBrowser failing
    -- ("create", above), no browser created in UNAVAILABLE_MS ("nobrowser"), or no ready in UNAVAILABLE_MS of the
    -- browser being created ("timeout", with the last main-page load failure appended when there was one). One
    -- reload at RELOAD_MS; its own abort raises a load failure for the first load, which is why a failure alone
    -- proves nothing. A deadline that falls while the main menu is up or the game is minimised (the client then
    -- loads nothing for reasons that are not the browser's) is moved back by its own length, at most MAX_REARMS times.
    local gaveUp = false
    local everReady = false -- the page worked once: a later reload that fails is not a client without a browser
    local minimized = false
    local lastLoadFailure = nil -- "<code> <description>" of the last main-page load failure
    local watchTimers = {}

    addEventHandler("onClientMinimize", root, function()
        minimized = true
    end)
    addEventHandler("onClientRestore", root, function()
        minimized = false
    end)

    local function stopWatching()
        for _, timer in ipairs(watchTimers) do
            if isTimer(timer) then
                killTimer(timer)
            end
        end
        watchTimers = {}
    end

    local function giveUp(reason)
        if gaveUp or everReady then
            return
        end
        gaveUp = true
        stopWatching()
        outputDebugString("webview: " .. opts.page .. " is unavailable: " .. reason, 2)
        report("unavailable", reason)
    end

    -- runs fn after ms; with rearm, a deadline hit while the client cannot load anything waits again (bounded)
    local function after(ms, fn, rearm)
        local rearms = rearm and MAX_REARMS or 0
        local function fire()
            if rearms > 0 and (minimized or isMainMenuActive()) then
                rearms = rearms - 1
                watchTimers[#watchTimers + 1] = setTimer(fire, ms, 1)
                return
            end
            fn()
        end
        watchTimers[#watchTimers + 1] = setTimer(fire, ms, 1)
    end

    -- the browser is asked for: the clock starts
    after(UNAVAILABLE_MS, function()
        if not created then
            giveUp("nobrowser")
        end
    end, true)

    local function watchPage()
        after(RELOAD_MS, function()
            if not ready and created then
                loadBrowserURL(browser, url)
            end
        end)
        after(UNAVAILABLE_MS, function()
            giveUp(lastLoadFailure and "timeout load " .. lastLoadFailure or "timeout")
        end, true)
    end

    -- what the page sends (FromPage), by its t
    local fromPage = {
        ready = function(msg)
            ready, everReady = true, true
            stopWatching()
            still = msg.reducedMotion == true
            reopen() -- a reloaded page shows again whatever is open
            if (passive and attached) or (not passive and anyOpen()) then
                focusBrowser(browser)
            end
            if not reported.started then
                reported.started = true
                report("started", msg.agent)
            end
        end,
        error = function(msg)
            outputDebugString("webview: " .. opts.page .. " error: " .. tostring(msg.text), 2)
            if reported.errors < MAX_ERRORS then
                reported.errors = reported.errors + 1
                report("error", msg.text)
            end
        end,
        action = function(msg)
            if type(msg.screen) ~= "string" or not screens[msg.screen] or type(msg.action) ~= "string" then
                return
            end
            onAction(msg.screen, msg.action, type(msg.args) == "table" and msg.args or {})
        end,
        closed = function(msg)
            if type(msg.screen) == "string" and markClosed(msg.screen) then
                onClosed(msg.screen)
            end
        end,
    }

    addEventHandler(MESSAGE_EVENT, browser, function(text)
        if source ~= browser then
            return
        end
        local msg = decode(text)
        local handle = msg and fromPage[msg.t]
        if handle then
            handle(msg)
        end
    end)

    addEventHandler("onClientBrowserCreated", browser, function()
        created = true
        loadBrowserURL(browser, url)
        watchPage()
    end)

    -- a (re)load of the page: nothing reaches it until it says ready again
    addEventHandler("onClientBrowserLoadingStart", browser, function(_, mainFrame)
        if mainFrame then
            ready = false
        end
    end)

    addEventHandler("onClientBrowserLoadingFailed", browser, function(failed, code, description)
        outputDebugString(
            string.format("webview: %s failed to load: %s %s", tostring(failed), tostring(code), tostring(description)),
            2
        )
        -- kept for the timeout report; a failure alone never gives up (the reload aborts the first load)
        if type(failed) == "string" and failed:find(opts.page, 1, true) then
            lastLoadFailure = tostring(code) .. " " .. tostring(description)
        end
    end)

    -- drawn while a screen is open or the layer is still fading out; once it has, the page is told what closed
    addEventHandler("onClientRender", root, function()
        local a = visibility(getTickCount())
        if passive then
            flush()
            if a > 0 then
                draw(a)
            end
            return
        end
        if a <= 0 and not anyOpen() then
            lifting = false
            if next(leaving) then
                sendLeaving()
            end
            flush()
            return
        end
        if awaitingFrame then
            flush()
            return
        end
        if a >= 1 then
            lifting = false
        end
        flush()
        draw(a)
    end)

    -- the resolution changes behind a minimised game
    addEventHandler("onClientRestore", root, function()
        local x, y, w, h = place()
        left, top = x, y
        if w ~= width or h ~= height then
            width, height = w, h
            resizeBrowser(browser, w, h)
        end
    end)

    -- the view ------------------------------------------------------------------------------------------------
    -- Screens are names the page knows ("inventory"); data is what protocol.ts says that screen shows.

    return {
        -- the page has said it is ready. open() works before that too (the messages wait for the page), so a caller
        -- that wants a fallback UI when the page is not there checks this first.
        isAvailable = function()
            return ready
        end,

        isMinimized = function()
            return minimized
        end,

        -- shows the screen (again, if open: the page replaces what it shows), takes the cursor and the mouse for the
        -- page; false when the screen name or the data is unusable
        open = function(screen, data)
            if type(screen) ~= "string" or screen == "" then
                return false
            end
            data = data or {}
            if not post({ t = "open", screen = screen, data = data }) then
                return false
            end
            markOpen(screen, data)
            return true
        end,

        -- waitForFrame: the caller received confirmation of a fresh browser frame.
        reveal = function()
            if awaitingFrame then
                awaitingFrame = false
                fadeTo(1, FADE_IN_MS)
            end
        end,

        -- new data for a screen already open; false when it is not open
        update = function(screen, data)
            if not screens[screen] then
                return false
            end
            data = data or {}
            if not post({ t = "update", screen = screen, data = data }) then
                return false
            end
            screens[screen].data = data
            return true
        end,

        -- a named event for an open screen (e.g. "refuse"); false when it is not open
        event = function(screen, name, data)
            if not screens[screen] or type(name) ~= "string" then
                return false
            end
            return post({ t = "event", screen = screen, name = name, data = data or {} })
        end,

        -- closes the screen from Lua: the cursor and the mouse go back to the game at once, the layer fades out (or,
        -- with instant, is gone this frame: a knock-out, a death). This does NOT call onClosed: that only reports a
        -- close the player made on the page, and the caller closing it already knows. false when it was not open.
        close = function(screen, instant)
            return markClosed(screen, instant == true)
        end,

        -- that screen is open; without a screen, any screen is
        isOpen = function(screen)
            if screen == nil then
                return anyOpen()
            end
            return screens[screen] ~= nil
        end,

        -- passive: how visible the layer is from now on (0..1), reached over ms (of a whole fade; none: at once)
        show = function(target, ms)
            target = math.max(0, math.min(1, tonumber(target) or 0))
            if (tonumber(ms) or 0) <= 0 then
                level, fade = target, nil
            else
                fadeTo(target, ms)
            end
        end,

        -- passive: the player types into the page (true) or is done (false)
        input = function(on)
            if on then
                activate()
            else
                deactivate()
            end
        end,

        -- where the page is on the screen: x, y, width, height in pixels
        rect = function()
            return left, top, width, height
        end,

        -- loads the page again; whatever is open is shown again once it is ready
        reload = function()
            ready = false
            queue = {}
            if created then
                loadBrowserURL(browser, url)
            end
        end,

        -- Chromium's developer tools for the page; turns on web development mode first (the client may refuse it).
        -- true when they opened
        devTools = function()
            pcall(setDevelopmentMode, true, true)
            local ok, shown = pcall(toggleBrowserDevTools, browser, true)
            return ok and shown == true
        end,
    }
end

return { create = create }
