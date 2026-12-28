-- Staff resource: commands gated by accounts.admin_level (1 Game Master, 2 Moderator, 3 Administrator, 4 Lead,
-- 5 Developer), the staff action log, mutes, the MOTD and the list-dialog plumbing shared by the command modules
-- (server/moderation.lua, bans.lua, reports.lua, duty.lua, fields.lua). Upstream: gamemodes/sss/core/admin/*.pwn.
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local util = loadstring(exports.lib:getModule("util"), "=lib/util.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local function loadFile(path)
    local f = assert(fileOpen(path, true), "staff: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=staff/" .. path))()
end
local logic = loadFile("shared/logic/staff.lua")

local state = {
    ready = false,
    settings = {},
    muted = {}, -- player -> { untilTick = n | nil (permanent), timer }
    frozen = {}, -- player -> timer | true
    duty = {}, -- player -> { skin = previous skin }
    spectating = {}, -- player -> { target, x, y, z, interior, dimension }
    nametags = {}, -- player -> true
    lists = {}, -- player -> { key, handler, onClose }
    dialogs = {}, -- player -> { key, handler } for the open msgbox/input dialog
    banHolds = {}, -- staff member -> the player their open /ban dialogs froze
    lastKiller = {}, -- player -> name of the last player who killed them (for /report killer)
    kicked = {}, -- player -> true while a delayed kick is pending
    autoBanned = {}, -- player -> true once anticheat's ban was sent (a failed ban clears it)
    ghosts = {}, -- quit spots shown to staff on duty (server/ghosts.lua)
    authed = {}, -- player -> true once authenticated (only those leave a ghost)
}
local ctx = { db = db, net = net, util = util, logic = logic, reg = logic.newRegistry(), state = state }

local function isConsole(p)
    return p ~= nil and getElementType(p) == "console"
end

function ctx.level(p)
    if isConsole(p) then
        return logic.MAX_LEVEL
    end
    return tonumber(exports.auth:getAdminLevel(p)) or 0
end

function ctx.accountId(p)
    if isConsole(p) then
        return nil
    end
    return exports.auth:getAccountId(p) or nil
end

function ctx.name(p)
    if p == nil then
        return "Server"
    end
    if isConsole(p) then
        return "Console"
    end
    return getPlayerName(p)
end

function ctx.lang(p)
    if isConsole(p) then
        return "en"
    end
    return exports.auth:getLanguage(p) or "en"
end

-- A staff teleport or seat warp leaves the player briefly where the game has not caught up yet (a moving vehicle
-- runs into the ped before the warp syncs): `weapons` ignores vehicle and fall damage until this server tick.
-- Server-only element data (not synced).
local TELEPORT_GRACE_MS = 3000
function ctx.teleportGrace(p)
    if isElement(p) then
        setElementData(p, "staff.teleportGrace", getTickCount() + TELEPORT_GRACE_MS, false)
    end
end

-- Chat lines use the upstream " >  " prefix and yellow; #RRGGBB codes inside are honoured.
function ctx.say(p, fmt, ...)
    local msg = string.format(fmt, ...)
    if isConsole(p) or not isElement(p) then
        return outputServerLog("[staff] " .. msg:gsub("#%x%x%x%x%x%x", ""))
    end
    -- "#335984" would be read as a colour code and vanish: an id of six digits or more is written "id 335984"
    outputChatBox(msg:gsub("#(%d%d%d%d%d%d)", "id %1"), p, 255, 255, 0, true)
end

function ctx.sayLang(p, key, ...)
    if not isElement(p) or isConsole(p) then
        return
    end
    outputChatBox(exports.data:t(ctx.lang(p), key, ...), p, 255, 255, 0, true)
end

function ctx.msgAll(fmt, ...)
    outputChatBox(string.format(fmt, ...), root, 255, 255, 0, true)
end

-- Staff-only broadcast (upstream ChatMsgAdmins): every online player at or above minLevel.
function ctx.msgStaff(minLevel, fmt, ...)
    local msg = string.format(fmt, ...)
    for _, p in ipairs(getElementsByType("player")) do
        if ctx.level(p) >= minLevel then
            outputChatBox(msg, p, 255, 255, 0, true)
        end
    end
    outputServerLog("[staff] " .. msg:gsub("#%x%x%x%x%x%x", ""))
end

-- staff.actionTaken for one staff action. actor is a player, the console, nil (the server) or a destroyed element;
-- extra carries the kind's other fields (ok, code, ban_id, ...). The serial lookup's details are the serial itself,
-- which only session.* kinds may carry.
function ctx.event(actor, action, targetName, targetAccountId, details, extra)
    local fields = extra or {}
    if isElement(actor) then
        fields.actor = getElementType(actor) == "player" and actor or ctx.name(actor)
        fields.actor_account_id = ctx.accountId(actor)
    else
        fields.actor = actor == nil and "Server" or "unknown"
    end
    fields.action = action
    fields.target = targetName
    fields.target_account_id = targetAccountId
    fields.details = action ~= "serial" and details ~= nil and tostring(details) or nil
    log.event("staff.actionTaken", fields)
end

-- One row per staff action; the ban/warn procedures write theirs inside their own transaction.
-- extra (optional): more staff.actionTaken fields (item_id = ... puts the row in that item's own timeline).
function ctx.log(actor, action, targetName, targetAccountId, details, extra)
    ctx.event(actor, action, targetName, targetAccountId, details, extra)
    if not state.ready then
        return
    end
    local sql = "INSERT INTO staff_actions (actor_account_id, actor_name, action, target_name, target_account_id,"
        .. " details) VALUES (?, ?, ?, ?, ?, ?)"
    db.exec(sql, { ctx.accountId(actor), ctx.name(actor), action, targetName, targetAccountId, details, n = 6 })
end

function ctx.onlinePlayers()
    local out = {}
    -- by account name (what the chat shows and offers); a client's own nick only before it has logged in
    for _, p in ipairs(getElementsByType("player")) do
        out[#out + 1] = { name = exports.auth:getAccountName(p) or getPlayerName(p), player = p }
    end
    return out
end

function ctx.highestLevelOnline()
    local best = 0
    for _, p in ipairs(getElementsByType("player")) do
        best = math.max(best, ctx.level(p))
    end
    return best
end

-- Finds an online player by (partial) name; the word "me" (any case) is the actor. Returns entry | nil, code.
function ctx.findEntry(actor, query)
    if type(query) == "string" and query:lower() == "me" and isElement(actor) and getElementType(actor) == "player" then
        return { name = getPlayerName(actor), player = actor }, "OK"
    end
    return logic.findPlayer(query, ctx.onlinePlayers())
end

-- Resolves a player by (partial) name for the actor ("me" is the actor), explaining failures in chat.
function ctx.findPlayer(actor, query)
    local entry, code = ctx.findEntry(actor, query)
    if entry then
        return entry.player
    end
    if code == "AMBIGUOUS" then
        ctx.say(actor, " >  '%s' matches more than one player; type more of the name.", tostring(query))
    elseif code == "NOT_FOUND" then
        ctx.say(actor, " >  No player named '%s' is online.", tostring(query))
    else
        ctx.say(actor, " >  Missing player name.")
    end
    return nil
end

-- A player the actor may act on: online, and of a lower staff level (or themselves when allowSelf).
function ctx.target(actor, query, allowSelf)
    local target = ctx.findPlayer(actor, query)
    if not target then
        return nil
    end
    local isSelf = target == actor
    if isSelf and not allowSelf then
        ctx.say(actor, " >  You cannot do that to yourself.")
        return nil
    end
    if not logic.outranks(ctx.level(actor), ctx.level(target), isSelf) then
        ctx.say(actor, " >  %s is staff of your level or higher.", getPlayerName(target))
        return nil
    end
    return target
end

function ctx.lookupAccount(name, cb, actor)
    local sql = "SELECT id, name, admin_level, active, warnings, muted, last_ip, last_serial, registered_at,"
        .. " last_login_at FROM accounts WHERE name = ?"
    db.one(sql, { name }, cb, actor)
end

-- Kick after a short delay so the reason line reaches the client first (upstream KickPlayerDelay, 1 s).
function ctx.kick(target, actor, reason, delayMs)
    if not isElement(target) or state.kicked[target] then
        return false
    end
    state.kicked[target] = true
    setTimer(function(t, a, r)
        if isElement(t) then
            kickPlayer(t, isElement(a) and getElementType(a) == "player" and a or nil, r or "")
        end
    end, delayMs or 1000, 1, target, actor, reason)
    return true
end

-- List dialogs: the server owns the rows and the meaning of each action; the client only draws them as CEGUI
-- windows (client/dialogs.lua) and sends the chosen row and action back as staffListActionSelected. onClose runs
-- when the player closes the list (the right button on level 1, as upstream's "Back"), not when the server
-- replaces or dismisses it.
-- opts (optional): { filter = "text" } adds a search box over the list, pre-filled with the text.
function ctx.openList(p, key, title, rows, buttons, handler, onClose, opts)
    if not isElement(p) or isConsole(p) then
        return ctx.say(p, " >  (dialogs need a connected player)")
    end
    state.lists[p] = { key = key, handler = handler, onClose = onClose }
    triggerClientEvent(p, "staffListOpened", p, key, title, rows, buttons, opts)
end

function ctx.closeList(p)
    state.lists[p] = nil
    if isElement(p) and not isConsole(p) then
        triggerClientEvent(p, "staffListDismissed", p)
    end
end

net.handler("staffListActionSelected", function(player, key, rowId, actionId)
    local open = state.lists[player]
    if not open or open.key ~= key then
        return
    end
    open.handler(rowId, actionId)
end, { rate = 5 })

net.handler("staffListClosed", function(player, key)
    local open = state.lists[player]
    if open and open.key == key then
        state.lists[player] = nil
        if open.onClose then
            open.onClose()
        end
    end
end)

-- Message and input dialogs (style "msgbox", "input" or "password"): handler(accepted, text) runs once with the
-- player's answer. Opening one closes the player's list first; the handler may open the next dialog or list.
function ctx.openDialog(p, key, style, title, body, buttons, handler)
    if not isElement(p) or isConsole(p) then
        return ctx.say(p, " >  (dialogs need a connected player)")
    end
    if state.lists[p] then
        ctx.closeList(p)
    end
    state.dialogs[p] = { key = key, handler = handler }
    local left, right = buttons[1], buttons[2] or ""
    triggerClientEvent(p, "staffDialogOpened", p, key, style, title, body, left, right)
end

net.handler("staffDialogResponded", function(player, key, accepted, text)
    local open = state.dialogs[player]
    if not open or open.key ~= key then
        return
    end
    state.dialogs[player] = nil
    open.handler(accepted == true, tostring(text or ""))
end, { rate = 5 })

-- Runs a registered command for a player or the console: level gate (silent below the level, as upstream's
-- ACMD was), player-only and database checks. Returns whether the command's fn ran.
local function dispatch(p, def, argsText)
    local lvl = ctx.level(p)
    if not logic.canUse(lvl, def.level) then
        ctx.sayLang(p, "staff.command.insufficientAuthority")
        return false
    end
    if def.playerOnly and isConsole(p) then
        ctx.say(p, " >  /%s needs a connected player.", def.name)
        return false
    end
    if def.needsDb ~= false and not state.ready then
        ctx.say(p, " >  The database is unavailable; try again shortly.")
        return false
    end
    def.fn(p, logic.words(argsText), lvl)
    return true
end

-- Registers a command. args is the word list; fn(actor, args, actorLevel).
-- Names in logic.CHAT_BRIDGED (kick, ban, mute, unmute, restart) are MTA console commands too: a player typing
-- them hits the server's hardcoded handler first, the stock Default ACL denies it ("ACL: Access denied") and the
-- script handler below never runs. client/main.lua forwards those through staffCommandIssued instead, and the
-- onPlayerCommand handler cancels the hardcoded path so MTA neither acts on them nor prints the denial. The
-- staff panel (client/panel.lua) sends every command the same way; dispatch applies the same level gate.
function ctx.command(def)
    logic.register(ctx.reg, def)
    for _, name in ipairs({ def.name, unpack(def.aliases or {}) }) do
        addCommandHandler(name, function(p, _, ...)
            dispatch(p, def, table.concat({ ... }, " "))
        end)
    end
end

addEventHandler("onPlayerCommand", root, function(command)
    if logic.CHAT_BRIDGED[command] then
        cancelEvent()
    end
end)

net.handler("staffCommandIssued", function(player, name, argsText)
    local def = ctx.reg.byName[tostring(name)]
    if def then
        dispatch(player, def, tostring(argsText or ""))
    end
end, { rate = 5 })

-- The staff panel's command list for the player's level; empty for players, so the client opens nothing.
net.handler("staffPanelRequested", function(player)
    triggerClientEvent(player, "staffPanelShown", player, logic.panelCommands(ctx.reg, ctx.level(player)))
end, { rate = 2 })

-- ---------------------------------------------------------------------------------------------------------
-- Mutes (upstream admin/mute.pwn + player/chat.pwn), persisted on the account so they survive a relog.

local function persistMute(p, muted, untilTick)
    local id = ctx.accountId(p)
    if not id or not state.ready then
        return
    end
    local secs = untilTick and math.max(1, math.ceil((untilTick - getTickCount()) / 1000)) or nil
    local sql =
        "UPDATE accounts SET muted = ?, mute_until = IF(? IS NULL, NULL, NOW() + INTERVAL ? SECOND) WHERE id = ?"
    db.exec(sql, { muted and 1 or 0, secs, secs, id, n = 4 })
end

function ctx.setMuted(p, muted, seconds, persist)
    local cur = state.muted[p]
    if cur and isTimer(cur.timer) then
        killTimer(cur.timer)
    end
    if not muted then
        state.muted[p] = nil
        if persist ~= false then
            persistMute(p, false)
        end
        return
    end
    local m = { untilTick = seconds and seconds > 0 and (getTickCount() + seconds * 1000) or nil }
    if m.untilTick then
        m.timer = setTimer(function(pl)
            if isElement(pl) then
                ctx.setMuted(pl, false)
                ctx.sayLang(pl, "staff.moderation.unmuted")
            end
        end, seconds * 1000, 1, p)
    end
    state.muted[p] = m
    if persist ~= false then
        persistMute(p, true, m.untilTick)
    end
end

addEventHandler("onPlayerChat", root, function()
    local remaining = logic.muteRemaining(state.muted[source], getTickCount())
    if remaining == nil then
        return
    end
    cancelEvent()
    if remaining == 0 then
        ctx.sayLang(source, "staff.moderation.mutedForever")
    else
        ctx.sayLang(source, "staff.moderation.mutedRemaining", logic.formatDuration(remaining))
    end
end)

-- ---------------------------------------------------------------------------------------------------------
-- Lifecycle

-- Persisted mute of a freshly authenticated (or already connected, after a restart) player.
local function loadMute(p)
    local sql = "SELECT muted, IF(mute_until IS NULL, NULL, GREATEST(0, TIMESTAMPDIFF(SECOND, NOW(), mute_until)))"
        .. " AS remaining FROM accounts WHERE id = ?"
    db.one(sql, { ctx.accountId(p) }, function(row, pl)
        if not row or not isElement(pl) or tonumber(row.muted) ~= 1 then
            return
        end
        local remaining = tonumber(row.remaining)
        if remaining == nil or remaining == false then
            ctx.setMuted(pl, true, nil, false)
        elseif remaining > 0 then
            ctx.setMuted(pl, true, remaining, false)
        else
            persistMute(pl, false)
        end
    end, p)
end

local modules = {}
addEventHandler("playerAuthenticated", root, function()
    if not state.ready then
        return
    end
    loadMute(source)
    modules.moderation.checkAliases(source)
    state.authed[source] = true
    modules.ghosts.clearFor(ctx.accountId(source), getPlayerName(source))
end)

addEventHandler("characterDied", root, function(_, _, killer)
    if isElement(killer) and getElementType(killer) == "player" and killer ~= source then
        state.lastKiller[source] = getPlayerName(killer)
    end
end)

for _, name in ipairs({
    "moderation",
    "bans",
    "reports",
    "bugs",
    "discordshots",
    "ghosts",
    "esp",
    "places",
    "duty",
    "fields",
    "vehicles",
    "spawncheck",
    "replay",
    "items",
    "kits",
    "items_inspect",
}) do
    modules[name] = loadFile("server/" .. name .. ".lua")(ctx)
    ctx[name] = modules[name]
end

local function forget(p)
    local m = state.muted[p]
    if m and isTimer(m.timer) then
        killTimer(m.timer)
    end
    state.muted[p] = nil
    state.lists[p] = nil
    state.dialogs[p] = nil
    state.lastKiller[p] = nil
    state.kicked[p] = nil
    state.autoBanned[p] = nil
    state.authed[p] = nil
    modules.bans.release(p)
    modules.moderation.forget(p)
    modules.duty.forget(p)
    modules.esp.forget(p)
end

-- the quit type, with the reason a kick or ban carried (colour codes stripped)
local function partReason(quitType, reason)
    local text = tostring(quitType or "Quit")
    if type(reason) == "string" and reason ~= "" then
        text = text .. ": " .. reason:gsub("#%x%x%x%x%x%x", "")
    end
    return text
end

addEventHandler("onPlayerQuit", root, function(quitType, reason)
    modules.ghosts.record(source, quitType)
    ctx.msgStaff(4, " >  #B8B8B8%s#FFFFFF has left (%s)", getPlayerName(source), partReason(quitType, reason))
    forget(source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    state.ready = db.connect("staff")
    if not state.ready then
        return
    end
    db.settings(function(map)
        state.settings = map
    end)
    modules.places.load()
    for _, p in ipairs(getElementsByType("player")) do
        if ctx.accountId(p) then
            state.authed[p] = true
            loadMute(p) -- mutes survive a staff restart; never re-raise playerAuthenticated (character would respawn)
            modules.duty.takeHandoff(p) -- and so do duty and spectating
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, p in ipairs(getElementsByType("player")) do
        modules.duty.saveHandoff(p)
        modules.bans.release(p)
        modules.moderation.forget(p)
        modules.duty.forget(p)
    end
end)

-- Exports
-- chat shows it on join (upstream OnPlayerConnect "MoTD: ..."); "" when none is set
function getMotd()
    local motd = state.settings["server.motd"]
    return type(motd) == "string" and motd or ""
end
function getLevel(player)
    return ctx.level(player)
end

-- Runs a staff command (by name or alias) for a player through dispatch, as typed: chat's input sends every staff
-- command here (onPlayerCommand never fires for it), and dev's rcon "cmd" verb too (executeCommandHandler applies
-- the Default ACL, so the bridged names would be denied). Returns whether the command's fn ran.
function runCommand(player, name, argsText)
    local def = ctx.reg.byName[tostring(name)]
    if not def or not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    return dispatch(player, def, tostring(argsText or ""))
end

-- true for a registered staff command name or alias (chat routes those to runCommand)
function hasCommand(name)
    return ctx.reg.byName[tostring(name)] ~= nil
end

-- The slash commands this player can use right now, for chat's autocomplete: { { name, aliases | nil, usage, help } }
-- in registration order. A player without an account is level 0; staffAccessChanged says when to ask again.
function getChatCommands(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return {}
    end
    local lvl = ctx.accountId(player) and ctx.level(player) or 0
    return logic.chatCommands(ctx.reg, lvl, state.duty[player] ~= nil)
end

function isOnDuty(player)
    return state.duty[player] ~= nil
end

-- the player this staff member is spectating, or false
function getSpectateTarget(player)
    local s = state.spectating[player]
    return s and isElement(s.target) and s.target or false
end

-- /freeze state only: isElementFrozen is also true while spectating, at a world button or in the dev studio
function isFrozen(player)
    return state.frozen[player] ~= nil
end

-- anticheat's staff-only warning (upstream ChatMsgAdmins from hack-detect)
function notifyStaff(minLevel, text)
    ctx.msgStaff(tonumber(minLevel) or 1, "%s", tostring(text))
    return true
end

-- anticheat's automatic permanent ban (upstream BanPlayer(playerid, reason, -1, 0)); by_name 'Server'
function autoBan(player, reason)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    return modules.bans.autoBan(player, tostring(reason))
end

-- Put the duty skin back on an on-duty member after something respawned them (character spawns with the stored skin).
function reapplyDutySkin(player)
    local d = state.duty[player]
    if d then
        setElementModel(player, logic.dutySkin(exports.items:isFemaleSkin(d.skin)))
    end
end

function isMuted(player)
    return logic.muteRemaining(state.muted[player], getTickCount()) ~= nil
end

-- chat's flood guard mutes through here so the mute shows in /profile and survives a relog
function mutePlayer(player, seconds, reason)
    if not isElement(player) then
        return false
    end
    ctx.setMuted(player, true, tonumber(seconds) or 0)
    ctx.log(player, "mute_auto", getPlayerName(player), ctx.accountId(player), tostring(reason or ""))
    return true
end

function getLevelColour(player)
    return logic.levelColour(ctx.level(player))
end

-- a staff level's name and colour (r, g, b), for lists other resources draw (chat /admins)
function getLevelStyle(level)
    local c = logic.levelColour(tonumber(level) or 0)
    return logic.levelName(tonumber(level) or 0), c[1], c[2], c[3]
end

function logAction(actorName, action, targetName, details)
    log.event("staff.actionTaken", {
        actor = tostring(actorName or "Server"),
        action = tostring(action),
        target = targetName,
        details = details ~= nil and tostring(details) or nil,
    })
    if not state.ready then
        return false
    end
    local sql = "INSERT INTO staff_actions (actor_name, action, target_name, details) VALUES (?, ?, ?, ?)"
    db.exec(sql, { tostring(actorName or "Server"), tostring(action), targetName, details, n = 4 })
    return true
end
