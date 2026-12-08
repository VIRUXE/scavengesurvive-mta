-- The /additem grammar: words typed after the command -> a spawn spec, and back (toCommand). Pure: no MTA calls; the
-- server resolves the queries (item_resolve), checks contents pairs (item_contents.fromPairs), levels and limits.
--
--   /additem <query> <dDiIfFsSbB...> <values>        legacy form, exactly as dev's /additem (word 2 all specifiers
--                                                     and a word 3 present): data = encodeJsonArray(parseExtraData)
--   /additem <query words> [tokens] [+ <segment>]...  new form, at most M.MAX_SEGMENTS segments joined by a lone "+"
--
-- Tokens (per segment unless noted): x5 quantity, hp:3 / hp:50% condition, key=value contents field, =full / =empty
-- preset, ? / ?<loot table> random loot data, despawn:30m (world only), data:{json} raw data (level 5, checked by the
-- caller), !kit a kit instead of a query; for the whole line: @name / @me / @spec recipient, >world (default) >hands
-- >inv >bag >open >trunk[:vehicleId] >glove[:vehicleId] >c:<containerId> destination.
--
-- Spec: { legacy = bool, recipient = name, "me", "spec" or nil (the player you spectate, else yourself),
-- dest = { kind, id }, segments = { { query, qty, hp =
-- { value, percent }, pairs = { key = text }, preset = "full"|"empty", random = true|tableName, despawnSeconds,
-- rawData, kit, legacySpec, legacyValues }... } }. Nothing is resolved or clamped here except the syntax.
local M = {}

M.MAX_SEGMENTS = 8
M.LEGACY_SPECIFIERS = "^[dDiIfFsSbB]+$"
M.DEST_KINDS = { world = true, hands = true, inv = true, bag = true, open = true, trunk = true, glove = true, c = true }
-- quantity caps per command by staff level (plan "Limits and logging"); world items per command; items a minute
M.QTY_BY_LEVEL = { [3] = 10, [4] = 50, [5] = 200 }
M.WORLD_MAX = 30
M.PER_MINUTE = 300
M.CONFIRM_ABOVE = 25 -- a spawn of more items than this asks for a typed confirmation

-- Spawn position: 0.5 m in front along facing direction (upstream: x + 0.5*sin(-r), y + 0.5*cos(-r), z - floor offset)
function M.calculateSpawnPosition(x, y, z, rz)
    local rad = math.rad(rz or 0)
    local sx = x - math.sin(rad) * 0.5
    local sy = y + math.cos(rad) * 0.5
    local sz = z - 0.9
    return sx, sy, sz, (rz or 0)
end

M.RING_FIRST = 0.5
M.RING_SPACING = 0.35

