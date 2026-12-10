-- Chat delivery by mode (upstream core/player/chat.pwn): every chat line is cancelled and re-sent by this
-- resource to the right audience; /g /l /r /me /quiet; every spawn starts in global chat. The radio is hardware
-- (the radio resource): /r, radio mode and radio voice need a radio switched on, and exports.radio says who hears it
-- and how well (a weak signal drops characters: exports.radio:garble). Mutes themselves live in
-- staff (exports.staff:isMuted / mutePlayer). Built-in voice follows the same audiences (Voice section below).
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local logic
do
    local f = fileOpen("shared/logic/chat.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    logic = assert(loadstring(src, "=chat/chat.lua"))()
end
local MODE = logic.MODE
local tr
do
    local f = fileOpen("shared/logic/translate.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    tr = assert(loadstring(src, "=chat/translate.lua"))()
end

-- the radio resource, or nil while it is not running (radio chat is then refused: no radio answers)
local function radio()
    local res = getResourceFromName("radio")
    return res and getResourceState(res) == "running" and exports.radio or nil
end

local ready = false
local history = {} -- the last global lines { text, rgb }, replayed to a player who joins
-- player -> { mode, oldMode, quiet, streak, lastTick, charId, voiceWarned ("mute" | "radio": told once already) }
local state = {}
local lineSeq = 0 -- numbers radio lines, the garble seed

local function get(p)
    local st = state[p]
    if not st then
        st = {
            mode = MODE.GLOBAL,
            oldMode = MODE.RADIO,
            quiet = false,
            streak = 0,
            lastTick = 0,
        }
        state[p] = st
    end
    return st
end

local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
-- a window's labels in p's language (chat.lua's tr argument)
local function trFor(p)
    return function(s)
        return lang.textFor(p, s)
    end
end

local function langOf(p)
    return exports.auth:getLanguage(p) or "en"
end

local function sayLang(p, key, ...)
    outputChatBox(exports.data:t(langOf(p), key, ...), p, 255, 255, 255, true)
end

local function staffLevel(p)
    return tonumber(exports.staff:getLevel(p)) or 0
end

local function isMuted(p)
    return exports.staff:isMuted(p) == true
end

local function persist(p)
    local st = state[p]
    if not ready or not st or not st.charId then
        return
    end
    db.exec("UPDATE characters SET chat_mode = ? WHERE id = ?", { st.mode, st.charId })
end

-- Whether p may talk on the radio now: true and the frequency, or false after telling them why (radio's
-- radioRefused toast, a devices.TEXT key) and logging it. why: "text", "voice" or "mode"; silent: refuse without
-- telling or logging (a voice refusal already told).
local function radioGate(p, why, silent)
    local r = radio()
    local ok, code, freq
    if r then
        ok, code, freq = r:canTransmit(p)
    end
    if ok then
        return true, tonumber(freq) or 0
    end
    if silent then
        return false
    end
    code = type(code) == "string" and code or "NO_RADIO"
    triggerClientEvent(p, "radioRefused", p, code, tonumber(freq) or false)
    log.event("radio.transmitRefused", { player = p, ok = false, code = code, via = why })
    return false
end

local function setMode(p, mode, announce)
    local st = get(p)
    if mode == MODE.ADMIN and staffLevel(p) < 1 then
        return false
    end
    local freq = 0
    if mode == MODE.RADIO then
        local ok, f = radioGate(p, "mode")
        if not ok then
            return false
        end
        freq = f
    end
    if st.mode ~= MODE.LOCAL and mode == MODE.LOCAL then
        st.oldMode = st.mode
    end
    st.mode = mode
    if st.voiceWarned == "radio" then
        st.voiceWarned = nil -- a new mode: a radio refusal is told again
    end
    persist(p)
    triggerClientEvent(p, "chatModeChanged", p, mode)
    if announce then
        local key = ({ [0] = "RADIOLOCAL", [1] = "RADIOGLOBAL", [2] = "RADIOFREQUN", [3] = "RADIOADMINC" })[mode]
        sayLang(p, key, freq)
    end
    return true
end

local function send(line, players, rgb)
    local l1, l2 = logic.split(line)
    for _, pl in ipairs(players) do
        outputChatBox(l1, pl, rgb[1], rgb[2], rgb[3], true)
        if l2 then
            outputChatBox(l2, pl, rgb[1], rgb[2], rgb[3], true)
        end
    end
end

local function nearby(p, range)
    local x, y, z = getElementPosition(p)
    local dim = getElementDimension(p)
    local out = {}
    for _, o in ipairs(getElementsByType("player")) do
        -- Spectators receive proximity chat at the watched player's position.
        local listener = exports.staff:getSpectateTarget(o) or o
        if getElementDimension(listener) == dim then
            local ox, oy, oz = getElementPosition(listener)
            if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) <= range then
                out[#out + 1] = o
            end
        end
    end
    return out
end

-- Who hears p on the radio (exports.radio:audience: radios tuned in and the people beside them), speaker first:
-- players, and reader -> quality (0..1). forVoice: the voice refresh asks (radio tells the listeners' clients).
local function radioAudience(p, forVoice)
    local players, quality = { p }, { [p] = 1 }
    local r = radio()
    local list = r and r:audience(p, forVoice == true)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        if isElement(e.player) and not quality[e.player] then
            players[#players + 1] = e.player
            quality[e.player] = tonumber(e.quality) or 1
        end
    end
    return players, quality
end

-- Who a line in this mode reaches: local and /me within 40 m in the same dimension, global everyone not /quiet,
-- admin every staff member, radio whoever exports.radio says. A staff member spectating talks locally (text, /me
-- and the local part of voice) to the player they watch only, not around where they are parked.
local function audience(p, mode, forVoice)
    if mode == MODE.LOCAL or mode == "me" then
        local watched = p and exports.staff:getSpectateTarget(p)
        if isElement(watched) then
            return { p, watched }
        end
        return nearby(p, logic.LOCAL_RANGE)
    end
    if mode == MODE.RADIO then
        return (radioAudience(p, forVoice))
    end
    local out = {}
    for _, o in ipairs(getElementsByType("player")) do
        local os = state[o]
        local hit
        if mode == MODE.GLOBAL then
            hit = not (os and os.quiet)
        elseif mode == MODE.ADMIN then
            hit = staffLevel(o) > 0
        end
        if hit then
            out[#out + 1] = o
        end
    end
    return out
end

local LOG_TEXT_MAX = 256

-- the first max bytes of s, backed off to a whole UTF-8 character
local function cut(s, max)
    if #s <= max then
        return s
    end
    local n = max
    while n > 0 do
        local b = s:byte(n + 1)
        if b < 0x80 or b >= 0xC0 then
            break
        end
        n = n - 1
    end
    return s:sub(1, n)
end

-- chat.messageSent: the moderation record of one line (text cut to 256 characters, where the sender stood)
local function logMessage(p, text, mode, freq)
    local x, y, z = getElementPosition(p)
    local line = { player = p, mode = logic.MODE_NAMES[mode] or tostring(mode), text = cut(text, LOG_TEXT_MAX) }
    line.x, line.y, line.z = x, y, z
    line.int, line.dim = getElementInterior(p), getElementDimension(p)
    if mode == MODE.RADIO then
        line.frequency = freq
    end
    local ok, zone = pcall(function()
        return exports.maps:getZoneAt(x, y)
    end)
    line.zone = ok and zone or nil
    log.event("chat.messageSent", line)
end

-- ---------------------------------------------------------------------------------------------------------
-- Translation: request the readers' languages, plus English for global lines relayed to Discord.
-- The line goes to the local translator service (ops/translator: one Claude
-- Haiku session that sees the recent conversation). Each reader whose language it is not written in then gets the
-- line again, translated, under the original. One call per line for every language; calls queue in order.
local trPausedUntil = 0

local function translationFailed(code)
    trPausedUntil = getTickCount() + tr.BACKOFF_MS
    log.event("chat.translationFailed", { ok = false, code = tostring(code) }, "warn")
end

local function sendLines(line, readers, rgb)
    local l1, l2 = logic.split(line)
    for _, pl in ipairs(readers) do
        if isElement(pl) then
            outputChatBox(l1, pl, rgb[1], rgb[2], rgb[3], true)
            if l2 then
                outputChatBox(l2, pl, rgb[1], rgb[2], rgb[3], true)
            end
        end
    end
end

-- format(text) builds the chat line around a text (mode prefix and name); relay, for a global line, is called once
-- with what Discord gets (English, or the original when there is no translation); shape(reader, text), for a radio
-- line, is the text as that reader's signal delivers it.
local function translateFor(speaker, modeName, format, text, players, rgb, relay, shape)
    local plain = tr.stripColours(text)
    local byLang, langs = {}, {}
    for _, pl in ipairs(players) do
        if pl ~= speaker and isElement(pl) then
            local code = langOf(pl)
            byLang[code] = byLang[code] or {}
            table.insert(byLang[code], pl)
            langs[code] = true
        end
    end
    if relay then
        langs.en = true
    end
    local targets = {}
    for code in pairs(langs) do
        targets[#targets + 1] = code
    end
    -- The speaker's language preference can differ from the language they actually wrote in.
    if #targets == 0 or getTickCount() < trPausedUntil or not tr.worthTranslating(plain) then
        if relay then
            relay(text)
        end
        return
    end
    table.sort(targets)
    local request = {
        speaker = speaker and getPlayerName(speaker) or "Discord",
        mode = modeName,
        text = plain,
        targets = targets,
    }
    local options = {
        method = "POST",
        queueName = "chat-translate",
        connectionAttempts = 1,
        connectTimeout = 3000,
        headers = { ["Content-Type"] = "application/json" },
        postData = toJSON(request, true),
    }
    local sent = fetchRemote(tr.URL, options, function(body, info)
        local data = info and info.success and info.statusCode == 200 and fromJSON("[" .. tostring(body) .. "]")
        if type(data) ~= "table" or type(data.t) ~= "table" then
            translationFailed(info and info.statusCode or "network")
            if relay then
                relay(text)
            end
            return
        end
        for code, readers in pairs(byLang) do
            local translated = data.t[code]
            if type(translated) == "string" and translated ~= "" then
                local line = tr.line(tr.stripColours(translated))
                if shape then
                    for _, pl in ipairs(readers) do
                        sendLines(format(shape(pl, line)), { pl }, rgb)
                    end
                else
                    sendLines(format(line), readers, rgb)
                end
            end
        end
        if relay then
            relay(tr.relayText(text, data.source, data.t.en))
        end
    end)
    if not sent then
        translationFailed("fetchRemote")
        if relay then
            relay(text)
        end
    end
end

-- export: translates a text that is not a chat line (staff's bug reports and their conversations) through the same
-- translator, queue and pause. Returns whether the request left; the answer comes as the server-local event
-- chatTextTranslated(token, ok, source, t) with t = { code = translation }, a language the text is already in
-- left out. An export cannot take a callback, so the caller matches the token.
function translateText(token, text, targets, speaker)
    if type(text) ~= "string" or type(targets) ~= "table" or #targets == 0 then
        return false
    end
    if getTickCount() < trPausedUntil or not tr.worthTranslating(text) then
        return false
    end
    local options = {
        method = "POST",
        queueName = "chat-translate",
        connectionAttempts = 1,
        connectTimeout = 3000,
        headers = { ["Content-Type"] = "application/json" },
        postData = toJSON({ speaker = tostring(speaker or "?"), mode = "bug", text = text, targets = targets }, true),
    }
    local sent = fetchRemote(tr.URL, options, function(body, info)
        local data = info and info.success and info.statusCode == 200 and fromJSON("[" .. tostring(body) .. "]")
        if type(data) ~= "table" or type(data.t) ~= "table" then
            translationFailed(info and info.statusCode or "network")
            return triggerEvent("chatTextTranslated", root, token, false)
        end
        triggerEvent("chatTextTranslated", root, token, true, data.source, data.t)
    end)
    if not sent then
        translationFailed("fetchRemote")
        return false
    end
    return true
end

-- Delivers one message in a mode (0-3, or "me" for /me). Logged like upstream's [CHAT] lines.
local function deliver(p, text, mode)
    local name = getPlayerName(p)
    local freq = 0
    if mode == MODE.RADIO then
        local ok, f = radioGate(p, "text")
        if not ok then
            return
        end
        freq = f
    end
    local rgb, tag = logic.COLOURS[2], string.format("RADIO %.2f", freq)
    if mode == MODE.LOCAL or mode == "me" then
        rgb, tag = logic.COLOURS[0], mode == "me" and "LOCALME" or "LOCAL"
    elseif mode == MODE.GLOBAL then
        rgb, tag = logic.COLOURS[1], "GLOBAL"
    elseif mode == MODE.ADMIN then
        rgb, tag = logic.COLOURS[3], "ADMIN"
    end
    local colourHex = nil
    if mode == MODE.ADMIN then
        local c = exports.staff:getLevelColour(p)
        if type(c) == "table" then
            colourHex = string.format("#%02X%02X%02X", c[1], c[2], c[3])
        end
    end
    local players, shape
    if mode == MODE.RADIO then
        local quality
        players, quality = radioAudience(p)
        local r = radio()
        lineSeq = lineSeq + 1
        local seq = lineSeq
        if r then
            -- a weak signal drops characters, the same ones for every reader at one quality step
            shape = function(reader, body)
                local q = quality[reader] or 1
                if q >= 1 then
                    return body
                end
                local out = r:garble(body, q, seq * 31 + math.floor(q * 20))
                return type(out) == "string" and out or body
            end
        end
    else
        players = audience(p, mode)
    end
    if shape then
        for _, pl in ipairs(players) do
            send(logic.format(mode, name, shape(pl, text), freq, colourHex), { pl }, rgb)
        end
    else
        send(logic.format(mode, name, text, freq, colourHex), players, rgb)
    end
    local line = logic.format(mode, name, text, freq, colourHex)
    if mode == MODE.GLOBAL then
        logic.pushHistory(history, { text = line, rgb = rgb })
    end
    if (mode == MODE.LOCAL or mode == "me") and #players <= 1 then
        -- the speaker is in the list too: no one else within range
        outputChatBox(
            "#AAAAAA" .. lang.textFor(p, "No one nearby saw your message. /g <message> talks to everyone."),
            p,
            255,
            255,
            255,
            true
        )
    end
    local relay = nil
    if mode == MODE.GLOBAL then
        -- discordchat relays global lines only, in English
        relay = function(english)
            if isElement(p) then
                triggerEvent("globalChatSent", p, english)
            end
        end
    end
    local function format(translated)
        return logic.format(mode, name, translated, freq, colourHex)
    end
    translateFor(p, mode == "me" and "me" or logic.MODE_NAMES[mode], format, text, players, rgb, relay, shape)
    outputServerLog(string.format("[CHAT] [%s] %s: %s", tag, name, text))
    logMessage(p, text, mode, freq)
end

-- Gate every message: logged in, not muted, not flooding; blank text is dropped.
local function accept(p, text)
    if not exports.auth:isAuthenticated(p) then
        return false
    end
    if isMuted(p) then
        return false -- staff's own onPlayerChat handler tells them
    end
    if logic.flood(get(p), getTickCount()) then
        exports.staff:mutePlayer(p, logic.FLOOD_MUTE_S, "chat flooding")
        sayLang(p, "MUTEDFLOODM")
        return false
    end
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then
        return false
    end
    return text
end

addEventHandler("onPlayerChat", root, function(message, messageType)
    cancelEvent() -- delivery is ours (MTA would otherwise broadcast it to everyone)
    if messageType == 2 then
        return -- team chat: the gamemode has no teams
    end
    local text = accept(source, message)
    if not text then
        return
    end
    if messageType == 1 then
        return deliver(source, text, "me")
    end
    deliver(source, text, get(source).mode)
end)

-- the command name only (never its arguments: /login carries a password), for the unknown-command question
addEventHandler("onPlayerCommand", root, function(command)
    if log.enabled("debug") then
        log.event("chat.commandUsed", { player = source, command = command }, "debug")
    end
end)

-- /g /l /r (+ /global, /local): alone they switch the mode, with text they send one message in it (upstream CMD:g/l/r)
local function modeCommand(name, mode)
    addCommandHandler(name, function(p, _, ...)
        if getElementType(p) ~= "player" then
            return
        end
        local text = table.concat({ ... }, " ")
        if text == "" then
            return setMode(p, mode, true)
        end
        text = accept(p, text)
        if text then
            deliver(p, text, mode)
        end
    end)
end
modeCommand("g", MODE.GLOBAL)
modeCommand("global", MODE.GLOBAL)
modeCommand("l", MODE.LOCAL)
modeCommand("local", MODE.LOCAL)
modeCommand("r", MODE.RADIO)

addCommandHandler("me", function(p, _, ...)
    if getElementType(p) ~= "player" then
        return
    end
    local text = accept(p, table.concat({ ... }, " "))
    if text then
        deliver(p, text, "me")
    end
end)

addCommandHandler("quiet", function(p)
    if getElementType(p) ~= "player" then
        return
    end
    local st = get(p)
    st.quiet = not st.quiet
    sayLang(p, st.quiet and "RADIOQUIET1" or "RADIOQUIET0")
end)

net.handler("chatModeRequested", function(p, mode)
    mode = tonumber(mode)
    if logic.isMode(mode) and mode ~= MODE.ADMIN then
        setMode(p, mode, false)
    end
end, { rate = 5 })

-- A client whose chat script has just started (a restart of this resource) missed the last chatModeChanged.
net.handler("chatModeQueried", function(p)
    triggerClientEvent(p, "chatModeChanged", p, get(p).mode)
end, { rate = 5 })

-- The mode always starts global (the frequency is the radio's own, on the device).
addEventHandler("characterSpawned", root, function(charId)
    local st = get(source)
    st.charId = charId
    st.mode = MODE.GLOBAL
    st.voiceWarned = nil
    triggerClientEvent(source, "chatModeChanged", source, st.mode)
end)

-- ---------------------------------------------------------------------------------------------------------
-- Voice (MTA built-in, <voice>1</voice> in mtaserver.conf): a talking player is heard by the text audience of
-- their chat mode joined with the local range, re-chosen every VOICE_REFRESH_MS while they talk. Not logged in or
-- muted: the voice start is cancelled, a muted player is told once per mute.
-- MTA treats an empty broadcast list as voice-muted and drops that player's voice packets before
-- onPlayerVoiceStart fires, so a list left empty could never be chosen again (the speaker stayed unheard until
-- they reconnected). Between two talks the list is therefore root: the start handler picks the audience before
-- the first packet is passed on.
local talking = {} -- player -> refresh timer while the voice key is held
local heardBy = {} -- player -> listener count last sent to them (voiceAudienceChanged only on a change)

-- Returns how many hear the speaker now.
local function voiceRefresh(p)
    if not isElement(p) then
        return 0
    end
    if not exports.auth:isAuthenticated(p) or isMuted(p) then
        setPlayerVoiceBroadcastTo(p, {})
        return 0
    end
    local lists = {}
    for i, mode in ipairs(logic.voiceModes(get(p).mode)) do
        lists[i] = audience(p, mode, true)
    end
    local recipients = logic.voiceRecipients(p, lists)
    setPlayerVoiceBroadcastTo(p, recipients)
    if heardBy[p] ~= #recipients then
        heardBy[p] = #recipients
        triggerClientEvent(p, "voiceAudienceChanged", p, #recipients)
    end
    return #recipients
end

local function voiceStopped(p)
    if talking[p] and isTimer(talking[p]) then
        killTimer(talking[p])
    end
    talking[p] = nil
    heardBy[p] = nil
    if isElement(p) then
        setPlayerVoiceBroadcastTo(p, root)
    end
end

addEventHandler("onPlayerVoiceStart", root, function()
    local st = get(source)
    if not exports.auth:isAuthenticated(source) or isMuted(source) then
        cancelEvent()
        triggerClientEvent(source, "chatVoiceBlocked", source)
        if isMuted(source) and st.voiceWarned ~= "mute" then
            st.voiceWarned = "mute"
            outputChatBox(" >  " .. lang.textFor(source, logic.VOICE_MUTED), source, 255, 255, 0)
        end
        return
    end
    if st.voiceWarned == "mute" then
        st.voiceWarned = nil
    end
    if st.mode == MODE.RADIO then
        -- no radio to talk on: the voice still carries locally, and they are told once why the radio part is silent
        -- (again after the mode changes or once a radio has carried their voice)
        if radioGate(source, "voice", st.voiceWarned == "radio") then
            st.voiceWarned = nil
        else
            st.voiceWarned = "radio"
        end
    end
    local listeners = voiceRefresh(source)
    log.event("chat.voiceStarted", { player = source, mode = logic.MODE_NAMES[st.mode], listeners = listeners })
    if not talking[source] then
        talking[source] = setTimer(voiceRefresh, logic.VOICE_REFRESH_MS, 0, source)
    end
end)

addEventHandler("onPlayerVoiceStop", root, function()
    voiceStopped(source)
end)

-- ---------------------------------------------------------------------------------------------------------
-- Info commands (upstream player/commands.pwn): message boxes for /help and /chatinfo, chat lines for the rest.

-- addCommandHandler also hands console commands over; these only make sense for a player
local function playerCommand(name, fn)
    addCommandHandler(name, function(p, ...)
        if getElementType(p) == "player" then
            fn(p, ...)
        end
    end)
end

-- the info commands open CEGUI windows (exports.ui:showInfo, specs from shared/logic/chat.lua). /help typed in the
-- chat never gets here (MTA's client core has a "help" command of its own): client/help.lua opens on
-- onClientCoreCommand; this handler covers the console and executeCommandHandler.
playerCommand("help", function(p)
    triggerClientEvent(p, "helpOpened", p)
end)

playerCommand("chatinfo", function(p)
    exports.ui:showInfo(p, logic.textWindow(lang.textFor(p, "Chat"), exports.data:t(langOf(p), "GENCOMDCHAT")))
end)

playerCommand("rules", function(p)
    db.one("SELECT svalue FROM settings WHERE skey = 'server.rules'", {}, function(row, pl)
        if isElement(pl) then
            local title = lang.textFor(pl, "Rules")
            exports.ui:showInfo(pl, logic.listWindow(title, logic.listSetting(row and row.svalue), trFor(pl)))
        end
    end, p)
end)

-- /admins lists the staff accounts themselves (accounts.admin_level), so it never goes stale; online means an
-- account logged in right now
local STAFF_SQL = "SELECT name, admin_level FROM accounts WHERE admin_level > 0 AND active = 1"
    .. " ORDER BY admin_level DESC, name"

playerCommand("admins", function(p)
    db.query(STAFF_SQL, {}, function(rows, pl)
        if not isElement(pl) then
            return
        end
        local online = {}
        for _, player in ipairs(getElementsByType("player")) do
            local name = exports.auth:getAccountName(player)
            if name then
                online[name] = true
            end
        end
        local staffList = {}
        for _, row in ipairs(rows or {}) do
            local rank, r, g, b = exports.staff:getLevelStyle(tonumber(row.admin_level))
            local colour = string.format("#%02X%02X%02X", r, g, b)
            staffList[#staffList + 1] = { name = row.name, rank = rank, colour = colour, online = online[row.name] }
        end
        exports.ui:showInfo(pl, logic.staffWindow(staffList, trFor(pl)))
    end, p)
end)

playerCommand("credits", function(p)
    exports.ui:showInfo(p, logic.creditsWindow(trFor(p)))
end)

playerCommand("pos", function(p)
    local x, y, z = getElementPosition(p)
    outputChatBox(" >  " .. lang.formatFor(p, "Position: #33CCFF%.2f, %.2f, %.2f", x, y, z), p, 255, 255, 0, true)
end)

playerCommand("motd", function(p)
    outputChatBox(" >  MoTD: #33CCFF" .. exports.staff:getMotd(), p, 255, 255, 0, true)
end)

-- Rotating tips (upstream server/info-message.pwn, which sent infomessage/messages to everyone every
-- infomessage/interval minutes): the next tip of shared/logic/tips.lua every chat.tip_minutes to the logged-in
-- players with /tooltips on; client/help.lua shows it in the reader's language with their own keys. A restart picks
-- a random place in the list.
local tips
do
    local f = fileOpen("shared/logic/tips.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    tips = assert(loadstring(src, "=chat/tips.lua"))()
end
local tipIndex = 0

local function sendTip()
    tipIndex = tipIndex % #tips.TIPS + 1
    for _, p in ipairs(getElementsByType("player")) do
        if exports.auth:tooltipsOn(p) then
            triggerClientEvent(p, "chatTipSent", p, tipIndex)
        end
    end
end

local function startTips()
    tipIndex = math.random(#tips.TIPS) - 1
    db.one("SELECT svalue FROM settings WHERE skey = 'chat.tip_minutes'", {}, function(row)
        local minutes = tonumber(row and row.svalue) or tips.MINUTES
        if minutes > 0 then
            setTimer(sendTip, math.max(1, minutes) * 60000, 0)
        end
    end)
end

addEventHandler("onPlayerJoin", root, function()
    for _, line in ipairs(logic.joinLines(getPlayerName(source), exports.staff:getMotd())) do
        outputChatBox(line.text, source, line.r, line.g, line.b, true)
    end
end)

-- The "has joined" line for everyone, in each reader's language, with the joiner's language after it.
addEventHandler("playerJoinAnnounced", root, function(code)
    if #history > 0 then
        outputChatBox(exports.data:translate(code, logic.HISTORY_HEADER), source, 255, 255, 255, true)
        for _, entry in ipairs(history) do
            send(entry.text, { source }, entry.rgb)
        end
    end
    local name = getPlayerName(source)
    local langName = exports.data:languageName(code)
    for _, recipient in ipairs(getElementsByType("player")) do
        -- the joiner has no session yet, so auth cannot say their language: use the one the event carries
        local readerLang = recipient == source and code or lang.code(recipient)
        local template = exports.data:translate(readerLang, logic.JOINED)
        local ok, line = pcall(string.format, template, name, langName)
        if not ok then
            line = string.format(logic.JOINED, name, langName)
        end
        outputChatBox(line, recipient, 255, 255, 255, true)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    voiceStopped(source)
    state[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
    ready = db.connect("chat")
    startTips()
    for _, p in ipairs(getElementsByType("player")) do
        setPlayerVoiceBroadcastTo(p, root) -- a list the stopped resource left empty would keep them unheard
        local charId = exports.character:getCharacterId(p)
        if charId then
            triggerEvent("characterSpawned", p, charId, false) -- reload this resource's own state only
        end
    end
end)

function setChatMode(player, mode)
    return setMode(player, tonumber(mode) or MODE.LOCAL, false)
end

-- Other resources (staff /announce could use it) send a line in a mode on a player's behalf.
function sendAs(player, text, mode)
    if not isElement(player) then
        return false
    end
    deliver(player, tostring(text), tonumber(mode) or get(player).mode)
    return true
end

-- A global line from outside the game (discordchat: Discord messages), shown to everyone not /quiet.
function sendGlobalExternal(tag, name, text)
    local function format(t)
        return string.format("#5865F2[%s] #FFFFFF%s#FFFFFF: %s", tostring(tag), tostring(name), t)
    end
    local players = audience(nil, MODE.GLOBAL)
    local line = format(tostring(text))
    send(line, players, logic.COLOURS[MODE.GLOBAL])
    logic.pushHistory(history, { text = line, rgb = logic.COLOURS[MODE.GLOBAL] })
    translateFor(nil, "discord", format, tostring(text), players, logic.COLOURS[MODE.GLOBAL])
    outputServerLog(string.format("[CHAT] [%s] %s: %s", tostring(tag), tostring(name), tostring(text)))
    return true
end
