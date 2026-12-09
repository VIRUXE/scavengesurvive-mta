-- The Yosemite Dually's mesh: an addon, not a replacement of model 554. Each client requests a vehicle id of its own
-- from the Yosemite and points it at the Yosemite's TXD, so body, bed, wheels and lights stay the stock textures, and
-- shows every vehicle of the type YosemiteDually (vehicles.type) as it. The server keeps model 554 throughout.
-- The mesh is built by tools/build_yosemite_dually.py; it has no *_dam panels (tools/dff_qa.py).
--
-- The gooseneck: GTA reads a hitch frame on four truck models only. On any other model, this one included, a trailer's
-- coupling (its trailer_attach dummy) is held half a metre behind the rear bumper and half a metre off the road, which
-- drops an articulated trailer's nose onto the tailgate. So a trailer coupled to a dually is shown, on every client,
-- as a twin of its model (another requested id, same mesh) whose dummy sits lower and further back by what it takes
-- to carry the trailer over the bed: its floor above the bed rails, its nose just short of the cab. The pivot stays
-- GTA's, behind the bumper. The driver's client swaps the model before it hitches (trailerHitchOrdered), the others
-- when the hitch reaches them.

local PARENT = 554
local TYPE = "YosemiteDually"
local FILE = "files/yosemite_dually.dff"

-- in the dually's frame: where GTA holds a trailer's coupling (measured), and where the front of the trailer's
-- bounding box goes (an articulated trailer's body ends about 0.9 m short of it, a hand from the cab)
local BAR_Y, BAR_UP = -3.59, 0.53 -- BAR_UP: above the road
local NOSE_Y, NECK_UP = 0.05, 1.53 -- NECK_UP: the coupling's height above the road, its floor on the bed rails
local UNHITCHED_MS = 3000 -- a twin whose hitch never came goes back to its own model after this

local modelId
local necks = {} -- trailer model -> its gooseneck twin's id, false when it could not be made
local plain = {} -- twin id -> the trailer model it stands for
local couplings = {} -- twin id -> { x, y, z } of its trailer_attach dummy

local function isDually(vehicle)
    return isElement(vehicle) and getElementData(vehicle, "vehicles.type") == TYPE
end

-- Only the large trailers ride over the bed. A small one (the Trailer, the Airstream) hangs on the Tow Bar at the
-- rear, where GTA holds a coupling anyway: lifted onto the gooseneck it was thrown over (2026-11-30).
local sizes = {} -- vehicle type uname -> its size class, false when unknown

local function gooseneck(trailer)
    local uname = getElementData(trailer, "vehicles.type")
    if not uname then
        return false
    end
    if sizes[uname] == nil then
        local vt = exports.data:vehicleType(uname)
        sizes[uname] = type(vt) == "table" and vt.size or false
    end
    return sizes[uname] == "large"
end

local function neckOf(trailer)
    local model = getElementModel(trailer)
    if plain[model] then
        return model
    end
    local twin = necks[model]
    if twin == nil then
        local x, _, z = getVehicleModelDummyDefaultPosition(model, "trailer_attach")
        local _, _, _, _, maxY = getElementBoundingBox(trailer)
        twin = x and maxY and engineRequestModel("vehicle", model) or false
        if twin then
            plain[twin] = model
            couplings[twin] = { x, maxY + BAR_Y - NOSE_Y, z + BAR_UP - NECK_UP }
        end
        necks[model] = twin
    end
    return twin
end

-- The twin's dummy is written once a vehicle wears the model: the game reads the dummies again from the mesh every time
-- it loads the model, and forgets what was set before.
local function setNeck(trailer, on)
    if not isElement(trailer) or not isElementStreamedIn(trailer) then
        return
    end
    local model = getElementModel(trailer)
    if on and not gooseneck(trailer) then
        on = false
    end
    if on then
        local twin = neckOf(trailer)
        if not twin then
            return
        end
        if model ~= twin then
            setElementModel(trailer, twin)
        end
        local c = couplings[twin]
        setVehicleModelDummyPosition(twin, "trailer_attach", c[1], c[2], c[3])
    elseif plain[model] then
        setElementModel(trailer, plain[model])
    end
end

local function settle(trailer)
    if isElement(trailer) then
        setNeck(trailer, isDually(getVehicleTowingVehicle(trailer)))
    end
end

local function update(vehicle)
    if not modelId or getElementType(vehicle) ~= "vehicle" then
        return
    end
    local current = getElementModel(vehicle)
    if getElementData(vehicle, "vehicles.type") == TYPE then
        if current == PARENT and isElementStreamedIn(vehicle) then
            setElementModel(vehicle, modelId)
        end
    elseif current == modelId then
        setElementModel(vehicle, PARENT)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local id = engineRequestModel("vehicle", PARENT)
    local txd = id and engineGetModelTXDID(PARENT)
    local mesh = txd and engineSetModelTXDID(id, txd) and engineLoadDFF(FILE)
    if not mesh or not engineReplaceModel(mesh, id) then
        if id then
            engineFreeModel(id)
        end
        outputDebugString("yosemite_dually failed to load its vehicle model", 1)
        return
    end
    engineSetModelLODDistance(id, 300)
    modelId = id
    for _, vehicle in ipairs(getElementsByType("vehicle", root, true)) do
        update(vehicle)
        if getVehicleTowingVehicle(vehicle) then
            settle(vehicle)
        end
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    update(source)
    if getElementType(source) == "vehicle" and getVehicleTowingVehicle(source) then
        settle(source)
    end
end)

addEventHandler("trailerHitchOrdered", localPlayer, function(truck, trailer)
    if isElement(trailer) and isDually(truck) and getVehicleController(truck) == localPlayer then
        setNeck(trailer, true)
        setTimer(settle, UNHITCHED_MS, 1, trailer)
    end
end, true, "high")

addEventHandler("onClientTrailerAttach", root, function(truck)
    if isDually(truck) then
        setNeck(source, true)
    end
end)

addEventHandler("onClientTrailerDetach", root, function()
    if plain[getElementModel(source)] then
        setTimer(settle, 50, 1, source)
    end
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "vehicles.type" then
        update(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if not modelId then
        return
    end
    for _, vehicle in ipairs(getElementsByType("vehicle")) do
        local model = getElementModel(vehicle)
        if model == modelId then
            setElementModel(vehicle, PARENT)
        elseif plain[model] then
            setElementModel(vehicle, plain[model])
        end
    end
    for twin in pairs(plain) do
        engineFreeModel(twin)
    end
    necks, plain, couplings = {}, {}, {}
    engineFreeModel(modelId)
    modelId = nil
end)
