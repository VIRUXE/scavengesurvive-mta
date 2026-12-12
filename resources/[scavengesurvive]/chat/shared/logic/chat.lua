-- Chat modes, pure logic. Upstream: core/player/chat.pwn (local 40 m / global / radio by frequency / admin, flood
-- mute, 128-char line split). The radio itself (frequency, hardware, reach, the panel) is the radio resource's.
local chat = {}

chat.MODE = { LOCAL = 0, GLOBAL = 1, RADIO = 2, ADMIN = 3 }
chat.MODE_NAMES = { [0] = "local", [1] = "global", [2] = "radio", [3] = "admin" }
chat.LOCAL_RANGE = 40.0
chat.MAX_LINE = 128
chat.MAX_TYPED = 255 -- bytes of one typed line or of a command's arguments (MTA's own chat line limit)
chat.FLOOD_WINDOW_MS, chat.FLOOD_STREAK, chat.FLOOD_MUTE_S = 1000, 3, 30
-- GENCOMDCHAT colours: global green text in the help, but upstream sends global lines white; local light blue;
-- radio orange; admin lines carry the staff level colour.
chat.COLOURS = { [0] = { 51, 204, 255 }, [1] = { 255, 255, 255 }, [2] = { 255, 170, 0 }, [3] = { 51, 204, 255 } }

function chat.isMode(mode)
    return mode == 0 or mode == 1 or mode == 2 or mode == 3
end

-- Voice (MTA built-in voice) follows the text modes: a speaker is always heard within the local range, and in a
-- transmitting mode (global, radio, admin) also by that mode's text audience. The modes whose audiences are joined.
chat.VOICE_REFRESH_MS = 500
-- lang:begin
chat.VOICE_MUTED = "You are muted: nobody hears your voice until the mute ends."
-- lang:end

function chat.voiceModes(mode)
    if mode == chat.MODE.LOCAL or not chat.isMode(mode) then
        return { chat.MODE.LOCAL }
    end
    return { chat.MODE.LOCAL, mode }
end

-- Joins audience lists into one recipient list, each listener once, the speaker left out (no echo).
function chat.voiceRecipients(speaker, lists)
    local seen, out = { [speaker] = true }, {}
    for _, list in ipairs(lists) do
        for _, listener in ipairs(list) do
            if not seen[listener] then
                seen[listener] = true
                out[#out + 1] = listener
            end
        end
    end
    return out
end

-- Three messages within a second each mute the sender for 30 s; a quiet second lowers the streak by one.
-- st = { streak, lastTick } is mutated. Returns true when the mute triggers.
function chat.flood(st, nowMs)
    if nowMs - (st.lastTick or 0) < chat.FLOOD_WINDOW_MS then
        st.streak = (st.streak or 0) + 1
        if st.streak >= chat.FLOOD_STREAK then
            st.streak = 0
            st.lastTick = nowMs
            return true
        end
    elseif (st.streak or 0) > 0 then
        st.streak = st.streak - 1
    end
    st.lastTick = nowMs
    return false
end

-- Prefer a nearby space. A long word continues on the next line without losing a byte or splitting UTF-8.
function chat.split(text)
    text = tostring(text or "")
    if #text <= chat.MAX_LINE then
        return text, nil
    end
    for i = chat.MAX_LINE, chat.MAX_LINE - 40, -1 do
        if text:sub(i, i) == " " then
            return text:sub(1, i - 1), text:sub(i + 1)
        end
    end
    local cut = chat.MAX_LINE
    while cut > 0 and text:byte(cut + 1) >= 0x80 and text:byte(cut + 1) < 0xC0 do
        cut = cut - 1
    end
    if cut == 0 then
        cut = chat.MAX_LINE -- malformed input must still make progress
    end
    return text:sub(1, cut), text:sub(cut + 1)
end

-- The line as MTA's own chat box shows it (a client whose web chat is not running). mode 3 (admin) takes the
-- sender's level colour as "#RRGGBB"; mode "discord" takes the tag ("Discord") in its place.
function chat.format(mode, name, text, freq, levelColour)
    if mode == chat.MODE.LOCAL then
        return string.format("[Local] %s#FFFFFF: %s", name, text)
    elseif mode == chat.MODE.GLOBAL then
        return string.format("[Global] %s#FFFFFF: %s", name, text)
    elseif mode == chat.MODE.ADMIN then
        return string.format("%s[Admin] %s#FFFFFF: %s", levelColour or "#FFFFFF", name, text)
    elseif mode == "me" then
        return string.format("[Local] %s %s", name, text)
    elseif mode == "discord" then
        return string.format("#5865F2[%s] #FFFFFF%s#FFFFFF: %s", levelColour or "Discord", name, text)
    end
    return string.format("[%.2f] %s#FFFFFF: %s", freq or 0, name, text)
end

-- Join and quit lines (upstream player.pwn OnPlayerConnect / OnPlayerDisconnect). The copyright line stays as
-- upstream asked ("DO NOT REMOVE THIS MESSAGE"); the name is in upstream's connect colour B8B8B8; MTA has no
-- player ids, so "NAME (id) has joined" loses the id.
chat.COPYRIGHT = 'Scavenge and Survive #33CCFF(Copyright (C) 2016 Barnaby "Southclaws" Keene)'

-- The broadcast "has joined" line waits for the player's language (auth's playerJoinAnnounced): name, then the
-- language under its own name. A lang template, translated per reader.
-- lang:begin
chat.JOINED = " >  #B8B8B8%s#FFFFFF has joined (%s)"
-- lang:end

