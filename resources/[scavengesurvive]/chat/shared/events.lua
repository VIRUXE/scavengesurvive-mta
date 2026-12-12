-- server-local (between resources)
addEvent("characterSpawned", false)
addEvent("playerLoggedOut", false)
addEvent("playerJoinAnnounced", false) -- player, language code: raised by auth once the language is known
addEvent("globalChatSent", false) -- the relay text and the player's original message
addEvent("discordMembersQueried", false) -- to discordchat: request id, username prefix
addEvent("discordMembersReturned", false) -- from discordchat: request id, usernames
addEvent("chatTextTranslated", false) -- the answer to the translateText export: token, ok, source, t
addEvent("staffAccessChanged", false) -- staff: source's level or duty changed, so the commands they can use did
addEvent("chatClearRequested", false) -- staff's /clearchat
-- client to server (handlers registered with net.handler)
addEvent("chatModeRequested", true)
addEvent("chatModeQueried", true) -- the client started (or chat restarted): send it the current mode and commands
addEvent("chatDiscordMembersRequested", true) -- username prefix typed in global chat
addEvent("chatLineSubmitted", true) -- a line typed in the web chat: text
addEvent("chatCommandIssued", true) -- a /command typed in the web chat: name, arguments, whether a client handler ran
addEvent("webviewPageReported", true) -- lib webview: the page started, or an error in it
-- server to client
addEvent("chatVoiceBlocked", true)
addEvent("chatModeChanged", true) -- the player's chat mode (0 local, 1 global, 2 radio, 3 admin), on change and spawn
addEvent("voiceAudienceChanged", true) -- how many hear the talking player, sent to them when it changes
addEvent("helpOpened", true) -- the /help window (client/help.lua)
addEvent("chatTipSent", true) -- index of the rotating tip to show (client/help.lua)
addEvent("chatLineSent", true) -- a spoken line: { id, mode, name, text, freq, colour, tag, dist, note }
addEvent("chatHistorySent", true) -- the last global lines, to a player who joined: a list of such lines
addEvent("chatLineTranslated", true) -- a line's translation for this reader: line id, text, source language code
addEvent("chatCommandsListed", true) -- the slash commands this player can use now, and whether they are staff
addEvent("chatDiscordMembersSent", true) -- username prefix and up to six matching names
addEvent("chatCleared", true) -- staff cleared everyone's chat
addEvent("chatMotdSent", true) -- the message of the day: text (on joining, and /motd)
addEvent("radioStateChanged", true) -- radio's: the local player's active radio (on, frequency), for the radio tab
addEvent("radioRefused", true) -- a radio devices.TEXT key and its number (the radio client shows it): /r refused
-- client-local
addEvent("uiDialogResponded", false)
addEvent("webuiMessageSent", false) -- lib webview: a message from the chat page
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
