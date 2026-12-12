-- No zone name in the tutorial room. The room stands over Las Venturas, so the zone name read "Las Venturas" each
-- time a player spawned in it. hud's area name slip is hidden (exports.hud:setAreaNameHidden) while this client is in
-- a tutorial dimension and given back when it leaves. hud is asked again when it starts, as it forgets the setting.
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=tutorial/" .. path))()
end
local logic = loadFile("shared/logic/tutorial.lua")

local hidden = false

-- hud's area name slip hidden or not; hud may not be running (it asks again when it starts)
local function areaName(hide)
    local res = getResourceFromName("hud")
    if res and getResourceState(res) == "running" then
        exports.hud:setAreaNameHidden(hide)
    end
end

local function inRoom(dim)
    return dim >= logic.DIMENSION_BASE and dim < logic.DIMENSION_BASE + logic.DIMENSION_COUNT
end

local function update(dim)
    local want = inRoom(dim or getElementDimension(localPlayer))
    if want then
        areaName(true)
    elseif hidden then
        areaName(false)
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

addEventHandler("onClientResourceStart", root, function(res)
    if hidden and getResourceName(res) == "hud" then
        areaName(true)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if hidden then
        areaName(false)
    end
end)
