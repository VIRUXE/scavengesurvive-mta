-- Pure helpers of the game log writer: the batch size and the retry backoff. No MTA calls; server/main.lua owns the
-- buffer and the database call.
local BATCH_SIZE = 500
local BACKOFF_START_S = 2
local BACKOFF_MAX_S = 60

-- 2 s, 4 s, 8 s ... capped at 60 s
local function nextBackoff(previous)
    if not previous or previous <= 0 then
        return BACKOFF_START_S
    end
    return math.min(BACKOFF_MAX_S, previous * 2)
end

return {
    BATCH_SIZE = BATCH_SIZE,
    BACKOFF_START_S = BACKOFF_START_S,
    BACKOFF_MAX_S = BACKOFF_MAX_S,
    nextBackoff = nextBackoff,
}
