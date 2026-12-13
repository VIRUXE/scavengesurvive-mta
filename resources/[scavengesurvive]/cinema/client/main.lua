-- luacheck: read globals createBrowser loadBrowserURL executeBrowserJavascript setBrowserVolume getBrowserTitle
-- luacheck: read globals isBrowserDomainBlocked requestBrowserDomains dxCreateShader dxSetShaderValue
-- luacheck: read globals engineApplyShaderToWorldTexture engineRemoveShaderFromWorldTexture
-- luacheck: read globals playSound3D setSoundMinDistance setSoundMaxDistance setSoundPosition getSoundPosition
-- luacheck: read globals dxDrawPrimitive3D
-- A drive-in screen shows the film its projector hut runs (server/main.lua, data/sites.lua) while the player is near
-- it. Picture: a muted browser plays the film's WebM through web/player.html, and client/screen.fx puts it on every
-- drvin_screen texture, washed out by daylight and at its full strength at night. Sound: the film's MP3 soundtrack
-- as GTA 3D sounds on the speaker poles nearest the player (or on the screen where there are none), kept on the
-- picture's clock. Far away, or with no film running, the screen keeps GTA's own texture and nothing is streamed.
-- The projector is this client's object on the hut's plinth: the interaction chooser offers it, and the film list
-- (the ui kit) picks what runs. In the dark its beam shows from the lens to the screen.
local OPEN_RANGE = 220 -- the film is streamed within this distance of a screen
local CLOSE_RANGE = 260 -- and dropped past this one
local SPEAKER_NEAR, SPEAKER_FAR = 3, 30 -- full volume within, silent past (metres from a pole)
local SCREEN_NEAR, SCREEN_FAR = 20, 120 -- the same for a screen without poles
local SOURCES = 2 -- sounds following the nearest poles
local SCREEN_HEIGHT = 6 -- the face's centre above the screen's placement
local WIDTH, HEIGHT = 1280, 604 -- the screen face's own shape (18.07 x 8.52 m), so the film keeps its proportions
local PICTURE_SYNC_MS = 30000 -- the picture is moved back onto the server's clock this often (if 2 s out)
local SOUND_TOLERANCE = 0.3 -- seconds the sound may be off the picture
local TEXTURE = "drvin_screen"
local LIST = "cinemaFilms"
local STOP_ROW = "stop"
local BEAM_RANGE = 300 -- metres from the hut the beam is drawn within
local BEAM_COLOUR = { 225, 232, 255 }
local BEAM_NEAR, BEAM_FAR = 46, 7 -- its alpha at the lens and at the screen, at night
local LAMP_COLOUR = { 1.0, 0.86, 0.62 } -- the carbon arc's spill in the booth
local LAMP_REACH = 3.0 -- metres: short of the ground outside, since the light passes through the walls

local models = loadstring(exports.lib:getModule("models"), "=lib/models.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local tubes = loadstring(exports.lib:getModule("tube"), "=lib/tube.lua")()

local function loadFile(path, name)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, name))()
end

local booth = loadFile("shared/logic/booth.lua", "=cinema/booth.lua")
local films = loadFile("data/films.lua", "=cinema/films.lua")
local screens = loadFile("data/sites.lua", "=cinema/sites.lua")
local shows = {} -- site id -> { base, file, startTick } of every film running
local film = nil -- the show of the screen the player is near, while it has one
local projectors = {} -- site id -> the projector's object
local lit = nil -- the site whose lens and lamp glow now: { site, corona }
local beam = nil -- { site, lens = { x, y, z }, corners } of the film on
local browser = nil
local shader = nil
local applied = false
local sounds = {}
local lastPictureSync = 0
local ticks = 0
local asked = {} -- domains whose whitelisting was asked for

local function nearestScreen()
    if getElementInterior(localPlayer) ~= 0 or getElementDimension(localPlayer) ~= 0 then
        return nil, math.huge
    end
    local x, y, z = getElementPosition(localPlayer)
    local best, bestD = nil, math.huge
    for _, s in ipairs(screens) do
        local d = getDistanceBetweenPoints3D(x, y, z, s.pos[1], s.pos[2], s.pos[3])
        if d < bestD then
            best, bestD = s, d
        end
    end
    return best, bestD
