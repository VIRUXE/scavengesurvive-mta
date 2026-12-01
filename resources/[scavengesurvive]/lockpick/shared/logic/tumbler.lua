-- A pin tumbler lock and what a pick does to it (lockpick/server/main.lua keeps the lock, the client only ever
-- hears how a pin feels). The plug is turned by a tension wrench, 0 to MAX_TENSION; each pin is lifted through
-- MAX_NOTCH notches.
--   * Below the lock's tension band nothing binds: every pin is springy and the pins already set fall back, one
--     every `dropMs`.
--   * Inside the band one pin binds, the next in the lock's order. It lifts slowly, clicks as it reaches its shear
--     line and is set by letting go of it there; lifted past it, it is overset and jams until the tension is let off.
--   * Above the band more pins bind than should (they never set), the plug creaks and every notch lifted wears the
--     pick; far above it a binding pin may snap the pick.
--   * A spool pin stops at a false notch (a deeper click) unless the tension sits at the very bottom of the band.
-- A lock is made from its tier and a seed, so one lock is the same lock every time it is tried.
local M = {}

M.MAX_TENSION = 12
M.MAX_NOTCH = 12
M.BIND_MS = 333 -- one notch of a binding pin
M.SPRING_MS = 110 -- one notch of a springy pin
M.SNAP_OVER = 3 -- tension this far above the band can snap the pick on a binding pin
M.SNAP_CHANCE = 0.2
M.WEAR_MAX = 100
M.STRESS_CAP = 25 -- the most one try's grinding takes off a kit, before a snap
M.WEAR = { set = 1, abandoned = 2, overset = 8, snap = 34 }

M.TIERS = {
    { pins = 3, window = 4, band = 5, spools = 0, grip = true }, -- a vehicle's factory lock
    { pins = 4, window = 3, band = 4, spools = 0, grip = true }, -- a padlock, an ordinary crate
    { pins = 5, window = 2, band = 3, spools = 1 }, -- a Locksmith Kit lock
    { pins = 6, window = 1, band = 2, spools = 2 }, -- a weapon crate, a sports car's barrel
    { pins = 7, window = 1, band = 2, spools = 3 },
}

-- skill levels as character/shared/logic/skills.lua names them: Novice, Adequate, Intermediate, Experienced, Master
local SKILL = {
    { below = 0.1, band = 0, window = 0, stress = 1.0, dropMs = 900 },
    { below = 0.2, band = 0, window = 0, stress = 0.9, dropMs = 1000 },
    { below = 0.33, band = 1, window = 0, stress = 0.8, dropMs = 1100 },
    { below = 0.66, band = 1, window = 1, stress = 0.7, dropMs = 1300 },
    { below = 2, band = 2, window = 1, stress = 0.6, dropMs = 1600, tint = true },
}

-- Park-Miller, on doubles: the same numbers on the server whatever its build
local function rng(seed)
    local state = math.floor(tonumber(seed) or 1) % 2147483647
    if state <= 0 then
        state = state + 2147483646
    end
    return function(low, high)
        state = (state * 16807) % 2147483647
        return low + state % (high - low + 1)
    end
end

