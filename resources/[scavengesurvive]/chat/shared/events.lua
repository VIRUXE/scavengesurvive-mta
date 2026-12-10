-- server-local (between resources)
addEvent("characterSpawned", false)
addEvent("playerLoggedOut", false)
addEvent("playerJoinAnnounced", false) -- player, language code: raised by auth once the language is known
addEvent("globalChatSent", false)
addEvent("chatTextTranslated", false) -- the answer to the translateText export: token, ok, source, t
-- client to server (handlers registered with net.handler)
addEvent("chatModeRequested", true)
addEvent("chatModeQueried", true) -- the client started (or chat restarted): send it the current mode
-- server to client
addEvent("chatVoiceBlocked", true)
addEvent("chatModeChanged", true) -- the player's chat mode (0 local, 1 global, 2 radio, 3 admin), on change and spawn
addEvent("voiceAudienceChanged", true) -- how many hear the talking player, sent to them when it changes
addEvent("helpOpened", true) -- the /help window (client/help.lua)
addEvent("chatTipSent", true) -- index of the rotating tip to show (client/help.lua)
addEvent("radioRefused", true) -- a radio devices.TEXT key and its number (the radio client shows it): /r refused
-- client-local
addEvent("uiDialogResponded", false)
