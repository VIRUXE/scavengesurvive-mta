-- Item type facts for the staff Items window and logs: spec-sheet lines, where a type drops (loot tables) and what
-- makes or uses it (recipes), data masking for low levels, one-line data summaries, staff_actions details texts and
-- the restricted-type rule. Pure: no MTA calls; loot tables, recipes and levels are passed in.
local M = {}

-- The loot table names of data/generated/loot_tables.lua (the `M.<name>` lines there), in file order.
M.LOOT_TABLES = {
    "airdrop_food_medical",
    "airdrop_industrial",
    "airdrop_low_weapons",
    "airdrop_military_weapons",
    "airdrop_ordnance",
    "vehicle_civilian",
    "vehicle_glovebox",
    "vehicle_industrial",
    "vehicle_military",
    "vehicle_police",
    "world_civilian",
    "world_industrial",
    "world_medical",
    "world_military",
    "world_police",
    "world_survivor",
    "vending_snacks",
}

M.DETAILS_MAX = 255 -- staff_actions.details is varchar(255)
M.MASK = "***"
M.MASK_BELOW = 3 -- levels below this see secret data masked
M.SECRET_KEYS = { "combo", "code", "key", "pin", "password" }

-- Types that explode or launch explosives without an `explosive` block of their own in item_types.lua (those with
-- one, the timed/remote/proximity/trip devices, Dynamite and the Petrol Bomb, count by that block).
M.EXPLOSIVE_EXTRA = {
    Grenade = true,
    Molotov = true,
    RocketLauncher = true,
    Heatseeker = true,
    AmmoRocket = true,
    RemoteBomb = true,
    Explosive = true,
    IedBomb = true,
}

local function fmtNum(n)
    if type(n) ~= "number" then
        return tostring(n)
    end
    if n == math.floor(n) then
        return string.format("%d", n)
    end
    return (string.format("%.3f", n):gsub("0+$", ""):gsub("%.$", ""))
end

local function yes(b)
    return b and "yes" or "no"
end

local function sortedKeys(t)
    local keys = {}
    for k in pairs(t) do
        keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

