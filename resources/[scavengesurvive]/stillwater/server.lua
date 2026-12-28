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

addEventHandler("onResourceStart", resourceRoot, function()
    if not sageomIsReady() or not replace(12847, "files/native.col") or not replace(12848, "files/visual.col") then
        restore()
        cancelEvent(true, "Stillwater could not register its collision")
        return
    end
    outputServerLog("stillwater: factory and gate collisions ready")
end)
addEventHandler("onResourceStop", resourceRoot, restore)
