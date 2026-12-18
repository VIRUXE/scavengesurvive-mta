-- Desktop help preview. Run the actual F1 handler with the client's default bindings.
local json = require("dkjson")
local dir = "resources/[scavengesurvive]/"
local code = arg[1] or "en"
local function read(name)
    local f = io.open(dir .. "data/lang/" .. name .. ".json", "rb")
    if not f then return {} end
    local data = json.decode(f:read("*a"))
    f:close()
    return data
end
local en, localised = read("en"), read(code)
local function lookup(data, key)
    for part in key:gmatch("[^.]+") do
        data = data and data[part]
    end
    return data
end
local function noop() end
lang = {
    code = function() return code end,
    text = function(key) return lookup(localised, key) or lookup(en, key) or key end,
    onChange = noop,
}
local result
webview = { create = function()
    return {
        isAvailable = function() return true end,
        open = function(_, data) result = data return true end,
    }
end }
exports = { lib = { getModule = function(_, name) return "return " .. name end } }
function fileOpen(path) return assert(io.open(dir .. "chat/" .. path, "rb")) end
function fileGetSize() return "*a" end
function fileRead(f) return f:read("*a") end
fileClose = io.close
local handlers = {}
function addEventHandler(name, _, handler) handlers[name] = handler end
getBoundKeys, getKeyBoundToCommand, isInputActive = noop, noop, noop
isMTAWindowActive, isMainMenuActive, isCursorShowing, isChatBoxInputActive = noop, noop, noop, noop
guiGetInputMode = function() return "allow_binds" end
guiSetInputMode, cancelEvent, triggerEvent = noop, noop, noop
dofile(dir .. "chat/client/help.lua")
handlers.onClientResourceStart()
handlers.onClientKey("F1", true)
print(json.encode(assert(result)))
