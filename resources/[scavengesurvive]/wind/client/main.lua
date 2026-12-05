-- The wind on a client: the server's heading and strength, eased so nothing jumps, turned into GTA's own wind
-- vector every frame (it moves trees, flags, grass, smoke and rain). Indoors there is none, under a roof a quarter.
-- luacheck: read globals setWindVelocity resetWindVelocity getCameraInterior
-- luacheck: globals getWind
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=wind/" .. path))()
end
local logic = loadFile("shared/logic/wind.lua")

local EASE_S = 3.5 -- seconds: the displayed wind closes most of the gap to the server's in about 10
local SHELTERED = 0.25

local goal = { heading = 45, strength = 0, rate = 0 }
local shown = { heading = 45, strength = 0 }
local known = false

-- world's client can start after this one: until it runs, nowhere counts as sheltered. Asked a few times a
-- second, not every frame: it is a call into another resource.
local SHELTER_MS = 300
local shelter, shelterAt = false, 0
local function sheltered()
    local now = getTickCount()
    if now - shelterAt >= SHELTER_MS then
        shelterAt = now
        local world = getResourceFromName("world")
        shelter = world and getResourceState(world) == "running" and exports.world:isSheltered() == true or false
    end
    return shelter
end

-- signed shortest way round from a to b, degrees
local function turn(a, b)
    return (b - a + 180) % 360 - 180
end

function getWind()
    return shown.heading, shown.strength
end

addEventHandler("windChanged", resourceRoot, function(heading, strength, rate)
    goal.heading, goal.strength, goal.rate = heading, strength, rate or 0
    if not known then
        known = true
        shown.heading, shown.strength = heading, strength
    end
end)

addEventHandler("onClientPreRender", root, function(msSinceLast)
    local dt = msSinceLast / 1000
    goal.heading = (goal.heading + goal.rate * dt) % 360 -- keep turning between the server's updates
    local f = 1 - math.exp(-dt / EASE_S)
    shown.heading = (shown.heading + turn(shown.heading, goal.heading) * f) % 360
    shown.strength = shown.strength + (goal.strength - shown.strength) * f
    local k = 1
    if getCameraInterior() ~= 0 then
        k = 0
    elseif sheltered() then
        k = SHELTERED
    end
    local x, y, z = logic.gameVector(getTickCount(), shown.heading, shown.strength)
    setWindVelocity(x * k, y * k, z * k)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("windRequested", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    resetWindVelocity()
end)
