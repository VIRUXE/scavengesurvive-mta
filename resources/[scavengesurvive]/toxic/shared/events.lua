-- client to server (handler registered with net.handler)
addEvent("toxicCloudRequested", true) -- a (re)started client asks for the cloud in the air, if any
addEvent("toxicShelterReported", true) -- a client in the gas: the openness it measures where it stands, 0..1
addEvent("toxicTerrainRequested", true) -- a client asks for the terrain grid: the hash of its cached copy, or false
-- server to client
addEvent("toxicCloudStarted", true) -- cloud plan, its knots (the last window), its age in seconds
addEvent("toxicCloudSteered", true) -- a knot: index, x, y, vx, vy, wind; the cloud's age; endAt (false while none)
addEvent("toxicCloudEnded", true)
addEvent("toxicTerrainSent", true) -- the packed terrain grid (latent), its md5
addEvent("toxicTerrainChanged", true) -- the server built a different grid: its md5
addEvent("characterSkillsSynced", true) -- fired by character: the skill rows (Poison Resistance for the gauge)
addEvent("toxicExposureSynced", true) -- to one player: the gas strength around them, the openness of where they are
