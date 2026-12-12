-- client to server (handlers registered with net.handler)
addEvent("buildingInteractRequested", true)
addEvent("defenceBuildRequested", true)
addEvent("defenceAdjustRequested", true)
addEvent("keypadSubmitted", true)
addEvent("keypadInstallRequested", true)
addEvent("holdActionCancelRequested", true)
addEvent("deviceHackRequested", true)
addEvent("itemTweakRequested", true)
addEvent("vehicleKeypadSetupSubmitted", true)
addEvent("vehicleKeypadSubmitted", true)

-- server to client / client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("keypadOpened", true)
addEvent("keypadClosed", true)
addEvent("vehicleKeypadOpened", true)
addEvent("keypadHackStarted", true)
addEvent("keypadHackEnded", true)
addEvent("doorStateChanged", true)
addEvent("toastShown", true)
addEvent("vehicleHoldStarted", true)
addEvent("itemHoldTargetsShown", true)
addEvent("itemHoldTargetsCleared", true)
addEvent("itemTweakStarted", true)
addEvent("itemTweakUpdated", true)
addEvent("itemTweakFinished", true)

-- server-local
addEvent("characterDied", false)

addEvent("defenceRemovalSpotChosen", true)
