-- /replay: rebuild what one player did in a time range, for the viewer only (the replay resource does the work, see
-- docs/superpowers/specs/2026-11-23-replay-design.md). Moderator level, on duty.
-- /replay show <player> <from> [<to>|<length>] puts an online player in front of a replay of their own current
-- character (a player view: nothing of anyone else, their character and vehicle held safe meanwhile);
-- /replay show <player> stop ends it. The player can end it themselves too (Backspace, Stop).
return function(ctx)
    local db = ctx.db
    local M = {}

    local USAGE = "/replay <player|#charId> <from> [<to>|<length>] | /replay stop | /replay list <player>"
        .. " | /replay show <player> <from> [<to>|<length>] | /replay show <player> stop"
    local HELP = "Replay a player's movements and what they touched, or show a player their own (show);"
        .. " times: 2026-11-18 19:15, 19:15, -2h, 30m"

    local function running()
        local res = getResourceFromName("replay")
        return res and getResourceState(res) == "running"
    end

    local function fmt(ts)
        return os.date("%Y-%m-%d %H:%M:%S", tonumber(ts))
    end

    local function list(p, name)
        if not name then
            return ctx.say(p, " >  Usage: %s", USAGE)
        end
        local sql = "SELECT a.id, a.name, c.id AS char_id,"
            .. " (SELECT UNIX_TIMESTAMP(MIN(t0)) FROM replay_chunk r WHERE r.char_id = c.id) AS rec_from,"
            .. " (SELECT UNIX_TIMESTAMP(MAX(t0)) FROM replay_chunk r WHERE r.char_id = c.id) AS rec_to,"
            .. " (SELECT UNIX_TIMESTAMP(MIN(at)) FROM character_track t WHERE t.char_id = c.id) AS trk_from,"
            .. " (SELECT UNIX_TIMESTAMP(MAX(at)) FROM character_track t WHERE t.char_id = c.id) AS trk_to"
            .. " FROM accounts a JOIN characters c ON c.account_id = a.id WHERE a.name = ?"
            -- a staff account above the viewer's level is not theirs to replay, so its ranges are not shown either
            .. " AND (a.admin_level <= ? OR a.id = ?) ORDER BY c.id DESC LIMIT 5"
        local viewerLevel = tonumber(exports.auth:getAdminLevel(p)) or 0
        local viewerAccount = tonumber(exports.auth:getAccountId(p)) or 0
        db.query(sql, { name, viewerLevel, viewerAccount }, function(rows)
            if not rows or #rows == 0 then
                return ctx.say(p, " >  No such account: %s", name)
            end
            for _, r in ipairs(rows) do
                ctx.say(
                    p,
                    " >  %s character %d: recorder %s, trail %s",
                    r.name,
                    r.char_id,
                    r.rec_from and (fmt(r.rec_from) .. " .. " .. fmt(r.rec_to)) or "nothing",
                    r.trk_from and (fmt(r.trk_from) .. " .. " .. fmt(r.trk_to)) or "nothing"
                )
            end
        end)
    end

    -- /replay show <player> <from> [<to>|<length>] | /replay show <player> stop
    local function show(p, args)
        if not args[2] then
            return ctx.say(p, " >  Usage: /replay show <player> <from> [<to>|<length>] | /replay show <player> stop")
        end
        local viewer = ctx.target(p, args[2], true)
        if not viewer then
            return
        end
        local name = getPlayerName(viewer)
        if args[3] and args[3]:lower() == "stop" then
            if not exports.replay:stopShowSession(p, viewer) then
                return ctx.say(p, " >  %s is not watching a replay you can stop.", name)
            end
            ctx.log(p, "replay_show_stop", name, ctx.accountId(viewer), nil)
            return
        end
        if not args[3] then
            return ctx.say(p, " >  Usage: /replay show <player> <from> [<to>|<length>]")
        end
        local words = {}
        for i = 3, #args do
            words[#words + 1] = args[i]
        end
        local from, to = exports.replay:parseRange(words)
        if not from then
            return ctx.say(p, " >  %s", tostring(to))
        end
        local ok, why = exports.replay:showSession(p, viewer, { from = from, to = to })
        if not ok then
            return ctx.say(p, " >  Replay: %s", tostring(why))
        end
        ctx.log(
            p,
            "replay_show",
            name,
            ctx.accountId(viewer),
            string.format(
                "character %s, %s to %s",
                tostring(exports.character:getCharacterId(viewer)),
                os.date("%Y-%m-%d %H:%M", from),
                os.date("%Y-%m-%d %H:%M", to)
            )
        )
        ctx.say(p, " >  Replay for %s: loading their own character's replay...", name)
    end

    ctx.command({
        name = "replay",
        level = 2,
        playerOnly = true,
        usage = USAGE,
        help = HELP,
        fn = function(p, args)
            if not running() then
                return ctx.say(p, " >  The replay resource is not running.")
            end
            local first = args[1] and args[1]:lower() or nil
            if first == "stop" then
                if not exports.replay:stopSession(p, "stopped") then
                    ctx.say(p, " >  You are not replaying.")
                end
                return
            end
            if first == "list" then
                return list(p, args[2])
            end
            if first == "show" then
                return show(p, args)
            end
            if not args[1] or not args[2] then
                return ctx.say(p, " >  Usage: %s", USAGE)
            end
            local words = {}
            for i = 2, #args do
                words[#words + 1] = args[i]
            end
            local from, to = exports.replay:parseRange(words)
            if not from then
                return ctx.say(p, " >  %s", tostring(to))
            end
            local ok, why = exports.replay:startSession(p, { target = args[1], from = from, to = to })
            if not ok then
                return ctx.say(p, " >  Replay: %s", tostring(why))
            end
        end,
    })

    return M
end
