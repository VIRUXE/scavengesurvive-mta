-- Private ml_sageom model for this site. The stock bridge keeps its own collision.
-- luacheck: read globals sageomIsReady sageomReplaceCOL sageomRestoreCOL sageomGetModelBounds
-- luacheck: read globals sageomAddObject sageomRemoveObject
local model = 24991
local handle, installed
local x, y, z = -2681.4921875, 1933.8671875, 2.28

local function unload()
    if handle then
        sageomRemoveObject(handle)
        handle = nil
    end
    if installed then
        sageomRestoreCOL(model)
        installed = nil
    end
end

local function fail(message)
    unload()
    outputDebugString("north_pier: " .. message, 1)
end

-- ml_sageom 0.10 carries dynamic objects and their COL across world reloads.
local function install(tries)
    if not sageomIsReady() then
        if tries < 120 then
            setTimer(install, 500, 1, tries + 1)
        else
            fail("world did not load within 60 s")
        end
        return
    end
    if sageomGetModelBounds(model) then
        return fail("collision identifier already registered")
    end
    local file = fileOpen("files/v2/pier.col", true)
    if not file then
        return fail("cannot read pier.col")
    end
    local data = fileRead(file, fileGetSize(file))
    fileClose(file)
    installed = sageomReplaceCOL(data, model)
    if not installed then
        return fail("COL registration failed")
    end
    handle = sageomAddObject(model, x, y, z, 0, 0, 0, 0)
    if not handle then
        return fail("placement failed")
    end
    setElementData(resourceRoot, "northPier.ready", true, "broadcast", "deny")
    outputServerLog("north_pier: collision active")
end

addEventHandler("onResourceStart", resourceRoot, function()
    if type(sageomAddObject) ~= "function" or type(sageomReplaceCOL) ~= "function" then
        cancelEvent(true, "north_pier needs ml_sageom with dynamic objects")
        return
    end
    install(0)
end)
addEventHandler("onResourceStop", resourceRoot, function()
    setElementData(resourceRoot, "northPier.ready", false, "broadcast", "deny")
    unload()
end)
