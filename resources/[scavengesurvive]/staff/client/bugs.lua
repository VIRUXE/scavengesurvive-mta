-- The /bug window: Report (a guided form: the kind of bug with a hint for it, what happened, what was expected, how
-- to make it happen again, the screenshot tick), My reports (each with its own conversation), Known issues ("This
-- happens to me too") and, for staff, Triage. The server sends everything and checks everything (server/bugs.lua);
-- the rules and texts are shared/logic/bugs.lua. Player tabs are translated, the Triage tab is English like the
-- other staff windows.
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local L = lang.text
return function(ctx)
    local logic
    do
        local f = fileOpen("shared/logic/bugs.lua", true)
        logic = assert(loadstring(fileRead(f, fileGetSize(f)), "=staff/shared/logic/bugs.lua"))()
        fileClose(f)
    end
    local LIMITS = logic.LIMITS
    local win = nil -- the open window's elements and state
    local shot = nil -- the screenshot being looked at: { texture, id }
    local fps, frames = 0, 0
    local OPEN_DELAY_MS = 400 -- the server's screenshot is taken before the window appears

    addEventHandler("onClientPreRender", root, function()
        frames = frames + 1
    end)
    setTimer(function()
        fps, frames = frames, 0
    end, 1000, 0)

    local function clientStats()
        local w, h = guiGetScreenSize()
        return {
            fps = fps,
            width = w,
            height = h,
            objects = #getElementsByType("object", root, true),
            vehicles = #getElementsByType("vehicle", root, true),
            peds = #getElementsByType("ped", root, true) + #getElementsByType("player", root, true),
        }
    end

    local function label(text, x, y, w, h, parent, r, g, b, wrap)
        local l = guiCreateLabel(x, y, w, h, text, false, parent)
        if r then
            guiLabelSetColor(l, r, g, b)
        end
        if wrap then
            guiLabelSetHorizontalAlign(l, "left", true)
        end
        return l
    end

    local function button(text, x, y, w, parent, fn)
        local b = guiCreateButton(x, y, w, 26, text, false, parent)
        addEventHandler("onClientGUIClick", b, function(mouse)
            if mouse == "left" and win then
                fn()
            end
        end, false)
        return b
    end

    local function combo(x, y, w, items, parent)
        local c = guiCreateComboBox(x, y, w, 30 + #items * 17, items[1], false, parent)
        for _, text in ipairs(items) do
            guiComboBoxAddItem(c, text)
        end
        guiComboBoxSetSelected(c, 0)
        return c
    end

    local function memo(x, y, w, h, parent, readOnly)
        local m = guiCreateMemo(x, y, w, h, "", false, parent)
        guiMemoSetReadOnly(m, readOnly == true)
        return m
    end

    local function status(text, bad)
        if win then
            guiSetText(win.status, text or "")
            guiLabelSetColor(win.status, bad and 255 or 200, bad and 130 or 255, bad and 130 or 200)
        end
    end

    local function selectedId(grid)
        local row = guiGridListGetSelectedItem(grid)
        if not row or row < 0 then
            return nil
        end
        return tonumber(guiGridListGetItemData(grid, row, 1))
    end

    local function setVisible(list, flag)
        for _, el in ipairs(list) do
            guiSetVisible(el, flag)
        end
    end

    -- Report -------------------------------------------------------------------------------------------------

    local function showGuide(flag)
        setVisible(win.guide, flag)
        setVisible(win.form, not flag)
    end

    local function category()
        for name, radio in pairs(win.radios) do
            if guiRadioButtonGetSelected(radio) then
                return name
            end
        end
        return "other"
    end

    local function nudge(text)
        guiSetText(win.nudge, text or "")
    end

    local function count()
        local n = utf8.len(logic.trim(guiGetText(win.text))) or 0
        guiSetText(win.counter, n .. " / " .. LIMITS.TEXT_MAX)
        local over = n > LIMITS.TEXT_MAX
        guiLabelSetColor(win.counter, over and 255 or 160, over and 110 or 160, over and 110 or 160)
    end

    local function submit()
        local form = {
            category = category(),
            text = logic.trim(guiGetText(win.text)),
            expected = logic.trim(guiGetText(win.expected)),
            steps = logic.trim(guiGetText(win.steps)),
            attach = guiCheckBoxGetSelected(win.attach),
        }
        if (utf8.len(form.text) or 0) < LIMITS.TEXT_MIN then
            return nudge(L(logic.REFUSAL.TOO_SHORT))
        end
        -- a report without steps: say once why they matter, then send it anyway
        if logic.wantsSteps(form.category, form.steps) and not win.nudged then
            win.nudged = true
            guiSetText(win.submit, L("Send anyway"))
            return nudge(L("Reports with steps get fixed first. Add them if you can, or send it as it is."))
        end
        guiSetEnabled(win.submit, false)
        nudge(L("Sending..."))
        triggerServerEvent("bugReportSubmitted", localPlayer, form, clientStats())
    end

    local function buildReport(tab, pw)
        win.form, win.guide, win.radios = {}, {}, {}
        local form, guide = win.form, win.guide
        local function f(el)
            form[#form + 1] = el
            return el
        end
        local function g(el)
            guide[#guide + 1] = el
            return el
        end

        -- the guide: shown before the first report, and behind the "?" button afterwards
        local title = g(label(L("How to write a report we can fix"), 20, 24, pw - 40, 24, tab, 255, 225, 120))
        guiSetFont(title, "default-bold-small")
        local lines = {
            L("Report it where it happens. Your position, your vehicle and the item in your hands are sent with it."),
            L("One bug per report."),
            L("Say what you did, step by step, so we can make it happen again."),
            L("Write in your own language. We translate it."),
            L("A screenshot of your screen is taken when you type /bug. You choose whether to attach it."),
            L("Cheaters go to /report. Ban appeals and ideas go to our Discord, not here."),
        }
        for i, text in ipairs(lines) do
            g(label(i .. ".  " .. text, 30, 28 + i * 44, pw - 60, 40, tab, nil, nil, nil, true))
        end
        g(button(L("Write a report"), pw / 2 - 90, 28 + (#lines + 1) * 44, 180, tab, function()
            showGuide(false)
        end))

        f(label(L("What kind of bug is it?"), 10, 8, 300, 18, tab))
        local rw = math.floor((pw - 20) / 4)
        for i, name in ipairs(logic.CATEGORIES) do
            local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
            local radio = guiCreateRadioButton(
                10 + col * rw,
                28 + row * 22,
                rw - 6,
                20,
                L(logic.CATEGORY_LABEL[name]),
                false,
                tab
            )
            win.radios[name] = f(radio)
            addEventHandler("onClientGUIClick", radio, function()
                if win then
                    guiSetText(win.hint, L(logic.CATEGORY_HINT[name]))
                end
            end, false)
        end
        guiRadioButtonSetSelected(win.radios.other, true)
        win.hint = f(label(L(logic.CATEGORY_HINT.other), 10, 76, pw - 20, 34, tab, 255, 225, 120, true))

        f(label(L("What happened?"), 10, 114, 300, 18, tab))
        win.counter = f(label("", pw - 110, 114, 100, 18, tab, 160, 160, 160))
        guiLabelSetHorizontalAlign(win.counter, "right")
        win.text = f(memo(10, 132, pw - 20, 110, tab))
        addEventHandler("onClientGUIChanged", win.text, count, false)

        f(label(L("What did you expect to happen? (optional)"), 10, 248, pw - 20, 18, tab))
        win.expected = f(guiCreateEdit(10, 266, pw - 20, 24, "", false, tab))
        guiEditSetMaxLength(win.expected, LIMITS.EXPECTED_MAX)

        f(label(L("How can we make it happen again? Step by step."), 10, 296, pw - 20, 18, tab))
        win.steps = f(memo(10, 314, pw - 20, 80, tab))

        local attachText = L("Attach the screenshot taken when you typed /bug")
        win.attach = f(guiCreateCheckBox(10, 400, pw - 20, 20, attachText, true, false, tab))
        local sent = L(
            "Sent with your report: where you are, your vehicle, the item in your hands, ping, FPS and recent"
                .. " script errors."
        )
        f(label(sent, 10, 422, pw - 20, 32, tab, 160, 160, 160, true))

        win.nudge = f(label("", 10, 458, pw - 230, 34, tab, 255, 170, 90, true))
        f(button("?", pw - 210, 460, 28, tab, function()
            showGuide(true)
        end))
        win.submit = f(button(L("Send report"), pw - 170, 460, 160, tab, submit))
        count()
    end

    -- My reports ---------------------------------------------------------------------------------------------

    local function requestMine()
        triggerServerEvent("bugListRequested", localPlayer, "mine")
    end

    local function fillMine(rows)
        local grid = win.mineGrid
        local keep = selectedId(grid)
        guiGridListClear(grid)
        for _, r in ipairs(rows) do
            local row = guiGridListAddRow(grid)
            local unread = r.unread == 1
            guiGridListSetItemText(grid, row, 1, (unread and "* " or "") .. r.id, false, false)
            guiGridListSetItemData(grid, row, 1, r.id)
            guiGridListSetItemText(grid, row, 2, L(logic.STATUS_LABEL[r.status] or "New"), false, false)
            guiGridListSetItemText(grid, row, 3, tostring(r.summary or ""), false, false)
            if unread then
                for col = 1, 3 do
                    guiGridListSetItemColor(grid, row, col, 255, 225, 120)
                end
            end
            if r.id == keep then
                guiGridListSetSelectedItem(grid, row, 1)
            end
        end
        if #rows == 0 then
            guiSetText(win.mineText, L("You have not reported anything yet."))
        end
    end

    local function showMine(d)
        win.mineId, win.mineOwn = d.id, d.mine == true
        local text = logic.playerText(d, L)
        local talk = logic.conversation(d.messages, false, false, L)
        if talk ~= "" then
            text = text .. "\n\n" .. talk
        end
        if d.mine and d.closed then
            text = text .. "\n\n" .. L("This report is closed. A reply from you opens it again.")
        end
        guiSetText(win.mineText, text)
        guiSetEnabled(win.mineReply, d.mine == true)
        guiSetEnabled(win.mineSend, d.mine == true)
    end

    local function sendMine()
        local text = logic.trim(guiGetText(win.mineReply))
        if win.mineId and win.mineOwn and text ~= "" then
            triggerServerEvent("bugMessagePosted", localPlayer, win.mineId, text, false)
            guiSetText(win.mineReply, "")
        end
    end

    local function buildMine(tab, pw, th)
        win.mineGrid = guiCreateGridList(10, 10, 330, th - 20, false, tab)
        guiGridListSetSortingEnabled(win.mineGrid, false)
        guiGridListAddColumn(win.mineGrid, "#", 0.14)
        guiGridListAddColumn(win.mineGrid, L("Status"), 0.3)
        guiGridListAddColumn(win.mineGrid, L("Report"), 0.5)
        addEventHandler("onClientGUIClick", win.mineGrid, function()
            local id = win and selectedId(win.mineGrid)
            if id then
                triggerServerEvent("bugDetailRequested", localPlayer, id, false)
            end
        end, false)
        win.mineText = memo(350, 10, pw - 360, th - 56, tab, true)
        win.mineReply = guiCreateEdit(350, th - 38, pw - 480, 26, "", false, tab)
        guiEditSetMaxLength(win.mineReply, LIMITS.MESSAGE_MAX)
        addEventHandler("onClientGUIAccepted", win.mineReply, sendMine, false)
        win.mineSend = button(L("Reply"), pw - 120, th - 38, 110, tab, sendMine)
        guiSetEnabled(win.mineReply, false)
        guiSetEnabled(win.mineSend, false)
    end

    -- Known issues -------------------------------------------------------------------------------------------

    local function fillKnown(rows)
        local grid = win.knownGrid
        win.known = {}
        guiGridListClear(grid)
        for _, r in ipairs(rows) do
            local row = guiGridListAddRow(grid)
            win.known[r.id] = r
            guiGridListSetItemText(grid, row, 1, tostring(r.title or ""), false, false)
            guiGridListSetItemData(grid, row, 1, r.id)
            guiGridListSetItemText(grid, row, 2, L(logic.CATEGORY_LABEL[r.category] or "Something else"), false, false)
            guiGridListSetItemText(grid, row, 3, L(logic.STATUS_LABEL[r.status] or "New"), false, false)
            guiGridListSetItemText(grid, row, 4, tostring(r.affected or 1), false, true)
            if logic.CLOSED[r.status] then
                for col = 1, 4 do
                    guiGridListSetItemColor(grid, row, col, 140, 220, 140)
                end
            end
        end
        guiSetEnabled(win.knownJoin, false)
    end

    local function buildKnown(tab, pw, th)
        win.knownGrid = guiCreateGridList(10, 10, pw - 20, th - 62, false, tab)
        guiGridListSetSortingEnabled(win.knownGrid, false)
        guiGridListAddColumn(win.knownGrid, L("Issue"), 0.58)
        guiGridListAddColumn(win.knownGrid, L("Kind"), 0.14)
        guiGridListAddColumn(win.knownGrid, L("Status"), 0.16)
        guiGridListAddColumn(win.knownGrid, L("Players"), 0.08)
        addEventHandler("onClientGUIClick", win.knownGrid, function()
            local r = win and win.known and win.known[selectedId(win.knownGrid) or 0]
            guiSetEnabled(win.knownJoin, r ~= nil and r.joined ~= 1 and not logic.CLOSED[r.status])
        end, false)
        win.knownJoin = button(L("This happens to me too"), 10, th - 42, 220, tab, function()
            local id = selectedId(win.knownGrid)
            if id then
                guiSetEnabled(win.knownJoin, false)
                triggerServerEvent("bugJoined", localPlayer, id, clientStats())
            end
        end)
        guiSetEnabled(win.knownJoin, false)
        local hint = L("Already listed here? Do not report it again: go where it happens to you and press the button.")
        label(hint, 240, th - 44, pw - 250, 32, tab, 160, 160, 160, true)
    end

    -- Triage (staff) -----------------------------------------------------------------------------------------

    local FILTERS = { { "Open", "open" }, { "Closed", "closed" }, { "All", "all" } }

    local function requestTriage()
        local i = guiComboBoxGetSelected(win.triStatusFilter)
        triggerServerEvent("bugListRequested", localPlayer, "triage", FILTERS[(i or 0) + 1][2])
    end

    local function fillTriage()
        local grid = win.triGrid
        local keep = win.triId
        local ci = guiComboBoxGetSelected(win.triCategoryFilter) or 0
        local wanted = ci > 0 and logic.CATEGORIES[ci] or nil
        local needle = logic.trim(guiGetText(win.triSearch)):lower()
        guiGridListClear(grid)
        local shown = 0
        for _, r in ipairs(win.triRows or {}) do
            local hay = (r.id .. " " .. tostring(r.name) .. " " .. tostring(r.summary)):lower()
            if (not wanted or r.category == wanted) and (needle == "" or hay:find(needle, 1, true)) then
                shown = shown + 1
                local row = guiGridListAddRow(grid)
                local flags = (r.known == 1 and "K" or "")
                    .. (r.has_shot == 1 and "S" or "")
                    .. (r.assignee_name and "A" or "")
                guiGridListSetItemText(grid, row, 1, tostring(r.id), false, true)
                guiGridListSetItemData(grid, row, 1, r.id)
                guiGridListSetItemText(grid, row, 2, logic.STATUS_LABEL[r.status] or r.status, false, false)
                guiGridListSetItemText(grid, row, 3, logic.CATEGORY_LABEL[r.category] or r.category, false, false)
                guiGridListSetItemText(grid, row, 4, tostring(r.name), false, false)
                guiGridListSetItemText(grid, row, 5, logic.age(r.age), false, false)
                guiGridListSetItemText(grid, row, 6, tostring(r.affected or 1), false, true)
                guiGridListSetItemText(grid, row, 7, flags, false, false)
                guiGridListSetItemText(grid, row, 8, tostring(r.summary or ""), false, false)
                if r.unread == 1 then
                    for col = 1, 8 do
                        guiGridListSetItemColor(grid, row, col, 255, 225, 120)
                    end
                end
                if r.id == keep then
                    guiGridListSetSelectedItem(grid, row, 1)
                end
            end
        end
        guiSetText(win.triCount, shown .. " of " .. #(win.triRows or {}))
    end

    local function showTriage(d)
        if d then
            win.triDetail, win.triId = d, d.id
        end
        d = win.triDetail
        if not d then
            return
        end
        guiSetText(win.triText, logic.staffText(d, win.triOriginal))
        guiSetText(win.triTalk, logic.conversation(d.messages, true, win.triOriginal))
        guiSetText(win.triTitle, d.title_en or "")
        guiSetText(win.triDuplicate, d.duplicate_of and tostring(d.duplicate_of) or "")
        for i, name in ipairs(logic.STATUSES) do
            if name == d.status then
                guiComboBoxSetSelected(win.triStatus, i - 1)
            end
        end
    end

    local function triage(action, arg)
        if not win.triId then
            return status("Select a report first.", true)
        end
        triggerServerEvent("bugTriageActionIssued", localPlayer, win.triId, action, arg)
    end

    local function sendTriage()
        local text = logic.trim(guiGetText(win.triReply))
        if win.triId and text ~= "" then
            local note = guiCheckBoxGetSelected(win.triNote)
            triggerServerEvent("bugMessagePosted", localPlayer, win.triId, text, true, note)
            guiSetText(win.triReply, "")
        end
    end

    local function buildTriage(tab, pw, th)
        local names = {}
        for i, f in ipairs(FILTERS) do
            names[i] = f[1]
        end
        win.triStatusFilter = combo(10, 8, 100, names, tab)
        addEventHandler("onClientGUIComboBoxAccepted", win.triStatusFilter, requestTriage, false)
        local kinds = { "All kinds" }
        for _, name in ipairs(logic.CATEGORIES) do
            kinds[#kinds + 1] = logic.CATEGORY_LABEL[name]
        end
        win.triCategoryFilter = combo(116, 8, 140, kinds, tab)
        addEventHandler("onClientGUIComboBoxAccepted", win.triCategoryFilter, fillTriage, false)
        win.triSearch = guiCreateEdit(262, 8, 150, 24, "", false, tab)
        addEventHandler("onClientGUIChanged", win.triSearch, fillTriage, false)
        button("Refresh", 418, 7, 70, tab, requestTriage)
        win.triCount = label("", 494, 12, 90, 18, tab, 160, 160, 160)

        local gw = 570
        win.triGrid = guiCreateGridList(10, 38, gw, th - 48, false, tab)
        guiGridListSetSortingEnabled(win.triGrid, false)
        for _, col in ipairs({
            { "#", 0.07 },
            { "Status", 0.14 },
            { "Kind", 0.17 },
            { "Reporter", 0.15 },
            { "Age", 0.07 },
            { "+", 0.05 },
            { "KSA", 0.07 },
            { "Summary", 1.2 },
        }) do
            guiGridListAddColumn(win.triGrid, col[1], col[2])
        end
        addEventHandler("onClientGUIClick", win.triGrid, function()
            local id = win and selectedId(win.triGrid)
            if id and id ~= win.triId then
                win.triId, win.triDetail = id, nil
                triggerServerEvent("bugDetailRequested", localPlayer, id, true)
            end
        end, false)

        local x, w = gw + 20, pw - gw - 30
        local talkH = th - 38 - 230 - 6 - 160
        win.triText = memo(x, 38, w, 230, tab, true)
        win.triTalk = memo(x, 274, w, talkH, tab, true)
        local y = 274 + talkH + 6
        win.triReply = guiCreateEdit(x, y, w - 210, 24, "", false, tab)
        guiEditSetMaxLength(win.triReply, LIMITS.MESSAGE_MAX)
        addEventHandler("onClientGUIAccepted", win.triReply, sendTriage, false)
        win.triNote = guiCreateCheckBox(x + w - 204, y, 110, 24, "Internal note", false, false, tab)
        button("Send", x + w - 90, y - 1, 90, tab, sendTriage)

        local asks = { "Ask the reporter..." }
        for _, ask in ipairs(logic.ASKS) do
            asks[#asks + 1] = ask
        end
        win.triAsk = combo(x, y + 30, w, asks, tab)
        addEventHandler("onClientGUIComboBoxAccepted", win.triAsk, function()
            local i = guiComboBoxGetSelected(win.triAsk) or 0
            if i > 0 then
                guiSetText(win.triReply, logic.ASKS[i])
                guiCheckBoxSetSelected(win.triNote, false)
                guiComboBoxSetSelected(win.triAsk, 0)
            end
        end, false)

        local labels = {}
        for i, name in ipairs(logic.STATUSES) do
            labels[i] = logic.STATUS_LABEL[name]
        end
        win.triStatus = combo(x, y + 60, 170, labels, tab)
        label("of #", x + 176, y + 64, 30, 18, tab)
        win.triDuplicate = guiCreateEdit(x + 204, y + 60, 56, 24, "", false, tab)
        button("Set status", x + 266, y + 59, 88, tab, function()
            local i = guiComboBoxGetSelected(win.triStatus) or 0
            triage("status", { status = logic.STATUSES[i + 1], duplicateOf = tonumber(guiGetText(win.triDuplicate)) })
        end)
        button("Assign to me", x + 360, y + 59, 100, tab, function()
            triage("assign")
        end)

        win.triTitle = guiCreateEdit(x, y + 90, w - 220, 24, "", false, tab)
        guiEditSetMaxLength(win.triTitle, LIMITS.TITLE_MAX)
        button("Known issue", x + w - 214, y + 89, 104, tab, function()
            local title = logic.trim(guiGetText(win.triTitle))
            if title == "" then
                return status("Write the short English title players will read, to the left.", true)
            end
            triage("known", title)
        end)
        button("Not known", x + w - 104, y + 89, 104, tab, function()
            triage("known", "")
        end)

        local bw = math.floor((w - 4 * 6) / 5)
        local row = y + 120
        button("Go to", x, row, bw, tab, function()
            triage("teleport")
        end)
        button("Screenshot", x + (bw + 6), row, bw, tab, function()
            triage("shot")
        end)
        button("Activity", x + (bw + 6) * 2, row, bw, tab, function()
            triage("activity")
        end)
        button("Translate", x + (bw + 6) * 3, row, bw, tab, function()
            triage("translate")
        end)
        win.triFlip = button("Original", x + (bw + 6) * 4, row, bw, tab, function()
            win.triOriginal = not win.triOriginal
            guiSetText(win.triFlip, win.triOriginal and "English" or "Original")
            showTriage()
        end)
    end

    -- Window -------------------------------------------------------------------------------------------------

    local function closeShot()
        if shot then
            if isElement(shot.texture) then
                destroyElement(shot.texture)
            end
            shot = nil
            return true
        end
        return false
    end

    local function close()
        if not win then
            return false
        end
        closeShot()
        destroyElement(win.window)
        win = nil
        ctx.cursor(-1)
        triggerServerEvent("bugWindowClosed", localPlayer)
        return true
    end

    local function tabSwitched()
        if not win then
            return
        end
        local selected = guiGetSelectedTab(win.tabs)
        if selected == win.tabMine then
            requestMine()
        elseif selected == win.tabKnown then
            triggerServerEvent("bugListRequested", localPlayer, "known")
        elseif selected == win.tabTriage then
            requestTriage()
        end
    end

    local function open(info)
        if win then
            close()
        end
        local staff = (tonumber(info.level) or 0) >= LIMITS.TRIAGE_LEVEL
        local sw, sh = guiGetScreenSize()
        local w, h = math.min(staff and 1100 or 800, sw - 20), math.min(staff and 660 or 590, sh - 20)
        local pw, th = w - 40, h - 96
        win = {}
        win.window = guiCreateWindow((sw - w) / 2, (sh - h) / 2, w, h, L("Bug reports"), false)
        guiWindowSetSizable(win.window, false)
        win.tabs = guiCreateTabPanel(10, 25, w - 20, h - 65, false, win.window)
        win.tabReport = guiCreateTab(L("Report a bug"), win.tabs)
        win.tabMine = guiCreateTab(L("My reports"), win.tabs)
        win.tabKnown = guiCreateTab(L("Known issues"), win.tabs)
        buildReport(win.tabReport, pw)
        buildMine(win.tabMine, pw, th)
        buildKnown(win.tabKnown, pw, th)
        if staff then
            win.tabTriage = guiCreateTab("Triage", win.tabs)
            buildTriage(win.tabTriage, pw, th)
        end
        win.status = label("", 14, h - 32, w - 140, 20, win.window, 200, 255, 200)
        local closeButton = guiCreateButton(w - 110, h - 36, 100, 26, L("Close"), false, win.window)
        addEventHandler("onClientGUIClick", closeButton, function(mouse)
            if mouse == "left" then
                close()
            end
        end, false)
        -- propagating: the event's source is the panel or the tab, depending on the client build
        addEventHandler("onClientGUITabSwitched", win.window, tabSwitched, true)
        ctx.cursor(1)
        showGuide(info.first == true and not info.prefill)
        if info.prefill then
            guiSetText(win.text, info.prefill)
            count()
        end
        if staff and not info.prefill then
            guiSetSelectedTab(win.tabs, win.tabTriage)
            requestTriage()
        end
        guiBringToFront(win.window)
    end

    addEventHandler("bugWindowShown", root, function(info)
        if type(info) == "table" then
            setTimer(open, OPEN_DELAY_MS, 1, info)
        end
    end)

    addEventHandler("bugReportAnswered", root, function(ok, text)
        if not win then
            return
        end
        guiSetEnabled(win.submit, true)
        if not ok then
            return nudge(tostring(text or ""))
        end
        win.nudged = nil
        nudge("")
        guiSetText(win.submit, L("Send report"))
        guiSetText(win.text, "")
        guiSetText(win.expected, "")
        guiSetText(win.steps, "")
        count()
        status(tostring(text or ""))
        guiSetSelectedTab(win.tabs, win.tabMine)
        requestMine()
    end)

    addEventHandler("bugListSent", root, function(which, rows)
        if not win or type(rows) ~= "table" then
            return
        end
        if which == "mine" then
            fillMine(rows)
        elseif which == "known" then
            fillKnown(rows)
        elseif which == "triage" and win.tabTriage then
            win.triRows = rows
            fillTriage()
        end
    end)

    addEventHandler("bugDetailSent", root, function(which, d)
        if not win or type(d) ~= "table" then
            return
        end
        if which == "mine" then
            showMine(d)
            requestMine() -- the unread mark is gone
        elseif which == "triage" and win.tabTriage then
            showTriage(d)
            requestTriage()
        end
    end)

    addEventHandler("bugActionAnswered", root, function(text, bad)
        status(tostring(text or ""), bad == true)
    end)

    -- the report's screenshot, drawn over everything until a click or Escape
    addEventHandler("bugShotSent", root, function(id, data)
        closeShot()
        local texture = type(data) == "string" and dxCreateTexture(data, "argb", false, "clamp")
        if not texture then
            return status("The screenshot could not be shown.", true)
        end
        shot = { texture = texture, id = id }
        status("")
    end)

    addEventHandler("onClientRender", root, function()
        if not shot then
            return
        end
        local sw, sh = guiGetScreenSize()
        local tw, th = dxGetMaterialSize(shot.texture)
        local k = math.min((sw - 40) / tw, (sh - 70) / th)
        local w, h = tw * k, th * k
        dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 235), true)
        dxDrawImage((sw - w) / 2, (sh - h) / 2 - 10, w, h, shot.texture, 0, 0, 0, tocolor(255, 255, 255), true)
        local hint =
            string.format("Bug %s: the reporter's screen when they typed /bug. Click or Escape to close.", shot.id)
        dxDrawText(
            hint,
            0,
            sh - 34,
            sw,
            sh,
            tocolor(255, 255, 255),
            1.2,
            "default-bold",
            "center",
            "center",
            false,
            false,
            true
        )
    end)

    addEventHandler("onClientClick", root, function(_, state)
        if shot and state == "down" then
            closeShot()
        end
    end)

    return {
        escape = function()
            return closeShot() or close()
        end,
    }
end
