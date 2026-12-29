local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local util = loadstring(exports.lib:getModule("util"), "=lib/util.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local function loadFile(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=items/" .. path))()
end
local geometry = loadFile("shared/logic/geometry.lua")
local diff = loadFile("shared/logic/diff.lua")
local ammo = loadFile("shared/logic/ammo.lua")
local apparel = loadFile("shared/logic/apparel.lua")
local armourLogic = loadFile("shared/logic/armour.lua")
local masksLogic = loadFile("shared/logic/masks.lua")
local gogglesLogic = loadFile("shared/logic/goggles.lua")
local skins = loadFile("shared/logic/skins.lua")
apparel.skins = skins
apparel.bodies = loadFile("shared/logic/bodies.lua")
local clothes = loadFile("shared/logic/clothes.lua")
local cooking = loadFile("shared/logic/cooking.lua")
local liquids = loadFile("shared/logic/liquids.lua")
local gas = loadFile("shared/logic/gas.lua")
local small = loadFile("shared/logic/smallitems.lua")
local fishing = loadFile("shared/logic/fishing.lua")
local gardening = loadFile("shared/logic/gardening.lua")
local machines = loadFile("shared/logic/machines.lua")
local furniture = loadFile("shared/logic/furniture.lua")
local weaponrack = loadFile("shared/logic/weaponrack.lua")
-- the logic modules' label words take a key; on the server, without a reader, they read in English
for _, m in ipairs({ ammo, clothes, cooking, liquids, small, gardening, machines }) do
    m.tr = function(key)
        return exports.data:t("en", key)
    end
end

-- export: whether a ped model is a woman (staff picks the duty skin from it)
function isFemaleSkin(skin)
    return skins.isFemale(skin)
end

-- export: a new character's skin, upstream's clothes roll limited to one gender (character picks the gender)
function rollSpawnSkin(female)
    return clothes.roll(math.random, math.random, female and clothes.FEMALE or clothes.MALE)
end

-- Per-player item state, shared with the server modules (they capture this table).
local state = {
    settings = {}, -- gamemode settings map (db.settings)
    sent = {}, -- player -> set of world item ids the client shows; nil until the character spawned
    held = {}, -- player -> { id, uname, hp, data } in hand
    holdCancel = {}, -- player -> function undoing the timed hold (tent, harvest) the interact key let go of
    worn = {}, -- player -> { id, uname, hp, data } bag on the back
    hat = {}, -- player -> { id, uname, hp, data } worn hat
    mask = {}, -- player -> { id, uname, hp, data } worn mask
    eyes = {}, -- player -> { id, uname, hp, data } worn goggles (server/goggles.lua)
    eyesOn = {}, -- player -> true while those goggles are switched on
    torchOn = {}, -- player -> true while the Flashlight in the hand is switched on (server/flashlight.lua)
    armour = {}, -- player -> { id, uname, hp, data } worn armour
    holster = {}, -- player -> { id, uname, hp, data } holstered weapon
    parachute = {}, -- player -> { id, uname, hp, data } worn parachute (server/parachute.lua)
    typeCache = {}, -- uname -> item type or false
}

local function itemType(uname)
    if state.typeCache[uname] == nil then
        state.typeCache[uname] = exports.data:itemType(uname) or false
    end
    return state.typeCache[uname] or nil
end

local function defaultAmmo(calibre)
    local list = calibre and exports.data:ammoTypesForCalibre(calibre)
    return list and list[1] or nil
end

local function charId(player)
    return exports.character:getCharacterId(player)
end

-- one event per procedure callback: ok and code come from the db.call result (res == false: the query itself failed)
local function logProc(kind, player, res, fields)
    fields.player = player
    fields.ok = res and res.ok or false
    fields.code = res and res.code or "DB_ERROR"
    log.event(kind, fields)
end

-- the resource that called an exported function, for the destroy events of exports with no reason of their own
local function callerName()
    return sourceResource and getResourceName(sourceResource) or nil
end

local hands
local armourDurability
local maskWear

-- every refusal a player sees goes through here; one that contradicts the hand in memory reloads it (hands.resyncIf)
local function toast(player, code)
    if isElement(player) then
        if hands and type(code) == "string" then
            hands.resyncIf(player, code)
        end
        triggerClientEvent(player, "toastShown", player, code)
    end
end

-- an item the character owns: held, in the inventory, in the worn bag, or in the side container they have open
local OWNED_SQL = "SELECT i.type_uname AS uname, i.data, i.container_id FROM items i "
    .. "LEFT JOIN containers c ON c.id = i.container_id LEFT JOIN items owner ON owner.id = c.owner_item_id "
    .. "WHERE i.id = ? AND (i.holder_char_id = ? OR c.owner_char_id = ? OR owner.holder_char_id = ? "
    .. "OR i.container_id = ?)"

