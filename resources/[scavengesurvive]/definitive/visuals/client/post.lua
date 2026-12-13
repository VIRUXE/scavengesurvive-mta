-- DE's post-process on the screen: client/post.fx draws the whole frame through DE's tone curve and colour grade, with
-- the exterior set of numbers in the open and the interior set indoors (BP_ExteriorPostProcess,
-- BP_InteriorPostProcess), eased over a second when the player walks through a door. The levels are in main.lua:
-- 1 basic, 2 full (bloom, scene fringe), 3 full with the depth buffer (occlusion, height fog). A level the graphics
-- card cannot run falls back to the next one down. Drawn before the other resources' screen shaders (hunger, goggles)
-- so they take this picture as theirs.
-- luacheck: read globals dxCreateShader dxSetShaderValue dxCreateScreenSource dxUpdateScreenSource getWaterLevel
-- luacheck: read globals getCameraMatrix getCameraInterior
return function(ctx)
    local look, curves, settings = ctx.look, ctx.curves, ctx.settings
    local UPDATE_MS = 100
    local EASE_S = 0.7
    local UNDERWATER_TINT = 0.25
    local sw, sh = guiGetScreenSize()
    local shader, screen
    local shown = look.GRADE.exterior
    local nextAt, last = 0, 0

    local function make(wanted)
        local wantTech = "de_post"
        local attempts = { [3] = { DEPTH = true }, [2] = {}, [1] = { BASIC = true } }
        for level = wanted, 1, -1 do
            local s, tech = dxCreateShader("visuals/client/post.fx", attempts[level])
            if s and tech == wantTech then
                return s
            end
            if s then
                destroyElement(s)
            end
        end
        return nil
    end

    local function set(name, ...)
        dxSetShaderValue(shader, name, ...)
    end

    local function update(now)
        local dt = math.min(0.25, (now - last) / 1000)
        last = now
        nextAt = now + UPDATE_MS
        local hour = ctx.hour()
        local weather = ctx.class() or look.weatherClass(0)
        local indoors = ctx.indoors()
        shown = look.easeGrade(shown, look.GRADE[indoors and "interior" or "exterior"], 1 - math.exp(-dt / EASE_S * 3))
        local g = shown
        local p = look.shader(g)
        set("GradeA", p.exposure, p.sat, p.contrast, p.gamma)
        set("GradeB", p.gain, p.shadowSat, p.midSat, p.midContrast)
        set("GradeC", p.warm, look.bloomAt(curves, hour, p.bloom), p.vignette, p.fringe)
        set("Curve", p.curve, 0, 0, 0)
        set("Screen", 1 / sw, 1 / sh, sw / sh, 0)
        -- DE's height fog, coloured by the horizon
        local r, gr, b = look.linear(curves.skyLower, hour)
        r, gr, b = look.grade(r, gr, b, weather.grey * 0.8, weather.dark * 0.6)
        set("Haze", look.encode(look.hdr(r)), look.encode(look.hdr(gr)), look.encode(look.hdr(b)), g.haze)
        set("Ao", g.ao, g.aoRadius, 50, 0.0002)
        -- the camera under the water: DE's underwater fog colour
        local cx, cy, cz = getCameraMatrix()
        local level = getWaterLevel(cx, cy, cz)
        if level and cz < level then
            local ur, ug, ub = look.linear(curves.fogWater, hour)
            set("Tint", look.encode(ur), look.encode(ug), look.encode(ub), UNDERWATER_TINT)
        else
            set("Tint", 1, 1, 1, 0)
        end
    end

    local function frame()
        local now = getTickCount()
        if now >= nextAt then
            update(now)
        end
        dxUpdateScreenSource(screen)
        dxDrawImage(0, 0, sw, sh, shader)
    end

    local module = {}

    local function stopDrawing()
        removeEventHandler("onClientHUDRender", root, frame)
        if shader then
            destroyElement(shader)
        end
        if screen then
            destroyElement(screen)
        end
        shader, screen = nil, nil
    end

    local function startDrawing()
        local s = make(settings.post)
        if not s then
            return
        end
        shader = s
        screen = dxCreateScreenSource(sw, sh)
        if not screen then
            stopDrawing()
            return
        end
        dxSetShaderValue(shader, "ScreenTexture", screen)
        shown = look.GRADE[ctx.indoors() and "interior" or "exterior"]
        last = getTickCount()
        update(last)
        addEventHandler("onClientHUDRender", root, frame, false, "high")
    end

    function module.start()
        if settings.post > 0 then
            startDrawing()
        end
    end

    function module.changed(name)
        if name ~= "post" then
            return
        end
        stopDrawing()
        module.start()
    end

    function module.stop()
        stopDrawing()
    end

    return module
end
