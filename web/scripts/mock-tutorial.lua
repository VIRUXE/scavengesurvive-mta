-- Run the game's guide builder against sample tutorial states for the desktop preview.
local json = require("dkjson")
local dir = "resources/[scavengesurvive]/"
local logic = dofile(dir .. "tutorial/shared/logic/tutorial.lua")
local guide = dofile(dir .. "tutorial/shared/logic/guide.lua")

local function readLocale(code)
    local file = io.open(dir .. "data/lang/" .. code .. ".json", "rb")
    if not file then return nil end
    local contents = file:read("*a")
    file:close()
    local locale, _, err = json.decode(contents)
    return assert(locale, err)
end

local code = arg[1] or "en"
local en = assert(readLocale("en"))
local locale = code:match("^[a-z][a-z][a-z]?[a-z]?$") and readLocale(code) or nil
if not locale then
    code, locale = "en", en
end

local function lookup(localeData, key)
    local node = localeData
    for part in key:gmatch("[^.]+") do
        if type(node) ~= "table" then return nil end
        node = node[part]
    end
    return type(node) == "string" and node or nil
end

local lang = {
    code = function() return code end,
    text = function(key) return lookup(locale, key) or lookup(en, key) or key end,
    itemName = function(uname)
        local key = "item." .. uname .. ".name"
        return lookup(locale, key) or lookup(en, key) or uname
    end,
}

function lang.format(key, ...)
    local template = lang.text(key)
    local ok, result = pcall(string.format, template, ...)
    if ok then return result end

    local fallback = lookup(en, key) or key
    ok, result = pcall(string.format, fallback, ...)
    return ok and result or template
end

local keys = { TAB = "TAB", F = "F", E = "E", N = "N", Y = "Y", W = "W", ENTER_EXIT = "F", T = "T", R = "R", G = "G" }
local tips = {}
for _, tip in ipairs({ "handAmmo", "bars", "keyPrompts", "chat", "radio", "help" }) do
    tips[#tips + 1] = guide.bind(logic.clean(lang.text("tutorial.hint." .. tip)), keys)
end

local scenarios = {}
local function add(stage, hint, subject, progress)
    local view = guide.build(lang, hint, subject, keys)
    view.stage, view.hint, view.progress, view.tips = stage, hint, progress, tips
    view.tipNext = lang.text("tutorial.step.next")
    if type(subject) == "string" then
        view.tool, view.toolName = subject, lang.itemName(subject)
    end
    scenarios[#scenarios + 1] = view
end

add(0, "LOADING")
add(1, "APPROACH")
add(1, "BONNET_OPEN")
add(2, "PICK_UP", "Spanner", 0)
add(2, "ENGINE_FIX", "Spanner", 15)
add(2, "PUT_DOWN", "Screwdriver", 40)
add(2, "PICK_UP", "Screwdriver", 40)
add(2, "ENGINE_FIX", "Screwdriver", 75)
add(3, "PUT_DOWN", "Wrench", 0)
add(3, "PICK_UP", "Wrench", 0)
add(3, "TYRES_REMOVE", "Wrench", 0)
add(3, "NUTS", 6, 0)
add(3, "SPARE_DROP", "Wrench", 0)
add(3, "SPARE_PICK", "WheelLighttruck", 0)
add(3, "TYRES_PLACE", "WheelLighttruck", 0)
add(3, "PICK_UP", "Wrench", 0)
add(3, "TYRES_FIT", "Wrench", 0)
add(3, "NUTS", 6, 0)
add(3, "TYRES_REMOVE", "Wrench", 1)
add(3, "NUTS", 6, 1)
add(3, "SPARE_DROP", "Wrench", 1)
add(3, "SPARE_PICK", "WheelLighttruck", 1)
add(3, "TYRES_PLACE", "WheelLighttruck", 1)
add(3, "PICK_UP", "Wrench", 1)
add(3, "TYRES_FIT", "Wrench", 1)
add(3, "NUTS", 6, 1)
add(4, "PUT_DOWN", "GasCan")
add(4, "PICK_UP", "GasCan")
add(4, "FUEL_POUR", "GasCan")
add(5, "PUT_DOWN", "Screwdriver")
add(5, "PICK_UP", "Screwdriver")
add(5, "START_ENTER")
add(5, "START_INTACT")
add(5, "START_TWIST_MENU")
add(6, "DRIVE")
add(7, "DONE")

add(1, "BONNET_EMPTY")
add(2, "EXIT_REPAIR", nil, 25)
add(2, "STORED", "Screwdriver", 55)
add(3, "TYRES_ENGINE_OFF", nil, 0)
add(5, "START_EMPTY")
add(5, "START_EXIT_TOOL", "Screwdriver")
add(5, "START_EXIT_SEAT")
add(5, "START_FORCED", "Screwdriver")
add(5, "START_TWIST")

print(json.encode(scenarios))
