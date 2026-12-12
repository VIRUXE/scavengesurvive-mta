-- handling.cfg changes, per model, through setModelHandling. A model whose value
-- another resource already changed is left alone.

local log, close, copy = definitive.log, definitive.close, definitive.copy

local handling = {}
definitive.handling = handling

local function target(change, original)
    if change.mode == "set" then
        return change.value
    end
    local function scale(value)
        local v = change.classic ~= 0 and value * change.definitive / change.classic or change.definitive
        return change.integer and math.floor(v + 0.5) or v
    end
    if change.axis then
        local t = copy(original)
        t[change.axis] = scale(original[change.axis])
        return t
    end
    return scale(original)
end

-- Applies one change, adding an undo record per model to `applied`.
function handling.apply(change, applied)
    for _, model in ipairs(change.models) do
        local original = getOriginalHandling(model)
        original = original and original[change.property]
        if original == nil then
            log(change.id .. ": model " .. model .. " has no " .. change.property)
        else
            local want = target(change, original)
            local current = getModelHandling(model)[change.property]
            if not close(current, original) then
                log(change.id .. ": model " .. model .. " already customised by another resource, left alone")
            elseif setModelHandling(model, change.property, want) then
                applied[#applied + 1] = { kind = "model", model = model, property = change.property, before = copy(current), after = want }
                -- setModelHandling does not reach vehicles that already exist. Vehicles created
                -- later copy the model's handling, so revert covers every vehicle still holding
                -- the new value, not just these.
                for _, vehicle in ipairs(getElementsByType("vehicle")) do
                    if getElementModel(vehicle) == model then
                        local now = getVehicleHandling(vehicle)[change.property]
                        if close(now, original) then
                            setVehicleHandling(vehicle, change.property, want)
                        end
                    end
                end
            else
                log(change.id .. ": setModelHandling refused model " .. model)
            end
        end
    end
end

function handling.revert(a)
    if close(getModelHandling(a.model)[a.property], a.after) then
        setModelHandling(a.model, a.property, a.before)
    end
    for _, vehicle in ipairs(getElementsByType("vehicle")) do
        if getElementModel(vehicle) == a.model and close(getVehicleHandling(vehicle)[a.property], a.after) then
            setVehicleHandling(vehicle, a.property, a.before)
        end
    end
end
