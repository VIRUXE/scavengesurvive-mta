-- /screenshot of the Discord staff channel (the relay's library/StaffScreenshot.js, ops/discord-screenshot). The relay
-- checks the channel and the role, then asks for a player's screen; the picture goes back as a file in SHOT_DIR,
-- which the relay reads on the same machine (its socket cannot carry one), and is deleted a minute later.
-- the refusals are read by staff on Discord only, so they are English
local SHOT_DIR = "discordshots/"
local WAIT_MS = 25000 -- the relay gives up after 30 s
local KEEP_MS = 60000
local NAMES_MAX = 25 -- Discord's limit of autocomplete choices
local TAG = "discordshot:"

local FAILED = {
    disabled = "The player has screenshots turned off in their MTA settings.",
    minimized = "The player has the game minimised.",
    timeout = "The player's game did not send a picture in time.",
    quit = "The player left before the picture arrived.",
}

return function(ctx)
    local shots = {} -- request id -> { player, name, actor, by, timer }

    local function send(packet, payload)
        local res = getResourceFromName("discordchat")
        if res and getResourceState(res) == "running" then
            exports.discordchat:sendStaffShot(packet, payload)
        end
    end

    local function remove(path)
        if fileExists(path) then
            fileDelete(path)
        end
    end

    -- ends a request exactly once: the audit row, then the answer
    local function finish(id, status, data)
        local shot = shots[id]
        if not shot then
            return
        end
        shots[id] = nil
        if isTimer(shot.timer) then
            killTimer(shot.timer)
        end
        if status == "ok" then
            local path = SHOT_DIR .. id .. ".jpg"
            local f = fileCreate(path)
            if f then
                fileWrite(f, data)
                fileClose(f)
                setTimer(remove, KEEP_MS, 1, path)
            else
                status = "unwritable"
            end
        end
        logAction(shot.actor, "discord_screenshot", shot.name, "Discord " .. shot.by .. ": " .. status)
        send("shot.result", {
            id = id,
            ok = status == "ok",
            name = shot.name,
            error = status ~= "ok" and (FAILED[status] or "The picture could not be taken (" .. status .. ").") or nil,
        })
    end

    local function take(id, payload)
        local entry, code = ctx.logic.findPlayer(payload.player, ctx.onlinePlayers())
        if not entry then
            local text = code == "AMBIGUOUS" and "More than one player matches that name; type more of it."
                or "No player with that name is online."
            return send("shot.result", { id = id, ok = false, error = text })
        end
        shots[id] = {
            player = entry.player,
            name = entry.name,
            actor = tostring(payload.actor or "Discord"):sub(1, 24),
            by = tostring(payload.actorId or "unknown"):sub(1, 24),
            timer = setTimer(finish, WAIT_MS, 1, id, "timeout"),
        }
        if not takePlayerScreenShot(entry.player, 1280, 720, TAG .. id, 75, 200000) then
            finish(id, "refused")
        end
    end

    local function names(id, query)
        query = tostring(query or ""):lower()
        local out = {}
        for _, entry in ipairs(ctx.onlinePlayers()) do
            if #out < NAMES_MAX and entry.name:lower():find(query, 1, true) then
                out[#out + 1] = entry.name
            end
        end
        table.sort(out)
        send("shot.names", { id = id, names = out })
    end

    addEventHandler("discordShotPacketReceived", root, function(packet, payload)
        local id = type(payload) == "table" and payload.id
        -- the id becomes a file name
        if type(id) ~= "string" or #id ~= 16 or not id:match("^%x+$") or shots[id] then
            return
        end
        if packet == "shot.take" then
            take(id, payload)
        elseif packet == "shot.players" then
            names(id, payload.query)
        end
    end)

    addEventHandler("onPlayerScreenShot", root, function(res, status, data, _, tag)
        if res ~= getThisResource() or type(tag) ~= "string" or tag:sub(1, #TAG) ~= TAG then
            return
        end
        local id = tag:sub(#TAG + 1)
        if shots[id] and shots[id].player == source then
            finish(id, status, data)
        end
    end)

    addEventHandler("onPlayerQuit", root, function()
        for id, shot in pairs(shots) do
            if shot.player == source then
                finish(id, "quit")
            end
        end
    end)

    -- pictures a restart left behind
    local folder = SHOT_DIR:sub(1, -2) -- these two refuse a trailing slash
    if pathIsDirectory(folder) then
        for _, name in ipairs(pathListDir(folder) or {}) do
            remove(SHOT_DIR .. name)
        end
    end

    return {}
end
