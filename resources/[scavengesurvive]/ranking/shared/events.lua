-- client to server (handler registered with net.handler in server/main.lua)
addEvent("rankingRequested", true)

-- server to client
addEvent("rankingSynced", true)

-- local (server): raised by character when a death committed
addEvent("characterDied", false)

-- client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
