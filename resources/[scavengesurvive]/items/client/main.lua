-- luacheck: globals pickupCandidates canCarryWorldItem
-- Client entry: the item model resolver is shared by the world objects and the bone attachments; the inventory
-- list is UI only. The modules are read from the downloaded files in the order the <script> lines used to have.
local function loadModule(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=items/" .. path))()
end
local ammo = loadModule("shared/logic/ammo.lua")
local tent = loadModule("shared/logic/tent.lua")
local apparel = loadModule("shared/logic/apparel.lua")
apparel.skins = loadModule("shared/logic/skins.lua")
apparel.bodies = loadModule("shared/logic/bodies.lua")
local clothes = loadModule("shared/logic/clothes.lua")
local models = loadModule("client/models.lua")()
local geometry = loadModule("shared/logic/geometry.lua")
local cooking = loadModule("shared/logic/cooking.lua")
local liquids = loadModule("shared/logic/liquids.lua")
local gas = loadModule("shared/logic/gas.lua")
local masks = loadModule("shared/logic/masks.lua")
local goggles = loadModule("shared/logic/goggles.lua")
local small = loadModule("shared/logic/smallitems.lua")
local gardening = loadModule("shared/logic/gardening.lua")
local machines = loadModule("shared/logic/machines.lua")
-- the logic modules' label words in the local player's language (lib lang, auth's auth.lang)
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local outline = loadstring(exports.lib:getModule("outline"), "=lib/outline.lua")()
for _, m in ipairs({ ammo, clothes, cooking, liquids, small, gardening, machines }) do
    m.tr = lang.text
end
local worldCtx = { models = models, ammo = ammo, tent = tent, clothes = clothes, geometry = geometry }
worldCtx.cooking = cooking
worldCtx.small = small
worldCtx.gardening = gardening
worldCtx.machines = machines
worldCtx.furniture = loadModule("shared/logic/furniture.lua")
worldCtx.weaponrack = loadModule("shared/logic/weaponrack.lua")
worldCtx.vending = loadModule("shared/logic/vending.lua")
worldCtx.floodlight = loadModule("client/floodlight.lua")({
    flood = loadModule("shared/logic/floodlight.lua"),
    lang = lang,
})
-- the Generator's engine and the Extension Cords plugged into a building's mains (power)
worldCtx.power = loadModule("client/power.lua")({ machines = machines, lang = lang })
local world = loadModule("client/world.lua")(worldCtx)
loadModule("client/vending.lua")({ world = world, vending = worldCtx.vending })
local carry = loadModule("shared/logic/carry.lua")
local torch = loadModule("client/flashlight.lua")({ flashlight = loadModule("shared/logic/flashlight.lua") })
local attachCtx = { models = models, apparel = apparel, carry = carry, goggles = goggles, torch = torch }
local attach = loadModule("client/attach.lua")(attachCtx)
-- Reach checks distinguish crowbar work on installed panels from loose-item pickup.
worldCtx.heldUname = function()
    local _, uname = attach.heldObject(localPlayer)
    return uname
end
local preview = loadModule("client/preview.lua")({ logic = loadModule("shared/logic/preview.lua"), models = models })
local inventoryCtx = { ammo = ammo, apparel = apparel, clothes = clothes, models = models, preview = preview }
inventoryCtx.cooking = cooking
inventoryCtx.liquids = liquids
inventoryCtx.gas = gas
inventoryCtx.masks = masks
inventoryCtx.goggles = goggles

-- The local player's worn mask, from the element data every client gets: its type and the item data rebuilt from
-- its state (masks.dataOf), or nil without one.
local function wornMask(player)
    local uname = getElementData(player or localPlayer, "items.mask")
    if not uname or not masks.spec(uname) then
        return nil
    end
    return uname, masks.dataOf(uname, getElementData(player or localPlayer, "items.maskState"))
end

loadModule("client/breath.lua")({ masks = masks, worn = wornMask })
loadModule("client/goggles.lua")({ goggles = goggles, lang = lang, torch = torch })

-- Exported (character): what the legs still do with the mask on, { sprint, jump, maxMs, cooldownMs }, or false.
function maskLegs()
    local uname, data = wornMask()
    return uname and masks.legs(uname, data) or false
end

-- Exported (hud, toxic): the worn mask as { uname, protection, restriction, left (% or false), kind }, or false.
function maskProtection()
    local uname, data = wornMask()
    if not uname then
        return false
    end
    return {
        uname = uname,
        kind = masks.spec(uname).kind,
        protection = masks.protection(uname, data),
        restriction = masks.restriction(uname, data),
        left = data.wear or data.filter or false,
    }
end
inventoryCtx.small = small
inventoryCtx.gardening = gardening
-- the web inventory, the inventory UI: the list hands it every payload, and stands in only without a page
local webInventory = loadModule("client/webinventory.lua")({
    itemview = loadModule("shared/logic/itemview.lua"),
    surfaces = loadModule("shared/logic/surfaces.lua"),
    ground = loadModule("shared/logic/ground.lua"),
    apparel = apparel,
    world = world,
    lang = lang,
})
inventoryCtx.web = webInventory
loadModule("client/inventory.lua")(inventoryCtx)

-- luacheck: globals webInventoryIsOpen closeWebInventory webInventoryViewText
-- client exports for ui (listIsOpen, listClose, inventoryViewText answer for the web inventory too): it counts as an
-- open window, closing the window closes it, and its text is what staff spectate and the replay recorder see
function webInventoryIsOpen()
    return webInventory.isOpen() == true
end

function closeWebInventory()
    webInventory.close()
    return true
end

function webInventoryViewText()
    return webInventory.viewText()
end
loadModule("client/text.lua")(machines)
loadModule("client/combo.lua")({ models = models, lang = lang })
loadModule("client/firework.lua")(loadModule("shared/logic/firework.lua"))
loadModule("client/parachute.lua")(small)

-- a Grenade, Tear Gas, Molotov or Remote Bomb thrown: only this client sees the projectile, so it tells the server,
-- which destroys the item in hand (server/main.lua heldItemThrown)
local THROWN_WEAPONS = { [16] = true, [17] = true, [18] = true, [39] = true }
addEventHandler("onClientProjectileCreation", root, function(creator)
    local kind = getProjectileType(source)
    if creator == localPlayer and THROWN_WEAPONS[kind] then
        triggerServerEvent("heldItemThrown", localPlayer, kind)
    end
end)

-- client exports for the attachedit resource: preview offsets on the local player's own attachments
function setAttachPreview(slot, offsets, scale)
    return attach.setPreview(slot, offsets, scale)
end

-- client export for the hud: "Campfire" / "Barbecue" when one is within the pickup reach (2 m), else false
function nearbyCooker()
    return world.nearbyCooker(2.0) or false
end

-- client export for the hud: whether the item is a hat, mask, pair of goggles or armour that F wears from the
-- hand (#154)
function isHandWearable(uname)
    local slot = apparel.slotFor(uname)
    return slot == "hat" or slot == "mask" or slot == "eyes" or slot == "armour"
end

function nearbyContainerItem()
    local id, category, stuck = world.nearbyContainerItem(2.0)
    return id or false, category or false, stuck or false
end

-- (nearbyContainerItem's category is "fixed" for a take-only container such as the snack machine: no hold pickup;
-- stuck is true when the container does not fit through the way to the player: it opens, the hold does not lift it)

-- client export for the hud: a Sign or a body lying within reach (a tap of F edits or investigates it, a held F
-- picks it up): its id and uname, else false
function nearbyInspectable()
    local id, uname = world.nearbyInspectable(2.0)
    return id or false, uname or false
end

-- the distance to the nearest world item, or false (world's buttons give way to a nearer item)
function nearestItemDistance()
    return world.nearestItemDistance()
end

-- Built defences shield what stands behind them from explosions. GTA's own blast damage ignores walls (CWorld::
-- TriggerExplosion only measures distance), so the clients take the damage it deals and scale it: blastShare(x, y, z)
-- is the share of the latest explosion near that point that gets there, 1 when there was none. A charge from the
-- explosives resource is announced first with its item damage (blastAnnounced); each defence on the line from the
-- blast to the point takes up to its hitpoints of it, as explosives' spreadDamage charges them, and what is left over
-- goes on. Any other explosion (a vehicle blowing up) breaks no defence, so any defence stops it.
-- Callers: vehicles/client/blasts.lua (onClientVehicleDamage), weapons/client/damage.lua (onClientPlayerDamage).
local blastShareAt
do
    local KEEP_MS = 1000 -- GTA deals a blast's damage in its frame; peds get it queued, a little later
    local RADIUS = 25 -- the largest GTA explosion (a boat's or an aircraft's)
    local MATCH_M, ANNOUNCE_MS = 3, 3000
    local announced = {} -- { x, y, z, power, at }
    local blasts = {} -- { x, y, z, power, at }, newest last

    addEventHandler("blastAnnounced", root, function(x, y, z, power)
        announced[#announced + 1] = { x = x, y = y, z = z, power = tonumber(power) or 0, at = getTickCount() }
    end)

    addEventHandler("onClientExplosion", root, function(x, y, z)
        local now, power = getTickCount(), 0
        for n = #announced, 1, -1 do
            local a = announced[n]
            if now - a.at > ANNOUNCE_MS then
                table.remove(announced, n)
            elseif getDistanceBetweenPoints3D(x, y, z, a.x, a.y, a.z) <= MATCH_M then
                power = a.power
                table.remove(announced, n)
                break
            end
        end
        for n = #blasts, 1, -1 do
            if now - blasts[n].at > KEEP_MS then
                table.remove(blasts, n)
            end
        end
        blasts[#blasts + 1] = { x = x, y = y, z = z + 0.3, power = power, at = now }
    end)

    blastShareAt = function(tx, ty, tz)
        local now = getTickCount()
        for n = #blasts, 1, -1 do
            local b = blasts[n]
            if now - b.at <= KEEP_MS and getDistanceBetweenPoints3D(tx, ty, tz, b.x, b.y, b.z) <= RADIUS then
                -- cast from the point back to the blast: a charge set against a wall sits inside or on it, and a
                -- ray starting there would never meet the wall's face
                if b.power <= 0 then
                    return world.blastPowerLeft(tx, ty, tz, b.x, b.y, b.z, 1) > 0 and 1 or 0
                end
                return world.blastPowerLeft(tx, ty, tz, b.x, b.y, b.z, b.power) / b.power
            end
        end
        return 1
    end
end

function blastShare(tx, ty, tz)
    return blastShareAt(tx, ty, tz)
end

-- the machine within reach (#145): the hud's F taps to open it and holds for its menu
-- the objects of the world items of a type on this client, { [item id] = object } (vehicles: Welders and their torch)
function worldObjectsOfType(uname)
    return world.objectsOfType(uname)
end

-- the object of the item a player holds and its type, or false
function heldObjectOf(player)
    local obj, uname = attach.heldObject(player)
    if not obj then
        return false
    end
    return obj, uname
end

-- the machine within reach: its id and type, or false
function nearbyMachine()
    local id, uname, running = world.nearbyMachine(2.0)
    return id or false, uname or false, running == true
end

-- what a Crowbar's F works on (world.crowbarTarget): id, object (or false), uname, opens (a box it opens rather than
-- takes apart); else false
function nearbyCrowbarTarget()
    local id, obj, uname, opens = world.crowbarTarget()
    if not id then
        return false
    end
    return id, obj, uname, opens == true
end

-- the built defence F with a Motor or a Keypad in hand is fitted to (world.panelTarget): id and object (or false);
-- else false
function nearbyPanelTarget()
    local id, obj = world.panelTarget()
    if not id then
        return false
    end
    return id, obj
end

-- a world item's object, or false
function itemObject(id)
    return world.objectOf(id)
end

function pickupCandidates(targetId)
    return world.pickupCandidates(2.0, targetId)
end

function canCarryWorldItem(itemId)
    return world.canCarryWorldItem(itemId, 2.0) == true
end

function getAttachConfig(slot)
    return attach.getConfig(slot)
end

-- changing clothes (server/clothes.lua): the server times the hold and cancels it, the client only draws the bar
addEventHandler("clothesChangeStarted", localPlayer, function(durationMs)
    exports.ui:progressStart(lang.text("items.progress.changingClothes"), durationMs)
end)

addEventHandler("clothesChangeStopped", localPlayer, function()
    exports.ui:progressCancel()
end)

-- refuelling a machine (server/machines.lua, #145): the server moves the petrol while the key is held
addEventHandler("machineRefuelStarted", localPlayer, function(durationMs)
    exports.ui:progressStart(lang.text("items.progress.refuelling"), durationMs)
end)

addEventHandler("machineRefuelStopped", localPlayer, function()
    exports.ui:progressCancel()
end)

local function isKeyHeld(key, cmd)
    if getKeyState(key) then
        return true
    end
    local dev = getResourceFromName("dev")
    return dev and getResourceState(dev) == "running" and exports.dev:isHeld(cmd or key) == true
end

-- treatments (server/medical.lua): the healer holds the interact key, letting go cancels; the patient sees the bar
local treatmentTimer = nil
addEventHandler("treatmentStarted", localPlayer, function(durationMs, healer, label)
    exports.ui:progressStart(
        label or (healer and lang.text("items.progress.treating") or lang.text("items.progress.beingTreated")),
        durationMs
    )
    if isTimer(treatmentTimer) then
        killTimer(treatmentTimer)
    end
    if not healer then
        return
    end
    local key = string.lower(getKeyBoundToCommand("interact") or "f")
    treatmentTimer = setTimer(function()
        if not isKeyHeld(key, "interact") then
            killTimer(treatmentTimer)
            triggerServerEvent("treatmentCancelRequested", localPlayer)
        end
    end, 100, 0)
end)

addEventHandler("treatmentStopped", localPlayer, function()
    exports.ui:progressCancel()
    if isTimer(treatmentTimer) then
        killTimer(treatmentTimer)
    end
end)

loadModule("client/placement.lua")({
    world = world,
    geometry = geometry,
    models = models,
    attach = attach,
    small = small,
})

-- Actions exposed to the HUD interaction chooser.
-- uname: what the player holds (the hud passes it); a Hammer's entries build a defence lying unbuilt
function interactionActions(uname)
    return world.interactionActions(uname)
end

-- luacheck: globals getProductionRecipes
-- Read-only production catalog for the recipe browser (shared/logic/production.lua, also read by the server for
-- crafting's recipe export), in the local player's language.
local production = loadModule("shared/logic/production.lua")
local fishing = loadModule("shared/logic/fishing.lua")
function getProductionRecipes()
    return production.build({
        tr = lang.text,
        format = lang.format,
        unames = exports.data:itemTypes(),
        itemType = function(uname)
            return exports.data:itemType(uname)
        end,
        machines = machines,
        cooking = cooking,
        gardening = gardening,
        small = small,
        fishing = fishing,
    })
end

-- The world items a hold works on (building's build and removal, crafting's construction and deconstruction) stay
-- outlined while it lasts: the server names them when the hold starts and clears them when it stops early; the
-- outline also ends on its own once the hold's time is up.
local holdTargets = nil -- { ids, untilTick }
addEventHandler("itemHoldTargetsShown", localPlayer, function(ids, ms)
    if type(ids) ~= "table" or #ids == 0 then
        holdTargets = nil
        return
    end
    holdTargets = { ids = ids, untilTick = getTickCount() + math.min(tonumber(ms) or 0, 120000) + 300 }
end)
addEventHandler("itemHoldTargetsCleared", localPlayer, function()
    holdTargets = nil
end)
addEventHandler("onClientRender", root, function()
    if not holdTargets then
        return
    end
    if getTickCount() > holdTargets.untilTick then
        holdTargets = nil
        return
    end
    for _, id in ipairs(holdTargets.ids) do
        local obj = world.objectOf(id)
        if obj then
            outline.draw(obj)
        end
    end
end)

-- /replay (staff, the replay resource): hides the live world items for this client only, and draws rows of past states
function setWorldHidden(flag)
    world.setHidden(flag)
end

-- the model an item row draws with
function getWorldModel(row)
    return world.modelOf(row)
end

-- draws one item row (a table with uname, x, y, z, rz, interior, dimension, data) like the live world: handle, element
function buildWorldRow(row)
    return world.buildReplayRow(row)
end

function destroyWorldRow(handle)
    world.destroyReplayRow(handle)
end

function destroyWorldRows()
    world.destroyReplayRows()
end
