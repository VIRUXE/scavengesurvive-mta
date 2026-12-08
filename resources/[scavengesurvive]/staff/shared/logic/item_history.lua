-- One item's history for the staff History tab: the rows of `items FOR SYSTEM_TIME ALL` for its id (every version the
-- table kept, 14 days) turned into events, merged by time with its game_log rows. Pure: no MTA calls; JSON is read by
-- the small decoder below so it runs under plain Lua too. Data values never reach a row, only key names.
local M = {}

-- A row_end at or past this is the open-ended current version (MariaDB's TIMESTAMP maximum is 2038 on older builds,
-- 2106 on 64-bit ones since 11.5).
M.OPEN_END = "2038-01-19"
M.WORN = { hat = true, mask = true, armour = true, parachute = true, eyes = true, bag = true }
M.HAND = { held = true, holster = true }
-- a first version starting more than this many seconds after the item's created_at is not its creation (a loot batch
-- writes its rows well within it)
M.CREATED_SLACK = 120

local function db(v)
    if v == false or v == nil then
        return nil
    end
    return v
end

-- Minimal JSON decoder: objects, arrays, strings (\uXXXX kept as '?' past ASCII), numbers, true/false/null (nil).
local function skipWs(s, i)
    return s:find("[^%s]", i) or #s + 1
end

local decodeValue

