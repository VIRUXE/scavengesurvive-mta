-- Isolated trial. Keep the originals until every model is in place.
local x, y, z = 1320.84375, 266.6875, 18.5515625
local yaw = 156
local cos, sin = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
local models, handles, parts, dressing, removed = {}, {}, {}, {}, {}
local stock = {
    { 12847, 4, x, y, 22.8515625, 0 },
    { 13224, 4, x, y, 22.8515625, 0 },
    { 12848, 4, 1333.3515625, 271.0078125, 19.5546875, 0 },
}

local function clear(list)
    for i = #list, 1, -1 do
        if isElement(list[i]) then
            destroyElement(list[i])
        end
        list[i] = nil
    end
end

local function restore()
    for _, row in ipairs(removed) do
        restoreWorldModel(unpack(row))
    end
    removed = {}
    clear(dressing)
    clear(parts)
    for _, id in ipairs(models) do
        engineRestoreModel(id)
        engineRestoreCOL(id)
        engineFreeModel(id)
    end
    models = {}
    clear(handles)
end

local function keep(element)
    if element then
        handles[#handles + 1] = element
    end
    return element
end

local function install(name, txd)
    local id = engineRequestModel("object")
    if not id then
        return false
    end
    models[#models + 1] = id
    local solid = name == "shell"
    local col = keep(engineLoadCOL(solid and "files/shell.col" or "files/visual.col"))
    if not col or not engineReplaceCOL(col, id) or not engineImportTXD(txd, id) then
        return false
    end
    local dff = keep(engineLoadDFF("files/" .. name .. ".dff"))
    if not dff or not engineReplaceModel(dff, id, false) then
        return false
    end
    engineSetModelLODDistance(id, solid and 240 or 155)
    local obj = createObject(id, x, y, z, 0, 0, yaw)
    if not obj then
        return false
    end
    parts[#parts + 1] = obj
    setElementFrozen(obj, true)
    setElementDoubleSided(obj, true)
    if not solid then
        setElementCollisionsEnabled(obj, false)
    end
    return true
end

local function furnish()
    local px, py = getElementPosition(localPlayer)
    local dist = (px - x) ^ 2 + (py - y) ^ 2
    if dist > 165 ^ 2 or getElementInterior(localPlayer) ~= 0 or getElementDimension(localPlayer) ~= 0 then
        clear(dressing)
    elseif dist < 135 ^ 2 and #dressing == 0 then
        for _, p in ipairs(stillwaterProps) do
            local obj =
                createObject(p[1], x + p[2] * cos - p[3] * sin, y + p[2] * sin + p[3] * cos, z + p[4], 0, 0, yaw + p[5])
            if obj then
                setElementFrozen(obj, true)
                if p[6] ~= 1 then
                    setObjectScale(obj, p[6])
                end
                if not p[7] then
                    setElementCollisionsEnabled(obj, false)
                end
                dressing[#dressing + 1] = obj
            end
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    local txd = keep(engineLoadTXD("files/mill.txd", true))
    for _, name in ipairs({ "shell", "gantry", "tanks", "line", "post", "growth", "lamps" }) do
        if not txd or not install(name, txd) then
            restore()
            outputDebugString("stillwater: failed loading " .. name .. ", retained stock plant", 1)
            return
        end
    end
    for _, row in ipairs(stock) do
        if not removeWorldModel(unpack(row)) then
            restore()
            outputDebugString("stillwater: could not hide model " .. row[1], 1)
            return
        end
        removed[#removed + 1] = row
    end
    furnish()
    setTimer(furnish, 1500, 0)
    outputDebugString("stillwater: Montgomery factory ready", 3)
end)
addEventHandler("onClientResourceStop", resourceRoot, restore)
