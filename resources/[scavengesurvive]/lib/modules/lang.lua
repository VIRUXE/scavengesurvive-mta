-- Texts in a player's language: local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
-- Every text a player sees has one dotted key ("items.inventory.drop", "chat.mode.near"), and each language's texts
-- live in data/lang/<code>.json, nested by the key's parts; data's t() looks a key up in the language, then in English
-- (en.json), and returns the key itself when neither has it, so a wrong key shows on screen. Names from the data have
-- keys derived from their ids: item.<uname>.name (a vehicle part's is a "%s ..." template filled with its vehicle),
-- item.<uname>.kind (an ammo type's kind), item.<uname>.tip (its tooltip), calibre.<id>, liquid.<Id>, seed.<name>.
-- On a client every call is for the local player, whose language auth keeps in the "auth.lang" element data; on the
-- server pass the player. A caller that holds a language code rather than a player uses exports.data:t(code, key, ...)
-- (exports.data:t("en", key) for English without a player). tools/lang_qa.py checks that every key the code passes
-- here (and every key between "-- lang:begin" and "-- lang:end" lines) is in en.json, and what each language lacks.
-- Lookups are cached per language, so a language change needs no invalidation: only callers that keep a built label
-- have to rebuild it (lang.onChange, client only).
local LANG_KEY = "auth.lang"
local IS_CLIENT = localPlayer ~= nil
local texts = {} -- code -> key -> text (the template, unformatted)
local types = {} -- code -> uname -> localised copy of the item type, false for an unknown uname
local known = {} -- key -> whether en.json has it

local function cacheFor(cache, lc)
    local c = cache[lc]
    if not c then
        c = {}
        cache[lc] = c
    end
    return c
end

local function lookup(lc, key)
    if type(key) ~= "string" then
        return key
    end
    local c = cacheFor(texts, lc)
    local s = c[key]
    if s == nil then
        s = exports.data:t(lc, key) or key
        c[key] = s
    end
    return s
end

-- string.format of the key's text in the language; the English template when the translation does not take the
-- arguments, the unformatted text when neither does
local function formatIn(lc, key, ...)
    local s = lookup(lc, key)
    local ok, out = pcall(string.format, s, ...)
    if ok then
        return out
    end
    local en = lookup("en", key)
    if en ~= s then
        ok, out = pcall(string.format, en, ...)
        if ok then
            return out
        end
    end
    return s
end

-- true when en.json has the key
local function has(key)
    if type(key) ~= "string" then
        return false
    end
    local k = known[key]
    if k == nil then
        k = exports.data:has(key) == true
        known[key] = k
    end
    return k
end

-- the language code of the local player (client) or of the given player (server); "en" until one is known
local function codeOf(player)
    if IS_CLIENT then
        return getElementData(localPlayer, LANG_KEY) or "en"
    end
    return isElement(player) and exports.auth:getLanguage(player) or "en"
end

-- client: a key's text in the local player's language
local function text(key)
    return lookup(codeOf(), key)
end

-- server: a key's text in a player's language
local function textFor(player, key)
    return lookup(codeOf(player), key)
end

-- client: string.format(text, ...) with the key's text in the local player's language
local function format(key, ...)
    return formatIn(codeOf(), key, ...)
end

-- server: string.format(text, ...) with the key's text in a player's language
local function formatFor(player, key, ...)
    return formatIn(codeOf(player), key, ...)
end

-- exports.data:itemType(uname) as a copy whose name (and an ammo type's kind name) are in the player's language, so
-- every label built from it reads translated; nil for an unknown uname. A name or kind en.json lacks stays the data's.
local function itemType(uname, player)
    local lc = codeOf(player)
    local c = cacheFor(types, lc)
    local t = c[uname]
    if t == nil then
        local def = exports.data:itemType(uname)
        t = false
        if type(def) == "table" then
            t = {}
            for k, v in pairs(def) do
                t[k] = v
            end
            local nameKey = "item." .. tostring(uname) .. ".name"
            if has(nameKey) then
                if def.partVehicle then -- a vehicle salvage part: "%s Hood (Good)" with the vehicle's name, which stays
                    t.name = formatIn(lc, nameKey, def.partVehicle)
                else
                    t.name = lookup(lc, nameKey)
                end
            end
            local kindKey = "item." .. tostring(uname) .. ".kind"
            if type(def.categoryData) == "table" and def.categoryData.name and has(kindKey) then
                local cd = {}
                for k, v in pairs(def.categoryData) do
                    cd[k] = v
                end
                cd.name = lookup(lc, kindKey)
                t.categoryData = cd
            end
        end
        c[uname] = t
    end
    return t or nil
end

-- an item type's name in the player's language, the uname itself for an unknown type
local function itemName(uname, player)
    local t = itemType(uname, player)
    return t and t.name or tostring(uname)
end

-- an item type's tooltip (item.<uname>.tip) in the player's language, nil when it has none
local function itemTip(uname, player)
    local key = "item." .. tostring(uname) .. ".tip"
    if not has(key) then
        return nil
    end
    return lookup(codeOf(player), key)
end

-- a calibre's name (calibre.<id>) in the player's language; the data's name, else the id, when en.json lacks it
local function calibreName(calibre, player)
    local key = "calibre." .. tostring(calibre)
    if has(key) then
        return lookup(codeOf(player), key)
    end
    return exports.data:calibreName(calibre) or calibre
end

-- client: fn(code) after the local player's language changed (/lang)
local function onChange(fn)
    addEventHandler("onClientElementDataChange", localPlayer, function(key, _, value)
        if key == LANG_KEY then
            fn(value or "en")
        end
    end, false)
end

return {
    has = has,
    code = codeOf,
    text = text,
    textFor = textFor,
    format = format,
    formatFor = formatFor,
    itemType = itemType,
    itemName = itemName,
    itemTip = itemTip,
    calibreName = calibreName,
    onChange = onChange,
}
