-- server-local (triggered and handled on one side, or between resources)
addEvent("characterSpawned", false)
addEvent("tutorialCharacterDied", false) -- from character: the tutorial character would have died
addEvent("itemCreated", false)
addEvent("itemMoved", false)
addEvent("itemHolstered", false)
addEvent("characterItemsDropped", false)
addEvent("playerLoggedOut", false)
addEvent("vehicleTransientSpawned", false)

-- client to server (handlers registered with net.handler)
addEvent("tutorialStateRequested", true) -- the client script started: is this player in the tutorial?
addEvent("tutorialRoomReady", true) -- client streamed the room and hit its floor
addEvent("webviewPageReported", true) -- lib webview: the tutorial card's page started, or an error in it

-- client-local
addEvent("webuiMessageSent", false) -- lib webview: a message from the tutorial card's page

-- server to client / client-local
addEvent("tutorialCompleted", true)
addEvent("tutorialRoomPrepare", true)
addEvent("tutorialStarted", true)
addEvent("tutorialEnded", true)
-- the step the player is on: index, hint key, the item the hint names, the progress (engine %, tyres fixed)
addEvent("tutorialStepChanged", true)
addEvent("toastShown", true) -- from vehicles and items: a short code for what just happened or was refused
addEvent("lugnutsStarted", true) -- from vehicles: the lug nut view opened on a wheel
addEvent("vehicleHoldStopped", true) -- from vehicles: the hold action (the lug nut view among them) ended
addEvent("inventoryOpened", true)
addEvent("characterStatsSynced", true) -- from character: hud shows its stock components again (area_name.lua)
addEvent("uiListActionSelected", false)
addEvent("uiListActionsOpened", false)
addEvent("uiListClosed", false)
-- from items: the web inventory opened (a bag worn: true), closed, and an item's action was chosen on it
addEvent("webInventoryOpened", false)
addEvent("webInventoryClosed", false)
addEvent("webInventoryItemActed", false)
