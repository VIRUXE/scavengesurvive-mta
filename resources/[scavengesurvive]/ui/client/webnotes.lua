-- The action text, the help tip and the progress bar as a passive web page (web/src/notes, built into ui/web/): a
-- band at the bottom centre of the screen, 40 x 24 rem, its bottom edge at 85% of the screen height. Lua keeps what
-- is on show (the page times each note by itself from `ms`), sends it as events, and sends it again when the page
-- becomes available after the note was asked for. tipIsShown is answered here from the same times.
-- The band is raised above the driver's dashboard by `lift` (rem), from hud's bottomSafeY. There is no dx fallback.
-- The contract is web/src/notes/types.ts and web/src/bridge/protocol.ts.
return function()
    local PAGE = "web/index.html"
    local SCREEN = "notes"
    local WIDTH_REM, HEIGHT_REM = 40, 24
    local MAX_LIFT_REM = 8 -- the band holds the stack (tip, three lines, progress) with this much lift
    local BOTTOM = 0.85 -- of the screen height: where the band's bottom edge is
    local CANVAS_H = 480 -- hud's bottomSafeY is in a 640 x 480 canvas
    local CHECK_MS = 250 -- how often the page's availability and the lift are looked at

    local web = nil -- the webview; nil when the browser cannot be made
    local opened = false
    local ready = false -- the page was available at the last look (a reload shows false for a while)
    local lift, sentUnit = 0, 1
    -- the action text has two layers: a timed text (a toast; ms above 0) shows over the bases (ms 0: a hint that lasts
    -- while a mode does), one base per calling resource and slot name, and the newest base still set shows once the
    -- timed one is gone
    local timed, timedTimer = nil, nil -- { text, tone, owner, at, ms }
    local bases, baseCount = {}, 0 -- resource name and slot -> { text, tone, seq, owner }
    local tip, progress = nil, nil -- what is on show: { ..., at, ms }

    -- the page's unit (its root font size over 16 px), as webchat's: from the whole screen
    local function unit()
        local sw, sh = guiGetScreenSize()
        return math.max(0.82, math.min(3, math.min(sh / 1080, sw / 1700)))
    end

    local function rect(sw, sh)
        local u = 16 * unit()
        local w, h = math.min(sw, WIDTH_REM * u), math.min(sh, HEIGHT_REM * u)
        return (sw - w) / 2, math.max(0, BOTTOM * sh - h), w, h
    end

    local function view()
        sentUnit = unit()
        return { unit = sentUnit, texts = {}, lift = lift }
    end

    -- milliseconds left of a note (ms 0: it stays), or nil when it has run out
    local function left(note)
        if not note then
            return nil
        end
        if note.ms <= 0 then
            return 0
        end
        local rest = note.ms - (getTickCount() - note.at)
        return rest > 0 and rest or nil
    end

    local function topBase()
        local top = nil
        for _, base in pairs(bases) do
            if not top or base.seq > top.seq then
                top = base
            end
        end
        return top
    end

    -- puts on the page what the action text should show now: the timed text while it lasts, else the newest base
    local function showText()
        if timed and not left(timed) then
            timed = nil
        end
        if timed then
            web.event(SCREEN, "text", { text = timed.text, ms = math.ceil(left(timed)), tone = timed.tone })
            return
        end
        local base = topBase()
        if base then
            web.event(SCREEN, "text", { text = base.text, ms = 0, tone = base.tone })
        else
            web.event(SCREEN, "textHidden", {})
        end
    end

    local function dropTimed()
        timed = nil
        if timedTimer and isTimer(timedTimer) then
            killTimer(timedTimer)
        end
        timedTimer = nil
    end

    local function sendTip()
        local rest = left(tip)
        if not rest then
            tip = nil
            return
        end
        web.event(SCREEN, "tip", { text = tip.text, footer = tip.footer, ms = math.ceil(rest) })
    end

    local function sendProgress()
        local rest = left(progress)
        if not rest then
            progress = nil
            return
        end
        web.event(SCREEN, "progress", { label = progress.label, ms = math.ceil(rest) })
    end

    -- the canvas y the band must end above: hud's bottomSafeY, 480 while hud is not running
    local function bottomSafeY()
        local res = getResourceFromName("hud")
        if not res or getResourceState(res) ~= "running" then
            return CANVAS_H
        end
        local ok, y = pcall(function()
            return exports.hud:bottomSafeY()
        end)
        return ok and tonumber(y) or CANVAS_H
    end

    -- rem the band is raised by (0.1 rem steps, so a dashboard that settles does not keep updating)
    local function wantedLift()
        local _, sh = guiGetScreenSize()
        local over = BOTTOM * sh - bottomSafeY() * sh / CANVAS_H
        if over <= 0 then
            return 0
        end
        return math.min(MAX_LIFT_REM, math.floor(over / (16 * unit()) * 10 + 0.5) / 10)
    end

    -- shows again what is live (the page was opened, or came back after a reload)
    local function resend()
        showText()
        sendTip()
        sendProgress()
    end

    local function check()
        if not web then
            return
        end
        if not web.isAvailable() then
            ready = false
            return
        end
        if not opened then
            lift = wantedLift()
            if not web.open(SCREEN, view()) then
                return
            end
            opened, ready = true, true
            web.show(1, 180) -- --motion-hud-show
            resend()
            return
        end
        if not ready then
            ready = true
            resend()
        end
        local want = wantedLift()
        if want ~= lift or unit() ~= sentUnit then
            lift = want
            web.update(SCREEN, view())
        end
    end

    -- owner: the calling resource's name; slot: which of its hints (a text with ms 0 is the base of owner and slot)
    local function actionText(message, ms, tone, owner, slot)
        message, ms, owner = tostring(message), math.max(0, tonumber(ms) or 0), owner or "ui"
        tone = tone == "bad" and "bad" or nil
        if ms > 0 then
            dropTimed()
            timed = { text = message, tone = tone, owner = owner, at = getTickCount(), ms = ms }
            timedTimer = setTimer(function()
                timedTimer, timed = nil, nil
                if opened then
                    showText() -- the base under it comes back
                end
            end, ms, 1)
        else
            baseCount = baseCount + 1
            bases[owner .. "\0" .. tostring(slot or "default")] =
                { text = message, tone = tone, seq = baseCount, owner = owner }
        end
        if opened and (ms > 0 or not timed) then
            showText()
        end
        return true
    end

    -- With a slot: only that base of the owner goes, a timed text stays. Without: the owner's timed text showing and
    -- its "default" base (what callers from before slots mean).
    local function actionHide(owner, slot)
        owner = owner or "ui"
        local dropped = false
        if slot ~= nil then
            bases[owner .. "\0" .. tostring(slot)] = nil
        else
            bases[owner .. "\0default"] = nil
            dropped = timed ~= nil and timed.owner == owner
            if dropped then
                dropTimed()
            end
        end
        if opened and (dropped or not timed) then
            showText()
        end
        return true
    end

    local function tipShow(message, footer, ms)
        tip = { text = tostring(message), ms = math.max(0, tonumber(ms) or 0), at = getTickCount() }
        if footer and footer ~= "" then
            tip.footer = tostring(footer)
        end
        if opened then
            sendTip()
        end
        return true
    end

    local function tipHide()
        tip = nil
        if opened then
            web.event(SCREEN, "tipHidden", {})
        end
        return true
    end

    local function tipShown()
        if tip and not left(tip) then
            tip = nil
        end
        return tip ~= nil
    end

    local function progressStart(label, durationMs)
        progress = { ms = math.max(1, tonumber(durationMs) or 1), at = getTickCount() }
        if label and label ~= "" then
            progress.label = tostring(label)
        end
        if opened then
            sendProgress()
        end
        return true
    end

    local function progressCancel()
        progress = nil
        if opened then
            web.event(SCREEN, "progressCancelled", {})
        end
        return true
    end

    -- a stopped resource's hints go with it
    addEventHandler("onClientResourceStop", root, function(res)
        local name = getResourceName(res)
        local any = false
        for key, base in pairs(bases) do
            if base.owner == name then
                bases[key], any = nil, true
            end
        end
        if timed and timed.owner == name then
            dropTimed()
            any = true
        end
        if any and opened then
            showText()
        end
    end)

    addEventHandler("onClientResourceStart", resourceRoot, function()
        local ok, made = pcall(function()
            local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
            return webview.create({ page = PAGE, passive = true, rect = rect })
        end)
        web = ok and made or nil
        if web then
            setTimer(check, CHECK_MS, 0)
        end
    end)

    return {
        actionText = actionText,
        actionHide = actionHide,
        tipShow = tipShow,
        tipHide = tipHide,
        tipShown = tipShown,
        progressStart = progressStart,
        progressCancel = progressCancel,
    }
end
