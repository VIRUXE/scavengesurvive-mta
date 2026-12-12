-- client to server (handlers registered with net.handler)
addEvent("attachEditSaveRequested", true)
addEvent("attachEditConfigReported", true)

-- server to client
addEvent("attachEditToggled", true)
addEvent("attachEditPreviewChanged", true)
addEvent("attachEditConfigRequested", true)

-- client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