-- A language by its English name, which lang then shows in the reader's own language: a Russian speaker's language
-- reads "Russian" to an English reader and "Russo" to a Portuguese one, never "Русский". The game's own codes, and
-- the ISO codes the translator may name as a line's source.
-- lang:begin
chat.LANGUAGES = {
    en = "English",
    es = "Spanish",
    fr = "French",
    pt = "Portuguese",
    ptbr = "Brazilian Portuguese",
    ru = "Russian",
    ro = "Romanian",
    id = "Indonesian",
    bhs = "Bosnian",
    cs = "Czech",
    lv = "Latvian",
    ary = "Moroccan Arabic",
    sr = "Serbian",
    ar = "Arabic",
    de = "German",
    it = "Italian",
    pl = "Polish",
    tr = "Turkish",
    uk = "Ukrainian",
    nl = "Dutch",
    zh = "Chinese",
}
-- lang:end

-- the English name of a language code, or the code itself in capitals when it is not one of the above
function chat.languageName(code)
    code = tostring(code or ""):lower()
    return chat.LANGUAGES[code] or code:upper()
end

-- The last HISTORY_SIZE global lines are replayed to a player who joins, under a header in their language.
chat.HISTORY_SIZE = 6
-- lang:begin
chat.HISTORY_HEADER = " >  #AAAAAARecent global chat:"
-- lang:end