-- n world positions { x, y, z, rz } for several items: half rings in front of the player, the first at 0.5 m straight
-- ahead (calculateSpawnPosition), each ring 0.35 m further out, items 0.35 m apart along it, centre first then
-- alternating left and right.
function M.ring(n, x, y, z, rz)
    rz = rz or 0
    local out = {}
    local ringNo = 0
    while #out < n do
        local r = M.RING_FIRST + ringNo * M.RING_SPACING
        local step = M.RING_SPACING / r -- radians between neighbours on this ring
        local side = math.floor((math.pi / 2) / step) -- how many fit each side within +-90 degrees
        local offsets = { 0 }
        for k = 1, side do
            offsets[#offsets + 1] = k * step
            offsets[#offsets + 1] = -k * step
        end
        for _, a in ipairs(offsets) do
            if #out >= n then
                break
            end
            local rad = math.rad(rz) + a
            out[#out + 1] = { x = x - math.sin(rad) * r, y = y + math.cos(rad) * r, z = z - 0.9, rz = rz }
        end
        ringNo = ringNo + 1
    end
    return out
end

-- Quantity caps for a staff level: { qty = most items per command (0 below level 3), world = most world items per
-- command, perMinute = most items a minute (nil = unlimited, level 5) }.
function M.limits(level)
    level = math.min(5, math.floor(tonumber(level) or 0))
    return {
        qty = M.QTY_BY_LEVEL[level] or 0,
        world = M.WORLD_MAX,
        perMinute = level < 5 and M.PER_MINUTE or nil,
    }
end

local UNITS = { s = 1, m = 60, h = 3600, d = 86400 }

-- "30s", "30m", "2h", "1d" or a bare number of seconds -> seconds (> 0), or nil, reason.
function M.parseDuration(text)
    local n, unit = tostring(text or ""):lower():match("^(%d+%.?%d*)([smhd]?)$")
    n = tonumber(n)
    if not n or n <= 0 then
        return nil, string.format("bad duration '%s' (use 30s, 30m, 2h)", tostring(text))
    end
    return math.floor(n * UNITS[unit ~= "" and unit or "s"] + 0.5)
end

-- seconds -> the shortest exact form parseDuration reads back ("90" -> "90s", 1800 -> "30m", 7200 -> "2h").
function M.formatDuration(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    for _, u in ipairs({ { "d", 86400 }, { "h", 3600 }, { "m", 60 } }) do
        if seconds >= u[2] and seconds % u[2] == 0 then
            return (seconds / u[2]) .. u[1]
        end
    end
    return seconds .. "s"
end

-- Parse comma-separated extra data by specifiers (d int, f float, s string, b bool)
function M.parseExtraData(specifiers, dataStr)
    if not specifiers or specifiers == "" then
        return nil
    end

    local spec = specifiers:match("^%s*(.-)%s*$")
    if spec == "" then
        return nil
    end

    local sscanfFormat = string.format("p<,>e<%s>", spec)
    local err = string.format("Format of exdata did not match specifier: '%s'", sscanfFormat)

    if not dataStr or dataStr:match("^%s*$") then
        return nil, err
    end

    local values = {}
    for part in (dataStr .. ","):gmatch("(.-),") do
        local trimmed = part:match("^%s*(.-)%s*$")
        values[#values + 1] = trimmed
    end

    if #values ~= #spec then
        return nil, err
    end

    local parsed = {}
    for i = 1, #spec do
        local ch = spec:sub(i, i):lower()
        local val = values[i]
        if val == nil or val == "" then
            return nil, err
        end

        if ch == "d" or ch == "i" then
            if not val:match("^%-?%d+$") then
                return nil, err
            end
            parsed[i] = tonumber(val)
        elseif ch == "f" then
            local n = tonumber(val)
            if not n then
                return nil, err
            end
            parsed[i] = n
        elseif ch == "s" then
            parsed[i] = val
        elseif ch == "b" then
            local vl = val:lower()
            if vl == "1" or vl == "true" then
                parsed[i] = true
            elseif vl == "0" or vl == "false" then
                parsed[i] = false
            else
                return nil, err
            end
        else
            return nil, err
        end
    end

    return parsed
end

-- Serialize array to MTA-wrapped JSON array string for DB p_data parameter.
-- MTA's fromJSON unwraps one outer array level (treating [...] as an argument list),
-- so wrapping as "[[...]]" ensures fromJSON restores the inner table array.
function M.encodeJsonArray(tbl)
    if type(tbl) ~= "table" then
        return nil
    end
    local parts = {}
    for i = 1, #tbl do
        local v = tbl[i]
        if type(v) == "number" then
            parts[i] = tostring(v)
        elseif type(v) == "string" then
            local escaped =
                tostring(v):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t")
            parts[i] = '"' .. escaped .. '"'
        elseif type(v) == "boolean" then
            parts[i] = v and "true" or "false"
        else
            parts[i] = "null"
        end
    end
    return "[[" .. table.concat(parts, ",") .. "]]"
end

-- Split a typed line into words, dropping a leading /command word ("/additem m9 x2" -> { "m9", "x2" }).
function M.words(line)
    local out = {}
    for w in tostring(line or ""):gmatch("%S+") do
        out[#out + 1] = w
    end
    if out[1] and out[1]:sub(1, 1) == "/" then
        table.remove(out, 1)
    end
    return out
end

-- Nesting depth change of a piece of JSON text, ignoring brackets inside strings; `inString` carries over words.
local function jsonDepth(text, depth, inString)
    local i, n = 1, #text
    while i <= n do
        local c = text:sub(i, i)
        if inString then
            if c == "\\" then
                i = i + 1
            elseif c == '"' then
                inString = false
            end
        elseif c == '"' then
            inString = true
        elseif c == "{" or c == "[" then
            depth = depth + 1
        elseif c == "}" or c == "]" then
            depth = depth - 1
        end
        i = i + 1
    end
    return depth, inString
end

local function parseDest(text)
    local lower = text:lower()
    local kind, id = lower:match("^(%a+):(%d+)$")
    if not kind then
        kind = lower
    end
    if not M.DEST_KINDS[kind] then
        return nil, string.format("unknown destination '>%s' (world, hands, inv, bag, open, trunk, glove, c:ID)", text)
    end
    if kind == "c" and not id then
        return nil, "a container destination needs its id: >c:123"
    end
    if id and kind ~= "c" and kind ~= "trunk" and kind ~= "glove" then
        return nil, string.format("'>%s' takes no id", kind)
    end
    return { kind = kind, id = tonumber(id) }
end

local function sameDest(a, b)
    return a.kind == b.kind and a.id == b.id
end

local function legacy(words)
    local spec = words[2]
    local values = table.concat(words, " ", 3)
    local arr, err = M.parseExtraData(spec, values)
    if not arr then
        return nil, err
    end
    return {
        legacy = true,
        dest = { kind = "world" },
        segments = {
            {
                query = words[1],
                qty = 1,
                rawData = M.encodeJsonArray(arr),
                legacySpec = spec,
                legacyValues = values,
            },
        },
    }
end

-- One token of a segment into seg (or the line-wide fields of spec). Returns true, or nil, reason.
local function token(w, seg, spec, env)
    local first = w:sub(1, 1)
    if w:match("^[xX]%d+$") then
        if seg.qty then
            return nil, "quantity given twice in one segment"
        end
        local n = tonumber(w:sub(2))
        if n < 1 then
            return nil, "quantity must be at least 1"
        end
        seg.qty = n
    elseif first == "@" then
        local name = w:sub(2)
        if name == "" then
            return nil, "'@' needs a player name (or @me, @spec)"
        end
        -- "me" and "spec" (the player the caller spectates) stay in the spec as those words: no recipient at all
        -- is not the same as @me, since it means the watched player while the caller spectates
        local low = name:lower()
        local r = (low == "me" or low == "spec") and low or name
        if spec.recipientGiven and spec.recipientGiven ~= r then
            return nil, "only one recipient per command"
        end
        spec.recipientGiven = r
        spec.recipient = r
    elseif first == ">" then
        local d, err = parseDest(w:sub(2))
        if not d then
            return nil, err
        end
        if spec.destGiven and not sameDest(spec.dest, d) then
            return nil, "only one destination per command"
        end
        spec.dest, spec.destGiven = d, true
    elseif w:lower():match("^hp:") then
        if seg.hp then
            return nil, "hp given twice in one segment"
        end
        local num, pct = w:sub(4):match("^(%d+%.?%d*)(%%?)$")
        num = tonumber(num)
        if not num then
            return nil, string.format("bad hp '%s' (hp:3 or hp:50%%)", w)
        end
        if pct == "%" and num > 100 then
            return nil, "hp percentage above 100"
        end
        seg.hp = { value = num, percent = pct == "%" }
    elseif w:lower():match("^despawn:") then
        local s, err = M.parseDuration(w:sub(9))
        if not s then
            return nil, err
        end
        seg.despawnSeconds = s
    elseif w == "=full" or w == "=empty" then
        if seg.preset and seg.preset ~= w:sub(2) then
            return nil, "=full and =empty together"
        end
        seg.preset = w:sub(2)
    elseif first == "?" then
        local t = w:sub(2)
        if t ~= "" and not t:match("^[%w_]+$") then
            return nil, string.format("bad loot table '%s'", t)
        end
        if t ~= "" and env and env.lootTables and not env.lootTables[t] then
            return nil, string.format("unknown loot table '%s'", t)
        end
        seg.random = t ~= "" and t or true
    elseif first == "!" then
        local k = w:sub(2)
        if not k:match("^[%w_%-]+$") then
            return nil, string.format("bad kit name '%s'", k)
        end
        if seg.kit then
            return nil, "one kit per segment"
        end
        seg.kit = k
    elseif w:match("^[%a_][%w_]*=.+$") then
        local k, v = w:match("^([%a_][%w_]*)=(.+)$")
        seg.pairs = seg.pairs or {}
        if seg.pairs[k] ~= nil then
            return nil, string.format("%s given twice", k)
        end
        seg.pairs[k] = v
    else
        return nil, string.format("unknown option '%s'", w)
    end
    return true
end

local function isToken(w)
    local lw = w:lower()
    return w:match("^[xX]%d+$")
        or w:match("^[@>?!=]")
        or lw:match("^hp:")
        or lw:match("^despawn:")
        or lw:match("^data:")
        or w:match("^[%a_][%w_]*=.+$")
end

local function checkSegment(seg, n)
    if not seg.query and not seg.kit then
        return nil, string.format("segment %d names no item", n)
    end
    if seg.query and seg.kit then
        return nil, string.format("segment %d: a kit takes no item query", n)
    end
    if seg.kit and (seg.pairs or seg.preset or seg.random or seg.rawData or seg.hp) then
        return nil, string.format("segment %d: a kit takes only x<n>, despawn and the line's @ and >", n)
    end
    local fills = (seg.pairs and 1 or 0) + (seg.preset and 1 or 0) + (seg.random and 1 or 0) + (seg.rawData and 1 or 0)
    if fills > 1 and not (seg.pairs and seg.preset and fills == 2) then
        return nil, string.format("segment %d: choose one of key=value, ?random or data:", n)
    end
    seg.qty = seg.qty or 1
    return true
end

-- words (as M.words gives them, without the command) -> spec, or nil, reason. env = { lootTables = { name = true } }
-- (optional: checks ?table names).
function M.parse(words, env)
    words = words or {}
    if #words == 0 then
        return nil, "nothing to spawn"
    end
    if #words >= 3 and words[2]:match(M.LEGACY_SPECIFIERS) then
        return legacy(words)
    end
    local spec = { legacy = false, dest = { kind = "world" }, segments = {} }
    local seg, queryWords = {}, {}
    local function close()
        if #queryWords > 0 then
            seg.query = table.concat(queryWords, " ")
        end
        local ok, err = checkSegment(seg, #spec.segments + 1)
        if not ok then
            return nil, err
        end
        spec.segments[#spec.segments + 1] = seg
        if #spec.segments > M.MAX_SEGMENTS then
            return nil, string.format("at most %d segments joined by +", M.MAX_SEGMENTS)
        end
        seg, queryWords = {}, {}
        return true
    end
    local i = 1
    while i <= #words do
        local w = words[i]
        if w == "+" then
            local ok, err = close()
            if not ok then
                return nil, err
            end
        elseif w:lower():match("^data:") then
            if seg.rawData then
                return nil, "data: given twice in one segment"
            end
            local parts = { w:sub(6) }
            local depth, inString = jsonDepth(parts[1], 0, false)
            while (depth > 0 or inString) and i < #words do
                i = i + 1
                parts[#parts + 1] = words[i]
                depth, inString = jsonDepth(words[i], depth, inString)
            end
            local json = table.concat(parts, " ")
            if depth ~= 0 or inString or not json:match("^[%[{]") then
                return nil, "data: needs a JSON object or array, data:{...}"
            end
            seg.rawData = json
        elseif not seg.sawToken and not isToken(w) then
            queryWords[#queryWords + 1] = w -- leading words of a segment are its query
        else
            local ok, err = token(w, seg, spec, env)
            if not ok then
                return nil, err
            end
        end
        if w ~= "+" and (seg.rawData or isToken(w)) then
            seg.sawToken = true
        end
        i = i + 1
    end
    local ok, err = close()
    if not ok then
        return nil, err
    end
    for _, s in ipairs(spec.segments) do
        s.sawToken = nil
    end
    if spec.dest.kind ~= "world" then
        for n, s in ipairs(spec.segments) do
            if s.despawnSeconds then
                return nil, string.format("segment %d: despawn: is for world items only", n)
            end
        end
    end
    spec.recipientGiven, spec.destGiven = nil, nil
    return spec
end

local function sortedKeys(t)
    local keys = {}
    for k in pairs(t) do
        keys[#keys + 1] = k
    end
    table.sort(keys)
    return keys
end

local function num(n)
    if n == math.floor(n) then
        return string.format("%d", n)
    end
    return (string.format("%.3f", n):gsub("0+$", ""):gsub("%.$", ""))
end

-- A spec as the /additem line that makes it (the Items window's "Copy command"); M.parse(M.words(line)) gives the
-- same spec back.
function M.toCommand(spec, command)
    local out = { "/" .. (command or "additem") }
    if spec.legacy then
        local s = spec.segments[1]
        out[#out + 1] = s.query
        out[#out + 1] = s.legacySpec
        out[#out + 1] = s.legacyValues
        return table.concat(out, " ")
    end
    for n, s in ipairs(spec.segments) do
        if n > 1 then
            out[#out + 1] = "+"
        end
        out[#out + 1] = s.kit and ("!" .. s.kit) or s.query
        if (s.qty or 1) ~= 1 then
            out[#out + 1] = "x" .. s.qty
        end
        if s.hp then
            out[#out + 1] = "hp:" .. num(s.hp.value) .. (s.hp.percent and "%" or "")
        end
        if s.preset then
            out[#out + 1] = "=" .. s.preset
        end
        for _, k in ipairs(sortedKeys(s.pairs or {})) do
            out[#out + 1] = k .. "=" .. tostring(s.pairs[k])
        end
        if s.random then
            out[#out + 1] = "?" .. (s.random == true and "" or s.random)
        end
        if s.despawnSeconds then
            out[#out + 1] = "despawn:" .. M.formatDuration(s.despawnSeconds)
        end
        if s.rawData then
            out[#out + 1] = "data:" .. s.rawData
        end
    end
    if spec.recipient then
        out[#out + 1] = "@" .. spec.recipient
    end
    local d = spec.dest
    if d and d.kind ~= "world" then
        out[#out + 1] = ">" .. d.kind .. (d.id and (":" .. d.id) or "")
    end
    return table.concat(out, " ")
end

-- Total items a spec makes, kits counted as `kitSize(name)` items each (1 when not given).
function M.count(spec, kitSize)
    local n = 0
    for _, s in ipairs(spec.segments or {}) do
        local per = s.kit and (kitSize and kitSize(s.kit) or 1) or 1
        n = n + (s.qty or 1) * per
    end
    return n
end

return M
