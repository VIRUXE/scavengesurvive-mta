-- Client half of staff: the CEGUI dialogs the server opens (client/dialogs.lua), the staff panel
-- (client/panel.lua), the command reference (client/commands.lua) and the vehicle manager (client/vehicles.lua),
-- the spectate banner with arrow-key cycling, and name tags over players when the server turns them on. This
-- resource shows the cursor itself while one of its windows is open.
local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=staff/" .. path))()
end
local logic = loadFile("shared/logic/staff.lua")
local spectating = nil -- player element being watched
local nametags = false

-- luacheck: read globals setTime getTime
local NOON = 12
local holdNoon = false -- on duty: the clock stays at 12:00 on this screen

addEventHandler("dutyWeatherChanged", root, function(weather, onDuty, hour, minute)
    if not spectating and type(weather) == "number" then
        setWeather(weather)
    end
    holdNoon = onDuty == true
    if holdNoon then
        setTime(NOON, 0)
    elseif type(hour) == "number" and type(minute) == "number" then
        setTime(hour, minute) -- back to the world's clock at once, not at its next sync
    end
end)

-- The world re-broadcasts its clock every minute and the game minute ticks on: put noon back before the frame.
-- While spectating the clock is the watched player's, like the weather.
addEventHandler("onClientPreRender", root, function()
    if holdNoon and not spectating then
        local hour, minute = getTime()
        if hour ~= NOON or minute ~= 0 then
            setTime(NOON, 0)
        end
    end
end)

-- Windows open at once; the cursor and the no-binds-when-editing input mode follow the count.
local ctx = { logic = logic }
local openWindows, savedInputMode = 0, nil
function ctx.cursor(delta)
    openWindows = math.max(0, openWindows + delta)
    if openWindows == 1 and delta > 0 then
        savedInputMode = guiGetInputMode()
        guiSetInputMode("no_binds_when_editing")
        showCursor(true)
    elseif openWindows == 0 and delta < 0 then
        guiSetInputMode(savedInputMode or "allow_binds")
        showCursor(false)
    end
end
local dialogs = loadFile("client/dialogs.lua")(ctx)
local panel = loadFile("client/panel.lua")(ctx)
ctx.panel = panel
local commands = loadFile("client/commands.lua")(ctx)
local vehicles = loadFile("client/vehicles.lua")(ctx)
-- the Items window: client/items.lua is the shell (sets ctx.items) and the Types tab; the other two register tabs
local items = loadFile("client/items.lua")(ctx)
loadFile("client/items_inspect.lua")(ctx)
loadFile("client/items_more.lua")(ctx)
local bugs = loadFile("client/bugs.lua")(ctx)

addEventHandler("staffListOpened", root, function(key, title, rows, buttons, opts)
    dialogs.listOpen(key, title, rows, buttons, opts)
end)

addEventHandler("staffListDismissed", root, function()
    dialogs.listDismiss()
end)

addEventHandler("staffDialogOpened", root, function(key, style, title, body, left, right)
    dialogs.dialogOpen(key, style, title, body, left, right)
end)

-- Escape answers the open dialog or closes the list, then the bug window, the command reference, the vehicle
-- manager, the Items window, then the panel; swallowed so the main menu stays shut.
addEventHandler("onClientKey", root, function(button, press)
    if
        press
        and button == "escape"
        and (
            dialogs.escape()
            or bugs.escape()
            or commands.escape()
            or vehicles.escape()
            or items.escape()
            or panel.escape()
        )
    then
        cancelEvent()
    end
end)

-- Staff on duty neither shoot nor punch: items holds no GTA weapon for them, and on foot the keys bound to fire are
-- swallowed so the fists stay down too. weapons drops any hit from them server-side as well.
addEventHandler("onClientKey", root, function(button)
    if getElementData(localPlayer, "staff.duty") ~= true or getPedOccupiedVehicle(localPlayer) or isCursorShowing() then
        return
    end
    local keys = getBoundKeys("fire")
    if keys and keys[button] ~= nil then
        cancelEvent()
    end
end)

-- Spectate banner and arrow keys (upstream spectate.pwn: left/right switch target).
local function cycleSpectate(dir)
    return function()
        if spectating and not typing.active() then
            triggerServerEvent("spectateRequested", localPlayer, dir)
        end
    end
end
local mirrorKeys, mirrorInventory = "", ""

local watchedFocus

local function reportFocus(focused)
    triggerServerEvent("spectateFocusReported", localPlayer, focused)
end

addEventHandler("onClientMTAFocusChange", root, reportFocus)
addEventHandler("onClientResourceStart", resourceRoot, function()
    reportFocus(isMTAWindowFocused())
end)

