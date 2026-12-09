-- The airfields' jet fuel pumps on the client (shared/logic/jet-pumps.lua, server/jetpumps.lua): every pump's
-- cabinet (prop_models jet_pump) with its nozzle hung in the boot, or in the hand of whoever took it (element data
-- "vehicles.jetNozzle" = the pump's site id), and the hose from the reel to the nozzle: off the rollers down to the
-- ground, along it and up to the hand, a shaded tube (lib tube) in the pump's own rubber texture. The interaction
-- chooser offers the nozzle at a pump (jetPumpActions, through client/main.lua interactionActions); the pumping at a
-- fuel cap is the interact key (client/main.lua tryJetRefuel, server Case J).
local models = loadstring(exports.lib:getModule("models"), "=lib/models.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local tubes = loadstring(exports.lib:getModule("tube"), "=lib/tube.lua")()

local jet
do
    local f = fileOpen("shared/logic/jet-pumps.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    jet = assert(loadstring(src, "=vehicles/jet-pumps.lua"))()
end

local NOZZLE_KEY = "vehicles.jetNozzle"
local HAND_BONE = 24
local HOSE = { radius = 0.022, sides = 8, rgb = { 34, 34, 36 }, ambient = 0.4, vStep = 0.35 }
local NIGHT_SHADE = 0.35
local STEP = 0.75 -- metres between the hose's points along the ground
local DRAW = 90 -- metres from the camera a hose is still drawn

local pumps = {} -- the pump sites (power)
local objects = {} -- site id -> { pump = object, nozzle = object (hung up), hose = { key, verts } }
local inHand = {} -- player -> { site, nozzle = object, hose = { key, verts } }
local rubber -- the hose's texture, read from the pump's model

local function apply(m, p)
    return p[1] * m[1][1] + p[2] * m[2][1] + p[3] * m[3][1] + m[4][1],
        p[1] * m[1][2] + p[2] * m[2][2] + p[3] * m[3][2] + m[4][2],
        p[1] * m[1][3] + p[2] * m[2][3] + p[3] * m[3][3] + m[4][3]
end

-- the rows of a rotation R = Rz * Rx * Ry (degrees), as client/carmour.lua: an object's axes in its parent's frame
local function zxyRows(rx, ry, rz)
    local a, b, c = math.rad(rx), math.rad(ry), math.rad(rz)
    local ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    local m = {
        { cc * cb - sc * sa * sb, -sc * ca, cc * sb + sc * sa * cb },
        { sc * cb + cc * sa * sb, cc * ca, sc * sb - cc * sa * cb },
        { -ca * sb, sa, ca * cb },
    }
    return { m[1][1], m[2][1], m[3][1] }, { m[1][2], m[2][2], m[3][2] }, { m[1][3], m[2][3], m[3][3] }
end

-- a child's matrix from its parent's and an offset { x, y, z, rx, ry, rz }
local function compose(m, o)
    local r1, r2, r3 = zxyRows(o[4], o[5], o[6])
    local function row(r)
        return {
            r[1] * m[1][1] + r[2] * m[2][1] + r[3] * m[3][1],
            r[1] * m[1][2] + r[2] * m[2][2] + r[3] * m[3][2],
            r[1] * m[1][3] + r[2] * m[2][3] + r[3] * m[3][3],
            0,
        }
    end
    local px, py, pz = apply(m, o)
    return { row(r1), row(r2), row(r3), { px, py, pz, 1 } }
end

local function holderSite(player)
    local id = isElement(player) and getElementData(player, NOZZLE_KEY)
    return type(id) == "string" and id or nil
end

local function newObject(model)
    local obj = createObject(models.resolve(model) or 1271, 0, 0, -100)
    if obj then
        setElementCollisionsEnabled(obj, false)
    end
    return obj
end

local function destroy(el)
    if isElement(el) then
        destroyElement(el)
    end
end

-- the sites taken from power, every pump's cabinet made again with the models as they resolve now
local function placePumps()
    for _, o in pairs(objects) do
        destroy(o.nozzle)
        destroy(o.pump)
    end
    objects = {}
    local res = getResourceFromName("power")
    local ok, sites = false, nil
    if res and getResourceState(res) == "running" then
        ok, sites = pcall(function()
            return exports.power:getSites()
        end)
    end
    pumps = ok and jet.pumpsOf(sites) or {}
    local pumpModel = models.resolve(jet.PUMP_MODEL)
    for _, s in ipairs(pumps) do
        local p = s.pump
        local obj = pumpModel and createObject(pumpModel, p[1], p[2], p[3], 0, 0, p[4] or 0)
        if obj then
            setElementFrozen(obj, true)
            setElementInterior(obj, s.interior or 0)
            setElementDimension(obj, s.dimension or 0)
            objects[s.id] = { pump = obj }
        end
    end
    rubber = nil
end

-- a nozzle hung in the boot of every pump whose nozzle nobody holds; one in every holder's hand
local function refreshNozzles()
    local held = {}
    for _, p in ipairs(getElementsByType("player", root, true)) do
        local id = holderSite(p)
        if id then
            held[id] = p
        end
    end
    local mine = holderSite(localPlayer)
    if mine then
        held[mine] = localPlayer
    end
    for id, o in pairs(objects) do
        if held[id] and o.nozzle then
            destroy(o.nozzle)
            o.nozzle, o.hose = nil, nil
        elseif not held[id] and not o.nozzle and isElement(o.pump) then
            o.nozzle = newObject(jet.NOZZLE_MODEL)
            if o.nozzle then
                local h, r = jet.HOLSTER, jet.HOLSTER_ROT
                setElementInterior(o.nozzle, getElementInterior(o.pump))
                setElementDimension(o.nozzle, getElementDimension(o.pump))
                attachElements(o.nozzle, o.pump, h[1], h[2], h[3], r[1], r[2], r[3])
            end
        end
    end
    for p, h in pairs(inHand) do
        if not isElement(p) or holderSite(p) ~= h.site then
            destroy(h.nozzle)
            inHand[p] = nil
        end
    end
    for id, p in pairs(held) do
        if not inHand[p] then
            inHand[p] = { site = id, nozzle = newObject(jet.NOZZLE_MODEL) }
        end
    end
end
setTimer(refreshNozzles, 400, 0)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == NOZZLE_KEY then
        refreshNozzles()
    end
end)

-- the nozzle follows its holder's right hand
addEventHandler("onClientPedsProcessed", root, function()
    for p, h in pairs(inHand) do
        if isElement(p) and isElement(h.nozzle) then
            local bm = getElementBoneMatrix(p, HAND_BONE)
            if bm then
                setElementMatrix(h.nozzle, compose(bm, jet.NOZZLE_HAND))
                setElementDimension(h.nozzle, getElementDimension(p))
                setElementInterior(h.nozzle, getElementInterior(p))
            end
        end
    end
end)

local function ground(x, y, z)
    local gz = getGroundPosition(x, y, z + 0.5)
    return (gz and gz ~= 0 and math.abs(gz - z) < 3) and gz + HOSE.radius or z
end

local function hoseTexture(pump)
    if rubber == nil and isElement(pump) then
        local _, tex = next(engineGetModelTextures(getElementModel(pump), "*rubber*") or {})
        rubber = tex or false
    end
    return rubber or nil
end

-- the hose's centre line from the pump's rollers to the nozzle's swivel at nx, ny, nz: hung up, a short sagging loop;
-- in hand, down off the rollers to the ground in front of the reel, along the ground and up to the hand
local function hosePoints(s, nx, ny, nz, hung)
    local ox, oy, oz = jet.toWorld(s.pump, jet.HOSE_OUT)
    if hung then
        local pts = {}
        local sag = 0.25
        for i = 0, 8 do
            local t = i / 8
            pts[#pts + 1] = { ox + (nx - ox) * t, oy + (ny - oy) * t, oz + (nz - oz) * t - sag * 4 * t * (1 - t) }
        end
        return pts
    end
    local fx, fy = jet.toWorld(s.pump, { jet.HOSE_OUT[1], jet.HOSE_OUT[2] + 0.35, 0 })
    local fz = ground(fx, fy, s.pump[3])
    local pts = { { ox, oy, oz }, { (ox + fx) / 2, (oy + fy) / 2, (oz + fz) / 2 + 0.02 }, { fx, fy, fz } }
    -- the point on the ground under the hand, a little back towards the pump, where the hose rises
    local dx, dy = nx - fx, ny - fy
    local run = math.sqrt(dx * dx + dy * dy)
    local back = math.min(0.4, run * 0.5)
    local gx, gy = nx - (run > 0 and dx / run * back or 0), ny - (run > 0 and dy / run * back or 0)
    local steps = math.max(1, math.floor(getDistanceBetweenPoints2D(fx, fy, gx, gy) / STEP))
    local pz = fz
    for i = 1, steps do
        local t = i / steps
        local x, y = fx + (gx - fx) * t, fy + (gy - fy) * t
        pz = ground(x, y, pz)
        pts[#pts + 1] = { x, y, pz }
    end
    -- up to the swivel in a curve that leaves the ground level
    for i = 1, 4 do
        local t = i / 4
        local e = t * t
        pts[#pts + 1] = { gx + (nx - gx) * t, gy + (ny - gy) * t, pz + (nz - pz) * e }
    end
    return pts
end

local function drawHose(s, cache, nozzle, hung, shade, cx, cy, cz)
    if not isElement(nozzle) then
        return cache
    end
    local nx, ny, nz = apply(getElementMatrix(nozzle), jet.NOZZLE_HOSE)
    if getDistanceBetweenPoints3D(cx, cy, cz, nx, ny, nz) > DRAW then
        return cache
    end
    local o = objects[s.id]
    local tex = o and hoseTexture(o.pump)
    local key = string.format("%.2f,%.2f,%.2f,%.2f,%s", nx, ny, nz, shade, tex and "t" or "c")
    if not cache or cache.key ~= key then
        local opts = {
            radius = HOSE.radius,
            sides = HOSE.sides,
            rgb = HOSE.rgb,
            ambient = HOSE.ambient,
            vStep = HOSE.vStep,
            shade = shade,
            textured = tex ~= nil,
        }
        cache = { key = key, verts = tubes.build(hosePoints(s, nx, ny, nz, hung), opts) }
    end
    if tex then
        dxDrawMaterialPrimitive3D("trianglelist", tex, "prefx", unpack(cache.verts))
    else
        dxDrawPrimitive3D("trianglelist", "prefx", unpack(cache.verts))
    end
    return cache
end

addEventHandler("onClientRender", root, function()
    if #pumps == 0 then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local shade = 1 - (1 - NIGHT_SHADE) * tubes.night()
    local dim, int = getElementDimension(localPlayer), getElementInterior(localPlayer)
    local byId = {}
    for _, s in ipairs(pumps) do
        byId[s.id] = s
        local o = objects[s.id]
        if o and o.nozzle and (s.dimension or 0) == dim and (s.interior or 0) == int then
            o.hose = drawHose(s, o.hose, o.nozzle, true, shade, cx, cy, cz)
        end
    end
    for p, h in pairs(inHand) do
        local s = byId[h.site]
        if s and isElement(p) and getElementDimension(p) == dim then
            h.hose = drawHose(s, h.hose, h.nozzle, false, shade, cx, cy, cz)
        end
    end
end)

-- the chooser's entries at a pump with empty hands: take its nozzle, or hang up the one in hand
function jetPumpActions(heldUname)
    if heldUname or #pumps == 0 or isPedDead(localPlayer) or getPedOccupiedVehicle(localPlayer) then
        return {}
    end
    local x, y, z = getElementPosition(localPlayer)
    local s = jet.pumpAt(pumps, x, y, z, getElementInterior(localPlayer), getElementDimension(localPlayer), jet.REACH)
    if not s then
        return {}
    end
    local o = objects[s.id]
    local mine = holderSite(localPlayer)
    if mine == s.id then
        return {
            {
                id = "jetpump:hangup:" .. s.id,
                label = lang.text("Hang up the jet fuel nozzle"),
                event = "jetNozzleHangUpRequested",
                target = s.id,
                element = o and o.pump or nil,
            },
        }
    end
    if mine or not (o and o.nozzle) then -- a nozzle in hand already, or someone else has this one
        return {}
    end
    return {
        {
            id = "jetpump:take:" .. s.id,
            label = lang.text("Take the jet fuel nozzle"),
            event = "jetNozzleTakeRequested",
            target = s.id,
            element = o.pump,
        },
    }
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    placePumps()
    refreshNozzles()
end)

-- power (re)started: the pumps' sites again; a model resource (re)started or stopping: the models again
addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "power" then
        placePumps()
        refreshNozzles()
    end
end)

addEventHandler("customModelsChanged", root, function()
    for _, h in pairs(inHand) do
        destroy(h.nozzle)
    end
    inHand = {}
    placePumps()
    refreshNozzles()
end)
