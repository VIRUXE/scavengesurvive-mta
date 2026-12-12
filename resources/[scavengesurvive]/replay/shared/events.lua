-- client to server (handlers registered with net.handler)
addEvent("replayStopRequested", true)
addEvent("replaySeekRequested", true)
addEvent("replaySubjectSwitchRequested", true)
addEvent("replayPoseReported", true) -- the recorder's client half: what the server cannot read (anim, aim, move state)

-- weapons' hit report (weapons/server registers it with net.handler): replay listens too, an attack ends a viewer's
-- grace (server/protect.lua)
addEvent("weaponHitReported", true)

-- server to client
addEvent("replaySessionStarted", true)
addEvent("replayGraceStarted", true) -- /replay show: the viewer's grace began; arg: seconds
addEvent("replayChunkReceived", true)
addEvent("replaySessionEnded", true)

-- server-local, raised by character/auth (declared there too; re-adding is harmless)
addEvent("playerLoggedOut", false)
addEvent("characterDied", false)

-- client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
