-- Night Vision and Thermal Vision on the wearer's screen (shared/logic/goggles.lua, server/goggles.lua). The server
-- says which vision the worn goggles show ("items.vision" element data: "nightvision", "thermalvision" or false);
-- this client then
--   switches on GTA's own vision (setCameraGoggleEffect): it relights every ped, vehicle and object the way the
--     goggles see them (all green, or the living as heat against a cold world) and adds its grain; the world's
--     buildings follow through the blackout shader (world/client/blackout.lua reads the same element data);
--   draws the goggles' picture over it (client/goggles_night.fx, goggles_thermal.fx): night vision's amplified
--     green through two tubes, thermal's heat palette on a coarse sensor, the picture dipping as the battery runs
--     low;
--   shows the battery left under the picture.
-- The goggles key (the "goggles" command, J unless rebound) asks the server to switch them on or off. With a
-- Flashlight in the hand the key is shared and client/flashlight.lua answers it: a tap is the Flashlight's, a hold
-- switches the goggles.
-- ctx = { goggles, lang, torch }
-- luacheck: read globals setCameraGoggleEffect dxCreateScreenSource dxUpdateScreenSource playSFX
return function(ctx)
    local goggles, lang = ctx.goggles, ctx.lang
    local KEY = "j"
    local SHADERS = { nightvision = "client/goggles_night.fx", thermalvision = "client/goggles_thermal.fx" }
    local WARM_MS = 900 -- the picture comes up over this long
    local SENSOR_ROWS = 240 -- the thermal sensor's lines
    local CLICK = { "genrl", 143, 64 } -- GTA's own goggles click (SND_BANK_GENRL_WEAPONS, NIGHT_VISION)

    local mode = "normal"
    local vision = false -- "items.vision", kept ahead of the element data (the change event fires before it changes)
    local onDuty = false -- "staff.duty", likewise
    local screenSource, shader
    local switchedAt = 0
    local dip, dipUntil = 1, 0

    -- the battery line is the ui resource's action text, sent only when what it says changes
    local shownHint = nil -- the line on show, or nil

    local function hint(line, tone)
        local key = line and (line .. "|" .. tostring(tone)) or nil
        if key == shownHint then
            return
        end
        local res = getResourceFromName("ui")
        if not res or getResourceState(res) ~= "running" then
            return -- asked again on the next call
        end
        local ok = pcall(function()
            if line then
                exports.ui:actionTextShow(line, 0, tone, "goggles")
            else
                exports.ui:actionTextHide("goggles")
            end
        end)
        if ok then
            shownHint = key
        end
    end

    -- ui started (again): it holds nothing of ours, so the next call sends the line anew
    addEventHandler("onClientResourceStart", root, function(res)
        if getResourceName(res) == "ui" then
            shownHint = nil
        end
    end)

    local function free()
        if isElement(shader) then
            destroyElement(shader)
        end
        if isElement(screenSource) then
            destroyElement(screenSource)
        end
        shader, screenSource = nil, nil
        hint(nil)
    end

    local function click()
        local sound = playSFX(unpack(CLICK))
        if sound then
            setSoundVolume(sound, 0.6)
        end
    end

    local function apply()
        local next = SHADERS[vision] and vision or "normal"
        if isPedDead(localPlayer) or onDuty then
            next = "normal"
        end
        if next == mode then
            return
        end
        mode = next
        setCameraGoggleEffect(mode, true)
        click()
        free()
        if mode == "normal" then
            return
        end
        local sw, sh = guiGetScreenSize()
        screenSource = dxCreateScreenSource(sw, sh)
        shader = screenSource and dxCreateShader(SHADERS[mode]) or nil
        if not shader then
            return free() -- GTA's own vision still shows, without the goggles' picture
        end
        dxSetShaderValue(shader, "ScreenTexture", screenSource)
        if mode == "nightvision" then
            dxSetShaderValue(shader, "Aspect", sw / sh, 1)
        else
            dxSetShaderValue(shader, "Sensor", SENSOR_ROWS * sw / sh, SENSOR_ROWS)
        end
        switchedAt = getTickCount()
    end

    local function batteryLeft()
        return tonumber(getElementData(localPlayer, "items.eyesBattery")) or 0
    end

    local function draw()
        if mode == "normal" or not shader then
            return
        end
        local now = getTickCount()
        local left = batteryLeft()
        -- a battery running low makes the picture dip for a few frames now and then
        if now >= dipUntil then
            local low = left <= goggles.LOW and (1 - left / goggles.LOW) or 0
            if math.random() < 0.02 + 0.1 * low and low > 0 then
                dip, dipUntil = 0.35 + 0.4 * math.random(), now + 40 + math.random(120)
            else
                dip, dipUntil = 1, now + 60
            end
        end
        local warm = math.min(1, (now - switchedAt) / WARM_MS)
        local sw, sh = guiGetScreenSize()
        -- sampled now, so what was drawn before this (hunger's blur, the toxic cast) is seen through the goggles too
        dxUpdateScreenSource(screenSource, true)
        dxSetShaderValue(shader, "Power", dip * warm)
        if mode == "nightvision" then
            dxSetShaderValue(shader, "Time", (now % 100000) / 1000)
        end
        dxDrawImage(0, 0, sw, sh, shader)
        hint(lang.format("common.inventory.batteryLevel", left), left <= goggles.LOW and "bad" or nil)
    end

    addCommandHandler("goggles", function()
        if ctx.torch.takesKey() then
            return
        end
        if getElementData(localPlayer, "items.eyes") and not isPedDead(localPlayer) then
            triggerServerEvent("gogglesToggleRequested", localPlayer)
        end
    end)

    addEventHandler("onClientElementDataChange", localPlayer, function(key, _, value)
        if key == "items.vision" then
            vision = value or false
            apply()
        elseif key == "staff.duty" then
            onDuty = value == true
            apply()
        end
    end, false)

    -- the dead see nothing through them, and the server takes them off
    addEventHandler("onClientPlayerWasted", localPlayer, function()
        vision = false
        apply()
    end)

    addEventHandler("onClientResourceStart", resourceRoot, function()
        -- MTA uses the original default key to reactivate a saved remap for this resource.
        bindKey(KEY, "down", "goggles")
        -- under the HUD like hunger's screen effect, and after it
        addEventHandler("onClientHUDRender", root, draw, true, "low")
        vision = getElementData(localPlayer, "items.vision") or false
        onDuty = getElementData(localPlayer, "staff.duty") == true
        apply()
    end)

    addEventHandler("onClientResourceStop", resourceRoot, function()
        free()
        setCameraGoggleEffect("normal")
    end)
end