end

local function filmSeconds()
    return math.max(0, (getTickCount() - film.startTick) / 1000)
end

-- where the picture is: the player page writes "t=<seconds> ..." into its title four times a second
local function pictureSeconds()
    local title = browser and getBrowserTitle(browser)
    return title and tonumber(title:match("^t=([%d%.]+)"))
end

local function showOnScreen(on)
    if on == applied or not shader then
        return
    end
    if on then
        engineApplyShaderToWorldTexture(shader, TEXTURE)
    else
        engineRemoveShaderFromWorldTexture(shader, TEXTURE)
    end
    applied = on
end

local function stopSounds()
    for i, s in pairs(sounds) do
        if isElement(s) then
            destroyElement(s)
        end
        sounds[i] = nil
    end
end

local function worldRunning()
    local res = getResourceFromName("world")
    return res and getResourceState(res) == "running"
end

-- the running projector's own light: a glow at the lens and the lamphouse's spill in the booth
local function glow(site)
    if lit and lit.site == site then
        return
    end
    if lit then
        if isElement(lit.corona) then
            destroyElement(lit.corona)
        end
        if worldRunning() then
            exports.world:removeLight("cinema:" .. lit.site.id)
        end
        lit, beam = nil, nil
    end
    if not site then
        return
    end
    local lx, ly, lz = booth.toWorld(site.hut, booth.LENS)
    local ax, ay, az = booth.toWorld(site.hut, booth.LAMP)
    lit = { site = site, corona = createMarker(lx, ly, lz, "corona", 0.22, 255, 246, 225, 150) }
    if worldRunning() then
        local c = LAMP_COLOUR
        exports.world:setLight(
            "cinema:" .. site.id,
            ax,
            ay,
            az,
            0,
            0,
            -1,
            LAMP_REACH,
            c[1],
            c[2],
            c[3],
            0,
            0,
            0.45,
            0.05
        )
    end
    beam = { site = site, lens = { lx, ly, lz }, corners = booth.faceCorners(site.pos) }
end

local function close()
    showOnScreen(false)
    glow(nil)
    if browser and isElement(browser) then
        destroyElement(browser)
    end
    browser = nil
    stopSounds()
end

local function domainOf(url)
    return url:match("^%a+://([^/:]+)")
end

local function openPicture()
    -- parseAsURL wants the whole URL: a bare domain with it answers nil, which reads as not blocked
    if isBrowserDomainBlocked(film.base, true) ~= false then
        local domain = domainOf(film.base) or film.base
        if not asked[domain] then -- once per session: the player's answer is kept by MTA
            asked[domain] = true
            requestBrowserDomains({ film.base }, true)
        end
        return
    end
    browser = createBrowser(WIDTH, HEIGHT, false, false)
    if not browser then
        return
    end
    setBrowserVolume(browser, 0)
    lastPictureSync = getTickCount()
    addEventHandler("onClientBrowserCreated", browser, function()
        if film then
            loadBrowserURL(
                source,
                string.format("%splayer.html?src=%s.webm&t=%.2f", film.base, film.file, filmSeconds())
            )
        end
    end)
    addEventHandler("onClientBrowserDocumentReady", browser, function()
        dxSetShaderValue(shader, "Tex", source)
        showOnScreen(true)
    end)
end

-- the time the sound should be at: the picture's when it plays, else the server's
local function soundTarget()
    return pictureSeconds() or filmSeconds()
end

