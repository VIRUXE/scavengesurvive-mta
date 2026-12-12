-- The login, register, email and welcome dialogs, drawn by ui's SA-MP style password, input and message boxes. The
-- server sends the title and body already in the player's language (authPromptShown); every answer goes back as
-- loginRequested / registrationRequested with the typed password, authEmailSubmitted / authEmailCodeSubmitted
-- with the typed address or code, authEmailSkipped for Skip, or authPromptDismissed for Leave.
local prompt
do
    local f = fileOpen("shared/logic/prompt.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    prompt = assert(loadstring(src, "=auth/prompt.lua"))()
end

local L = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")().text
local welcomeLeft = 0

local SUBMIT_EVENTS = {
    login = "loginRequested",
    register = "registrationRequested",
    email = "authEmailSubmitted",
    code = "authEmailCodeSubmitted",
}

addEventHandler("authPromptShown", root, function(mode, title, body, style, cancelLabel)
    local id = "auth:" .. tostring(mode)
    local kind = style == "input" and "input" or "password"
    exports.ui:dialogOpen(id, kind, title, body, L(prompt.BUTTONS[1]), cancelLabel or L(prompt.BUTTONS[2]))
end)

local function showWelcome()
    local label = prompt.welcomeButton(welcomeLeft, L)
    local body = prompt.welcomeBody(L)
    exports.ui:dialogOpen("auth:welcome", "msgbox", L(prompt.WELCOME_TITLE), body, label, "")
end

addEventHandler("authWelcomeShown", root, function(countdown)
    welcomeLeft = tonumber(countdown) or prompt.WELCOME_COUNTDOWN
    showWelcome()
    if welcomeLeft <= 0 then
        return
    end
    setTimer(function()
        welcomeLeft = welcomeLeft - 1
        exports.ui:dialogSetButtons("auth:welcome", prompt.welcomeButton(welcomeLeft, L), "")
    end, 1000, prompt.WELCOME_COUNTDOWN)
end)

addEventHandler("uiDialogResponded", root, function(id, accepted, text)
    local mode = tostring(id):match("^auth:(%a+)$")
    if SUBMIT_EVENTS[mode] then
        if accepted then
            triggerServerEvent(SUBMIT_EVENTS[mode], localPlayer, text)
        elseif mode == "email" or mode == "code" then
            triggerServerEvent("authEmailSkipped", localPlayer)
        else
            triggerServerEvent("authPromptDismissed", localPlayer)
        end
    elseif mode == "welcome" and welcomeLeft > 0 then
        showWelcome() -- upstream: the box cannot be left before the countdown ends
    end
end)
