-- The actions a replay records as pressed keys: GTA controls (bound with getBoundKeys) and the gamemode's own commands
-- (getKeyBoundToCommand, hud/client/keys.lua). Each is one bit of the recorder's `k` field, in this order, so entries
-- are only ever appended. `on` says where the action means something: on foot, in a vehicle or both (W is forward on
-- foot and accelerate in a car; the viewer shows the one that fits). `key` is the fallback when nothing is bound
-- (putaway answers Y itself). Pure logic, no MTA calls at file scope.

-- lang:begin
local LABELS = {
    forwards = "replay.control.forward",
    backwards = "replay.control.backward",
    left = "replay.control.left",
    right = "replay.control.right",
    sprint = "replay.control.sprint",
    jump = "replay.control.jump",
    crouch = "replay.control.crouch",
    walk = "replay.control.walk",
    fire = "replay.control.fire",
    aim_weapon = "replay.control.aim",
    enter_exit = "replay.control.enterExit",
    next_weapon = "replay.control.nextWeapon",
    previous_weapon = "replay.control.previousWeapon",
    look_behind = "replay.control.lookBehind",
    accelerate = "replay.control.accelerate",
    brake_reverse = "replay.control.brake",
    handbrake = "replay.control.handbrake",
    horn = "replay.control.horn",
    interact = "common.action.interact",
    inventory = "replay.control.inventory",
    dropitem = "common.inventory.drop",
    putaway = "common.weapon.putAway",
    reloadweapon = "common.weapon.reload",
    glovebox = "replay.control.glovebox",
    enginebay = "replay.control.engineBay",
    sub_mission = "replay.control.lock",
}
-- lang:end

local ACTIONS = {
    { name = "forwards", control = true, on = "foot" },
    { name = "backwards", control = true, on = "foot" },
    { name = "left", control = true, on = "foot" },
    { name = "right", control = true, on = "foot" },
    { name = "sprint", control = true, on = "foot" },
    { name = "jump", control = true, on = "foot" },
    { name = "crouch", control = true, on = "foot" },
    { name = "walk", control = true, on = "foot" },
    { name = "fire", control = true, on = "foot" },
    { name = "aim_weapon", control = true, on = "foot" },
    { name = "enter_exit", control = true, on = "any" },
    { name = "next_weapon", control = true, on = "foot" },
    { name = "previous_weapon", control = true, on = "foot" },
    { name = "look_behind", control = true, on = "foot" },
    { name = "accelerate", control = true, on = "vehicle" },
    { name = "brake_reverse", control = true, on = "vehicle" },
    { name = "handbrake", control = true, on = "vehicle" },
    { name = "horn", control = true, on = "vehicle" },
    { name = "interact", on = "any", key = "f" },
    { name = "inventory", on = "any", key = "tab" },
    { name = "dropitem", on = "any", key = "n" },
    { name = "putaway", on = "any", key = "y" },
    { name = "reloadweapon", on = "any", key = "r" },
    { name = "glovebox", on = "any", key = "g" },
    { name = "enginebay", on = "any", key = "e" },
    { name = "sub_mission", control = true, on = "vehicle" },
}

local function bitValue(i)
    return 2 ^ (i - 1)
end

local function has(mask, i)
    return math.floor((mask or 0) / bitValue(i)) % 2 == 1
end

-- the mask of a set of action indices ({ [i] = true })
local function maskOf(set)
    local mask = 0
    for i in pairs(set) do
        mask = mask + bitValue(i)
    end
    return mask
end

-- the union of two masks
local function union(a, b)
    local set = {}
    for i = 1, #ACTIONS do
        if has(a, i) or has(b, i) then
            set[i] = true
        end
    end
    return maskOf(set)
end

local MAX_MASK = bitValue(#ACTIONS + 1) - 1

return {
    ACTIONS = ACTIONS,
    LABELS = LABELS,
    MAX_MASK = MAX_MASK,
    has = has,
    maskOf = maskOf,
    union = union,
}
