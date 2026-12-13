-- luacheck: read globals showChat guiGetInputEnabled getCommandsBoundToKey
-- The chat as a web page (web/src/chat, built into web/; the lib module webview's browser in its passive form: a
-- layer only as large as the chat's corner, always there, taking no input until the chat key). It replaces MTA's
-- chat box whole:
--   lines     what players say comes from the server as data (chatLineSent); every other line any resource prints
--             with outputChatBox, on either side, raises onClientChatMessage here, is cancelled and shown as a notice.
--             MTA's own core lines ("* Connected!") raise no event and stay in the F8 console only.
--   typing    the chat key opens the page's input; while it is open every key press is kept from the game
--             (webview), chatInputChanged tells the key handlers of other resources (lib typing), and what is typed
--             goes to the server as chatLineSubmitted or chatCommandIssued.
--   cost      the page repaints only when a line arrives or the player types. Old lines leave by Lua fading the
--             drawn layer after a quiet while, which the page does not see.
--   fallback  until the page says it is ready, and for good on a client whose browser never starts, MTA's own chat
--             box stays and every line is printed into it as before. Chat is never unavailable.
-- Readers of the chat in other resources (dev's rcon "chat", the staff panel, the radio's transmit light) listen to
-- onClientChatMessage: a spoken line is raised as that event too, in its old form, so they need no change.
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, chunkName))()
end
local logic = loadFile("shared/logic/chat.lua", "=chat/chat.lua")
local view = loadFile("shared/logic/chatview.lua", "=chat/chatview.lua")
local MODE = logic.MODE

local PAGE = "web/index.html"
local SCREEN = "chat"
local KEEP = 120 -- also the scrollback limit in ChatRoot.svelte
local QUIET_MS = 14000 -- with no line for this long the chat is put away
local SHOW_MS, HIDE_MS = 90, 600
local WIDTH_REM, HEIGHT_REM = 42, 46 -- of the page's corner of the screen (the page is laid out in rem)
local CHANNEL_MODES = { ["local"] = MODE.LOCAL, global = MODE.GLOBAL, radio = MODE.RADIO, staff = MODE.ADMIN }
local MODE_CHANNELS = { [0] = "local", [1] = "global", [2] = "radio", [3] = "staff" }
-- staff's names MTA's Default ACL denies: staff/client/main.lua has client handlers that forward them for the F8
-- console, and the server sends every staff command to staff itself, so running those here would run them twice
local SERVER_ONLY = { kick = true, ban = true, mute = true, unmute = true, restart = true }
-- lang:begin
local TEXTS = {
    near = "chat.mode.near",
    all = "chat.mode.everyone",
    radio = "common.mode.radio",
    staff = "common.mode.staff",
    nearHint = "chat.mode.nearHint",
    allHint = "chat.mode.everyoneHint",
    radioHint = "chat.mode.radioHint",
    staffHint = "chat.mode.staffHint",
    metres = "chat.mode.metres",
    motd = "chat.info.motdTitle",
}
-- the page's own texts, by the keys it asks for them with (web/src/chat/types.ts CHAT_TEXTS, the same list)
local PAGE_TEXTS = { "chat.page.optional", "chat.page.tab" }
-- lang:end

