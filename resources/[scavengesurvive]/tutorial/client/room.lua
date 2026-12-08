-- A single, client-local room in the session's dimension. The server waits for its collision before spawning.
-- luacheck: globals isRoomSheltered
-- luacheck: read_globals setColorFilter resetColorFilter setWorldProperty resetWorldProperty setElementLighting
local modelLoader = loadstring(exports.lib:getModule("model_loader"), "=lib/model_loader.lua")()
local loader = modelLoader.new()
local logic = modelLoader.loadLuaFile("shared/logic/tutorial.lua", "=tutorial/shared/logic/tutorial.lua")
local room = logic.ROOM
local model, object, dimension
local ready, ending, prepareUntil, warned
local lit = false
local viewing = false -- the room is a spectator's copy (updateView below)
local LIGHT = { AmbientColor = 128, AmbientObjColor = 153, DirectionalColor = 80 }

local function lightRoom(on)
    if lit == on then
        return
    end
    lit = on
    -- Override the render properties only. The clock, weather blends and personal weather stay in sync.
    if on then
        setColorFilter(0, 0, 0, 0, 0, 0, 0, 0)
        for property, level in pairs(LIGHT) do
            setWorldProperty(property, level, level, level)
        end
    else
        resetColorFilter()
        for property in pairs(LIGHT) do
            resetWorldProperty(property)
        end
    end
end

local function destroyRoom()
    lightRoom(false)
    if isElement(object) then
        destroyElement(object)
    end
    object, dimension, prepareUntil, ready, viewing = nil, nil, nil, false, false
end

function isRoomSheltered()
    return ready and isElement(object) and getElementDimension(localPlayer) == dimension
end

addEventHandler("tutorialRoomPrepare", localPlayer, function(dim)
    if dimension ~= dim then
        destroyRoom()
    end
    dimension, ending, prepareUntil = dim, false, getTickCount() + logic.ROOM_RETRY_MS
    if not model then
        local err
        model, err = loader.loadModel({ dff = "tutorial_room", txd = "tutorial_room", dist = 120 })
        if not model then
            loader.freeAll()
            prepareUntil = nil
            if not warned then
                warned = true
                outputDebugString("tutorial room: " .. err, 1)
            end
        end
    end
end)

addEventHandler("onClientPreRender", root, function()
    if not prepareUntil or ending or getElementDimension(localPlayer) ~= dimension then
        return
    end
    if getTickCount() > prepareUntil then
        prepareUntil = nil
        return
    end
    if not isElement(object) then
        object = createObject(model, room.x, room.y, room.z)
        if not object then
            prepareUntil = nil
            return
        end
        setElementDimension(object, dimension)
        setElementFrozen(object, true)
        setObjectBreakable(object, false)
        setElementStreamable(object, false)
    end
    if not isElementStreamedIn(object) then
        return
    end
    -- Hit the room itself at floor height, skipping peds and vehicles. Loading a COL file alone does not prove
    -- the object has been inserted into GTA's collision world yet.
    local x, y = logic.SPAWN.x, logic.SPAWN.y
    local hit, _, _, z, element = processLineOfSight(x, y, room.z + 2, x, y, room.z - 1, false, false, false, true)
    if hit and element == object and math.abs(z - room.z) < 0.05 then
        ready = true
        prepareUntil = nil
        lightRoom(true)
        triggerServerEvent("tutorialRoomReady", localPlayer, dimension)
    end
end)

-- The game recalculates ped lighting from its contact surface and ambient light each frame.
if setElementLighting then
    addEventHandler("onClientPedsProcessed", root, function()
        if isRoomSheltered() then
            setElementLighting(localPlayer, 0.8)
        end
    end)
end

addEventHandler("tutorialEnded", localPlayer, function()
    ending = true
    -- Keep the floor until the server takes the player out of the room's dimension.
    if getElementDimension(localPlayer) ~= dimension then
        destroyRoom()
    end
end)

-- A client put in a tutorial dimension with no session of its own (a staff member spectating, parked in the target's
-- dimension) builds a copy of the room to look at: it is created only on the tutorial player's client otherwise, and
-- the spectator saw the Bobcat and kit floating in the sky. Never ready, so it shelters nobody.

local function inTutorialDimension(dim)
    return dim >= logic.DIMENSION_BASE and dim < logic.DIMENSION_BASE + logic.DIMENSION_COUNT
end

local function updateView(dim)
    local want = inTutorialDimension(dim) and not getElementData(localPlayer, "tutorial.active")
    if viewing and (not want or dim ~= dimension) then
        destroyRoom()
    end
    if not want or viewing then
        return
    end
    if not model then
        model = loader.loadModel({ dff = "tutorial_room", txd = "tutorial_room", dist = 120 })
        if not model then
            loader.freeAll()
            return
        end
    end
    object = createObject(model, room.x, room.y, room.z)
    if not object then
        return
    end
    viewing, dimension = true, dim
    setElementDimension(object, dim)
    setElementFrozen(object, true)
    setObjectBreakable(object, false)
    setElementStreamable(object, false)
    lightRoom(true)
end

addEventHandler("onClientElementDimensionChange", localPlayer, function(_, dim)
    if ending and dim ~= dimension then
        destroyRoom()
    elseif not viewing then
        lightRoom(isRoomSheltered() == true)
    end
    updateView(dim)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    updateView(getElementDimension(localPlayer))
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    destroyRoom()
    loader.freeAll()
end)
