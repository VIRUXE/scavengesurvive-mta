-- No zone name in the tutorial room. The room stands over Las Venturas, so GTA showed "Las Venturas" each time a
-- player spawned in it. The area name is hidden while this client is in a tutorial dimension and given back when it
-- leaves. hud shows its stock set again after every spawn (characterStatsSynced), so this handler runs after it.
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=tutorial/" .. path))()
end
local logic = loadFile("shared/logic/tutorial.lua")

local hidden = false

local function inRoom(dim)
    return dim >= logic.DIMENSION_BASE and dim < logic.DIMENSION_BASE + logic.DIMENSION_COUNT
end

local function update(dim)
    local want = inRoom(dim or getElementDimension(localPlayer))
    if want then
        setPlayerHudComponentVisible("area_name", false)
    elseif hidden then
        setPlayerHudComponentVisible("area_name", true)
    end
    hidden = want
end

addEventHandler("onClientElementDimensionChange", localPlayer, function(_, dim)
    update(dim)
end)

addEventHandler("characterStatsSynced", root, function()
    if hidden then
        update()
    end
end, true, "low")

addEventHandler("onClientPlayerSpawn", localPlayer, function()
    update()
end, false, "low")

addEventHandler("onClientResourceStart", resourceRoot, function()
    update()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if hidden then
        setPlayerHudComponentVisible("area_name", true)
    end
end)
