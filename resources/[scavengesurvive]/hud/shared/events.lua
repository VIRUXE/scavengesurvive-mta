-- client to server (handlers registered with net.handler)
addEvent("hudStateRequested", true)
addEvent("characterSkillsRequested", true) -- handled by character: the skill rows, sent again at hud start
addEvent("hudClientErrorReported", true) -- TEMP 2026-11-27
addEvent("itemPickupRequested", true)
addEvent("itemBagOpenRequested", true)
addEvent("itemLongPickupRequested", true)
addEvent("itemDropRequested", true)
addEvent("itemGiveRequested", true)
addEvent("itemUnwearRequested", true)
addEvent("itemPutAwayRequested", true)
addEvent("itemUseRequested", true)
addEvent("inventoryOpenRequested", true)
addEvent("itemReloadRequested", true)
addEvent("itemUnloadRequested", true)
addEvent("engineToggleRequested", true)
addEvent("lightsToggleRequested", true)
addEvent("vehicleInteractRequested", true)
addEvent("vehicleBatteryRequested", true)
addEvent("vehicleBayMenuRequested", true)
addEvent("vehicleBayActionRequested", true)
addEvent("vehicleTowActionRequested", true) -- handled by vehicles (server/towing.lua)
addEvent("vehiclePartRemoveRequested", true)
addEvent("fuelPumpInteractRequested", true)
addEvent("signEditRequested", true) -- handled by items (#136)
addEvent("potInspectRequested", true) -- handled by items (#142)
addEvent("bodyInspectRequested", true) -- handled by items (#139)
addEvent("fishCastRequested", true) -- handled by items (#141)
addEvent("fishCancelRequested", true) -- handled by items (#141)
addEvent("machineMenuRequested", true) -- handled by items (#145)
addEvent("machineHoldReleased", true) -- handled by items (#145)
addEvent("hotwireTipRequested", true) -- the dashboard: the player's first time driving a hotwired vehicle
addEvent("webviewPageReported", true) -- lib webview: the HUD page started, or an error in it

-- client-local
addEvent("webuiMessageSent", false) -- lib webview: a message from the HUD page

-- server to client / client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("vehicleBayMenuShown", true)
addEvent("characterStatsSynced", true)
addEvent("deathScreenShown", true)
addEvent("heldItemChanged", true)
addEvent("chatModeChanged", true) -- sent by chat: the player's chat mode, for the voice indicator
addEvent("chatVoiceBlocked", true)
addEvent("voiceAudienceChanged", true)
addEvent("combatWindowChanged", true)
addEvent("skillGained", true)
addEvent("characterSkillsSynced", true) -- sent by character: the skill bars' rows
addEvent("toastShown", true) -- handled by items: a container the hold cannot lift through a window
addEvent("trailerHitchHintChanged", true) -- sent by vehicles
addEvent("lightsFlickered", true) -- sent by vehicles: lights asked for on a dead battery
addEvent("engineCranked", true) -- sent by vehicles: the driver turned the key, with the reason it did not start
addEvent("engineStalled", true) -- sent by vehicles: the engine died under the driver
addEvent("overheatChanged", true) -- sent by vehicles to an armed vehicle's driver: the weapon's heat and its maximum
addEvent("overheatEnded", true) -- sent by vehicles: that driver left the seat
addEvent("ignitionKeyKnown", true) -- sent by vehicles to the driver: whether they carry the vehicle's key
