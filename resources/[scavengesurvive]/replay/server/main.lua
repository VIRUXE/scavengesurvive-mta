-- Replay (docs/superpowers/specs/2026-11-23-replay-design.md): the 5 Hz flight recorder that fills replay_chunk, the
-- event buffer that fills replay_event with what only the recorder can see (hits), and the staff sessions that rebuild
-- a time range for one viewer (server/session.lua, started by staff's /replay; /replay show puts a player in front of
-- their own character's replay, server/protect.lua keeps that player safe meanwhile).
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()

local function loadFile(path)
    local f = assert(fileOpen(path, true), "replay: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=replay/" .. path))()
end

local ctx = {
    db = db,
    net = net,
    log = log,
    lang = lang,
    kinds = loadFile("shared/logic/kinds.lua"),
    codec = loadFile("shared/logic/codec.lua"),
    keys = loadFile("shared/logic/keys.lua"),
    timespec = loadFile("shared/logic/timespec.lua"),
    ready = false,
}

function ctx.setting(key, default)
    local v = get(key)
    if v == nil or v == false then
        return default
    end
    return v
end

local events = loadFile("server/events.lua")(ctx)
local recorder = loadFile("server/recorder.lua")(ctx)
ctx.protect = loadFile("server/protect.lua")(ctx)
local session = loadFile("server/session.lua")(ctx)
ctx.events, ctx.recorder, ctx.session = events, recorder, session

addEventHandler("onResourceStart", resourceRoot, function()
    if not db.connect("replay") then
        outputServerLog("[replay] no database connection, nothing is recorded")
        return
    end
    ctx.ready = true
    recorder.start()
    events.start()
    outputServerLog("[replay] recorder " .. (recorder.enabled() and "on" or "off"))
end)

addEventHandler("onResourceStop", resourceRoot, function()
    recorder.stop()
    events.stop()
    session.stopAll("resource stopped")
    ctx.protect.releaseAll()
end)

-- exports (see meta.xml)
function startSession(staff, spec)
    return session.start(staff, spec)
end

function stopSession(staff, reason)
    return session.stop(staff, reason or "stopped", staff)
end

-- staff puts a player in front of a replay of that player's own current character; spec = { from, to } (unix
-- seconds). The staff member's level and duty are checked, the viewer needs none.
function showSession(staff, viewer, spec)
    return session.show(staff, viewer, spec)
end

-- staff ends the player view viewer is watching; false when they watch none
function stopShowSession(staff, viewer)
    return session.stopShow(staff, viewer)
end

-- true while the player watches a replay (either view)
function isReplaying(player)
    return session.isActive(player)
end

-- "staff" | "player" while the player watches a replay, false otherwise
function getSessionView(player)
    return session.viewOf(player)
end

function getKinds()
    return ctx.kinds
end

-- the command's time words -> from, to (unix seconds) or nil and a message; see shared/logic/timespec.lua
function parseRange(tokens, now)
    return ctx.timespec.parseRange(tokens, now or getRealTime().timestamp)
end

-- dev check: builds a session without a viewer and returns nothing; read the outcome with getDryRun (JSON). view
-- "player" applies the player view's filters (target's own events only, no world items, no other characters).
function dryRun(target, from, to, view)
    return session.dryRun({ target = tostring(target), from = tonumber(from), to = tonumber(to) }, view)
end

function getDryRun()
    return session.lastDry and toJSON(session.lastDry, true) or false
end
