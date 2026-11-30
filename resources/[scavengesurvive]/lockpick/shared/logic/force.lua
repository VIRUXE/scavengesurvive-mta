-- Forcing a lock with a Screwdriver (lockpick/server/main.lua, client/force.lua): the blade is driven into the
-- keyway with timed blows, then twisted until the lock gives.
--   * Driving: a marker runs to and fro along a bar; a blow lands as hard as the marker is near the middle. A blow at
--     either end glances off: nothing gained, the tip worn.
--   * Twisting: holding the button winds torque on, letting go eases it. The lock gives while the torque sits in a
--     band that wanders; well above the band the blade cams out of the slot, which loses ground and wears the tip.
-- `level` is how stubborn the lock is, 1 (a factory door lock) to 4.
local M = {}

M.RISE = 0.9 -- torque a second while the button is held (0..1)
M.FALL = 1.3 -- and lost a second once it is let go
M.CAM_OUT = 0.14 -- torque this far above the band slips the blade out
M.CAM_LOSS_MS = 700 -- twisting lost to a slip
M.REPORT_MS = 100 -- how often the client says where the torque is
M.MAX_STEP_MS = 220 -- the most twisting one report can count
M.WEAR_MAX = 10 -- what a Screwdriver's tip takes: a lock forced costs 1, a slip half
M.DEPTH = { sweet = 0.34, good = 0.18, weak = 0.07, slip = 0 }

function M.params(level, skill)
    level = math.max(1, math.min(4, tonumber(level) or 1))
    skill = math.max(0, math.min(1, tonumber(skill) or 0))
    local k = (level - 1) / 3
    local sweet = 0.15 - 0.06 * k + 0.04 * skill
    return {
        periodMs = 1050 - 330 * k,
        sweet = sweet,
        good = sweet * 2.2,
        twistMs = 2400 + 2400 * k,
        zone = 0.17 - 0.07 * k + 0.04 * skill,
        drift = 0.20 + 0.30 * k,
    }
end

-- where the marker is, 0..1, `t` ms into the driving
function M.marker(t, p)
    local phase = (t % p.periodMs) / p.periodMs
    return phase < 0.5 and phase * 2 or (1 - phase) * 2
end

-- "sweet", "good", "weak" or "slip" for a blow with the marker at `pos`
function M.strike(pos, p)
    local off = math.abs(pos - 0.5) * 2
    if off <= p.sweet then
        return "sweet"
    elseif off <= p.good then
        return "good"
    elseif off <= 0.78 then
        return "weak"
    end
    return "slip"
end

-- the middle of the band, 0..1, `t` ms into the twisting; phase is 0..1 and differs from one try to the next
function M.zoneCentre(t, p, phase)
    local turn = 2 * math.pi
    local at = t / 1000 * p.drift
    return 0.5 + 0.26 * math.sin(turn * (at + phase)) + 0.07 * math.sin(turn * (at * 2.7 + phase * 3))
end

-- "in", "under", "over" or "cam" (the blade slips out)
function M.twist(torque, t, p, phase)
    local centre = M.zoneCentre(t, p, phase)
    if torque > centre + p.zone + M.CAM_OUT then
        return "cam"
    elseif torque > centre + p.zone then
        return "over"
    elseif torque < centre - p.zone then
        return "under"
    end
    return "in"
end

return M
