local parent = 431
local model

local function update(vehicle)
    if not model or getElementType(vehicle) ~= "vehicle" then
        return
    end
    local current = getElementModel(vehicle)
    if getElementData(vehicle, "vehicles.type") == "SchoolBus" then
        if current == parent and isElementStreamedIn(vehicle) then
            setElementModel(vehicle, model)
        end
    elseif current == model then
        setElementModel(vehicle, parent)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local id = engineRequestModel("vehicle", parent)
    local txd = id and engineLoadTXD("files/schoolbus.txd")
    local mesh = txd and engineImportTXD(txd, id) and engineLoadDFF("files/schoolbus.dff")
    if not mesh or not engineReplaceModel(mesh, id, true) then
        if id then
            engineFreeModel(id)
        end
        outputDebugString("school_bus failed to load its vehicle model", 1)
        return
    end
    model = id
    engineSetModelLODDistance(id, 200)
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
                setElementModel(vehicle, parent)
            end
        end
        engineFreeModel(model)
    end
end)
