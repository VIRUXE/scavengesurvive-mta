-- The Bobcat Camper's mesh: the Bobcat with a slide-in camper in its bed (tools/build_bobcat_camper.py), an addon,
-- not a replacement of model 422. Each client requests a vehicle id of its own from the Bobcat, gives it the camper's
-- TXD (the Bobcat's textures and the camper's) and shows every vehicle of the type BobcatCamper (vehicles.type) as it.
-- The server keeps model 422 throughout.
local PARENT = 422
local TYPE = "BobcatCamper"
local model

local function update(vehicle)
    if not model or getElementType(vehicle) ~= "vehicle" then
        return
    end
    local current = getElementModel(vehicle)
    if getElementData(vehicle, "vehicles.type") == TYPE then
        if current == PARENT and isElementStreamedIn(vehicle) then
            setElementModel(vehicle, model)
        end
    elseif current == model then
        setElementModel(vehicle, PARENT)
    end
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
    for _, vehicle in ipairs(getElementsByType("vehicle", root, true)) do
        update(vehicle)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    update(source)
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "vehicles.type" then
        update(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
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
