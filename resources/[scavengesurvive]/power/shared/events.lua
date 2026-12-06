-- client to server (handlers registered with net.handler)
addEvent("mainsLeverPulled", true)
addEvent("mainsStateRequested", true)

-- server to client
addEvent("mainsStateChanged", true)

-- client-local: fired by the model resources on every client
addEvent("customModelsChanged", false)

-- server-local: a lever was pulled (site id, on), or every site wants its feed worked out again (nil, nil); items
-- (server/generators.lua) handles it
addEvent("mainsLeverChanged", false)

-- server-local: a site went lit or dark (site id, lit); cinema (server/main.lua) stops a projector that lost its power
addEvent("mainsLitChanged", false)