-- Appends a line to list and drops the oldest ones beyond HISTORY_SIZE.
function chat.pushHistory(list, line)
    list[#list + 1] = line
    while #list > chat.HISTORY_SIZE do
        table.remove(list, 1)
    end
end

-- { text, r, g, b } in send order for the joiner; the MoTD line only when one is set.
function chat.joinLines(_, motd)
    local lines = {
        { text = chat.COPYRIGHT, r = 255, g = 170, b = 0 },
    }
    if type(motd) == "string" and motd ~= "" then
        lines[#lines + 1] = { text = " >  MoTD: #33CCFF" .. motd, r = 255, g = 255, b = 0 }
    end
    return lines
end

-- Info commands (upstream player/commands.pwn) as ui showInfo specs (CEGUI windows: a table, or coloured
-- paragraphs from SA-MP dialog text).

-- GENCOMDHELP lines of upstream commands the port leaves out: /restartinfo (the port has no scheduled restart and
-- saves continuously, so upstream's restart and saving notes do not apply).
chat.DROPPED_HELP = { restartinfo = true }

-- Upstream's /help ends with "coded and owned by Southclaws ... all rights reserved"; the port credits both instead.
-- lang:begin
chat.HELP_FOOTER = "Scavenge and Survive by Southclaws, ported to MTA:SA by VIRUXE."
-- lang:end

-- tr(text): the window's own labels in the reader's language (the server passes lang.textFor for the player)
local function identity(s)
    return s
end

-- The /help window: each "#RRGGBB/command - description" line becomes a row in its colour; upstream's other text
-- (the ownership line) gives way to HELP_FOOTER.
function chat.helpWindow(text, tr)
    tr = tr or identity
    local rows = {}
    for line in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do
        local colour, cmd, desc = line:match("^%s*(#%x%x%x%x%x%x)(/%S+)%s+%-%s+(.+)$")
        if cmd and not chat.DROPPED_HELP[cmd:sub(2)] then
            rows[#rows + 1] = { cmd, desc, colour = colour }
        end
    end
    local columns = { tr("Command"), tr("Description") }
    local footer = "#AFAFAF" .. tr(chat.HELP_FOOTER)
    return { title = tr("General Information"), columns = columns, rows = rows, footer = footer }
end

-- /chatinfo: the text as coloured paragraphs.
function chat.textWindow(title, text)
    return { title = title, text = tostring(text or "") }
end

-- /rules: a numbered list of the setting's entries.
function chat.listWindow(title, items, tr)
    tr = tr or identity
    local rows = {}
    for i, item in ipairs(items) do
        rows[#rows + 1] = { tostring(i), item }
    end
    local header = #items == 0 and "#AAAAAA" .. tr("Nothing listed yet.") or nil
    return { title = title, header = header, columns = { "#", title }, rows = rows }
end

-- /admins: every staff account, highest rank first (the query orders them). staff = { { name, rank, colour, online } }
-- with colour "#RRGGBB" of the rank.
function chat.staffWindow(staff, tr)
    tr = tr or identity
    local rows = {}
    for _, s in ipairs(staff) do
        rows[#rows + 1] = { s.name, s.rank, s.online and tr("online") or "", colour = s.colour }
    end
    local header = #staff == 0 and "#AAAAAA" .. tr("No staff yet.") or nil
    local columns = { tr("Name"), tr("Rank"), tr("Status") }
    return { title = tr("Staff"), header = header, columns = columns, rows = rows }
end

-- /credits: the opening line, then one row per contributor.
function chat.creditsWindow(tr)
    tr = tr or identity
    local rows = {}
    for _, c in ipairs(chat.CREDITS) do
        rows[#rows + 1] = { c[1], tr(c[2]) }
    end
    local header = "#FFFF00" .. tr(chat.CREDITS_INTRO)
    local columns = { tr("Contributor"), tr("Contribution") }
    return { title = tr("Credits"), header = header, columns = columns, rows = rows }
end

-- server.rules (upstream settings.ini array): entries separated by "|", blanks dropped.
function chat.listSetting(value)
    local out = {}
    if type(value) ~= "string" then
        return out
    end
    for part in (value .. "|"):gmatch("(.-)|") do
        local item = part:gsub("^%s+", ""):gsub("%s+$", "")
        if item ~= "" then
            out[#out + 1] = item
        end
    end
    return out
end

-- the opening line, then { contributor, contribution }; the texts show in the reader's language
-- lang:begin
chat.CREDITS_INTRO = "Scavenge and Survive was created by Southclaws (www.southcla.ws) and ported to MTA:SA by VIRUXE,"
    .. " with these contributors:"
-- lang:end
chat.CREDITS = {
    { "Y_Less", "Tons of useful code, libraries and conversations" },
    { "Viruxe", "MTA:SA port, anti-cheat work" },
    { "Kadaradam", "Fishing, Trees and lots of bug fixes" },
    { "Eidorian", "French translation" },
    { "Hiddos", "Better water detection code" },
    { "YOLO", "Bosnian/Croatian/Serbian Translation" },
    { "JJ", "Czech Translation" },
    { "KingSergio", "Russian Translation" },
    { "Blacky", "Romanian Translation" },
    { "Reza", "Indonesian Translation" },
    { "PrettyDiamond", "Spanish Translation" },
}
-- the contributions, listed so tools/lang_qa collects them
-- lang:begin
chat.CREDITS_WORK = {
    "Tons of useful code, libraries and conversations",
    "MTA:SA port, anti-cheat work",
    "Fishing, Trees and lots of bug fixes",
    "French translation",
    "Better water detection code",
    "Bosnian/Croatian/Serbian Translation",
    "Czech Translation",
    "Russian Translation",
    "Romanian Translation",
    "Indonesian Translation",
    "Spanish Translation",
}
-- lang:end

return chat
