-- The drive-ins' projectors (data/sites.lua): a player at a powered projector picks a film (data/films.lua) and it
-- runs from its start on the server's clock. Each client is told which film every site shows and how far into it
-- (cinemaShowChanged) and plays it from there, so everyone at a screen sees the same moment. The projector runs off
-- the hut's mains (the power resource): no power, no film, and a Generator that stops cuts the one running. A show
-- is not kept over a restart of this resource.
local net = assert(loadstring(exports.lib:getModule("net"), "=lib/net.lua"))()
local log = assert(loadstring(exports.lib:getModule("log"), "=lib/log.lua"))()

local REACH_SLACK = 1.5 -- metres over the client's reach a request is still taken from

local function loadFile(path, name)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, name))()
end

local booth = loadFile("shared/logic/booth.lua", "=cinema/booth.lua")
local films = loadFile("data/films.lua", "=cinema/films.lua")
local sites = loadFile("data/sites.lua", "=cinema/sites.lua")
local byId = booth.index(sites)
local base = get("filmBase") or ""
local shows = {} -- site id -> { film (data/films.lua's row), startedAt (getTickCount()), timer }

local function powered(site)
    local res = getResourceFromName("power")
    return res ~= false and getResourceState(res) == "running" and exports.power:isPowered(site.power) == true
end

-- every site's show as the clients play it: site id -> { base, file, title, elapsed }
local function snapshot()
    local out = {}
    for id, show in pairs(shows) do
        out[id] = {
            base = base,
            file = show.film.file,
            title = show.film.title,
            elapsed = (getTickCount() - show.startedAt) / 1000,
        }
    end
    return out
end

local function send(to)
    triggerClientEvent(to or root, "cinemaShowChanged", resourceRoot, snapshot())
end

-- the site's projector stops: why is "player", "power" (the mains went dark) or "ended" (the reel ran out)
local function stop(site, why, player)
    local show = shows[site.id]
    if not show then
        return false
    end
    if isTimer(show.timer) then
        killTimer(show.timer)
    end
    shows[site.id] = nil
    log.event("cinema.projectorStopped", { player = player, site_id = site.id, film = show.film.file, why = why })
    send()
    return true
end

local function start(site, film, player)
    local running = shows[site.id]
    if running and isTimer(running.timer) then
        killTimer(running.timer)
    end
    shows[site.id] = {
        film = film,
        startedAt = getTickCount(),
        timer = setTimer(function()
            stop(site, "ended")
        end, film.seconds * 1000, 1),
    }
    log.event("cinema.filmStarted", { player = player, site_id = site.id, film = film.file, ok = true })
    send()
end

-- the site whose projector the player stands at, or nil and why not
local function siteFor(player, siteId)
    local site = byId[tostring(siteId)]
    if not site or not site.hut then
        return nil, "UNKNOWN_SITE"
    end
    if
        not exports.character:getCharacterId(player)
        or isPedDead(player)
        or getPedOccupiedVehicle(player)
        or getElementInterior(player) ~= 0
        or getElementDimension(player) ~= 0
    then
        return nil, "NOT_ABLE"
    end
    local x, y, z = getElementPosition(player)
    local px, py, pz = booth.toWorld(site.hut, booth.PLINTH)
    if getDistanceBetweenPoints3D(x, y, z, px, py, pz + 1.0) > booth.REACH + REACH_SLACK then
        return nil, "TOO_FAR"
    end
    return site
end

net.handler("cinemaFilmChosen", function(player, siteId, file)
    local site, code = siteFor(player, siteId)
    local film = site and booth.filmByFile(films, tostring(file))
    if site and not film then
        code = "UNKNOWN_FILM"
    elseif site and not powered(site) then
        code = "NO_POWER"
    end
    if code then
        log.event("cinema.filmStarted", {
            player = player,
            site_id = tostring(siteId),
            film = tostring(file),
            ok = false,
            code = code,
        })
        return
    end
    start(site, film, player)
end, { rate = 2 })

net.handler("cinemaProjectorStopped", function(player, siteId)
    local site = siteFor(player, siteId)
    if site then
        stop(site, "player", player)
    end
end, { rate = 2 })

net.handler("cinemaShowRequested", function(player)
    send(player)
end, { rate = 2 })

-- the hut's mains went dark (the lever, or its Generator stopped or ran dry): the projector stops with it
addEventHandler("mainsLitChanged", root, function(powerSite, lit)
    if lit then
        return
    end
    for _, site in ipairs(sites) do
        if site.power == powerSite then
            stop(site, "power")
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, show in pairs(shows) do
        if isTimer(show.timer) then
            killTimer(show.timer)
        end
    end
end)
