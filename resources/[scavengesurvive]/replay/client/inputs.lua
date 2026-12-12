-- What the followed character pressed, read and had open at the replay clock, drawn with dx: the keys as a row of
-- labels above the timeline (a tap stays lit a moment so it can be seen at any speed), the HUD's key-action lines at
-- the top right where the player saw them, and the window they had open (an item list, a dialog, the keypad) in a
-- box at the centre. The entries come with each actor (session.actors[char].inputs, server/session.lua takeInputs):
-- { t, k = mask of shared/logic/keys.lua's actions, kt = key-action text, vt = window text }, one per change. The
-- texts were recorded in the player's language and are shown as they were.
return function(ctx)
    local lang = ctx.lang
    local keys = ctx.keys
    local interp = ctx.interp

    local LINGER_MS = 700 -- a key pressed this long ago still shows, fading

    -- the last entry at or before t
    local function at(list, t)
        local i = interp.find(list, t)
        return i, list[i]
    end

    local function fits(action, inVehicle)
        return action.on == "any" or (inVehicle and action.on == "vehicle") or (not inVehicle and action.on == "foot")
    end

    -- { { label, alpha } } of the actions down at t, and of those let go within LINGER_MS, faded
    local function pressed(list, i, t, inVehicle)
        local out, seen = {}, {}
        for j = i, 1, -1 do
            local alpha = 255
            if j < i then
                -- this entry's keys were let go when the next entry began
                local age = t - list[j + 1].t
                if age > LINGER_MS then
                    break
                end
                alpha = math.floor(255 * math.max(0.25, 1 - age / LINGER_MS))
            end
            for n, action in ipairs(keys.ACTIONS) do
                if not seen[n] and keys.has(list[j].k, n) and fits(action, inVehicle) then
                    seen[n] = true
                    out[#out + 1] = { n = n, label = lang.text(keys.LABELS[action.name]), alpha = alpha }
                end
            end
        end
        table.sort(out, function(a, b)
            return a.n < b.n
        end)
        return out
    end

    local function drawKeys(list, sw, sh)
        local font, scale = "default-bold", math.max(1, sh / 900)
        local h = dxGetFontHeight(scale, font) + 8
        local widths, total = {}, 0
        for i, p in ipairs(list) do
            widths[i] = dxGetTextWidth(p.label, scale, font) + 16
            total = total + widths[i] + 6
        end
        local x = (sw - total) / 2
        local y = sh - 64 - 18 - h - 14 -- above the timeline (ui.lua's bar)
        for i, p in ipairs(list) do
            dxDrawRectangle(x, y, widths[i], h, tocolor(20, 20, 20, math.floor(p.alpha * 0.85)))
            dxDrawRectangle(x, y + h - 3, widths[i], 3, tocolor(255, 200, 60, p.alpha))
            dxDrawText(
                p.label,
                x,
                y,
                x + widths[i],
                y + h,
                tocolor(255, 255, 255, p.alpha),
                scale,
                font,
                "center",
                "center"
            )
            x = x + widths[i] + 6
        end
    end

    local function drawKeyText(text, sw, sh)
        local scale = math.max(0.8, sh / 800)
        local x, y = sw * 0.97, sh * 0.12
        dxDrawText(text, 1, y + 1, x + 1, sh, tocolor(0, 0, 0, 230), scale, "default-bold", "right")
        dxDrawText(text, 0, y, x, sh, tocolor(255, 255, 255, 255), scale, "default-bold", "right")
    end

    local function drawView(text, sw, sh)
        local scale = math.max(0.8, sh / 900)
        local _, breaks = text:gsub("\n", "")
        local w = sw * 0.34
        local h = math.min(sh * 0.5, (breaks + 1) * dxGetFontHeight(scale, "default-bold") + 20)
        local x, y = (sw - w) / 2, sh * 0.2
        dxDrawRectangle(x, y, w, h, tocolor(0, 0, 0, 190))
        dxDrawText(
            text,
            x + 10,
            y + 8,
            x + w - 10,
            y + h - 4,
            tocolor(255, 255, 255, 235),
            scale,
            "default-bold",
            "left",
            "top",
            true
        )
    end

    -- actor: the followed one ({ inputs, samples }); t: the clock
    local function draw(actor, t)
        local list = actor and actor.inputs
        if not list or #list == 0 then
            return
        end
        local i, e = at(list, t)
        if not e then
            return
        end
        local _, s = at(actor.samples or {}, t)
        local inVehicle = s and s.veh ~= nil or false
        local sw, sh = guiGetScreenSize()
        local down = pressed(list, i, t, inVehicle)
        if #down > 0 then
            drawKeys(down, sw, sh)
        end
        if e.kt and e.kt ~= "" then
            drawKeyText(e.kt, sw, sh)
        end
        if e.vt and e.vt ~= "" then
            drawView(e.vt, sw, sh)
        end
    end

    return { draw = draw }
end
