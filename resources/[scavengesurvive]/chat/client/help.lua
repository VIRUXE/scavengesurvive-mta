-- F1 and /help share a full-screen field guide. The chat itself has a separate passive browser.
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, chunkName))()
end
local help = loadFile("shared/logic/help.lua", "=chat/help.lua")
local commands = loadFile("shared/logic/commands.lua", "=chat/commands.lua").COMMANDS
local tips = loadFile("shared/logic/tips.lua", "=chat/tips.lua").TIPS
-- luacheck: read globals getBoundKeys
local FIXED_KEYS = { radio = "r", ranking = ".", help = "F1", channel = "tab", wheel = "mouse wheel", click = "mouse1" }
local CONTROLS = {
    crouch = "c",
    sprint = "space",
    walk = "lalt",
    aim_weapon = "mouse2",
    look_behind = "mouse3",
    vehicle_look_behind = "mouse3",
    horn = "h",
    handbrake = "space",
    sub_mission = "2",
    vehicle_secondary_fire = "lctrl",
    enter_exit = "f",
}
local DEFAULT_KEYS = {
    interact = "f",
    dropitem = "n",
    putaway = "y",
    inventory = "tab",
    reloadweapon = "r",
    chat = "t",
    enginebay = "e",
    glovebox = "g",
    goggles = "j",
    voiceptt = "z",
}

local function keyOf(command)
    if FIXED_KEYS[command] then
        return FIXED_KEYS[command]
    end
    local default = CONTROLS[command]
    if default then
        local keys = getBoundKeys(command) or {}
        return keys[default] and default or next(keys) or default
    end
    if command == "chat" then
        local keys = getBoundKeys("chatbox") or {}
        keys.y = nil -- MTA team chat, used here for putaway
        return keys.t and "t" or next(keys) or DEFAULT_KEYS.chat
    end
    local bound = getKeyBoundToCommand(command)
    return bound or DEFAULT_KEYS[command]
end

local function text(key)
    return help.fill(lang.text(key), keyOf)
end

local web, inputMode

local function released()
    if inputMode then
        guiSetInputMode(inputMode)
        inputMode = nil
        triggerEvent("chatInputChanged", root, false)
    end
end

local function close()
    if web and web.close("help") then
        released()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
    web = webview.create({ page = "help/index.html", onClosed = released })
end)

local function view()
    return help.view(lang.code(), commands, keyOf, lang.text)
end

local function open()
    if inputMode or isInputActive() then
        return
    end
    if not web or not web.isAvailable() or not web.open("help", view()) then
        outputChatBox(text("chat.help.startPickup") .. "  " .. text("chat.help.aliveInventory"))
        outputChatBox("https://wiki.scavengesurvive-reborn.com/")
        return
    end
    inputMode = guiGetInputMode()
    guiSetInputMode("no_binds")
    -- Raw key handlers in other resources must also leave the search field alone.
    triggerEvent("chatInputChanged", root, true)
end

lang.onChange(function()
    if inputMode then
        web.update("help", view())
    end
end)

local function toggle()
    if inputMode then
        close()
    else
        open()
    end
end

-- The MTA core intercepts /help in native chat. Web chat and server requests send helpOpened.
addEventHandler("onClientCoreCommand", root, function(command)
    if command == "help" then
        toggle()
    end
end)

addEventHandler("onClientKey", root, function(key, press)
    if key ~= FIXED_KEYS.help or not press or isMTAWindowActive() or isMainMenuActive() then
        return
    end
    if not inputMode and (isCursorShowing() or isChatBoxInputActive()) then
        return
    end
    cancelEvent()
    toggle()
end)

addEventHandler("helpOpened", localPlayer, open)
addEventHandler("chatTipSent", localPlayer, function(index)
    local tip = tips[tonumber(index)]
    if tip then
        outputChatBox(" >  #33CCFF" .. text(tip), 255, 255, 0, true)
    end
end)
addEventHandler("onClientResourceStop", resourceRoot, close)
