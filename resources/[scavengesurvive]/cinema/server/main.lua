-- The drive-in programme (data/films.lua) runs here: one film after another with an intermission between, on the
-- server's clock. Each client is told which film is on and how far into it (cinemaShowChanged) and plays it from
-- there, so everyone at a screen sees the same moment.
local net = assert(loadstring(exports.lib:getModule("net"), "=lib/net.lua"))()

local INTERMISSION_MS = 2 * 60 * 1000

local function loadFile(path, name)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, name))()
end

local films = loadFile("data/films.lua", "=cinema/films.lua")
local base = get("filmBase") or ""
local current = 0 -- index into films of the film on (or last on, during an intermission)
local startedAt = 0 -- getTickCount() when it started
local timer = nil

local function show()
    local film = films[current]
    local elapsed = (getTickCount() - startedAt) / 1000
    if not film or elapsed >= film.seconds then
        return false
    end
    return { base = base, file = film.file, title = film.title, elapsed = elapsed }
end

local function send(to)
    triggerClientEvent(to or root, "cinemaShowChanged", resourceRoot, show())
end

local nextFilm

local function endFilm()
    send()
    timer = setTimer(nextFilm, INTERMISSION_MS, 1)
end

nextFilm = function()
    current = current % #films + 1
    startedAt = getTickCount()
    send()
    timer = setTimer(endFilm, films[current].seconds * 1000, 1)
end

net.handler("cinemaShowRequested", function(player)
    send(player)
end, { rate = 2 })

addEventHandler("onResourceStart", resourceRoot, function()
    if #films > 0 then
        nextFilm()
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if timer and isTimer(timer) then
        killTimer(timer)
    end
end)
