-- Whether the player is typing in chat, for the key handlers that must ignore keys meanwhile. MTA's own chat box
-- answers isChatBoxInputActive(); the web chat (owned by the chat resource) is not MTA's, so it announces its input
-- with the client-local event chatInputChanged (true when the input opens, false when it closes), triggered on root.
-- Client-side. local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()
-- typing.active() is true for either chat, typing.web() only for the web one.
local webOpen = false

addEvent("chatInputChanged", false)
addEventHandler("chatInputChanged", root, function(open)
    webOpen = open == true
end)

local function web()
    return webOpen
end

local function active()
    return webOpen or isChatBoxInputActive()
end

return { active = active, web = web }
