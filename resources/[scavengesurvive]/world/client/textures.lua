-- luacheck: read globals engineRestreamWorld
-- One model per stock dictionary that uses these replacements.
-- GTA shares the imported texture with every model using that dictionary.
local dictionaries = {
    { "fort_carson_strip", { 16068 } }, -- diner block and motel sign share des_stownmots1
    { "des_yelrock", { 11522, 11506, 11535, 16187 } }, -- des_nw, des_nw2, des_sw, des_ne
    { "des_redrockmid", { 11522, 11532, 16172, 16097, 16109, 16175, 16192 } }, -- nw, sw, ne, n, se1, vegas join, cen
}
local loaded = {}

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
    if #loaded > 0 then
        engineRestreamWorld()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for _, txd in ipairs(loaded) do
        destroyElement(txd)
    end
    if #loaded > 0 then
        engineRestreamWorld()
    end
end)
