-- The toxic cloud on a client. This file holds the cloud itself (the plan and the knots the server sends, the
-- terrain grid the gas lies on), how every quad of gas is drawn, the squeeze of the game's own fog, far clip and sky
-- while the camera is in the gas, the tint on the screen, the plume on the map for on-duty staff (players never see
-- it) and the exports. What is drawn is in three modules, each given this file's ctx:
--   client/outside.lua  the plume seen from outside: banks of gas standing on the ground under every lobe
--   client/inside.lua   the gas seen from within: faint puffs streaming past the camera
--   client/shelter.lua  how sheltered the player is (for the gauge and the server) and the gas seeping indoors
-- A quad is drawn in one of three ways (visualMode): "soft" with client/cloud_soft.fx against the scene's depth,
-- "plain" with the same shader where the depth cannot be read, "old" with client/cloud.fx and files/puff.png.
-- luacheck: read globals setFogDistance resetFogDistance getFogDistance getFarClipDistance setFarClipDistance
-- luacheck: read globals resetFarClipDistance setSkyGradient resetSkyGradient getSkyGradient dxDrawMaterialLine3D
-- luacheck: read globals dxCreateShader dxSetShaderValue dxGetStatus createRadarArea setRadarAreaSize hash fileWrite
-- luacheck: read globals getWorldProperty
-- luacheck: globals protection visualMode
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=toxic/" .. path))()
end
local cloudLogic = loadFile("shared/logic/cloud.lua")
local enclosure = loadFile("shared/logic/enclosure.lua")
local terrainLogic = loadFile("shared/logic/terrain.lua")

-- world's client can start after this one (both download in the same group): until it runs, nowhere counts as
-- sheltered, so a new player's first frames read the open air instead of erroring on the export
local function sheltered()
    local world = getResourceFromName("world")
    return world and getResourceState(world) == "running" and exports.world:isSheltered() == true or false
end

local GAS = { 190, 184, 92 } -- the gas in daylight: a dirty sulphur yellow, paler and yellower than any foliage
local GAS_LIT = { 250, 244, 130 } -- drawn: where the sun is on it (cream yellow),
local GAS_SHADE = { 142, 150, 40 } -- and in its own shade (ochre olive)
local EASE = 0.6 -- of the gap closed each second, as the gas around the camera thickens or thins
local FOG_IN = 6 -- metres: where the fog starts in the thick of it
local FAR_IN = 140 -- metres: how far one sees in the thick of it
local TINT_ALPHA = 70 -- the screen tint in the thick of it
local HAZE_EASE = 1.5 -- of the gap closed each second, as the haze on the screen follows the gas around the player

