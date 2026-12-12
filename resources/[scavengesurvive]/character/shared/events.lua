-- server-local (triggered and handled on one side, or between resources)
addEvent("playerAuthenticated", false)
addEvent("playerLoggedOut", false)
addEvent("characterSpawned", false)
addEvent("characterLeft", false) -- a loaded character's player quit or logged out (vehicles server/dropseat.lua)
addEvent("characterDied", false)
addEvent("characterDeathLogged", false)
addEvent("characterStatsChanged", false)
addEvent("characterItemsDropped", false)
addEvent("tutorialCharacterDied", false) -- the tutorial character would have died; the tutorial resource ends it
addEvent("itemCreated", false) -- items' event, triggered by death.lua for the body (#139)
addEvent("vehicleRescued", false) -- vehicles' event; ground.lua carries a vehicle out with a wedged player

-- client to server (handlers registered with net.handler)
addEvent("respawnRequested", true)
addEvent("characterSkillsRequested", true) -- the client's skill rows, sent again (client/skills.lua)
addEvent("groundSurfaceReported", true)
addEvent("playerJumped", true)
addEvent("playerClimbed", true) -- a wall or ladder climbed, from character's client and world's ladders
addEvent("sitRequested", true)
addEvent("standRequested", true)
addEvent("handsUpRequested", true)
addEvent("aimShoutRequested", true)
addEvent("bloodPoolsRequested", true)

-- server to client / client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("characterStatsSynced", true)
addEvent("deathScreenShown", true)
addEvent("knockedOut", true)
addEvent("combatWindowChanged", true)
addEvent("groundSurfaceRequested", true)
addEvent("characterSkillsSynced", true)
addEvent("skillGained", true)
addEvent("characterNoticeShown", true)
addEvent("drugSkyEnded", true)
addEvent("poseChanged", true)
addEvent("customMovePlayed", true) -- a one-off custom animation (/flipkick) every client plays on that player
addEvent("bloodPoolDropped", true)
addEvent("bloodPoolsSynced", true)
addEvent("bloodPoolsCleared", true)
addEvent("uiListActionSelected", false)
addEvent("customModelsChanged", false) -- fired by the model resources on every client
