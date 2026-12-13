-- The look of Definitive Edition on a client, as far as MTA can draw it. DE (Unreal Engine 4) takes its sky, sun,
-- clouds, fog, water and grading from time-of-day curves and post-process volumes; shared/logic/curves.lua holds those
-- curves as they are in its cooked assets, shared/logic/look.lua turns them into what MTA's world functions and
-- client/post.fx take. client/world.lua sets the world (sky, sun, clouds, water, shadows), client/post.lua draws the
-- screen grade, client/surfaces.lua lays sky reflections over wet roads and car paint.
-- Everything is switchable by /devisuals and remembered; everything is handed back when the resource stops.
-- This resource owns only what no other resource sets: it does not touch fog distance, far clip, the colour filter,
-- the ambient and directional light, grain, blur, heat haze or the HUD (world, toxic, character, tutorial, power and
-- hud do), and it leaves the sky alone while the player is on LSD (character draws its own) or in the weather GTA
-- paints itself (underwater, the extra-colour ids).
-- luacheck: read globals getTime getMinuteDuration getCameraInterior getWeather getRainLevel getWaterLevel
-- luacheck: read globals getCameraMatrix setSkyGradient resetSkyGradient setSunColor resetSunColor setMoonSize
-- luacheck: read globals resetMoonSize setWorldProperty resetWorldProperty setWaterColor resetWaterColor
-- luacheck: read globals getWaterColor setVolumetricShadowsEnabled resetVolumetricShadows
-- luacheck: read globals setDynamicPedShadowsEnabled resetDynamicPedShadows setCoronaReflectionsEnabled
-- luacheck: read globals resetCoronaReflectionsEnabled dxCreateShader dxSetShaderValue dxCreateScreenSource
-- luacheck: read globals dxUpdateScreenSource engineApplyShaderToWorldTexture getResourceState fileWrite
local function loadFile(path)
    local f = fileOpen(path, true)
    if not f then
        return nil
    end
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    local chunk = loadstring(src, "=definitive/" .. path)
    return chunk and chunk()
end

local look = loadFile("visuals/shared/logic/look.lua")
local curves = loadFile("visuals/shared/logic/curves.lua")
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()

-- What can be switched, in the order /devisuals lists it, and how it starts. post is a level: 0 off, 1 basic (tone
-- curve and grade), 2 full (adds bloom and scene fringe), 3 full with the depth buffer (adds occlusion and height fog).
-- Basic is the default until the others are seen to be right in game.
local FEATURES = { "sky", "sun", "clouds", "moon", "water", "shadows", "coronas", "vehicles", "roads", "post" }
local DEFAULTS = {
    sky = 1,
    sun = 1,
    clouds = 1,
    moon = 1,
    water = 1,
    shadows = 1,
    coronas = 1,
    vehicles = 1,
    roads = 1,
    post = 1,
}
local MAX = { post = 3 }
local LEVEL_NAMES = { [0] = "off", "basic", "full", "depth" }
local FILE = "@settings.cfg"
local VERSION = 2 -- settings saved by an older grade (version 1) are dropped: they asked for the level it had then

local settings = {}
local modules = {}

local function saveSettings()
    local f = fileCreate(FILE)
    if not f then
        return
    end
    fileWrite(f, "version=" .. VERSION .. "\n")
    for _, key in ipairs(FEATURES) do
        fileWrite(f, key .. "=" .. settings[key] .. "\n")
    end
    fileClose(f)
end

local function loadSettings()
    for key, value in pairs(DEFAULTS) do
        settings[key] = value
    end
    if not fileExists(FILE) then
        return
    end
    local f = fileOpen(FILE, true)
    if not f then
        return
    end
    local text = fileRead(f, fileGetSize(f))
    fileClose(f)
    if tonumber(text:match("version=(%d+)")) ~= VERSION then
        return
    end
    for key, value in text:gmatch("(%a+)=(%d+)") do
        if DEFAULTS[key] then
            settings[key] = math.min(tonumber(value), MAX[key] or 1)
        end
    end
end

-- The game clock with the seconds in it: the minute the clock shows plus how far through the minute (the server's
-- minute duration) it has got, so the colours move smoothly and not a step a minute.
local clockKey, clockTick = -1, 0
local function hour()
    local h, m = getTime()
    local key = h * 60 + m
    local now = getTickCount()
    if key ~= clockKey then
        clockKey, clockTick = key, now
    end
    local frac = math.min(1, (now - clockTick) / math.max(1, getMinuteDuration()))
    return (h + (m + frac) / 60) % 24
end

-- Whether the camera is in a building: in an interior, or under a roof (world's shelter). Asked a few times a
-- second, not every frame, since the shelter is a call into another resource.
local SHELTER_MS = 250
local sheltered, shelterAt = false, 0
local function indoors()
    if getCameraInterior() ~= 0 then
        return true
    end
    local now = getTickCount()
    if now - shelterAt >= SHELTER_MS then
        shelterAt = now
        local world = getResourceFromName("world")
        sheltered = world ~= false and getResourceState(world) == "running" and exports.world:isSheltered() == true
    end
    return sheltered
end

-- The weather as DE's curves want it: false where the sky is GTA's own (underwater, the extra-colour ids).
local CLASS_MS = 250
local weatherId, classAt, weatherClass = -1, 0, false
local function class()
    local now = getTickCount()
    if now - classAt >= CLASS_MS then
        classAt = now
        local current, blended = getWeather()
        weatherId = blended or current
        weatherClass = look.weatherClass(weatherId)
    end
    return weatherClass, weatherId
end

-- On LSD character draws the sky itself.
local tripping = false
addEventHandler("characterStatsSynced", localPlayer, function(stats)
    tripping = type(stats) == "table" and type(stats.drugs) == "table" and stats.drugs.Lsd ~= nil
end)

local context = {
    look = look,
    curves = curves,
    settings = settings,
    hour = hour,
    indoors = indoors,
    class = class,
    tripping = function()
        return tripping
    end,
    loadFile = loadFile,
}

local function startModules()
    for _, name in ipairs({ "world", "post", "surfaces" }) do
        local make = loadFile("visuals/client/" .. name .. ".lua")
        if make then
            modules[name] = make(context)
            modules[name].start()
        end
    end
end

local function stopModules()
    for _, module in pairs(modules) do
        module.stop()
    end
    modules = {}
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadSettings()
    startModules()
end)

addEventHandler("onClientResourceStop", resourceRoot, stopModules)

local function say(english, ...)
    outputChatBox(lang.format(english, ...), 220, 220, 220)
end

local function describe(key)
    if key == "post" then
        return lang.text(LEVEL_NAMES[settings.post])
    end
    return lang.text(settings[key] == 1 and "on" or "off")
end

addCommandHandler("devisuals", function(_, key, value)
    if not key then
        say("Definitive visuals: /devisuals <feature> <on|off>, or /devisuals post <off|basic|full|depth>")
        for _, name in ipairs(FEATURES) do
            say("%s: %s", name, describe(name))
        end
        return
    end
    if not DEFAULTS[key] then
        say("There is no such feature: %s", key)
        return
    end
    local level
    if value == "on" then
        level = key == "post" and 3 or 1
    elseif value == "off" then
        level = 0
    else
        for number, name in pairs(LEVEL_NAMES) do
            if key == "post" and name == value then
                level = number
            end
        end
    end
    if not level then
        say("Say on or off (for post: off, basic, full or depth).")
        return
    end
    settings[key] = level
    saveSettings()
    for _, module in pairs(modules) do
        module.changed(key)
    end
    say("%s: %s", key, describe(key))
end)
