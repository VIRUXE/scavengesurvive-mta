-- Infection and drug effects on the local player (#94, shared/logic/medical.lua): upstream's drunk levels become
-- MTA's camera drunk level (drunk / 200: infection's 5000 is 25, Air's 100000 the 255 maximum). The picture is
-- the game's own post effects (CPostEffects: colour filter, heat haze, grain), applied per client. LSD and Heroin
-- hold their sky. The server's notices ("Taken Morphine", "Healed 2 wounds") show as action text.
-- luacheck: read globals setColorFilter resetColorFilter setHeatHaze resetHeatHaze setGrainLevel
-- luacheck: read globals setBlurLevel resetBlurLevel setSunSize resetSunSize setSkyGradient resetSkyGradient
-- luacheck: read globals setFogDistance resetFogDistance setFarClipDistance resetFarClipDistance
-- luacheck: read globals setWorldProperty resetWorldProperty setWeather setTime
local function loadModule(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=character/" .. path))()
end
local medical = loadModule("shared/logic/medical.lua")
medical.tr = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")().text -- labels in the player's language
local hunger = loadModule("shared/logic/hunger.lua") -- the thirst sway shares the drunk level (client/hunger.lua)
local wounds = loadModule("shared/logic/wounds.lua") -- arm wounds sway the aim

local stats = { hp = 100, food = 100, thirst = 100, infection = {}, drugs = {}, woundParts = {} }
local drunk, lastShake = 0, 0
local aimFloor = 0 -- hunger, thirst and arm wounds sway the aim: the level the camera keeps at least while aiming
local crashUntil = 0 -- adrenaline's come-down, counted down from the stats sync
local drugHeld = false -- the sway came from a drug or the come-down, so wearing off clears it
local applied = {} -- channel -> last key we sent the game, so a steady drug is not set again every tick

local function applyCamera()
    setCameraDrunkLevel(math.min(255, math.floor(math.max(drunk, aimFloor) / 200)))
end

local function setDrunk(level)
    drunk = level
    applyCamera()
end

addEventHandler("characterStatsSynced", localPlayer, function(s)
    stats.hp = tonumber(s.hp) or stats.hp
    stats.food = tonumber(s.food) or stats.food
    stats.thirst = tonumber(s.thirst) or stats.thirst
    stats.infection = type(s.infection) == "table" and s.infection or {}
    stats.drugs = type(s.drugs) == "table" and s.drugs or {}
    stats.woundParts = type(s.woundParts) == "table" and s.woundParts or stats.woundParts
    if s.crashMs ~= nil then
        local ms = tonumber(s.crashMs) or 0
        crashUntil = ms > 0 and getTickCount() + ms or 0
    end
end)

addEventHandler("characterNoticeShown", localPlayer, function(text, ms)
    exports.ui:actionTextShow(tostring(text), tonumber(ms) or 3000)
end)

addEventHandler("drugSkyEnded", localPlayer, function(weather, hour, minute)
    setWeather(tonumber(weather) or 0)
    setTime(tonumber(hour) or 12, tonumber(minute) or 0)
end)

local function channelKey(value)
    if type(value) == "table" then
        return table.concat(value, ",")
    end
    return value
end

-- value false puts the channel back. apply receives the value; reset takes none.
local function setChannel(name, value, apply, reset)
    local key = value and channelKey(value) or false
    if key then
        if applied[name] ~= key then
            apply(value)
            applied[name] = key
        end
    elseif applied[name] then
        reset()
        applied[name] = false
    end
end

local function sheltered()
    local world = getResourceFromName("world")
    return world and getResourceState(world) == "running" and exports.world:isSheltered()
end

-- pic nil: the player is dead or on staff duty, so every channel goes back to the game.
-- Indoors, world/client/weather.lua already holds the haze and the fog: a drug does not fight it.
local function applyPicture(pic)
    if not pic then
        setChannel("gradient", false, nil, resetSkyGradient)
        setChannel("filter", false, nil, resetColorFilter)
        setChannel("haze", false, nil, resetHeatHaze)
        setChannel("grain", false, nil, function()
            setGrainLevel(0)
        end)
        setChannel("blur", false, nil, resetBlurLevel)
        setChannel("sun", false, nil, resetSunSize)
        setChannel("illumination", false, nil, function()
            resetWorldProperty("Illumination")
        end)
        setChannel("sprites", false, nil, function()
            resetWorldProperty("SpriteBrightness")
        end)
        setChannel("fog", false, nil, resetFogDistance)
        setChannel("farClip", false, nil, resetFarClipDistance)
        return
    end
    local indoors = sheltered()
    -- the world clock and weather rolls are global: the drug sky is put back every tick
    if pic.weather then
        setTime(pic.weather[1], pic.weather[2])
        setWeather(pic.weather[3])
    end
    setChannel("gradient", pic.gradient, function(v)
        setSkyGradient(unpack(v))
    end, resetSkyGradient)
    setChannel("filter", pic.filter, function(v)
        setColorFilter(unpack(v))
    end, resetColorFilter)
    setChannel("haze", not indoors and pic.haze or false, function(v)
        setHeatHaze(unpack(v))
    end, resetHeatHaze)
    setChannel("grain", pic.grain > 0 and pic.grain or false, setGrainLevel, function()
        setGrainLevel(0)
    end)
    setChannel("blur", pic.blur > 0 and pic.blur or false, setBlurLevel, resetBlurLevel)
    setChannel("sun", pic.sun, setSunSize, resetSunSize)
    setChannel("illumination", pic.illumination, function(v)
        setWorldProperty("Illumination", v)
    end, function()
        resetWorldProperty("Illumination")
    end)
    setChannel("sprites", pic.sprites, function(v)
        setWorldProperty("SpriteBrightness", v)
    end, function()
        resetWorldProperty("SpriteBrightness")
    end)
    setChannel("fog", not indoors and pic.fog or false, setFogDistance, resetFogDistance)
    setChannel("farClip", not indoors and pic.farClip or false, setFarClipDistance, resetFarClipDistance)
end

local function update()
    if isPedDead(localPlayer) or getElementData(localPlayer, "staff.duty") == true then
        aimFloor = 0
        drugHeld = false
        if drunk ~= 0 then
            setDrunk(0)
        end
        applyPicture(nil)
        return
    end
    local now = getTickCount()
    local crashMs = crashUntil > now and (crashUntil - now) or 0
    local pic = medical.picture(stats.drugs, crashMs, now)
    applyPicture(pic)
    local held = pic.drunk
    local aiming = not held and not getPedOccupiedVehicle(localPlayer) and getPedControlState(localPlayer, "aim_weapon")
    local nextAim = aiming
            and math.max(
                hunger.aimDrunk(stats.food, stats.thirst, stats.drugs, now),
                wounds.aimDrunk(stats.woundParts, stats.drugs)
            )
        or 0
    if nextAim ~= aimFloor then
        aimFloor = nextAim
        applyCamera()
    end
    if held then
        drugHeld = true
        if drunk ~= held then
            setDrunk(held)
        end
    else
        if drugHeld then
            drugHeld = false
            setDrunk(0) -- the drug that held it wore off
        end
        local nextLevel = medical.infectionShake(stats.infection, stats.drugs, stats.hp, drunk, now - lastShake)
        -- Painkill, Antibiotic and LSD hold the fever wobble. Antibiotic and LSD let a thirst sway through;
        -- Painkill's own test in thirstDrunk clears the camera instead.
        local infected = (stats.infection.food or stats.infection.wound)
            and not stats.drugs.Adrenaline
            and not stats.drugs.Painkill
            and not stats.drugs.Antibiotic
            and not stats.drugs.Lsd
        if nextLevel then
            lastShake = now
            setDrunk(nextLevel)
        elseif not infected then
            local thirsty = hunger.thirstDrunk(stats.thirst, stats.drugs, drunk, now - lastShake)
            if thirsty then
                lastShake = now
                setDrunk(thirsty)
            end
        end
    end
end

-- items' inventory rows: "Pills (LSD)", "Doctor's Bag (2/3, Morphine)"
function medicalLabel(uname, name, data)
    return medical.label(uname, name, data)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(update, 200, 0) -- the LSD colour pulse is an 8 s wave; 200 ms is enough steps to see it move
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    applyPicture(nil)
    setCameraDrunkLevel(0)
end)
