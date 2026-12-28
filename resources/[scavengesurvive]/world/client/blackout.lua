-- luacheck: read globals setWorldProperty resetWorldProperty getTime engineRemoveShaderFromWorldTexture getCameraMatrix
-- luacheck: globals setFoliageSolid replaceWorldTexture restoreWorldTexture
-- The grid is dead: no street lamp, traffic light or neon glows, no lamp throws light on the ground, and no window is
-- lit. Only what a player carries or burns lights the night (headlights, flashlights, fires, a Flood Light). Staff
-- on duty (staff.duty element data) see the city lit, and any staff can switch it back on for themselves with
-- /lights (staff moderation.lua) to look at something.
-- A Flood Light and a Flashlight switched on (items) register their light here (setLight / removeLight; a Flashlight
-- again every frame, as it moves with the hand); the shader draws the MAX_LIGHTS of them nearest the camera in the
-- player's interior and dimension onto the buildings and objects round them.
-- A building lit by its own mains (power: a Generator wired to its box) registers its room (setRoomLight /
-- removeRoomLight); the closest MAX_ROOMS in the player's interior and dimension control the light and tubes.
-- Goggles switched on (items: the local player's "items.vision" element data, "nightvision" / "thermalvision") see
-- through it: the shader then shows the buildings as that vision does, to match what GTA's own effect does to
-- everything else.
local PROPERTIES = {
    SpriteBrightness = 0, -- the coronas of every 2DFX light (lamps, traffic lights, signs)
    LightsOnGround = 0, -- the light pools those lamps cast on roads and walls
}
-- brightest a building's baked night colour may be once night has fully fallen (client/blackout.fx)
local NIGHT_CAP = 0.12
-- textures the shader stays off (wildcards as engineRemoveShaderFromWorldTexture takes them): the hud.txd,
-- fonts.txd and fronten*.txd ones, and the procedural weeds (txgrass*), which get their shade and distance fade
-- from the fixed-function texture stages a pixel shader skips (they came out bright and hard-edged) and carry no
-- baked window light to cap anyway
local UNSHADED_TEXTURES = {
    "txgrass*",
    "font1",
    "font2",
    "fist",
    "*icon",
    "radar*",
    "site*",
    "arrow",
    "skipicon",
    "lockon*",
    "back*",
    "mouse",
    "crosshair",
    "fronten*",
    "map*",
    "hud*",
}

-- Near terrain materials from the GTA Scout catalogue. The originals still supply
-- colour, tracks and transitions. Distant LOD textures need no extra grain.
local DIRT_TEXTURES = {
    "bow_church_dirt",
    "bow_church_dirt_to_grass_side_t",
    "crackedgroundb",
    "cw2_mountdirt",
    "cw2_mountdirt2forest",
    "cw2_mountdirt2grass",
    "cw2_mountdirtscree",
    "des_crackeddirt1",
    "des_dirt1",
    "des_dirt2",
    "des_dirt2 trackl",
    "des_dirt2blend",
    "des_dirt2grgrass",
    "des_dirt2stones",
    "des_dirt2track",
    "des_dirt2trackr",
    "des_dirtgravel",
    "des_dirttrack1",
    "des_dirttrack1r",
    "des_dirttrackl",
    "des_dirttrackx",
    "des_scrub1_dirt1",
    "desertgravel256",
    "desertgravelgrass256",
    "desertgravelgrassroad",
    "desertgryard256",
    "desertstones256",
    "desertstones256grass",
    "desmud",
    "desmudgrass",
    "desmudtrail",
    "desmudtrail2",
    "desmudtrail3",
    "desstones_dirt1",
    "dirtblendlit",
    "dirttracksforest",
    "dirttracksgrass256",
    "gm_lacarparkmuckt",
    "grassdead1",
    "grassdead1blnd",
    "laroad_offroad1",
    "sl_sfngrssdrt01",
    "sw_dirt01",
    "sw_rockgrassb1",
    "sw_rockgrassb2",
    "was_scrpyd_ground_muddark",
    "was_scrpyd_ground_muddier",
    "ws_patchygravel",
}

-- The trees' and plants' own textures (leaves, fronds, bark), for client/blackout.fx's FOLIAGE variant: the names
-- the vanilla vegetation models (615 .. 792, the Las Venturas palms 3505 .. 3520) gave engineGetModelTextureNames,
-- less everything that is not a plant (that call lists a model's whole texture dictionary) and less the far LODs.
local FOLIAGE_TEXTURES = {
    "ashbrnch",
    "bchamae",
    "bcorya0",
    "berrybush1",
    "bfraxa1",
    "bgleda0",
    "bpiced1",
    "bpinud2",
    "bthuja1",
    "bzelka1",
    "cedar1",
    "cedar2",
    "cedarbare",
    "cedarwee",
    "cypress1",
    "cypress2",
    "elm_treegrn",
    "elm_treegrn2",
    "elm_treegrn4",
    "elmdead",
    "elmtreered",
    "fuzzyplant256",
    "hazelbranch",
    "hazelbrnch",
    "kb_balcony_ferns",
    "kb_ivy2_256",
    "kbplanter_plants1",
    "kbtree3_test",
    "kbtree4_test",
    "locustbra",
    "newtreed256",
    "newtreeleaves128",
    "newtreeleavesb128",
    "oak2b",
    "oakb",
    "oakleaf1",
    "oakleaf2",
    "pinebranch2",
    "pinebrnch1",
    "pinelo128",
    "planta256",
    "plantc256",
    "sjm cactus",
    "sm_agave_1",
    "sm_agave_2",
    "sm_agave_bloom",
    "sm_cactus_leaf",
    "sm_des_bush1",
    "sm_josh_leaf",
    "sm_minipalm1",
    "sm_pinetreebit",
    "sm_redwood_branch",
    "sprucbr",
    "spruce1",
    "starflower1",
    "starflower3",
    "starflower4",
    "tree19mi",
    "vegaspalm01_128",
    "veg_largefurs05",
    "veg_largefurs06",
    "weeelm",
    "yuka256",
    "bark04s64",
    "kbbark_test1",
    "oakbark64",
    "sm_bark_light",
    "sm_josh_bark",
    "sm_redwood_bark",
    "sprucebark",
    "trunk3",
    "trunk5",
    "veg_bevtreebase",
}

local MAX_LIGHTS = 4 -- client/blackout.fx's Light0 .. Light3
local LIGHT_RANGE = 120 -- metres from the camera a light still counts
local CONE = { 0.6, 0.2 } -- cosines of the half angles where a light is full and where it is gone, unless it says
-- the glow round the lamp, as a share of its light, per unit of (1 - the full cone's cosine): the wider the cone the
-- more of it, 0.35 of a Flood Light and next to none of a Flashlight's narrow beam
local GLOW_SHARE = 0.875
local DAY_GAIN = 0.35 -- how much of a light shows by day (none of it is needed then)

local VISIONS = { nightvision = { 1, 0 }, thermalvision = { 0, 1 } }

local on = true
local wanted = true -- false while /lights has the city lit for this player
local shader
local terrainShaders = {}
local foliage = nil -- the FOLIAGE variant, on FOLIAGE_TEXTURES while foliageSolid
local foliageSolid = false
local lights = {} -- id -> { x, y, z, dx, dy, dz, radius, r, g, b, interior, dimension, full, gone }
local lightsDirty = true
local MAX_ROOMS = 2 -- client/blackout.fx's Room0 .. Room1
local rooms = {} -- id -> { x1, y1, z1, x2, y2, z2, r, g, b, fill, interior, dimension }
local replacements = {} -- texture name -> the REPLACE variant drawing another resource's texture there

local function setLightingValue(name, ...)
    dxSetShaderValue(shader, name, ...)
    for _, terrain in ipairs(terrainShaders) do
        dxSetShaderValue(terrain, name, ...)
    end
end

-- GTA's own day/night balance for building colours (CCustomBuildingRenderer::UpdateDayNightBalanceParam): night
-- until 06:00, fading out by 07:00, day until 20:00, fading in by 21:00
local function nightBalance()
    local h, m = getTime()
    local t = h * 60 + m
    if t < 360 or t >= 1260 then
        return 1
    elseif t < 420 then
        return (420 - t) / 60
    elseif t < 1200 then
        return 0
    end
    return (t - 1200) / 60
end

-- vision: the local player's "items.vision" (passed in by its change event, which fires before the data changes)
local function updateVision(vision)
    if shader then
        local v = VISIONS[vision] or { 0, 0 }
        if isPedDead(localPlayer) or getElementData(localPlayer, "staff.duty") == true then
            v = { 0, 0 }
        end
        setLightingValue("Vision", v[1], v[2])
    end
end

local function updateCap()
    if shader then
        local night = nightBalance()
        setLightingValue("Cap", on and 1 - (1 - NIGHT_CAP) * night or 1)
        setLightingValue("Gain", DAY_GAIN + (1 - DAY_GAIN) * night)
    end
end

-- the MAX_LIGHTS lights nearest the camera in the player's world go into the shader, the other slots dark
local shown = 0
local function updateLights()
    if not shader then
        return
    end
    local cx, cy, cz = getCameraMatrix()
    local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local near = {}
    for _, l in pairs(lights) do
        if l.interior == int and l.dimension == dim then
            local d = getDistanceBetweenPoints3D(cx, cy, cz, l.x, l.y, l.z)
            if d <= LIGHT_RANGE + l.radius then
                near[#near + 1] = { l = l, d = d }
            end
        end
    end
    if #near == 0 and shown == 0 and not lightsDirty then
        return
    end
    lightsDirty = false
    table.sort(near, function(a, b)
        return a.d < b.d
    end)
    shown = math.min(#near, MAX_LIGHTS)
    for i = 0, MAX_LIGHTS - 1 do
        local n = near[i + 1]
        local l = n and n.l
        local key = "Light" .. i
        if l then
            -- the shader's own layout (client/blackout.fx): every division is done here
            local width = l.full - l.gone
            setLightingValue(key .. "Pos", l.x, l.y, l.z, 1 / math.max(l.radius, 0.001))
            setLightingValue(key .. "Dir", l.dx / width, l.dy / width, l.dz / width, GLOW_SHARE * (1 - l.full))
            setLightingValue(key .. "Col", l.r, l.g, l.b, l.gone / width)
        else
            setLightingValue(key .. "Pos", 0, 0, -10000, 0)
            setLightingValue(key .. "Dir", 0, 0, 0, 0)
            setLightingValue(key .. "Col", 0, 0, 0, 0)
        end
    end
end

-- export: a light a player brought (an id of the caller's own, e.g. "flood:<item id>"), shining from x, y, z along
-- dx, dy, dz up to radius metres in colour r, g, b (0 .. 1), in that interior and dimension; coneFull and coneGone
-- are the cosines of the half angles where it is full and where it is gone (a Flood Light's wide CONE without them).
-- Calling it again with the same id moves the light.
function setLight(id, x, y, z, dx, dy, dz, radius, r, g, b, interior, dimension, coneFull, coneGone)
    if type(id) ~= "string" or not tonumber(x) or not tonumber(y) or not tonumber(z) then
        return false
    end
    local len = math.sqrt((dx or 0) ^ 2 + (dy or 0) ^ 2 + (dz or 0) ^ 2)
    if len < 0.001 then
        dx, dy, dz, len = 0, 0, -1, 1
    end
    local full, gone = tonumber(coneFull) or CONE[1], tonumber(coneGone) or CONE[2]
    if full - gone < 0.01 then
        gone = full - 0.01
    end
    lights[id] = {
        x = x,
        y = y,
        z = z,
        dx = dx / len,
        dy = dy / len,
        dz = dz / len,
        radius = tonumber(radius) or 10,
        r = tonumber(r) or 1,
        g = tonumber(g) or 1,
        b = tonumber(b) or 1,
        interior = tonumber(interior) or 0,
        dimension = tonumber(dimension) or 0,
        full = full,
        gone = gone,
    }
    lightsDirty = true
    updateLights()
    return true
end

-- All shader variants use the same nearest rooms. Measure to the box so the camera's own room comes first.
local function updateRooms()
    if not shader then
        return
    end
    local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
    local cx, cy, cz = getCameraMatrix()
    local near = {}
    for _, r in pairs(rooms) do
        if r.interior == int and r.dimension == dim then
            local x = math.max(r.x1 - cx, cx - r.x2, 0)
            local y = math.max(r.y1 - cy, cy - r.y2, 0)
            local z = math.max(r.z1 - cz, cz - r.z2, 0)
            r.distanceSq = x * x + y * y + z * z
            near[#near + 1] = r
        end
    end
    table.sort(near, function(a, b)
        return a.distanceSq < b.distanceSq
    end)
    for i = 0, MAX_ROOMS - 1 do
        local r = near[i + 1]
        local key = "Room" .. i
        if r then
            setLightingValue(key .. "Min", r.x1, r.y1, r.z1, r.fill)
            setLightingValue(key .. "Max", r.x2, r.y2, r.z2, r.lit and 1 or 0)
            setLightingValue(key .. "Col", r.r, r.g, r.b, r.invFade)
        else
            setLightingValue(key .. "Min", 0, 0, -10000, 0)
            setLightingValue(key .. "Max", 0, 0, -10000, 0)
            setLightingValue(key .. "Col", 0, 0, 0, 1)
        end
    end
end

-- export: a room lit by its building's mains (an id of the caller's own, e.g. "mains:<site>"): the box x1 .. x2,
-- y1 .. y2, z1 .. z2, the light's colour r, g, b (0 .. 1) and how much it adds (fill), in that interior and dimension
-- fade is the spill distance in metres. A room with lit=false still controls its fluorescent texture.
function setRoomLight(id, x1, y1, z1, x2, y2, z2, r, g, b, fill, interior, dimension, fade, lit)
    if type(id) ~= "string" or not tonumber(x1) or not tonumber(x2) then
        return false
    end
    rooms[id] = {
        x1 = math.min(x1, x2),
        y1 = math.min(y1, y2),
        z1 = math.min(z1, z2),
        x2 = math.max(x1, x2),
        y2 = math.max(y1, y2),
        z2 = math.max(z1, z2),
        r = tonumber(r) or 1,
        g = tonumber(g) or 1,
        b = tonumber(b) or 1,
        fill = tonumber(fill) or 0.3,
        invFade = 1 / math.max(tonumber(fade) or 4, 0.001),
        lit = lit ~= false,
        interior = tonumber(interior) or 0,
        dimension = tonumber(dimension) or 0,
    }
    updateRooms()
    return true
end

-- export: the room's light is gone
function removeRoomLight(id)
    if rooms[id] then
        rooms[id] = nil
        updateRooms()
    end
    return true
end

-- export: the light is gone
function removeLight(id)
    if lights[id] then
        lights[id] = nil
        lightsDirty = true
        updateLights()
    end
    return true
end

local function apply()
    for name, value in pairs(PROPERTIES) do
        if on then
            setWorldProperty(name, value)
        else
            resetWorldProperty(name)
        end
    end
    updateCap()
end

local function refresh()
    on = wanted and getElementData(localPlayer, "staff.duty") ~= true
    apply()
end

local function applyTerrainDetail(detail, macros, names)
    -- Terrain uses the same lighting pass as the rest of the world.
    local variant, technique = dxCreateShader("client/blackout.fx", macros, -9, 0, false, "world")
    if not variant then
        return
    end
    if technique ~= "lit" or not dxSetShaderValue(variant, "DirtDetail", detail) then
        destroyElement(variant)
        return
    end
    for _, name in ipairs(names) do
        engineApplyShaderToWorldTexture(variant, name)
    end
    terrainShaders[#terrainShaders + 1] = variant
end

-- export: while on, trees and plants are drawn solid: none half faded in at its draw distance, no soft leaf edges
-- (client/blackout.fx FOLIAGE). For what is drawn after the world against its depth (the toxic cloud), which such a
-- tree would leave a hole of sky in. Lit as ever: the variant is the same shader.
function setFoliageSolid(state)
    state = state == true
    if not foliage or state == foliageSolid then
        return foliage ~= nil
    end
    foliageSolid = state
    for _, name in ipairs(FOLIAGE_TEXTURES) do
        if state then
            engineApplyShaderToWorldTexture(foliage, name)
        else
            engineRemoveShaderFromWorldTexture(foliage, name)
        end
    end
    return true
end

-- export: draw the world texture `name` with `texture` (a texture element of the caller's) instead of the game's
-- own, lit as every other world texture is (client/blackout.fx REPLACE): for another resource's replacement of a
-- texture this shader covers, which a shader of its own would take off the blackout. Undone by restoreWorldTexture,
-- or by the texture element going away. False when the shader is not running here.
function replaceWorldTexture(name, texture)
    if type(name) ~= "string" or not isElement(texture) or getElementType(texture) ~= "texture" then
        return false
    end
    restoreWorldTexture(name)
    if not shader then
        return false
    end
    local variant = dxCreateShader("client/blackout.fx", { REPLACE = "1" }, -9, 0, false, "world,object")
    if not variant then
        return false
    end
    dxSetShaderValue(variant, "Replacement", texture)
    engineApplyShaderToWorldTexture(variant, name)
    replacements[name] = { variant = variant, texture = texture }
    terrainShaders[#terrainShaders + 1] = variant
    addEventHandler("onClientElementDestroy", texture, function()
        if replacements[name] and replacements[name].texture == source then
            restoreWorldTexture(name)
        end
    end, false)
    updateCap()
    updateVision(getElementData(localPlayer, "items.vision"))
    updateRooms()
    lightsDirty = true
    return true
end

-- export: the world texture `name` is the game's own again
function restoreWorldTexture(name)
    local r = replacements[name]
    if not r then
        return true
    end
    replacements[name] = nil
    for i, variant in ipairs(terrainShaders) do
        if variant == r.variant then
            table.remove(terrainShaders, i)
            break
        end
    end
    if isElement(r.variant) then
        destroyElement(r.variant)
    end
    return true
end

-- The junk car wrecks (models 3593, 3594 and the pile 13591, client/textures.lua) come in grey paint; a variant of
-- the shader colours each from where it stands (client/blackout.fx WRECK_PAINT). The mask and the palette are made
-- by tools/build_car_wrecks.py. Without the variant the wrecks stay grey.
local function applyWreckPaint()
    local mask = dxCreateTexture("files/wreck_paint.dds", "dxt5", true, "clamp")
    local palette = dxCreateTexture("files/wreck_palette.png", "argb", false, "wrap")
    local variant, technique
    if mask and palette then
        variant, technique = dxCreateShader("client/blackout.fx", { WRECK_PAINT = "1" }, -9, 0, false, "world,object")
    end
    if technique ~= "lit" then
        for _, element in ipairs({ mask, palette, variant }) do
            if element then
                destroyElement(element)
            end
        end
        return
    end
    dxSetShaderValue(variant, "PaintMask", mask)
    dxSetShaderValue(variant, "PaintPalette", palette)
    engineApplyShaderToWorldTexture(variant, "wreck_finish")
    terrainShaders[#terrainShaders + 1] = variant
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    -- lowest priority, so an item's tint or a screen's render target on a single object still wins
    shader = dxCreateShader("client/blackout.fx", -10, 0, false, "world,object")
    if shader then
        engineApplyShaderToWorldTexture(shader, "*")
        -- GTA's own 2D drawing (HUD weapon icons, radar, zone and area names, the pause menu) counts as world
        -- textures too; left in, every one of them went dark at night
        for _, name in ipairs(UNSHADED_TEXTURES) do
            engineRemoveShaderFromWorldTexture(shader, name)
        end
        local detail = dxCreateTexture("files/dirt_detail.dds", "dxt1", true, "wrap")
        if detail then
            applyTerrainDetail(detail, { DIRT_DETAIL = "1" }, DIRT_TEXTURES)
            applyTerrainDetail(detail, { CLIFF_DETAIL = "1" }, { "des_yelrock", "des_redrockmid" })
            if #terrainShaders == 0 then
                destroyElement(detail)
            end
        end
        applyWreckPaint()
        -- A separate glow pass would override blackout on unpowered tubes while another site is lit.
        local tubes, technique = dxCreateShader("client/blackout.fx", { TUBES = "1" }, -9, 0, false, "world,object")
        if tubes and technique == "lit" then
            engineApplyShaderToWorldTexture(tubes, "ws_fluorescent2")
            terrainShaders[#terrainShaders + 1] = tubes
        elseif tubes then
            destroyElement(tubes)
        end
        -- (a variant among the terrain's: it takes every lighting value they take)
        foliage = dxCreateShader("client/blackout.fx", { FOLIAGE = "1" }, -9, 0, false, "world")
        if foliage then
            terrainShaders[#terrainShaders + 1] = foliage
        end
        setTimer(updateCap, 1000, 0)
        setTimer(updateLights, 250, 0)
        -- Re-select rooms as the camera moves or the player changes interior or dimension.
        setTimer(updateRooms, 1000, 0)
        updateRooms()
        updateVision(getElementData(localPlayer, "items.vision"))
    end
    refresh()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    on = false
    apply()
end)

addEventHandler("playerBlackoutChanged", root, function(state)
    wanted = state ~= false
    refresh()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(key, _, value)
    if key == "staff.duty" then
        refresh()
    elseif key == "items.vision" then
        updateVision(value)
    end
end, false)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    updateVision(false)
end)
