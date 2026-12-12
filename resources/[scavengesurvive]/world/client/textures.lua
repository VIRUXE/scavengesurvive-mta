-- luacheck: read globals engineRestreamWorld engineRestoreModel engineRestoreCOL
-- luacheck: read globals engineSetModelLODDistance engineResetModelLODDistance
-- One model per stock dictionary that uses these replacements.
-- GTA shares the imported texture with every model using that dictionary.
local dictionaries = {
    { "project2lae2_hd", { 3697 } }, -- project2lae2, shared comedprj1_la dictionary
    { "fort_carson_strip", { 16068 } }, -- diner block and motel sign share des_stownmots1
    { "des_yelrock", { 11522, 11506, 11535, 16187 } }, -- des_nw, des_nw2, des_sw, des_ne
    { "des_redrockmid", { 11522, 11532, 16172, 16097, 16109, 16175, 16192 } }, -- nw, sw, ne, n, se1, vegas join, cen
    { "airport_fuel", { 10811 } }, -- SF airport jet fuel tanks (airportbits_sfse), tools/airport_fuel_texture.py
    { "containers_hd", { 2932 } }, -- continX: blue, red, yellow, open and standalone door
}
local loaded = {}
local wrecks = {}
local CARPARK = 17633
local carparkMesh
local oldHut = nil -- CE_oldhut1 mesh
local oldHutCol = false -- its collision was replaced, restored on stop even if the mesh failed

-- counxref.ide: every model on the shared CE_farmxref dictionary. Importing a TXD onto one of them
-- replaces that dictionary for the rest, so the rebuilt hut's atlas is added to a copy of the stock set.
local FARM_XREF = { 3374, 3375, 3402, 3403, 3414, 3415, 3417, 3418, 3419 }
local OLD_HUT = 3414

-- The drive-in's projection booth (drvin_projhut), rebuilt as a hut to walk into (work/drvin-projhut). Its two
-- sheets are added to a copy of the stock con_drivein dictionary, which the screen, the ticket booth and the sign
-- share (countn2.ide): the stock textures stay in it under their names (cinema draws the film on drvin_screen).
local DRIVE_IN = { 16000, 16001, 16002, 16003 }
local PROJ_HUT = 16001
local projHut = nil -- its mesh
local projHutCol = false -- its collision was replaced, restored on stop even if the mesh failed
-- Its door is GTA's rusted sheet-metal swing door (Gen_doorINT05, 1.5 by 2.5 m: the doorway is built to it), hung on
-- the south jamb of every hut: the stock one at Fort Carson and the one maps/data/LV.lua places. Each client swings
-- its own, as with the houses' doors (the server's collision keeps doorways open, tools/geom_overlay.py).
local PROJ_HUT_DOOR = 1499
local PROJ_HUT_HINGE = { 4.659, -1.565, -0.035, 90 } -- x, y, z, rz in the hut's frame
local PROJ_HUTS = { { 110.617, 1109.516, 12.727, 0 }, { 928.5, 2408.8999, 9.8, 0 } } -- x, y, z, rz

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

local function loadOldHut()
    local col = engineLoadCOL("files/ce_oldhut1.col")
    if not col or not engineReplaceCOL(col, OLD_HUT) then
        if col then
            destroyElement(col)
        end
        outputDebugString("world: failed to replace CE_oldhut1 collision", 2)
        return
    end
    loaded[#loaded + 1] = col
    oldHutCol = true
    local txd = engineLoadTXD("files/ce_farmxref.txd", false)
    if not txd then
        outputDebugString("world: failed to load ce_farmxref", 2)
        return
    end
    loaded[#loaded + 1] = txd
    for _, model in ipairs(FARM_XREF) do
        if not engineImportTXD(txd, model) then
            outputDebugString("world: failed to import ce_farmxref for model " .. model, 2)
        end
    end
    local mesh = engineLoadDFF("files/ce_oldhut1.dff")
    if mesh and engineReplaceModel(mesh, OLD_HUT) then
        oldHut = mesh
        engineSetModelLODDistance(OLD_HUT, 350, true) -- the map rows ask for 350; the stock model draws to 80
    else
        if mesh then
            destroyElement(mesh)
        end
        outputDebugString("world: failed to replace CE_oldhut1", 2)
    end
end

local function loadProjHut()
    local col = engineLoadCOL("files/drvin_projhut.col")
    if not col or not engineReplaceCOL(col, PROJ_HUT) then
        if col then
            destroyElement(col)
        end
        outputDebugString("world: failed to replace drvin_projhut collision", 2)
        return
    end
    loaded[#loaded + 1] = col
    projHutCol = true
    local txd = engineLoadTXD("files/con_drivein.txd", false)
    if not txd then
        outputDebugString("world: failed to load con_drivein", 2)
        return
    end
    loaded[#loaded + 1] = txd
    for _, model in ipairs(DRIVE_IN) do
        if not engineImportTXD(txd, model) then
            outputDebugString("world: failed to import con_drivein for model " .. model, 2)
        end
    end
    local mesh = engineLoadDFF("files/drvin_projhut.dff")
    if mesh and engineReplaceModel(mesh, PROJ_HUT) then
        projHut = mesh
        engineSetModelLODDistance(PROJ_HUT, 350, true) -- seen from the screen's end of the lot and beyond
    else
        if mesh then
            destroyElement(mesh)
        end
        outputDebugString("world: failed to replace drvin_projhut", 2)
        return
    end
    local h = PROJ_HUT_HINGE
    for _, p in ipairs(PROJ_HUTS) do
        local a = math.rad(p[4])
        local c, s = math.cos(a), math.sin(a)
        createObject(
            PROJ_HUT_DOOR,
            p[1] + h[1] * c - h[2] * s,
            p[2] + h[1] * s + h[2] * c,
            p[3] + h[3],
            0,
            0,
            p[4] + h[4]
        )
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
    local carparkTXD = engineLoadTXD("files/apartment_courtyard.txd", false)
    if carparkTXD and engineImportTXD(carparkTXD, CARPARK) then
        loaded[#loaded + 1] = carparkTXD
        local mesh = engineLoadDFF("files/lae2_ground08.dff")
        if mesh and engineReplaceModel(mesh, CARPARK) then
            carparkMesh = mesh
        else
            if mesh then
                destroyElement(mesh)
            end
            outputDebugString("world: failed to replace carpark mesh", 2)
        end
    else
        if carparkTXD then
            destroyElement(carparkTXD)
        end
        outputDebugString("world: failed to import carpark textures", 2)
    end
    loadWrecks()
    loadOldHut()
    loadProjHut()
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
    if carparkMesh then
        engineRestoreModel(CARPARK)
        destroyElement(carparkMesh)
    end
    if oldHut then
        engineRestoreModel(OLD_HUT)
        engineResetModelLODDistance(OLD_HUT)
        destroyElement(oldHut)
    end
    if oldHutCol then
        engineRestoreCOL(OLD_HUT)
    end
    if projHut then
        engineRestoreModel(PROJ_HUT)
        engineResetModelLODDistance(PROJ_HUT)
        destroyElement(projHut)
    end
    if projHutCol then
        engineRestoreCOL(PROJ_HUT)
    end
    for _, txd in ipairs(loaded) do
        destroyElement(txd)
    end
    if #loaded > 0 then
        engineRestreamWorld()
    end
end)
