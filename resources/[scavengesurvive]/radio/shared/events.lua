-- server-local (between resources)
addEvent("characterSpawned", false)
addEvent("playerLoggedOut", false)
addEvent("mainsLitChanged", false) -- power: siteId, lit
addEvent("itemMoved", false) -- items: a radio changed hands or place
addEvent("itemUseAttempted", false) -- items: a held radio's Use opens its panel
-- client to server (handlers registered with net.handler)
addEvent("itemContainerMoveRequested", true) -- items: a move between containers; the mover's radios are read again
addEvent("radioDevicesRequested", true) -- open: bool. Answers with radioDevicesSent
addEvent("radioSettingChanged", true) -- ref, key ("on" | "freq" | "vol" | "ear" | "mem" | "mode"), value
addEvent("radioBatteryMoved", true) -- ref, "install" | "eject"
-- server to client
addEvent("radioDevicesSent", true) -- list of { ref, kind, data, working, code, vehicle, talk, tune }, open: bool
-- the caller's active radio for the HUD: { ref, kind, on, freq, battery, quality } | false
addEvent("radioStateChanged", true)
addEvent("radioClockSent", true) -- the server's clock in seconds and the stations on air: now, { [stationId] = true }
addEvent("radioVoiceHeard", true) -- speaker, quality: how a talking player's radio voice reaches this client
addEvent("radioRefused", true) -- a devices.TEXT key
-- client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("uiDialogResponded", false)
addEvent("uiListActionSelected", false)