-- the SOURCES nearest points the sound comes from, with their distances
local function soundPoints(screen)
    if not screen.speakers then
        local p = screen.pos
        return { { p[1], p[2], p[3] + SCREEN_HEIGHT } }, SCREEN_NEAR, SCREEN_FAR
    end
    local x, y = getElementPosition(localPlayer)
    local list = {}
    for i, p in ipairs(screen.speakers) do
        list[i] = p
    end
    table.sort(list, function(a, b)
        return (a[1] - x) ^ 2 + (a[2] - y) ^ 2 < (b[1] - x) ^ 2 + (b[2] - y) ^ 2
    end)
    return { unpack(list, 1, SOURCES) }, SPEAKER_NEAR, SPEAKER_FAR
end

local function placeSounds(screen)
    local points, near, far = soundPoints(screen)
    for i = #points + 1, SOURCES do
        if sounds[i] and isElement(sounds[i]) then
            destroyElement(sounds[i])
        end
        sounds[i] = nil
    end
    for i, p in ipairs(points) do
        local s = sounds[i]
        if s and isElement(s) then
            setElementPosition(s, p[1], p[2], p[3])
        else
            s = playSound3D(string.format("%s%s.mp3", film.base, film.file), p[1], p[2], p[3], false, false)
            if s then
                sounds[i] = s
                setSoundMinDistance(s, near)
                setSoundMaxDistance(s, far)
                -- the soundtrack is constant-bitrate MP3, so a seek into the stream lands on the right moment
                addEventHandler("onClientSoundStream", s, function(ok)
                    if ok and film then
                        setSoundPosition(source, soundTarget())
                    end
                end)
            end
        end
    end
end

local function keepSoundInStep()
    local t = soundTarget()
    for _, s in pairs(sounds) do
        if isElement(s) then
            local at = getSoundPosition(s)
            if at and at > 0 and math.abs(at - t) > SOUND_TOLERANCE then
                setSoundPosition(s, t)
            end
        end
    end
end

local function update()
    if not shader then
        return
    end
    local screen, d = nearestScreen()
    local show = screen and screen.id and shows[screen.id] or nil
    if show ~= film then -- another screen's film, or this one's changed
        close()
        film = show
    end
    if not film or d > CLOSE_RANGE then
        close()
        return
    end
    dxSetShaderValue(shader, "Wash", booth.wash(tubes.night()))
    glow(screen)
    if d > OPEN_RANGE and not browser and not next(sounds) then
        return
    end
    if not browser then
        openPicture()
    elseif getTickCount() - lastPictureSync > PICTURE_SYNC_MS then
        -- the player page moves only when it has drifted more than two seconds
        lastPictureSync = getTickCount()
        executeBrowserJavascript(browser, string.format("sync(%.2f)", filmSeconds()))
    end
    placeSounds(screen)
    ticks = ticks + 1
    if ticks % 8 == 0 then
        keepSoundInStep()
    end
end

addEventHandler("cinemaShowChanged", resourceRoot, function(running)
    local now, next = getTickCount(), {}
    for id, show in pairs(type(running) == "table" and running or {}) do
        local startTick = now - show.elapsed * 1000
        local old = shows[id]
        -- a show already playing here stays the same table, so its picture and sound are not started again
        if old and old.file == show.file and math.abs(old.startTick - startTick) < 2000 then
            next[id] = old
        else
            next[id] = { base = show.base, file = show.file, startTick = startTick }
        end
    end
    shows = next
    update()
end)

