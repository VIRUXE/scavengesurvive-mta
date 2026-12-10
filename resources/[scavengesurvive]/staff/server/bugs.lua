-- The bug tracker. /bug opens one window for everybody (client/bugs.lua): a guided report form, the player's own
-- reports each with its own conversation, and the known issues with "This happens to me too"; staff get a Triage
-- tab in the same window. A report stores what the player wrote, its English (every text is translated to English
-- through chat's translator, the original kept), a snapshot of where and how the player was, and a screenshot taken
-- the moment /bug was typed. Tables bug_reports, bug_messages and bug_affected; the rules and texts are in
-- shared/logic/bugs.lua. Upstream's admin/bug-report.pwn (#153) was a 128-character line and a list anyone could read.
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local logic
do
    local f = assert(fileOpen("shared/logic/bugs.lua", true), "staff: cannot open shared/logic/bugs.lua")
    logic = assert(loadstring(fileRead(f, fileGetSize(f)), "=staff/shared/logic/bugs.lua"))()
    fileClose(f)
end
local LIMITS = logic.LIMITS
-- every language a known issue's title is translated to (the translator skips the ones it does not know)
local TITLE_LANGS = { "es", "fr", "pt", "ptbr", "ru", "ro", "id", "bhs", "cs", "lv", "ary", "sr" }
local SHOT_DIR = "bugshots/"
local OPEN_SQL = "status NOT IN ('fixed', 'wontfix', 'duplicate', 'invalid')"

return function(ctx)
    local db, net, state = ctx.db, ctx.net, ctx.state
    local shots = {} -- player -> { tick, data (the JPEG once it arrived), wantId (the report waiting for it) }
    local lastMessage = {} -- player -> tick of their last conversation message
    local pending, seq = {}, 0 -- translation token -> callback

    local function isStaff(p)
        return ctx.level(p) >= LIMITS.TRIAGE_LEVEL
    end

    -- an export of a resource that may be stopped: its first result, or nil
    local function try(fn)
        local ok, value = pcall(fn)
        if ok and value ~= false then
            return value
        end
        return nil
    end

    local function json(t)
        return toJSON(t, true):sub(2, -2)
    end

    local function fromJson(s)
        if type(s) ~= "string" or s == "" then
            return nil
        end
        local t = fromJSON("[" .. s .. "]")
        return type(t) == "table" and t or nil
    end

    -- a database row for a client: NULL arrives as false
    local function clean(row)
        for k, v in pairs(row) do
            if v == false then
                row[k] = nil
            end
        end
        return row
    end

    local function answer(p, text, bad)
        if isElement(p) then
            triggerClientEvent(p, "bugActionAnswered", p, text, bad == true)
        end
    end

    local function refuse(p, code)
        answer(p, lang.textFor(p, logic.REFUSAL[code] or logic.REFUSAL.FAILED), true)
    end

    local function discord(text)
        local res = getResourceFromName("discordchat")
        if res and getResourceState(res) == "running" then
            pcall(function()
                exports.discordchat:sendStaffLog(text)
            end)
        end
    end

    -- The Discord issues forum mirrors the reports staff called real bugs (discordchat's sendBugForum, the relay's
    -- library/BugForum.js): the English description and the reporter's name, never the snapshot, the notes or
    -- the screenshot. bug_reports.discord_thread is the post's thread, 'pending' while the relay makes it.
    local function forum(packet, payload)
        local res = getResourceFromName("discordchat")
        if res and getResourceState(res) == "running" then
            pcall(function()
                exports.discordchat:sendBugForum(packet, payload)
            end)
        end
    end

    -- brings a report's forum post in line with it: made on the first real-bug status, then its tag, title and
    -- archived state follow; line (optional) is written into the thread
    local function syncForum(bugId, line)
        db.one("SELECT * FROM bug_reports WHERE id = ?", { bugId }, function(b)
            if not b then
                return
            end
            clean(b)
            local tag = logic.FORUM_TAG[b.status]
            if not b.discord_thread then
                if not logic.FORUM_STATUS[b.status] then
                    return
                end
                local sql = "UPDATE bug_reports SET discord_thread = 'pending' WHERE id = ? AND discord_thread IS NULL"
                return db.exec(sql, { bugId }, function(ok, _, affected)
                    if ok and affected == 1 then
                        local post = { id = bugId, title = logic.forumTitle(b), body = logic.forumBody(b), tag = tag }
                        forum("bug.post", post)
                    end
                end)
            end
            if b.discord_thread ~= "pending" then
                forum("bug.status", {
                    thread = b.discord_thread,
                    tag = tag,
                    title = logic.forumTitle(b),
                    text = line,
                    close = logic.CLOSED[b.status] == true,
                })
            end
        end)
    end

    local function forumMessage(bugId, text)
        db.one("SELECT discord_thread FROM bug_reports WHERE id = ?", { bugId }, function(b)
            if b and b.discord_thread and b.discord_thread ~= "pending" then
                forum("bug.message", { thread = b.discord_thread, text = text })
            end
        end)
    end

    local function playerOfAccount(accountId)
        if not accountId then
            return nil
        end
        for _, p in ipairs(getElementsByType("player")) do
            if ctx.accountId(p) == accountId then
                return p
            end
        end
        return nil
    end

    -- the reporter hears of an update through a tip, never a chat line
    local function notifyOwner(accountId, bugId)
        local p = playerOfAccount(accountId)
        if p then
            local text = lang.formatFor(p, "Bug report %d has an update. Type /bug to read it.", bugId)
            try(function()
                return exports.ui:showTip(p, text, false, 10000, true)
            end)
        end
    end

    -- Translation: chat owns the translator; cb(ok, source, t) runs once, with ok false when it could not be asked
    -- or did not answer.
    local function translate(text, targets, speaker, cb)
        local chat = getResourceFromName("chat")
        if not chat or getResourceState(chat) ~= "running" then
            return cb(false)
        end
        seq = seq + 1
        local token = "staff.bug." .. seq
        pending[token] = cb
        local ok, sent = pcall(function()
            return exports.chat:translateText(token, logic.oneLine(text), targets, speaker)
        end)
        if not (ok and sent) then
            pending[token] = nil
            return cb(false)
        end
        setTimer(function()
            if pending[token] then
                pending[token] = nil
                cb(false)
            end
        end, 30000, 1)
    end

    addEventHandler("chatTextTranslated", root, function(token, ok, source, t)
        local cb = pending[token]
        if cb then
            pending[token] = nil
            cb(ok == true, source, type(t) == "table" and t or {})
        end
    end)

    -- a staff reply reaches the reporter in their language, then the tip
    local function deliverStaffReply(bugId, messageId, owner, code, body, name)
        if type(code) ~= "string" or code == "en" then
            return notifyOwner(owner, bugId)
        end
        translate(body, { code }, name, function(translated, _, t)
            local own = translated and t[code]
            if type(own) == "string" and own ~= "" then
                local sql = "UPDATE bug_messages SET body_reporter = ? WHERE id = ?"
                return db.exec(sql, { own, messageId }, function()
                    notifyOwner(owner, bugId)
                end)
            end
            notifyOwner(owner, bugId)
        end)
    end

    -- Sets a report's status (bug_status_set), tells #staff, the reporter and the forum; done(result) gets the
    -- procedure's answer. accountId is nil when the change came from Discord.
    local function setStatus(bugId, accountId, name, status, other, done)
        other = status == "duplicate" and other or nil
        db.call("bug_status_set", { bugId, accountId, name, status, other, n = 5 }, function(r)
            if r and r.ok then
                discord(logic.discordStatus(bugId, name, status, other))
                notifyOwner(tonumber(r.payload.owner), bugId)
                syncForum(bugId, logic.forumStatusLine(status, other))
            end
            done(r)
        end)
    end

    -- several texts to English, one after the other; done(ok, english, source). A text already in English comes
    -- back as itself, an empty one stays empty.
    local function toEnglish(texts, speaker, done)
        local out, i, detected = {}, 0, nil
        local function step()
            i = i + 1
            if i > #texts then
                return done(true, out, detected)
            end
            if texts[i] == "" then
                out[i] = ""
                return step()
            end
            translate(texts[i], { "en" }, speaker, function(ok, source, t)
                if not ok then
                    return done(false)
                end
                out[i] = type(t.en) == "string" and t.en ~= "" and t.en or texts[i]
                detected = detected or source
                step()
            end)
        end
        step()
    end

    -- fills a report's English columns; cb(ok, row) with the row as it then is
    local function translateReport(bugId, cb)
        db.one("SELECT * FROM bug_reports WHERE id = ?", { bugId }, function(b)
            if not b then
                return cb(false)
            end
            clean(b)
            toEnglish({ b.text, b.expected or "", b.steps or "" }, b.name, function(ok, en, source)
                if not ok then
                    return cb(false, b)
                end
                b.text_en, b.expected_en, b.steps_en = en[1], en[2] ~= "" and en[2] or nil, en[3] ~= "" and en[3] or nil
                b.source_lang, b.translated = source and tostring(source):sub(1, 24) or nil, 1
                local sql = "UPDATE bug_reports SET text_en = ?, expected_en = ?, steps_en = ?, source_lang = ?,"
                    .. " translated = 1 WHERE id = ?"
                db.exec(sql, { b.text_en, b.expected_en, b.steps_en, b.source_lang, bugId, n = 5 }, function()
                    cb(true, b)
                end)
            end)
        end)
    end

    -- Where and how the player is right now: the report's position columns and its context JSON.
    local function snapshot(p, stats)
        local x, y, z = getElementPosition(p)
        local c = logic.cleanClientStats(stats)
        local zone, city = getZoneName(x, y, z), getZoneName(x, y, z, true)
        c.zone = zone ~= city and (zone .. ", " .. city) or zone
        c.ping = getPlayerPing(p)
        c.version = getPlayerVersion(p)
        c.health = math.floor(getElementHealth(p))
        c.alive_s = try(function()
            return exports.character:getAliveSeconds(p)
        end)
        local vehicle, seat = getPedOccupiedVehicle(p), nil
        if vehicle then
            seat = getPedOccupiedVehicleSeat(p)
        else
            local best = 8
            for _, v in ipairs(getElementsWithinRange(x, y, z, 8, "vehicle")) do
                local vx, vy, vz = getElementPosition(v)
                local d = getDistanceBetweenPoints3D(x, y, z, vx, vy, vz)
                if d < best and getElementDimension(v) == getElementDimension(p) then
                    vehicle, best = v, d
                end
            end
        end
        if vehicle then
            c.vehicle_model = getElementModel(vehicle)
            c.vehicle_name = getVehicleName(vehicle)
            c.vehicle_seat = seat
            c.vehicle_id = try(function()
                return exports.vehicles:getVehicleDbId(vehicle)
            end)
        end
        local held = try(function()
            return exports.items:getHeld(p, true)
        end)
        if type(held) == "table" then
            c.held_id, c.held_type = tonumber(held.id), held.uname and tostring(held.uname) or nil
        end
        return {
            character_id = try(function()
                return exports.character:getCharacterId(p)
            end),
            x = x,
            y = y,
            z = z,
            interior = getElementInterior(p),
            dimension = getElementDimension(p),
            context = c,
        }
    end

    -- Screenshots. Asked for when /bug is typed (the window opens a moment later, so it is not in the picture) and
    -- kept in memory until the report it belongs to is filed with "Attach screenshot" ticked.
    local function takeShot(p)
        shots[p] = { tick = getTickCount() }
        takePlayerScreenShot(p, 1280, 720, "bug", 60, 200000)
    end

    local function saveShot(bugId, data)
        local path = SHOT_DIR .. bugId .. ".jpg"
        if fileExists(path) then
            fileDelete(path)
        end
        local f = fileCreate(path)
        if not f then
            return
        end
        fileWrite(f, data)
        fileClose(f)
        db.exec("UPDATE bug_reports SET has_shot = 1 WHERE id = ?", { bugId })
    end

    local function attachShot(p, bugId)
        local s = shots[p]
        if not s or getTickCount() - s.tick > LIMITS.SHOT_KEEP_MS then
            shots[p] = nil
        elseif s.data then
            saveShot(bugId, s.data)
            shots[p] = nil
        else
            s.wantId = bugId -- still uploading
        end
    end

    addEventHandler("onPlayerScreenShot", root, function(res, status, data, _, tag)
        local s = shots[source]
        if res ~= getThisResource() or tag ~= "bug" or not s then
            return
        end
        if status ~= "ok" then
            shots[source] = nil
        elseif s.wantId then
            saveShot(s.wantId, data)
            shots[source] = nil
        else
            s.data = data
        end
    end)

    net.handler("bugWindowClosed", function(player)
        local s = shots[player]
        if s and not s.wantId then
            shots[player] = nil
        end
    end, { rate = 2 })

    -- forgotten screenshots, and those of reports closed long ago
    setTimer(function()
        local now = getTickCount()
        for p, s in pairs(shots) do
            if not isElement(p) or now - s.tick > LIMITS.SHOT_KEEP_MS then
                shots[p] = nil
            end
        end
    end, 60000, 0)

    local function pruneShots()
        if not state.ready then
            return
        end
        local sql = "SELECT id FROM bug_reports WHERE has_shot = 1 AND closed_at < NOW() - INTERVAL "
            .. LIMITS.SHOT_DAYS
            .. " DAY LIMIT 200"
        db.query(sql, {}, function(rows)
            local ids = {}
            for _, r in ipairs(rows or {}) do
                local path = SHOT_DIR .. r.id .. ".jpg"
                if fileExists(path) then
                    fileDelete(path)
                end
                ids[#ids + 1] = tonumber(r.id)
            end
            if #ids > 0 then
                db.exec("UPDATE bug_reports SET has_shot = 0 WHERE id IN (" .. table.concat(ids, ", ") .. ")", {})
                log.event("staff.bugShotsPruned", { count = #ids })
            end
        end)
    end
    setTimer(pruneShots, 60000, 1)
    setTimer(pruneShots, 6 * 3600000, 0)

    -- a known issue's title in a player's language
    local function titleFor(row, code)
        local t = fromJson(row.title_i18n)
        local own = t and t[code]
        return type(own) == "string" and own ~= "" and own or row.title_en or ""
    end

    local function sendList(p, which, filter)
        local account = ctx.accountId(p)
        if not account then
            return
        end
        local code = ctx.lang(p)
        if which == "mine" then
            local sql = "SELECT id, category, status, reporter_unread AS unread, (account_id <=> ?) AS mine, title_en,"
                .. " title_i18n, LEFT(text, 70) AS summary, DATE_FORMAT(created_at, '%Y-%m-%d') AS created"
                .. " FROM bug_reports WHERE account_id = ? OR id IN (SELECT bug_id FROM bug_affected WHERE"
                .. " account_id = ?) ORDER BY updated_at DESC LIMIT 100"
            db.query(sql, { account, account, account }, function(rows, pl)
                for _, r in ipairs(rows or {}) do
                    clean(r)
                    if r.mine ~= 1 then
                        r.summary, r.unread = titleFor(r, code), 0
                    end
                    r.title_en, r.title_i18n = nil, nil
                end
                triggerClientEvent(pl, "bugListSent", pl, "mine", rows or {})
            end, p)
        elseif which == "known" then
            local sql = "SELECT b.id, b.category, b.status, b.affected, b.title_en, b.title_i18n,"
                .. " (b.account_id <=> ? OR EXISTS (SELECT 1 FROM bug_affected a WHERE a.bug_id = b.id AND"
                .. " a.account_id = ?)) AS joined FROM bug_reports b WHERE b.known = 1 AND (b.closed_at IS NULL OR"
                .. " b.closed_at > NOW() - INTERVAL 14 DAY) ORDER BY (b.closed_at IS NULL) DESC, b.affected DESC,"
                .. " b.id DESC LIMIT 100"
            db.query(sql, { account, account }, function(rows, pl)
                for _, r in ipairs(rows or {}) do
                    clean(r)
                    r.title = titleFor(r, code)
                    r.title_en, r.title_i18n = nil, nil
                end
                triggerClientEvent(pl, "bugListSent", pl, "known", rows or {})
            end, p)
        elseif which == "triage" and isStaff(p) then
            local where = filter == "closed" and ("NOT " .. OPEN_SQL) or (filter == "all" and "1 = 1" or OPEN_SQL)
            local sql = "SELECT id, name, category, status, known, affected, staff_unread AS unread, has_shot,"
                .. " assignee_name, COALESCE(title_en, LEFT(COALESCE(text_en, text), 80)) AS summary,"
                .. " TIMESTAMPDIFF(MINUTE, created_at, NOW()) AS age FROM bug_reports WHERE "
                .. where
                .. " ORDER BY staff_unread DESC, updated_at DESC LIMIT "
                .. LIMITS.LIST_MAX
            db.query(sql, {}, function(rows, pl)
                for _, r in ipairs(rows or {}) do
                    clean(r)
                end
                triggerClientEvent(pl, "bugListSent", pl, "triage", rows or {})
            end, p)
        end
    end

    local MESSAGES_SQL = "SELECT kind, name, body, body_en, body_reporter, DATE_FORMAT(created_at, '%m-%d %H:%i')"
        .. " AS at FROM bug_messages WHERE bug_id = ? ORDER BY id"

    -- One report with its conversation: as staff see it ("triage") or as its reporter does ("mine"; a player who
    -- only joined a known issue gets its title and status lines, never the reporter's words).
    local function sendDetail(p, bugId, asStaff)
        local account = ctx.accountId(p)
        bugId = tonumber(bugId)
        if not account or not bugId then
            return
        end
        asStaff = asStaff == true and isStaff(p)
        local sql = "SELECT b.*, DATE_FORMAT(b.created_at, '%Y-%m-%d %H:%i') AS created, (SELECT COUNT(*) FROM"
            .. " bug_affected a WHERE a.bug_id = b.id AND a.account_id = ?) AS joined FROM bug_reports b WHERE b.id = ?"
        db.one(sql, { account, bugId }, function(b, pl)
            if not b then
                return refuse(pl, "NOT_FOUND")
            end
            clean(b)
            local mine = b.account_id == account
            if not asStaff and not mine and b.joined == 0 then
                return refuse(pl, "NOT_YOURS")
            end
            db.query(MESSAGES_SQL, { bugId }, function(messages)
                if not isElement(pl) then
                    return
                end
                messages = messages or {}
                for _, m in ipairs(messages) do
                    clean(m)
                end
                if asStaff then
                    b.context = fromJson(b.context)
                    b.title_i18n = nil
                    b.messages = messages
                    db.exec("UPDATE bug_reports SET staff_unread = 0 WHERE id = ? AND staff_unread = 1", { bugId })
                    return triggerClientEvent(pl, "bugDetailSent", pl, "triage", b)
                end
                local shown = {}
                for _, m in ipairs(messages) do
                    if m.kind == "status" or (mine and m.kind ~= "note") then
                        m.body_en = nil
                        shown[#shown + 1] = m
                    end
                end
                if mine and b.reporter_unread == 1 then
                    db.exec("UPDATE bug_reports SET reporter_unread = 0 WHERE id = ?", { bugId })
                end
                triggerClientEvent(pl, "bugDetailSent", pl, "mine", {
                    id = b.id,
                    category = b.category,
                    status = b.status,
                    created = b.created,
                    mine = mine,
                    closed = logic.CLOSED[b.status] == true,
                    text = mine and b.text or nil,
                    expected = mine and b.expected or nil,
                    steps = mine and b.steps or nil,
                    title = titleFor(b, ctx.lang(pl)),
                    messages = shown,
                })
            end)
        end, p)
    end

    -- Staff hear of a new report once its English is there (or the translator gave up).
    local function announce(b)
        local english = b.text_en and b.text_en ~= "" and b.text_en or b.text
        ctx.msgStaff(
            LIMITS.TRIAGE_LEVEL,
            " >  %s#FFFF00 reported bug %d (%s): %s",
            b.name,
            b.id,
            logic.CATEGORY_LABEL[b.category] or b.category,
            logic.cut(logic.oneLine(english), 100)
        )
        b.context = type(b.context) == "table" and b.context or fromJson(b.context)
        discord(logic.discordNew(b, getRealTime().timestamp))
    end

    local function openWindow(p, prefill)
        local account = ctx.accountId(p)
        if not account then
            return
        end
        takeShot(p)
        db.one("SELECT COUNT(*) AS n FROM bug_reports WHERE account_id = ?", { account }, function(r, pl)
            if isElement(pl) then
                triggerClientEvent(pl, "bugWindowShown", pl, {
                    level = ctx.level(pl),
                    first = (r and tonumber(r.n) or 0) == 0,
                    prefill = prefill ~= "" and logic.cut(prefill, LIMITS.TEXT_MAX) or nil,
                })
            end
        end, p)
    end

    net.handler("bugReportSubmitted", function(player, form, stats)
        local account = ctx.accountId(player)
        if not account or not state.ready then
            return
        end
        local f, code = logic.cleanForm(form)
        if not f then
            log.event("staff.bugReported", { player = player, ok = false, code = code })
            return triggerClientEvent(
                player,
                "bugReportAnswered",
                player,
                false,
                lang.textFor(player, logic.REFUSAL[code])
            )
        end
        local row = snapshot(player, stats)
        row.name, row.account_id, row.lang = getPlayerName(player), account, ctx.lang(player)
        row.category, row.text, row.expected, row.steps = f.category, f.text, f.expected, f.steps
        local exempt = ctx.level(player) >= LIMITS.EXEMPT_LEVEL and 1 or 0
        -- the client's own script errors of the last minutes go into the snapshot: game_log forgets them in 90 days
        local sql = "SELECT data FROM game_log WHERE account_id = ? AND kind = 'client.scriptError' AND at > NOW()"
            .. " - INTERVAL 10 MINUTE ORDER BY id DESC LIMIT 10"
        db.query(sql, { account }, function(errors, pl)
            local list = {}
            for _, e in ipairs(errors or {}) do
                local d = fromJson(e.data)
                if d then
                    list[#list + 1] = { msg = d.msg, file = d.file, line = d.line }
                end
            end
            row.context.errors = #list > 0 and list or nil
            local params = { json(row), LIMITS.REPORT_GAP_S, LIMITS.REPORTS_PER_DAY, exempt }
            db.call("bug_file", params, function(r)
                local ok = r and r.ok
                local bugId = ok and tonumber(r.payload.bug_id) or nil
                log.event("staff.bugReported", {
                    player = isElement(pl) and pl or row.name,
                    ok = ok and true or false,
                    code = not ok and (r and r.code or "DB_ERROR") or nil,
                    report_id = bugId,
                    category = row.category,
                })
                if not ok then
                    if isElement(pl) then
                        local text = lang.textFor(pl, logic.REFUSAL[r and r.code] or logic.REFUSAL.FAILED)
                        triggerClientEvent(pl, "bugReportAnswered", pl, false, text)
                    end
                    return
                end
                if isElement(pl) then
                    if f.attach then
                        attachShot(pl, bugId)
                    else
                        shots[pl] = nil
                    end
                    local text = lang.formatFor(pl, "Thank you! Your report is number %d. Replies show up here.", bugId)
                    triggerClientEvent(pl, "bugReportAnswered", pl, true, text, bugId)
                end
                translateReport(bugId, function(_, b)
                    if b then
                        announce(b)
                    end
                end)
            end)
        end, player)
    end, { rate = 1 })

    net.handler("bugListRequested", function(player, which, filter)
        if state.ready then
            sendList(player, tostring(which), tostring(filter or ""))
        end
    end, { rate = 4 })

    net.handler("bugDetailRequested", function(player, bugId, asStaff)
        if state.ready then
            sendDetail(player, bugId, asStaff)
        end
    end, { rate = 4 })

    -- A message in a report's conversation: the reporter's (translated to English for staff), a staff reply
    -- (written in English, translated to the reporter's language) or a staff note the player never sees.
    net.handler("bugMessagePosted", function(player, bugId, text, asStaff, note)
        local account = ctx.accountId(player)
        bugId = tonumber(bugId)
        if not account or not bugId or not state.ready then
            return
        end
        local staff = asStaff == true and isStaff(player)
        local body = logic.cut(text, LIMITS.MESSAGE_MAX)
        if body == "" then
            return refuse(player, "EMPTY")
        end
        local now = getTickCount()
        if not staff and lastMessage[player] and now - lastMessage[player] < LIMITS.MESSAGE_GAP_MS then
            return refuse(player, "SLOW_DOWN")
        end
        if not staff then
            lastMessage[player] = now
        end
        local kind = staff and (note == true and "note" or "staff") or "player"
        local name = getPlayerName(player)
        local params = { bugId, account, name, kind, staff and "en" or ctx.lang(player), body }
        db.call("bug_message_add", params, function(r, pl)
            local ok = r and r.ok
            log.event("staff.bugReplied", {
                player = isElement(pl) and pl or name,
                ok = ok and true or false,
                code = not ok and (r and r.code or "DB_ERROR") or nil,
                report_id = bugId,
                message_kind = kind,
            })
            if not ok then
                return isElement(pl) and refuse(pl, r and r.code or "FAILED")
            end
            local messageId, owner = tonumber(r.payload.message_id), tonumber(r.payload.owner)
            if isElement(pl) then
                sendDetail(pl, bugId, staff)
            end
            if kind == "player" then
                toEnglish({ body }, name, function(translated, en)
                    local english = translated and en[1] or body
                    if translated then
                        db.exec("UPDATE bug_messages SET body_en = ? WHERE id = ?", { english, messageId })
                    end
                    discord(logic.discordMessage(bugId, name, false, english))
                    forumMessage(bugId, logic.forumMessageLine(name, false, english))
                end)
            elseif kind == "staff" then
                discord(logic.discordMessage(bugId, name, true, body))
                forumMessage(bugId, logic.forumMessageLine(name, true, body))
                deliverStaffReply(bugId, messageId, owner, r.payload.lang, body, name)
            end
        end, player)
    end, { rate = 2 })

    net.handler("bugJoined", function(player, bugId, stats)
        local account = ctx.accountId(player)
        bugId = tonumber(bugId)
        if not account or not bugId or not state.ready then
            return
        end
        local row = snapshot(player, stats)
        db.call("bug_me_too", { bugId, account, json(row) }, function(r, pl)
            local ok = r and r.ok
            log.event("staff.bugJoined", {
                player = isElement(pl) and pl or nil,
                ok = ok and true or false,
                code = not ok and (r and r.code or "DB_ERROR") or nil,
                report_id = bugId,
            })
            if not isElement(pl) then
                return
            end
            if not ok then
                return refuse(pl, r and r.code or "FAILED")
            end
            answer(pl, lang.textFor(pl, "Noted, thank you. You will find this issue under My reports."))
            sendList(pl, "known")
            local affected = tonumber(r.payload.affected) or 0
            if affected == 3 or affected == 5 or affected == 10 or affected == 25 then
                discord(string.format(":beetle: **Bug #%d** now affects **%d** players", bugId, affected))
            end
        end, player)
    end, { rate = 1 })

    -- Triage: what staff do to a report. Every action checks the level again, logs, and sends the report back.
    local actions = {}

    function actions.status(p, bugId, arg)
        local status = type(arg) == "table" and tostring(arg.status) or ""
        local other = type(arg) == "table" and tonumber(arg.duplicateOf) or nil
        if not logic.has(logic.STATUSES, status) then
            return
        end
        setStatus(bugId, ctx.accountId(p), getPlayerName(p), status, other, function(r)
            local pl = p
            if not (r and r.ok) then
                local why = r and r.code == "BAD_DUPLICATE" and "Give the number of the report it duplicates."
                    or (r and r.code == "SAME" and "It already has that status." or "That could not be saved.")
                return answer(pl, why, true)
            end
            local details = string.format("bug %d: %s -> %s", bugId, tostring(r.payload.old), status)
            ctx.log(pl, "bug_status", r.payload.owner_name, tonumber(r.payload.owner), details)
            answer(pl, "Status set.")
            if isElement(pl) then
                sendDetail(pl, bugId, true)
            end
        end)
    end

    function actions.assign(p, bugId)
        local account, name = ctx.accountId(p), getPlayerName(p)
        local sql = "UPDATE bug_reports SET assignee_name = IF(assignee_account_id <=> ?, NULL, ?),"
            .. " assignee_account_id = IF(assignee_account_id <=> ?, NULL, ?) WHERE id = ?"
        db.exec(sql, { account, name, account, account, bugId }, function(ok, pl)
            if ok then
                ctx.log(pl, "bug_assign", nil, nil, "bug " .. bugId)
                sendDetail(pl, bugId, true)
            end
        end, p)
    end

    -- arg: the short English title players read in Known issues; empty takes the report off that list
    function actions.known(p, bugId, arg)
        local title = logic.cut(arg, LIMITS.TITLE_MAX)
        local sql = "UPDATE bug_reports SET known = ?, title_en = ?, title_i18n = NULL WHERE id = ?"
        db.exec(sql, { title ~= "" and 1 or 0, title ~= "" and title or nil, bugId, n = 3 }, function(ok, pl)
            if not ok then
                return answer(pl, "That could not be saved.", true)
            end
            ctx.log(pl, "bug_known", nil, nil, string.format("bug %d: %s", bugId, title ~= "" and title or "(off)"))
            answer(pl, title ~= "" and "Listed under Known issues." or "Taken off Known issues.")
            sendDetail(pl, bugId, true)
            syncForum(bugId) -- the forum post takes the title
            if title ~= "" then
                translate(title, TITLE_LANGS, "staff", function(translated, _, t)
                    if translated and next(t) then
                        db.exec("UPDATE bug_reports SET title_i18n = ? WHERE id = ? AND title_en = ?", {
                            json(t),
                            bugId,
                            title,
                        })
                    end
                end)
            end
        end, p)
    end

    function actions.teleport(p, bugId)
        if not state.duty[p] and ctx.level(p) < ctx.logic.MAX_LEVEL then
            return answer(p, "Go on duty (/duty) to teleport to a report.", true)
        end
        db.one("SELECT x, y, z, interior, dimension FROM bug_reports WHERE id = ?", { bugId }, function(r, pl)
            if not r or not r.x then
                return answer(pl, "That report has no position.", true)
            end
            local vehicle = getPedOccupiedVehicle(pl)
            if vehicle then
                removePedFromVehicle(pl)
            end
            ctx.teleportGrace(pl)
            setElementInterior(pl, tonumber(r.interior) or 0)
            setElementDimension(pl, tonumber(r.dimension) or 0)
            setElementPosition(pl, r.x, r.y, r.z + 1)
            ctx.log(pl, "bug_goto", nil, nil, "bug " .. bugId)
            answer(pl, "Teleported to where it was reported.")
        end, p)
    end

    function actions.shot(p, bugId)
        local path = SHOT_DIR .. bugId .. ".jpg"
        if not fileExists(path) then
            return answer(p, "That report has no screenshot.", true)
        end
        local f = fileOpen(path, true)
        local data = fileRead(f, fileGetSize(f))
        fileClose(f)
        triggerLatentClientEvent(p, "bugShotSent", 400000, false, p, bugId, data)
        answer(p, "Sending the screenshot...")
    end

    -- what the game log holds about the reporter in the minutes before the report
    function actions.activity(p, bugId)
        local sql = "SELECT DATE_FORMAT(g.at, '%H:%i:%s') AS at, g.kind, g.data FROM bug_reports b JOIN game_log g"
            .. " ON g.account_id = b.account_id AND g.at BETWEEN b.created_at - INTERVAL 3 MINUTE AND b.created_at"
            .. " + INTERVAL 5 SECOND WHERE b.id = ? ORDER BY g.id DESC LIMIT 80"
        db.query(sql, { bugId }, function(rows, pl)
            if not rows or #rows == 0 then
                return answer(pl, "The game log has nothing from those minutes.", true)
            end
            local lines = {}
            for i = #rows, 1, -1 do
                local r = rows[i]
                lines[#lines + 1] = string.format("%s  %s  %s", r.at, r.kind, tostring(r.data or ""):sub(1, 220))
            end
            try(function()
                return exports.ui:showInfo(pl, {
                    title = string.format("Bug %d: the 3 minutes before", bugId),
                    text = table.concat(lines, "\n"),
                })
            end)
        end, p)
    end

    function actions.translate(p, bugId)
        translateReport(bugId, function(ok)
            answer(p, ok and "Translated." or "The translator did not answer.", not ok)
            if ok and isElement(p) then
                sendDetail(p, bugId, true)
            end
        end)
    end

    net.handler("bugTriageActionIssued", function(player, bugId, action, arg)
        bugId = tonumber(bugId)
        local fn = actions[tostring(action)]
        if fn and bugId and state.ready and isStaff(player) then
            fn(player, bugId, arg)
        end
    end, { rate = 3 })

    -- What the Discord forum sends back: the thread of a post just made, a member's message in a bug's thread (a
    -- staff role's reaches the reporter as a staff reply, anyone else's is a note for staff), a tag set by hand.
    addEventHandler("discordBugPacketReceived", root, function(packet, payload)
        if not state.ready or type(payload) ~= "table" then
            return
        end
        local thread = tostring(payload.thread or "")
        if not thread:match("^%d+$") then
            return
        end
        if packet == "bug.posted" then
            local id = tonumber(payload.id)
            if id then
                db.exec("UPDATE bug_reports SET discord_thread = ? WHERE id = ?", { thread, id })
            end
            return
        end
        db.one("SELECT id, status FROM bug_reports WHERE discord_thread = ?", { thread }, function(b)
            if packet == "bug.opened" then
                -- a post a member wrote on Discord becomes a report (no game account, so no snapshot)
                local author, title = logic.cut(payload.author, 24), logic.cut(payload.title, LIMITS.TITLE_MAX)
                local text = logic.cut(payload.text, 2000)
                text = text ~= "" and text or title
                if b or author == "" or text == "" then
                    return
                end
                local sql = "INSERT INTO bug_reports (name, category, status, text, title_en, discord_thread)"
                    .. " VALUES (?, 'other', 'new', ?, ?, ?)"
                return db.exec(sql, { author, text, title ~= "" and title or nil, thread, n = 4 }, function(ok)
                    if not ok then
                        return
                    end
                    db.one("SELECT id FROM bug_reports WHERE discord_thread = ?", { thread }, function(row)
                        local bugId = row and tonumber(row.id)
                        if not bugId then
                            return
                        end
                        log.event("staff.bugReported", { author = author, report_id = bugId, via = "discord" })
                        translateReport(bugId, function(_, report)
                            if report then
                                announce(report)
                            end
                        end)
                    end)
                end)
            end
            if not b then
                return
            end
            local bugId = tonumber(b.id)
            if packet == "bug.reply" then
                local author, text = logic.cut(payload.author, 24), logic.cut(payload.text, LIMITS.MESSAGE_MAX)
                if author == "" or text == "" then
                    return
                end
                local kind = payload.staff == true and "staff" or "note"
                local body = kind == "staff" and text or ("[Discord] " .. text)
                db.call("bug_message_add", { bugId, nil, author, kind, "en", body, n = 6 }, function(r)
                    local ok = r and r.ok
                    log.event("staff.bugReplied", {
                        author = author,
                        ok = ok and true or false,
                        code = not ok and (r and r.code or "DB_ERROR") or nil,
                        report_id = bugId,
                        message_kind = kind,
                        via = "discord",
                    })
                    if ok and kind == "staff" then
                        local messageId, owner = tonumber(r.payload.message_id), tonumber(r.payload.owner)
                        deliverStaffReply(bugId, messageId, owner, r.payload.lang, body, author)
                    end
                end)
            elseif packet == "bug.tagged" then
                local tag = tostring(payload.tag)
                local status = logic.TAG_STATUS[tag]
                if not status or logic.FORUM_TAG[b.status] == tag then
                    return
                end
                setStatus(bugId, nil, "Discord", status, nil, function(r)
                    if r and r.ok then
                        local old = tostring(r.payload.old)
                        local details = string.format("bug %d: %s -> %s (Discord tag)", bugId, old, status)
                        ctx.log(nil, "bug_status", r.payload.owner_name, tonumber(r.payload.owner), details)
                    end
                end)
            end
        end)
    end)

    -- a forum post the relay never answered for can be asked for again
    setTimer(function()
        if state.ready then
            db.exec("UPDATE bug_reports SET discord_thread = NULL WHERE discord_thread = 'pending'", {})
        end
    end, 30000, 1)

    -- updates that arrived while the reporter was away
    addEventHandler("playerAuthenticated", root, function()
        local p = source
        setTimer(function()
            local account = isElement(p) and ctx.accountId(p)
            if not account or not state.ready then
                return
            end
            local sql = "SELECT COUNT(*) AS n FROM bug_reports WHERE account_id = ? AND reporter_unread = 1"
            db.one(sql, { account }, function(r, pl)
                local n = r and tonumber(r.n) or 0
                if n > 0 and isElement(pl) then
                    local text = lang.formatFor(pl, "Your bug reports have %d update(s). Type /bug to read them.", n)
                    try(function()
                        return exports.ui:showTip(pl, text, false, 10000, true)
                    end)
                end
            end, p)
        end, 20000, 1)
    end)

    addEventHandler("onPlayerQuit", root, function()
        shots[source] = nil
        lastMessage[source] = nil
    end)

    -- /bug opens the window. Staff may also type "/bug <id> <status> [duplicate of]" or "/bug <id> translate",
    -- which is all the server console can do with it.
    ctx.command({
        name = "bug",
        level = 0,
        usage = "/bug [what happened]  |  staff: /bug <id> <status> [duplicate of] or /bug <id> translate",
        help = "Report a bug, follow your reports, see the known issues (staff: triage)",
        fn = function(p, args)
            local bugId, action = tonumber(args[1]), tostring(args[2] or ""):lower()
            if bugId and isStaff(p) and (action == "translate" or logic.has(logic.STATUSES, action)) then
                if action == "translate" then
                    return translateReport(bugId, function(ok)
                        ctx.say(p, " >  Bug %d: %s", bugId, ok and "translated." or "the translator did not answer.")
                    end)
                end
                return setStatus(bugId, ctx.accountId(p), ctx.name(p), action, tonumber(args[3]), function(r)
                    if not (r and r.ok) then
                        return ctx.say(p, " >  Bug %d: not changed (%s).", bugId, r and r.code or "DB_ERROR")
                    end
                    local details = string.format("bug %d: %s -> %s", bugId, tostring(r.payload.old), action)
                    ctx.log(p, "bug_status", r.payload.owner_name, tonumber(r.payload.owner), details)
                    ctx.say(p, " >  Bug %d is now %s.", bugId, logic.STATUS_LABEL[action])
                end)
            end
            if getElementType(p) ~= "player" then
                return ctx.say(p, " >  bug <id> <status> [duplicate of]  |  bug <id> translate")
            end
            openWindow(p, logic.trim(table.concat(args, " ")))
        end,
    })

    return {}
end
