-- luacheck: read globals engineRestreamWorld engineRestoreModel engineSetModelLODDistance engineResetModelLODDistance
-- One model per stock dictionary that uses these replacements.
-- GTA shares the imported texture with every model using that dictionary.
local dictionaries = {
    { "fort_carson_strip", { 16068 } }, -- diner block and motel sign share des_stownmots1
    { "des_yelrock", { 11522, 11506, 11535, 16187 } }, -- des_nw, des_nw2, des_sw, des_ne
    { "des_redrockmid", { 11522, 11532, 16172, 16097, 16109, 16175, 16192 } }, -- nw, sw, ne, n, se1, vegas join, cen
    { "airport_fuel", { 10811 } }, -- SF airport jet fuel tanks (airportbits_sfse), tools/airport_fuel_texture.py
}
local loaded = {}
local wrecks = {}

local function loadWrecks()
    -- The two single wrecks share the lafuckar dictionary, the pile of four (13591) sits in the stadium's; all
    -- three keep GTA's collision. Their grey paint is coloured per wreck by client/blackout.lua.
    local txd = engineLoadTXD("files/car_wrecks.txd", false)
    if not txd or not engineImportTXD(txd, 3593) or not engineImportTXD(txd, 13591) then
        if txd then
            destroyElement(txd)
        end
        outputDebugString("world: failed to import car_wrecks", 2)
        return
    end
    loaded[#loaded + 1] = txd
    for _, model in ipairs({ 3593, 3594, 13591 }) do
        local mesh = engineLoadDFF("files/wreck_" .. model .. ".dff")
        if mesh and engineReplaceModel(mesh, model) then
            wrecks[model] = mesh
            engineSetModelLODDistance(model, 350, true) -- the map distance exceeds the regular LOD limit
        else
            if mesh then
                destroyElement(mesh)
            end
            outputDebugString("world: failed to replace wreck " .. model, 2)
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, dictionary in ipairs(dictionaries) do
        local name, models = unpack(dictionary)
        local txd = engineLoadTXD("files/" .. name .. ".txd", false)
        if txd then
            loaded[#loaded + 1] = txd
            for _, model in ipairs(models) do
                if not engineImportTXD(txd, model) then
                    outputDebugString("world: failed to import " .. name .. " for model " .. model, 2)
                end
            end
        else
            outputDebugString("world: failed to load " .. name, 2)
        end
    end
    loadWrecks()
    if #loaded > 0 then
        engineRestreamWorld()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for model, mesh in pairs(wrecks) do
        engineRestoreModel(model)
        engineResetModelLODDistance(model)
        destroyElement(mesh)
    end
    for _, txd in ipairs(loaded) do
        destroyElement(txd)
    end
    if #loaded > 0 then
        engineRestreamWorld()
    end
end)