-- the beam: the four sides of the light's pyramid from the lens to the screen's corners, only in the dark
addEventHandler("onClientPreRender", root, function()
    if not beam or not film then
        return
    end
    local night = tubes.night()
    if night < 0.02 then
        return
    end
    local l, cx, cy, cz = beam.lens, getCameraMatrix()
    if getDistanceBetweenPoints3D(cx, cy, cz, l[1], l[2], l[3]) > BEAM_RANGE + 100 then
        return
    end
    -- the arc flickers a little
    local f = night * (0.88 + 0.12 * math.random())
    local c = BEAM_COLOUR
    local near = tocolor(c[1], c[2], c[3], BEAM_NEAR * f)
    local far = tocolor(c[1], c[2], c[3], BEAM_FAR * f)
    local verts = {}
    for i = 1, 4 do
        local a, b = beam.corners[i], beam.corners[i % 4 + 1]
        verts[#verts + 1] = { l[1], l[2], l[3], near }
        verts[#verts + 1] = { a[1], a[2], a[3], far }
        verts[#verts + 1] = { b[1], b[2], b[3], far }
    end
    dxDrawPrimitive3D("trianglelist", "postfx", unpack(verts))
end)

-- (re)creates every hut's projector with the model as it resolves now (none while prop_models is down)
local function placeProjectors()
    local model = models.resolve(booth.PROJECTOR_MODEL)
    for _, s in ipairs(screens) do
        if s.hut then
            if isElement(projectors[s.id]) then
                destroyElement(projectors[s.id])
            end
            projectors[s.id] = nil
            if model then
                local x, y, z = booth.toWorld(s.hut, booth.PLINTH)
                local o = createObject(model, x, y, z, 0, 0, s.hut[4] or 0)
                if o then
                    setElementFrozen(o, true)
                    projectors[s.id] = o
                end
            end
        end
    end
end

-- the site whose projector is within reach of the local player
local function projectorNear()
    if
        isPedDead(localPlayer)
        or getPedOccupiedVehicle(localPlayer)
        or getElementInterior(localPlayer) ~= 0
        or getElementDimension(localPlayer) ~= 0
    then
        return nil
    end
    local x, y, z = getElementPosition(localPlayer)
    for _, s in ipairs(screens) do
        if s.hut then
            local px, py, pz = booth.toWorld(s.hut, booth.PLINTH)
            if getDistanceBetweenPoints3D(x, y, z, px, py, pz + 1.0) <= booth.REACH then
                return s
            end
        end
    end
    return nil
end

-- export (hud's interaction chooser): the projector in reach
function interactionActions()
    local s = projectorNear()
    if not s then
        return {}
    end
    return {
        {
            id = "projector:" .. s.id,
            label = lang.text("cinema.menu.useProjector"),
            clientResource = "cinema",
            clientFunction = "openProjector",
            target = s.id,
            element = projectors[s.id],
        },
    }
end

local chosenSite = nil -- the site the film list is open for

-- export (hud's interaction chooser calls it): the film list of the projector in reach, if it has power
function openProjector(siteId)
    local s = projectorNear()
    if not s or s.id ~= siteId then
        return
    end
    local power = getResourceFromName("power")
    local powered = power and getResourceState(power) == "running" and exports.power:litSites()[s.power]
    if not powered then
        exports.ui:toast(lang.text("cinema.msg.noPower"))
        return
    end
    local rows = {}
    if shows[s.id] then
        rows[#rows + 1] = { id = STOP_ROW, label = lang.text("cinema.menu.stop") }
    end
    for _, f in ipairs(films) do
        rows[#rows + 1] = {
            id = f.file,
            label = lang.format("cinema.list.filmDuration", f.title, math.floor(f.seconds / 60 + 0.5)),
        }
    end
    chosenSite = s.id
    exports.ui:listOpen(LIST, lang.text("cinema.list.title"), rows)
end

addEventHandler("uiListActionSelected", root, function(listId, rowId)
    if listId ~= LIST then
        return
    end
    exports.ui:listClose()
    local s = projectorNear()
    if not s or s.id ~= chosenSite then
        return
    end
    if rowId == STOP_ROW then
        triggerServerEvent("cinemaProjectorStopped", localPlayer, s.id)
    elseif booth.filmByFile(films, rowId) then
        triggerServerEvent("cinemaFilmChosen", localPlayer, s.id, rowId)
    end
end)

addEventHandler("customModelsChanged", root, placeProjectors)

addEventHandler("onClientBrowserWhitelistChange", root, function()
    update()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    shader = dxCreateShader("client/screen.fx", 5, 0, false, "world,object")
    if not shader then
        outputDebugString("cinema: screen shader failed", 2)
        return
    end
    placeProjectors()
    setTimer(update, 250, 0)
    triggerServerEvent("cinemaShowRequested", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    close()
end)
