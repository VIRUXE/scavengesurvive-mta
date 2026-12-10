-- The bug tracker's rules and texts (pure): categories, statuses, the report form's limits and checks, and how a
-- report, its snapshot and its conversation read as text. Server and client both load it (server/bugs.lua,
-- client/bugs.lua). Texts a player sees are English here and translated by the caller (tr, identity by default).
local CATEGORIES = { "item", "vehicle", "world", "combat", "building", "interface", "crash", "other" }
local STATUSES =
    { "new", "confirmed", "need_info", "in_progress", "retest", "fixed", "wontfix", "duplicate", "invalid" }
local CLOSED = { fixed = true, wontfix = true, duplicate = true, invalid = true }
-- The Discord issues forum mirrors a report from the moment staff call it a real bug: these statuses make its post.
local FORUM_STATUS = { confirmed = true, in_progress = true, retest = true, fixed = true }
-- the forum's tags (Open, Fixed - please retest, Fixed) and the status a tag set by hand on Discord means
local FORUM_TAG =
    { new = "open", confirmed = "open", need_info = "open", in_progress = "open", retest = "retest", fixed = "fixed" }
local TAG_STATUS = { open = "confirmed", retest = "retest", fixed = "fixed" }

-- lang:begin
local CATEGORY_LABEL = {
    item = "Item",
    vehicle = "Vehicle",
    world = "World or map",
    combat = "Combat",
    building = "Building",
    interface = "Interface",
    crash = "Crash or lag",
    other = "Something else",
}
-- shown under the category buttons: what makes the automatic snapshot useful for that kind of bug
local CATEGORY_HINT = {
    item = "Hold the item or stand over it: the item in your hands is recorded with the report.",
    vehicle = "Sit in the vehicle or stand next to it: it is recorded with the report.",
    world = "Stand on the exact spot: your position is recorded with the report.",
    combat = "Say who was involved and which weapon. Report it where it happened if you can.",
    building = "Stand next to the structure: your position is recorded with the report.",
    interface = "Say which window or menu it is and what you pressed. Not every window shows in the screenshot.",
    crash = "Say what you were doing in the seconds before. Your FPS and recent errors are recorded.",
    other = "Report it where it happens: your position is recorded with the report.",
}
local STATUS_LABEL = {
    new = "New",
    confirmed = "Confirmed",
    need_info = "More information needed",
    in_progress = "Being fixed",
    retest = "Fixed, please retest",
    fixed = "Fixed",
    wontfix = "Will not be fixed",
    duplicate = "Duplicate",
    invalid = "Not a bug",
}
local REFUSAL = {
    TOO_SHORT = "Describe what happened in a little more detail (20 characters at least).",
    TOO_SOON = "You sent a report a moment ago. Wait a minute before the next one.",
    DAILY_LIMIT = "You have reached today's limit of bug reports. Thank you for all of them!",
    NOT_FOUND = "That report no longer exists.",
    NOT_YOURS = "That report is not yours.",
    NOT_KNOWN = "That issue is closed.",
    ALREADY = "You are already on that issue.",
    EMPTY = "Write a message first.",
    SLOW_DOWN = "Wait a few seconds before the next message.",
    FAILED = "That could not be saved; try again in a moment.",
}
-- lang:end

