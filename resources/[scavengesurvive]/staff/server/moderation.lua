-- Level 1-2 moderation: mute, warn, kick, msg, clearchat, aliases, serial, history, staff chat, freeze.
-- Upstream: admin/level1.pwn, level2.pwn (freeze), mute.pwn, freeze.pwn.
return function(ctx)
    local db, logic, state = ctx.db, ctx.logic, ctx.state
    local M = {}

    ctx.command({
        name = "a",
        level = 1,
        usage = "/a <message>",
        help = "Staff chat channel",
        needsDb = false,
        fn = function(p, args)
            local text = logic.tail(args, 1)
            if not text then
                return ctx.say(p, " >  Usage: /a <message>")
            end
            local lvl = ctx.level(p)
            local c = logic.levelColour(lvl)
            local tag = string.format("#%02X%02X%02X[%s] %s:", c[1], c[2], c[3], logic.levelName(lvl), ctx.name(p))
            ctx.msgStaff(1, "%s #FFFFFF%s", tag, text)
        end,
    })

    ctx.command({
        name = "mute",
        level = 1,
        usage = "/mute <player> <seconds|forever> [reason]",
        help = "Mute a player from global chat",
        fn = function(p, args)
            local target = args[1] and ctx.target(p, args[1], false)
            local seconds = logic.parseDuration(args[2] or "")
            if not target or not seconds then
                if not args[1] or not args[2] then
                    ctx.say(p, " >  Usage: /mute <player> <seconds|forever> [reason]")
                elseif target then
                    ctx.say(p, " >  '%s' is not a duration (10m, 2h, 1d or forever).", tostring(args[2]))
                end
                return
            end
            if state.muted[target] then
                return ctx.say(p, " >  Player already muted.")
            end
            local reason = logic.tail(args, 3) or "no reason given"
            ctx.setMuted(target, true, seconds)
            if seconds > 0 then
                ctx.say(p, " >  Muted %s #FFFFFFfor %s.", getPlayerName(target), logic.formatDuration(seconds))
                ctx.sayLang(target, "staff.moderation.mutedFor", seconds, reason)
            else
                ctx.say(p, " >  Muted %s permanently.", getPlayerName(target))
                ctx.sayLang(target, "staff.moderation.mutedReason", reason)
            end
            local details = logic.formatDuration(seconds) .. ": " .. reason
            ctx.log(p, "mute", getPlayerName(target), ctx.accountId(target), details)
        end,
    })

    ctx.command({
        name = "unmute",
        level = 1,
        usage = "/unmute <player>",
        help = "Lift a mute",
        fn = function(p, args)
            local target = args[1] and ctx.target(p, args[1], true)
            if not target then
                return args[1] == nil and ctx.say(p, " >  Usage: /unmute <player>")
            end
            if not state.muted[target] then
                return ctx.say(p, " >  %s is not muted.", getPlayerName(target))
            end
            ctx.setMuted(target, false)
            ctx.say(p, " >  Un-muted %s", getPlayerName(target))
            ctx.sayLang(target, "staff.moderation.unmuted")
            ctx.log(p, "unmute", getPlayerName(target), ctx.accountId(target))
        end,
    })

    ctx.command({
        name = "warn",
        level = 1,
        usage = "/warn <player> <reason>",
        help = "Warn a player; staff.max_warnings warnings = a staff.warn_ban_hours ban",
        fn = function(p, args)
            local target = args[1] and ctx.target(p, args[1], true)
            local reason = logic.tail(args, 2)
            if not target or not reason then
                return (not args[1] or not reason) and ctx.say(p, " >  Usage: /warn <player> <reason>")
            end
            local accountId = ctx.accountId(target)
            if not accountId then
                return ctx.say(p, " >  %s is not logged in yet.", getPlayerName(target))
            end
            local maxWarnings = tonumber(state.settings["staff.max_warnings"]) or 5
            local banSeconds = (tonumber(state.settings["staff.warn_ban_hours"]) or 24) * 3600
            db.call("staff_warn", {
                accountId,
                getPlayerName(target),
                getPlayerIP(target),
                getPlayerSerial(target),
                ctx.accountId(p),
                ctx.name(p),
                reason:sub(1, 128),
                maxWarnings,
                banSeconds,
                n = 9,
            }, function(res, c)
                local payload = res and res.ok and res.payload or nil
                ctx.event(c.actor, "warn", c.name, accountId, c.reason, {
                    ok = payload ~= nil,
                    code = res and res.code or "DB_ERROR",
                    warnings = payload and payload.warnings or nil,
                    max_warnings = maxWarnings,
                    banned = payload and tonumber(payload.banned) == 1 or nil,
                    ban_id = payload and (tonumber(payload.ban_id) or 0) > 0 and payload.ban_id or nil,
                })
                if not isElement(c.actor) then
                    return
                end
                if not res or not res.ok then
                    return ctx.say(c.actor, " >  Warning failed: %s", res and res.code or "db error")
                end
                local warnings = res.payload.warnings
                local fmt = " >  #FFAA00%s#FFFF00 has been warned (%d/%d) for: %s"
                ctx.say(c.actor, fmt, c.name, warnings, maxWarnings, c.reason)
                if isElement(c.target) then
                    ctx.sayLang(c.target, "staff.moderation.warned", warnings, c.reason)
                    if tonumber(res.payload.banned) == 1 then
                        ctx.sayLang(c.target, "staff.moderation.banned", "Getting " .. maxWarnings .. " warnings")
                        ctx.kick(c.target, c.actor, "Banned: " .. maxWarnings .. " warnings")
                    end
                end
                if tonumber(res.payload.banned) == 1 then
                    local line = " >  %s reached %d warnings and was banned for %dh"
                    ctx.msgStaff(1, line, c.name, maxWarnings, banSeconds / 3600)
                end
            end, { actor = p, target = target, name = getPlayerName(target), reason = reason })
        end,
    })

    ctx.command({
        name = "kick",
        level = 1,
        usage = "/kick <player> <reason>",
        help = "Kick a player (becomes a request when higher staff are online)",
        needsDb = false,
        fn = function(p, args, lvl)
            local target = args[1] and ctx.target(p, args[1], true)
            local reason = logic.tail(args, 2)
            if not target or not reason then
                return (not args[1] or not reason) and ctx.say(p, " >  Usage: /kick <player> <reason>")
            end
            local highest = ctx.highestLevelOnline()
            if logic.kickNeedsApproval(lvl, highest) then
                local who = getPlayerName(target)
                local fmt = " >  %s kick request: %s reason: %s (run /kick %s %s to approve)"
                ctx.msgStaff(highest, fmt, ctx.name(p), who, reason, who, reason)
                return ctx.say(p, " >  Higher staff are online; your kick was sent to them as a request.")
            end
            if target == p then
                ctx.msgAll(" >  #FF80FF%s failed and kicked themselves", getPlayerName(target))
            end
            ctx.sayLang(target, "staff.moderation.kicked", reason)
            ctx.msgStaff(1, " >  %s kicked, reason: #33CCFF%s", getPlayerName(target), reason)
            ctx.log(p, "kick", getPlayerName(target), ctx.accountId(target), reason)
            ctx.kick(target, p, reason)
        end,
    })

    local function setIdleKick(p, args)
        local arg = args[1] and args[1]:lower()
        local newState
        local newSeconds = nil
        local secondsNum = tonumber(arg)
        local res = getResourceFromName("anticheat")
        local running = res and getResourceState(res) == "running"

        if secondsNum then
            if secondsNum <= 0 then
                newState = false
            else
                newState = true
                newSeconds = math.floor(secondsNum)
            end
        elseif arg == "on" or arg == "1" or arg == "enable" or arg == "true" then
            newState = true
        elseif arg == "off" or arg == "0" or arg == "disable" or arg == "false" then
            newState = false
        elseif not arg or arg == "" then
            if running then
                newState = not exports.anticheat:isIdleKickEnabled()
            else
                newState = not (state.settings and state.settings["player.idle_kick"] ~= "0")
            end
        else
            return ctx.say(p, " >  Usage: /idlekick [on|off|<seconds>]")
        end

        if running then
            if newSeconds then
                exports.anticheat:setMaxTabOutTime(newSeconds)
            end
            exports.anticheat:setIdleKickEnabled(newState)
        end

        if state.ready then
            if not state.settings then
                state.settings = {}
            end
            state.settings["player.idle_kick"] = newState and "1" or "0"
            local sql = "INSERT INTO settings (skey, svalue) VALUES ('player.idle_kick', ?)"
                .. " ON DUPLICATE KEY UPDATE svalue = VALUES(svalue)"
            db.exec(sql, { newState and "1" or "0" })
            if newSeconds then
                state.settings["player.max_tab_out_time"] = tostring(newSeconds)
                local sql2 = "INSERT INTO settings (skey, svalue) VALUES ('player.max_tab_out_time', ?)"
                    .. " ON DUPLICATE KEY UPDATE svalue = VALUES(svalue)"
                db.exec(sql2, { tostring(newSeconds) })
            end
        end

        local statusStr
        if not newState then
            statusStr = "disabled"
        elseif newSeconds then
            statusStr = string.format("enabled (%ds)", newSeconds)
        else
            local curSeconds = 60
            if running then
                curSeconds = exports.anticheat:getMaxTabOutTime() or 60
            elseif state.settings then
                curSeconds = tonumber(state.settings["player.max_tab_out_time"]) or 60
            end
            statusStr = string.format("enabled (%ds)", curSeconds)
        end

        ctx.msgStaff(1, " >  Idle kick %s by %s.", statusStr, ctx.name(p))
        ctx.log(p, "idlekick_" .. (newState and "on" or "off"), nil, nil, statusStr)
    end

    ctx.command({
        name = "idlekick",
        level = 1,
        usage = "/idlekick [on|off|<seconds>]",
        help = "Toggle the idle / tab-out kick",
        needsDb = false,
        fn = setIdleKick,
    })

    ctx.command({
        name = "toggleidlekick",
        level = 1,
        usage = "/toggleidlekick [on|off|<seconds>]",
        help = "Toggle the idle / tab-out kick",
        needsDb = false,
        fn = setIdleKick,
    })

    ctx.command({
        name = "announce",
        level = 1,
        usage = "/announce <message>",
        help = "Server message to everyone",
        needsDb = false,
        fn = function(p, args)
            local text = logic.tail(args, 1)
            if not text then
                return ctx.say(p, " >  Usage: /announce <message>")
            end
            ctx.msgAll(" >  #33CCFF%s", text)
            ctx.log(p, "msg", nil, nil, text:sub(1, 255))
        end,
    })

    ctx.command({
        name = "tell",
        level = 1,
        usage = "/tell <player> <message>",
        help = "Server message to one player (partial names work)",
        needsDb = false,
        fn = function(p, args)
            local text = logic.tail(args, 2)
            if not args[1] or not text then
                return ctx.say(p, " >  Usage: /tell <player> <message>")
            end
            local target = ctx.findPlayer(p, args[1])
            if not target then
                return
            end
            ctx.say(target, " >  #33CCFF%s", text)
            ctx.say(p, " >  Sent to %s.", getPlayerName(target))
            ctx.log(p, "tell", getPlayerName(target), ctx.accountId(target), text:sub(1, 255))
        end,
    })

    ctx.command({
        name = "clearchat",
        level = 1,
        usage = "/clearchat",
        help = "Clear everyone's chat box",
        needsDb = false,
        fn = function(p)
            clearChatBox(root)
            -- the web chat's boxes: chat handles it and tells its clients
            triggerEvent("chatClearRequested", root)
            ctx.log(p, "clearchat")
        end,
    })

    -- Other accounts seen from the same IP and/or serial (upstream /aliases i/h/a; the serial replaces gpci).
    local ALIAS_MATCH = {
        both = "((serial IS NOT NULL AND serial = ?) OR (ip IS NOT NULL AND ip = ?))",
        ip = "(ip IS NOT NULL AND ip = ?)",
        serial = "(serial IS NOT NULL AND serial = ?)",
    }
    ctx.command({
        name = "aliases",
        level = 1,
        usage = "/aliases <name> [i|s]",
        help = "Accounts that share this account's IP or serial (i = IP only, s = serial only)",
        fn = function(p, args)
            local mode = logic.aliasMode(args[2])
            if not args[1] or not mode then
                return ctx.say(p, " >  Usage: /aliases <name> [i|s]")
            end
            ctx.lookupAccount(args[1], function(row, actor)
                if not row then
                    return ctx.say(actor, " >  The account '%s' does not exist.", args[1])
                end
                if (tonumber(row.admin_level) or 0) > ctx.level(actor) and row.name ~= ctx.name(actor) then
                    return ctx.say(actor, " >  No aliases found for %s", row.name)
                end
                local params = { row.name, row.last_serial, row.last_ip, n = 3 }
                if mode == "ip" then
                    params = { row.name, row.last_ip, n = 2 }
                elseif mode == "serial" then
                    params = { row.name, row.last_serial, n = 2 }
                end
                local sql = "SELECT DISTINCT name FROM connection_log WHERE name <> ? AND "
                    .. ALIAS_MATCH[mode]
                    .. " ORDER BY name LIMIT 32"
                db.query(sql, params, function(rows, a)
                    if not rows then
                        return ctx.say(a, " >  An error occurred.")
                    end
                    if #rows == 0 then
                        return ctx.say(a, " >  No aliases found for %s", row.name)
                    end
                    local names = {}
                    for _, r in ipairs(rows) do
                        names[#names + 1] = r.name
                    end
                    ctx.say(a, " >  %s (%d): #33CCFF%s", row.name, #names, table.concat(names, ", "))
                    ctx.log(a, "aliases", row.name, row.id, mode)
                end, actor)
            end, p)
        end,
    })

    -- Names seen with a raw serial (upstream's player-list "accounts by gpci hash" view). Accounts that
    -- outrank the caller stay hidden, as /aliases hides them.
    ctx.command({
        name = "serial",
        level = 1,
        usage = "/serial <serial>",
        help = "Names seen with a serial (32 hex digits, see /ip or /history)",
        fn = function(p, args)
            local serial = logic.normaliseSerial(args[1])
            if not serial then
                return ctx.say(p, " >  Usage: /serial <serial> (32 hex digits)")
            end
            local sql = "SELECT c.name, MAX(COALESCE(a.admin_level, 0)) AS lvl FROM connection_log c"
                .. " LEFT JOIN accounts a ON a.id = c.account_id WHERE c.serial = ? GROUP BY c.name ORDER BY c.name"
                .. " LIMIT 32"
            db.query(sql, { serial }, function(rows, a)
                if not rows then
                    return ctx.say(a, " >  An error occurred.")
                end
                local names, level, own = {}, ctx.level(a), ctx.name(a)
                for _, r in ipairs(rows) do
                    if (tonumber(r.lvl) or 0) <= level or r.name == own then
                        names[#names + 1] = r.name
                    end
                end
                if #names == 0 then
                    return ctx.say(a, " >  No names found for serial %s", serial)
                end
                ctx.say(a, " >  %s (%d): #33CCFF%s", serial, #names, table.concat(names, ", "))
                ctx.log(a, "serial", nil, nil, serial)
            end, p)
        end,
    })

    ctx.command({
        name = "history",
        level = 1,
        usage = "/history <name> [n]",
        help = "Last n (default 10) connections of an account: date, IP, serial",
        fn = function(p, args)
            if not args[1] then
                return ctx.say(p, " >  Usage: /history <name> [n]")
            end
            local n = math.min(50, math.max(1, tonumber(args[2]) or 10))
            ctx.lookupAccount(args[1], function(row, actor)
                if not row then
                    return ctx.say(actor, " >  The account '%s' does not exist.", args[1])
                end
                if (tonumber(row.admin_level) or 0) > ctx.level(actor) and row.name ~= ctx.name(actor) then
                    return ctx.say(actor, " >  No history found for %s", row.name)
                end
                local sql = "SELECT DATE_FORMAT(joined_at, '%Y-%m-%d %H:%i') AS at_, ip, serial FROM connection_log"
                    .. " WHERE account_id = ? ORDER BY joined_at DESC LIMIT "
                    .. n
                db.query(sql, { row.id }, function(rows, a)
                    if not rows or #rows == 0 then
                        return ctx.say(a, " >  No history found for %s", row.name)
                    end
                    local lines = {}
                    for _, r in ipairs(rows) do
                        local label =
                            string.format("%s  %s  %s", r.at_, tostring(r.ip or "-"), tostring(r.serial or "-"))
                        lines[#lines + 1] = { id = r.at_, label = label }
                    end
                    ctx.openList(a, "history", "History of " .. row.name, lines, { "Close", "Close" }, function()
                        ctx.closeList(a)
                    end)
                    ctx.log(a, "history", row.name, row.id)
                end, actor)
            end, p)
        end,
    })

    -- Freeze (upstream FreezePlayer): no movement and no controls, optionally for n seconds.
    local function unfreeze(target, silent)
        local t = state.frozen[target]
        if isTimer(t) then
            killTimer(t)
        end
        state.frozen[target] = nil
        if not isElement(target) then
            return
        end
        setElementFrozen(target, false)
        local ko = exports.character:isKnockedOut(target) or exports.character:isPlayerCuffed(target)
        if not ko then
            toggleAllControls(target, true, true, false)
        end
        if not silent then
            ctx.sayLang(target, "staff.moderation.unfrozen")
        end
    end
    M.unfreeze = unfreeze

    local function freeze(target)
        if isTimer(state.frozen[target]) then
            killTimer(state.frozen[target])
        end
        setElementFrozen(target, true)
        toggleAllControls(target, false, true, false)
        state.frozen[target] = true
    end
    -- for the /ban dialogs, which hold the target still while the reason and duration are typed
    ctx.freeze, ctx.unfreeze = freeze, unfreeze

    ctx.command({
        name = "freeze",
        level = 2,
        usage = "/freeze <player> [seconds]",
        help = "Freeze a player in place",
        needsDb = false,
        fn = function(p, args)
            local target = args[1] and ctx.target(p, args[1], true)
            if not target then
                return args[1] == nil and ctx.say(p, " >  Usage: /freeze <player> [seconds]")
            end
            local seconds = tonumber(args[2]) or 0
            freeze(target)
            if seconds > 0 then
                state.frozen[target] = setTimer(unfreeze, seconds * 1000, 1, target)
                ctx.say(p, " >  Frozen %s for %d seconds", getPlayerName(target), seconds)
                ctx.sayLang(target, "staff.moderation.frozenTimed", seconds)
            else
                ctx.say(p, " >  Frozen %s", getPlayerName(target))
                ctx.sayLang(target, "staff.moderation.frozen")
            end
            ctx.log(p, "freeze", getPlayerName(target), ctx.accountId(target), seconds > 0 and (seconds .. "s") or nil)
        end,
    })

    ctx.command({
        name = "unfreeze",
        level = 2,
        usage = "/unfreeze <player>",
        help = "Unfreeze a player",
        needsDb = false,
        fn = function(p, args)
            local target = args[1] and ctx.findPlayer(p, args[1])
            if not target then
                return args[1] == nil and ctx.say(p, " >  Usage: /unfreeze <player>")
            end
            if not state.frozen[target] then
                return ctx.say(p, " >  %s is not frozen.", getPlayerName(target))
            end
            unfreeze(target)
            ctx.say(p, " >  Unfrozen %s", getPlayerName(target))
            ctx.log(p, "unfreeze", getPlayerName(target), ctx.accountId(target))
        end,
    })

    -- upstream level5.pwn /setskill ran PlayerGainSkillExperience with the amount as mult on the caller; the port
    -- sets the value outright (0..1) on the caller or a named player (character skills, #93)
    ctx.command({
        name = "setskill",
        level = 5,
        usage = "/setskill <skill> <0-1> [player]",
        help = "Set a character skill",
        needsDb = false,
        fn = function(p, args)
            local amount = tonumber(args[2])
            if not args[1] or not amount then
                return ctx.say(p, " >  Usage: /setskill <skill> <0-1> [player]")
            end
            local target = args[3] and ctx.target(p, args[3], true) or (not args[3] and p)
            if not target or not isElement(target) then
                return
            end
            local v = exports.character:setSkill(target, args[1], amount)
            if not v then
                return ctx.say(p, " >  %s has no character, or the skill name is not valid.", getPlayerName(target))
            end
            ctx.say(p, " >  %s: %s = %.2f", getPlayerName(target), args[1], v)
            local details = string.format("%s=%.3f", args[1], v)
            ctx.log(p, "setskill", getPlayerName(target), ctx.accountId(target), details)
        end,
    })

    -- upstream level5.pwn /knockout set the caller's knockout time; the port sets it on the caller or a named player,
    -- and 0 wakes them at once (a long wound knockout otherwise has no way out)
    ctx.command({
        name = "knockout",
        level = 5,
        usage = "/knockout <ms> [player]",
        help = "Set a knockout time, 0 wakes up",
        needsDb = false,
        fn = function(p, args)
            local ms = tonumber(args[1])
            if not ms or ms < 0 then
                return ctx.say(p, " >  Usage: /knockout <ms> [player]")
            end
            local target = args[2] and ctx.target(p, args[2], true) or (not args[2] and p)
            if not target or not isElement(target) then
                return
            end
            if exports.character:isKnockedOut(target) then
                exports.character:wakeUpPlayer(target)
            end
            if ms > 0 and not exports.character:knockOutPlayer(target, ms) then
                return ctx.say(p, " >  %s has no living character.", getPlayerName(target))
            end
            ctx.say(p, " >  %s: knockout time set to %d ms", getPlayerName(target), ms)
            ctx.log(p, "knockout", getPlayerName(target), ctx.accountId(target), tostring(ms))
        end,
    })

    -- Not upstream (its level5.pwn /health only set the caller's own hp); restores hp to full, stops the bleeding and
    -- removes every wound and the wound infection and wakes a knockout, on the caller or a named player. Food is left
    -- alone.
    ctx.command({
        name = "heal",
        level = 3,
        usage = "/heal [player]",
        help = "Restore a player's health, stop their bleeding, remove their wounds and wake them from a knockout",
        needsDb = false,
        fn = function(p, args)
            local target = args[1] and ctx.target(p, args[1], true) or (not args[1] and p)
            if not target or not isElement(target) then
                return
            end
            local wounds = exports.character:healCharacter(target)
            if not wounds then
                return ctx.say(p, " >  %s has no living character.", getPlayerName(target))
            end
            ctx.say(p, " >  Healed %s (%d wounds removed)", getPlayerName(target), wounds)
            if target ~= p then
                ctx.say(target, " >  You were healed by staff.")
            end
            ctx.log(p, "heal", getPlayerName(target), ctx.accountId(target))
        end,
    })

    -- Not upstream: set the food (/hunger) or thirst bar to 0-100 on the caller or a named player. Lowering it on an
    -- on-duty player is refused by character's modifyStat, the same as any harm while on duty.
    for _, c in ipairs({ { name = "hunger", stat = "food" }, { name = "thirst", stat = "thirst" } }) do
        ctx.command({
            name = c.name,
            level = 3,
            usage = "/" .. c.name .. " <0-100> [player]",
            help = "Set a player's " .. c.stat .. " (100 is full)",
            needsDb = false,
            fn = function(p, args)
                local v = tonumber(args[1])
                if not v or v < 0 or v > 100 then
                    return ctx.say(p, " >  Usage: /%s <0-100> [player]", c.name)
                end
                local target = args[2] and ctx.target(p, args[2], true) or (not args[2] and p)
                if not target or not isElement(target) then
                    return
                end
                local st = exports.character:getStats(target)
                if not st then
                    return ctx.say(p, " >  %s has no living character.", getPlayerName(target))
                end
                local now = exports.character:modifyStat(target, c.stat, v - st[c.stat])
                ctx.say(
                    p,
                    " >  %s: %s set to %d",
                    getPlayerName(target),
                    c.stat,
                    math.floor((tonumber(now) or v) + 0.5)
                )
                ctx.log(p, c.name, getPlayerName(target), ctx.accountId(target), tostring(v))
            end,
        })
    end

    -- Not upstream: deletes one world vehicle with its trunk, the only way a sunk one goes (vehicles/server/ground).
    -- The world is blacked out for everyone but staff on duty (world/client/blackout.lua); this lights the city for the
    -- caller only, off duty too, to look at something, until they toggle it again or reconnect.
    local litFor = {}
    ctx.command({
        name = "lights",
        level = 1,
        playerOnly = true,
        usage = "/lights",
        help = "Toggle the city lights for yourself (the world is blacked out)",
        needsDb = false,
        fn = function(p)
            litFor[p] = not litFor[p] or nil
            triggerClientEvent(p, "playerBlackoutChanged", p, not litFor[p])
            ctx.say(p, " >  City lights %s for you.", litFor[p] and "on" or "off")
        end,
    })
    addEventHandler("onPlayerQuit", root, function()
        litFor[source] = nil
    end)

    -- By database id (the on-duty ESP label shows it), else the one the caller sits in, else the nearest within 10 m.
    ctx.command({
        name = "delveh",
        aliases = { "dv" },
        level = 3,
        usage = "/delveh [vehicle id]",
        help = "Delete a vehicle (by id, the one you are in, or the nearest)",
        needsDb = false,
        fn = function(p, args)
            local veh
            if args[1] then
                local id = tonumber(args[1])
                veh = id and exports.vehicles:getVehicleById(id)
                if not veh then
                    return ctx.say(p, " >  No vehicle with id %s.", args[1])
                end
            elseif isElement(p) then
                veh = getPedOccupiedVehicle(p)
                if not veh then
                    local x, y, z = getElementPosition(p)
                    local best = 10
                    for _, v in ipairs(getElementsWithinRange(x, y, z, best, "vehicle")) do
                        local d = getDistanceBetweenPoints3D(x, y, z, getElementPosition(v))
                        if d <= best and getElementDimension(v) == getElementDimension(p) then
                            veh, best = v, d
                        end
                    end
                end
            end
            if not veh then
                return ctx.say(p, " >  Usage: /delveh [vehicle id] (or stand within 10 m of one)")
            end
            local id, name = exports.vehicles:deleteVehicle(veh, isElement(p) and p or nil)
            if not id then
                return ctx.say(p, " >  That vehicle is not a world vehicle.")
            end
            ctx.say(p, " >  Deleted %s #%d", name, id)
            ctx.log(p, "delveh", nil, nil, string.format("%s #%d", name, id))
        end,
    })

    -- After every login (upstream CheckForExtraAccounts): other names from this IP or serial, their highest staff
    -- level and whether any is banned. Catches a name banned while offline, whose bans row has no IP or serial yet.
    local ALIAS_LOGIN_SQL = "SELECT c.name, MAX(COALESCE(a.admin_level, 0)) AS lvl, MAX(EXISTS(SELECT 1 FROM bans b"
        .. " WHERE b.name = c.name AND b.active = 1 AND (b.expires_at IS NULL OR b.expires_at > NOW()))) AS banned"
        .. " FROM connection_log c LEFT JOIN accounts a ON a.id = c.account_id"
        .. " WHERE c.name <> ? AND (c.serial = ? OR c.ip = ?) GROUP BY c.name ORDER BY c.name LIMIT 32"
    function M.checkAliases(p)
        local params = { getPlayerName(p), getPlayerSerial(p), getPlayerIP(p) }
        db.query(ALIAS_LOGIN_SQL, params, function(rows, pl)
            if not rows or not isElement(pl) then
                return
            end
            local staffOnline = 0
            for _, other in ipairs(getElementsByType("player")) do
                if ctx.level(other) >= 1 then
                    staffOnline = staffOnline + 1
                end
            end
            local report = logic.aliasReport(rows, staffOnline)
            if not report then
                return
            end
            if report.banned then
                ctx.msgStaff(1, "#FF5050 >  Warning: One or more of those aliases is banned!")
            end
            if report.kick then
                ctx.util.log("staff", "info", "%s kicked: banned alias among %s", getPlayerName(pl), report.list)
                return ctx.kick(pl, nil, logic.ALIAS_BANNED_KICK)
            end
            ctx.msgStaff(report.level, " >  Aliases: #33CCFF(%d)#FFAA00 %s", report.count, report.list)
        end, p)
    end

    function M.forget(p)
        if state.frozen[p] then
            unfreeze(p, true)
        end
    end

    return M
end
