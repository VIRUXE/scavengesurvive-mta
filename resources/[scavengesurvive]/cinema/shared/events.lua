-- client to server (handlers registered with net.handler)
addEvent("cinemaShowRequested", true)
addEvent("cinemaFilmChosen", true) -- site id, the film's file: the player at the projector starts that film
addEvent("cinemaProjectorStopped", true) -- site id: the player at the projector stops it

-- server to client
addEvent("cinemaShowChanged", true) -- site id -> { base, file, title, elapsed } of every film running

-- client-local
addEvent("uiListActionSelected", false) -- ui: a row of the film list was picked
addEvent("customModelsChanged", false) -- fired by the model resources on every client

-- server-local: power tells a site went lit or dark (site id, lit)
addEvent("mainsLitChanged", false)
