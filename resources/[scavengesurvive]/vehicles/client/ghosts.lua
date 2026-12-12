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

local function howLost(g, age)
    if g.reason == "sunk" then
        return lang.format("Sunk %s ago", age)
    elseif g.chain and g.by then
        return lang.format("Destroyed in a chain explosion caused by %s %s ago", g.by, age)
    elseif g.chain then
        return lang.format("Destroyed in a chain explosion %s ago", age)
    elseif g.by then
        return lang.format("Destroyed in an explosion caused by %s %s ago", g.by, age)
    end
    return lang.format("Destroyed in an explosion %s ago", age)
end

local FONT = "default-bold"
local PAD, GAP = 6, 4 -- inside a panel, and between two panels pushed apart
local FOCUS_PX = 220 -- staff details only for the ghost whose label is nearest the screen centre, within this

local function list(t)
    if type(t) ~= "table" or #t == 0 then
        return "-"
    end
    return table.concat(t, ", ")
end

local function staffLines(g, dist)
    local lines = {
        string.format("#%d  %s  %s  %dm", g.vehicleId or 0, g.reason or "?", g.atText or "", dist),
        "Last driver: " .. (g.driver or "-"),
        "Key: " .. list(g.holders),
        "Near: " .. list(g.nearby),
    }
    if g.reason == "exploded" and (g.by or g.weapon or g.chainId) then
        lines[#lines + 1] = string.format(
            "Cause: %s, weapon %s%s",
            g.by or "-",
            tostring(g.weapon or "-"),
            g.chainId and string.format(", chain from #%d %s", g.chainId, g.chainUname or "?") or ""
        )
    end
    return lines
end

-- the ghost's roof, once GTA has its model (a bounding box needs it streamed in)
local function roof(g)
    if not g.top and isElement(g.el) then
        local _, _, _, _, _, maxZ = getElementBoundingBox(g.el)
        g.top = maxZ
    end
    return g.lz + (g.top or 1.2) + 0.35
end

local function overlaps(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- One panel per ghost in range. Nearest first: it keeps its place over its ghost, and each further one is pushed up
-- past every panel it would cover, with a line back down to its ghost.
addEventHandler("onClientRender", root, function()
    if #ghosts == 0 then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local sw, sh = guiGetScreenSize()
    local interior, dimension = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local now = getTickCount()
    local labels, focus, focusPx = {}, nil, FOCUS_PX
    for _, g in ipairs(ghosts) do
        if (g.int or 0) == interior and (g.dim or 0) == dimension then
            local dist = getDistanceBetweenPoints3D(cx, cy, cz, g.x, g.y, g.lz)
            if dist < (g.staff and STAFF_RANGE or RANGE) then
                local sx, sy = getScreenFromWorldPosition(g.x, g.y, roof(g), 0.06)
                if sx then
                    local l = { g = g, dist = dist, ax = sx, ay = sy }
                    labels[#labels + 1] = l
                    local px = math.sqrt((sx - sw / 2) ^ 2 + (sy - sh / 2) ^ 2)
                    if g.staff and px < focusPx then
                        focus, focusPx = l, px
                    end
                end
            end
        end
    end
    if #labels == 0 then
        return
    end
    table.sort(labels, function(a, b)
        return a.dist < b.dist
    end)
    local placed = {}
    for _, l in ipairs(labels) do
        local g = l.g
        local scale = math.max(0.8, 1.3 - l.dist / 120)
        local age = (g.age or 0) + math.floor((now - g.receivedAt) / 1000)
        local rows = {
            { vehicleName(g), tocolor(200, 220, 255, 255), scale },
            { howLost(g, ago(age)), tocolor(215, 215, 215, 255), scale * 0.9 },
        }
        if l == focus then
            for _, line in ipairs(staffLines(g, l.dist)) do
                rows[#rows + 1] = { line, tocolor(140, 230, 255, 255), scale * 0.85 }
            end
        end
        local w, h = 0, 0
        for _, r in ipairs(rows) do
            r.h = dxGetFontHeight(r[3], FONT)
            w = math.max(w, dxGetTextWidth(r[1], r[3], FONT))
            h = h + r.h
        end
        l.rows = rows
        l.x, l.y, l.w, l.h = l.ax - w / 2 - PAD, l.ay - h - PAD * 2, w + PAD * 2, h + PAD * 2
        local moved = true
        while moved do
            moved = false
            for _, o in ipairs(placed) do
                if overlaps(l, o) then
                    l.y = o.y - l.h - GAP
                    moved = true
                end
            end
        end
        placed[#placed + 1] = l
    end
    -- furthest first, so the nearest panel is drawn on top
    for n = #placed, 1, -1 do
        local l = placed[n]
        local bottom = l.y + l.h
        if l.ay - bottom > 2 then
            dxDrawLine(l.ax, bottom, l.ax, l.ay, tocolor(200, 220, 255, 140), 1)
        end
        dxDrawRectangle(l.x, l.y, l.w, l.h, tocolor(0, 0, 0, l == focus and 190 or 150))
        local y = l.y + PAD
        for _, r in ipairs(l.rows) do
            dxDrawText(r[1], l.x, y, l.x + l.w, y, r[2], r[3], FONT, "center", "top")
            y = y + r.h
        end
    end
end)
