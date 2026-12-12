-- luacheck: read globals getModule
-- The web views' pages (modules/webview.lua) report to the game log: once per resource and session that they started
-- (with the browser's user agent, which tells the CEF version), and their uncaught errors. Players' clients send it,
-- so it is capped and cut short here. The modules come from shared/main.lua's getModule (lib cannot call its own
-- exports while it starts).
local net = assert(loadstring(getModule("net"), "=lib/net.lua"))()
local log = assert(loadstring(getModule("log"), "=lib/log.lua"))()

local lang = assert(loadstring(getModule("lang"), "=lib/lang.lua"))()

-- Kick reason: MTA allows 64 characters, so the English and every translation of it (data/generated/strings_<code>.lua)
-- stay within that.
-- lang:begin
local KICK_TEXT = "The game needs MTA's browser. Enable it in Settings and retry."
-- lang:end
local KICK_MAX_BYTES = 64

-- First rollout only logs: a bug in a new page must not kick everyone. Set to true once game_log shows webview.started
-- for hud and ui from the players online and no webview.unavailable. False still logs and marks the player.
local KICK_UNAVAILABLE = false

local MAX_CHARS = 300 -- of one text kept
local MAX_RESOURCES = 16 -- resources a player's starts are logged for
local MAX_ERRORS = 10 -- errors logged per player and session (each view sends at most 5)

local counts = {} -- player -> { started = { resource name -> true }, resources = n, errors = n }

-- the first MAX_CHARS characters (UTF-8 aware: a cut never splits one)
local function cut(text)
    text = tostring(text or "")
    local chars, i, n = 0, 1, #text
    while i <= n do
        if chars == MAX_CHARS then
            return text:sub(1, i - 1) .. "..."
        end
        local b = text:byte(i)
        i = i + 1
        if b >= 0xC0 then
            while i <= n and text:byte(i) >= 0x80 and text:byte(i) < 0xC0 do
                i = i + 1
            end
        end
        chars = chars + 1
    end
    return text
end

-- page_resource, not resource: log.build already writes "resource" (this one, lib)
net.handler("webviewPageReported", function(player, resourceName, kind, text)
    if type(resourceName) ~= "string" or not resourceName:find("^[%w_%-]+$") or #resourceName > 32 then
        return
    end
    local c = counts[player]
    if not c then
        c = { started = {}, resources = 0, errors = 0 }
        counts[player] = c
    end
    if kind == "unavailable" then
        -- the game needs the built-in browser: no page, no play. Only this kind kicks, never a page's script error.
        if c.kicked or not getResourceFromName(resourceName) then
            return
        end
        c.kicked = true
        local reason = type(text) == "string" and text:sub(1, 64) or ""
        log.event("webview.unavailable", {
            player = player,
            page_resource = resourceName,
            reason = cut(reason),
            ok = false,
            code = "WEBVIEW_UNAVAILABLE",
        }, "warn")
        local message = KICK_TEXT
        local okLang, translated = pcall(lang.textFor, player, KICK_TEXT)
        if okLang and type(translated) == "string" and #translated <= KICK_MAX_BYTES then
            message = translated -- MTA cuts a kick reason at 64 characters: a longer translation falls back to English
        end
        if KICK_UNAVAILABLE then
            kickPlayer(player, message)
        end
    elseif kind == "started" and not c.started[resourceName] and c.resources < MAX_RESOURCES then
        c.started[resourceName] = true
        c.resources = c.resources + 1
        log.event("webview.started", { player = player, page_resource = resourceName, agent = cut(text) })
    elseif kind == "error" and c.errors < MAX_ERRORS then
        c.errors = c.errors + 1
        log.event("webview.errorReported", { player = player, page_resource = resourceName, text = cut(text) }, "warn")
    end
end, { rate = 2 })

addEventHandler("onPlayerQuit", root, function()
    counts[source] = nil
end)
