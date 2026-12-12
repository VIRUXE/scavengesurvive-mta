-- The HUD's meters (the needs of core/char/food.pwn, the toxic cloud's protection and poison, health, breath) and the
-- low-health darkness (core/player/brightness.pwn). The page (web/src/hud) draws each meter as a ten-box slip and
-- shades it by the tone it is sent: every threshold lives here, the page compares nothing (web/src/hud/types.ts).

-- Food and water: from LOW down the character starts to feel it (character's hunger.START), from CRITICAL down HP
-- drains.
local LOW, CRITICAL = 30, 20
-- Health: warn from where it is worth a look, bad from where the screen starts to darken (brightness below).
local HEALTH_WARN, HEALTH_BAD = 60, 40
-- Breath under water, 0..100 of the lungs.
local BREATH_WARN, BREATH_BAD = 50, 25
-- Poison (the character's toxic level, 0..100): shown from POISON_SHOWN up, costs health from POISON_HURTS up
-- (character survival.TOXIC_HURTS).
local POISON_SHOWN, POISON_HURTS = 1, 40
-- Gas gets into the lungs when there is more than GAS_FELT of it around the player (0..1) and the protection is under
-- what a sound Gas Mask gives (PROTECTED, 0..1).
local GAS_FELT, PROTECTED = 0.02, 0.75

-- whether gas is getting into the lungs: there is gas around the player and the protection lets some through
local function exposed(total, breathing)
    return (tonumber(breathing) or 0) > GAS_FELT and (tonumber(total) or 0) < PROTECTED
end

-- "ok", "warn" or "bad": value below bad is bad, below warn is warn
local function below(value, warn, bad)
    value = tonumber(value) or 100
    if value < bad then
        return "bad"
    elseif value < warn then
        return "warn"
    end
    return "ok"
end

-- The tone of each meter (web/src/hud/types.ts MeterView). value is the meter's own 0..100 (protection: its 0..1
-- total); gas: bars.exposed for the protection meter.
local function tone(id, value, gas)
    if id == "health" then
        return below(value, HEALTH_WARN, HEALTH_BAD)
    elseif id == "food" or id == "water" then
        return below(value, LOW, CRITICAL)
    elseif id == "breath" then
        return below(value, BREATH_WARN, BREATH_BAD)
    elseif id == "protection" then
        return gas and "bad" or "ok"
    elseif id == "poison" then
        return (tonumber(value) or 0) >= POISON_HURTS and "bad" or "warn"
    end
    return "ok"
end

-- value / max, held to 0..1
local function fill(value, max)
    if not max or max <= 0 then
        return 0
    end
    return math.max(0, math.min(1, (value or 0) / max))
end

-- Alpha of the black full-screen box for a health value: dark below 40 hp, (40 - hp) * 4.4 capped at 255.
local function brightness(hp)
    hp = tonumber(hp) or 100
    if hp >= 40 then
        return 0
    end
    return math.min(255, math.floor((40 - hp) * 4.4 + 0.5))
end

-- Upstream fades the overlay 4 per 100 ms towards the target; one step from `current` towards `target`.
local function brightnessStep(current, target)
    if current < target then
        return target
    end
    return math.max(target, current - 4)
end

return {
    LOW = LOW,
    CRITICAL = CRITICAL,
    HEALTH_WARN = HEALTH_WARN,
    HEALTH_BAD = HEALTH_BAD,
    BREATH_WARN = BREATH_WARN,
    BREATH_BAD = BREATH_BAD,
    POISON_SHOWN = POISON_SHOWN,
    POISON_HURTS = POISON_HURTS,
    GAS_FELT = GAS_FELT,
    PROTECTED = PROTECTED,
    exposed = exposed,
    tone = tone,
    fill = fill,
    brightness = brightness,
    brightnessStep = brightnessStep,
}
