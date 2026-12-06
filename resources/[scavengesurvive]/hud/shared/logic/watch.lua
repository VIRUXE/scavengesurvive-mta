-- The watch (core/ui/watch.pwn): bearing and clock on a black ellipse bottom-left. Upstream's third row, the radio
-- frequency, is gone: the frequency lives on a radio now, and the radio resource draws its own readout.

-- Ellipse: LD_POOL:ball at x 87, y 338, 108 x 89 units (Normal profile, the 2015 footage). Text rows centred on
-- x 87: bearing (font 2, 0.30/1.50) over time (0.50/2.00), upstream's 358 and 372 moved down 7 units to sit in the
-- middle of the ellipse now that the frequency row under them is gone.
local GEOMETRY = {
    cx = 87,
    cy = 338 + 89 / 2,
    rx = 108 / 2,
    ry = 89 / 2,
    bearingY = 365,
    timeY = 379,
}

-- GTA angles go anti-clockwise; the watch shows a compass bearing.
local function bearing(facingAngle)
    local b = (360 - (facingAngle or 0)) % 360
    return string.format("%.0f DEG", b)
end

local function clock(hour, minute)
    return string.format("%02d:%02d", hour or 0, minute or 0)
end

-- Text colour: white, or upstream RED (0xE85454) while the player is combat-logging.
local function colour(combatLogging)
    if combatLogging then
        return 0xE8, 0x54, 0x54
    end
    return 255, 255, 255
end

return {
    GEOMETRY = GEOMETRY,
    bearing = bearing,
    clock = clock,
    colour = colour,
}