addEventHandler("spectateFocusChanged", resourceRoot, function(target, focused)
    if target == spectating then
        watchedFocus = focused
    end
end)

function isSpectating()
    return isElement(spectating)
end

addEventHandler("spectateViewRequested", resourceRoot, function()
    local hud, ui = getResourceFromName("hud"), getResourceFromName("ui")
    local keys = hud and getResourceState(hud) == "running" and exports.hud:currentKeyActionText() or ""
    local inventory = ui and getResourceState(ui) == "running" and exports.ui:inventoryViewText() or ""
    triggerServerEvent(
        "spectateViewReported",
        localPlayer,
        keys:sub(1, 4096),
        inventory:sub(1, 8192),
        isMTAWindowFocused(),
        (getWeather())
    )
end)

addEventHandler("spectateViewChanged", resourceRoot, function(target, keys, inventory, weather)
    if target == spectating then
        mirrorKeys, mirrorInventory = keys, inventory
        if getWeather() ~= weather then
            setWeather(weather)
        end
    end
end)

-- The watched player's HUD values (server duty.lua spectateStats), handed to hud's strip; false clears them. Kept so
-- a restarted hud gets them again.
local mirrorStats = false

local function handStats()
    local hud = getResourceFromName("hud")
    if hud and getResourceState(hud) == "running" then
        pcall(function()
            exports.hud:setSpectateStats(mirrorStats and spectating or false, mirrorStats)
        end)
    end
end

addEventHandler("spectateStatsChanged", resourceRoot, function(target, stats)
    if target == spectating and type(stats) == "table" then
        mirrorStats = stats
        handStats()
    end
end)

addEventHandler("onClientResourceStart", root, function(res)
    if mirrorStats and getResourceName(res) == "hud" then
        handStats()
    end
end)

local cyclePrev, cycleNext = cycleSpectate("prev"), cycleSpectate("next")

addEventHandler("spectateChanged", root, function(target)
    mirrorKeys, mirrorInventory = "", ""
    if mirrorStats then
        mirrorStats = false
        handStats()
    end
    watchedFocus = nil
    local was = spectating ~= nil
    spectating = isElement(target) and target or nil
    if spectating and not was then
        bindKey("arrow_l", "down", cyclePrev)
        bindKey("arrow_r", "down", cycleNext)
    elseif not spectating and was then
        unbindKey("arrow_l", "down", cyclePrev)
        unbindKey("arrow_r", "down", cycleNext)
    end
end)

-- after a restart the server holds this player's duty and spectate state; ask for what the client shows of it
addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("staffStateRequested", localPlayer)
end)

addEventHandler("nametagsChanged", root, function(flag)
    nametags = flag == true
end)

local TAG_DISTANCE = 300
-- text with a one-pixel black shadow, centred on (x, y)
local function shadowText(text, x, y, colour, scale, font, alignY)
    dxDrawText(text, x + 1, y + 1, x + 1, y + 1, tocolor(0, 0, 0, 210), scale, font, "center", alignY or "center")
    dxDrawText(text, x, y, x, y, colour, scale, font, "center", alignY or "center")
end

local function drawNametags()
    local cx, cy, cz = getCameraMatrix()
    for _, p in ipairs(getElementsByType("player", root, true)) do
        if p ~= localPlayer and not isPedDead(p) then
            local x, y, z = getPedBonePosition(p, 8)
            local dist = getDistanceBetweenPoints3D(cx, cy, cz, x, y, z)
            if dist < TAG_DISTANCE then
                local sx, sy = getScreenFromWorldPosition(x, y, z + 0.35, 0.06)
                if sx then
                    local scale = math.max(0.8, 1.6 - dist / 120)
                    local text = string.format("%s  %dm", getPlayerName(p), dist)
                    shadowText(text, sx, sy, tocolor(255, 255, 0, 255), scale, "default-bold")
                end
            end
        end
    end
end

-- Duty ghosts: quit spots the server pushes to staff on duty (server/ghosts.lua). Each is a translucent frozen ped
-- plus a label; ages arrive relative to the moment the list was received so client clock skew does not matter.
local GHOST_DISTANCE = 150
local ghosts = {} -- { data..., ped, receivedAt }

local function clearGhosts()
    for _, g in ipairs(ghosts) do
        if isElement(g.ped) then
            destroyElement(g.ped)
        end
    end
    ghosts = {}
end

