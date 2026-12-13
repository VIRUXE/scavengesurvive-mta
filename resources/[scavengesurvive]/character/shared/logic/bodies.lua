-- The body a death leaves behind (upstream player/death.pwn CreateGravestone + item/torso.pwn, #139): a Torso item
-- whose data carries the character's name, the coroner's line for how they died and when, and whether a knife
-- can still take meat from it.
local M = {}

-- upstream death.pwn's deathreasonstring by the cause the port reports (weapons: wound.killCause; the survival
-- tick: survival.deathCause; onPlayerWasted: drowned / fall / burned). The body keeps the English line; whoever
-- inspects it reads it in their own language (items/client/text.lua).
-- lang:begin
M.REASONS = {
    beaten = "character.body.beaten",
    knife = "character.body.knife",
    sword = "character.body.sword",
    chainsaw = "character.body.chainsaw",
    explosion = "character.body.explosion",
    burned = "character.body.burned",
    shot = "character.body.shot",
    sprayed = "character.body.sprayed",
    goggles = "character.body.goggles",
    camera = "character.body.camera",
    drowned = "character.body.drowned",
    fall = "character.body.fall",
    bleeding = "character.body.bleeding",
    starvation = "character.body.starved", -- not upstream, which had no line for it
    toxic = "character.body.toxic", -- the port's toxic cloud
    drugs = "character.body.injectedAir", -- survival.deathCause's "drugs", the Air drug
}
M.KILLED = "character.body.bleeding" -- upstream's default for a death at another player's hands
M.UNKNOWN = "character.body.unknown"
-- lang:end

function M.reason(cause, byPlayer)
    local r = M.REASONS[string.lower(tostring(cause or ""))]
    if r then
        return r
    end
    return byPlayer and M.KILLED or M.UNKNOWN
end

-- the Torso item's data: name, reason, the death's unix time, harvest = 1 while a knife can still take meat
function M.data(name, reason, now)
    return { name = tostring(name or ""), reason = tostring(reason or M.UNKNOWN), at = now or 0, harvest = 1 }
end

return M
