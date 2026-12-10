-- Which MTA model an item type's object uses on this client: the SA-MP model loaded by the `samp_models` resource
-- while it is running, otherwise the vanilla stand-in chosen by data/model_map.lua (type.mtaModel). Also owns the
-- per-colour tint shaders for item types whose DefineItemType colour is not -1 (#96), and the lighting floor of the
-- RELIT types, stock garage doors whose baked vertex colours leave them near black.
-- Returns { FALLBACK, forType, forSamp, colourRgba, hasTint, applyTint, bounds, onChanged }.
return function()
    local models = loadstring(exports.lib:getModule("models"), "=lib/models.lua")()
    local M = { FALLBACK = 1271 }
    local cache = {}
    local tintShaders = {} -- colour key -> shader, or false when the shader could not be created
    local refreshers = {}
    -- item types whose stock model is too dark as a loose object (tint.fx Floor): the least vertex light they get
    -- by day, falling to NIGHT_FLOOR as night falls so they do not glow through the blackout
    local RELIT = { RustyMetal = true, CorPanel = true }
    local DAY_FLOOR = 0.55
    local NIGHT_FLOOR = 0.08
    local relitShaders = {}
    local retextureShaders = {} -- file and lighting mode -> shader, or false when it could not be created
    local WOOD_RAMP_DECK = "client/textures/woodramp_deck.png"
    -- Item types drawn with textures of the port's own instead of their colour: model texture name -> file. The
    -- Burnt Log's colour is pure black (0xFF000000), which multiplied the firewood textures into a black silhouette.
    local CRATE_PLANKS = "client/textures/crate_planks.png"
    local RETEXTURE = {
        BurntLog = { firewood1 = "client/textures/burntlog_bark.png", firewood2 = "client/textures/burntlog_end.png" },
        CorPanel = { sanpedock97 = "client/textures/corrugated_steel.png" },
        LargeBox = { Crate_B = "client/textures/large_box.png" },
        MediumBox = { CJ_SLATEDWOOD = CRATE_PLANKS, guns_wood = "client/textures/medium_box_stencil.png" },
        SmallBox = { CJ_SLATEDWOOD = CRATE_PLANKS },
        WeaponCrate = {
            SJMLAWEPCRAT1 = "client/textures/weapon_crate_planks.png",
            SJMLAWEPCRAT2 = "client/textures/weapon_crate_stencil.png",
        },
        RefineMachine = {
            CJ_GENERATOR3 = "client/textures/refining_machine_body.png",
            CJ_Panel2 = "client/textures/refining_machine_controls.png",
        },
        GasCan = { redcan = "client/textures/petrol_can.png" },
        Workbench = {
            ["CJ_LIGHTWOOD(E)"] = "client/textures/workbench_timber.png",
            cj_sheetmetal2 = "client/textures/workbench_steel.png",
        },
        RustyMetal = {
            des_woodslats1 = "client/textures/rusty_panel_wood.png",
            ws_corr_metal1 = "client/textures/rusty_panel_front.png",
            drvin_back = "client/textures/rusty_panel_back.png",
        },
        WoodPanel = { cratetop128 = WOOD_RAMP_DECK },
    }

    -- SA-MP's DefineItemType colour is 0xAARRGGBB ("0xFF000000" for BurntLog, -1 when unset).
    function M.colourRgba(colour)
        if not colour or colour == -1 then
            return nil
        end
        local n = tonumber(colour)
        if not n or n < 0 then
            return nil
        end
        local a = math.floor(n / 0x1000000) % 0x100
        local r = math.floor(n / 0x10000) % 0x100
        local g = math.floor(n / 0x100) % 0x100
        local b = n % 0x100
        return r / 255, g / 255, b / 255, a / 255
    end

    function M.hasTint(t)
        return t ~= nil and (RELIT[t.uname] == true or RETEXTURE[t.uname] ~= nil or M.colourRgba(t.colour) ~= nil)
    end

    -- GTA's own day/night balance (world/client/blackout.lua): night until 06:00, day from 07:00 to 20:00
    local function nightBalance()
        local h, m = getTime()
        local t = h * 60 + m
        if t < 360 or t >= 1260 then
            return 1
        elseif t < 420 then
            return (420 - t) / 60
        elseif t < 1200 then
            return 0
        end
        return (t - 1200) / 60
    end

    local function currentFloor()
        return DAY_FLOOR + (NIGHT_FLOOR - DAY_FLOOR) * nightBalance()
    end

    local function retextureShader(file, unlit, relit)
        local key = file .. (unlit and ":unlit" or "") .. (relit and ":relit" or "")
        if retextureShaders[key] == nil then
            local isRamp = file == WOOD_RAMP_DECK
            local shader = dxCreateShader(isRamp and "client/woodramp.fx" or "client/retexture.fx")
            local tex = shader and dxCreateTexture(file, "dxt1", true)
            local edgeTex = isRamp and tex and dxCreateTexture("client/textures/woodramp_frame.png", "dxt1", true)
            if tex and (not isRamp or edgeTex) then
                dxSetShaderValue(shader, "Tex", tex)
                if edgeTex then
                    dxSetShaderValue(shader, "EdgeTex", edgeTex)
                end
                if unlit then
                    dxSetShaderValue(shader, "Unlit", true)
                elseif relit then
                    dxSetShaderValue(shader, "Floor", currentFloor())
                    relitShaders[#relitShaders + 1] = shader
                end
            elseif shader then
                if tex then
                    destroyElement(tex)
                end
                destroyElement(shader)
                shader = nil
            end
            retextureShaders[key] = shader or false
        end
        return retextureShaders[key] or nil
    end

    local function tintShader(t, unlit)
        local relit = RELIT[t.uname] == true
        local key = tostring(t.colour) .. (unlit and ":unlit" or "") .. (relit and ":relit" or "")
        if tintShaders[key] == nil then
            local r, g, b, a = M.colourRgba(t.colour)
            if not r and relit then
                r, g, b, a = 1, 1, 1, 1
            end
            local shader = r and dxCreateShader("client/tint.fx") or nil
            if shader then
                dxSetShaderValue(shader, "Colour", r, g, b, a)
                if unlit then
                    dxSetShaderValue(shader, "Unlit", true)
                end
                if relit and not unlit then
                    dxSetShaderValue(shader, "Floor", currentFloor())
                    relitShaders[#relitShaders + 1] = shader
                end
            end
            tintShaders[key] = shader or false
        end
        return tintShaders[key] or nil
    end

    setTimer(function()
        local floor = currentFloor()
        for _, shader in ipairs(relitShaders) do
            dxSetShaderValue(shader, "Floor", floor)
        end
    end, 1000, 0)

    function M.applyTint(obj, t, unlit)
        local swaps = t and RETEXTURE[t.uname]
        if swaps then
            for texName, file in pairs(swaps) do
                local shader = retextureShader(file, unlit, RELIT[t.uname] == true)
                if shader and isElement(obj) then
                    engineApplyShaderToWorldTexture(shader, texName, obj)
                end
            end
            return
        end
        local shader = M.hasTint(t) and tintShader(t, unlit) or nil
        if shader and isElement(obj) then
            engineApplyShaderToWorldTexture(shader, "*", obj)
        end
    end

    local function sampModel(model)
        return models.resolve(model)
    end

    -- A SA-MP-only model id as this client can create it (the pitched tent's parts, shared/logic/tent.lua), or
    -- false while the pack is not running.
    function M.forSamp(model)
        local id = cache[model]
        if id == nil then
            id = sampModel(model)
            cache[model] = id
        end
        return id or false
    end

    function M.forType(t)
        if not t then
            return M.FALLBACK
        end
        if not t.sampOnly then
            return t.model
        end
        return M.forSamp(t.model) or t.mtaModel or M.FALLBACK
    end

    -- an object's model-space box, corrected for MTA's shifted getElementBoundingBox (lib/models.lua)
    M.bounds = models.bounds

    function M.onChanged(refresh)
        refreshers[#refreshers + 1] = refresh
    end

    -- a model resource (re)started or is stopping: every live object picks its model again
    addEventHandler("customModelsChanged", root, function()
        cache = {}
        for _, refresh in ipairs(refreshers) do
            refresh()
        end
    end)

    return M
end
