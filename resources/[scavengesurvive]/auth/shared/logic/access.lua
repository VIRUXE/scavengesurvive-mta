-- Join/login gate decisions (pure): bans and the whitelist. Upstream: admin/ban.pwn BanCheck and
-- player/whitelist.pwn. Bans match the name, the IP or the serial (upstream matched name or IP; the serial
-- is the MTA replacement for gpci and closes the "no serial field" gap listed in ADR 0007).
local access = {}

-- The SQL that finds the newest active ban for a joining player; parameters: name, ip, serial.
access.BAN_SQL = "SELECT id, name, reason, by_name, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS created,"
    .. " DATE_FORMAT(expires_at, '%Y-%m-%d %H:%i') AS expires FROM bans"
    .. " WHERE active = 1 AND (expires_at IS NULL OR expires_at > NOW())"
    .. " AND (name = ? OR (ip IS NOT NULL AND ip = ?) OR (serial IS NOT NULL AND serial = ?))"
    .. " ORDER BY created_at DESC LIMIT 1"

-- Lines shown to a banned player (upstream dialog: Date / Reason / Unban). format(key, ...) is English by default
-- (the server passes lib lang.formatFor for the player); never is the word for a ban without an end.
-- lang:begin
access.BAN_LINES = { "auth.ban.header", "auth.ban.reason", "auth.ban.unban" }
-- lang:end
function access.banLines(row, format, never)
    format = format or function(key, ...)
        return exports.data:t("en", key, ...)
    end
    local expires = (row.expires and row.expires ~= false) and tostring(row.expires)
        or (never or exports.data:t("en", "auth.access.never"))
    local by = tostring(row.by_name or "Server")
    return {
        format(access.BAN_LINES[1], tostring(row.created), by),
        format(access.BAN_LINES[2], tostring(row.reason or "")),
        format(access.BAN_LINES[3], expires),
    }
end

-- Whitelist: when enabled, only listed names and staff accounts may stay logged in.
function access.whitelistAllows(enabled, listed, adminLevel)
    if not enabled then
        return true
    end
    return listed == true or (tonumber(adminLevel) or 0) > 0
end

function access.whitelistEnabledFromSetting(value)
    return value == "1" or value == "true" or value == "on"
end

-- Whitelist auto mode (upstream whitelist.pwn wl_Auto, setting server.whitelist_auto): off while any level 2+
-- staff member is logged in, on again when the last one leaves. Returns the new state, or nil for no change.
access.AUTO_WHITELIST_LEVEL = 2
function access.autoWhitelist(auto, enabled, staffOnline)
    if not auto then
        return nil
    end
    if enabled and staffOnline > 0 then
        return false
    end
    if not enabled and staffOnline == 0 then
        return true
    end
    return nil
end

-- Whitelist countdown (upstream whitelist.pwn ToggleWhitelist / _UpdateWhitelistCountdown): when the whitelist
-- turns on, every logged-in player who is neither staff nor listed gets server.whitelist_kick_s seconds, then a kick.
access.WHITELIST_KICK_S = 300
function access.whitelistKickSeconds(value)
    local n = math.floor(tonumber(value) or access.WHITELIST_KICK_S)
    return n > 0 and n or access.WHITELIST_KICK_S
end

-- candidates = { { key = <any>, name = string, adminLevel = number }, ... }; listed = set of listed names in
-- lower case (the whitelist column compares without case). Returns the keys that must start a countdown.
function access.countdownTargets(candidates, listed)
    local out = {}
    for _, c in ipairs(candidates) do
        if (tonumber(c.adminLevel) or 0) == 0 and not listed[string.lower(c.name)] then
            out[#out + 1] = c.key
        end
    end
    return out
end

-- The SQL that picks the listed names out of n candidates.
function access.listedSql(n)
    return "SELECT name FROM whitelist WHERE name IN (" .. string.rep("?, ", n - 1) .. "?)"
end

-- The upstream textdraw text, mm:ss (a line break where the textdraw had ~n~). tr(text) puts the two labels in
-- the reader's language (the client passes lib lang.text), English by default.
-- lang:begin
access.COUNTDOWN = { "auth.access.notWhitelisted", "auth.access.timeRemaining" }
-- lang:end
function access.countdownText(seconds, tr)
    tr = tr or function(s)
        return exports.data:t("en", s)
    end
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local m, sec = math.floor(seconds / 60), seconds % 60
    local ok, remaining = pcall(string.format, tr(access.COUNTDOWN[2]), m, sec)
    return tr(access.COUNTDOWN[1]) .. "\n" .. (ok and remaining or tr(access.COUNTDOWN[2]))
end

-- Auto-login (upstream player/auto-ip-login, setting player.auto_ip_login, off by default): skip the password
-- dialog when the account's last login came from this address. Upstream matched the IP alone; the port also
-- needs the serial, so a shared or NATed IP is not enough.
function access.autoLoginAllowed(enabled, row, ip, serial)
    if not enabled or not row then
        return false
    end
    local lastIp, lastSerial = row.last_ip, row.last_serial
    if type(lastIp) ~= "string" or type(lastSerial) ~= "string" or lastIp == "" or lastSerial == "" then
        return false
    end
    return lastIp == ip and lastSerial == serial
end

return access
