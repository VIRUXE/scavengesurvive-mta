-- A vehicle type shown as an addon mesh (yosemite_dually, school_bus) has a model id of its own on every client.
-- What the tables keyed by model mean is the model of the vehicle's type: baseModel, where getElementModel would
-- miss them. A model's own engine data (dummies, bounding box, wheel size) is still asked by getElementModel.
local typeModels = {} -- vehicle type uname -> its model, false for an unknown type

function baseModel(vehicle)
    local uname = getElementData(vehicle, "vehicles.type")
    if not uname then
        return getElementModel(vehicle)
    end
    local model = typeModels[uname]
    if model == nil then
        local vt = exports.data:vehicleType(uname)
        model = vt and vt.model or false
        typeModels[uname] = model
    end
    return model or getElementModel(vehicle)
end
