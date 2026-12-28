-- ml_sageom indexes the stock placements. shell.col includes the opened fence.
local installed = {}
local function restore()
    for _, id in ipairs(installed) do
        sageomRestoreCOL(id)
    end
    installed = {}
end

local function replace(id, path)
    local f = fileOpen(path, true)
    if not f then
        return false
    end
    local bytes = fileRead(f, fileGetSize(f))
    fileClose(f)
    local ok, err = sageomReplaceCOL(bytes, id)
    if not ok then
        outputDebugString("stillwater: " .. tostring(err), 1)
        return false
    end
    installed[#installed + 1] = id
    return true
end

local function install()
    if not replace(12847, "files/native.col") or not replace(12848, "files/visual.col") then
        restore()
        return false
    end
    outputServerLog("stillwater: factory and gate collisions ready")
    return true
end

-- At a server start the module is still loading its world in the background.
local function waitForWorld(tries)
    if sageomIsReady() then
        if not install() then
            outputDebugString("stillwater: could not register its collision", 1)
        end
    elseif tries < 120 then
        setTimer(waitForWorld, 500, 1, tries + 1)
    else
        outputDebugString("stillwater: world did not load within 60 s", 1)
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    if type(sageomReplaceCOL) ~= "function" then
        cancelEvent(true, "Stillwater needs ml_sageom")
    elseif not sageomIsReady() then
        waitForWorld(0)
    elseif not install() then
        cancelEvent(true, "Stillwater could not register its collision")
    end
end)
addEventHandler("onResourceStop", resourceRoot, restore)
