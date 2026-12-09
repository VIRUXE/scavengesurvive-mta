-- Sustained packet loss per player: the server samples each player's loss over the last second every few seconds and
-- keeps a sliding window of those samples. A window whose average stays high is a bad connection on the player's
-- side (Wi-Fi, a busy line), which shows in game as rubber-banding and late hits, so staff get one alert with the
-- average, the worst second and the ping, at most once per player per half hour.
local WINDOW_S = 120 -- the average is taken over the last two minutes
local MIN_COVERAGE = 0.75 -- and only once samples cover this much of the window (no alert right after a join)
local THRESHOLD = 10 -- average loss, in percent, that raises an alert
local BURST = 30 -- a sampled second at or above this counts as a burst
local COOLDOWN_S = 1800

local function new(opts)
    opts = opts or {}
    local window = opts.window or WINDOW_S
    local threshold = opts.threshold or THRESHOLD
    local cooldown = opts.cooldown or COOLDOWN_S
    local samples, alertedAt = {}, {}

    local function prune(list, now)
        while list[1] and now - list[1].at >= window do
            table.remove(list, 1)
        end
    end

    local function summarise(list)
        local sum, peak, bursts = 0, 0, 0
        for _, s in ipairs(list) do
            sum = sum + s.loss
            peak = math.max(peak, s.loss)
            if s.loss >= BURST then
                bursts = bursts + 1
            end
        end
        return { average = #list > 0 and sum / #list or 0, peak = peak, bursts = bursts, samples = #list }
    end

    -- loss: percent lost in the last second; now: unix seconds. Returns the window's summary when it should alert.
    local function add(key, loss, now)
        local list = samples[key] or {}
        samples[key] = list
        list[#list + 1] = { at = now, loss = tonumber(loss) or 0 }
        prune(list, now)
        if now - list[1].at < window * MIN_COVERAGE then
            return nil
        end
        local summary = summarise(list)
        if summary.average < threshold then
            return nil
        end
        if alertedAt[key] and now - alertedAt[key] < cooldown then
            return nil
        end
        alertedAt[key] = now
        return summary
    end

    -- the samples go when the player leaves; the cooldown stays, so a reconnect does not alert again at once
    local function forget(key)
        samples[key] = nil
    end

    return { add = add, forget = forget }
end

local function alertText(name, summary, ping)
    return string.format(
        ":signal_strength: **%s** has %d%% packet loss over the last %d minutes (worst second %d%%, %d bursts"
            .. " over %d%%, ping %d ms). Their connection, not the server: expect rubber-banding and late hits.",
        name,
        math.floor(summary.average + 0.5),
        math.floor(WINDOW_S / 60),
        math.floor(summary.peak + 0.5),
        summary.bursts,
        BURST,
        tonumber(ping) or 0
    )
end

local function staffText(name, summary, ping)
    return string.format(
        " >  %s has %d%% packet loss over the last %d minutes (worst %d%%, ping %d ms): their connection",
        name,
        math.floor(summary.average + 0.5),
        math.floor(WINDOW_S / 60),
        math.floor(summary.peak + 0.5),
        tonumber(ping) or 0
    )
end

return { new = new, alertText = alertText, staffText = staffText }
