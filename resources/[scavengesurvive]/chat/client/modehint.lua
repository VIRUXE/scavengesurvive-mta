-- luacheck: read_globals getChatboxLayout isChatVisible
-- The chat mode (local, global, radio, admin) shown under the chat input, so a player knows where a line goes
-- before typing it: it stays up while the input is open and flashes for a few seconds whenever the mode changes
-- (the server sends chatModeChanged on every change and on spawn). MTA has no "chat input opened" event, so the
-- render handler watches isChatBoxInputActive.
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, chunkName))()
end
local chatLogic = loadFile("shared/logic/chat.lua", "=chat/chat.lua")

local CHANGE_MS, FADE_MS = 2500, 400
local FONT = "default-bold"

-- lang:begin
local NAMES = {
    [0] = "Local chat",
    [1] = "Global chat",
    [3] = "Admin chat",
}
-- lang:end

local mode = nil -- the server's chat mode, nil until it has said
local changedAt = nil -- tick of the last mode change
local inputWasOpen = false

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("chatModeQueried", localPlayer)
end)

addEventHandler("chatModeChanged", root, function(newMode)
    newMode = tonumber(newMode)
    if not chatLogic.isMode(newMode) then
        return
    end
    -- the spawn send repeats the mode: flash only when it is a different one
    if newMode ~= mode and mode ~= nil then
        changedAt = getTickCount()
    end
    mode = newMode
end)

-- the frequency of the radio in use, nil without one (radio may be restarting: a failed call must not stop the draw)
local function radioFrequency()
    local res = getResourceFromName("radio")
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    local ok, st = pcall(function()
        return exports.radio:activeState()
    end)
    return ok and type(st) == "table" and st.freq or nil
end

local function label()
    if mode == chatLogic.MODE.RADIO then
        local freq = radioFrequency()
        if freq then
            return lang.format("Radio chat %.2f", freq)
        end
        return lang.text("Radio chat")
    end
    return lang.text(NAMES[mode])
end

-- MTA's chat box (CChat), top-left layouts only: the input line sits right under the chat lines
local function inputOrigin(sw, sh)
    local ok, x, y = pcall(function()
        local l = getChatboxLayout()
        if (tonumber(l.chat_position_horizontal) or 0) ~= 0 or (tonumber(l.chat_position_vertical) or 0) ~= 0 then
            error("chat box not top-left")
        end
        local sy = 1
        if type(l.chat_scale) == "table" then
            sy = tonumber(l.chat_scale[2]) or 1
        end
        local lines = tonumber(l.chat_lines) or 10
        return math.floor((tonumber(l.chat_position_offset_x) or 0.0125) * sw),
            math.floor((tonumber(l.chat_position_offset_y) or 0.015) * sh) + dxGetFontHeight(sy, FONT) * (lines + 0.5)
    end)
    if ok then
        return x, y
    end
    return math.floor(0.0125 * sw), math.floor(0.015 * sh) + 15 * 10.5
end

addEventHandler("onClientRender", root, function()
    local open = isChatBoxInputActive()
    if open and not inputWasOpen then
        changedAt = getTickCount() -- restarts the flash; the label itself stays while the input is open
    end
    inputWasOpen = open
    if mode == nil or not isChatVisible() or isMainMenuActive() then
        return
    end
    local alpha = 0
    if open then
        alpha = 255
    elseif changedAt then
        local left = changedAt + CHANGE_MS - getTickCount()
        if left > 0 then
            alpha = 255 * math.min(1, left / FADE_MS)
        end
    end
    if alpha <= 0 then
        return
    end
    local sw, sh = guiGetScreenSize()
    local x, y = inputOrigin(sw, sh)
    y = y + dxGetFontHeight(1, FONT) + 2
    local rgb = chatLogic.COLOURS[mode]
    local text = label()
    -- a flash pulses for the first moments after a change or after the input opens
    local pulse = 1
    if changedAt and getTickCount() - changedAt < 600 then
        pulse = 0.65 + 0.35 * math.abs(math.sin((getTickCount() - changedAt) / 600 * math.pi * 2))
    end
    local a = alpha * pulse
    dxDrawText(text, x + 1, y + 1, x + 1, y + 1, tocolor(0, 0, 0, a), 1, FONT)
    dxDrawText(text, x, y, x, y, tocolor(rgb[1], rgb[2], rgb[3], a), 1, FONT)
end)
