-- Hotwiring: the loom under a steering column (lockpick/server/main.lua keeps it, client/wires.lua shows it).
-- Among the wires hanging out are the ones that matter: battery (live), ignition, starter, and on a truck a relay
-- that has to be live before the ignition wakes. The rest are decoys: dead ends, grounds that short the battery,
-- and on a sports car the immobiliser's own wire.
--   * battery + relay (trucks): the relay clacks, the pair stays twisted.
--   * battery + ignition: the dash lights, the pair stays twisted (a truck's needs its relay first).
--   * the live bundle + starter, with the dash lit: the engine cranks. That is the hotwire.
--   * battery + starter before the dash is lit: the starter whirrs and nothing fires. Harmless, and it tells which
--     wire the starter's is.
--   * battery + a ground: a short. Sparks, the battery drained, a fuse nearer blowing: FUSES of them end the try.
--   * battery + the immobiliser wire: the alarm.
-- Putting the wiring back is the same loom the other way: the twisted wires come apart starter first, battery last;
-- pulling one out of turn shorts it.
-- A loom is made from its class and a seed, so a vehicle's wires are the same wires every time.
local M = {}

M.FUSES = 3
M.COLOURS = 10 -- distinct insulation colours a client may tint a wire with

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

local function shuffle(list, roll)
    for index = #list, 2, -1 do
        local other = roll(1, index)
        list[index], list[other] = list[other], list[index]
    end
    return list
end

-- { count, role = { [wire] = "battery"|"ignition"|"starter"|"relay"|"ground"|"dead"|"alarm" }, colour = { [wire] } }
function M.generate(wires, decoys, alarm, seed)
    local roll = rng(seed)
    local roles = { "battery", "ignition", "starter" }
    if wires >= 4 then
        roles[#roles + 1] = "relay"
    end
    for index = 1, decoys do
        if alarm and index == 1 then
            roles[#roles + 1] = "alarm"
        else
            roles[#roles + 1] = index % 2 == 0 and "ground" or "dead"
        end
    end
    shuffle(roles, roll)
    local colours = {}
    for colour = 1, M.COLOURS do
        colours[colour] = colour
    end
    shuffle(colours, roll)
    local loom = { count = #roles, role = roles, colour = {} }
    for wire = 1, #roles do
        loom.colour[wire] = colours[wire]
    end
    return loom
end

function M.newState()
    return { joined = {}, dash = false, relay = false, sparks = 0, touches = 0, alarm = false }
end

-- the state of a loom already hotwired, for putting it back
function M.hotwiredState(loom)
    local state = M.newState()
    for wire = 1, loom.count do
        local role = loom.role[wire]
        if role == "battery" or role == "ignition" or role == "starter" or role == "relay" then
            state.joined[wire] = true
        end
    end
    state.dash, state.relay = true, true
    return state
end

local function live(loom, state, wire)
    return loom.role[wire] == "battery" or state.joined[wire] == true
end

local function hasRelay(loom)
    for wire = 1, loom.count do
        if loom.role[wire] == "relay" then
            return true
        end
    end
    return false
end

-- Touches two bare ends together. Returns what happened: "nothing", "relay", "dash", "whirr", "spark", "alarm",
-- "crank" (hotwired) or "fused" (the last fuse went).
function M.touch(loom, state, a, b)
    if a == b or not loom.role[a] or not loom.role[b] then
        return "nothing"
    end
    state.touches = state.touches + 1
    local other
    if live(loom, state, a) and not live(loom, state, b) then
        other = b
    elseif live(loom, state, b) and not live(loom, state, a) then
        other = a
    else
        return "nothing" -- two dead ends, or two wires of the live bundle
    end
    local role = loom.role[other]
    if role == "ground" then
        state.sparks = state.sparks + 1
        return state.sparks >= M.FUSES and "fused" or "spark"
    elseif role == "alarm" then
        state.alarm = true
        return "alarm"
    elseif role == "relay" then
        state.relay = true
        state.joined[other] = true
        state.joined[a], state.joined[b] = true, true
        return "relay"
    elseif role == "ignition" then
        if hasRelay(loom) and not state.relay then
            return "nothing" -- the ignition feed is dead until its relay is live
        end
        state.dash = true
        state.joined[a], state.joined[b] = true, true
        return "dash"
    elseif role == "starter" then
        if state.dash then
            state.joined[a], state.joined[b] = true, true
            return "crank"
        end
        return "whirr"
    end
    return "nothing"
end

-- the order the twisted wires come apart in when the wiring is put back
local PULL = { starter = 1, ignition = 2, relay = 3, battery = 4 }

-- Pulls one wire out of the twisted bundle. Returns "out", "restored" (the last one: the wiring is back),
-- "spark", "fused" or "nothing".
function M.pull(loom, state, wire)
    if not state.joined[wire] then
        return "nothing"
    end
    state.touches = state.touches + 1
    local rank = PULL[loom.role[wire]] or 0
    for other = 1, loom.count do
        if other ~= wire and state.joined[other] and (PULL[loom.role[other]] or 0) < rank then
            state.sparks = state.sparks + 1
            return state.sparks >= M.FUSES and "fused" or "spark"
        end
    end
    state.joined[wire] = nil
    for other = 1, loom.count do
        if state.joined[other] then
            return "out"
        end
    end
    return "restored"
end

-- what a hand of this skill is shown: the wires' true colours from Intermediate, dead ends marked from Experienced.
-- Putting the wiring back, the wires twisted together are named: whoever hotwired it found out which is which.
function M.shown(loom, skill, restoring)
    skill = tonumber(skill) or 0
    local wires = {}
    for wire = 1, loom.count do
        local role = loom.role[wire]
        wires[wire] = {
            colour = skill >= 0.2 and loom.colour[wire] or 0,
            dead = skill >= 0.33 and role == "dead" or false,
            role = restoring and PULL[role] and role or false,
        }
    end
    return wires
end

return M
