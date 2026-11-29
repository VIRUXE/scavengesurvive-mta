-- The Bobcat Camper's mesh: the Bobcat with a slide-in camper in its bed (tools/build_bobcat_camper.py), an addon,
-- not a replacement of model 422. Each client requests a vehicle id of its own from the Bobcat, gives it the camper's
-- TXD (the Bobcat's textures and the camper's) and shows every vehicle of the type BobcatCamper (vehicles.type) as it.
-- The server keeps model 422 throughout.
-- The camper's rear door is the truck's rear-right door (door 5, vehicles WALK_INS); as a vehicle's door has no
-- collision, each camper in view carries the door leaf as an unseen object in the doorway, solid while it is shut.
local PARENT = 422
local TYPE = "BobcatCamper"
local DOOR = 5
local HINGE = { x = 0.80, y = -2.92, z = -0.22 } -- tools/build_bobcat_camper.py DOOR: the leaf's object origin
local BLOCKER_MS = 200
local model
local doorModel -- requested object model: the door leaf and its collision box
local blockers = {} -- camper -> its door blocker object
local keep = {} -- loaded TXD/DFF/COL elements

local function block(vehicle)
    if not doorModel or blockers[vehicle] then
        return
    end
    local x, y, z = getElementPosition(vehicle)
    local obj = createObject(doorModel, x, y, z)
    if not obj then
        return
    end
    setElementAlpha(obj, 0)
    setElementDimension(obj, getElementDimension(vehicle))
    setElementInterior(obj, getElementInterior(vehicle))
    setElementCollidableWith(obj, vehicle, false)
    attachElements(obj, vehicle, HINGE.x, HINGE.y, HINGE.z)
    blockers[vehicle] = obj
end

local function unblock(vehicle)
    if isElement(blockers[vehicle]) then
        destroyElement(blockers[vehicle])
    end
    blockers[vehicle] = nil
end

local function update(vehicle)
    if not model or getElementType(vehicle) ~= "vehicle" then
        return
    end
    local current = getElementModel(vehicle)
    if getElementData(vehicle, "vehicles.type") == TYPE then
        if current == PARENT and isElementStreamedIn(vehicle) then
            setElementModel(vehicle, model)
        end
        if isElementStreamedIn(vehicle) then
            block(vehicle)
        end
    else
        unblock(vehicle)
        if current == model then
            setElementModel(vehicle, PARENT)
        end
    end
end

-- the door leaf as a static object model: its collision box, its DFF to stand in for the shape (drawn unseen)
local function requestDoor(txd)
    local id = engineRequestModel("object")
    if not id then
        return nil
    end
    local c = engineLoadCOL("files/bobcat_camper_door.col")
    local d = c
        and engineReplaceCOL(c, id)
        and engineImportTXD(txd, id)
        and engineLoadDFF("files/bobcat_camper_door.dff")
    if not d or not engineReplaceModel(d, id) then
        engineFreeModel(id)
        return nil
    end
    keep[#keep + 1], keep[#keep + 2] = c, d
    return id
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local id = engineRequestModel("vehicle", PARENT)
    local txd = id and engineLoadTXD("files/bobcat_camper.txd")
    local mesh = txd and engineImportTXD(txd, id) and engineLoadDFF("files/bobcat_camper.dff")
    if not mesh or not engineReplaceModel(mesh, id) then
        if id then
            engineFreeModel(id)
        end
        outputDebugString("bobcat_camper failed to load its vehicle model", 1)
        return
    end
    model = id
    engineSetModelLODDistance(id, 300)
    doorModel = requestDoor(txd)
    for _, vehicle in ipairs(getElementsByType("vehicle", root, true)) do
        update(vehicle)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    update(source)
end)

addEventHandler("onClientElementStreamOut", root, function()
    if blockers[source] then
        unblock(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if blockers[source] then
        unblock(source)
    end
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "vehicles.type" then
        update(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for vehicle in pairs(blockers) do
        unblock(vehicle)
    end
    if doorModel then
        engineFreeModel(doorModel)
        doorModel = nil
    end
    if model then
        for _, vehicle in ipairs(getElementsByType("vehicle")) do
            if getElementModel(vehicle) == model then
                setElementModel(vehicle, PARENT)
            end
        end
        engineFreeModel(model)
        model = nil
    end
end)

setTimer(function()
    for vehicle, obj in pairs(blockers) do
        if isElement(vehicle) and isElement(obj) then
            setElementCollisionsEnabled(obj, getVehicleDoorOpenRatio(vehicle, DOOR) < 0.05)
        else
            unblock(vehicle)
        end
    end
end, BLOCKER_MS, 0)
