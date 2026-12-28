-- server-local (between resources)
addEvent("globalChatSent", false)
addEvent("discordMembersQueried", false)
addEvent("discordMembersReturned", false)
addEvent("playerJoinAnnounced", false) -- player, language code: raised by auth once the language is known
addEvent("vehicleRefillSpawned", false) -- triggered by vehicles when the refill tick adds a vehicle
addEvent("onDiscordPacket", false) -- triggered by the third-party discord resource, name is theirs

addEvent("lootSpawned", false) -- successful scarcity-budget loot placements
-- server-local: a bug.posted / bug.reply / bug.tagged packet from the Discord issues forum (staff handles it)
addEvent("discordBugPacketReceived", false)
-- server-local: a shot.take / shot.players packet of the staff channel's /screenshot (staff handles it)
addEvent("discordShotPacketReceived", false)
