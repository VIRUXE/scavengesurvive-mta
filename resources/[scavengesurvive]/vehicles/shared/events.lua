-- server-local (triggered and handled on one side, or between resources)
addEvent("vehiclesSpawned", false)
addEvent("vehicleRefillSpawned", false)
addEvent("vehicleTransientSpawned", false) -- a spawnTransientVehicle vehicle exists (source); arg: its owner
addEvent("vehicleRescued", false) -- under-map rescue, or the road-node snap put back (anticheat)
addEvent("characterLeft", false) -- character's: a player quit, maybe seated (server/dropseat.lua keeps it)
addEvent("characterSpawned", false) -- character's: back in the game (server/dropseat.lua seats them again)
addEvent("itemDestroyed", false) -- triggered when a held item is used up here (a kit, a part), as items/crafting do
addEvent("itemCreated", false) -- triggered when a key is cut

-- client to server (handlers registered with net.handler)
addEvent("engineToggleRequested", true)
addEvent("accessoryToggleRequested", true)
addEvent("lightsToggleRequested", true)
addEvent("lockToggleRequested", true)
addEvent("handbrakeToggleRequested", true)
addEvent("vehicleInteractRequested", true)
addEvent("vehicleBatteryRequested", true)
addEvent("vehicleBayMenuRequested", true)
addEvent("vehicleBayActionRequested", true)
addEvent("vehiclePartRemoveRequested", true)
addEvent("fuelPumpInteractRequested", true)
addEvent("jetNozzleTakeRequested", true) -- a jet fuel pump's nozzle off the pump (server/jetpumps.lua); arg: site id
addEvent("jetNozzleHangUpRequested", true) -- and back on it
addEvent("holdActionCancelRequested", true)
addEvent("trunkCloseRequested", true)
addEvent("gloveboxOpenRequested", true)
addEvent("trailerDoorToggleRequested", true)
addEvent("vehicleKeypadSetupSubmitted", true)
addEvent("vehicleKeypadSubmitted", true)
addEvent("carmourAttachRequested", true)
addEvent("weldTorchGrabRequested", true)
addEvent("weldTorchStowRequested", true)
addEvent("weldCylinderHookRequested", true)
addEvent("vehicleTowActionRequested", true) -- the list's "Remove tow bar" / "Untie rope" (server/towing.lua)
addEvent("vehiclePushRequested", true) -- the list's "Push" at a vehicle's front or rear (server/push.lua)
addEvent("vehiclePushEnded", true) -- "Stop pushing", or the pusher walked off
addEvent("vehicleGhostsRequested", true) -- client/ghosts.lua started: send this player's ghosts (server/ghosts.lua)
addEvent("vehicleBlastReported", true) -- client/blasts.lua: who last hurt a vehicle that blew up
addEvent("vehicleFloorHeld", true) -- client/floorhold.lua: an empty vehicle held until its floor loaded (logged)

-- server to client / client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("vehicleHoldStarted", true)
addEvent("vehicleHoldStopped", true)
addEvent("vehicleBayMenuShown", true)
addEvent("vehicleWheelInstalled", true)
addEvent("lugnutsStarted", true)
addEvent("lugnutTurnRequested", true)
addEvent("lugnutTurned", true)
addEvent("toastShown", true)
addEvent("overheatChanged", true)
addEvent("overheatEnded", true)
addEvent("trailerHitchOrdered", true)
addEvent("trailerHitchHintChanged", true)
addEvent("lightsFlickered", true) -- hud's dashboard: the lights were asked for on a dead battery
addEvent("engineCranked", true) -- hud's dashboard: the driver turned the key, false or why it did not start
addEvent("engineStalled", true) -- hud's dashboard: the engine died under the driver
addEvent("engineHintShown", true) -- why the driver's start was refused (args: why, repair tool), or a word of advice
addEvent("vehicleKeypadOpened", true)
addEvent("keypadClosed", true)
addEvent("weldStarted", true)
addEvent("grindStarted", true)
addEvent("vehicleRopeTieStarted", true) -- a Rope is tied to this hitch, its other end not yet (false: given up)
addEvent("customModelsChanged", false) -- fired by the model resources on every client (the tow bar's model)
addEvent("rotorSpeedRestored", true) -- restart handoff: a helicopter back in flight (source); arg: speed
addEvent("vehiclePushStarted", true) -- the push was allowed (source: the vehicle); args: top speed m/s, +1/-1
addEvent("vehiclePushStopped", true) -- the push is over (source: the player)
addEvent("vehicleGhostsChanged", true) -- the lost-vehicle ghosts this player sees (server/ghosts.lua)
addEvent("vehicleSpotsChanged", true) -- vehicle spawn points around a dev-level staff member on duty (server/overlay.lua)
-- the ignition (server/ignition.lua, client/ignition.lua)
addEvent("ignitionWorkRequested", true) -- client to server: the choice made ("wires", "bust", "start", "restore")
addEvent("ignitionChoiceAsked", true) -- server to client: the options, on the vehicle
addEvent("uiListActionSelected", false) -- local, from the ui kit
addEvent("ignitionKeyKnown", true) -- server to the driver, on the vehicle: whether they carry its key (hud dashboard)
