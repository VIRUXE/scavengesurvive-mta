-- client to server (handler registered with net.handler)
addEvent("windRequested", true) -- a (re)started client asks for the wind as it blows now
-- server to client
addEvent("windChanged", true) -- heading (degrees the wind blows towards), strength, heading rate (degrees a second)
