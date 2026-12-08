-- Ranked item type resolver for /additem, the Items window grid and every staff command that names a type. Pure: no
-- MTA calls; the type list, the definition lookup and the translated-name function are passed in.
--
-- Ranks (lower is better), each tried against the uname, the English name and the actor's translated name:
--   0 exact uname (case ignored) or numeric id     4 word or CamelCase-hump prefix (or hump initials, 2+ letters)
--   1 exact name                                   5 uname substring
--   2 uname prefix                                 6 name substring
--   3 name prefix                                  7 subsequence (the query's letters in order, 2+ letters)
--                                                  8 edit distance 1 (queries up to 5 letters) or 2 (longer)
-- A numeric query is the 0-based index into the type order (upstream item ids). Index 0 (NULL) and the placeholder
-- types NULL2..NULL4 never resolve and are left out of the catalog. Inside a rank: shorter uname first, then order.
local M = {}

M.CANDIDATES = 8
M.PLACEHOLDERS = { NULL = true, NULL2 = true, NULL3 = true, NULL4 = true }

local function trim(s)
    return (tostring(s or ""):match("^%s*(.-)%s*$"))
end

-- CamelCase humps and digit runs of a uname, lower-cased: "AK47Rifle" -> { "ak", "47", "rifle" },
-- "M9PistolSD" -> { "m", "9", "pistol", "sd" }.
local function humps(uname)
    local out = {}
    for part in
        uname
            :gsub("(%l)(%u)", "%1 %2")
            :gsub("(%u)(%u%l)", "%1 %2")
            :gsub("(%a)(%d)", "%1 %2")
            :gsub("(%d)(%a)", "%1 %2")
            :gmatch("%S+")
    do
        out[#out + 1] = part:lower()
    end
    return out
end

local function words(name)
    local out = {}
    for w in name:lower():gmatch("[^%s%p]+") do
        out[#out + 1] = w
    end
    return out
end

local function initials(parts)
    local s = {}
    for i, p in ipairs(parts) do
        s[i] = p:sub(1, 1)
    end
    return table.concat(s)
end

-- One catalog entry: what the ranks compare, worked out once.
local function entry(uname, def, index, translated)
    local name = def and def.name or uname
    local e = {
        uname = uname,
        name = name,
        tname = translated ~= name and translated or nil,
        id = index - 1,
        index = index,
        category = def and def.category or "",
        def = def,
        lu = uname:lower(),
        ln = name:lower(),
    }
    e.lt = e.tname and e.tname:lower() or nil
    e.humps = humps(uname)
    e.words = words(name)
    e.twords = e.lt and words(e.lt) or nil
    e.hinit, e.winit = initials(e.humps), initials(e.words)
    return e
end

-- The catalog every other call takes: order = the type list (index 1 = NULL, upstream id 0), itemType(uname) -> def,
-- translate(uname) -> the actor's name for it (optional). { entries = { entry... } in order, byUname, byId, order }.
-- An entry is { uname, name, tname, id, index, category, def, ... }.
function M.build(order, itemType, translate)
    local cat = { entries = {}, byUname = {}, byId = {}, order = order }
    for i, uname in ipairs(order or {}) do
        if not M.PLACEHOLDERS[uname] then
            local def = itemType and itemType(uname)
            local tname = translate and translate(uname) or nil
            local e = entry(uname, def, i, type(tname) == "string" and tname or nil)
            cat.entries[#cat.entries + 1] = e
            cat.byUname[uname] = e
            cat.byId[e.id] = e
        end
    end
    return cat
end

local function startsWith(s, q)
    return s ~= nil and s:byte(1) == q:byte(1) and s:sub(1, #q) == q
end

local function anyPrefix(list, q, from)
    if not list then
        return false
    end
    for i = from or 1, #list do
        if startsWith(list[i], q) then
            return true
        end
    end
    return false
end

local qChars, qCharsOf = {}, nil -- the letters of the last query, split once

local function subsequence(s, q)
    if not s then
        return false
    end
    if qCharsOf ~= q then
        qChars, qCharsOf = {}, q
        for i = 1, #q do
            qChars[i] = q:sub(i, i)
        end
    end
    local pos = 1
    for i = 1, #qChars do
        pos = s:find(qChars[i], pos, true)
        if not pos then
            return false
        end
        pos = pos + 1
    end
    return true
end

local rowA, rowB = {}, {} -- distance's two rows, reused between calls

-- Levenshtein distance of a and b, or nil once it must exceed max (rows cut early; lengths checked first).
local function distance(a, b, max)
    local la, lb = #a, #b
    if math.abs(la - lb) > max then
        return nil
    end
    local prev, cur = rowA, rowB
    for j = 0, lb do
        prev[j] = j
    end
    for i = 1, la do
        cur[0] = i
        local best = i
        local ca = a:byte(i)
        for j = 1, lb do
            local v = prev[j - 1] + (ca == b:byte(j) and 0 or 1)
            if prev[j] + 1 < v then
                v = prev[j] + 1
            end
            if cur[j - 1] + 1 < v then
                v = cur[j - 1] + 1
            end
            cur[j] = v
            if v < best then
                best = v
            end
        end
        if best > max then
            return nil
        end
        prev, cur = cur, prev
    end
    return prev[lb] <= max and prev[lb] or nil
end

-- Pigeonhole filter: within max edits of q, s holds at least one of max + 1 contiguous pieces of q unchanged.
local function mayBeNear(s, q, max)
    local len = math.floor(#q / (max + 1))
    for k = 0, max do
        local from = k * len + 1
        local to = k == max and #q or (k + 1) * len
        if s:find(q:sub(from, to), 1, true) then
            return true
        end
    end
    return false
end

local function near(s, q, max)
    return s ~= nil and math.abs(#s - #q) <= max and mayBeNear(s, q, max) and distance(s, q, max) ~= nil
end

local function nearAny(list, q, max)
    for _, w in ipairs(list or {}) do
        if near(w, q, max) then
            return true
        end
    end
    return false
end

-- Rank of an entry for an already trimmed, lower-cased query (nil = no match).
local function rankLower(q, e)
    if q == "" then
        return nil
    end
    if e.lu == q then
        return 0
    end
    if e.ln == q or e.lt == q then
        return 1
    end
    if startsWith(e.lu, q) then
        return 2
    end
    if startsWith(e.ln, q) or startsWith(e.lt, q) then
        return 3
    end
    if
        anyPrefix(e.humps, q, 2)
        or anyPrefix(e.words, q, 2)
        or anyPrefix(e.twords, q, 2)
        or (#q >= 2 and (startsWith(e.hinit, q) or startsWith(e.winit, q)))
    then
        return 4
    end
    if e.lu:find(q, 1, true) then
        return 5
    end
    if e.ln:find(q, 1, true) or (e.lt and e.lt:find(q, 1, true)) then
        return 6
    end
    if #q >= 2 and (subsequence(e.lu, q) or subsequence(e.ln, q) or subsequence(e.lt, q)) then
        return 7
    end
    local max = #q <= 5 and 1 or 2
    if #q >= 3 and (near(e.lu, q, max) or near(e.ln, q, max) or near(e.lt, q, max) or nearAny(e.words, q, max)) then
        return 8
    end
    return nil
end

-- Rank of one catalog entry for a query, or nil when it does not match. A numeric query ranks 0 on its own id only.
function M.rank(query, e)
    local q = trim(query):lower()
    if q:match("^%d+$") then
        return tonumber(q) == e.id and 0 or nil
    end
    return rankLower(q, e)
end

local function better(a, b)
    if a.rank ~= b.rank then
        return a.rank < b.rank
    end
    if #a.uname ~= #b.uname then
        return #a.uname < #b.uname
    end
    return a.index < b.index
end

-- Every matching entry as { uname, name, id, rank, entry }, best first.
local function matches(q, catalog)
    local found = {}
    for _, e in ipairs(catalog.entries) do
        local r = rankLower(q, e)
        if r then
            found[#found + 1] = { uname = e.uname, name = e.name, id = e.id, rank = r, index = e.index, entry = e }
        end
    end
    table.sort(found, better)
    return found
end

-- Whether the first of the best-ranked rows is a clear pick: alone at its rank, or (ranks 2-6) its uname a prefix of
-- the uname of every other row there (M9Pistol over M9PistolSD).
local function clearPick(found)
    local top = found[1]
    local second = found[2]
    if not second or second.rank ~= top.rank then
        return true
    end
    if top.rank >= 2 and top.rank <= 6 then
        for i = 2, #found do
            if found[i].rank ~= top.rank then
                break
            end
            if found[i].entry.lu:sub(1, #top.entry.lu) ~= top.entry.lu then
                return false
            end
        end
        return true
    end
    return false
end

-- The strict pick (opts.strict, every staff command): an exact uname, the only match there is, or an exact name
-- that no other type shares or begins with ("m9" is M9Pistol's name, yet M9PistolSD begins with it: not a pick;
-- weaker matches, a substring or a near spelling elsewhere, do not count against an exact name). Anything else
-- is for the caller to ask about.
local function strictPick(found)
    local top, second = found[1], found[2]
    return top.rank == 0 or #found == 1 or (top.rank == 1 and second.rank > 3)
end

-- The n types nearest to a query nothing matches, by edit distance to the uname or a name: { { uname, name, id } }.
function M.suggest(query, catalog, n)
    local q = trim(query):lower()
    local scored = {}
    for _, e in ipairs(catalog.entries) do
        local d = distance(e.lu, q, 99) or 99
        d = math.min(d, distance(e.ln, q, 99) or 99, e.lt and distance(e.lt, q, 99) or 99)
        scored[#scored + 1] = { d = d, e = e }
    end
    table.sort(scored, function(a, b)
        if a.d ~= b.d then
            return a.d < b.d
        end
        return a.e.index < b.e.index
    end)
    local out = {}
    for i = 1, math.min(n or 3, #scored) do
        local e = scored[i].e
        out[i] = { uname = e.uname, name = e.name, id = e.id }
    end
    return out
end

-- Resolve a typed query to one type: { best = uname or nil, candidates = { { uname, name, id, rank }... } (at most
-- opts.limit, default 8), total = how many matched, ambiguous = bool, error = text when best is nil }. opts.guess =
-- true takes the first candidate even on a tie (the legacy form); opts.strict = true takes one only when it is an
-- exact uname, an unshared exact name or the only match (strictPick).
function M.resolve(query, catalog, opts)
    opts = opts or {}
    local limit = opts.limit or M.CANDIDATES
    local q = trim(query)
    if q == "" then
        return { candidates = {}, ambiguous = false, error = "Missing item query" }
    end
    if q:match("^%-?%d+$") then
        local id = tonumber(q)
        local e = catalog.byId[id]
        if e then
            local only = { uname = e.uname, name = e.name, id = e.id, rank = 0 }
            return { best = e.uname, candidates = { only }, ambiguous = false }
        end
        local placeholder = catalog.order and catalog.order[id + 1]
        if id == 0 or (placeholder and M.PLACEHOLDERS[placeholder]) then
            return { candidates = {}, ambiguous = false, error = string.format("Item type %d cannot be created", id) }
        end
        return { candidates = {}, ambiguous = false, error = string.format("Invalid item type from integer: '%d'", id) }
    end
    local found = matches(q:lower(), catalog)
    local out = { candidates = {}, ambiguous = false, total = #found }
    for i = 1, math.min(#found, limit) do
        local f = found[i]
        out.candidates[i] = { uname = f.uname, name = f.name, id = f.id, rank = f.rank }
    end
    if #found == 0 then
        out.error = string.format("No item type matches '%s'", q)
    elseif opts.guess or (opts.strict and strictPick(found)) or (not opts.strict and clearPick(found)) then
        out.best = found[1].uname
    else
        out.ambiguous = true
        out.error = string.format("'%s' matches several item types", q)
    end
    return out
end

-- Rows for the Types grid: entries best match first (an empty query lists every entry in order), filtered to one
-- category when given, at most limit rows (default all). Returns the catalog's own entry tables (read-only).
function M.filter(query, catalog, limit, category)
    local q = trim(query):lower()
    local rows = {}
    limit = limit or math.huge
    if q == "" then
        for _, e in ipairs(catalog.entries) do
            if #rows >= limit then
                break
            end
            if not category or category == "" or e.category == category then
                rows[#rows + 1] = e
            end
        end
        return rows
    end
    local found
    if q:match("^%d+$") then
        local e = catalog.byId[tonumber(q)]
        found = {}
        if e then
            found[1] = { entry = e }
        end
        for _, f in ipairs(matches(q, catalog)) do
            if f.entry ~= e then
                found[#found + 1] = f
            end
        end
    else
        found = matches(q, catalog)
    end
    for _, f in ipairs(found) do
        if #rows >= limit then
            break
        end
        if not category or category == "" or f.entry.category == category then
            rows[#rows + 1] = f.entry
        end
    end
    return rows
end

return M
