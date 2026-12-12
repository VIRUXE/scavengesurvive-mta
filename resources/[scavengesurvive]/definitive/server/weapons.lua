-- weapon.dat changes through setWeaponProperty. A property another resource
-- already changed is left alone.

local log, close = definitive.log, definitive.close

local weapons = {}
definitive.weapons = weapons

-- Applies one change, adding its undo record to `applied`.
function weapons.apply(change, applied)
    local original = getOriginalWeaponProperty(change.weapon, change.skill, change.property)
    local current = getWeaponProperty(change.weapon, change.skill, change.property)
    if current == false or current == nil then
        log(change.id .. ": MTA does not expose " .. change.property .. " for weapon " .. change.weapon)
    elseif original ~= false and original ~= nil and not close(current, original) then
        log(change.id .. ": already customised by another resource, left alone")
    elseif change.toggle then
        -- "flags" toggles one bit per call.
        if not close(current, change.classic) then
            log(change.id .. ": flags differ from the classic file, left alone")
            return
        end
        local done = {}
        for _, bit in ipairs(change.toggle) do
            if setWeaponProperty(change.weapon, change.skill, "flags", bit) then
                done[#done + 1] = bit
            else
                log(change.id .. ": setWeaponProperty refused flag " .. bit)
            end
        end
        applied[#applied + 1] = { kind = "flags", weapon = change.weapon, skill = change.skill, bits = done,
            after = getWeaponProperty(change.weapon, change.skill, "flags") }
    elseif setWeaponProperty(change.weapon, change.skill, change.property, change.value) then
        applied[#applied + 1] = { kind = "weapon", weapon = change.weapon, skill = change.skill, property = change.property, before = current, after = change.value }
    else
        log(change.id .. ": setWeaponProperty refused")
    end
end

function weapons.revert(a)
    if a.kind == "flags" then
        if close(getWeaponProperty(a.weapon, a.skill, "flags"), a.after) then
            for _, bit in ipairs(a.bits) do
                setWeaponProperty(a.weapon, a.skill, "flags", bit)
            end
        end
    elseif close(getWeaponProperty(a.weapon, a.skill, a.property), a.after) then
        setWeaponProperty(a.weapon, a.skill, a.property, a.before)
    end
end
