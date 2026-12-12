-- The watch (core/ui/watch.pwn): the game time on the HUD strip, written in red pencil while the player is in a
-- combat window (the page draws it; main.lua sends the clock text and the combat flag). Upstream's bearing row went
-- with the dx watch, and its radio frequency row lives on the radio's own readout.

local function clock(hour, minute)
    return string.format("%02d:%02d", hour or 0, minute or 0)
end

return {
    clock = clock,
}