-- Readable value of one categoryData field: lists of scalars joined, a liquids list as "Water 100, ...", other tables
-- as their entry count.
local function cdValue(k, v)
    if type(v) ~= "table" then
        return fmtNum(v)
    end
    if k == "liquids" then
        local parts = {}
        for _, l in ipairs(v) do
            parts[#parts + 1] = type(l) == "table" and (tostring(l[1]) .. " " .. fmtNum(l[2])) or tostring(l)
        end
        return table.concat(parts, ", ")
    end
    local n = 0
    for _ in pairs(v) do
        n = n + 1
    end
    return n .. " entries"
end

-- Every field of a type as readable "Label: value" lines, the category's own data last.
function M.specLines(def)
    if type(def) ~= "table" then
        return {}
    end
    local lines = {
        "Unique name: " .. tostring(def.uname),
        "Name: " .. tostring(def.name),
        "Category: " .. tostring(def.category),
        "Size: " .. fmtNum(def.size),
        "Max hitpoints: " .. fmtNum(def.maxHitpoints),
        "Model: " .. fmtNum(def.model),
        "Long pickup: " .. yes(def.longPickup),
        "Carry animation: " .. yes(def.useCarryAnim),
    }
    if def.colour and def.colour ~= -1 then
        lines[#lines + 1] = "Colour: " .. fmtNum(def.colour)
    end
    if type(def.explosive) == "table" then
        lines[#lines + 1] = string.format(
            "Explosive: %s, %s trigger",
            tostring(def.explosive.preset),
            tostring(def.explosive.trigger):lower()
        )
    end
    if def.defence then
        lines[#lines + 1] = "Defence: "
            .. (type(def.defence) == "table" and cdValue("defence", def.defence) or tostring(def.defence))
    end
    if def.partVehicle then
        lines[#lines + 1] = string.format("Vehicle part: %s %s", tostring(def.partVehicle), tostring(def.partName))
    end
    if def.wearOffsets then
        lines[#lines + 1] = "Wearable: yes"
    end
    local cd = type(def.categoryData) == "table" and def.categoryData or {}
    for _, k in ipairs(sortedKeys(cd)) do
        if k ~= "bag_offsets" then
            lines[#lines + 1] = string.format("%s.%s: %s", tostring(def.category), tostring(k), cdValue(k, cd[k]))
        end
    end
    return lines
end

-- uname -> { { table, weight, share (percent of the table's total weight, one decimal), perLimit, serverLimit } },
-- biggest share first. lootTables = { name = { entries = { { uname, weight, perLimit, serverLimit } } } }.
function M.lootIndex(lootTables)
    local out = {}
    for _, name in ipairs(sortedKeys(lootTables or {})) do
        local tbl = lootTables[name]
        local entries = type(tbl) == "table" and tbl.entries or {}
        local total = 0
        for _, e in ipairs(entries) do
            total = total + (tonumber(e.weight) or 0)
        end
        for _, e in ipairs(entries) do
            local w = tonumber(e.weight) or 0
            local list = out[e.uname] or {}
            out[e.uname] = list
            list[#list + 1] = {
                table = name,
                weight = w,
                share = total > 0 and math.floor(w / total * 1000 + 0.5) / 10 or 0,
                perLimit = e.perLimit,
                serverLimit = e.serverLimit,
            }
        end
    end
    for _, list in pairs(out) do
        table.sort(list, function(a, b)
            if a.share ~= b.share then
                return a.share > b.share
            end
            return a.table < b.table
        end)
    end
    return out
end

-- uname -> { asResult = { recipe... }, asIngredient = { recipe... }, asTool = { recipe... } } over the recipe list of
-- crafting/shared/logic/craft.lua (RECIPES: { name, kind, tool, ingredients = { { uname, count, keep } }, result }).
-- A kept ingredient (the Knife cutting a Bandage) counts as a tool.
function M.recipeIndex(recipes)
    local out = {}
    local function slot(uname)
        local s = out[uname]
        if not s then
            s = { asResult = {}, asIngredient = {}, asTool = {} }
            out[uname] = s
        end
        return s
    end
    local function push(list, r)
        if list[#list] ~= r then
            list[#list + 1] = r
        end
    end
    for _, r in ipairs(recipes or {}) do
        if r.result and r.result.uname then
            push(slot(r.result.uname).asResult, r)
        end
        if r.tool then
            push(slot(r.tool).asTool, r)
        end
        for _, ing in ipairs(r.ingredients or {}) do
            if ing.keep then
                push(slot(ing.uname).asTool, r)
            else
                push(slot(ing.uname).asIngredient, r)
            end
        end
    end
    return out
end

-- One recipe as a line: "workbench: Explosive + Timer [Screwdriver] -> TntTimebomb". nameOf(uname) gives the shown
-- name (default the uname).
function M.recipeLine(r, nameOf)
    nameOf = nameOf or function(u)
        return u
    end
    local parts, tools = {}, {}
    for _, ing in ipairs(r.ingredients or {}) do
        local n = nameOf(ing.uname) .. ((ing.count or 1) > 1 and (" x" .. ing.count) or "")
        if ing.keep then
            tools[#tools + 1] = n
        else
            parts[#parts + 1] = n
        end
    end
    if r.tool then
        table.insert(tools, 1, nameOf(r.tool))
    end
    local s = tostring(r.kind) .. ": " .. (#parts > 0 and table.concat(parts, " + ") or "-")
    if #tools > 0 then
        s = s .. " [" .. table.concat(tools, ", ") .. "]"
    end
    return s .. " -> " .. nameOf(r.result and r.result.uname or r.name)
end

local function isSecretKey(k)
    local lk = tostring(k):lower()
    for _, s in ipairs(M.SECRET_KEYS) do
        if lk:find(s, 1, true) then
            return true
        end
    end
    return false
end

local function maskTable(t)
    local out = {}
    for k, v in pairs(t) do
        if isSecretKey(k) and type(v) ~= "table" then
            out[k] = M.MASK
        elseif type(v) == "table" then
            out[k] = maskTable(v)
        else
            out[k] = v
        end
    end
    return out
end

-- Item data as a level may see it: below level 3 the values of keys holding combo, code, key, pin or password (any
-- case, anywhere in the name, any depth) become "***". Takes and returns a table (a copy when masked) or JSON text.
function M.maskData(data, level)
    if (tonumber(level) or 0) >= M.MASK_BELOW then
        return data
    end
    if type(data) == "table" then
        return maskTable(data)
    end
    if type(data) ~= "string" then
        return data
    end
    -- walk the text: a string followed by ":" is a key; a secret key's string or scalar value is replaced
    local out, i, n = {}, 1, #data
    local function stringEnd(j) -- index of the closing quote of the string opening at j
        j = j + 1
        while j <= n do
            local c = data:sub(j, j)
            if c == "\\" then
                j = j + 2
            elseif c == '"' then
                return j
            else
                j = j + 1
            end
        end
        return n
    end
    while i <= n do
        local c = data:sub(i, i)
        if c == '"' then
            local e = stringEnd(i)
            local key = data:sub(i + 1, e - 1)
            out[#out + 1] = data:sub(i, e)
            i = e + 1
            local ws, colon = data:match("^(%s*)(:?)", i)
            if colon == ":" and isSecretKey(key) then
                local vs = i + #ws + 1
                local vws = data:match("^%s*", vs)
                local v0 = vs + #vws
                local ve
                if data:sub(v0, v0) == '"' then
                    ve = stringEnd(v0)
                else
                    local scalar = data:match("^[%w%.%+%-]+", v0)
                    ve = scalar and (v0 + #scalar - 1) or nil
                end
                if ve then
                    out[#out + 1] = data:sub(i, v0 - 1) .. '"' .. M.MASK .. '"'
                    i = ve + 1
                end
            end
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

-- Flat scalar fields of JSON text ("key": value at any depth, the last one winning) and its bare array values, enough
-- for a summary; a table passes through (MTA's [{...}] wrapping unwrapped).
local function flat(data)
    if type(data) == "table" then
        if #data == 1 and type(data[1]) == "table" then
            return data[1]
        end
        return data
    end
    if type(data) ~= "string" then
        return {}
    end
    local out = {}
    for k, v in data:gmatch('"([^"]*)"%s*:%s*("?[^,"}%]]*"?)') do
        local str = v:match('^"(.*)"$')
        out[k] = str or tonumber(v) or (v == "true" and true) or (v == "false" and false) or v
    end
    if next(out) == nil then
        local inner = data:match("^%s*%[%s*%[(.*)%]%s*%]%s*$") or data:match("^%s*%[(.*)%]%s*$")
        if inner then
            local i = 0
            for v in (inner .. ","):gmatch("%s*(.-)%s*,") do
                i = i + 1
                out[i] = v:match('^"(.*)"$') or tonumber(v) or v
            end
        end
    end
    return out
end

local function keyList(d)
    local keys = {}
    for k in pairs(d) do
        keys[#keys + 1] = tostring(k)
    end
    table.sort(keys)
    return keys
end

-- A short one-line summary of an item's data for grids ("mag 5/17 +34 Ammo9mm", "0.5 L Water", "20 rds"), level
-- masking applied when a level is given. "" for no data.
function M.dataSummary(def, data, level)
    if level ~= nil then
        data = M.maskData(data, level)
    end
    local d = flat(data)
    if next(d) == nil then
        return ""
    end
    local cd = type(def) == "table" and type(def.categoryData) == "table" and def.categoryData or {}
    local cat = type(def) == "table" and def.category or ""
    local s
    if cat == "liquid" then
        local amount, liquid = tonumber(d.amount or d[1]), d.liquid or d[2]
        s = amount and string.format("%s L %s", fmtNum(amount), liquid and tostring(liquid) or "?") or nil
    elseif cat == "weapon" and cd.liquid ~= nil and d.mag ~= nil then
        s = string.format("fuel %s L", fmtNum((tonumber(d.mag) or 0) / 100))
    elseif cat == "weapon" and d.mag ~= nil then
        s = string.format("mag %s/%s", fmtNum(tonumber(d.mag) or 0), fmtNum(tonumber(cd.magSize) or 0))
        if (tonumber(d.reserve) or 0) > 0 then
            s = s .. " +" .. fmtNum(tonumber(d.reserve))
        end
        if d.ammoItem then
            s = s .. " " .. tostring(d.ammoItem)
        end
    elseif cat == "ammo" and d.rounds ~= nil then
        s = fmtNum(tonumber(d.rounds) or 0) .. " rds"
    elseif d.gas ~= nil then
        s = fmtNum(tonumber(d.gas) or 0) .. " kg gas"
    elseif d.drug ~= nil then
        s = string.format("%s x%s", tostring(d.drug), fmtNum(tonumber(d.charges) or 0))
    elseif d.pill ~= nil or d.inject ~= nil then
        s = tostring(d.pill or d.inject)
    end
    if not s then
        local keys = keyList(d)
        s = "data: " .. table.concat(keys, ", ")
    end
    return #s > 60 and (s:sub(1, 57) .. "...") or s
end

-- Cut a text to at most max bytes (default 255) without splitting a UTF-8 character; a cut text ends in "...".
function M.cut(text, max)
    text = tostring(text or "")
    max = max or M.DETAILS_MAX
    if #text <= max then
        return text
    end
    local stop = max - 3
    while stop > 0 do
        local b = text:byte(stop + 1)
        if not b or b < 0x80 or b >= 0xC0 then
            break
        end
        stop = stop - 1
    end
    return text:sub(1, stop) .. "..."
end

local function destText(dest)
    if type(dest) ~= "table" then
        return dest and tostring(dest) or "world"
    end
    return tostring(dest.kind) .. (dest.id and (":" .. dest.id) or "")
end

local function list(items, fmt)
    local parts = {}
    for _, it in ipairs(items or {}) do
        parts[#parts + 1] = fmt(it)
    end
    return table.concat(parts, ", ")
end

-- staff_actions.details texts (each cut to 255 bytes). Data values never appear, only key names.
M.details = {}

-- items = { { uname, n } }, opts = { dest, recipient, keys = { contents keys }, random, kit, ids = { item ids } }
-- -> "M9Pistol x2, Wrench >inv to Bob [mag,reserve] ids 12,13"
function M.details.spawn(items, opts)
    opts = opts or {}
    local s = list(items, function(it)
        return tostring(it.uname) .. ((it.n or 1) > 1 and (" x" .. it.n) or "")
    end)
    if opts.kit then
        s = "kit " .. tostring(opts.kit) .. ": " .. s
    end
    s = s .. " >" .. destText(opts.dest)
    if opts.recipient then
        s = s .. " to " .. tostring(opts.recipient)
    end
    if opts.keys and #opts.keys > 0 then
        s = s .. " [" .. table.concat(opts.keys, ",") .. "]"
    end
    if opts.random then
        s = s .. " ?" .. (opts.random == true and "" or tostring(opts.random))
    end
    if opts.ids and #opts.ids > 0 then
        s = s .. " ids " .. table.concat(opts.ids, ",")
    end
    return M.cut(s)
end

-- change = { hp = { from, to }, keys = { data keys }, raw = bool } -> "#123 M9Pistol hp 5>3 data mag,reserve"
function M.details.edit(itemId, uname, change)
    change = change or {}
    local s = string.format("#%s %s", tostring(itemId), tostring(uname))
    if change.hp then
        s = s
            .. string.format(" hp %s>%s", fmtNum(change.hp[1] or change.hp.from), fmtNum(change.hp[2] or change.hp.to))
    end
    if change.keys and #change.keys > 0 then
        s = s .. " data " .. table.concat(change.keys, ",")
    end
    if change.raw then
        s = s .. " (raw)"
    end
    return M.cut(s)
end

-- from, to = location texts or dest tables -> "#123 M9Pistol world>c:45"
function M.details.move(itemId, uname, from, to)
    return M.cut(string.format("#%s %s %s>%s", tostring(itemId), tostring(uname), destText(from), destText(to)))
end

-- items = { { id, uname } } -> "3 items: #1 Wrench, #2 Bat, #3 Backpack (+contents)"
function M.details.delete(items, withContents)
    items = items or {}
    local s = list(items, function(it)
        return "#" .. tostring(it.id) .. " " .. tostring(it.uname)
    end)
    if #items > 1 then
        s = #items .. " items: " .. s
    end
    if withContents then
        s = s .. " (+contents)"
    end
    return M.cut(s)
end

-- action = "give"|"save"|"snap"|"delete" -> "kit give medic (6 items) >inv to Bob"
function M.details.kit(action, name, count, opts)
    opts = opts or {}
    local s = string.format("kit %s %s", tostring(action), tostring(name))
    if count then
        s = s .. string.format(" (%d items)", count)
    end
    if opts.dest then
        s = s .. " >" .. destText(opts.dest)
    end
    if opts.recipient then
        s = s .. " to " .. tostring(opts.recipient)
    end
    if opts.from then
        s = s .. " from " .. tostring(opts.from)
    end
    return M.cut(s)
end

-- Whether spawning a type needs level 4: an explosive (its `explosive` block or M.EXPLOSIVE_EXTRA) or a type with a
-- loot serverLimit above 0 (lootLimits = exports.data:lootLimits(), uname -> limit). Returns bool, "explosive" |
-- "serverLimit" | nil.
function M.restricted(def, lootLimits)
    if type(def) ~= "table" then
        return false
    end
    if def.explosive or M.EXPLOSIVE_EXTRA[def.uname] then
        return true, "explosive"
    end
    if (tonumber(type(lootLimits) == "table" and lootLimits[def.uname]) or 0) > 0 then
        return true, "serverLimit"
    end
    return false
end

return M
