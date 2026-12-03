-- Ghosts of lost keyed vehicles (server/ghosts.lua). Each ghost is a client-side copy of the vehicle where it was lost:
-- see-through, frozen, without collisions, and with a label. A key holder sees their own ghosts for one session; staff
-- on duty see all of them with who was about. The copies are local elements, so other scripts can tell them from real
-- vehicles with isElementLocal; entering one is refused here.
-- luacheck: read_globals createVehicle setVehicleDamageProof setVehicleOverrideLights getVehicleNameFromModel
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()

local ALPHA = 110
local RANGE, STAFF_RANGE = 80, 250 -- metres from the camera a label shows at
local ghosts = {} -- { data..., el, receivedAt, lz }
local byElement = {}

local function clear()
    for _, g in ipairs(ghosts) do
        if isElement(g.el) then
            destroyElement(g.el)
        end
    end
    ghosts, byElement = {}, {}
end

local function build(d)
    local z = d.z
    if d.reason == "sunk" then
        -- the wreck lies on the bottom: its ghost floats on the water above it
        local w = getWaterLevel(d.x, d.y, d.z, true)
        if w and w > z then
            z = w + 0.4
        end
    end
    local el = createVehicle(d.model or 411, d.x, d.y, z, d.rx or 0, d.ry or 0, d.rz or 0)
    if not el then
        return nil
    end
    setElementInterior(el, d.int or 0)
    setElementDimension(el, d.dim or 0)
    setElementAlpha(el, ALPHA)
    setElementFrozen(el, true)
    setElementCollisionsEnabled(el, false)
    setVehicleDamageProof(el, true)
    setVehicleEngineState(el, false)
    setVehicleOverrideLights(el, 1)
    setVehicleLocked(el, true)
    local c = d.colors
    if type(c) == "table" and #c >= 12 then
        setVehicleColor(el, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12])
    end
    return el, z
end

addEventHandler("vehicleGhostsChanged", localPlayer, function(list)
    clear()
    if type(list) ~= "table" then
        return
    end
    local now = getTickCount()
    for _, d in ipairs(list) do
        local el, z = build(d)
        if el then
            d.el, d.lz, d.receivedAt = el, z, now
            ghosts[#ghosts + 1] = d
            byElement[el] = true
        end
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function()
    if byElement[source] then
        cancelEvent()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, clear)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("vehicleGhostsRequested", localPlayer)
end)

local function ago(seconds)
    if seconds < 3600 then
        return lang.format("%d min", math.max(1, math.floor(seconds / 60)))
    elseif seconds < 86400 then
        return lang.format("%d h", math.floor(seconds / 3600))
    end
    return lang.format("%d d", math.floor(seconds / 86400))
end

local function vehicleName(g)
    local vt = g.uname and exports.data:vehicleType(g.uname)
    if vt and vt.name then
        return lang.text(vt.name)
    end
    return getVehicleNameFromModel(g.model or 0) or "?"
end

local function outlined(text, x, y, colour, scale)
    dxDrawText(text, x + 1, y + 1, x + 1, y + 1, tocolor(0, 0, 0, 220), scale, "default-bold", "center", "top")
    dxDrawText(text, x, y, x, y, colour, scale, "default-bold", "center", "top")
end

local function list(t)
    if type(t) ~= "table" or #t == 0 then
        return "-"
    end
    return table.concat(t, ", ")
end

addEventHandler("onClientRender", root, function()
    if #ghosts == 0 then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local interior, dimension = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local now = getTickCount()
    for _, g in ipairs(ghosts) do
        if (g.int or 0) == interior and (g.dim or 0) == dimension then
            local dist = getDistanceBetweenPoints3D(cx, cy, cz, g.x, g.y, g.lz)
            if dist < (g.staff and STAFF_RANGE or RANGE) then
                local sx, sy = getScreenFromWorldPosition(g.x, g.y, g.lz + 1.6, 0.06)
                if sx then
                    local age = (g.age or 0) + math.floor((now - g.receivedAt) / 1000)
                    local scale = math.max(0.8, 1.4 - dist / 120)
                    local how = g.reason == "sunk" and lang.format("Sunk %s ago", ago(age))
                        or lang.format("Destroyed in an explosion %s ago", ago(age))
                    local h = dxGetFontHeight(scale, "default-bold")
                    outlined(vehicleName(g), sx, sy, tocolor(200, 220, 255, 255), scale)
                    outlined(how, sx, sy + h, tocolor(200, 200, 200, 255), scale * 0.9)
                    if g.staff then
                        local s = scale * 0.85
                        local lines = {
                            string.format("#%d  %s  %s  %dm", g.vehicleId or 0, g.reason or "?", g.atText or "", dist),
                            "Last driver: " .. (g.driver or "-"),
                            "Key: " .. list(g.holders),
                            "Near: " .. list(g.nearby),
                        }
                        local y = sy + h * 2
                        for _, line in ipairs(lines) do
                            outlined(line, sx, y, tocolor(140, 230, 255, 255), s)
                            y = y + dxGetFontHeight(s, "default-bold")
                        end
                    end
                end
            end
        end
    end
end)