-- what staff can ask with one click when a report lacks something (English; sent in the reporter's language)
local ASKS = {
    "Where exactly does it happen? Please go there and tell us what you see.",
    "What were you doing in the seconds just before it happened?",
    "Does it still happen after you reconnect?",
    "Does it happen every time, or only sometimes?",
    "Which item or vehicle was it? Please name it exactly as the game shows it.",
    "Can you describe step by step how to make it happen again?",
}

local LIMITS = {
    TEXT_MIN = 20,
    TEXT_MAX = 600,
    EXPECTED_MAX = 300,
    STEPS_MAX = 600,
    MESSAGE_MAX = 500,
    TITLE_MAX = 80,
    MESSAGE_GAP_MS = 5000,
    REPORT_GAP_S = 60,
    REPORTS_PER_DAY = 5,
    EXEMPT_LEVEL = 3, -- from this staff level the report limits do not apply
    TRIAGE_LEVEL = 1,
    LIST_MAX = 200,
    SHOT_KEEP_MS = 300000, -- a screenshot waits this long for its report
    SHOT_DAYS = 30, -- a closed report's screenshot is deleted after this many days
}

local function has(list, value)
    for _, v in ipairs(list) do
        if v == value then
            return true
        end
    end
    return false
end

local function trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- cut in characters, never in the middle of one
local function cut(s, max)
    s = trim(s)
    if utf8.len(s) and utf8.len(s) > max then
        return utf8.sub(s, 1, max)
    end
    return s
end

-- The form as the client sent it, made safe: { category, text, expected, steps, attach } or nil and a refusal code.
local function cleanForm(form)
    if type(form) ~= "table" then
        return nil, "TOO_SHORT"
    end
    local text = cut(form.text, LIMITS.TEXT_MAX)
    if (utf8.len(text) or #text) < LIMITS.TEXT_MIN then
        return nil, "TOO_SHORT"
    end
    return {
        category = has(CATEGORIES, form.category) and form.category or "other",
        text = text,
        expected = cut(form.expected, LIMITS.EXPECTED_MAX),
        steps = cut(form.steps, LIMITS.STEPS_MAX),
        attach = form.attach == true,
    }
end

-- a thin report: the form asks once before sending it (crashes rarely have steps)
local function wantsSteps(category, steps)
    return category ~= "crash" and trim(steps) == ""
end

local function clampNumber(v, lo, hi)
    v = tonumber(v)
    if not v or v ~= v then
        return nil
    end
    return math.max(lo, math.min(hi, math.floor(v)))
end

-- the numbers a client reports about itself, clamped; anything else it sends is dropped
local function cleanClientStats(stats)
    if type(stats) ~= "table" then
        return {}
    end
    return {
        fps = clampNumber(stats.fps, 0, 1000),
        width = clampNumber(stats.width, 0, 16384),
        height = clampNumber(stats.height, 0, 16384),
        objects = clampNumber(stats.objects, 0, 100000),
        vehicles = clampNumber(stats.vehicles, 0, 10000),
        peds = clampNumber(stats.peds, 0, 10000),
    }
end

local function oneLine(s)
    return (trim(s):gsub("%s*[\r\n]+%s*", " / "))
end

local function age(minutes)
    minutes = tonumber(minutes) or 0
    if minutes < 60 then
        return minutes .. "m"
    elseif minutes < 1440 then
        return math.floor(minutes / 60) .. "h"
    end
    return math.floor(minutes / 1440) .. "d"
end

-- the snapshot taken with a report, one fact per line (staff, English)
local function contextLines(b)
    local c = type(b.context) == "table" and b.context or {}
    local lines = {}
    local function add(fmt, ...)
        lines[#lines + 1] = string.format(fmt, ...)
    end
    if b.x then
        add(
            "Position: %.1f, %.1f, %.1f  interior %d  dimension %d%s",
            b.x,
            b.y,
            b.z,
            tonumber(b.interior) or 0,
            tonumber(b.dimension) or 0,
            c.zone and ("  (" .. c.zone .. ")") or ""
        )
    end
    if b.character_id then
        add(
            "Character %d%s%s",
            b.character_id,
            c.alive_s and string.format("  alive %s", age(c.alive_s / 60)) or "",
            c.health and string.format("  health %d", c.health) or ""
        )
    end
    if c.vehicle_model then
        add(
            "Vehicle: %s%s (%s)",
            tostring(c.vehicle_name or c.vehicle_model),
            c.vehicle_id and (" id " .. c.vehicle_id) or "",
            c.vehicle_seat and ("seat " .. c.vehicle_seat) or "nearby"
        )
    end
    if c.held_type then
        add("In hands: %s%s", tostring(c.held_type), c.held_id and (" id " .. c.held_id) or "")
    end
    local client = {}
    if c.ping then
        client[#client + 1] = "ping " .. c.ping
    end
    if c.fps then
        client[#client + 1] = "fps " .. c.fps
    end
    if c.width and c.height then
        client[#client + 1] = c.width .. "x" .. c.height
    end
    if c.objects then
        client[#client + 1] = string.format("streamed %d obj %d veh %d ped", c.objects, c.vehicles or 0, c.peds or 0)
    end
    if c.version then
        client[#client + 1] = "MTA " .. tostring(c.version)
    end
    if #client > 0 then
        add("Client: %s", table.concat(client, ", "))
    end
    if type(c.errors) == "table" and #c.errors > 0 then
        add("Client script errors in the 10 minutes before:")
        for _, e in ipairs(c.errors) do
            add("  %s:%s  %s", tostring(e.file or "?"), tostring(e.line or "?"), tostring(e.msg or ""))
        end
    end
    return lines
end

-- A report as staff read it. original = true shows what the player wrote instead of the English.
local function staffText(b, original)
    local function field(en, own)
        if original or not en or en == "" then
            return own or ""
        end
        return en
    end
    local lines = {
        string.format(
            "#%d  %s  %s  by %s (%s)%s",
            b.id,
            CATEGORY_LABEL[b.category] or b.category,
            STATUS_LABEL[b.status] or b.status,
            tostring(b.name),
            tostring(b.source_lang or b.lang or "?"),
            (not original and b.translated ~= 1) and "  (not translated)" or ""
        ),
        string.format(
            "%s%s%s",
            tostring(b.created or ""),
            b.assignee_name and ("  assigned to " .. b.assignee_name) or "",
            b.duplicate_of and ("  duplicate of #" .. b.duplicate_of) or ""
        ),
    }
    if b.discord_thread then
        lines[#lines + 1] = "Mirrored in the Discord issues forum"
    end
    if b.known == 1 then
        lines[#lines + 1] =
            string.format("Known issue: %s  (%d affected)", tostring(b.title_en or ""), tonumber(b.affected) or 1)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "WHAT HAPPENED"
    lines[#lines + 1] = field(b.text_en, b.text)
    if (b.expected or "") ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "EXPECTED"
        lines[#lines + 1] = field(b.expected_en, b.expected)
    end
    if (b.steps or "") ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "STEPS"
        lines[#lines + 1] = field(b.steps_en, b.steps)
    end
    lines[#lines + 1] = ""
    for _, l in ipairs(contextLines(b)) do
        lines[#lines + 1] = l
    end
    return table.concat(lines, "\n")
end

-- a status line of the conversation: its body is the status code, "duplicate" with the other report's id after it
local function statusLine(body, tr)
    local status, other = tostring(body):match("^([%a_]+):?(%d*)$")
    local label = tr(STATUS_LABEL[status] or tostring(body))
    if other and other ~= "" then
        label = label .. " #" .. other
    end
    return label
end

-- The conversation as text. forStaff shows notes and the English of what the player wrote; a player reads staff
-- messages in their own language when the translation has arrived.
local function conversation(messages, forStaff, original, tr)
    tr = tr or function(s)
        return s
    end
    local lines = {}
    for _, m in ipairs(messages or {}) do
        local at = tostring(m.at or "")
        if m.kind == "status" then
            lines[#lines + 1] = string.format("%s  -- %s --", at, statusLine(m.body, tr))
        elseif m.kind == "note" then
            if forStaff then
                lines[#lines + 1] = string.format("%s  [note] %s: %s", at, tostring(m.name), tostring(m.body))
            end
        else
            local body = m.body
            if forStaff then
                if not original and m.body_en and m.body_en ~= "" then
                    body = m.body_en
                end
            elseif m.kind == "staff" and m.body_reporter and m.body_reporter ~= "" then
                body = m.body_reporter
            end
            local who = m.kind == "staff" and (forStaff and tostring(m.name) or tr("Staff")) or tostring(m.name)
            lines[#lines + 1] = string.format("%s  %s: %s", at, who, tostring(body))
        end
    end
    return table.concat(lines, "\n")
end

-- A report as its own reporter reads it (their words, their language).
local function playerText(b, tr)
    local lines = {
        string.format(
            "#%d  %s  %s",
            b.id,
            tr(CATEGORY_LABEL[b.category] or "Something else"),
            tostring(b.created or "")
        ),
        tr("Status") .. ": " .. tr(STATUS_LABEL[b.status] or "New"),
        "",
    }
    if b.mine then
        lines[#lines + 1] = b.text or ""
        if (b.expected or "") ~= "" then
            lines[#lines + 1] = ""
            lines[#lines + 1] = b.expected
        end
        if (b.steps or "") ~= "" then
            lines[#lines + 1] = ""
            lines[#lines + 1] = b.steps
        end
    else
        lines[#lines + 1] = tostring(b.title or "")
    end
    return table.concat(lines, "\n")
end

-- no pings and no formatting accidents in what goes to Discord
local function discordSafe(s, max)
    s = oneLine(s):gsub("@", "(at)"):gsub("`", "'")
    if utf8.len(s) and utf8.len(s) > max then
        s = utf8.sub(s, 1, max) .. "..."
    end
    return s
end

-- Text for the public forum: several lines allowed, no pings, cut to max characters.
local function forumSafe(s, max)
    s = trim(s):gsub("@", "(at)"):gsub("\r", "")
    if utf8.len(s) and utf8.len(s) > max then
        s = utf8.sub(s, 1, max) .. "..."
    end
    return s
end

local function inEnglish(en, own)
    return en and en ~= "" and en or (own or "")
end

local function forumTitle(b)
    if b.title_en and b.title_en ~= "" then
        return cut(b.title_en, 95)
    end
    return cut(oneLine(inEnglish(b.text_en, b.text)), 95)
end

-- The forum post: the kind of bug, who found it and the English description. Never the snapshot.
local function forumBody(b)
    local lines = {
        string.format(
            "**Kind:** %s · **Reported by:** %s · in-game report %d",
            CATEGORY_LABEL[b.category] or b.category,
            forumSafe(b.name, 24),
            b.id
        ),
        "",
        "**What happened**",
        forumSafe(inEnglish(b.text_en, b.text), 800),
    }
    if (b.expected or "") ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "**Expected**"
        lines[#lines + 1] = forumSafe(inEnglish(b.expected_en, b.expected), 400)
    end
    if (b.steps or "") ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "**Steps**"
        lines[#lines + 1] = forumSafe((inEnglish(b.steps_en, b.steps):gsub(" / ", "\n")), 600)
    end
    return table.concat(lines, "\n")
end

local function forumStatusLine(status, other)
    return string.format("Status: **%s**%s", STATUS_LABEL[status] or status, other and (" of report " .. other) or "")
end

local function forumMessageLine(name, fromStaff, text)
    return string.format(
        "**%s** (%s): %s",
        forumSafe(name, 24),
        fromStaff and "staff" or "player",
        forumSafe(text, 600)
    )
end

local function discordNew(b, timestamp)
    local c = type(b.context) == "table" and b.context or {}
    local english = b.text_en and b.text_en ~= "" and b.text_en or b.text
    local text = string.format(
        ":beetle: **Bug #%d** (%s) from **%s** · <t:%d:F>%s\n%s",
        b.id,
        CATEGORY_LABEL[b.category] or b.category,
        discordSafe(b.name, 24),
        timestamp,
        c.zone and (" · " .. discordSafe(c.zone, 40)) or "",
        discordSafe(english, 500)
    )
    if (b.steps or "") ~= "" then
        text = text .. "\nSteps: " .. discordSafe(b.steps_en and b.steps_en ~= "" and b.steps_en or b.steps, 400)
    end
    if english ~= b.text then
        text = text .. "\nOriginal: " .. discordSafe(b.text, 300)
    end
    return text
end

local function discordStatus(id, actor, status, other)
    return string.format(
        ":beetle: **Bug #%d** is now **%s**%s (%s)",
        id,
        STATUS_LABEL[status] or status,
        other and (" of #" .. other) or "",
        discordSafe(actor, 24)
    )
end

local function discordMessage(id, name, fromStaff, text)
    return string.format(
        ":speech_balloon: **Bug #%d** %s **%s**: %s",
        id,
        fromStaff and "staff" or "player",
        discordSafe(name, 24),
        discordSafe(text, 500)
    )
end

return {
    CATEGORIES = CATEGORIES,
    STATUSES = STATUSES,
    CLOSED = CLOSED,
    FORUM_STATUS = FORUM_STATUS,
    FORUM_TAG = FORUM_TAG,
    TAG_STATUS = TAG_STATUS,
    forumTitle = forumTitle,
    forumBody = forumBody,
    forumStatusLine = forumStatusLine,
    forumMessageLine = forumMessageLine,
    CATEGORY_LABEL = CATEGORY_LABEL,
    CATEGORY_HINT = CATEGORY_HINT,
    STATUS_LABEL = STATUS_LABEL,
    REFUSAL = REFUSAL,
    ASKS = ASKS,
    LIMITS = LIMITS,
    has = has,
    trim = trim,
    cut = cut,
    cleanForm = cleanForm,
    wantsSteps = wantsSteps,
    cleanClientStats = cleanClientStats,
    oneLine = oneLine,
    age = age,
    contextLines = contextLines,
    staffText = staffText,
    conversation = conversation,
    playerText = playerText,
    discordNew = discordNew,
    discordStatus = discordStatus,
    discordMessage = discordMessage,
}
