-- The lock, in the round (client/main.lua draws the words and the gauge over it): a cut-away cylinder with its pins,
-- springs, the pick and the tension wrench, each its own object moved every frame. It stands in a closed dark box
-- high over the player, lit by two lamps, with the camera on it; the ped stays where it is.
-- Nothing here knows where a pin sets: every stack is the same model at the height the player lifted it to.
-- The models are tools/make_props.py's (tools/data/lockpick_models.json has their sizes and origins); the lock's
-- axis is +Y from its front face, its cut side faces +X.
local M = {}

local FILES = "files/"
local FILES_FX = "client/lit.fx"
local PARTS = { "lock_body", "lock_plug", "lock_pin", "lock_spring", "pick", "wrench" }
local SCALE = 16 -- the lock is 6 cm long: drawn this many times its size, a metre off
local UP = 420 -- metres over the player the box stands at
local STATIONS = { 0.006, 0.014, 0.022, 0.030, 0.038, 0.046, 0.054 } -- the pin chambers along the lock
local PIN_X = -0.0018 -- a stack's axis, just inside the cut face
local PIN_REST = 0.006 -- a pin's tip at rest
local PIN_LENGTH = 0.0085
local SPRING_SEAT = 0.0242
local SPRING_LENGTH = 0.010
local NOTCH = 0.00078 -- one notch of lift
local BOX = 3.2 -- half the box's side
local SHADE = tocolor(14, 13, 12, 255)

local models = {} -- part -> model id
local kept = {} -- the loaded TXD and DFFs, held so they are not collected
local scene = nil