local function decodeString(s, i)
    local out, j = {}, i + 1
    while j <= #s do
        local c = s:sub(j, j)
        if c == '"' then
            return table.concat(out), j + 1
        elseif c == "\\" then
            local e = s:sub(j + 1, j + 1)
            local map = { n = "\n", t = "\t", r = "\r", b = "\b", f = "\f" }
            if e == "u" then
                local code = tonumber(s:sub(j + 2, j + 5), 16) or 63
                out[#out + 1] = code < 128 and string.char(code) or "?"
                j = j + 6
            else
                out[#out + 1] = map[e] or e
                j = j + 2
            end
        else
            out[#out + 1] = c
            j = j + 1
        end
    end
    error("unterminated string")
end

decodeValue = function(s, i)
    i = skipWs(s, i)
    local c = s:sub(i, i)
    if c == "{" then
        local obj = {}
        i = skipWs(s, i + 1)
        if s:sub(i, i) == "}" then
            return obj, i + 1
        end
        while true do
            local k
            k, i = decodeString(s, skipWs(s, i))
            i = skipWs(s, i)
            assert(s:sub(i, i) == ":", "colon expected")
            obj[k], i = decodeValue(s, i + 1)
            i = skipWs(s, i)
            local d = s:sub(i, i)
            if d == "}" then
                return obj, i + 1
            end
            assert(d == ",", "comma expected")
            i = i + 1
        end
    elseif c == "[" then
        local arr, n = {}, 0
        i = skipWs(s, i + 1)
        if s:sub(i, i) == "]" then
            return arr, i + 1
        end
        while true do
            n = n + 1
            arr[n], i = decodeValue(s, i)
            i = skipWs(s, i)
            local d = s:sub(i, i)
            if d == "]" then
                return arr, i + 1
            end
            assert(d == ",", "comma expected")
            i = i + 1
        end
    elseif c == '"' then
        return decodeString(s, i)
    elseif s:sub(i, i + 3) == "true" then
        return true, i + 4
    elseif s:sub(i, i + 4) == "false" then
        return false, i + 5
    elseif s:sub(i, i + 3) == "null" then
        return nil, i + 4
    end
    local numText = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
    assert(numText and numText ~= "", "value expected")
    return tonumber(numText), i + #numText
end

-- JSON text -> Lua value, or nil when it does not parse (a table passes through).
function M.decodeJson(text)
    if type(text) == "table" then
        return text
    end
    if type(text) ~= "string" or text == "" then
        return nil
    end
    local ok, v = pcall(decodeValue, text, 1)
    return ok and v or nil
end

-- Canonical text of a value for comparing two versions (keys sorted).
local function canon(v)
    if type(v) ~= "table" then
        return tostring(v)
    end
    local keys = {}
    for k in pairs(v) do
        keys[#keys + 1] = tostring(k)
    end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do
        local val = v[k]
        if val == nil then
            val = v[tonumber(k)]
        end
        parts[#parts + 1] = k .. "=" .. canon(val)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

-- The data of a version as a flat key -> value table: MTA's "[{...}]" wrapping unwrapped, an array keyed [1], [2]...
local function dataKeys(text)
    local v = M.decodeJson(db(text))
    if type(v) ~= "table" then
        return {}
    end
    if #v == 1 and type(v[1]) == "table" then
        v = v[1]
    end
    local out = {}
    for k, val in pairs(v) do
        out[type(k) == "number" and ("[" .. k .. "]") or tostring(k)] = canon(val)
    end
    return out
end

-- Names of the keys whose value differs between two data texts, sorted.
function M.changedKeys(beforeText, afterText)
    local a, b = dataKeys(beforeText), dataKeys(afterText)
    local seen, out = {}, {}
    for k, v in pairs(a) do
        if b[k] ~= v then
            seen[k] = true
        end
    end
    for k, v in pairs(b) do
        if a[k] ~= v then
            seen[k] = true
        end
    end
    for k in pairs(seen) do
        out[#out + 1] = k
    end
    table.sort(out)
    return out
end

local function label(names, group, id)
    if not id then
        return nil
    end
    local t = names and names[group]
    return t and t[id] or nil
end

local function charLabel(names, id)
    if not id then
        return nil
    end
    return label(names, "characters", id) or ("char #" .. id)
end

-- Where a version is: { kind = "world"|"container"|<holder_kind>, text }.
function M.location(v, names)
    if db(v.x) then
        local text = string.format("world %.1f, %.1f, %.1f", tonumber(v.x) or 0, tonumber(v.y) or 0, tonumber(v.z) or 0)
        local int, dim = tonumber(db(v.interior)) or 0, tonumber(db(v.dimension)) or 0
        if int ~= 0 or dim ~= 0 then
            text = text .. string.format(" int %d dim %d", int, dim)
        end
        return { kind = "world", text = text, key = "w" .. text }
    end
    local c = db(v.container_id)
    if c then
        local name = label(names, "containers", tonumber(c) or c)
        local text =
            string.format("c:%s%s slot %s", tostring(c), name and (" (" .. name .. ")") or "", tostring(db(v.slot)))
        return { kind = "container", text = text, key = "c" .. tostring(c), container = c }
    end
    local h = db(v.holder_char_id)
    if h then
        local kind = db(v.holder_kind) or "held"
        local who = charLabel(names, tonumber(h) or h)
        return { kind = kind, text = kind .. " by " .. who, key = "h" .. tostring(h) .. kind, holder = h, who = who }
    end
    return { kind = "unknown", text = "?", key = "?" }
end

-- The event a location change is: picked up, dropped, put in container, taken, worn or moved.
local function moveEvent(a, b)
    if a.kind == "world" and M.HAND[b.kind] then
        return "picked up", b.who
    end
    if M.HAND[a.kind] and b.kind == "world" then
        return "dropped", a.who
    end
    if b.kind == "container" and a.kind ~= "container" then
        return "put in container", a.who
    end
    if a.kind == "container" and b.kind ~= "container" then
        return "taken", b.who
    end
    if M.WORN[b.kind] and not M.WORN[a.kind] then
        return "worn", b.who
    end
    return "moved", b.who or a.who
end

-- Seconds of a "YYYY-MM-DD HH:MM:SS[.ffffff]" text on a day count good for differences, or nil.
local function seconds(at)
    local y, mo, d, h, mi, s = tostring(db(at) or ""):match("^(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)")
    if not y then
        return nil
    end
    y, mo, d = tonumber(y), tonumber(mo), tonumber(d)
    if mo <= 2 then
        y, mo = y - 1, mo + 12
    end
    local days = 365 * y
        + math.floor(y / 4)
        - math.floor(y / 100)
        + math.floor(y / 400)
        + math.floor((153 * (mo - 3) + 2) / 5)
        + d
    return days * 86400 + tonumber(h) * 3600 + tonumber(mi) * 60 + tonumber(s)
end

local function isOpen(rowEnd)
    rowEnd = db(rowEnd)
    return rowEnd == nil or tostring(rowEnd) >= M.OPEN_END
end

-- Sort key of a time text: "YYYY-MM-DD HH:MM:SS[.ffffff]" padded to microseconds.
local function timeKey(at)
    local s = tostring(db(at) or "")
    local base, frac = s:match("^([^%.]+)%.?(%d*)$")
    if not base then
        return s
    end
    return base .. "." .. (frac .. "000000"):sub(1, 6)
end

local function logChange(dataText)
    local d = M.decodeJson(db(dataText))
    if type(d) ~= "table" then
        return ""
    end
    local keys = {}
    for k, v in pairs(d) do
        if type(v) ~= "table" and k ~= "item_id" then
            keys[#keys + 1] = k
        end
    end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do
        parts[#parts + 1] = k .. "=" .. tostring(d[k])
    end
    local s = table.concat(parts, " ")
    return #s > 160 and (s:sub(1, 157) .. "...") or s
end

local function logWho(row, names, d)
    local c, a = tonumber(db(row.character_id)), tonumber(db(row.account_id))
    local who = label(names, "characters", c) or label(names, "accounts", a)
    if who then
        return who
    end
    if type(d) == "table" and type(d.name) == "string" then
        return d.name
    end
    if c then
        return "char #" .. c
    end
    return a and ("account #" .. a) or nil
end

-- versions: rows of `items FOR SYSTEM_TIME ALL WHERE id = ?` (any order; the columns of sql/schema.sql items incl.
-- row_start, row_end and, optionally, created_at; DB NULL as false). logRows: game_log rows { at, kind, resource,
-- account_id, character_id,
-- data }. names = { characters = { [id] = label }, accounts = {...}, containers = {...} } (all optional).
-- Returns rows { at, event, where, who, change, source = "version"|"log", kind (log rows), count, atEnd } ordered by
-- time. Consecutive data-only versions collapse into one "data changed xN" row naming the keys, never the values.
function M.timeline(versions, logRows, names)
    local vs = {}
    for _, v in ipairs(versions or {}) do
        vs[#vs + 1] = v
    end
    table.sort(vs, function(a, b)
        return timeKey(a.row_start) < timeKey(b.row_start)
    end)
    local rows = {}
    local function add(r)
        r.seq = #rows + 1
        rows[#rows + 1] = r
        return r
    end
    local lastData = nil -- the open "data changed" row while only data keeps changing
    local prev, prevLoc
    for _, v in ipairs(vs) do
        local loc = M.location(v, names)
        local at = db(v.row_start)
        if not prev then
            local how = db(v.loot_spawn_id) and "created (loot)" or "created"
            -- the oldest version given is not always the first the item had: older ones are pruned after 14 days
            -- and a query keeps only its newest rows. created_at (when the version rows carry it) tells.
            local made, first = seconds(v.created_at), seconds(at)
            if made and first and first - made > M.CREATED_SLACK then
                how = "earliest kept"
            end
            local change = string.format("%s hp %s", tostring(v.type_uname), tostring(v.hitpoints))
            add({ at = at, event = how, where = loc.text, who = loc.who, change = change, source = "version" })
            lastData = nil
        else
            local hpChanged = tostring(prev.hitpoints) ~= tostring(v.hitpoints)
            local moved = prevLoc.key ~= loc.key
                or (loc.kind == "container" and tostring(prev.slot) ~= tostring(v.slot))
            local keys = M.changedKeys(prev.data, v.data)
            if moved then
                local ev, who = moveEvent(prevLoc, loc)
                add({ at = at, event = ev, where = loc.text, who = who, change = prevLoc.text .. " > " .. loc.text })
                lastData = nil
            end
            if hpChanged then
                local change = tostring(prev.hitpoints) .. " > " .. tostring(v.hitpoints)
                add({ at = at, event = "hp changed", where = loc.text, who = loc.who, change = change })
                lastData = nil
            end
            if #keys > 0 then
                if lastData and not moved and not hpChanged then
                    lastData.count = lastData.count + 1
                    lastData.atEnd = at
                    for _, k in ipairs(keys) do
                        lastData.keySet[k] = true
                    end
                else
                    local set = {}
                    for _, k in ipairs(keys) do
                        set[k] = true
                    end
                    lastData = add({ at = at, event = "data changed", where = loc.text, who = loc.who, count = 1 })
                    lastData.keySet = set
                end
            end
            if (moved or hpChanged) and #keys == 0 then
                lastData = nil
            end
        end
        prev, prevLoc = v, loc
    end
    if prev and not isOpen(prev.row_end) then
        add({ at = db(prev.row_end), event = "destroyed", where = prevLoc.text, who = prevLoc.who, change = "" })
    end
    for _, r in ipairs(rows) do
        r.source = "version"
        if r.keySet then
            local keys = {}
            for k in pairs(r.keySet) do
                keys[#keys + 1] = k
            end
            table.sort(keys)
            r.change = table.concat(keys, ", ")
            if r.count > 1 then
                r.event = "data changed x" .. r.count
            end
            r.keySet = nil
        end
        r.change = r.change or ""
    end
    for _, l in ipairs(logRows or {}) do
        local d = M.decodeJson(db(l.data))
        add({
            at = db(l.at),
            event = tostring(l.kind),
            kind = l.kind,
            where = db(l.resource) or "",
            who = logWho(l, names, d),
            change = logChange(l.data),
            source = "log",
        })
    end
    table.sort(rows, function(a, b)
        local ka, kb = timeKey(a.at), timeKey(b.at)
        if ka ~= kb then
            return ka < kb
        end
        return a.seq < b.seq
    end)
    for _, r in ipairs(rows) do
        r.seq = nil
    end
    return rows
end

return M