addEventHandler("staffGhostsChanged", root, function(list)
    clearGhosts()
    if type(list) ~= "table" then
        return
    end
    local now = getTickCount()
    for _, d in ipairs(list) do
        local ped = createPed(d.skin or 0, d.x, d.y, d.z, d.rz or 0)
        if ped then
            setElementInterior(ped, d.int or 0)
            setElementDimension(ped, d.dim or 0)
            setElementAlpha(ped, 120)
            setElementFrozen(ped, true)
            setElementCollisionsEnabled(ped, false)
            d.ped, d.receivedAt = ped, now
            ghosts[#ghosts + 1] = d
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, clearGhosts)

local function formatAge(seconds)
    if seconds < 60 then
        return seconds .. "s"
    end
    return math.floor(seconds / 60) .. "m"
end

local function drawGhosts()
    if #ghosts == 0 then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local interior, dimension = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local now = getTickCount()
    for _, g in ipairs(ghosts) do
        if (g.int or 0) == interior and (g.dim or 0) == dimension then
            local dist = getDistanceBetweenPoints3D(cx, cy, cz, g.x, g.y, g.z)
            if dist < GHOST_DISTANCE then
                local sx, sy = getScreenFromWorldPosition(g.x, g.y, g.z + 1.1, 0.06)
                if sx then
                    local age = (g.age or 0) + math.floor((now - g.receivedAt) / 1000)
                    local scale = math.max(0.8, 1.5 - dist / 100)
                    local text = string.format("%s  %s ago  %s  %dm", g.name, formatAge(age), g.reason or "Quit", dist)
                    shadowText(text, sx, sy, tocolor(140, 230, 255, 255), scale, "default-bold")
                end
            end
        end
    end
end

-- Duty ESP: every player's position as pushed by server/esp.lua. A marker and label on screen, an edge arrow when the
-- player is off screen. Streamed-in players use their live bone position, the rest the last snapshot.
local esp, espHinted = {}, false

addEventHandler("staffEspChanged", root, function(list)
    esp = type(list) == "table" and list or {}
    if #esp > 0 and not espHinted then
        espHinted = true
        outputChatBox(" >  Player and nearby vehicle ESP is active. /esp hides it.", 255, 255, 0)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    esp = {}
end)

local function espColour(e)
    if e.dead then
        return tocolor(150, 150, 150, 255)
    elseif e.duty then
        return tocolor(120, 255, 120, 255)
    elseif not e.authed then
        return tocolor(140, 230, 255, 255)
    end
    return tocolor(255, 255, 0, 255)
end

local function drawEsp()
    if #esp == 0 then
        return
    end
    local sw, sh = guiGetScreenSize()
    local cx, cy, cz = getCameraMatrix()
    local interior, dimension = getElementInterior(localPlayer), getElementDimension(localPlayer)
    for _, e in ipairs(esp) do
        local p = e.p
        if p ~= localPlayer and (e.int or 0) == interior and (e.dim or 0) == dimension then
            local x, y, z = e.x, e.y, e.z
            if isElement(p) and isElementStreamedIn(p) then
                x, y, z = getPedBonePosition(p, 8)
            end
            local dist = getDistanceBetweenPoints3D(cx, cy, cz, x, y, z)
            local colour = espColour(e)
            local sx, sy = getScreenFromWorldPosition(x, y, z + 0.35, 0.06)
            if sx and sx > 0 and sx < sw and sy > 0 and sy < sh then
                dxDrawRectangle(sx - 3, sy + 10, 6, 6, colour)
                if not (nametags and isElement(p) and isElementStreamedIn(p) and dist < TAG_DISTANCE) then
                    local text = string.format("%s  %dm%s", e.name, dist, e.veh and ("  [" .. e.veh .. "]") or "")
                    shadowText(text, sx, sy, colour, math.max(0.8, 1.4 - dist / 400), "default-bold")
                end
            else
                -- off screen: project onto the screen edge along the direction from the centre
                local ax, ay = getScreenFromWorldPosition(x, y, z, 10000, true)
                local dx, dy
                if ax then
                    dx, dy = ax - sw / 2, ay - sh / 2
                else
                    -- behind the camera: use the camera-relative direction
                    local _, _, _, lx, ly = getCameraMatrix()
                    local fx, fy = lx - cx, ly - cy
                    local rx, ry = fy, -fx -- screen right in the world plane
                    local wx, wy = x - cx, y - cy
                    dx = wx * rx + wy * ry
                    dy = -(wx * fx + wy * fy)
                    if dx == 0 and dy == 0 then
                        dy = 1
                    end
                end
                local m = 40
                local k =
                    math.min((sw / 2 - m) / math.max(math.abs(dx), 1e-6), (sh / 2 - m) / math.max(math.abs(dy), 1e-6))
                local ex, ey = sw / 2 + dx * k, sh / 2 + dy * k
                dxDrawRectangle(ex - 4, ey - 4, 8, 8, colour)
                shadowText(string.format("%s  %dm", e.name, dist), ex, ey + 12, colour, 0.9, "default-bold")
            end
        end
    end
end

-- Vehicle ESP: shown with the player ESP, only for streamed-in vehicles within
-- VEH_ESP_DISTANCE of the camera. Label: model, DB id, health, fuel, lock state (vehicles element data).
local VEH_ESP_DISTANCE = 120
local LOCK_LABELS = { [0] = "open", [1] = "locked (ext)", [2] = "locked" }

local function drawVehicleEsp()
    if #esp == 0 then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local interior, dimension = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local own = getPedOccupiedVehicle(localPlayer)
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        if v ~= own and getElementInterior(v) == interior and getElementDimension(v) == dimension then
            local x, y, z = getElementPosition(v)
            local dist = getDistanceBetweenPoints3D(cx, cy, cz, x, y, z)
            if dist < VEH_ESP_DISTANCE then
                local sx, sy = getScreenFromWorldPosition(x, y, z + 1.2, 0.06)
                if sx then
                    local id = getElementData(v, "vehicles.id")
                    local fuel = tonumber(getElementData(v, "vehicles.fuel"))
                    local lock = LOCK_LABELS[tonumber(getElementData(v, "vehicles.locked")) or -1]
                    local text = string.format(
                        "%s%s  %d hp%s%s  %dm",
                        getVehicleName(v),
                        id and ("  #" .. id) or "",
                        math.floor(getElementHealth(v)),
                        fuel and string.format("  %.1f L", fuel) or "",
                        lock and ("  " .. lock) or "",
                        dist
                    )
                    local colour = isVehicleBlown(v) and tocolor(150, 150, 150, 255)
                        or (id and tocolor(255, 170, 60, 255) or tocolor(200, 200, 200, 255))
                    shadowText(text, sx, sy, colour, math.max(0.8, 1.2 - dist / 300), "default-bold")
                end
            end
        end
    end
end

local function drawSpectate()
    if not isElement(spectating) then
        return
    end
    local sw, sh = guiGetScreenSize()
    local hp = math.floor(getElementHealth(spectating))
    local how = getPedOccupiedVehicle(spectating) and "in vehicle" or "on foot"
    local text = string.format("Spectating %s   hp %d   %s", getPlayerName(spectating), hp, how)
    if watchedFocus ~= nil then
        text = text .. (watchedFocus and "   In game" or "   Tabbed out")
    end
    shadowText(text, sw / 2, sh * 0.08, tocolor(255, 255, 0, 255), 1.6, "default-bold", "top")
    local scale = math.max(0.8, sh / 800)
    if mirrorKeys ~= "" then
        local x, y = sw * 0.97, sh * 0.25
        dxDrawText(mirrorKeys, 1, y + 1, x + 1, sh, tocolor(0, 0, 0), scale, "default-bold", "right")
        dxDrawText(mirrorKeys, 0, y, x, sh, tocolor(255, 255, 255), scale, "default-bold", "right")
    end
    if mirrorInventory ~= "" then
        local _, breaks = mirrorInventory:gsub("\n", "")
        local w = sw * 0.44
        local h = math.min(sh * 0.66, (breaks + 1) * dxGetFontHeight(scale, "default-bold") + 24)
        local x, y = (sw - w) / 2, (sh - h) / 2
        dxDrawRectangle(x, y, w, h, tocolor(0, 0, 0, 220))
        dxDrawText(
            mirrorInventory,
            x + 12,
            y + 10,
            x + w - 12,
            y + h,
            tocolor(255, 255, 255),
            scale,
            "default-bold",
            "left",
            "top",
            true
        )
    end
    local hint = "<- / -> switch player     /free to stop"
    shadowText(hint, sw / 2, sh * 0.08 + 30, tocolor(220, 220, 220, 255), 1.1, "default", "top")
end

addEventHandler("onClientRender", root, function()
    if nametags then
        drawNametags()
    end
    drawGhosts()
    drawEsp()
    drawVehicleEsp()
    if spectating then
        drawSpectate()
    end
end)

-- /kick, /ban, /mute, /unmute and /restart (logic.CHAT_BRIDGED) are MTA console commands too; typed in chat
-- they would reach the server's hardcoded handler and the Default ACL's denial instead of the staff resource,
-- so the client forwards them with their arguments and the server cancels the hardcoded path.
for name in pairs(logic.CHAT_BRIDGED) do
    addCommandHandler(name, function(_, ...)
        triggerServerEvent("staffCommandIssued", localPlayer, name, table.concat({ ... }, " "))
    end)
end