function M.tier(tier)
    tier = math.floor(tonumber(tier) or 1)
    return M.TIERS[math.max(1, math.min(#M.TIERS, tier))]
end

-- { pins, order = { pin, ... }, setNotch = { [pin] }, falseNotch = { [pin] (spools only) }, window, lo, hi }
function M.generate(tier, seed)
    local def = M.tier(tier)
    local roll = rng(seed)
    -- grip: a simple lock tells the hand whether the wrench is too loose, holding or too tight
    local lock = { pins = def.pins, window = def.window, grip = def.grip, order = {}, setNotch = {}, falseNotch = {} }
    for pin = 1, def.pins do
        lock.order[pin] = pin
    end
    for index = def.pins, 2, -1 do
        local other = roll(1, index)
        lock.order[index], lock.order[other] = lock.order[other], lock.order[index]
    end
    for pin = 1, def.pins do
        lock.setNotch[pin] = roll(4, M.MAX_NOTCH - def.window - 1)
    end
    lock.lo = roll(2, M.MAX_TENSION - def.band - 3)
    lock.hi = lock.lo + def.band - 1
    -- the spools sit late in the order, where a hand that has grown confident meets them
    for index = def.pins, def.pins - def.spools + 1, -1 do
        local pin = lock.order[index]
        lock.falseNotch[pin] = lock.setNotch[pin] - roll(2, 3)
    end
    return lock
end

-- What the hand and the tool change: skill is 0..1, tool "manual" or "electronic".
function M.modsFor(skill, tool)
    skill = tonumber(skill) or 0
    local row = SKILL[#SKILL]
    for _, candidate in ipairs(SKILL) do
        if skill < candidate.below then
            row = candidate
            break
        end
    end
    local electronic = tool == "electronic"
    return {
        band = row.band,
        window = row.window,
        stress = electronic and 0 or row.stress,
        dropMs = row.dropMs,
        tint = row.tint or electronic,
        assisted = electronic, -- tension held for the player, the binding pin shown, no snap
    }
end

function M.newState()
    return {
        tension = 0,
        set = {},
        overset = {},
        setOrder = {},
        stress = 0,
        lift = nil,
        moves = 0,
        oversets = 0,
        drops = 0,
    }
end

-- the band as this hand feels it: skill widens it upward, where a clumsy hand errs
function M.band(lock, mods)
    return lock.lo, lock.hi + (mods.band or 0)
end

local function nextBinding(lock, state)
    for _, pin in ipairs(lock.order) do
        if not state.set[pin] then
            return pin
        end
    end
    return nil
end

-- "bind" (true or false binding), "spring" or "solid" for a pin under the current tension
function M.feel(lock, state, pin, mods)
    if state.set[pin] or state.overset[pin] then
        return "solid"
    end
    local lo, hi = M.band(lock, mods)
    if state.tension < lo then
        return "spring"
    end
    local extra = math.max(0, state.tension - hi)
    for _, candidate in ipairs(lock.order) do
        if not state.set[candidate] then
            if candidate == pin then
                return "bind"
            end
            if extra <= 0 then
                return "spring"
            end
            extra = extra - 1
        end
    end
    return "spring"
end

function M.bindingPin(lock, state, mods)
    local lo = M.band(lock, mods)
    if state.tension < lo then
        return nil
    end
    return nextBinding(lock, state)
end

-- how the wrench sits, for a lock simple enough to tell: "low", "ok", "high"; nil for one that does not
function M.grip(lock, state, mods)
    if not lock.grip then
        return nil
    end
    local lo, hi = M.band(lock, mods)
    if state.tension < lo then
        return "low"
    end
    return state.tension > hi and "high" or "ok"
end

function M.opened(lock, state)
    return #state.setOrder >= lock.pins
end

function M.setTension(lock, state, tension, mods)
    tension = math.max(0, math.min(M.MAX_TENSION, math.floor(tension)))
    state.tension = tension
    local lo = M.band(lock, mods)
    local freed = false
    if tension < lo then
        for pin in pairs(state.overset) do
            state.overset[pin] = nil
            freed = true
        end
    end
    return freed
end

-- One pin set earlier falls back when the tension is under the band; call it every mods.dropMs. Returns the pin.
function M.drop(lock, state, mods)
    local lo = M.band(lock, mods)
    if state.tension >= lo or #state.setOrder == 0 then
        return nil
    end
    local pin = table.remove(state.setOrder)
    state.set[pin] = nil
    state.drops = state.drops + 1
    return pin
end

-- Lifts `pin` one notch. random() is 0..1. Returns the feel and the notch the pin is at:
-- "spring", "bind", "click" (at the shear line), "false" (a spool's false notch: it goes no further),
-- "overset", "solid", "snap".
function M.lift(lock, state, pin, mods, random)
    local feel = M.feel(lock, state, pin, mods)
    if feel == "solid" then
        state.lift = nil
        return "solid", 0
    end
    local lift = state.lift
    if not lift or lift.pin ~= pin then
        lift = { pin = pin, notch = 0 }
        state.lift = lift
    end
    if lift.notch >= M.MAX_NOTCH then
        return feel, lift.notch
    end
    state.moves = state.moves + 1
    local lo, hi = M.band(lock, mods)
    local binding = feel == "bind"
    local real = binding and pin == nextBinding(lock, state)
    if binding and state.tension > hi then
        -- grinding against too much tension wears the pick, up to STRESS_CAP in one try
        if state.stress < M.STRESS_CAP then
            state.stress = state.stress + (state.tension - hi) * 0.5 * (mods.stress or 1)
        end
        if
            not mods.assisted
            and state.tension >= hi + M.SNAP_OVER
            and (random and random() or math.random()) < M.SNAP_CHANCE
        then
            state.lift = nil
            return "snap", lift.notch
        end
    end
    local falseNotch = lock.falseNotch[pin]
    local ledge = real and falseNotch and state.tension > lo
    if ledge and lift.notch == falseNotch then
        -- held on the spool's ledge: only a wrench eased to the bottom of the band lets it past
        return "false", lift.notch
    end
    lift.notch = lift.notch + 1
    if not real then
        return feel, lift.notch
    end
    local first = lock.setNotch[pin]
    local last = first + lock.window + (mods.window or 0) - 1
    if lift.notch == first then
        return "click", lift.notch
    elseif lift.notch > last then
        state.overset[pin] = true
        state.oversets = state.oversets + 1
        state.stress = state.stress + M.WEAR.overset * (mods.stress or 1)
        state.lift = nil
        return "overset", lift.notch
    elseif ledge and lift.notch == falseNotch then
        return "false", lift.notch
    end
    return "bind", lift.notch
end

-- Lets go of the pin being lifted: "set" when it is the binding pin at its shear line, else "fall".
function M.release(lock, state, mods)
    local lift = state.lift
    state.lift = nil
    if not lift then
        return "fall", nil
    end
    local pin = lift.pin
    if state.set[pin] or state.overset[pin] or M.feel(lock, state, pin, mods) ~= "bind" then
        return "fall", pin
    end
    if pin ~= nextBinding(lock, state) then
        return "fall", pin
    end
    local first = lock.setNotch[pin]
    local last = first + lock.window + (mods.window or 0) - 1
    if lift.notch >= first and lift.notch <= last then
        state.set[pin] = true
        state.setOrder[#state.setOrder + 1] = pin
        state.stress = state.stress + M.WEAR.set * (mods.stress or 1)
        return "set", pin
    end
    return "fall", pin
end

-- milliseconds one notch of this pin takes, by how it feels
function M.stepMs(feel)
    return feel == "spring" and M.SPRING_MS or M.BIND_MS
end

-- the tension an Electronic kit holds for its user: the bottom of the band, where a spool passes too
function M.heldTension(lock)
    return lock.lo
end

return M
