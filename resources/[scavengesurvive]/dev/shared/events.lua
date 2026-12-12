-- client to server (handlers registered with net.handler)
addEvent("devFlyActiveChanged", true)
addEvent("devChatLineReceived", true)
addEvent("devWeatherSetRequested", true)

-- server to client / client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
addEvent("devKeyPressed", true)
addEvent("devClientLuaRequested", true)
addEvent("devFlyStateChanged", true)
addEvent("devStudioStateChanged", true)
addEvent("devStudioCamChanged", true)
addEvent("devStudioPoseChanged", true)
addEvent("devStudioModelsChanged", true)
addEvent("devWeatherWindowOpened", true)
addEvent("devWeatherAnswered", true)
