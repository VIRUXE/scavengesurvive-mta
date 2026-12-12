-- Reading and writing object.dat physical groups.
--
-- The game folds identical object.dat lines into at most 160 shared physical
-- groups, so a group other models use is never edited. fx_system cannot be read
-- back, so a change that sets it never matches an existing group.

local log, close = definitive.log, definitive.close

local groups = { COUNT = 160 }
definitive.groups = groups

local PROPERTIES = {
    "mass", "turn_mass", "air_resistance", "elasticity", "buoyancy", "uproot_limit",
    "col_damage_multiplier", "col_damage_effect", "special_col_response", "avoid_camera",
    "cause_explosion", "fx_type", "fx_offset", "fx_system", "smash_multiplier", "break_velocity",
    "break_velocity_randomness", "break_mode", "sparks_on_impact",
}

-- Calls an engine function that may be missing or may raise; nil on failure.
function groups.call(name, ...)
    local fn = _G[name]
    if type(fn) ~= "function" then
        return nil
    end
    local ok, result = pcall(fn, ...)
    if not ok then
        log(name .. ": " .. tostring(result))
        return nil
    end
    return result
end

local function read(group, property)
    local ok, a, b, c = pcall(engineGetObjectGroupPhysicalProperty, group, property)
    if not ok or a == nil or a == false then
        return nil
    end
    if type(a) == "userdata" then -- Vector3
        return { a.x, a.y, a.z }
    end
    if b ~= nil then
        return { a, b, c }
    end
    return a
end

function groups.snapshot(group)
    local values = {}
    for _, property in ipairs(PROPERTIES) do
        values[property] = read(group, property)
    end
    return values
end

function groups.equal(a, b)
    for _, property in ipairs(PROPERTIES) do
        if not close(a[property], b[property]) then
            return false
        end
    end
    return true
end

function groups.write(group, values)
    for _, property in ipairs(PROPERTIES) do
        local v = values[property]
        if v ~= nil then
            local ok, err
            if type(v) == "table" then
                ok, err = pcall(engineSetObjectGroupPhysicalProperty, group, property, v[1], v[2], v[3])
            else
                ok, err = pcall(engineSetObjectGroupPhysicalProperty, group, property, v)
            end
            if not ok then
                log(("group %d %s: %s"):format(group, property, tostring(err)))
            end
        end
    end
end

-- How many models use each group. engineGetModelPhysicalPropertiesGroup raises a
-- Lua error (not a logged warning) for IDs without a model, so pcall keeps this quiet.
function groups.users()
    local users = {}
    for model = 0, 19999 do
        local ok, group = pcall(engineGetModelPhysicalPropertiesGroup, model)
        if ok and type(group) == "number" and group >= 0 and group < groups.COUNT then
            users[group] = (users[group] or 0) + 1
        end
    end
    return users
end
