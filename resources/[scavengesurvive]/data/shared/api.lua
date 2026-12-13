-- Static gamemode data: item types, loot tables and vehicle types from data/generated, and the translations from
-- data/lang/<code>.json. Everything lives in this local table; the exports at the bottom are the only globals, and the
-- file returns the table.
local Data = {}

local function readSource(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return src
end

local function loadGenerated(name)
    local path = "generated/" .. name .. ".lua"
    if not fileExists(path) then
        return nil
    end
    return assert(loadstring(readSource(path), "=data/" .. path))()
end

local function loadModelMap()
    return assert(loadstring(readSource("model_map.lua"), "=data/model_map.lua"))()
end

local LANGUAGES = assert(loadstring(readSource("shared/lang.lua"), "=data/shared/lang.lua"))()
local modelMap = loadModelMap()
local items = assert(loadGenerated("item_types"), "data: generated/item_types.lua missing")
local loot = assert(loadGenerated("loot_tables"), "data: generated/loot_tables.lua missing")
local vehicles = assert(loadGenerated("vehicle_types"), "data: generated/vehicle_types.lua missing")

-- Translations: every text has one dotted key ("items.inventory.drop", "item.M9Pistol.name"); lang/<code>.json holds
-- them nested by the key's parts and is flattened here into key -> text. A language is read the first time it is
-- asked for (a client mostly needs English and its own); an unknown code gets an empty table, so English answers.
local KNOWN_LANGUAGE = {}
for _, code in ipairs(LANGUAGES) do
    KNOWN_LANGUAGE[code] = true
end

local function flatten(node, prefix, out)
    for k, v in pairs(node) do
        local key = prefix .. tostring(k)
        if type(v) == "table" then
            flatten(v, key .. ".", out)
        elseif type(v) == "string" then
            out[key] = v
        end
    end
    return out
end

local texts = {} -- code -> key -> text
local function textsOf(code)
    local t = texts[code]
    if t then
        return t
    end
    t = {}
    local path = "lang/" .. tostring(code) .. ".json"
    if KNOWN_LANGUAGE[code] and fileExists(path) then
        local tree = fromJSON(readSource(path))
        if type(tree) == "table" then
            flatten(tree, "", t)
        else
            outputDebugString("data: " .. path .. " is not valid JSON", 1)
        end
    end
    texts[code] = t
    return t
end
textsOf("en")

for _, def in pairs(items.byUname) do
    def.mtaModel, def.sampOnly = modelMap.resolve(def.model)
end

local ammoByCalibre = {}
for _, uname in ipairs(items.order) do
    local def = items.byUname[uname]
    if def and def.category == "ammo" and def.categoryData and def.categoryData.calibre then
        local cal = def.categoryData.calibre
        ammoByCalibre[cal] = ammoByCalibre[cal] or {}
        ammoByCalibre[cal][#ammoByCalibre[cal] + 1] = uname
    end
end

function Data.itemType(uname)
    return items.byUname[uname]
end

function Data.itemTypes()
    return items.order
end

function Data.lootTable(name)
    return loot[name]
end

function Data.calibreBleed(name)
    return items.calibres[name]
end

function Data.calibreName(name)
    return items.calibreNames[name]
end

function Data.ammoTypesForCalibre(name)
    return ammoByCalibre[name] or {}
end

-- vehicle types by uname (Bobcat, Police1, BfInject, ...); display names repeat, so unameByName resolves them
function Data.vehicleType(uname)
    return vehicles.byUname[uname] or vehicles.byUname[vehicles.unameByName[string.lower(tostring(uname))] or false]
end

function Data.vehicleTypes()
    return vehicles.order
end

-- the vehicle type for a model id (first type listed wins when several share one), nil when unknown
local byModel
function Data.vehicleTypeByModel(model)
    if not byModel then
        byModel = {}
        for _, uname in ipairs(vehicles.order) do
            local vt = vehicles.byUname[uname]
            if vt and vt.model and not byModel[vt.model] then
                byModel[vt.model] = vt
            end
        end
    end
    return byModel[tonumber(model) or false]
end

function Data.languages()
    return LANGUAGES
end

-- Each language under its own name (the language window, the join line); the code itself for an unknown one.
local LANGUAGE_NAMES = {
    en = "English",
    es = "Español",
    fr = "Français",
    pt = "Português (Portugal)",
    ptbr = "Português (Brasil)",
    ru = "Русский",
    ro = "Română",
    id = "Bahasa Indonesia",
    bhs = "Bosanski / Hrvatski / Srpski",
    cs = "Čeština",
    lv = "Latviešu",
    ary = "Darija (Maghribiya)",
    sr = "Srpski",
}

function Data.languageName(code)
    return LANGUAGE_NAMES[code] or tostring(code)
end

-- A text in a language by its key: the language's own, else English, else the key itself (so a wrong key shows on
-- screen). With arguments it is string.format'ed; when the translation does not take them, the English template is
-- used, and when that fails too the text comes back unformatted.
function Data.t(code, key, ...)
    if type(key) ~= "string" then
        return key
    end
    local en = textsOf("en")
    local s = textsOf(code)[key] or en[key] or key
    if select("#", ...) == 0 then
        return s
    end
    local ok, out = pcall(string.format, s, ...)
    if ok then
        return out
    end
    if en[key] and en[key] ~= s then
        ok, out = pcall(string.format, en[key], ...)
        if ok then
            return out
        end
    end
    return s
end

-- true when English (lang/en.json) has the key
function Data.has(key)
    return textsOf("en")[key] ~= nil
end

-- An item type's name in a language (item.<uname>.name; a vehicle salvage part's is a template filled with the
-- vehicle's name); the type's English data name when the key is missing, the uname itself for an unknown type.
function Data.itemName(code, uname)
    local def = items.byUname[uname]
    if not def then
        return tostring(uname)
    end
    local key = "item." .. uname .. ".name"
    if not Data.has(key) then
        return def.name or tostring(uname)
    end
    if def.partVehicle then
        return Data.t(code, key, def.partVehicle)
    end
    return Data.t(code, key)
end

-- Export wrappers: other resources call exports.data:itemType(uname) etc. (exports must be global functions).
function itemType(uname)
    return Data.itemType(uname)
end

function itemTypes()
    return Data.itemTypes()
end

function lootTable(name)
    return Data.lootTable(name)
end

-- uname -> the most of that type the server holds at once (an entry's serverLimit above 0, the smallest if tables
-- differ); the loot resource stops rolling a type that has reached it
function lootLimits()
    local out = {}
    for _, tbl in pairs(loot) do
        for _, e in ipairs(type(tbl) == "table" and tbl.entries or {}) do
            local limit = tonumber(e.serverLimit) or 0
            if limit > 0 then
                out[e.uname] = math.min(out[e.uname] or limit, limit)
            end
        end
    end
    return out
end

function calibreBleed(name)
    return Data.calibreBleed(name)
end

function calibreName(name)
    return Data.calibreName(name)
end

function ammoTypesForCalibre(name)
    return Data.ammoTypesForCalibre(name)
end

function vehicleType(uname)
    return Data.vehicleType(uname)
end

function vehicleTypes()
    return Data.vehicleTypes()
end

function vehicleTypeByModel(model)
    return Data.vehicleTypeByModel(model)
end

function t(code, key, ...)
    return Data.t(code, key, ...)
end

function has(key)
    return Data.has(key)
end

function itemName(code, uname)
    return Data.itemName(code, uname)
end

function languages()
    return Data.languages()
end

function languageName(code)
    return Data.languageName(code)
end

return Data