local web = nil -- the webview; nil when the browser cannot be made
local live = false -- the page is showing the chat (MTA's box is hidden); false: the fallback
local typing = false
local memberQuery = nil -- latest Discord prefix in the open global input
local mode = MODE.GLOBAL
local isStaff = false
local commands = {}
local lines = {} -- the last KEEP lines, as sent to the page
local spoken = {} -- line id -> the server's line, for the fallback's translation line
local nextNoticeId = -1 -- notices are numbered downwards, apart from the server's line ids
local quietTimer = nil
local echoing = false -- a line of our own is passing through onClientChatMessage or outputChatBox

-- the page's unit (its root font size over 16 px), from the whole screen: the page only sees its own corner. Chat is
-- read all the time, so its type never goes below about 13 px however small the screen.
local function unit()
    local sw, sh = guiGetScreenSize()
    return math.max(0.82, math.min(3, math.min(sh / 1080, sw / 1700)))
end

local function rect(sw, sh)
    local u = 16 * unit()
    return 0, 0, math.min(sw, WIDTH_REM * u), math.min(sh, HEIGHT_REM * u)
end

-- the frequency of the radio in use while it is switched on, nil without one or with it off (radio may be restarting)
local function radioFrequency()
    local res = getResourceFromName("radio")
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    local ok, st = pcall(function()
        return exports.radio:activeState()
    end)
    return ok and type(st) == "table" and st.on and tonumber(st.freq) or nil
end

local function channels()
    local freq = radioFrequency()
    local out = {
        { id = "local", label = lang.text(TEXTS.near), hint = lang.text(TEXTS.nearHint) },
        { id = "global", label = lang.text(TEXTS.all), hint = lang.text(TEXTS.allHint) },
    }
    -- the radio tab only while a radio is switched on, or while radio is still the mode (switching a radio off leaves
    -- the mode alone: the tab stays so the player sees where a line goes and can leave it)
    if freq or mode == MODE.RADIO then
        out[#out + 1] = {
            id = "radio",
            label = freq and string.format("%.2f", freq) or lang.text(TEXTS.radio),
            hint = lang.text(TEXTS.radioHint),
        }
    end
    if isStaff or mode == MODE.ADMIN then -- mode and access arrive in separate events
        out[#out + 1] = { id = "staff", label = lang.text(TEXTS.staff), hint = lang.text(TEXTS.staffHint) }
    end
    return out
end

local function pageView()
    local texts = {}
    for _, key in ipairs(PAGE_TEXTS) do
        texts[key] = lang.text(key)
    end
    return {
        unit = unit(),
        channel = MODE_CHANNELS[mode] or "global",
        channels = channels(),
        commands = commands,
        lines = lines,
        texts = texts,
    }
end

local function refresh()
    if live then
        web.update(SCREEN, pageView())
    end
end

-- showing and putting away -----------------------------------------------------------------------------------------

local function stir()
    if not live then
        return
    end
    web.show(1, SHOW_MS)
    if isTimer(quietTimer) then
        killTimer(quietTimer)
    end
    quietTimer = setTimer(function()
        quietTimer = nil
        if live and not typing then
            web.show(0, HIDE_MS)
        end
    end, QUIET_MS, 1)
end

-- lines ------------------------------------------------------------------------------------------------------------

local function keep(line)
    lines[#lines + 1] = line
    if #lines > KEEP then
        local dropped = table.remove(lines, 1)
        spoken[dropped.id] = nil
    end
    if live then
        web.event(SCREEN, "line", line)
        stir()
    end
end

-- a spoken line as the page shows it (web/src/chat/types.ts Line)
local function pageLine(line)
    local kind = MODE_CHANNELS[line.mode] or line.mode -- "me", "discord"
    local where = lang.text(TEXTS.all)
    if kind == "local" or kind == "me" then
        where = lang.text(TEXTS.near)
    elseif kind == "radio" then
        where = string.format("%.2f", tonumber(line.freq) or 0)
    elseif kind == "staff" then
        where = lang.text(TEXTS.staff)
    elseif kind == "discord" then
        where = tostring(line.tag or "Discord")
    end
    return {
        id = line.id,
        kind = kind,
        name = line.name,
        where = where,
        far = tonumber(line.dist) and lang.format(TEXTS.metres, line.dist) or nil,
        text = view.plain(line.text),
        note = line.note,
    }
end

-- the line as MTA's chat box showed it
local function oldLine(line, text)
    local extra = line.mode == "discord" and line.tag or line.colour
    return logic.format(line.mode, line.name, text or line.text, line.freq, extra)
end

-- prints into MTA's own chat box (the fallback), without this script taking the line for a notice
local function printOld(text, rgb)
    echoing = true
    while text do
        local part, rest = logic.split(text)
        outputChatBox(part, rgb[1], rgb[2], rgb[3], true)
        text = rest
    end
    echoing = false
end

-- lets the chat's readers in other resources see a spoken line the web chat shows (they listen to this event)
local function echo(text, rgb)
    echoing = true
    triggerEvent("onClientChatMessage", root, text, rgb[1], rgb[2], rgb[3])
    echoing = false
end

local function colourOf(line)
    return logic.COLOURS[line.mode] or logic.COLOURS[line.mode == "me" and MODE.LOCAL or MODE.GLOBAL]
end

local function spokenLine(line)
    -- During login a line can arrive live and then again among the recent global lines.
    if type(line) ~= "table" or type(line.text) ~= "string" or type(line.id) ~= "number" or spoken[line.id] then
        return
    end
    spoken[line.id] = line
    keep(pageLine(line))
    local old = oldLine(line)
    if live then
        echo(old, colourOf(line))
    else
        printOld(old, colourOf(line))
        if line.note then
            printOld("#AAAAAA" .. tostring(line.note), { 255, 255, 255 })
        end
    end
end

addEventHandler("chatLineSent", localPlayer, spokenLine)

addEventHandler("chatHistorySent", localPlayer, function(list)
    for _, line in ipairs(type(list) == "table" and list or {}) do
        spokenLine(line)
    end
end)

addEventHandler("chatLineTranslated", localPlayer, function(id, text, from)
    local line = spoken[id]
    if not line or type(text) ~= "string" then
        return
    end
    -- the language it was written in, as this reader calls it
    from = lang.text(logic.languageName(from))
    for _, kept in ipairs(lines) do
        if kept.id == id then
            kept.tr = { text = text, from = from }
        end
    end
    if live then
        web.event(SCREEN, "translated", { id = id, text = text, from = from })
        stir()
    else
        printOld(oldLine(line, "#C8EBD2" .. text), colourOf(line))
    end
end)

-- Every other chat line: something a resource printed with outputChatBox, here or on the server. Shown as a notice
-- (a strip off the printed roll), its colour codes read for what they mean (view.notice).
addEventHandler("onClientChatMessage", root, function(text, r, g, b)
    if echoing then
        return
    end
    if live then
        cancelEvent()
    end
    local notice = view.notice(text, r, g, b)
    if notice then
        notice.id = nextNoticeId
        nextNoticeId = nextNoticeId - 1
        keep(notice)
    end
end)

-- The message of the day: a slip of its own, stamped, held above the others. MTA's box gets the old line.
addEventHandler("chatMotdSent", localPlayer, function(text)
    if type(text) ~= "string" or text == "" then
        return
    end
    local id = nextNoticeId
    nextNoticeId = nextNoticeId - 1
    keep({ id = id, kind = "motd", where = lang.text(TEXTS.motd), text = view.plain(text) })
    if not live then
        printOld(logic.motdLine(text), { 255, 255, 0 })
    end
end)

addEventHandler("chatCleared", root, function()
    lines, spoken = {}, {}
    if live then
        web.event(SCREEN, "cleared", {})
        refresh() -- replace the webview's saved lines for a page reload too
    end
end)

-- typing -----------------------------------------------------------------------------------------------------------

-- the names a player box offers: accounts, as the chat shows them (auth tells every client each player's)
local function playerNames()
    local out = {}
    for _, p in ipairs(getElementsByType("player")) do
        local name = getElementData(p, "auth.name")
        out[#out + 1] = type(name) == "string" and name or getPlayerName(p)
    end
    table.sort(out)
    return out
end

local function closeInput()
    if not typing then
        return
    end
    typing = false
    memberQuery = nil
    web.input(false)
    web.event(SCREEN, "input", { on = false })
    triggerEvent("chatInputChanged", root, false)
    stir()
end

local function openInput()
    if typing or not live then
        return
    end
    typing = true
    refresh() -- the radio's frequency on its tab
    web.show(1, SHOW_MS)
    web.input(true)
    web.event(SCREEN, "input", { on = true, players = playerNames() })
    triggerEvent("chatInputChanged", root, true)
end

-- Check the key itself. After rebinding T, getKeyBoundToCommand can return Y (team chat, used by putaway)
-- before the new chat key. Escape must also release the cursor if the page stopped answering.
addEventHandler("onClientKey", root, function(key, press)
    if not press or not live then
        return
    end
    if typing then
        if key == "escape" then
            cancelEvent()
            closeInput()
        end
        return
    end
    if key == "y" or not (getCommandsBoundToKey(key, "down") or {}).chatbox then
        return
    end
    if isMTAWindowActive() or isCursorShowing() or isConsoleActive() or isMainMenuActive() or guiGetInputEnabled() then
        return
    end
    cancelEvent()
    openInput()
end)

local function runCommand(name, args)
    if name == "help" then
        triggerEvent("helpOpened", localPlayer) -- MTA's core owns "help": no handler of ours would ever see it
        return
    end
    local ran = false
    if not SERVER_ONLY[name] then
        ran = executeCommandHandler(name, args) == true
    end
    triggerServerEvent("chatCommandIssued", localPlayer, name, args, ran)
end

local function submit(text)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then
        return
    end
    local name, args = text:match("^/(%S+)%s*(.*)$")
    if name then
        runCommand(name:lower(), args)
    elseif text:sub(1, 1) ~= "/" then
        triggerServerEvent("chatLineSubmitted", localPlayer, text)
    end
end

local function onAction(_, action, args)
    if not typing then
        return
    end
    if action == "send" then
        closeInput() -- a command such as /help can take the cursor itself
        submit(args.text)
    elseif action == "members" and mode == MODE.GLOBAL then
        local query = args.query
        if type(query) == "string" and #query <= 32 and query:match("^[a-zA-Z0-9_.]*$") then
            memberQuery = query
            triggerServerEvent("chatDiscordMembersRequested", localPlayer, query)
        end
    elseif action == "channel" then
        local wanted = CHANNEL_MODES[tostring(args.id)]
        if wanted then
            triggerServerEvent("chatModeRequested", localPlayer, wanted)
        end
    elseif action == "closed" then
        closeInput()
    end
end

-- the server -------------------------------------------------------------------------------------------------------

addEventHandler("chatDiscordMembersSent", localPlayer, function(query, names)
    if typing and mode == MODE.GLOBAL and memberQuery == query and type(names) == "table" then
        memberQuery = nil
        web.event(SCREEN, "members", { query = query, names = names })
    end
end)

addEventHandler("chatModeChanged", root, function(newMode)
    newMode = tonumber(newMode)
    if logic.isMode(newMode) and newMode ~= mode then
        memberQuery = nil
        mode = newMode
        refresh()
    end
end)

-- the radio switched on or off, or retuned: the tabs follow (a moment later: radio's own handler, which activeState
-- reads, may run after this one)
addEventHandler("radioStateChanged", root, function()
    setTimer(refresh, 50, 1)
end)

addEventHandler("chatCommandsListed", localPlayer, function(list, staff)
    if isStaff and not staff then
        closeInput() -- never send a staff draft to the replacement channel
    end
    commands = type(list) == "table" and list or {}
    isStaff = staff == true
    refresh()
end)

lang.onChange(function()
    triggerServerEvent("chatModeQueried", localPlayer) -- the command descriptions are translated on the server
end)

-- the page ---------------------------------------------------------------------------------------------------------

-- Leave MTA's input alone until the player has finished the line they started while the page was loading.
local function syncPage()
    if not web.isAvailable() then
        if live then
            live = false
            closeInput()
            web.close(SCREEN, true)
            showChat(true)
        end
        return
    end
    if live or isChatBoxInputActive() or not web.open(SCREEN, pageView()) then
        return
    end
    live = true
    showChat(false)
    stir()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local ok, made = pcall(function()
        local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
        return webview.create({ page = PAGE, passive = true, rect = rect, onAction = onAction })
    end)
    web = ok and made or nil
    triggerServerEvent("chatModeQueried", localPlayer)
    if web then
        setTimer(syncPage, 250, 0)
    end
end)

-- "showchat 1" in the console brings MTA's box back beside the page
addEventHandler("onClientCoreCommand", root, function(command)
    if live and command == "showchat" then
        showChat(false)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if typing then
        triggerEvent("chatInputChanged", root, false)
    end
    if live then
        showChat(true)
    end
end)

-- exports ----------------------------------------------------------------------------------------------------------

-- where the chat's lines are on the screen: x, y, w, h in pixels (the tutorial points at them); false while MTA's
-- box is used. The page lays them out at 1.3rem, 1.1rem, 33rem wide (web/src/chat/Chat.svelte), about 14rem tall idle.
function getChatRect()
    if not live then
        return false
    end
    local u = 16 * unit()
    return math.floor(1.3 * u), math.floor(1.1 * u), math.floor(33 * u), math.floor(14 * u)
end

-- whether the web chat's input is open (lib typing answers the same from chatInputChanged, without a call)
function isInputActive()
    return typing
end
