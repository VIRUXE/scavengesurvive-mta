-- The ignition: what a vehicle needs before its engine may be cranked (vehicles/server/ignition.lua).
-- A vehicle that takes a key starts with its own key carried, the same key that works its doors. Without it there
-- are three ways in: a Lock Pick Kit picks the barrel for one start and leaves it whole; the wires under the column
-- are traced and joined, which leaves the vehicle hotwired (the wires are twisted on every start, a key does nothing
-- until the wiring is put back); a Screwdriver forces the barrel, which is the end of it: from then on any
-- Screwdriver turns it and no key ever will.
local M = {}

M.INTACT = 0
M.HOTWIRED = 1
M.BUSTED = 2
M.KEY_IN_GLOVEBOX = 0.12 -- share of fresh vehicles with a glovebox that have their key in it
M.TWIST_BASE = 0.7 -- chance a twist of the wires catches, before the Hotwiring skill
M.TWIST_SKILL = 0.25
M.SPARK_DRAIN = 1.5 -- battery percent a twist that only sparks costs

-- GTA models by the lock and loom they were built with
local SPORTS = {
    [402] = true, -- Buffalo
    [411] = true, -- Infernus
    [415] = true, -- Cheetah
    [429] = true, -- Banshee
    [451] = true, -- Turismo
    [477] = true, -- ZR-350
    [480] = true, -- Comet
    [494] = true, -- Hotring
    [502] = true, -- Hotring A
    [503] = true, -- Hotring B
    [506] = true, -- Super GT
    [541] = true, -- Bullet
    [558] = true, -- Uranus
    [559] = true, -- Jester
    [560] = true, -- Sultan
    [562] = true, -- Elegy
    [565] = true, -- Flash
    [587] = true, -- Euros
    [602] = true, -- Alpha
    [603] = true, -- Phoenix
}
local OLD = {
    [404] = true, -- Perennial
    [410] = true, -- Manana
    [412] = true, -- Voodoo
    [418] = true, -- Moonbeam
    [419] = true, -- Esperanto
    [422] = true, -- Bobcat
    [424] = true, -- BF Injection
    [439] = true, -- Stallion
    [466] = true, -- Glendale
    [467] = true, -- Oceanic
    [474] = true, -- Hermes
    [475] = true, -- Sabre
    [478] = true, -- Walton
    [479] = true, -- Regina
    [491] = true, -- Virgo
    [500] = true, -- Mesa
    [518] = true, -- Buccaneer
    [534] = true, -- Remington
    [535] = true, -- Slamvan
    [536] = true, -- Blade
    [542] = true, -- Clover
    [543] = true, -- Sadler
    [545] = true, -- Hustler
    [549] = true, -- Tampa
    [566] = true, -- Tahoma
    [567] = true, -- Savanna
    [568] = true, -- Bandito
    [575] = true, -- Broadway
    [576] = true, -- Tornado
    [600] = true, -- Picador
    [604] = true, -- Glendale (beater)
    [605] = true, -- Sadler (beater)
}

-- tier: the barrel's tumbler (lockpick TIERS); wires + decoys: the loom under the column; bust: how stubborn the
-- barrel is to a Screwdriver (lockpick force levels); alarm: share of them built with a factory alarm
M.CLASSES = {
    bike = { tier = 1, wires = 3, decoys = 0, bust = 1, alarm = 0 },
    old = { tier = 2, wires = 3, decoys = 2, bust = 2, alarm = 0 },
    boat = { tier = 2, wires = 3, decoys = 2, bust = 2, alarm = 0 },
    standard = { tier = 3, wires = 3, decoys = 4, bust = 3, alarm = 0.4 },
    truck = { tier = 3, wires = 4, decoys = 4, bust = 3, alarm = 0.25 },
    sports = { tier = 4, wires = 4, decoys = 6, bust = 4, alarm = 0.9 },
}

-- whether this type of vehicle has an ignition lock at all: pushbikes, aircraft and trailers do not
function M.needsKey(vt)
    if not vt or vt.noEngine or vt.trailer or (vt.maxFuel or 0) <= 0 then
        return false
    end
    local category = vt.category
    return category ~= "pushbike" and category ~= "plane" and category ~= "helicopter"
end

function M.classOf(vt, model)
    local category = vt and vt.category
    if category == "motorbike" then
        return "bike"
    elseif category == "boat" then
        return "boat"
    elseif category == "truck" then
        return OLD[model] and "old" or "truck"
    elseif SPORTS[model] then
        return "sports"
    elseif OLD[model] then
        return "old"
    end
    return "standard"
end

function M.class(vt, model)
    return M.CLASSES[M.classOf(vt, model)]
end

-- What turning the key position to START does. hasKey: the vehicle's own key is carried.
-- Returns "start" (crank it), "twist" (hotwired: the wires are twisted), or false and a code.
function M.turn(ignition, hasKey, heldUname)
    if ignition == M.HOTWIRED then
        return "twist"
    elseif ignition == M.BUSTED then
        if heldUname == "Screwdriver" then
            return "start"
        end
        return false, "IGN_NEED_SCREWDRIVER"
    elseif hasKey then
        return "start"
    end
    return false, "NO_KEY"
end

-- chance a twist of the hotwired wires catches
function M.twistChance(skill)
    return M.TWIST_BASE + M.TWIST_SKILL * math.max(0, math.min(1, tonumber(skill) or 0))
end

-- A Locksmith Kit at the door or at the barrel cuts one key for the whole vehicle. It has nothing to work on once
-- both the door lock and the barrel have been forced; at a forced part it is refused there.
function M.canRekey(lockGrade, ignition, atBarrel)
    local doorGone, barrelGone = lockGrade == 0, ignition == M.BUSTED
    if doorGone and barrelGone then
        return false, "LOCKBUSTED"
    end
    if (atBarrel and barrelGone) or (not atBarrel and doorGone) then
        return false, "LOCKBUSTED"
    end
    return true
end

return M
