-- Ghosting for /replay show (server/protect.lua): a player watching a replay of their own character, and the vehicle
-- they sit in, carry "replay.shield" ("held" or "grace" on the player, the player on the vehicle) while they watch and
-- for the grace after. On every client, joiners included (the data is broadcast), they are see-through and collide
-- with no other player, ped or vehicle; streamed-in elements get the same. While this client runs a replay of its own
-- (client/main.lua hides every live element) no alpha is touched here; main calls refresh() once it has put the live
-- elements back. The viewer's own client shows the grace countdown.
-- ctx = { lang, viewing() -> bool }
return function(ctx)
    local lang = ctx.lang
    local M = {}

    local KEY = "replay.shield"
    local ALPHA = 120
    local KINDS = { player = true, vehicle = true, ped = true }
    local shielded = {} -- element -> alpha it had before
    local unshieldedWhileViewing = {} -- element -> alpha to give back at refresh()
    local graceEnds = nil

    local function each(fn)
        for kind in pairs(KINDS) do
            for _, el in ipairs(getElementsByType(kind, root, true)) do
                fn(el)
            end
        end
    end

    local function collide(el, on)
        each(function(other)
            if other ~= el and not shielded[other] then
                setElementCollidableWith(el, other, on)
            end
        end)
    end

    local function apply(el)
        if not shielded[el] then
            shielded[el] = ctx.viewing() and 255 or getElementAlpha(el)
            unshieldedWhileViewing[el] = nil
        end
        if not ctx.viewing() then
            setElementAlpha(el, ALPHA)
        end
        collide(el, false)
    end

    local function remove(el)
        local alpha = shielded[el]
        if alpha == nil then
            return
        end
        shielded[el] = nil
        if not isElement(el) then
            return
        end
        if ctx.viewing() then
            unshieldedWhileViewing[el] = alpha
        else
            setElementAlpha(el, alpha)
        end
        collide(el, true)
    end

    local function check(el)
        if not isElement(el) or not KINDS[getElementType(el)] then
            return
        end
        local v = getElementData(el, KEY)
        if v ~= nil and v ~= false then
            apply(el)
        else
            remove(el)
        end
    end

    -- client/main.lua: its replay ended and the live elements have their alpha back
    function M.refresh()
        for el, alpha in pairs(unshieldedWhileViewing) do
            if isElement(el) then
                setElementAlpha(el, alpha)
            end
        end
        unshieldedWhileViewing = {}
        for el in pairs(shielded) do
            if isElement(el) then
                setElementAlpha(el, ALPHA)
            end
        end
    end

    -- everything back, on this resource's stop
    function M.clear()
        for el, alpha in pairs(shielded) do
            if isElement(el) then
                setElementAlpha(el, alpha)
                collide(el, true)
            end
        end
        shielded = {}
    end

    addEventHandler("onClientElementDataChange", root, function(key)
        if key == KEY then
            check(source)
        end
    end)

    addEventHandler("onClientElementStreamIn", root, function()
        if not KINDS[getElementType(source)] then
            return
        end
        if shielded[source] or getElementData(source, KEY) then
            apply(source)
            return
        end
        for el in pairs(shielded) do
            if isElement(el) then
                setElementCollidableWith(el, source, false)
            end
        end
    end)

    addEventHandler("onClientElementDestroy", root, function()
        shielded[source], unshieldedWhileViewing[source] = nil, nil
    end)

    addEventHandler("onClientPlayerQuit", root, function()
        shielded[source], unshieldedWhileViewing[source] = nil, nil
    end)

    addEventHandler("replayGraceStarted", localPlayer, function(seconds)
        graceEnds = getTickCount() + (tonumber(seconds) or 0) * 1000
    end)

    addEventHandler("onClientRender", root, function()
        if not graceEnds then
            return
        end
        local left = math.ceil((graceEnds - getTickCount()) / 1000)
        if left <= 0 or getElementData(localPlayer, KEY) ~= "grace" then
            graceEnds = nil
            return
        end
        local sw, sh = guiGetScreenSize()
        local text = lang.format("Replay protection: %d s", left)
        dxDrawText(text, 1, sh * 0.22 + 1, sw + 1, sh * 0.22 + 31, tocolor(0, 0, 0, 220), 1.6, "default-bold", "center")
        dxDrawText(text, 0, sh * 0.22, sw, sh * 0.22 + 30, tocolor(120, 220, 255, 255), 1.6, "default-bold", "center")
    end)

    -- whatever was shielded before this resource started on this client
    for _, kind in ipairs({ "player", "vehicle" }) do
        for _, el in ipairs(getElementsByType(kind)) do
            check(el)
        end
    end

    return M
end
