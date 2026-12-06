-- luacheck: read globals createBrowser loadBrowserURL executeBrowserJavascript setBrowserVolume getBrowserTitle
-- luacheck: read globals isBrowserDomainBlocked requestBrowserDomains dxCreateShader dxSetShaderValue
-- luacheck: read globals engineApplyShaderToWorldTexture engineRemoveShaderFromWorldTexture
-- luacheck: read globals playSound3D setSoundMinDistance setSoundMaxDistance setSoundPosition getSoundPosition
-- Drive-in screens play the server's programme (server/main.lua) while the player is near one (data/screens.lua).
-- Picture: a muted browser plays the film's WebM through web/player.html, and client/screen.fx puts it on every
-- drvin_screen texture. Sound: the film's MP3 soundtrack as GTA 3D sounds on the speaker poles nearest the player
-- (or on the screen where there are none), kept on the picture's clock. Far away, or between films, the screen
-- keeps GTA's own texture and nothing is streamed.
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

local function loadFile(path, name)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, name))()
end

local screens = loadFile("data/screens.lua", "=cinema/screens.lua")
local film = nil -- { base, file, startTick } while a film is on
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

local function close()
    showOnScreen(false)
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
    local screen, d = nearestScreen()
    if not film or d > CLOSE_RANGE then
        close()
        return
    end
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

addEventHandler("cinemaShowChanged", resourceRoot, function(show)
    close()
    film = show
            and {
                base = show.base,
                file = show.file,
                startTick = getTickCount() - show.elapsed * 1000,
            }
        or nil
    update()
end)

addEventHandler("onClientBrowserWhitelistChange", root, function()
    update()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    shader = dxCreateShader("client/screen.fx", 5, 0, false, "world,object")
    if not shader then
        outputDebugString("cinema: screen shader failed", 2)
        return
    end
    setTimer(update, 250, 0)
    triggerServerEvent("cinemaShowRequested", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    close()
end)
