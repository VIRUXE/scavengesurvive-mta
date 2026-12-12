-- object.dat changes. Each changed model is moved to a group that already holds
-- the wanted values, or gets its own group (the one it has if no other model
-- uses it, else a free one) filled with its values plus the changes.

local log = definitive.log
local groups = definitive.groups
local call = groups.call

local objects = {}
definitive.objects = objects

local moved = {} -- model ID -> group it had
local filled = {} -- groups this resource wrote to

-- The group the model should end up in, and the group to write `want` into (if any).
local function choose(group, want, users)
    -- 1. a group that already holds exactly these values;
    for g = 0, groups.COUNT - 1 do
        if (users[g] or 0) > 0 and groups.equal(groups.snapshot(g), want) then
            return g
        end
    end
    -- 2. the model's own group, if no other model uses it;
    if users[group] == 1 then
        return group, group
    end
    -- 3. a group no model uses.
    for g = groups.COUNT - 1, 0, -1 do
        if (users[g] or 0) == 0 then
            return g, g
        end
    end
end

local function wanted(group, change)
    local want = groups.snapshot(group)
    for _, s in ipairs(change.set) do
        if s.property == "buoyancy_factor" then
            want.buoyancy = want.buoyancy and want.buoyancy * s.value
        else
            want[s.property] = s.value
        end
    end
    return want
end

function objects.apply(disabled)
    if #DEFINITIVE.objects == 0 then
        return
    end
    if type(engineSetModelPhysicalPropertiesGroup) ~= "function" then
        log("this MTA client has no object group functions (needs 1.5.7+); object changes skipped")
        return
    end
    local users = groups.users()
    local count = 0
    for _, change in ipairs(DEFINITIVE.objects) do
        local model = not disabled[change.id] and call("engineGetModelIDFromName", change.model)
        local group = model and call("engineGetModelPhysicalPropertiesGroup", model)
        if not disabled[change.id] and not model then
            log(change.id .. ": no model named " .. change.model)
        elseif model and (not group or group < 0 or group >= groups.COUNT) then
            log(change.id .. ": model has no physical group")
        elseif model then
            local want = wanted(group, change)
            local target, writeTo = choose(group, want, users)
            if writeTo then
                groups.write(writeTo, want)
                filled[#filled + 1] = writeTo
            end
            if not target then
                log(change.id .. ": no free physical group left")
            elseif target == group then
                count = count + (writeTo and 1 or 0)
            elseif call("engineSetModelPhysicalPropertiesGroup", model, target) then
                users[group] = users[group] - 1
                users[target] = (users[target] or 0) + 1
                moved[model] = group
                count = count + 1
            end
        end
    end
    if count > 0 then
        call("engineRestreamWorld")
    end
    log(("%d of %d object models changed"):format(count, #DEFINITIVE.objects))
end

function objects.revert()
    for model, group in pairs(moved) do
        call("engineSetModelPhysicalPropertiesGroup", model, group)
    end
    for _, group in ipairs(filled) do
        call("engineRestoreObjectGroupPhysicalProperties", group)
    end
    if next(moved) or #filled > 0 then
        call("engineRestreamWorld")
    end
    moved, filled = {}, {}
end