local world = loadFile("server/world.lua")({
    db = db,
    net = net,
    log = log,
    state = state,
    geometry = geometry,
    diff = diff,
    charId = charId,
    clientData = small.clientData,
})

-- Deletes an item the player owns (held, in their inventory or worn bag). cb(ok) runs only while the player exists.
-- reason is the item.destroyed log reason (used, broken, ...); by names the calling resource of an export.
local function destroy(itemId, player, cb, reason, by)
    local cid = charId(player)
    if not cid then
        return false
    end
    local held = state.held[player]
    local uname = held and held.id == itemId and held.uname or nil
    db.call("item_destroy", { itemId, cid }, function(res, ctx)
        local ok = res and res.ok or false
        logProc("item.destroyed", ctx.player, res, {
            item_id = ctx.itemId,
            uname = ctx.uname,
            reason = ctx.reason or "unknown",
            by = ctx.by,
            character_id = cid,
        })
        if ok then
            world.forgetEverywhere(ctx.itemId)
            triggerEvent("itemDestroyed", resourceRoot, ctx.itemId)
        end
        if not isElement(ctx.player) then
            return
        end
        if ok and state.held[ctx.player] and state.held[ctx.player].id == ctx.itemId then
            hands.setHeld(ctx.player, nil)
        end
        if ctx.cb then
            ctx.cb(ok, res and res.code or "DB_ERROR")
        end
    end, { player = player, itemId = itemId, cb = cb, uname = uname, reason = reason, by = by })
    return true
end

local function isKnockedOut(player)
    return exports.character:isKnockedOut(player) == true
end

local function isPlayerCuffed(player)
    return exports.character:isPlayerCuffed(player) == true
end

local function setPlayerCuffed(player, toggle)
    return exports.character:setPlayerCuffed(player, toggle)
end

local function isIncapacitated(player)
    return isKnockedOut(player) or isPlayerCuffed(player)
end

-- upstream player/disallow-actions.pwn IsBadInteract: cuffed, on staff duty, knocked out or hands up; such a player
-- picks nothing up, opens no inventory or container, takes nothing out of one and uses nothing
local function isStaffOnDuty(player)
    local staffRes = getResourceFromName("staff")
    return staffRes ~= false and getResourceState(staffRes) == "running" and exports.staff:isOnDuty(player) == true
end

-- ignoreDuty: only what keeps anyone's hands off the world (knocked out, hands up), not staff duty. A player held
-- watching a replay of their own character (/replay show, "replay.shield" = "held") touches nothing either.
local function isBadInteract(player, ignoreDuty)
    if
        isIncapacitated(player)
        or exports.character:isHandsUp(player)
        or getElementData(player, "replay.shield") == "held"
    then
        return true
    end
    return not ignoreDuty and isStaffOnDuty(player)
end

hands = loadFile("server/hands.lua")({
    db = db,
    net = net,
    state = state,
    geometry = geometry,
    small = small,
    ammo = ammo,
    liquids = liquids,
    apparel = apparel,
    armour = armourLogic,
    masks = masksLogic,
    goggles = gogglesLogic,
    type = itemType,
    defaultAmmo = defaultAmmo,
    charId = charId,
    toast = toast,
    world = world,
    destroy = destroy,
    isIncapacitated = isIncapacitated,
    isBadInteract = isBadInteract,
    isStaffOnDuty = isStaffOnDuty,
    isKnockedOut = isKnockedOut,
    isPlayerCuffed = isPlayerCuffed,
    setPlayerCuffed = setPlayerCuffed,
    clientItem = small.clientItem,
    tornBagModel = small.tornBagModel,
})

-- a sealed box (a bin bag the world filled) is torn open and spills what it holds on the ground
local spillSrv = loadFile("server/spill.lua")({
    db = db,
    state = state,
    spill = loadFile("shared/logic/spill.lua"),
    world = world,
    charId = charId,
    isBadInteract = isBadInteract,
    log = log,
})

local containers = loadFile("server/containers.lua")({
    spill = spillSrv,
    small = small,
    db = db,
    net = net,
    state = state,
    type = itemType,
    charId = charId,
    toast = toast,
    hands = hands,
    apparel = apparel,
    world = world,
    -- refreshPlayer is defined further down: looked up when called, not now (it was always nil here)
    refreshPlayer = function(player)
        return refreshPlayer(player)
    end,
    isIncapacitated = isIncapacitated,
    isBadInteract = isBadInteract,
})
hands.setContainers(containers)
local armourCtx = { state = state, hands = hands, destroy = destroy, world = world, armour = armourLogic }
armourCtx.sendInventory = function(player)
    return sendInventory(player)
