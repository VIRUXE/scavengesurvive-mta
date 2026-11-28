-- luacheck: read globals engineRestreamWorld
-- The diner block (16068) and Gateway Motel sign (16568) share des_stownmots1.
-- Import once into that dictionary and retain its authored mipmap filtering.
local txd
addEventHandler("onClientResourceStart", resourceRoot, function()
    txd = engineLoadTXD("files/fort_carson_strip.txd", false)
    if txd and engineImportTXD(txd, 16068) then
        engineRestreamWorld()
    else
        outputDebugString("world: Fort Carson strip textures failed to load", 2)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if txd then
        destroyElement(txd)
        engineRestreamWorld()
    end
end)
