-- Voice chat HUD: tracks who is talking, draws the 3D overhead icons above them (dx, in the world) and gives the HUD
-- page its voice part (main.lua's view: the names of who is talking and the local player's transmitting stamp).
return function(ctx)
    local c = ctx.c
    local getState = ctx.getState
    local voiceLogic = ctx.voiceLogic
    local tr = ctx.tr

    local talkingPlayers = {} -- playerElement -> startTick
    local localPlayerTalking = false
    local listeners = nil -- how many hear the local player (server's voiceAudienceChanged), nil until it says

    local GREEN_ACCENT = tocolor(51, 255, 102, 255)

    local function stopped(player)
        talkingPlayers[player] = nil
        if player == localPlayer then
            localPlayerTalking = false
            listeners = nil
        end
    end

    local function started(player)
        if not isElement(player) or getElementType(player) ~= "player" then
            return
        end
        talkingPlayers[player] = getTickCount()
        if player == localPlayer then
            localPlayerTalking = true
        end
    end

    -- Event handlers to keep talkingPlayers state fresh and accurate
    addEventHandler("onClientPlayerVoiceStart", root, function()
        started(source)
    end)

    addEventHandler("onClientPlayerVoiceResumed", root, function()
        started(source)
    end)

    addEventHandler("onClientPlayerVoiceStop", root, function()
        stopped(source)
    end)

    addEventHandler("onClientPlayerVoicePause", root, function()
        stopped(source)
    end)

    addEventHandler("onClientPlayerQuit", root, function()
        stopped(source)
    end)

    addEventHandler("onClientElementDestroy", root, function()
        if getElementType(source) == "player" then
            stopped(source)
        end
    end)

    addEventHandler("onClientPlayerWasted", root, function()
        stopped(source)
    end)

    -- Server cancelled voice (e.g. muted or unauthenticated)
    addEventHandler("chatVoiceBlocked", root, function()
        if source == localPlayer then
            stopped(localPlayer)
        end
    end)

    addEventHandler("voiceAudienceChanged", root, function(count)
        if source == localPlayer then
            listeners = tonumber(count)
        end
    end)

    -- the players talking now, local player first, then by when they started; the dead and the gone are dropped
    local function speakers()
        local list = {}
        if isVoiceEnabled and not isVoiceEnabled() then
            return list
        end
        for player, startTick in pairs(talkingPlayers) do
            if isElement(player) and not isPedDead(player) then
                list[#list + 1] = {
                    player = player,
                    name = getPlayerName(player),
                    isLocal = player == localPlayer,
                    startTick = startTick or 0,
                }
            else
                talkingPlayers[player] = nil
            end
        end
        localPlayerTalking = talkingPlayers[localPlayer] ~= nil
        if not localPlayerTalking then
            listeners = nil
        end
        return voiceLogic.sortSpeakers(list)
    end

    local function draw3DOverhead(player, isLocal)
        local isStreamed = (player == localPlayer) or isElementStreamedIn(player)
        if not isStreamed or not isElementOnScreen(player) then
            return
        end
        local hx, hy, hz = getPedBonePosition(player, voiceLogic.HEAD_BONE)
        if not hx or not hy or not hz then
            return
        end
        hz = hz + voiceLogic.WORLD_OFFSET
        local sx, sy = getScreenFromWorldPosition(hx, hy, hz)
        if not sx or not sy then
            return
        end
        local cx, cy, cz = getCameraMatrix()
        local dist = getDistanceBetweenPoints3D(cx, cy, cz, hx, hy, hz)
        if dist > voiceLogic.MAX_DISTANCE or dist < 0.5 then
            return
        end
        -- Line of sight check: don't draw overhead icons through walls
        if not isLineOfSightClear(cx, cy, cz, hx, hy, hz, true, false, false, true, false, true, false, player) then
            return
        end
        local iconSize = voiceLogic.overheadScale(dist, c.sh)
        local iconColor
        if isLocal then
            iconColor = GREEN_ACCENT
        else
            local nr, ng, nb = getPlayerNametagColor(player)
            iconColor = tocolor(nr or 51, ng or 204, nb or 255, 230)
        end
        dxDrawImage(
            sx - iconSize / 2,
            sy - iconSize / 2,
            iconSize,
            iconSize,
            voiceLogic.ICON_PATH,
            0,
            0,
            0,
            iconColor,
            false
        )
    end

    -- every frame: the overhead icons above the players talking
    local function render()
        for _, s in ipairs(speakers()) do
            draw3DOverhead(s.player, s.isLocal)
        end
    end

    -- the HUD page's voice part (web/src/hud/types.ts VoiceView): the names of who is talking (the local player's
    -- marked) and, while the local player talks, the stamp with the channel; tone "bad" when nobody hears them
    local function view()
        local talking = {}
        for i, s in ipairs(speakers()) do
            talking[i] = voiceLogic.formatName(s.name, s.isLocal, tr)
        end
        local transmitting = nil
        if localPlayerTalking then
            local label, unheard = voiceLogic.indicatorTitle(getState().chatMode or 0, listeners, tr)
            transmitting = { label = label, tone = unheard and "bad" or nil }
        end
        return { talking = talking, transmitting = transmitting }
    end

    return {
        render = render,
        view = view,
        isTalking = function()
            return localPlayerTalking
        end,
    }
end