end
armourDurability = loadFile("server/armour.lua")(armourCtx)
maskWear = loadFile("server/masks.lua")({
    state = state,
    hands = hands,
    destroy = destroy,
    world = world,
    masks = masksLogic,
    toast = toast,
    log = log,
    sendInventory = function(player)
        return containers.refreshInventory(player)
    end,
})
local gogglesWear = loadFile("server/goggles.lua")({
    net = net,
    state = state,
    hands = hands,
    goggles = gogglesLogic,
    charId = charId,
    toast = toast,
    log = log,
    isBadInteract = isBadInteract,
    sendInventory = function(player)
        return containers.refreshInventory(player)
    end,
})
loadFile("server/flashlight.lua")({
    net = net,
    state = state,
    hands = hands,
    flashlight = loadFile("shared/logic/flashlight.lua"),
    charId = charId,
    log = log,
    isBadInteract = isBadInteract,
})
local fixed = loadFile("server/fixed.lua")({ db = db, world = world, log = util.log })
local cookingCtx = { db = db, state = state, type = itemType, toast = toast, world = world, hands = hands }
cookingCtx.cooking = cooking
local cookers = loadFile("server/cooking.lua")(cookingCtx)
hands.setCooking(cookers)
-- the held items' ammo, batched (hands.queueData)
setTimer(hands.flushData, 5000, 0)
local medical = loadFile("server/medical.lua")({ db = db, state = state, destroy = destroy, sendHeld = hands.sendHeld })
local function isOnDuty(player)
    local staffRes = getResourceFromName("staff")
    return staffRes ~= false and getResourceState(staffRes) == "running" and exports.staff:isOnDuty(player) == true
end
local cuffsCtx = { db = db, state = state, hands = hands, destroy = destroy, charId = charId, toast = toast }
cuffsCtx.isPlayerCuffed, cuffsCtx.setPlayerCuffed, cuffsCtx.isOnDuty = isPlayerCuffed, setPlayerCuffed, isOnDuty
local cuffs = loadFile("server/cuffs.lua")(cuffsCtx)
hands.setCuffs(cuffs)
-- a held item's data rewritten in place (a sip from a container): the row, the hand and the client
local function writeHeldData(player, itemId, data)
    db.exec("UPDATE items SET data = ? WHERE id = ?", { toJSON(data):sub(2, -2), itemId })
    local held = state.held[player]
    if held and held.id == itemId then
        held.data = data
        hands.sendHeld(player, held)
    end
end
local drinking = loadFile("server/drinking.lua")({
    state = state,
    liquids = liquids,
    type = itemType,
    toast = toast,
    writeHeldData = writeHeldData,
})
-- the interact key released (or the player walked off) during a tent or harvest hold: its timer was never tracked
-- anywhere else, so each hold leaves a function that undoes it
net.handler("holdActionCancelRequested", function(player)
    local undo = state.holdCancel[player]
    if not undo then
        return
    end
    state.holdCancel[player] = nil
    undo()
    setPedAnimation(player)
    triggerClientEvent(player, "vehicleHoldStopped", player)
end, { rate = 5 })

