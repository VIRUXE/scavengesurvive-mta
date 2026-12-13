-- Sky reflections as an extra layer (client/reflect.fx, a layered shader that adds to what GTA already draws, so the
-- paint, the dirt and the lights stay): over car paint all the time, over road textures while it rains and for a
-- while after, the way DE's wet-road decal (MI_WetRoads_Base: metallic .75, roughness .15) and its car reflections
-- (CarReflectionMethod) shine. What they reflect is the sky of the moment: the same gradient look.lua gives
-- setSkyGradient, and the sun as a glint. The texture names are GTA's own road textures; textures the list misses
-- stay dry. Lower priority than the other resources' shaders (power's blackout is -9, vehicles' dirt -1): a layer
-- is drawn on top of whichever of them wins.
-- luacheck: read globals dxCreateShader dxSetShaderValue engineApplyShaderToWorldTexture getRainLevel
-- luacheck: read globals engineRemoveShaderFromWorldTexture
return function(ctx)
    local look, curves, settings = ctx.look, ctx.curves, ctx.settings
    local UPDATE_MS = 250
    local PRIORITY = -20
    local PAINT = "vehiclegeneric256"
    local ROADS = { "tar_*", "roadnew*", "*hiway*", "*freeway*", "*asphalt*", "ws_road*", "*roadtar*", "des_*road*" }
    local PAINT_STRENGTH = 0.22
    local ROAD_STRENGTH = 0.55
    local PAINT_FADE, ROAD_FADE = 90, 140 -- metres
    local WET_RISE_S, DRY_S = 25, 150 -- seconds a road takes to wet through, and to dry
    local RAINY = { [8] = true, [16] = true }

    local paint, roads
    local roadsOn = false
    local wet = 0 -- 0 dry, 1 soaked
    local indoorK = 0 -- 0 outside, 1 inside: no sky to reflect
    local nextAt, last = 0, 0

    local function values(shader, hour, weather, strength)
        local t1, t2, t3, b1, b2, b3 = look.sky(curves, hour, weather)
        local sr, sg, sb = look.sun(curves, hour, weather)
        local dx, dy, dz = look.sunDirection(hour)
        dxSetShaderValue(shader, "Zenith", t1 / 255, t2 / 255, t3 / 255)
        dxSetShaderValue(shader, "Horizon", b1 / 255, b2 / 255, b3 / 255)
        dxSetShaderValue(shader, "Ground", b1 / 850, b2 / 850, b3 / 850)
        dxSetShaderValue(shader, "SunDir", dx, dy, dz)
        dxSetShaderValue(shader, "SunColor", sr / 255, sg / 255, sb / 255)
        dxSetShaderValue(shader, "Strength", strength)
    end

    local function setRoads(on)
        if not roads or on == roadsOn then
            return
        end
        roadsOn = on
        for _, name in ipairs(ROADS) do
            if on then
                engineApplyShaderToWorldTexture(roads, name)
            else
                engineRemoveShaderFromWorldTexture(roads, name)
            end
        end
    end

    local function update(now)
        local dt = math.min(0.5, (now - last) / 1000)
        last = now
        nextAt = now + UPDATE_MS
        local hour = ctx.hour()
        local weather, id = ctx.class()
        weather = weather or look.weatherClass(0)
        indoorK = indoorK + ((ctx.indoors() and 1 or 0) - indoorK) * math.min(1, dt * 4)
        local raining = RAINY[id] or (getRainLevel() or 0) > 0.1
        if raining then
            wet = math.min(1, wet + dt / WET_RISE_S)
        else
            wet = math.max(0, wet - dt / DRY_S)
        end
        if paint then
            values(paint, hour, weather, PAINT_STRENGTH * (1 - indoorK * 0.7))
        end
        if roads then
            setRoads(settings.roads == 1 and wet > 0.02)
            if roadsOn then
                values(roads, hour, weather, ROAD_STRENGTH * wet * (1 - indoorK))
            end
        end
    end

    -- Before everything else on the frame, like the sky in world.lua.
    local function frame()
        local now = getTickCount()
        if now >= nextAt then
            update(now)
        end
    end

    local module = {}

    local function build()
        if settings.vehicles == 1 and not paint then
            paint = dxCreateShader("visuals/client/reflect.fx", {}, PRIORITY, 0, true, "vehicle")
            if paint then
                dxSetShaderValue(paint, "Fade", PAINT_FADE)
                engineApplyShaderToWorldTexture(paint, PAINT)
            end
        end
        if settings.roads == 1 and not roads then
            roads = dxCreateShader("visuals/client/reflect.fx", {}, PRIORITY, 0, true, "world")
            if roads then
                dxSetShaderValue(roads, "Fade", ROAD_FADE)
                dxSetShaderValue(roads, "F0", 0.12) -- a wet road is a better mirror than paint
                dxSetShaderValue(roads, "SpecPower", 120)
            end
        end
        update(getTickCount())
    end

    local function drop(all)
        if paint and (all or settings.vehicles ~= 1) then
            destroyElement(paint)
            paint = nil
        end
        if roads and (all or settings.roads ~= 1) then
            roadsOn = false
            destroyElement(roads)
            roads = nil
        end
    end

    function module.start()
        last = getTickCount()
        build()
        addEventHandler("onClientPreRender", root, frame, false, "high")
    end

    function module.changed(name)
        if name == "vehicles" or name == "roads" then
            drop()
            build()
        end
    end

    function module.stop()
        removeEventHandler("onClientPreRender", root, frame)
        drop(true)
    end

    return module
end
