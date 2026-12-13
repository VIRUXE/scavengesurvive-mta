-- Voice chat HUD logic: the talking list's names, the transmitting stamp's text and the 3D overhead icons' scale. The
-- list and the stamp are drawn by the HUD page (web/src/hud, VoiceView); the overhead icons stay dx in the world.

local MAX_DISTANCE = 40.0 -- chat.LOCAL_RANGE (40 m)
local HEAD_BONE = 8 -- GTA ped head bone
local WORLD_OFFSET = 0.4 -- 0.4 m above head bone
local ICON_PATH = "images/voice.png"

-- The channel names by chat mode (chat.MODE: 0 local, 1 global, 2 radio, 3 admin), as the stamp writes them.
-- lang:begin
local MODE_NAMES = {
    [0] = "hud.voice.channelLocal",
    [1] = "hud.voice.channelGlobal",
    [2] = "common.mode.radio",
    [3] = "common.mode.staff",
}
-- lang:end

local function english(key)
    return exports.data:t("en", key)
end

-- The transmitting stamp's text while the local player talks. listeners: how many hear them (the server's count),
-- nil until it arrives; 0 says nobody does. The frequency is the radio readout's (radio resource), so radio mode
-- shows only "Radio" here. tr: the client's lang.text (English elsewhere). Returns the text and whether nobody
-- hears.
local function indicatorTitle(mode, listeners, tr)
    tr = tr or english
    local channel = tr(MODE_NAMES[mode] or MODE_NAMES[0])
    if listeners == 0 then
        return string.format(tr("hud.voice.nobodyHears"), channel), true
    elseif listeners == 1 then
        return string.format(tr("hud.voice.talkingOneListener"), channel), false
    elseif listeners then
        return string.format(tr("hud.voice.talkingListeners"), channel, listeners), false
    end
    return string.format(tr("hud.voice.talking"), channel), false
end

-- A talking player's name in the list: the local player's own is marked
local function formatName(name, isLocal, tr)
    tr = tr or english
    if isLocal then
        return string.format(tr("hud.voice.nameYou"), name or "Player")
    end
    return name or "Player"
end

-- Sorts speakers: local player first, then sorted by start tick ascending, then name
local function sortSpeakers(speakers)
    table.sort(speakers, function(a, b)
        if a.isLocal ~= b.isLocal then
            return a.isLocal == true
        end
        if (a.startTick or 0) ~= (b.startTick or 0) then
            return (a.startTick or 0) < (b.startTick or 0)
        end
        return (a.name or "") < (b.name or "")
    end)
    return speakers
end

-- Computes 3D overhead voice icon size in pixels based on camera distance
-- Non-linear scaling: 81 px at 1-2 m, 68 px at 5 m, 45 px at 10 m, 30 px at 20 m (scaled for 1080p)
local function overheadScale(distance, screenH)
    distance = math.max(1.0, distance or 1.0)
    local s = (screenH or 480) / 480
    local base = 80.0 * s
    local size = base / (distance ^ 0.6)
    return math.max(12.0 * s, math.min(36.0 * s, size))
end

return {
    MAX_DISTANCE = MAX_DISTANCE,
    HEAD_BONE = HEAD_BONE,
    WORLD_OFFSET = WORLD_OFFSET,
    ICON_PATH = ICON_PATH,
    MODE_NAMES = MODE_NAMES,
    indicatorTitle = indicatorTitle,
    formatName = formatName,
    sortSpeakers = sortSpeakers,
    overheadScale = overheadScale,
}
