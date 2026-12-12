-- server-local (triggered and handled on one side, or between resources)
addEvent("itemCreated", false)
addEvent("itemMoved", false)
addEvent("mainsLeverChanged", false) -- power: a lever pulled (site id, on), or (nil, nil) for every site's feed
addEvent("itemHolstered", false) -- a held item put on the holster (tutorial tip)
addEvent("itemPickupAttempted", false) -- cancellable: anticheat vetoes the pickup of a hacker trap
addEvent("itemDestroyed", false)
addEvent("itemUseAttempted", false)
addEvent("characterSpawned", false)
addEvent("characterDied", false)
addEvent("characterItemsDropped", false)
addEvent("workbenchRecipeMissed", false)
addEvent("lootContainerStocked", false) -- from loot: a snack machine restocked
-- a staff* export or destroyWorldItemsNear given a token is done: (token, ok, code, payload), source resourceRoot
addEvent("itemStaffOpFinished", false)

-- client to server (handlers registered with net.handler)
addEvent("itemPickupRequested", true)
addEvent("itemBagOpenRequested", true)
addEvent("itemLongPickupRequested", true)
addEvent("itemDropRequested", true)
addEvent("itemDropSpotChosen", true)
addEvent("itemDropPoseChecked", true)
addEvent("itemGiveRequested", true)
addEvent("itemPutAwayRequested", true)
addEvent("itemTakeRequested", true)
addEvent("inventoryOpenRequested", true)
addEvent("itemUseRequested", true)
addEvent("itemReloadRequested", true)
addEvent("itemUnloadRequested", true)
addEvent("itemWearRequested", true)
addEvent("itemUnwearRequested", true)
addEvent("gogglesToggleRequested", true)
addEvent("flashlightToggleRequested", true) -- the goggles key with a Flashlight in the hand
addEvent("containerPickupRequested", true)
addEvent("itemContainerMoveRequested", true)
addEvent("combineRequested", true)
addEvent("trunkCloseRequested", true)
addEvent("treatmentCancelRequested", true)
addEvent("noteWritten", true)
addEvent("noteTearRequested", true)
addEvent("keyRenamed", true)
addEvent("comboPadlockActed", true)
addEvent("signEditRequested", true)
addEvent("signTextSubmitted", true)
addEvent("bodyInspectRequested", true)
addEvent("fishCastRequested", true)
addEvent("fishCancelRequested", true)
addEvent("potInspectRequested", true)
addEvent("machineMenuRequested", true)
addEvent("machineHoldReleased", true)
addEvent("machineStartRequested", true)
addEvent("floodLightActionRequested", true) -- the interaction chooser at a Flood Light: "toggle" or "battery"
addEvent("cordPlugRequested", true) -- an Extension Cord in hand at a mains inlet (power): the site id
addEvent("cordUnplugRequested", true) -- the chooser at a plugged cord's box or Generator: the cord's item id
addEvent("parachuteSpent", true)
addEvent("heldItemThrown", true) -- a Grenade, Tear Gas, Molotov or Remote Bomb in hand thrown: the GTA weapon id
addEvent("vendingGlassHit", true)
addEvent("itemGroundMeasured", true)
addEvent("radioSettingChanged", true) -- handled by radio: the inventory row's Turn on/off of a carried radio
addEvent("webviewPageReported", true) -- handled by lib: the web inventory page started, or an error of it (lib webview)

-- server to client / client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("inventorySynced", true)
addEvent("blastAnnounced", true) -- explosives: a charge goes off here in a moment, with its item damage (blastShare)
addEvent("heldItemChanged", true)
addEvent("inventoryOpened", true)
addEvent("toastShown", true)
-- the web inventory page talking to Lua (lib webview): raised by the browser, handled on it
addEvent("webuiMessageSent", false)
-- the web inventory (client/webinventory.lua), for the tutorial: it opened (a bag worn: true), it closed, and the
-- player chose an item's action on it
addEvent("webInventoryOpened", false)
addEvent("webInventoryClosed", false)
addEvent("webInventoryItemActed", false)
addEvent("knockedOut", true) -- from character: the web inventory closes on a knock-out
addEvent("itemDropSpotRequested", true)
addEvent("itemDropPoseRequested", true)
addEvent("vendingGlassBroken", true)
addEvent("vehicleHoldStarted", true)
addEvent("itemHoldTargetsShown", true)
addEvent("itemHoldTargetsCleared", true)
addEvent("holdActionCancelRequested", true)
addEvent("clothesChangeStarted", true)
addEvent("clothesChangeStopped", true)
addEvent("treatmentStarted", true)
addEvent("treatmentStopped", true)
addEvent("noteOpened", true)
addEvent("comboPadlockOpened", true)
addEvent("comboPadlockChanged", true)
addEvent("signEditOpened", true)
addEvent("bodyInspected", true)
addEvent("fishingStarted", true)
addEvent("fishingStopped", true)
addEvent("potInspected", true)
addEvent("lockerToggled", true)
addEvent("machineMenuShown", true)
addEvent("machineRefuelStarted", true)
addEvent("machineRefuelStopped", true)
addEvent("fireworkLaunched", true)
addEvent("bagTearStarted", true) -- source the player tearing a sealed bag open: the bag's item id, how long it takes
addEvent("bagSpilled", true) -- the bag's item id and the ids of the items that came out of it
addEvent("customModelsChanged", false) -- fired by the model resources on every client
addEvent("uiListActionSelected", false)
addEvent("uiListClosed", false)
addEvent("characterStatsSynced", true)
