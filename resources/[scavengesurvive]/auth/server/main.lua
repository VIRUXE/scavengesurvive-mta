local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local util = loadstring(exports.lib:getModule("util"), "=lib/util.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local function loadFile(path)
    local f = assert(fileOpen(path, true), "auth: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=auth/" .. path))()
end
local accountsModule = loadFile("server/accounts.lua")
local access = loadFile("shared/logic/access.lua")
local prompts = loadFile("shared/logic/prompt.lua")
local rules = loadFile("shared/logic/rules.lua")
local emailLogic = loadFile("shared/logic/email.lua")

local session = {} -- player -> account table
local pending = {} -- player -> true while a login/register request is in flight
local changing = {} -- player -> true while a /changepass request is in flight
local checking = {} -- player -> true while the join-time ban lookup is in flight
local wantsPrompt = {} -- player -> true when the client was ready before the ban lookup finished
local blocked = {} -- player -> true once a ban (or the whitelist) kicked them
local promptMode = {} -- player -> "language" | "login" | "register" while a dialog is up
local promptLang = {} -- player -> language of the dialog texts (the account's, "en" for a new name)
local chosenLang = {} -- player -> code picked in the language window, saved on the account once they are in
-- The account's language on the player element, synced to that player's own client only: clients show item names
-- and other display names in it (lib's lang module reads it).
local LANG_KEY = "auth.lang"
-- Server-only state on the existing connection: survives resource reloads, disappears on disconnect.
local SESSION_KEY = "auth.session"
-- Server-only flag, same lifetime: the join line went out, so a re-prompt (auth restart) does not announce twice.
local ANNOUNCED_KEY = "auth.joinAnnounced"
local resumedCountdowns = {} -- player -> original whitelist deadline
local whitelistEnabled = false
local whitelistAuto = false
local autoIpLogin = false
local whitelistKickS = access.WHITELIST_KICK_S
local countdown = {} -- player -> { timer, ends } while a player not listed waits for the whitelist kick
local accounts
local finish -- defined after prompt, which calls it for an auto-login
local warnedNoDb = false
local joinedAt = {} -- player -> tick of onPlayerJoin, for session.left's duration_s
-- player -> { account, isNew, method, email, code, expires, wrong, sends, lastSend, busy } while an authenticated
-- player confirms an email address before admit; the code lives only here (never logged, never in the DB)
local confirming = {}

-- Clear protection left by the previous auth version during the first upgrade to session restoration.
local REAUTH_KEY = "auth.reauthProtection"
local function finishReauth(player)
    local previous = getElementData(player, REAUTH_KEY)
    if type(previous) == "table" then
        local staff = getResourceFromName("staff")
        local staffFrozen = staff and getResourceState(staff) == "running" and exports.staff:isFrozen(player)
        setElementFrozen(player, previous.frozen == true or staffFrozen == true)
        setElementData(player, REAUTH_KEY, false, "broadcast", "deny")
    end
end

local function saveSession(player)
    local account = session[player]
    if account and not blocked[player] then
        local cd = countdown[player]
        local ends = cd and cd.ends or resumedCountdowns[player]
        setElementData(player, SESSION_KEY, { account = account, whitelistEnds = ends }, "local", "deny")
    end
end

local function kickLater(player, reason)
    blocked[player] = true
    setElementData(player, SESSION_KEY, { kickReason = reason }, "local", "deny")
    setTimer(function(p, r)
        if isElement(p) then
            kickPlayer(p, r)
        end
    end, 1000, 1, player, reason)
end

local function t(player, key, ...)
    return exports.data:t(promptLang[player] or "en", key, ...)
end

-- Whitelist countdown (upstream whitelist.pwn): one timer per player, the client counts the seconds down itself.
local function stopCountdown(player, quiet)
    resumedCountdowns[player] = nil
    local cd = countdown[player]
    if not cd then
        return
    end
    countdown[player] = nil
    if isTimer(cd.timer) then
        killTimer(cd.timer)
    end
    if not quiet and isElement(player) then
        triggerClientEvent(player, "whitelistCountdownChanged", player, false)
    end
end

local function startCountdown(player)
    local account = session[player]
    if countdown[player] or not account or account.adminLevel > 0 then
        return
    end
    local ends = resumedCountdowns[player] or (getTickCount() + whitelistKickS * 1000)
    resumedCountdowns[player] = nil
    local remaining = math.max(50, ends - getTickCount())
    local timer = setTimer(function()
        countdown[player] = nil
        if not isElement(player) or not whitelistEnabled then
            return
        end
        outputChatBox(t(player, "WHITELISTAC"), player, 255, 255, 0, true)
        outputChatBox(t(player, "WHITELISTNO"), player, 255, 255, 0, true)
        log.event("session.kicked", {
            player = player,
            account_id = account.id,
            reason = "whitelistCountdown",
            msg = account.name .. " kicked: not whitelisted after the countdown",
        })
        kickLater(player, lang.textFor(player, "Not in whitelist"))
    end, remaining, 1)
    countdown[player] = { timer = timer, ends = ends }
    triggerClientEvent(player, "whitelistCountdownChanged", player, math.ceil(remaining / 1000))
end

-- The whitelist just turned on: every logged-in player who is neither staff nor listed starts a countdown.
local function startCountdowns()
    local candidates, names = {}, {}
    for p, account in pairs(session) do
        if account.adminLevel == 0 and not countdown[p] then
            candidates[#candidates + 1] = { key = p, name = account.name, adminLevel = account.adminLevel }
            names[#names + 1] = account.name
        end
    end
    if #names == 0 then
        return
    end
    db.query(access.listedSql(#names), names, function(rows)
        if not whitelistEnabled or rows == false then
            return
        end
        local listed = {}
        for _, r in ipairs(rows) do
            listed[string.lower(r.name)] = true
        end
        local targets = access.countdownTargets(candidates, listed)
        for _, p in ipairs(targets) do
            if isElement(p) then
                startCountdown(p)
            end
        end
        log.event("session.whitelistCountdownStarted", {
            players = #targets,
            kick_s = whitelistKickS,
            msg = string.format("whitelist on: %d player(s) not listed get %d s", #targets, whitelistKickS),
        })
    end)
end

local function setWhitelist(flag, auto, staffOnline)
    if flag == whitelistEnabled then
        return
    end
    whitelistEnabled = flag
    if not staffOnline then
        staffOnline = 0
        for _, account in pairs(session) do
            if account.adminLevel >= access.AUTO_WHITELIST_LEVEL then
                staffOnline = staffOnline + 1
            end
        end
    end
    log.event("session.whitelistToggled", {
        on = flag,
        auto = auto == true,
        staff_online = staffOnline,
        msg = "whitelist " .. (flag and "on" or "off"),
    })
    if flag then
        return startCountdowns()
    end
    for p in pairs(countdown) do
        stopCountdown(p)
    end
end

-- Whitelist auto mode: recount level 2+ staff in session (minus a leaving player) and flip the switch.
local function applyAutoWhitelist(leaving, announceTo)
    local staffOnline = 0
    for p, account in pairs(session) do
        if p ~= leaving and account.adminLevel >= access.AUTO_WHITELIST_LEVEL then
            staffOnline = staffOnline + 1
        end
    end
    local nextState = access.autoWhitelist(whitelistAuto, whitelistEnabled, staffOnline)
    if nextState == nil then
        return
    end
    setWhitelist(nextState, true, staffOnline)
    if not nextState and isElement(announceTo) then
        outputChatBox(
            " >  " .. lang.textFor(announceTo, "Auto-whitelist: Deactivated the whitelist."),
            announceTo,
            255,
            255,
            0
        )
    end
end

-- Ban check on join (upstream BanCheck in OnPlayerConnect): name, IP or serial; the prompt waits for the answer.
local function checkBan(player)
    if not accounts then
        return
    end
    checking[player] = true
    db.one(access.BAN_SQL, { getPlayerName(player), getPlayerIP(player), getPlayerSerial(player) }, function(row, p)
        checking[p] = nil
        if not isElement(p) then
            return
        end
        if row then
            for _, line in
                ipairs(access.banLines(row, function(fmt, ...)
                    return lang.formatFor(p, fmt, ...)
                end, lang.textFor(p, "Never")))
            do
                outputChatBox(line, p, 255, 80, 80)
            end
            log.event("session.refused", {
                player = p,
                reason = "banned",
                ban_id = row.id,
                ban_reason = tostring(row.reason),
                msg = getPlayerName(p) .. " refused: banned",
            })
            db.exec("UPDATE bans SET ip = ?, serial = ? WHERE id = ? AND name = ?", {
                getPlayerIP(p),
                getPlayerSerial(p),
                row.id,
                getPlayerName(p),
            })
            return kickLater(p, lang.formatFor(p, "Banned: %s", tostring(row.reason)))
        end
        if wantsPrompt[p] then
            wantsPrompt[p] = nil
            prompt(p)
        end
    end, player)
end

addEventHandler("onResourceStart", resourceRoot, function()
    local now = getRealTime()
    math.randomseed((now.timestamp * 1000 + getTickCount()) % 2147483647)
    -- Restore trusted sessions synchronously, before client readiness can cause a login prompt.
    -- Do not call admit: these connections are already admitted and their characters are still loaded.
    for _, p in ipairs(getElementsByType("player")) do
        local saved = getElementData(p, SESSION_KEY)
        if type(saved) == "table" and type(saved.kickReason) == "string" then
            kickLater(p, saved.kickReason)
        elseif type(saved) == "table" and type(saved.account) == "table" and type(saved.account.id) == "number" then
            session[p] = saved.account
            log.event("session.authenticated", {
                player = p,
                account_id = saved.account.id,
                method = "restored",
            })
            promptLang[p] = saved.account.lang or "en"
            resumedCountdowns[p] = tonumber(saved.whitelistEnds)
            setElementData(p, LANG_KEY, saved.account.lang or "en", "broadcast", "deny")
            finishReauth(p)
        else
            setElementData(p, SESSION_KEY, false, "local", "deny")
        end
    end
    if not db.connect("auth") then
        return
    end
    accounts = accountsModule.new({
        db = db,
        hash = function(pw, cb)
            passwordHash(pw, "bcrypt", { cost = 10 }, cb)
        end,
        verify = function(pw, hash, cb)
            passwordVerify(pw, hash, {}, cb)
        end,
        serial = function(p)
            return getPlayerSerial(p)
        end,
        ip = function(p)
            return getPlayerIP(p)
        end,
        present = isElement,
    })
    db.settings(function(map)
        whitelistEnabled = access.whitelistEnabledFromSetting(map["server.whitelist"])
        whitelistAuto = access.whitelistEnabledFromSetting(map["server.whitelist_auto"])
        autoIpLogin = access.whitelistEnabledFromSetting(map["player.auto_ip_login"])
        whitelistKickS = access.whitelistKickSeconds(map["server.whitelist_kick_s"])
        applyAutoWhitelist()
        if whitelistEnabled then
            startCountdowns()
        end
    end)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for p in pairs(session) do
        if isElement(p) then
            saveSession(p)
        end
    end
end)

addEventHandler("onPlayerJoin", root, function()
    joinedAt[source] = getTickCount()
    log.event("session.joined", {
        player = source,
        serial = getPlayerSerial(source),
        ip = getPlayerIP(source),
        version = getPlayerVersion(source) or nil,
    })
    setElementData(source, SESSION_KEY, false, "local", "deny")
    setElementData(source, ANNOUNCED_KEY, false, "local", "deny")
    checkBan(source)
end)

-- Download time: from onPlayerJoin until every running resource has started on that client (onPlayerResourceStart
-- fires for server-only resources too, checked 2026-12-02). Kept on the player for the Discord join line and logged as
-- session.loaded.
local LOAD_KEY = "auth.loadS"
local started = {} -- player -> { [resource] = true } until the download finished
local function loadFinished(player)
    for _, res in ipairs(getResources()) do
        if not started[player][res] and getResourceState(res) == "running" then
            return false
        end
    end
    return true
end

addEventHandler("onPlayerJoin", root, function()
    setElementData(source, LOAD_KEY, false, "local", "deny")
    started[source] = {}
end)

addEventHandler("onPlayerResourceStart", root, function(res)
    local mine = started[source]
    if not mine then
        return
    end
    mine[res] = true
    if not loadFinished(source) then
        return
    end
    started[source] = nil
    local joined = joinedAt[source]
    if joined then
        local secs = math.floor((getTickCount() - joined) / 1000)
        setElementData(source, LOAD_KEY, secs, "local", "deny")
        log.event("session.loaded", { player = source, load_s = secs })
    end
end)

addEventHandler("onPlayerQuit", root, function()
    if started[source] and joinedAt[source] then
        log.event("session.loadAbandoned", {
            player = source,
            after_s = math.floor((getTickCount() - joinedAt[source]) / 1000),
        })
    end
    started[source] = nil
end)

-- An English text of shared/logic/email.lua in the dialog language: lang.textFor reads the session's language,
-- which only exists after admit.
local function trFor(player)
    local code = promptLang[player] or "en"
    return function(s)
        return exports.data:translate(code, s) or s
    end
end

-- The upstream dialog for the mode: title and body in the player's language, the client adds Accept / Leave. The
-- register dialog adds that a valid email address comes next.
local function showDialog(player, mode, attempts)
    promptMode[player] = mode
    local d = prompts.dialog(mode, getPlayerName(player), attempts)
    local title = t(player, d.titleKey)
    local body = t(player, d.bodyKey, unpack(d.args))
    if mode == "register" then
        body = body .. "\n\n#FFD700" .. trFor(player)(emailLogic.TEXTS.registerNote)
    end
    triggerClientEvent(player, "authPromptShown", player, mode, title, body)
end

-- Leave button, or the fifth wrong password: the player is kicked (upstream Kick).
local function leave(player)
    local mode = promptMode[player]
    promptMode[player] = nil
    log.event("session.kicked", {
        player = player,
        reason = "dialogLeft",
        mode = mode,
        msg = getPlayerName(player) .. " left the " .. tostring(mode) .. " dialog",
    })
    local why
    if mode == "email" or mode == "code" then
        why = trFor(player)(emailLogic.TEXTS.leftReason)
    elseif mode == "register" then
        why = lang.textFor(player, "Left without registering")
    else
        why = lang.textFor(player, "Left without logging in")
    end
    kickLater(player, why)
end

local function isLanguage(code)
    for _, c in ipairs(exports.data:languages()) do
        if c == code then
            return true
        end
    end
    return false
end

-- Whoever has no language on their account (a new name, or one that never picked) chooses one before any dialog.
local function offerLanguage(player)
    promptMode[player] = "language"
    triggerClientEvent(player, "authLanguageOffered", player, exports.data:languages())
end

-- The join line (chat, Discord) waits until the player is admitted (login or registration passed). Once per
-- connection.
local function announceJoin(player, code)
    if getElementData(player, ANNOUNCED_KEY) == true then
        return
    end
    setElementData(player, ANNOUNCED_KEY, true, "local", "deny")
    triggerEvent("playerJoinAnnounced", player, code)
end

function prompt(player)
    if not accounts then
        if not warnedNoDb then
            warnedNoDb = true
            util.log("auth", "warn", "database unavailable; players cannot authenticate")
        end
        return
    end
    if blocked[player] then
        return
    end
    if checking[player] then
        wantsPrompt[player] = true
        return
    end
    accounts.lookup(getPlayerName(player), function(row)
        if not isElement(player) or blocked[player] then
            return
        end
        if row == false then
            log.event("session.kicked", { player = player, reason = "accountLoadFailed" })
            return kickLater(player, lang.textFor(player, "Account load failed"))
        end
        if row and row.active == 0 then
            log.event("session.refused", {
                player = player,
                account_id = row.id,
                reason = "inactive",
                msg = getPlayerName(player) .. " refused: account inactive",
            })
            return kickLater(player, lang.textFor(player, "Account inactive"))
        end
        if not chosenLang[player] and not (row and row.lang) then
            return offerLanguage(player)
        end
        promptLang[player] = chosenLang[player] or row.lang
        if access.autoLoginAllowed(autoIpLogin, row, getPlayerIP(player), getPlayerSerial(player)) then
            pending[player] = true
            return accounts.loginTrusted(player, row, function(ok, code, account)
                finish(player, ok, code, account, nil, false, "autologin")
            end)
        end
        showDialog(player, row and "login" or "register")
    end)
end

-- MTA drops a client event the client has not added yet, so the prompt waits until auth's client
-- scripts run on that player: onPlayerResourceStart fires then, on join and again for every
-- connected player when auth restarts.
addEventHandler("onPlayerResourceStart", root, function(res)
    if res ~= getThisResource() then
        return
    end
    if not session[source] then
        return prompt(source)
    end
    local cd = countdown[source]
    if cd then
        local left = math.ceil((cd.ends - getTickCount()) / 1000)
        triggerClientEvent(source, "whitelistCountdownChanged", source, left)
    end
end)

-- one session per account: a client that renamed itself (/nick) keeps its session, so a second client joining
-- under the account's name must not load and control the same character. True when it kicked the player.
local function refuseIfOnline(player, account)
    for other, held in pairs(session) do
        if other ~= player and held.id == account.id then
            log.event("session.refused", {
                player = player,
                account_id = account.id,
                reason = "alreadyOnline",
                target = other,
                msg = account.name .. " refused: account already online as " .. getPlayerName(other),
            })
            kickLater(player, lang.textFor(player, "Account already online"))
            return true
        end
    end
    return false
end

local function admit(player, account, isNew, method)
    if refuseIfOnline(player, account) then
        return
    end
    if chosenLang[player] and not account.langChosen then
        account.lang = chosenLang[player]
        account.langChosen = true
        db.exec("UPDATE accounts SET lang = ? WHERE id = ?", { account.lang, account.id })
        log.event("session.languageSet", {
            player = player,
            account_id = account.id,
            lang = account.lang,
            via = "dialog",
        })
    end
    session[player] = account
    saveSession(player)
    setElementData(player, LANG_KEY, account.lang or "en", "broadcast", "deny")
    promptMode[player] = nil
    applyAutoWhitelist(nil, player)
    local sql = "INSERT INTO connection_log (account_id, name, serial, ip) VALUES (?, ?, ?, ?)"
    db.exec(sql, { account.id, account.name, getPlayerSerial(player), getPlayerIP(player) })
    if isNew then
        triggerClientEvent(player, "authWelcomeShown", player)
    end
    log.event("session.authenticated", {
        player = player,
        account_id = account.id,
        method = method,
        is_new = isNew == true,
        msg = account.name .. " authenticated as account " .. account.id,
    })
    announceJoin(player, account.lang or promptLang[player] or "en")
    triggerEvent("playerAuthenticated", player, account.id)
    finishReauth(player)
end

-- Email confirmation (shared/logic/email.lua): between a successful login or registration and admit, an account
-- without a confirmed address types one, gets a 6-digit code mailed (a row in email_outbox, sent by ops/mailer) and
-- types it back. Applies to every account, staff included.
local function showEmailDialog(player, kind, note)
    local c = confirming[player]
    promptMode[player] = kind
    local title, body = emailLogic.dialog(kind, c and c.email, note, trFor(player))
    triggerClientEvent(player, "authPromptShown", player, kind, title, body, "input")
end

local function newCode(player)
    local mix = hash(
        "sha256",
        table.concat({
            tostring(math.random(0, 2147483646)),
            tostring(getTickCount()),
            tostring(getRealTime().timestamp),
            getPlayerSerial(player) or "",
            tostring(math.random(0, 2147483646)),
        }, "|")
    )
    return emailLogic.formatCode(tonumber(mix:sub(1, 8), 16))
end

-- Mails a new code to c.email; force skips the resend cooldown (a new address, a void code). False when it did not
-- (the cooldown dialog is up, or the player was kicked for asking too often).
local function sendCode(player, force)
    local c = confirming[player]
    local now = getTickCount()
    local ok, why, wait = emailLogic.canSend(c, now, force)
    if not ok then
        if why == "LIMIT" then
            log.event("session.kicked", {
                player = player,
                account_id = c.account.id,
                reason = "emailSendLimit",
                sends = c.sends,
                msg = c.account.name .. " kicked: too many confirmation emails",
            })
            kickLater(player, trFor(player)(emailLogic.TEXTS.limitReason))
        else
            showEmailDialog(player, "code", { "COOLDOWN", wait })
        end
        return false
    end
    c.code, c.expires, c.wrong = newCode(player), now + emailLogic.CODE_TTL_MS, 0
    c.sends, c.lastSend = (c.sends or 0) + 1, now
    local subject, body = emailLogic.message(c.account.name, c.code, trFor(player))
    local sql = "INSERT INTO email_outbox (account_id, to_addr, subject, body) VALUES (?, ?, ?, ?)"
    local sentCode = c.code
    db.exec(sql, { c.account.id, c.email, subject, body }, function(inserted)
        if inserted or confirming[player] ~= c or c.code ~= sentCode then
            return
        end
        -- nothing was queued: let the player ask again at once
        c.code, c.lastSend = nil, nil
        c.sends = c.sends - 1
        if isElement(player) then
            showEmailDialog(player, "code", { "DB_ERROR" })
        end
    end)
    log.event("session.emailCodeSent", {
        player = player,
        account_id = c.account.id,
        email = c.email,
        sends = c.sends,
    })
    return true
end

-- A new address typed in the email or the code dialog (kind = the dialog to reprompt in).
local function setEmail(player, addr, kind)
    local c = confirming[player]
    local valid, reason = emailLogic.validate(addr)
    if not valid then
        log.event("session.emailSubmitted", { player = player, account_id = c.account.id, ok = false, code = reason })
        return showEmailDialog(player, kind, { reason })
    end
    c.busy = true
    db.one(emailLogic.TAKEN_SQL, { addr, c.account.id }, function(row)
        c.busy = nil
        if not isElement(player) or confirming[player] ~= c then
            return
        end
        if row == false then
            return showEmailDialog(player, kind, { "DB_ERROR" })
        end
        if (tonumber(row and row.n) or 0) >= emailLogic.MAX_ACCOUNTS then
            log.event("session.emailSubmitted", {
                player = player,
                account_id = c.account.id,
                ok = false,
                code = "TAKEN",
                email = addr,
            })
            return showEmailDialog(player, kind, { "TAKEN" })
        end
        c.email, c.code = addr, nil
        c.account.email = addr
        -- kept unconfirmed on the account, so the next login goes straight to a code for it
        db.exec("UPDATE accounts SET email = ?, email_verified_at = NULL WHERE id = ?", { addr, c.account.id })
        log.event("session.emailSubmitted", { player = player, account_id = c.account.id, ok = true, email = addr })
        if sendCode(player, true) then
            showEmailDialog(player, "code")
        end
    end)
end

local function startConfirm(player, account, isNew, method)
    local c = { account = account, isNew = isNew, method = method, sends = 0, wrong = 0 }
    confirming[player] = c
    log.event("session.emailRequired", {
        player = player,
        account_id = account.id,
        has_email = account.email ~= nil,
        is_new = isNew == true,
    })
    if account.email then
        c.email = account.email
        if sendCode(player, true) then
            showEmailDialog(player, "code")
        end
    else
        showEmailDialog(player, "email")
    end
end

-- admit, once the account has a confirmed email address
local function gate(player, account, isNew, method)
    if account.emailVerified then
        return admit(player, account, isNew, method)
    end
    if refuseIfOnline(player, account) then
        return
    end
    startConfirm(player, account, isNew, method)
end

local function confirmCode(player, c)
    c.busy = true
    local id = c.account.id
    db.exec(emailLogic.CONFIRM_SQL, { c.email, id, c.email, id }, function(ok, _, affected)
        c.busy = nil
        if not isElement(player) or confirming[player] ~= c or blocked[player] then
            return
        end
        if not ok then
            return showEmailDialog(player, "code", { "DB_ERROR" })
        end
        if (tonumber(affected) or 0) < 1 then
            -- MAX_ACCOUNTS other accounts confirmed this address while the code was on its way
            log.event("session.emailVerified", { player = player, account_id = id, ok = false, code = "TAKEN" })
            c.email, c.code = nil, nil
            return showEmailDialog(player, "email", { "TAKEN" })
        end
        confirming[player] = nil
        c.account.emailVerified = true
        log.event("session.emailVerified", {
            player = player,
            account_id = id,
            ok = true,
            email = c.email,
            sends = c.sends,
            msg = c.account.name .. " confirmed their email",
        })
        admit(player, c.account, c.isNew, c.method)
    end)
end

local function refused(player, code, attempts)
    local r = prompts.onRefused(code, attempts)
    if code == "BAD_PASSWORD" or code == "TOO_MANY_ATTEMPTS" then
        log.event("session.refused", { player = player, reason = "badPassword", code = code, attempts = attempts })
    elseif r.action == "kick" then
        log.event("session.refused", {
            player = player,
            reason = code == "INACTIVE" and "inactive" or "loginFailed",
            code = code,
        })
    end
    if r.chatKey then
        outputChatBox(t(player, r.chatKey), player, 255, 255, 0, true)
    end
    if r.action == "reprompt" then
        showDialog(player, r.mode, r.attempts)
    elseif r.action == "lookup" then
        prompt(player)
    elseif r.action == "leave" then
        leave(player)
    elseif r.action == "kick" then
        kickLater(player, lang.textFor(player, r.reason))
    end
end

function finish(player, ok, code, account, attempts, isNew, method)
    pending[player] = nil
    if not isElement(player) or blocked[player] then
        return
    end
    if not ok then
        return refused(player, code, attempts)
    end
    if not whitelistEnabled or account.adminLevel > 0 then
        return gate(player, account, isNew, method)
    end
    -- whitelist on (upstream player/whitelist.pwn): only listed names and staff may stay
    db.one("SELECT name FROM whitelist WHERE name = ?", { account.name }, function(row, p)
        if not isElement(p) then
            return
        end
        if access.whitelistAllows(true, row ~= nil and row ~= false, account.adminLevel) then
            return gate(p, account, isNew, method)
        end
        outputChatBox(t(p, "WHITELISTAC"), p, 255, 255, 0, true)
        outputChatBox(t(p, "WHITELISTNO"), p, 255, 255, 0, true)
        log.event("session.refused", {
            player = p,
            account_id = account.id,
            reason = "notWhitelisted",
            msg = account.name .. " refused: not whitelisted",
        })
        kickLater(p, lang.textFor(p, "Not whitelisted"))
    end, player)
end

net.handler("authLanguageChosen", function(player, code)
    if session[player] or blocked[player] or promptMode[player] ~= "language" or not isLanguage(code) then
        return
    end
    chosenLang[player] = code
    promptMode[player] = nil
    prompt(player)
end, { rate = 2 })

net.handler("loginRequested", function(player, password)
    if session[player] or pending[player] or not accounts then
        return
    end
    pending[player] = true
    accounts.login(player, getPlayerName(player), tostring(password), function(ok, code, account, attempts)
        finish(player, ok, code, account, attempts, false, "password")
    end)
end, { rate = 2 })

net.handler("registrationRequested", function(player, password)
    if session[player] or pending[player] or not accounts then
        return
    end
    pending[player] = true
    accounts.register(player, getPlayerName(player), tostring(password), function(ok, code, account)
        finish(player, ok, code, account, nil, true, "register")
    end)
end, { rate = 2 })

net.handler("authEmailSubmitted", function(player, text)
    local c = confirming[player]
    if not c or c.busy or blocked[player] or promptMode[player] ~= "email" then
        return
    end
    setEmail(player, emailLogic.normalize(type(text) == "string" and text:sub(1, 300) or ""), "email")
end, { rate = 2 })

-- The code dialog's box: the 6-digit code, a new address, or nothing (send another code).
net.handler("authEmailCodeSubmitted", function(player, text)
    local c = confirming[player]
    if not c or c.busy or blocked[player] or promptMode[player] ~= "code" then
        return
    end
    local kind, value = emailLogic.classify(type(text) == "string" and text:sub(1, 300) or "")
    if kind == "email" and value ~= c.email then
        return setEmail(player, value, "code")
    end
    if kind == "empty" or kind == "email" then
        if sendCode(player, false) then
            showEmailDialog(player, "code", { "SENT" })
        end
        return
    end
    if kind == "other" then
        return showEmailDialog(player, "code", { "NOT_CODE" })
    end
    local result = emailLogic.check(c, value, getTickCount())
    if result == "OK" then
        return confirmCode(player, c)
    end
    log.event("session.emailCodeFailed", {
        player = player,
        account_id = c.account.id,
        code = result,
        attempts = c.wrong,
    })
    if result == "WRONG" then
        return showEmailDialog(player, "code", { "WRONG", emailLogic.MAX_WRONG - c.wrong })
    end
    -- expired, used up its tries, or none was ever queued: a new one (counts towards MAX_SENDS)
    c.code = nil
    if sendCode(player, true) then
        showEmailDialog(player, "code", { result == "NONE" and "SENT" or result })
    end
end, { rate = 2 })

net.handler("authPromptDismissed", function(player)
    if session[player] or pending[player] or blocked[player] or not promptMode[player] then
        return
    end
    leave(player)
end, { rate = 2 })

addEventHandler("onPlayerQuit", root, function(reason)
    local account = session[source]
    setElementData(source, SESSION_KEY, false, "local", "deny")
    local joined = joinedAt[source]
    joinedAt[source] = nil
    log.event("session.left", {
        player = source,
        account_id = account and account.id or nil,
        authenticated = account ~= nil,
        quit_reason = reason,
        duration_s = joined and math.floor((getTickCount() - joined) / 1000) or nil,
    })
    if account then
        -- the quit reason travels with the event: character decides whether a leaving player combat-logged
        triggerEvent("playerLoggedOut", source, account.id, reason)
        db.exec("UPDATE connection_log SET left_at = NOW() WHERE account_id = ? AND left_at IS NULL", { account.id })
    end
    if account then
        applyAutoWhitelist(source)
    end
    stopCountdown(source, true)
    session[source] = nil
    pending[source] = nil
    changing[source] = nil
    checking[source] = nil
    wantsPrompt[source] = nil
    blocked[source] = nil
    promptMode[source] = nil
    promptLang[source] = nil
    chosenLang[source] = nil
    confirming[source] = nil
end)

-- Stores a language on the account of a logged-in player: what every resource reads through getLanguage (data's t()).
local function setLanguage(player, account, code, via)
    account.lang = code
    account.langChosen = true
    setElementData(player, LANG_KEY, code, "broadcast", "deny")
    db.exec("UPDATE accounts SET lang = ? WHERE id = ?", { code, account.id })
    outputChatBox(" >  " .. lang.formatFor(player, "Language set to %s.", code), player, 255, 255, 0)
    log.event("session.languageSet", { player = player, account_id = account.id, lang = code, via = via })
end

-- /lang: the language window (CEGUI) opens on the current language; the pick comes back as authLanguageChanged.
addCommandHandler("lang", function(player)
    if getElementType(player) ~= "player" then
        return
    end
    local account = session[player]
    if not account then
        return outputChatBox(" >  " .. lang.textFor(player, "Log in first."), player, 255, 255, 0)
    end
    triggerClientEvent(player, "authLanguageOffered", player, exports.data:languages(), account.lang or "en")
end)

net.handler("authLanguageChanged", function(player, code)
    local account = session[player]
    if not account or not isLanguage(code) or code == account.lang then
        return
    end
    setLanguage(player, account, code, "window")
end, { rate = 2 })

-- /tooltips (upstream commands.pwn): the pickup and vehicle tips (ui's showTip) on or off; stored on the account.
addCommandHandler("tooltips", function(player)
    local account = getElementType(player) == "player" and session[player]
    if not account then
        return
    end
    account.tooltips = not account.tooltips
    db.exec("UPDATE accounts SET tooltips = ? WHERE id = ?", { account.tooltips and 1 or 0, account.id })
    local key = account.tooltips and "TOOLTIPSON" or "TOOLTIPSOFF"
    outputChatBox(exports.data:t(account.lang, key), player, 255, 255, 0, true)
end)

-- /welcome (upstream commands.pwn): the welcome box again, closable at once
addCommandHandler("welcome", function(player)
    if getElementType(player) == "player" then
        triggerClientEvent(player, "authWelcomeShown", player, 0)
    end
end)

-- /changepass <old> <new> (upstream commands.pwn): verify the old password, store a new bcrypt hash.
addCommandHandler("changepass", function(player, _, oldPw, newPw)
    if getElementType(player) ~= "player" then
        return
    end
    local account = session[player]
    local langCode = account and account.lang or "en"
    if not account then
        return outputChatBox(exports.data:t(langCode, "LOGGEDINREQ"), player, 255, 255, 0, true)
    end
    if not oldPw or not newPw then
        return outputChatBox(exports.data:t(langCode, "CHANGEPASSW"), player, 255, 255, 0, true)
    end
    if changing[player] or not accounts then
        return
    end
    changing[player] = true
    accounts.changePassword(account.id, oldPw, newPw, function(_, code)
        changing[player] = nil
        if not isElement(player) then
            return
        end
        local reply = rules.changePasswordReply(code)
        local r, g, b = unpack(reply.color)
        outputChatBox(exports.data:t(langCode, reply.key, newPw), player, r, g, b, true)
        log.event("session.passwordChanged", {
            player = player,
            account_id = account.id,
            ok = code == "OK",
            code = code,
        })
    end)
end)

function getAccountId(player)
    return session[player] and session[player].id or false
end
function getAccountName(player)
    return session[player] and session[player].name or false
end
function getAdminLevel(player)
    return session[player] and session[player].adminLevel or 0
end
function getLanguage(player)
    return session[player] and session[player].lang or "en"
end
function tooltipsOn(player)
    return session[player] ~= nil and session[player].tooltips == true
end
function isAuthenticated(player)
    return session[player] ~= nil
end
-- staff keeps accounts.admin_level in step with the live session after /setadmin
function setSessionAdminLevel(player, level)
    if not session[player] then
        return false
    end
    session[player].adminLevel = tonumber(level) or 0
    if session[player].adminLevel > 0 then
        stopCountdown(player)
    end
    applyAutoWhitelist()
    return true
end
function setWhitelistEnabled(flag)
    setWhitelist(flag == true)
    return whitelistEnabled
end
-- staff after /whitelist add|remove: a listed player stops counting down, a removed one starts while it is on
function whitelistNameChanged(name, listed)
    name = string.lower(tostring(name))
    for p, account in pairs(session) do
        if string.lower(account.name) == name then
            if listed then
                stopCountdown(p)
            elseif whitelistEnabled then
                startCountdown(p)
            end
        end
    end
end
function setWhitelistAuto(flag)
    whitelistAuto = flag == true
    applyAutoWhitelist()
    return whitelistAuto
end
function isWhitelistAuto()
    return whitelistAuto
end
function isWhitelistEnabled()
    return whitelistEnabled
end
