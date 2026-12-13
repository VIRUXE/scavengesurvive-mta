-- The world's colours from DE's curves: the sky gradient (its bottom is also the colour GTA's distance fog fades to,
-- gta-reversed app.cpp DefinedState), the sun's core and corona, the cloud layers, the water, and the switches for
-- volumetric shadows, dynamic ped shadows, corona reflections on wet roads and a bigger moon (DE's is 0.25 against
-- the sun's 0.1). Colours are set about four times a second, before any other resource's frame handler; MTA keeps
-- a custom colour and writes it into the game every frame after the time cycle (mtasa-blue CMultiplayerSA.cpp
-- DoEndWorldColorsPokes), so it does not flicker.
-- luacheck: read globals setSkyGradient resetSkyGradient setSunColor resetSunColor setMoonSize resetMoonSize
-- luacheck: read globals setWorldProperty resetWorldProperty setWaterColor resetWaterColor getWaterColor
-- luacheck: read globals setVolumetricShadowsEnabled resetVolumetricShadows setDynamicPedShadowsEnabled
-- luacheck: read globals resetDynamicPedShadows setCoronaReflectionsEnabled resetCoronaReflectionsEnabled
return function(ctx)
    local look, curves, settings = ctx.look, ctx.curves, ctx.settings
    local UPDATE_MS = 250
    local MOON_SIZE = 5 -- GTA's is 3
    local waterAlpha = 200 -- the game's own, read before this resource changes the colour
    local applied = {} -- what is set now, to hand back: sky, sun, clouds, water, shadows, coronas, moon
    local nextAt = 0

    local reset = {
        sky = function()
            resetSkyGradient()
        end,
        sun = function()
            resetSunColor()
        end,
        clouds = function()
            resetWorldProperty("LowCloudsColor")
            resetWorldProperty("BottomCloudsColor")
        end,
        water = function()
            resetWaterColor()
        end,
        moon = function()
            resetMoonSize()
        end,
        shadows = function()
            resetVolumetricShadows()
            resetDynamicPedShadows()
        end,
        coronas = function()
            resetCoronaReflectionsEnabled()
        end,
    }

    local function hand(name)
        if applied[name] then
            applied[name] = nil
            reset[name]()
        end
    end

    -- the colour channels that follow the clock
    local function colours(name, hour, weather)
        if name == "sky" then
            setSkyGradient(look.sky(curves, hour, weather))
        elseif name == "sun" then
            setSunColor(look.sun(curves, hour, weather))
        elseif name == "clouds" then
            local ur, ug, ub, lr, lg, lb = look.clouds(curves, hour, weather)
            setWorldProperty("LowCloudsColor", ur, ug, ub)
            setWorldProperty("BottomCloudsColor", lr, lg, lb)
        elseif name == "water" then
            local r, g, b = look.water(curves, hour)
            setWaterColor(r, g, b, waterAlpha)
        end
    end

    local function update()
        nextAt = getTickCount() + UPDATE_MS
        local weather = ctx.class()
        local hour = ctx.hour()
        for _, name in ipairs({ "sky", "sun", "clouds", "water" }) do
            -- the sky is GTA's own underwater and in the extra-colour weathers, and character's on LSD; the water is
            -- DE's whatever the weather, the sun and the clouds are not drawn without a sky
            local free
            if name == "water" then
                free = settings.water == 1
            else
                free = settings[name] == 1 and weather and not (name == "sky" and ctx.tripping())
            end
            if free then
                applied[name] = true
                colours(name, hour, weather or look.weatherClass(0))
            else
                hand(name)
            end
        end
    end

    local function switches(name)
        if settings[name] == 1 then
            if not applied[name] then
                applied[name] = true
                if name == "moon" then
                    setMoonSize(MOON_SIZE)
                elseif name == "shadows" then
                    setVolumetricShadowsEnabled(true)
                    setDynamicPedShadowsEnabled(true)
                else
                    setCoronaReflectionsEnabled(1) -- on wet roads: DE's wet-road decal reflects its lights
                end
            end
        else
            hand(name)
        end
    end

    -- Before everything else on the frame (priority "high"): the resources that set the sky every frame themselves
    -- (toxic, in the gas) then run after this and have the last word.
    local function frame()
        if getTickCount() >= nextAt then
            update()
        end
    end

    local module = {}

    function module.start()
        local _, _, _, a = getWaterColor()
        waterAlpha = a or waterAlpha
        for _, name in ipairs({ "moon", "shadows", "coronas" }) do
            switches(name)
        end
        update()
        addEventHandler("onClientPreRender", root, frame, false, "high")
    end

    function module.changed(name)
        if name == "moon" or name == "shadows" or name == "coronas" then
            switches(name)
        else
            update()
        end
    end

    function module.stop()
        removeEventHandler("onClientPreRender", root, frame)
        for name in pairs(reset) do
            hand(name)
        end
    end

    return module
end
