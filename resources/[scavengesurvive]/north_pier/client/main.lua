-- luacheck: read globals engineRestoreModel engineRestoreCOL
local x, y, z = -2681.4921875, 1933.8671875, 2.28
local ids, files, objects = {}, {}, {}
local function keep(list, element)
    if element then
        list[#list + 1] = element
    end
    return element
end

local function clear(list)
    for i = #list, 1, -1 do
        if isElement(list[i]) then
            destroyElement(list[i])
        end
        list[i] = nil
    end
end

local function unload()
    clear(objects)
    for i = #ids, 1, -1 do
        local id = ids[i]
        engineRestoreModel(id)
        engineRestoreCOL(id)
        engineFreeModel(id)
        ids[i] = nil
    end
    clear(files)
end

local function add(name, txd, distance)
    local solid = name == "pier"
    local id = keep(ids, engineRequestModel("object"))
    if not id then
        return false
    end
    local col = keep(files, engineLoadCOL(solid and "files/v2/pier.col" or "files/v2/detail.col"))
    if not col or not engineReplaceCOL(col, id) or not engineImportTXD(txd, id) then
        return false
    end
    local dff = keep(files, engineLoadDFF("files/v2/" .. name .. ".dff"))
    if not dff or not engineReplaceModel(dff, id, name == "panes") then
        return false
    end
    engineSetModelLODDistance(id, distance)
    local obj = keep(objects, createObject(id, x, y, z))
    if not obj then
        return false
    end
    setElementFrozen(obj, true)
    if not solid then
        setElementCollisionsEnabled(obj, false)
    end
    return true
end

local function sync()
    if not getElementData(resourceRoot, "northPier.ready", false) then
        unload()
        return
    end
    if #objects > 0 then
        return
    end
    local txd = keep(files, engineLoadTXD("files/v2/pier.txd", true))
    for _, part in ipairs({ { "pier", 265 }, { "radio", 250 }, { "fittings", 150 }, { "panes", 175 } }) do
        if not txd or not add(part[1], txd, part[2]) then
            unload()
            outputDebugString("north_pier: loading " .. part[1] .. " failed", 1)
            return
        end
    end
    local gen = keep(objects, createObject(920, x - 2.84, y + 4.84, z + 0.7374))
    if gen then
        setElementFrozen(gen, true)
        setElementCollisionsEnabled(gen, false)
    end
end
addEventHandler("onClientResourceStart", resourceRoot, sync)
addEventHandler("onClientElementDataChange", resourceRoot, function(key)
    if source == resourceRoot and key == "northPier.ready" then
        sync()
    end
end)
addEventHandler("onClientResourceStop", resourceRoot, unload)
