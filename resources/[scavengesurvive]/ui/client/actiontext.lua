-- The action text: one centred line per player that every message replaces ("Equipped", "Trunk locked",
-- "Extra 2 slots required"), font 1 0.30/1.50 white with outline, wrapped at 200 units. Upstream shows it at
-- y 350 (action-text include; verified on the footage). ms = 0 keeps it until the next message or hide().
-- A long one that would run into the driver's dashboard is moved up to end above it (hud's bottomSafeY).
return function(ctx)
    local canvas, c, draw = ctx.canvas, ctx.c, ctx.draw
    local WHITE = tocolor(255, 255, 255, 255)
    local Y, WIDTH, LX, LY = 350, 200, 0.3, 1.5
    local MARGIN = 4 -- canvas units kept clear above the dashboard
    local slot = nil
    local safe = { at = nil, y = 480 }
    local M = {}

    -- the canvas y the text must end above: hud's bottomSafeY (480, or the dashboard's top while one shows), asked
    -- once a frame; 480 while hud is not running
    local function bottomSafeY()
        local now = getTickCount()
        if safe.at ~= now then
            safe.at, safe.y = now, 480
            local res = getResourceFromName("hud")
            if res and getResourceState(res) == "running" then
                local ok, y = pcall(function()
                    return exports.hud:bottomSafeY()
                end)
                safe.y = ok and tonumber(y) or 480
            end
        end
        return safe.y
    end

    -- the wrapped text's height in canvas units at this resolution
    local function heightOf(text)
        local font = canvas.font(1)
        local scaleY = canvas.textScale(c, LY, 1)
        local scaleX = scaleY * canvas.xScale(1, LX, LY)
        local _, h = dxGetTextSize(text, canvas.len(c, WIDTH), scaleX, scaleY, font, true)
        return (h or dxGetFontHeight(scaleY, font)) / c.s
    end

    function M.show(text, ms)
        ms = tonumber(ms) or 0
        text = tostring(text)
        slot = { text = text, until_ = ms > 0 and (getTickCount() + ms) or nil, h = heightOf(text) }
        return true
    end

    function M.hide()
        slot = nil
        return true
    end

    function M.draw()
        if not slot then
            return
        end
        if slot.until_ and getTickCount() > slot.until_ then
            slot = nil
            return
        end
        draw.text({
            text = slot.text,
            x = 320,
            y = math.min(Y, bottomSafeY() - MARGIN - slot.h),
            font = 1,
            lx = LX,
            ly = LY,
            colour = WHITE,
            align = "center",
            outline = 1,
            width = WIDTH,
        })
    end

    return M
end
