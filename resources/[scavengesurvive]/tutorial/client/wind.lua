-- No wind noise in the tutorial room. GTA's weather audio plays two wind loops (frontend bank slot 0, sounds 29
-- and 30) wherever the camera is in interior 0, louder the higher it is: the room stands 300 m up in interior 0, so
-- players heard a gale in a closed white room even with the wind resource's vector at nothing. The loops are
-- switched off while this client is in a tutorial dimension (a session or a staff member watching one) and given
-- back when it leaves.
-- luacheck: read globals setWorldSoundEnabled
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=tutorial/" .. path))()
end
local logic = loadFile("shared/logic/tutorial.lua")

local WIND_GROUP = 0 -- SND_BANK_SLOT_FRONTEND_GAME
local WIND_SOUNDS = { 29, 30 } -- CAEWeatherAudioEntity::Service
local muted = false

local function mute(on)
    if on == muted then
        return
    end
    muted = on
    for _, index in ipairs(WIND_SOUNDS) do
        setWorldSoundEnabled(WIND_GROUP, index, not on, true)
    end
end

local function update(dim)
    mute(dim >= logic.DIMENSION_BASE and dim < logic.DIMENSION_BASE + logic.DIMENSION_COUNT)
end

addEventHandler("onClientElementDimensionChange", localPlayer, function(_, dim)
    update(dim)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    update(getElementDimension(localPlayer))
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    mute(false)
end)