-- the interact key released during a treatment or a drink (items/client/main.lua)
net.handler("treatmentCancelRequested", function(player)
    medical.cancel(player)
    drinking.cancel(player)
    cuffs.cancel(player)
end)
local clothesInstance = loadFile("server/clothes.lua")({
    db = db,
    state = state,
    clothes = clothes,
    skins = skins,
    charId = charId,
    toast = toast,
    sendInventory = containers.sendInventory,
    openContainerId = containers.openContainerId,
    sendHeld = hands.sendHeld,
})
containers.setClothes(clothesInstance)
-- seed bags and plant pots (#142)
local garden = loadFile("server/gardening.lua")({
    db = db,
    net = net,
    state = state,
    type = itemType,
    toast = toast,
    world = world,
    gardening = gardening,
    liquids = liquids,
    decodeData = hands.decodeData,
    updateHeldData = function(player, data)
        return updateHeldData(player, data)
    end,
})
-- the Flood Light: a Tool Battery in it or a Generator near lights the room it stands in
local floodLight = loadFile("server/floodlight.lua")({
    db = db,
    net = net,
    state = state,
    toast = toast,
    world = world,
    hands = hands,
    destroy = destroy,
    charId = charId,
    decodeData = hands.decodeData,
    updateHeldData = function(player, data)
        return updateHeldData(player, data)
    end,
    flood = loadFile("shared/logic/floodlight.lua"),
    machines = machines,
})
-- notes, signs, dice, the locator, the stun gun and the molotov (#136)
local smallItems = loadFile("server/smallitems.lua")({
    db = db,
    net = net,
    state = state,
    type = itemType,
    charId = charId,
    toast = toast,
    destroy = destroy,
    destroyWorldItem = function(id, reason, withContents, cb)
        return destroyWorldItem(id, reason, withContents, cb)
    end,
    world = world,
    updateHeldData = function(player, data)
        return updateHeldData(player, data)
    end,
    decodeData = hands.decodeData,
    small = small,
    firework = loadFile("shared/logic/firework.lua"),
    liquids = liquids,
    ammo = ammo,
    sendInventory = containers.sendInventory,
    ownedSql = OWNED_SQL,
    isBadInteract = isBadInteract,
    openContainerId = containers.openContainerId,
    dropHeld = function(player, opts)
        return hands.dropHeld(player, opts)
    end,
    garden = garden,
    floodlight = floodLight,
})
hands.setSmall(smallItems)
-- the Parachute: worn, it is GTA's parachute weapon
local parachute = loadFile("server/parachute.lua")({
    db = db,
    net = net,
    state = state,
    charId = charId,
    toast = toast,
    destroy = destroy,
    hands = hands,
    small = small,
})
hands.setParachute(parachute)
containers.setParachute(parachute)

-- A Grenade, Tear Gas, Molotov or Remote Bomb leaves the hand as GTA's projectile, which the server never sees
-- (onPlayerWeaponFire is only for shots): the thrower's client reports it (client/main.lua) and the item thrown is
-- destroyed, so it no longer sits in the hand to be dropped or thrown again. One item is one throw: the weapon is given
-- one round. A thrown Remote Bomb leaves GTA's own detonator (weapon 40) with the client, which sets it off.
local THROWN_WEAPONS = { [16] = true, [17] = true, [18] = true, [39] = true }
net.handler("heldItemThrown", function(player, weapon)
    local held = state.held[player]
    local t = held and itemType(held.uname)
    local w = t and t.category == "weapon" and t.categoryData and t.categoryData.baseWeapon
    if not held or held.thrown or not THROWN_WEAPONS[w] or w ~= weapon or isPedDead(player) then
        return
    end
    held.thrown = true -- the destroy is under way: a second report for the same throw is ignored
    destroy(held.id, player, nil, "thrown")
end, { rate = 5 })
-- the Fishing Rod (#141)
loadFile("server/fishing.lua")({ db = db, net = net, state = state, toast = toast, world = world, fishing = fishing })
-- the Generator's engine, its fuel burn and the Extension Cords from it into a building's mains (power)
local generators = loadFile("server/generators.lua")({
    db = db,
    net = net,
    state = state,
    toast = toast,
    world = world,
    hands = hands,
    charId = charId,
    decodeData = hands.decodeData,
    updateHeldData = function(player, data)
        return updateHeldData(player, data)
    end,
    machines = machines,
})
-- the scrap machine, the refining machine and the water purifier (#145)
local machinesSrv = loadFile("server/machines.lua")({
    db = db,
    net = net,
    state = state,
    type = itemType,
    toast = toast,
    world = world,
    hands = hands,
    containers = containers,
    machines = machines,
    liquids = liquids,
    decodeData = hands.decodeData,
    charId = charId,
    isBadInteract = isBadInteract,
    generators = generators,
})
hands.setMachines(machinesSrv)
containers.setMachines(machines, liquids)
-- desks, tables, the gun case and the cupboard (#148)
local furnitureCtx = { db = db, state = state, type = itemType, toast = toast, world = world, hands = hands }
furnitureCtx.furniture, furnitureCtx.decodeData, furnitureCtx.charId = furniture, hands.decodeData, charId
furnitureCtx.weaponrack = weaponrack
local furnitureSrv = loadFile("server/furniture.lua")(furnitureCtx)
hands.setFurniture(furnitureSrv)
-- the snack machines: glass to break, then a take-only container (shared/logic/vending.lua)
local vendingSrv = loadFile("server/vending.lua")({
    db = db,
    net = net,
    toast = toast,
    world = world,
    containers = containers,
    vending = loadFile("shared/logic/vending.lua"),
    decodeData = hands.decodeData,
    log = log,
})
hands.setVending(vendingSrv)
-- the staff resource's item manager: create, edit, move and destroy any item (the staff* exports below)
local staffItems = loadFile("server/staff.lua")({
    db = db,
    log = log,
    state = state,
    world = world,
    hands = hands,
    containers = containers,
    machines = machines,
    furniture = furniture,
    weaponrack = weaponrack,
    vending = vendingSrv,
    type = itemType,
    charId = charId,
})

loadFile("server/use.lua")({
    isBadInteract = isBadInteract,
    medical = medical,
    drinking = drinking,
    db = db,
    net = net,
    state = state,
    type = itemType,
    charId = charId,
    toast = toast,
    destroy = destroy,
    sendInventory = containers.sendInventory,
    decodeData = hands.decodeData,
    cooking = cooking,
    cookers = cookers,
    world = world,
    openContainerId = containers.openContainerId,
    clothes = clothesInstance,
    small = smallItems,
    parachute = parachute,
    garden = garden,
    ownedSql = OWNED_SQL,
    apparel = apparel,
    wear = containers.wear,
    openSide = containers.openSide,
    masks = masksLogic,
    maskWear = maskWear,
    goggles = gogglesLogic,
    gogglesWear = gogglesWear,
})

addEventHandler("onResourceStart", resourceRoot, function()
    if not db.connect("items") then
        return
    end
    db.settings(function(map)
        state.settings = map
    end)
    fixed.start()
    machinesSrv.start()
    vendingSrv.start()
    floodLight.start()
    generators.start()
    -- restart: every spawned character gets its held item and worn bag back and a fresh world projection
    for _, p in ipairs(getElementsByType("player")) do
        if charId(p) then
            state.sent[p] = {}
            hands.rebuildCarried(p)
        end
    end
end)

-- MTA drops a client event the client has not added yet: a sync sent before this player's items scripts ran
-- (`restart items`, a slow download) marked ids as sent that the client never drew. Once they run, start the
-- projection from scratch.
addEventHandler("onPlayerResourceStart", root, function(res)
    if res ~= getThisResource() or not charId(source) then
        return
    end
    state.sent[source] = {}
    world.syncPlayer(source)
end)

addEventHandler("characterSpawned", root, function()
    -- keep an existing sent-set: the client still shows those objects, the diff stays exact
    state.sent[source] = state.sent[source] or {}
    hands.rebuildCarried(source)
end)

addEventHandler("characterDied", root, function()
    -- character_death_drop already moved everything to the world; the next sync projects it
    hands.setHeld(source, nil)
    hands.setWorn(source, nil)
    hands.clearGear(source)
end)

-- /dropall (character, character_drop_all) put everything on the ground; the next world sync shows it
addEventHandler("characterItemsDropped", root, function()
    hands.setHeld(source, nil)
    hands.setWorn(source, nil)
    hands.clearGear(source)
    exports.ui:hideTip(source)
end)

-- Help tips (upstream ui/tool-tip.pwn): an item picked up shows its tooltip (item.<uname>.tip, lang.itemTip) for
-- 20 s with upstream's footer; dropping one hides it. Types without a text show nothing.
-- lang:begin
local TIP_FOOTER = "common.tips.tooltipsFooter"
-- lang:end

addEventHandler("itemMoved", root, function(_, from, to)
    local item = state.held[source]
    if from == "world" and to == "held" and item then
        if item.uname == "Battery" then
            local level = math.floor(small.carBatteryCharge(item.id, item.data) + 0.5)
            -- a loot battery keeps the level it showed from here on: the vehicle reads it from the item's data
            if not small.hasCarBatteryCharge(item.data) then
                hands.syncHeldData(source, item, { charge = level, capacity = small.carBatteryCapacity(item.id) })
            end
            triggerClientEvent(source, "toastShown", source, string.format("BATTERY_LEVEL:%d", level))
        end
        local text = lang.itemTip(item.uname, source)
        if text then
            exports.ui:showTip(source, text, lang.textFor(source, TIP_FOOTER), 20000)
        end
    elseif from == "held" and (to == "world" or to == "parachute") then
        exports.ui:hideTip(source)
    end
end)

-- staff on duty hold no GTA weapon (server/hands.lua armHeld); the staff resource sets the flag
addEventHandler("onElementDataChange", root, function(key)
    if key == "staff.duty" and getElementType(source) == "player" then
        hands.dutyChanged(source)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    hands.dropOnQuit(source) -- before clearHeld: what lies in the hands falls to the floor
    hands.clearHeld(source)
    hands.setWorn(source, nil)
    hands.clearGear(source)
    state.sent[source] = nil
end)

addEventHandler("onResourceStop", resourceRoot, function()
    hands.flushData(nil, true)
    for p in pairs(state.held) do
        hands.clearHeld(p)
    end
    for p in pairs(state.worn) do
        hands.setWorn(p, nil)
    end
end)

function refreshPlayer(player)
    if not isElement(player) then
        return false
    end
    state.sent[player] = state.sent[player] or {}
    world.syncPlayer(player)
    return true
end

-- crafting: a construction tool on furniture with nothing to build goes on the furniture (#148)
function placeOnFurniture(player, furnitureId)
    furnitureId = tonumber(furnitureId)
    if not isElement(player) or not furnitureId then
        return false
    end
    return furnitureSrv.placeOn(player, furnitureId)
end

-- A world item's row changed in place (door swung, tent pitched): every client that shows it gets it again.
function resendWorldItem(itemId)
    itemId = tonumber(itemId)
    if not itemId then
        return false
    end
    world.resendEverywhere(itemId)
    return true
end

function createStartingItems(cid, unames)
    local player = exports.character:getPlayerByCharacterId(cid)
    local containerId = player and exports.character:getInventoryContainerId(player)
    if not containerId then
        return false
    end
    for _, uname in ipairs(unames) do
        db.call("item_create_in_container", { uname, containerId }, function(res, ctx)
            if res and res.ok then
                triggerEvent("itemCreated", resourceRoot, res.payload.item_id)
            else
                util.log("items", "warn", "starting item %s: %s", ctx.uname, res and res.code or "DB_ERROR")
            end
            logProc("item.created", ctx.player, res, {
                item_id = res and res.ok and res.payload.item_id or nil,
                uname = ctx.uname,
                source = "starting",
                container_id = containerId,
                character_id = cid,
            })
        end, { uname = uname, player = player })
    end
    return true
end

function destroyItem(itemId, player, cb, reason)
    itemId = tonumber(itemId)
    if not itemId or not isElement(player) then
        if cb then
            cb(false, "INVALID_ARGS")
        end
        return false
    end
    return destroy(itemId, player, cb, reason or "external", callerName())
end

function sendInventory(player)
    if isElement(player) then
        containers.sendInventory(player)
    end
end

-- Deletes an item lying in the world. One that is a bag, box or bench with something still inside is left alone
-- (fk_items_container would take what it holds with it) unless withContents is true, which only a blast that is
-- meant to take everything passes (a walk-in trailer going up). cb(ok, code) when given.
function destroyWorldItem(itemId, reason, withContents, cb)
    itemId = tonumber(itemId)
    if not itemId then
        return false
    end
    local by = callerName()
    local sql = "DELETE FROM items WHERE id = ? AND container_id IS NULL AND holder_char_id IS NULL"
    if not withContents then
        sql = sql
            .. " AND NOT EXISTS (SELECT 1 FROM items c JOIN containers k ON k.id = c.container_id"
            .. " WHERE k.owner_item_id = items.id)"
    end
    db.exec(sql, { itemId }, function(ok, _, affected)
        local gone = ok and tonumber(affected) == 1
        if gone then
            world.forgetEverywhere(itemId)
            triggerEvent("itemDestroyed", resourceRoot, itemId)
        end
        local code = gone and "OK" or (ok and "NOT_DELETED" or "DB_ERROR")
        log.event("item.destroyed", {
            item_id = itemId,
            reason = reason or "external",
            by = by,
            ok = gone,
            code = code,
            where = "world",
            with_contents = withContents and true or nil,
        })
        if cb then
            cb(gone, code)
        end
    end)
    return true
end

-- A function does not cross an export (it arrives as nil), so the staff exports below take a token (a string or a
-- number, nil = no notice wanted) and answer, once, with the server-side event
-- itemStaffOpFinished(token, ok, code, payload) from resourceRoot: on every path, a refusal of the arguments
-- included (then before the export returns). payload is plain data (strings, numbers, booleans, tables of them).
local function staffDone(token)
    if type(token) == "function" then
        return token -- a caller inside this resource
    end
    if type(token) ~= "string" and type(token) ~= "number" then
        return nil
    end
    local fired = false
    return function(ok, code, payload)
        if fired then
            return
        end
        fired = true
        payload = type(payload) == "table" and payload or nil
        triggerEvent("itemStaffOpFinished", resourceRoot, token, ok == true, tostring(code or "DB_ERROR"), payload)
    end
end

-- Staff /di: deletes every loose world item within radius of a point (one SELECT, one batched DELETE). Items in
-- containers or on characters are never touched. done: a token for itemStaffOpFinished (payload { count = n },
-- BAD_ARGS and DB_ERROR with ok false), or inside this resource a function called with the count.
function destroyWorldItemsNear(x, y, z, radius, interior, dimension, done)
    local cb = staffDone(done) -- cb(count, code): code nil = done
    if cb and type(done) ~= "function" then
        local finished = cb
        cb = function(count, code)
            finished(code == nil, code or "OK", { count = count })
        end
    end
    x, y, z, radius = tonumber(x), tonumber(y), tonumber(z), tonumber(radius)
    if not x or not y or not z or not radius or radius <= 0 then
        if cb then
            cb(0, "BAD_ARGS")
        end
        return false
    end
    local by = callerName()
    -- the broad phase goes through world_items_pos (the items on the ground, current rows only, spatial index); the
    -- box is a metre wider than the sphere, which stays the exact test. Filtering items itself on x and y walked
    -- the whole table, its history included.
    local reach = radius + 1
    local sql = "SELECT i.id FROM world_items_pos p JOIN items i ON i.id = p.item_id"
        .. " WHERE MBRContains(ST_GeomFromText(?), p.pos) AND i.interior <=> ? AND i.dimension <=> ?"
        .. " AND POW(i.x - ?, 2) + POW(i.y - ?, 2) + POW(i.z - ?, 2) <= ?"
    local wkt = geometry.polygonWKT(x - reach, y - reach, x + reach, y + reach)
    local params = { wkt, interior, dimension, x, y, z, radius * radius }
    params.n = 7
    db.query(sql, params, function(rows)
        if not rows or #rows == 0 then
            return cb and cb(0, not rows and "DB_ERROR" or nil)
        end
        local ids = {}
        for _, row in ipairs(rows) do
            ids[#ids + 1] = tonumber(row.id)
        end
        -- a join on the id list, not IN (subquery): the latter scans the whole items table
        local delete = "DELETE i FROM items i JOIN JSON_TABLE(?, '$[*]' COLUMNS (id INT PATH '$')) j ON j.id = i.id"
            .. " WHERE i.container_id IS NULL AND i.holder_char_id IS NULL"
        local json = toJSON(ids, true):sub(2, -2)
        db.exec(delete, { json }, function(ok)
            if not ok then
                return cb and cb(0, "DB_ERROR")
            end
            for _, id in ipairs(ids) do
                world.forgetEverywhere(id)
                triggerEvent("itemDestroyed", resourceRoot, id)
            end
            log.event("item.destroyed", {
                count = #ids,
                reason = "staff",
                by = by,
                x = math.floor(x),
                y = math.floor(y),
                z = math.floor(z),
                radius = radius,
                int = interior,
                dim = dimension,
                where = "world",
            })
            if cb then
                cb(#ids)
            end
        end)
    end)
    return true
end

-- exports for the staff resource's item manager (server/staff.lua): staff only, it checks level and duty itself.
-- actor: the staff player or nil (console); token: see staffDone, the answer comes once the procedure answered and
-- the views were refreshed
function staffCreateItems(actor, rows, token)
    return staffItems.create(actor, rows, staffDone(token), callerName())
end

function staffEditItem(actor, itemId, patch, token)
    return staffItems.edit(actor, itemId, patch, staffDone(token), callerName())
end

function staffMoveItem(actor, itemId, dest, token)
    return staffItems.move(actor, itemId, dest, staffDone(token), callerName())
end

function staffDestroyItems(actor, ids, withContents, token)
    return staffItems.destroy(actor, ids, withContents, staffDone(token), callerName())
end

-- Puts an item the player carries (pockets, bag, hands) on in its gear slot, as the Wear action does, without opening
-- their inventory or toasting: for staff dressing a player (the survivor package). The caller checks staff rights.
function staffWearItem(player, itemId)
    if not isElement(player) or getElementType(player) ~= "player" or not tonumber(itemId) then
        return false
    end
    containers.wear(player, itemId, true)
    return true
end

function staffLiveItem(itemId)
    return staffItems.live(itemId)
end

function forgetWorldItem(itemId)
    if world and world.forgetEverywhere then
        world.forgetEverywhere(tonumber(itemId))
    end
end

function dropHeld(player, action)
    if hands and hands.dropHeld then
        return hands.dropHeld(player, { action = action })
    end
    return false
end

function destroyContainerItem(itemId, reason)
    itemId = tonumber(itemId)
    if not itemId then
        return false
    end
    local by = callerName()
    -- container_item_destroy: only while it still lies in a container (a viewer who took it meanwhile keeps it),
    -- and the slots after it close up, in one transaction
    db.call("container_item_destroy", { itemId }, function(res)
        local contId = res and res.ok and res.payload and res.payload.container_id
        log.event("item.destroyed", {
            item_id = itemId,
            container_id = contId or nil,
            reason = reason or "external",
            by = by,
            ok = res and res.ok or false,
            code = res and res.code or "DB_ERROR",
            where = "container",
        })
        if contId then
            containers.containerChanged(contId) -- whoever has it open sees it gone
        end
    end)
    return true
end

-- export: the item in hand ({ id, uname, hp, data } or false). Other resources' servers read its real data (a key's
-- code); forClient = true gives the copy a client may be sent instead (smallitems.clientItem: no codes).
function getHeld(player, forClient)
    if not isElement(player) then
        return false
    end
    local item = state.held[player] or false
    return forClient and small.clientItem(item) or item
end

function setHeld(player, item)
    if not isElement(player) then
        return false
    end
    hands.setHeld(player, item)
    return true
end

-- A Gas Bottle's gas (shared/logic/gas.lua): a random fill for one found lying about, and the kg an item's data holds.
-- A trailer's mounted bottles (vehicles/server/gasbottles.lua) keep the same {gas = kg} per mount.
function rollGasBottle()
    return { gas = gas.roll(math.random), hp = 3 }
end

function gasBottleKg(data)
    return gas.of(data)
end

function clearHeld(player)
    if not isElement(player) then
        return false
    end
    -- setHeld(nil), not hands.clearHeld: only it tells the owner's client that the hands are empty. Without it
    -- the client went on holding a Tow Bar the server had fitted, and F did nothing until the hands changed again.
    hands.setHeld(player, nil)
    return true
end

function openTrunkContainer(player, vehicle, containerId, trunkTitle, trunkSize)
    if not isElement(player) or not isElement(vehicle) then
        return false
    end
    containers.openTrunk(player, vehicle, containerId, trunkTitle, trunkSize)
    return true
end

-- export: the glovebox of the vehicle the player sits in (vehicles resource, interact key from a front seat)
function openGlovebox(player, vehicle, containerId, title, size)
    if not isElement(player) or not isElement(vehicle) then
        return false
    end
    containers.openGlovebox(player, vehicle, containerId, title, size)
    return true
end

function closeTrunk(player)
    if not isElement(player) then
        return false
    end
    containers.closeTrunk(player)
    return true
end

-- export: how many players have this vehicle's trunk open (vehicles resource shuts the lid when none is left)
function trunkViewers(vehicle)
    return isElement(vehicle) and containers.trunkViewers(vehicle) or 0
end

function openWorldContainer(player, itemRow)
    if not isElement(player) or not itemRow then
        return false
    end
    containers.openWorldContainer(player, itemRow)
    return true
end

-- export: something outside the players' own actions changed this container's contents: its viewers are refreshed
function containerChanged(containerId)
    containers.containerChanged(containerId)
    return true
end

-- export: the side container the player has open and still in reach (trunk, box, tent, crate), or false
-- plain: false for a take-only snack machine or a machine's container (crafting's combine)
function getOpenContainerId(player, plain)
    return isElement(player) and containers.openContainerId(player, plain) or false
end

-- export: the container is about to go (a supply crate replaced by the next drop): closes it for whoever has it open
function closeContainerViewers(containerId)
    containers.closeViewers(containerId)
    return true
end

-- export: the container's contents changed outside its viewers' own actions (a workbench craft emptied it): whoever
-- has it open sees the change
function refreshContainerViewers(containerId)
    containers.containerChanged(containerId)
    return true
end

function openSupplyContainer(player, containerId, title, size, x, y, z)
    return containers.openSupplyContainer(player, containerId, title, size, x, y, z) == true
end

function closeContainer(player)
    if not isElement(player) then
        return false
    end
    containers.closeContainer(player)
    return true
end

-- export: a chest hit on the player's worn Armour; returns the bleed that gets through (upstream armour.pwn)
function armourHit(player, bleed, penetration)
    if not isElement(player) then
        return bleed
    end
    return armourDurability.hit(player, bleed, tonumber(penetration) or 0)
end

-- export (toxic): the player breathed gas of this strength (0..1) for dt seconds; the worn mask wears and the
-- share of the gas it kept out is returned, 0..1 (0 without a mask)
function maskBreathed(player, concentration, dt)
    if not isElement(player) then
        return 0
    end
    return maskWear.breathed(player, tonumber(concentration) or 0, tonumber(dt) or 0)
end

-- export (staff's spectate): the share of the gas the player's worn mask keeps out now, 0..1, or false with none
-- luacheck: globals maskProtectionOf
function maskProtectionOf(player)
    local item = isElement(player) and state.mask and state.mask[player]
    if not item then
        return false
    end
    return tonumber(masksLogic.protection(item.uname, item.data)) or 0
end

-- export: the item a player wears in a slot ("hat", "mask", "eyes", "armour", "holster") as { id, uname, data }, or
-- false
function getGear(player, slot)
    local item = isElement(player) and state[slot] and state[slot][player]
    return item and { id = item.id, uname = item.uname, data = item.data } or false
end

-- weapons: a headshot knocks the hat, the goggles and the mask off (hands.popGear, #137)
function popHeadgear(player)
    if not isElement(player) then
        return false
    end
    local any = false
    for _, slot in ipairs({ "hat", "eyes", "mask" }) do
        if hands.popGear(player, slot) then
            any = true
        end
    end
    return any
end

-- weapons: a fist hit while holding a stun gun (server/smallitems.lua); true when the stun gun took the hit
function meleeHit(attacker, victim)
    if not isElement(attacker) or not isElement(victim) then
        return false
    end
    return smallItems.meleeHit(attacker, victim) == true
end

function updateHeldData(player, nextData)
    if not isElement(player) then
        return false
    end
    local item = state.held[player]
    if not item then
        return false
    end
    item.data = nextData
    hands.publishAmmo(player, item)
    hands.queueData(item)
    hands.sendHeld(player, item)
    return true
end

-- world/server/trees.lua: petrol a held Chainsaw burns while felling; the units left, false without one in hand
function burnHeldFuel(player, units)
    if not isElement(player) then
        return false
    end
    return hands.burnFuel(player, units)
end

-- vehicles/server/main.lua: a fuel pump fills the held Chainsaw or Flamer; the litres taken, false without one
function fillHeldFuel(player, liquid, litres)
    if not isElement(player) then
        return false
    end
    return hands.fillFuel(player, liquid, litres)
end

-- crafting/server/export.lua: the machines, cooking and gathering recipes of the /recipes window in a language
-- (code, e.g. "pt"), from the same shared/logic/production.lua the client window reads
local production = loadFile("shared/logic/production.lua")
function getProductionRecipesIn(code)
    return production.build({
        tr = function(key)
            return exports.data:t(code, key)
        end,
        format = function(key, ...)
            return exports.data:t(code, key, ...)
        end,
        unames = exports.data:itemTypes(),
        itemType = itemType,
        machines = machines,
        cooking = cooking,
        gardening = gardening,
        small = small,
        fishing = fishing,
    })
end