function M.load()
    local txd = engineLoadTXD(FILES .. "lockpick.txd")
    if not txd then
        return false
    end
    kept[#kept + 1] = txd
    for _, part in ipairs(PARTS) do
        local id = engineRequestModel("object")
        local dff = engineLoadDFF(FILES .. part .. ".dff")
        if not id or not dff then
            M.unload()
            return false
        end
        engineImportTXD(txd, id)
        engineReplaceModel(dff, id)
        engineSetModelLODDistance(id, 60)
        models[part] = id
        kept[#kept + 1] = dff
    end
    return true
end

function M.unload()
    M.close()
    for part, id in pairs(models) do
        engineFreeModel(id)
        models[part] = nil
    end
    kept = {}
end

function M.ready()
    return models.wrench ~= nil
end

local function spawn(part)
    local object = createObject(models[part], scene.x, scene.y, scene.z)
    if object then
        setElementDimension(object, scene.dimension)
        setElementInterior(object, scene.interior)
        setElementCollisionsEnabled(object, false)
        setObjectScale(object, SCALE)
        setElementDoubleSided(object, true)
        if scene.shader then
            engineApplyShaderToWorldTexture(scene.shader, "*", object)
        end
        scene.objects[#scene.objects + 1] = object
    end
    return object
end

-- a point of the lock (its own metres) in the world
local function at(x, y, z)
    return scene.x + x * SCALE, scene.y + y * SCALE, scene.z + z * SCALE
end

local function box()
    local x, y, z, s = scene.x, scene.y, scene.z, BOX
    local corners = {
        { x - s, y - s, z - s },
        { x + s, y - s, z - s },
        { x + s, y + s, z - s },
        { x - s, y + s, z - s },
        { x - s, y - s, z + s },
        { x + s, y - s, z + s },
        { x + s, y + s, z + s },
        { x - s, y + s, z + s },
    }
    local faces = { { 1, 2, 3, 4 }, { 5, 6, 7, 8 }, { 1, 2, 6, 5 }, { 2, 3, 7, 6 }, { 3, 4, 8, 7 }, { 4, 1, 5, 8 } }
    local out = {}
    for _, f in ipairs(faces) do
        for _, corner in ipairs({ f[1], f[2], f[3], f[1], f[3], f[4] }) do
            local p = corners[corner]
            out[#out + 1] = { p[1], p[2], p[3], SHADE }
        end
    end
    return out
end

-- the chamber a pin of a lock with `pins` pins sits in: the row is centred along the cylinder
local function station(pins, index)
    local first = math.floor((#STATIONS - pins) / 2)
    return STATIONS[math.max(1, math.min(#STATIONS, first + index))]
end

function M.open(pins)
    if scene or not M.ready() then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    local cx, cy, cz, lx, ly, lz, _, fov = getCameraMatrix()
    scene = {
        x = px,
        y = py,
        z = pz + UP,
        dimension = getElementDimension(localPlayer),
        interior = getElementInterior(localPlayer),
        pins = pins,
        objects = {},
        pin = {},
        spring = {},
        camera = { cx, cy, cz, lx, ly, lz, fov or 70 },
        -- its own light (client/lit.fx): the game's would leave it black at night
        shader = dxCreateShader(FILES_FX, 0, 0, false, "object"),
    }
    scene.body = spawn("lock_body")
    scene.plug = spawn("lock_plug")
    for index = 1, pins do
        scene.pin[index] = spawn("lock_pin")
        scene.spring[index] = spawn("lock_spring")
    end
    scene.pick = spawn("pick")
    scene.wrench = spawn("wrench")
    scene.walls = box()
    -- a key lamp by the camera and a fill from below: the cut face is read by its shading
    local kx, ky, kz = at(0.11, 0.0, 0.05)
    local fx, fy, fz = at(0.06, 0.07, -0.05)
    scene.lights = {
        createLight(0, kx, ky, kz, 6, 255, 244, 226),
        createLight(0, fx, fy, fz, 5, 150, 160, 190),
    }
    for _, light in ipairs(scene.lights) do
        setElementDimension(light, scene.dimension)
        setElementInterior(light, scene.interior)
    end
    return true
end

function M.close()
    if not scene then
        return
    end
    for _, object in ipairs(scene.objects) do
        if isElement(object) then
            destroyElement(object)
        end
    end
    for _, light in ipairs(scene.lights or {}) do
        if isElement(light) then
            destroyElement(light)
        end
    end
    if isElement(scene.shader) then
        destroyElement(scene.shader)
    end
    scene = nil
    setCameraTarget(localPlayer)
end

function M.active()
    return scene ~= nil
end

-- view = { lift = { [pin] = notches }, selected, tension (0..1), turn (degrees the plug has given), shake }
function M.update(view)
    if not scene then
        return
    end
    local shake = view.shake or 0
    local bx, by, bz = at(0, 0, shake * 0.0004)
    setElementPosition(scene.body, bx, by, bz)
    setElementPosition(scene.plug, bx, by, bz)
    setElementRotation(scene.plug, 0, -(view.turn or 0), 0)
    for index = 1, scene.pins do
        local y = station(scene.pins, index)
        local z = PIN_REST + (view.lift[index] or 0) * NOTCH
        local x, wy, wz = at(PIN_X, y, z)
        setElementPosition(scene.pin[index], x, wy, wz)
        local top = z + PIN_LENGTH
        local sx, sy, sz = at(PIN_X, y, SPRING_SEAT)
        setElementPosition(scene.spring[index], sx, sy, sz)
        local squeeze = math.max(0.12, (SPRING_SEAT - top) / SPRING_LENGTH)
        setObjectScale(scene.spring[index], SCALE, SCALE, SCALE * squeeze)
    end
    -- the pick's hook under the chosen pin, rising with it
    local selected = math.max(1, math.min(scene.pins, view.selected or 1))
    local tipZ = PIN_REST + (view.lift[selected] or 0) * NOTCH - 0.0004
    local tx, ty, tz = at(PIN_X, station(scene.pins, selected), tipZ)
    setElementPosition(scene.pick, tx, ty, tz)
    -- the wrench in the bottom of the keyway at the front, swung by the tension on it
    local wx, wy, wz = at(PIN_X, 0.001, -0.0062)
    setElementPosition(scene.wrench, wx, wy, wz)
    setElementRotation(scene.wrench, 0, -6 - (view.tension or 0) * 34, 0)
    -- the camera: off the cut face, a little above and towards the front
    local cx, cy, cz = at(0.150, 0.026, 0.010)
    local lx, ly, lz = at(-0.004, 0.030, -0.0015)
    setCameraMatrix(cx, cy, cz, lx, ly, lz, 0, 50)
end

-- drawn after the world: the box that shuts the sky out
function M.render()
    if scene then
        dxDrawPrimitive3D("trianglelist", "prefx", unpack(scene.walls))
    end
end

-- where a pin's stack is on the screen, for the cursor and the marks drawn over it: x, y of its top, or nil
function M.pinOnScreen(index, lift)
    if not scene then
        return nil
    end
    local z = PIN_REST + (lift or 0) * NOTCH + PIN_LENGTH
    local x, y, wz = at(PIN_X, station(scene.pins, index), z)
    return getScreenFromWorldPosition(x, y, wz, 0, false)
end

return M
