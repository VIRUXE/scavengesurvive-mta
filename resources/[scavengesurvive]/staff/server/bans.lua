-- Bans, whitelist and account administration. Upstream: admin/ban.pwn, ban-command.pwn, ban-list.pwn,
-- level2.pwn (ban/unban/banlist/banned), level3.pwn (whitelist/ip/setactive/resetpassword), player/whitelist.pwn.
-- Bans live in MariaDB (the bans table, sql/schema.sql) and are enforced by auth on join; MTA's own ban list
-- is not used, so a ban follows the name, IP and serial recorded here.
return function(ctx)
    local db, logic, state = ctx.db, ctx.logic, ctx.state
    local M = {}

    local function banNow(actor, name, account, ip, serial, reason, seconds, online)
        db.call("staff_ban", {
            name,
            account and account.id or nil,
            ip,
            serial,
            reason:sub(1, 128),
            ctx.accountId(actor),
            ctx.name(actor),
            seconds,
            n = 8,
        }, function(res, c)
            if not res or not res.ok then
                ctx.event(c.actor, "ban", c.name, c.accountId, c.reason, {
                    ok = false,
                    code = res and res.code or "DB_ERROR",
                })
                if c.online then
                    state.autoBanned[c.online] = nil
                end
                return ctx.say(c.actor, " >  Ban failed: %s", res and res.code or "db error")
            end
            ctx.event(c.actor, "ban", c.name, c.accountId, c.reason, {
                ok = true,
                ban_id = res.payload.ban_id,
                expires_at = res.payload.expires_at or nil,
                duration_s = seconds,
            })
            local until_ = seconds > 0 and ("until " .. tostring(res.payload.expires_at)) or "forever"
            ctx.msgStaff(1, " >  %s banned #33CCFF%s#FFFF00 (%s): %s", ctx.name(c.actor), c.name, until_, c.reason)
            if isElement(c.online) then
                ctx.sayLang(c.online, "staff.moderation.banned", c.reason)
                ctx.kick(c.online, c.actor, "Banned: " .. c.reason)
            end
        end, { actor = actor, name = name, reason = reason, online = online, accountId = account and account.id })
    end

    -- anticheat: a permanent ban by the server itself, never against staff (upstream skipped admins on duty)
    function M.autoBan(player, reason)
        if ctx.level(player) > 0 or state.autoBanned[player] then
            return false
        end
        state.autoBanned[player] = true
        local account = ctx.accountId(player) and { id = ctx.accountId(player) } or nil
        banNow(nil, getPlayerName(player), account, getPlayerIP(player), getPlayerSerial(player), reason, 0, player)
        return true
    end

    -- An online player or an offline account the actor outranks: go(actor, { name, account, ip, serial, online }).
    local function resolveTarget(p, lvl, query, go)
        local entry = ctx.findEntry(p, query)
        if entry then
            local target = entry.player
            if target == p then
                return ctx.say(p, " >  You cannot ban yourself.")
            end
            if ctx.level(target) > 0 and not logic.outranks(lvl, ctx.level(target), false) then
                return ctx.say(p, " >  %s is staff of your level or higher.", entry.name)
            end
            local account = ctx.accountId(target) and { id = ctx.accountId(target) } or nil
            local t =
                { name = entry.name, account = account, ip = getPlayerIP(target), serial = getPlayerSerial(target) }
            t.online = target
            return go(p, t)
        end
        -- offline: the account supplies the last IP and serial
        ctx.lookupAccount(query, function(row, actor)
            if not row then
                return ctx.say(actor, " >  The account '%s' does not exist.", query)
            end
            local level = tonumber(row.admin_level) or 0
            if level > 0 and not logic.outranks(lvl, level, false) then
                return ctx.say(actor, " >  %s is staff of your level or higher.", row.name)
            end
            go(actor, { name = row.name, account = row, ip = row.last_ip or nil, serial = row.last_serial or nil })
        end, p)
    end

    -- Upstream ban-command.pwn: the reason input, then the duration input (Back returns to the reason). Upstream
    -- banned the name as "Pending" before the first dialog; the port freezes an online target instead and bans once
    -- both answers are in, so Cancel leaves no ban behind. state.banHolds: actor -> the target it froze.
    local askReason

    local function hold(actor, t)
        M.release(actor)
        if isElement(t.online) and not state.frozen[t.online] then
            ctx.freeze(t.online)
            ctx.sayLang(t.online, "staff.moderation.frozen")
            state.banHolds[actor] = t.online
        end
    end

    -- Cancel, or the actor left mid-dialog: unfreeze the target the ban dialogs froze.
    function M.release(actor)
        local target = state.banHolds[actor]
        state.banHolds[actor] = nil
        if isElement(target) and state.frozen[target] then
            ctx.unfreeze(target)
        end
    end

    local function askDuration(actor, t, reason)
        local function answered(ok, text)
            if not ok then
                return askReason(actor, t)
            end
            local seconds = logic.parseDuration(text)
            if not seconds then
                return askDuration(actor, t, reason)
            end
            state.banHolds[actor] = nil -- the ban kicks the target; nothing to unfreeze
            banNow(actor, t.name, t.account, t.ip, t.serial, reason, seconds, t.online)
        end
        local body = "Enter the ban duration below: a number and m, h, d, w or mo (30m, 12h, 3 days, 2 weeks, 1 month)."
            .. " Type 'forever' for a permanent ban."
        local title, buttons = "Please enter ban duration", { "Continue", "Back" }
        ctx.openDialog(actor, "ban_duration", "input", title, body, buttons, answered)
    end

    askReason = function(actor, t)
        local function answered(ok, text)
            if not ok then
                return M.release(actor)
            end
            local reason = logic.trim(text)
            if reason == "" then
                return askReason(actor, t)
            end
            askDuration(actor, t, reason)
        end
        local body = "Enter the ban reason for "
            .. t.name
            .. " below. The character limit is 128."
            .. " After this screen you can choose the ban duration."
        local title, buttons = "Please enter ban reason", { "Continue", "Cancel" }
        ctx.openDialog(actor, "ban_reason", "input", title, body, buttons, answered)
    end

    ctx.command({
        name = "ban",
        level = 2,
        usage = "/ban <player|name> [<duration|forever> <reason>]",
        help = "Ban an account by name, IP and serial (duration: 30m, 12h, 3d, 2w, 1mo, forever); the name alone asks",
        fn = function(p, args, lvl)
            if args[1] and not args[2] then
                return resolveTarget(p, lvl, args[1], function(actor, t)
                    hold(actor, t)
                    askReason(actor, t)
                end)
            end
            local seconds = logic.parseDuration(args[2] or "")
            local reason = logic.tail(args, 3)
            if not args[1] or not seconds or not reason then
                if args[2] and not seconds then
                    return ctx.say(p, " >  '%s' is not a duration (30m, 12h, 3d, 2w, 1mo or forever).", args[2])
                end
                return ctx.say(p, " >  Usage: /ban <player|name> [<duration|forever> <reason>]")
            end
            resolveTarget(p, lvl, args[1], function(actor, t)
                banNow(actor, t.name, t.account, t.ip, t.serial, reason, seconds, t.online)
            end)
        end,
    })

    -- Shared by /unban and the ban list's Unban row; done(actor) runs after the procedure answered.
    local function unbanNow(actor, name, done)
        db.call("staff_unban", { name, ctx.accountId(actor), ctx.name(actor), n = 3 }, function(res, c)
            ctx.event(c.actor, "unban", c.name, nil, nil, {
                ok = res and res.ok == true or false,
                code = res and res.code or "DB_ERROR",
                lifted = res and res.payload and res.payload.lifted or nil,
            })
            if not res then
                ctx.say(c.actor, " >  An error occurred.")
            elseif not res.ok then
                ctx.say(c.actor, " >  Player '%s' is not banned.", c.name)
            else
                ctx.msgStaff(1, " >  %s unbanned #33CCFF%s", ctx.name(c.actor), c.name)
            end
            if c.done then
                c.done(c.actor)
            end
        end, { actor = actor, name = name, done = done })
    end

    ctx.command({
        name = "unban",
        level = 2,
        usage = "/unban <name>",
        help = "Lift every active ban on a name",
        fn = function(p, args)
            if not args[1] then
                return ctx.say(p, " >  Usage: /unban <name>")
            end
            unbanNow(p, args[1])
        end,
    })

    local BAN_SELECT = "SELECT name, reason, by_name, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS created,"
        .. " DATE_FORMAT(expires_at, '%Y-%m-%d %H:%i') AS expires_at FROM bans"
        .. " WHERE active = 1 AND (expires_at IS NULL OR expires_at > NOW())"

    local function showBanList(p)
        db.query(BAN_SELECT .. " ORDER BY created_at DESC LIMIT 100", {}, function(rows, actor)
            if not rows then
                return ctx.say(actor, " >  An error occurred while reading the ban list.")
            end
            if #rows == 0 then
                ctx.closeList(actor) -- a refresh after the last Unban row action leaves no list to show
                return ctx.say(actor, " >  No bans to list.")
            end
            -- not executeCommandHandler: that needs an ACL right (function.executeCommandHandler) staff does not hold
            ctx.openList(actor, "bans", "Bans (" .. #rows .. ")", logic.banRows(rows), nil, function(rowId, actionId)
                if actionId == "unban" and rowId ~= "none" then
                    unbanNow(actor, tostring(rowId), showBanList)
                end
            end)
        end, p)
    end

    ctx.command({ name = "banlist", level = 2, usage = "/banlist", help = "List active bans", fn = showBanList })

    ctx.command({
        name = "banned",
        level = 2,
        usage = "/banned <name>",
        help = "Show whether and why a name is banned",
        fn = function(p, args)
            if not args[1] then
                return ctx.say(p, " >  Usage: /banned <name>")
            end
            db.one(BAN_SELECT .. " AND name = ? ORDER BY created_at DESC", { args[1] }, function(row, actor)
                if row == false then
                    return ctx.say(actor, " >  An error occurred.")
                end
                if not row then
                    return ctx.say(actor, " >  Player '%s' #33CCFFisn't #FFFF00banned.", args[1])
                end
                local until_ = row.expires_at and row.expires_at ~= false and ("until " .. row.expires_at) or "forever"
                local fmt = " >  %s: banned %s by %s, %s. Reason: #33CCFF%s"
                ctx.say(actor, fmt, row.name, row.created, row.by_name, until_, row.reason)
            end, p)
        end,
    })

    -- Whitelist: rows in `whitelist`, the switch in settings server.whitelist; auth enforces it at login and gives
    -- players already on a countdown when it turns on.
    local function setWhitelistEnabled(p, flag)
        state.settings["server.whitelist"] = flag and "1" or "0"
        local sql = "INSERT INTO settings (skey, svalue) VALUES ('server.whitelist', ?)"
            .. " ON DUPLICATE KEY UPDATE svalue = VALUES(svalue)"
        db.exec(sql, { flag and "1" or "0" })
        exports.auth:setWhitelistEnabled(flag)
        local on = " >  Whitelist activated, only whitelisted players may join."
        ctx.msgStaff(1, flag and on or " >  Whitelist deactivated, anyone may join.")
        ctx.log(p, flag and "whitelist_on" or "whitelist_off")
    end

    -- /whitelist auto (upstream level3.pwn): auth turns the whitelist off while level 2+ staff are on.
    local function toggleWhitelistAuto(p)
        local flag = not exports.auth:isWhitelistAuto()
        state.settings["server.whitelist_auto"] = flag and "1" or "0"
        local sql = "INSERT INTO settings (skey, svalue) VALUES ('server.whitelist_auto', ?)"
            .. " ON DUPLICATE KEY UPDATE svalue = VALUES(svalue)"
        db.exec(sql, { flag and "1" or "0" })
        exports.auth:setWhitelistAuto(flag)
        ctx.msgStaff(1, " >  Whitelist automatic toggle %s.", flag and "activated" or "deactivated")
        ctx.log(p, flag and "whitelist_auto_on" or "whitelist_auto_off")
    end

    ctx.command({
        name = "whitelist",
        level = 3,
        usage = "/whitelist add|remove|?|list|on|off|auto [name]",
        help = "Manage the join whitelist",
        fn = function(p, args)
            local verb, name = (args[1] or ""):lower(), args[2]
            if verb == "on" or verb == "off" then
                return setWhitelistEnabled(p, verb == "on")
            elseif verb == "auto" then
                return toggleWhitelistAuto(p)
            elseif verb == "add" and name then
                local sql = "INSERT IGNORE INTO whitelist (name, added_by) VALUES (?, ?)"
                db.exec(sql, { name, ctx.name(p) }, function(ok, actor, affected)
                    if not ok then
                        return ctx.say(actor, " >  An error occurred.")
                    end
                    if affected == 0 then
                        return ctx.say(actor, " >  That name #FFAA00is already #FFFF00in the whitelist.")
                    end
                    ctx.say(actor, " >  Added #33CCFF%s #FFFF00to the whitelist.", name)
                    ctx.log(actor, "whitelist_add", name)
                    exports.auth:whitelistNameChanged(name, true)
                end, p)
            elseif verb == "remove" and name then
                db.exec("DELETE FROM whitelist WHERE name = ?", { name }, function(ok, actor, affected)
                    if not ok then
                        return ctx.say(actor, " >  An error occurred.")
                    end
                    if affected == 0 then
                        return ctx.say(actor, " >  That name #FFAA00is not #FFFF00in the whitelist.")
                    end
                    ctx.say(actor, " >  Removed #33CCFF%s #FFFF00from the whitelist.", name)
                    ctx.log(actor, "whitelist_remove", name)
                    exports.auth:whitelistNameChanged(name, false)
                end, p)
            elseif verb == "?" and name then
                db.one("SELECT name FROM whitelist WHERE name = ?", { name }, function(row, actor)
                    local yes, no =
                        " >  %s #33CCFFis #FFFF00in the whitelist.", " >  %s #FFAA00is not #FFFF00in the whitelist."
                    ctx.say(actor, row and yes or no, name)
                end, p)
            elseif verb == "list" then
                db.query("SELECT name, added_by FROM whitelist ORDER BY name LIMIT 200", {}, function(rows, actor)
                    local out = {}
                    for _, r in ipairs(rows or {}) do
                        out[#out + 1] = { id = r.name, label = r.name .. "  (by " .. tostring(r.added_by) .. ")" }
                    end
                    if #out == 0 then
                        out[1] = { id = "none", label = "Nobody is whitelisted", empty = true }
                    end
                    local title = "Whitelist (" .. #(rows or {}) .. ")"
                    ctx.openList(actor, "whitelist", title, out, { "Close", "Close" }, function()
                        ctx.closeList(actor)
                    end)
                end, p)
            else
                local fmt = " >  Usage: /whitelist add|remove|?|list|on|off|auto [name] - whitelist %s, auto %s"
                local enabled, auto = exports.auth:isWhitelistEnabled(), exports.auth:isWhitelistAuto()
                ctx.say(p, fmt, enabled and "on" or "off", auto and "on" or "off")
            end
        end,
    })

    ctx.command({
        name = "ip",
        level = 3,
        usage = "/ip <player|name>",
        help = "Show a player's IP and serial",
        fn = function(p, args)
            if not args[1] then
                return ctx.say(p, " >  Usage: /ip <player|name>")
            end
            local entry = ctx.findEntry(p, args[1])
            if entry then
                ctx.log(p, "ip", entry.name, ctx.accountId(entry.player))
                local ip, serial = getPlayerIP(entry.player), getPlayerSerial(entry.player)
                return ctx.say(p, " >  %s: #33CCFF%s#FFFF00 serial #33CCFF%s", entry.name, ip, serial)
            end
            ctx.lookupAccount(args[1], function(row, actor)
                if not row then
                    return ctx.say(actor, " >  The account '%s' does not exist.", args[1])
                end
                ctx.log(actor, "ip", row.name, row.id)
                local ip, serial = tostring(row.last_ip or "-"), tostring(row.last_serial or "-")
                ctx.say(actor, " >  %s (offline): #33CCFF%s#FFFF00 serial #33CCFF%s", row.name, ip, serial)
            end, p)
        end,
    })

    ctx.command({
        name = "setactive",
        level = 3,
        usage = "/setactive <name> <0|1>",
        help = "Deactivate (0) or reactivate (1) an account; inactive accounts cannot log in",
        fn = function(p, args)
            local flag = tonumber(args[2])
            if not args[1] or (flag ~= 0 and flag ~= 1) then
                return ctx.say(p, " >  Usage: /setactive <name> <0|1>")
            end
            local sql = "UPDATE accounts SET active = ? WHERE name = ? AND admin_level < ?"
            db.exec(sql, { flag, args[1], ctx.level(p) }, function(ok, actor, affected)
                if not ok then
                    return ctx.say(actor, " >  An error occurred.")
                end
                if affected == 0 then
                    return ctx.say(actor, " >  No such account, or it is staff of your level or higher.")
                end
                ctx.say(actor, " >  %s is now %s.", args[1], flag == 1 and "active" or "inactive")
                ctx.log(actor, flag == 1 and "activate" or "deactivate", args[1])
                if flag == 0 then
                    local entry = ctx.findEntry(actor, args[1])
                    if entry and entry.name:lower() == args[1]:lower() then
                        ctx.kick(entry.player, actor, "Account deactivated")
                    end
                end
            end, p)
        end,
    })

    ctx.command({
        name = "resetpassword",
        level = 3,
        usage = "/resetpassword <name> <new password>",
        help = "Set a new password on an account",
        fn = function(p, args)
            local name, pw = args[1], logic.tail(args, 2)
            if not name or not pw or #pw < 4 or #pw > 32 then
                return ctx.say(p, " >  Usage: /resetpassword <name> <new password> (4-32 characters)")
            end
            passwordHash(pw, "bcrypt", { cost = 10 }, function(hash)
                if not hash then
                    return ctx.say(p, " >  Hashing failed.")
                end
                local sql = "UPDATE accounts SET password_hash = ? WHERE name = ? AND admin_level < ?"
                db.exec(sql, { hash, name, ctx.level(p) }, function(ok, actor, affected)
                    if not ok then
                        return ctx.say(actor, " >  An error occurred.")
                    end
                    if affected == 0 then
                        return ctx.say(actor, " >  No such account, or it is staff of your level or higher.")
                    end
                    ctx.say(actor, " >  Password of %s reset.", name)
                    ctx.log(actor, "resetpassword", name)
                end, p)
            end)
        end,
    })

    return M
end
