-- Sustained packet loss (shared/logic/packetloss.lua): every player with a character is sampled every 2 s, and a
-- high average over the window logs anticheat.packetLossHigh and goes to staff in game and to Discord #staff.
local SAMPLE_MS = 2000

return function(logic, log)
    local tracker = logic.new()

    setTimer(function()
        local now = getRealTime().timestamp
        for _, player in ipairs(getElementsByType("player")) do
            if exports.character:getCharacterId(player) then
                local stats = getNetworkStats(player)
                local summary = stats and tracker.add(getPlayerSerial(player), stats.packetlossLastSecond, now)
                if summary then
                    local ping = getPlayerPing(player)
                    local name = getPlayerName(player):gsub("#%x%x%x%x%x%x", "")
                    log.event("anticheat.packetLossHigh", {
                        player = player,
                        loss_avg = math.floor(summary.average * 10 + 0.5) / 10,
                        loss_peak = math.floor(summary.peak * 10 + 0.5) / 10,
                        bursts = summary.bursts,
                        samples = summary.samples,
                        loss_total = math.floor((stats.packetlossTotal or 0) * 10 + 0.5) / 10,
                        ping = ping,
                    }, "warn")
                    exports.staff:notifyStaff(1, logic.staffText(name, summary, ping))
                    if getResourceFromName("discordchat") then
                        pcall(function()
                            exports.discordchat:sendStaffLog(logic.alertText(name, summary, ping))
                        end)
                    end
                end
            end
        end
    end, SAMPLE_MS, 0)

    addEventHandler("onPlayerQuit", root, function()
        tracker.forget(getPlayerSerial(source))
    end)
end