local active = nil -- { cloud, knots, puffs, tick (getTickCount at age 0), lobes, wind, life }
local terrain = terrainLogic.flat() -- the grid the gas lies on (the flat rule until the server's grid is in)
local inside = 0 -- eased gas strength around the camera in the open, 0..1
local served = 0 -- the gas strength around the player as the server has it (it knows what seeped indoors)
local haze = 0 -- eased strength of the tint on the screen
local resistance = 0 -- the character's Poison Resistance skill, 0..1
local outsideView, insideView, shelter -- the modules, loaded once everything they are given is defined
local normal = nil -- { fog, far, sky = { 6 numbers } }: the world's own values, read while the gas is not on them
local screenW, screenH = guiGetScreenSize()

-- what the modules are given: the cloud now (active, terrain, served: kept in step below), the logic, and the
-- functions further down
local ctx = { cloudLogic = cloudLogic, enclosure = enclosure, GAS = GAS, terrain = terrain, served = 0 }

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function clamp01(v)
    return math.max(0, math.min(1, v))
end

-- How lit the gas is, 1 in full day .. 0.2 in the dead of night: it has no light of its own, so it takes the
-- brightness of the sky's horizon (the clock would be wrong under a weather or a time only this client sees).
local function daylight()
    local r, g, b
    if normal then
        r, g, b = normal.sky[4], normal.sky[5], normal.sky[6]
    else
        r, g, b = select(4, getSkyGradient())
    end
    local horizon = ((r or 0) * 0.3 + (g or 0) * 0.59 + (b or 0) * 0.11) / 150
    return 0.2 + 0.8 * clamp01(horizon)
end

local function age()
    return (getTickCount() - active.tick) / 1000
end

-- The plume now: lobes, life and the wind strength on the knots, worked out once a frame (and when a timer needs
-- them before the first frame).
local function refresh()
    local t = age()
    active.at = getTickCount()
    active.life = cloudLogic.life(active.cloud, t)
    local _, _, _, _, strength = cloudLogic.centre(active.knots, t)
    active.wind = strength
    cloudLogic.lobesAt(active.cloud, active.knots, t, terrain, active.lobes)
end

-- the gas strength at a point now (0 with no cloud)
local function gasAt(x, y, z)
    if not active then
        return 0
    end
    if active.at ~= getTickCount() and not active.life then
        refresh()
    end
    return cloudLogic.concentration(active.lobes, active.life, terrain, active.wind, x, y, z)
end

-- Drawing the gas ---------------------------------------------------------------------------------------------
-- Every quad of gas goes through ctx.quad, which draws it the way this client can (ctx.mode). With the shader the
-- quad's colour is not a colour: it carries what the quad is (client/cloud_soft.fx has the layout), and the gas's
-- colour in this light, and where the noise has streamed to, are set on the shader once a frame.

-- as a quad's cell: no cell of the atlas, a round blob (a sheet seen from above, a puff close by); BLOB + n, n up
-- to 15, is a blob with the noise n + 1 times as fine on it (a big sheet needs it fine)
local BLOB = 16
-- width over height of the gas in each atlas cell (cloud_soft.fx has the same cells): 0-3 banks on land, 3 the
-- towering one, 4-5 sheets on the sea, 6-7 wisps
local ASPECT = { [0] = 1.61, 1.48, 1.64, 1.14, 4.04, 4.5, 4.22, 6.0 }
local SOFT_BASE, SOFT_LOG = 0.25, math.log(1.6) -- the soft distances the shader knows: SOFT_BASE * 1.6 ^ 0..15
local NOISE_RATE = 0.02 -- of the noise a second that streams across a quad in still air
local NOISE_WIND = 0.035 -- and more in a full wind
local NIGHT = 0.3 -- how lit the drawn gas is in the dead of night
local GAS_MOON = { 205, 222, 200 } -- what the moon lights of it, by night
local MOON = 0.6 -- how far the lit colour goes that way in the dead of night
local HAZE_MOST = 0.15 -- of the way to the fog's colour a puff's crown pales at the far clip distance
local HAZE_FOOT = 0.4 -- and its foot, seen from the ground: as the ground it stands on does
local HAZE_ABOVE = 150 -- metres over the gas from where the feet pale no more than the crowns
local MURK = { "Foggyness", "Fog", "Sandstorm" } -- world properties: the weather's own fog, each 0..1
local FOLIAGE_FAR = 4000 -- metres from the head of a cloud within which the trees are drawn solid
local FOLIAGE_MS = 3000
local wantedFoliage, foliageWait = false, 0
local forced = nil -- the way of drawing asked for through visualMode, or nil: the best this client can
local atlas, noise, puff = nil, nil, nil -- textures
local shader = nil -- cloud_soft.fx (either build) or cloud.fx
local material = nil -- what the lines are drawn with: the shader, or the bare puff where there is none
local light = 1 -- daylight() this frame
local scroll = { 0, 0, 0, 0, 0, 0, 0, 0 } -- the two noise layers on upright quads (4), then on flat ones (4)
local floor, log = math.floor, math.log
ctx.BLOB, ctx.ASPECT, ctx.mode = BLOB, ASPECT, "old"

local function readFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return src
end

local function setTextures()
    if ctx.mode == "old" then
        dxSetShaderValue(shader, "Puff", puff)
    else
        dxSetShaderValue(shader, "Atlas", atlas)
        dxSetShaderValue(shader, "Noise", noise)
        dxSetShaderValue(shader, "HalfPixel", 0.5 / screenW, 0.5 / screenH)
    end
end

-- (Re)builds what the gas is drawn with: "soft" where the scene's depth can be read, else "plain", else "old"
-- (and "old" without its shader is the bare puff: far away it takes the fog's colour).
local function buildMaterial()
    if shader and isElement(shader) then
        destroyElement(shader)
    end
    shader = nil
    puff = puff or dxCreateTexture("files/puff.png", "argb", true, "clamp")
    if forced ~= "old" then
        atlas = atlas or dxCreateTexture("files/puff_atlas.png", "argb", true, "clamp")
        noise = noise or dxCreateTexture("files/noise.png", "argb", true, "wrap")
        if atlas and noise then
            local src = readFile("client/cloud_soft.fx")
            if forced ~= "plain" and dxGetStatus().DepthBufferFormat ~= "unknown" then
                shader = dxCreateShader(src)
                ctx.mode = "soft"
            end
            if not shader then
                shader = dxCreateShader("#define NO_DEPTH 1\n" .. src)
                ctx.mode = "plain"
            end
        end
    end
    if not shader then
        shader = dxCreateShader("client/cloud.fx")
        ctx.mode = "old"
    end
    if shader then
        setTextures()
    end
    material = shader or puff
end

-- Exported (testing): draws the gas the given way ("soft", "plain" or "old") or, with nothing, the best way this
-- client can; returns the way in use.
function visualMode(mode)
    forced = (mode == "soft" or mode == "plain" or mode == "old") and mode or nil
    buildMaterial()
    return ctx.mode
end

-- The wind now: the direction it blows to (a unit vector) and its strength. From the wind resource; while that is
-- not running, the way the head of the cloud is going.
function ctx.wind()
    local wind = getResourceFromName("wind")
    if wind and getResourceState(wind) == "running" then
        local heading, strength = exports.wind:getWind()
        if tonumber(heading) then
            local a = math.rad(heading)
            return math.cos(a), math.sin(a), tonumber(strength) or 0
        end
    end
    local head = active and active.lobes[1]
    if head then
        local v = math.sqrt(head.vx * head.vx + head.vy * head.vy)
        if v > 1e-6 then
            return head.vx / v, head.vy / v, active.wind or 0
        end
    end
    return 1, 0, 0
end

-- Once a frame before any quad: the light, and the noise streams on with the wind. On an upright quad (they all
-- face the camera) it runs the way the wind crosses the view and rolls slowly upwards; on a flat one (drawn from
-- upwind to downwind) along it.
local function frameMaterial(dt)
    light = daylight()
    if ctx.mode == "old" or not shader then
        return
    end
    -- the gas has no light of its own: in the dark it is no brighter than the sky behind it
    local raw = light
    light = NIGHT + (1 - NIGHT) * ((light - 0.2) / 0.8) ^ 1.3
    local wx, wy, strength = ctx.wind()
    local cx, cy, cz, lx, ly = getCameraMatrix()
    local fx, fy = lx - cx, ly - cy
    local n = math.sqrt(fx * fx + fy * fy)
    local across = n > 1e-3 and (wx * fy - wy * fx) / n or 0 -- the wind along the camera's right
    local step = (NOISE_RATE + NOISE_WIND * math.min(1, strength)) * dt / 1000
    local s = scroll
    s[1] = (s[1] - across * step) % 1
    s[2] = (s[2] + step * 0.35) % 1
    s[3] = (s[3] - across * step * 1.7) % 1
    s[4] = (s[4] + step * 0.2) % 1
    s[6] = (s[6] - step) % 1
    s[7] = (s[7] + step * 0.3) % 1
    s[8] = (s[8] - step * 1.7) % 1
    local l = light / 255
    -- by night what the moon lights of it is pale, the rest dark
    local moon = MOON * clamp01((0.5 - raw) / 0.3)
    local m = l * (1 + 0.6 * moon)
    dxSetShaderValue(
        shader,
        "Gas",
        lerp(GAS_LIT[1], GAS_MOON[1], moon) * m,
        lerp(GAS_LIT[2], GAS_MOON[2], moon) * m,
        lerp(GAS_LIT[3], GAS_MOON[3], moon) * m
    )
    dxSetShaderValue(shader, "GasLow", GAS_SHADE[1] * l, GAS_SHADE[2] * l, GAS_SHADE[3] * l)
    -- the distance pales the gas into the fog's colour (the sky's horizon), up to HAZE_MOST of the way
    local fog, far = getFogDistance(), getFarClipDistance()
    local hr, hg, hb = select(4, getSkyGradient())
    dxSetShaderValue(shader, "Haze", (hr or 0) / 255, (hg or 0) / 255, (hb or 0) / 255)
    local foot = HAZE_FOOT
    local head = active and active.lobes[1]
    if head then
        local over = (cz - terrain.top(head.x, head.y, active.wind)) / HAZE_ABOVE
        foot = lerp(HAZE_FOOT, HAZE_MOST, clamp01(over))
    end
    dxSetShaderValue(shader, "HazeAt", fog, 1 / math.max(1, far - fog), HAZE_MOST, foot)
    -- a foggy day or a sandstorm hides the gas as it hides the buildings (0 under a roof, where world holds the
    -- weather's fog off)
    local murk = 0
    for _, property in ipairs(MURK) do
        murk = math.max(murk, tonumber(getWorldProperty(property)) or 0)
    end
    dxSetShaderValue(shader, "Murk", clamp01(murk))
    dxSetShaderValue(shader, "Scroll", s[1], s[2], s[3], s[4])
    dxSetShaderValue(shader, "ScrollFlat", s[5], s[6], s[7], s[8])
end

-- One quad of gas, as dxDrawMaterialLine3D takes it (from the first point to the second, width across; fx, fy,
-- fz is the point it faces, the camera when left out). alpha 0..255; shade 0..1 its brightness; cell: the atlas
-- cell 0..7, + 8 mirrored, or BLOB (+ n); soft: metres over which it fades into what stands behind it; eaten 0..7:
-- how much of its edge the noise takes; place 0..15: its part of the noise; sunk 0..1: the share of its height,
-- from the second point, that is not drawn. MTA draws the quads of a frame from the furthest to the nearest (by
-- the middle of the line) whatever order they are asked for in.
function ctx.quad(x1, y1, z1, x2, y2, z2, width, alpha, shade, cell, soft, eaten, place, sunk, fx, fy, fz)
    local colour
    if ctx.mode == "old" then
        local s = light * (0.78 + 0.22 * shade)
        colour = tocolor(floor(GAS[1] * s), floor(GAS[2] * s), floor(GAS[3] * s), floor(alpha))
    else
        local step = floor(log(soft / SOFT_BASE) / SOFT_LOG + 0.5)
        step = step < 0 and 0 or step > 15 and 15 or step
        local b = cell >= BLOB and (cell - BLOB) * 16 + 8 + eaten or cell * 16 + eaten
        local r = floor(shade * 15 + 0.5) * 16 + floor(sunk * 15 + 0.5)
        colour = tocolor(r, step * 16 + place, b, floor(alpha))
    end
    if fx then
        dxDrawMaterialLine3D(x1, y1, z1, x2, y2, z2, material, width, colour, "postfx", fx, fy, fz)
    else
        dxDrawMaterialLine3D(x1, y1, z1, x2, y2, z2, material, width, colour, "postfx")
    end
end

-- Inside view ------------------------------------------------------------------------------------------------

local function readNormal()
    normal = { fog = getFogDistance(), far = getFarClipDistance(), sky = { getSkyGradient() } }
end

local function restoreWorld()
    if normal then
        resetFogDistance()
        resetFarClipDistance()
        resetSkyGradient()
        normal = nil
    end
end

local function applyInside()
    -- under a roof the world resource holds the fog off (world/client/weather.lua): the outdoor look stays outside
    if inside < 0.01 or sheltered() then
        restoreWorld()
        return
    end
    if not normal then
        readNormal()
    end
    local thick = math.sqrt(inside)
    local lit = daylight()
    local sky = normal.sky
    local r, g, b = GAS[1] * lit * 0.85, GAS[2] * lit * 0.85, GAS[3] * lit * 0.85
    setFogDistance(lerp(normal.fog, FOG_IN, thick))
    setFarClipDistance(lerp(normal.far, FAR_IN, thick))
    setSkyGradient(
        lerp(sky[1], r, thick),
        lerp(sky[2], g, thick),
        lerp(sky[3], b, thick),
        lerp(sky[4], r, thick),
        lerp(sky[5], g, thick),
        lerp(sky[6], b, thick)
    )
end

-- A tree the game is fading in at its draw distance, and the soft edges of any tree's leaves, are in the depth
-- buffer whole: the gas behind them would leave a hole of sky in the tree's shape. While a cloud is near enough to
-- be seen, world draws the trees solid (its setFoliageSolid; asked again every FOLIAGE_MS, as world may restart).
local function solidFoliage(dt)
    local want = false
    local head = active and active.lobes[1]
    if head then
        local x, y = getCameraMatrix()
        local far = wantedFoliage and FOLIAGE_FAR * 1.15 or FOLIAGE_FAR
        want = (head.x - x) ^ 2 + (head.y - y) ^ 2 < far * far
    end
    foliageWait = foliageWait - dt
    if want ~= wantedFoliage or (want and foliageWait <= 0) then
        local world = getResourceFromName("world")
        if world and getResourceState(world) == "running" then
            exports.world:setFoliageSolid(want)
            wantedFoliage = want
        end
        foliageWait = FOLIAGE_MS
    end
end

addEventHandler("onClientPreRender", root, function(dt)
    local target = 0
    if active then
        local endAt = active.cloud.endAt
        if endAt and age() > endAt then
            active = nil
            ctx.active = nil
        end
    end
    if active or shelter.busy() then
        frameMaterial(dt)
    end
    solidFoliage(dt)
    if active then
        refresh()
        outsideView.draw(dt)
        local x, y, z = getCameraMatrix()
        target = gasAt(x, y, z)
    end
    inside = inside + (target - inside) * math.min(1, EASE * dt / 1000)
    if inside < 0.002 and target == 0 then
        inside = 0
    end
    applyInside()
    -- the gas streaming past the camera, where the fog of it is on (not under a roof)
    if active and normal then
        insideView.draw(dt, inside)
    end
    -- the haze on the screen: the cloud around the camera in the open, what has seeped in under a roof
    local around = sheltered() and served or math.max(inside, served)
    shelter.draw(dt)
    haze = haze + (around - haze) * math.min(1, HAZE_EASE * dt / 1000)
    if haze < 0.002 and around == 0 then
        haze = 0
    end
end)

-- under the HUD and every window: drawn before GTA's HUD and the onClientRender overlays
addEventHandler("onClientHUDRender", root, function()
    if haze > 0.01 then
        local lit = daylight()
        local colour = tocolor(GAS[1] * lit, GAS[2] * lit, GAS[3] * lit, TINT_ALPHA * haze)
        dxDrawRectangle(0, 0, screenW, screenH, colour)
    end
end)

addEventHandler("toxicExposureSynced", localPlayer, function(strength)
    served = tonumber(strength) or 0
    ctx.served = served
end)

local function wornMask()
    local items = getResourceFromName("items")
    return items and getResourceState(items) == "running" and exports.items:maskProtection() or false
end

ctx.daylight, ctx.gasAt, ctx.sheltered, ctx.wornMask = daylight, gasAt, sheltered, wornMask
outsideView = loadFile("client/outside.lua")(ctx)
insideView = loadFile("client/inside.lua")(ctx)
shelter = loadFile("client/shelter.lua")(ctx)

addEventHandler("characterSkillsSynced", localPlayer, function(list)
    resistance = 0
    for _, row in ipairs(type(list) == "table" and list or {}) do
        if row.name == "PoisonResistance" then
            resistance = tonumber(row.amount) or 0
        end
    end
end)

-- Exported (hud): how protected from the gas the player is right now, or false when there is nothing to show (no
-- mask on and no cloud in the air). { total, mask, shelter (each 0..1), left (% of the mask's filter or life, or
-- false), breathing (the gas strength around the player, 0..1) }.
function protection()
    local mask = wornMask()
    if not mask and not active and served <= 0 then
        return false
    end
    local maskShare = mask and mask.protection or 0
    local shelterShare = 1 - math.min(1, shelter.openness())
    local taken = (1 - maskShare) * (1 - shelterShare) * (1 - 0.25 * resistance)
    return {
        total = 1 - taken,
        mask = maskShare,
        shelter = shelterShare,
        left = mask and mask.left or false,
        breathing = math.max(served, sheltered() and 0 or inside),
    }
end

-- The cloud in the air ---------------------------------------------------------------------------------------

local function anchor(t)
    local tick = getTickCount() - (tonumber(t) or 0) * 1000
    if tick < active.tick then
        active.tick = tick
    end
end

addEventHandler("toxicCloudStarted", root, function(cloud, knots, t)
    if type(cloud) ~= "table" or not tonumber(cloud.seed) or type(knots) ~= "table" or #knots == 0 then
        return
    end
    -- the lobes again from the seed: the plan's own copy arrived with its fractions cut to 32-bit floats
    cloud.lobes = cloudLogic.lobesOf(cloud.seed)
    if type(cloud.terrain) == "table" then
        terrain.setParams(cloud.terrain)
    end
    local held = {}
    for _, k in ipairs(knots) do
        cloudLogic.addKnot(held, k)
    end
    active = {
        cloud = cloud,
        knots = held,
        puffs = cloudLogic.puffs(cloud),
        tick = getTickCount() - (tonumber(t) or 0) * 1000,
        lobes = {},
    }
    ctx.active = active
    refresh()
end)

addEventHandler("toxicCloudSteered", root, function(i, x, y, vx, vy, wind, t, endAt)
    if not active then
        return
    end
    anchor(t)
    if tonumber(endAt) then
        active.cloud.endAt = tonumber(endAt)
    end
    local knot = { i = tonumber(i), x = tonumber(x), y = tonumber(y), vx = tonumber(vx), vy = tonumber(vy) }
    if not knot.i or not knot.x or not knot.y or not knot.vx or not knot.vy then
        return
    end
    knot.wind = tonumber(wind) or 0
    if cloudLogic.addKnot(active.knots, knot) == nil then
        triggerServerEvent("toxicCloudRequested", localPlayer) -- a knot went missing: take the window afresh
    end
end)

addEventHandler("toxicCloudEnded", root, function()
    active = nil
    ctx.active = nil
end)

-- The terrain grid ------------------------------------------------------------------------------------------
-- Sent by the server once (latent) and kept in a private file; asked for again only when its hash differs.

local TERRAIN_FILE = "@terrain.bin"
local terrainHash = false

local function adoptTerrain(bytes)
    local params = terrain.params()
    local t = terrainLogic.load(bytes, params)
    if not t then
        return false
    end
    terrain, terrainHash = t, hash("md5", bytes)
    ctx.terrain = t
    return true
end

local function readTerrainFile()
    if not fileExists(TERRAIN_FILE) then
        return
    end
    local f = fileOpen(TERRAIN_FILE, true)
    if not f then
        return
    end
    local bytes = fileRead(f, fileGetSize(f))
    fileClose(f)
    adoptTerrain(bytes)
end

addEventHandler("toxicTerrainSent", resourceRoot, function(bytes, h)
    if type(bytes) ~= "string" or hash("md5", bytes) ~= h or not adoptTerrain(bytes) then
        return
    end
    local f = fileCreate(TERRAIN_FILE)
    if f then
        fileWrite(f, bytes)
        fileClose(f)
    end
end)

addEventHandler("toxicTerrainChanged", resourceRoot, function(h)
    if h ~= terrainHash then
        triggerServerEvent("toxicTerrainRequested", localPlayer, terrainHash)
    end
end)

-- The plume on the map, for on-duty staff only --------------------------------------------------------------

local MAP_ROWS = 14
local MAP_MS = 500
local MAP_COLOUR = { 150, 190, 40, 130 }
local areas = nil -- radararea per row while shown
local rowsOut = {}

local function hideMap()
    if areas then
        for _, area in ipairs(areas) do
            if isElement(area) then
                destroyElement(area)
            end
        end
        areas = nil
    end
end

setTimer(function()
    if not active or getElementData(localPlayer, "staff.duty") ~= true then
        hideMap()
        return
    end
    if active.at ~= getTickCount() then
        refresh()
    end
    if not areas then
        areas = {}
        local c = MAP_COLOUR
        for i = 1, MAP_ROWS do
            areas[i] = createRadarArea(0, 0, 1, 1, c[1], c[2], c[3], c[4])
        end
    end
    cloudLogic.rows(active.lobes, MAP_ROWS, rowsOut)
    for i, area in ipairs(areas) do
        local row = rowsOut[i]
        if isElement(area) then
            if row[3] > 0 then
                setElementPosition(area, row[1], row[2], 0) -- a radar area lies flat, but z is still required
                setRadarAreaSize(area, row[3], row[4])
            else
                setElementPosition(area, -20000, -20000, 0)
                setRadarAreaSize(area, 1, 1)
            end
        end
    end
end, MAP_MS, 0)

addEventHandler("onClientResourceStart", resourceRoot, function()
    buildMaterial()
    readTerrainFile()
    triggerServerEvent("toxicTerrainRequested", localPlayer, terrainHash)
    triggerServerEvent("toxicCloudRequested", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    hideMap()
    restoreWorld()
    active = nil
    solidFoliage(0)
end)
