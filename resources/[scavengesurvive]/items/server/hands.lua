-- luacheck: read globals getElementsWithinRange sageomGetModelBounds
-- Hands and the worn bag: what a player carries is published as protected element data ("items.held" /
-- "items.bag" = type uname or false; "items.ammo" = loaded ammoItem uname or false, or "GasCan" while a
-- Chainsaw or Flamer still has fuel); every client draws its own bone-attached objects and bullet tracers
-- from it (client/attach.lua, weapons/client/tracer.lua).
-- ctx = { db, net, state, geometry, ammo, type, defaultAmmo, charId, toast, world } built by server/main.lua;
-- state.held / state.worn are shared with it. Busted loads this file with fake deps.
return function(ctx)
    local db, net, state, geometry, world = ctx.db, ctx.net, ctx.state, ctx.geometry, ctx.world
    local ammo, liquids = ctx.ammo, ctx.liquids
    local itemType, defaultAmmo, charId, toast = ctx.type, ctx.defaultAmmo, ctx.charId, ctx.toast
    local isIncapacitated = ctx.isIncapacitated
    local isBadInteract = ctx.isBadInteract or function()
        return false
    end
    local isStaffOnDuty = ctx.isStaffOnDuty or function()
        return false
    end
    local isKnockedOut = ctx.isKnockedOut
    local clientItem, tornBagModel = ctx.clientItem, ctx.tornBagModel
    local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local VANILLA_MELEE_MAX = 15
    local RELOAD_COOLDOWN_MS = 1000
    local GIVE_REACH = 1.5 -- metres to the player an item can be handed to
    local lastReload = {}
    local containers, cooking, small, machinesSrv, furnitureSrv, cuffsSrv = nil, nil, nil, nil, nil, nil
    local parachuteSrv = nil
    local M = {}

    -- one event per procedure callback: ok and code come from the db.call result (res == false: the query failed)
    local function logProc(kind, player, res, fields)
        fields.player = player
        fields.ok = res and res.ok or false
        fields.code = res and res.code or "DB_ERROR"
        log.event(kind, fields)
    end

    -- the player's position as the log's pos fields (x y z int dim), when the player is still there
    local function atPlayer(player, fields)
        if isElement(player) then
            local x, y, z = getElementPosition(player)
            fields.x, fields.y, fields.z = math.floor(x), math.floor(y), math.floor(z)
            fields.int, fields.dim = getElementInterior(player), getElementDimension(player)
        end
        return fields
    end

    function M.setContainers(c)
        containers = c
    end

    function M.setCooking(c)
        cooking = c
    end

    -- server/smallitems.lua: held-with-world pairs (Locator + phone, Stun Gun + Tool Battery, can + bottle), dice drops
    function M.setMachines(m)
        machinesSrv = m
    end

    -- server/cuffs.lua: the 3 s handcuffing hold
    function M.setCuffs(c)
        cuffsSrv = c
    end

    function M.setSmall(s)
        small = s
    end

    -- heldItemChanged with the hand as its holder's client may see it (smallitems.clientItem: no codes); every
    -- module that tells a client its hand changed sends it through here
    function M.sendHeld(player, item)
        if isElement(player) then
            triggerClientEvent(player, "heldItemChanged", player, item and clientItem(item) or false)
        end
    end

    -- server/parachute.lua: the worn Parachute is GTA's parachute weapon
    function M.setParachute(p)
        parachuteSrv = p
    end

    -- server/furniture.lua (#148): items put on desks and tables or shown in a gun case, the furniture never picked up
    function M.setFurniture(f)
        furnitureSrv = f
    end

    -- server/vending.lua: the snack machines, opened once their glass is broken and never picked up
    local vendingSrv
    function M.setVending(v)
        vendingSrv = v
    end

    local function baseWeapon(t)
        local w = t and t.category == "weapon" and t.categoryData and t.categoryData.baseWeapon
        return w and w > 0 and w or nil
    end

    local function defAmmoFor(t)
        if defaultAmmo and t and t.categoryData and t.categoryData.calibre then
            return defaultAmmo(t.categoryData.calibre)
        end
        return nil
    end

    -- A firearm with explicit data.mag uses that count (0 when unloaded); without data.mag it defaults
    -- to a full magazine (backwards compatibility for /additem and legacy items). Vanilla melee ids always get 1.
    local function ammoFor(t, data)
        if ammo and ammo.isLiquidWeapon(t) then -- Chainsaw, Flamer: only the petrol put in runs them
            return ammo.fuelUnits(data)
        end
        if data and data.mag ~= nil then
            return math.max(0, math.floor(tonumber(data.mag) or 0))
        end
        local w = baseWeapon(t)
        if w and w <= VANILLA_MELEE_MAX then
            return 1
        end
        local size = tonumber(t and t.categoryData and t.categoryData.magSize)
        return (size and size > 0) and size or 1
    end
    M.ammoFor = ammoFor

    local function decodeData(data)
        if not data or data == "" or data == false then
            return {}
        end
        if type(data) == "table" then
            return data
        end
        if type(data) == "string" then
            local t = fromJSON(data)
            return type(t) == "table" and t or {}
        end
        return {}
    end
    M.decodeData = decodeData

    local function publish(player, key, item)
        if isElement(player) then
            if key == "items.held" then
                -- a bin bag torn open is carried as its torn twin (smallitems.tornBagModel): the model goes first,
                -- every client reads it when items.held arrives
                local model = item and tornBagModel and tornBagModel(item.uname, item.data) or false
                setElementData(player, "items.heldModel", model, "broadcast", "deny")
            end
            setElementData(player, key, item and item.uname or false, "broadcast", "deny")
        end
    end
    M.publish = publish

    -- the worn mask's condition, for the wearer's breathing and gauge and for what others hear (masks.worn)
    function M.publishMask(player)
        if isElement(player) then
            local item = state.mask[player]
            local worn = item and ctx.masks.worn(item.uname, item.data) or false
            setElementData(player, "items.maskState", worn, "broadcast", "deny")
        end
    end

    -- the worn goggles: "items.vision" is the vision they show while switched on ("nightvision" / "thermalvision",
    -- false while off or without any; every client flips them down over the wearer's eyes by it) and
    -- "items.eyesBattery" the whole % of battery left (false before the first wear)
    function M.publishEyes(player)
        if isElement(player) then
            local item = state.eyes[player]
            local g = item and ctx.goggles.spec(item.uname)
            local on = g and state.eyesOn[player] == true
            local has = g and type(item.data) == "table" and tonumber(item.data.battery) ~= nil
            local left = has and ctx.goggles.percent(ctx.goggles.battery(item.data)) or false
            setElementData(player, "items.vision", on and g.mode or false, "broadcast", "deny")
            setElementData(player, "items.eyesBattery", left, "broadcast", "deny")
        end
    end

    -- "items.torch": whether the Flashlight in the hand is switched on (server/flashlight.lua); every client raises
    -- the holder's arm and draws the beam by it
    function M.publishTorch(player)
        if isElement(player) then
            setElementData(player, "items.torch", state.torchOn[player] == true, "broadcast", "deny")
        end
    end

    -- the worn vest's points, for the wearer's HUD bar (false: no vest)
    function M.publishArmour(player)
        if isElement(player) then
            local item = state.armour[player]
            local ap = item and type(item.data) == "table" and tonumber(item.data.ap) or false
            setElementData(player, "items.armourPoints", ap and math.max(0, ap) or false, "broadcast", "deny")
        end
    end

    local function publishAmmo(player, item)
        if isElement(player) then
            local loaded = item and item.data and item.data.ammoItem or false
            -- Upstream stores item_GasCan as the ammo type once petrol is poured in (weapon/interact.pwn).
            -- Fuel left is what arms the GTA weapon; none of it means the item model is held instead.
            if item and ammo and ammo.isLiquidWeapon(itemType(item.uname)) then
                loaded = ammo.fuelUnits(item.data) > 0 and "GasCan" or false
            end
            -- a spray can with charge left; used up, the item model is held instead
            if item and ammo and ammo.isSprayWeapon(itemType(item.uname)) then
                loaded = ammo.sprayUnits(itemType(item.uname), item.data) > 0 and "Spray" or false
            end
            setElementData(player, "items.ammo", loaded, "broadcast", "deny")
        end
    end
    M.publishAmmo = publishAmmo

    -- item = { id, uname, hp, data } or nil: the bag worn on the back
    function M.setWorn(player, item)
        state.worn[player] = item
        publish(player, "items.bag", item)
    end

    function M.setGear(player, slot, item)
        if slot == "bag" then
            return M.setWorn(player, item)
        end
        if slot == "parachute" then
            state.parachute[player] = item
            publish(player, "items.parachute", item)
            return parachuteSrv and parachuteSrv.apply(player, item)
        end
        if state[slot] then
            if slot == "armour" and item and ctx.armour.ensure(item, math.random) then
                M.queueData(item)
            end
            -- a mask found lying about gets its condition the first time it is put on
            if slot == "mask" and item and ctx.masks.ensure(item, math.random) then
                M.queueData(item)
            end
            -- goggles found lying about get their battery the first time they are put on
            if slot == "eyes" and item and ctx.goggles.ensure(item, math.random) then
                M.queueData(item)
            end
            state[slot][player] = item
            publish(player, "items." .. slot, item)
            if slot == "eyes" then
                state.eyesOn[player] = nil -- goggles go on and come off switched off
                M.publishEyes(player)
            elseif slot == "mask" then
                M.publishMask(player)
            elseif slot == "armour" then
                M.publishArmour(player)
            end
        end
    end

    function M.clearGear(player)
        local gearSlots = { "hat", "mask", "eyes", "armour", "holster" }
        for _, slot in ipairs(gearSlots) do
            if state[slot] then
                state[slot][player] = nil
                publish(player, "items." .. slot, nil)
            end
        end
        state.eyesOn[player] = nil
        M.publishEyes(player)
        M.publishMask(player)
        M.publishArmour(player)
        M.setGear(player, "parachute", nil)
    end

    -- Ammo changes on every shot: the latest data of each held item waits here and reaches the DB in one
    -- item_data_flush call (main.lua's timer), or at once when the item leaves the hand, so whoever next loads
    -- it reads the rounds that are left.
    local pendingData = {} -- item id -> encoded data

    -- a weapon's or ammo's data in its fixed form, anything else (a Petrol Can's amount) as MTA JSON
    local function encodeData(data)
        local encoded = ammo and ammo.encodeData(data)
        if encoded or type(data) ~= "table" or next(data) == nil then
            return encoded
        end
        return toJSON(data, true)
    end

    function M.queueData(item)
        pendingData[item.id] = encodeData(item.data)
    end

    -- itemId nil = every pending item; wait = block until written (resource stop)
    function M.flushData(itemId, wait)
        local rows = {}
        for id, data in pairs(pendingData) do
            if not itemId or id == itemId then
                rows[#rows + 1] = { id = id, data = data }
                pendingData[id] = nil
            end
        end
        if #rows == 0 then
            return
        end
        if wait then
            return dbPoll(dbQuery(db.conn, "CALL item_data_flush(?)", toJSON(rows)), -1)
        end
        db.call("item_data_flush", { toJSON(rows) }, function(res, sent)
            if res and res.ok then
                return
            end
            outputDebugString("[items] item_data_flush failed: " .. tostring(res and res.code or "db"), 1)
            log.event("weapon.ammoFlushFailed", { count = #sent, code = res and res.code or "DB_ERROR" }, "warn")
            -- the batch waits for the next flush unless newer data for the item arrived meanwhile
            for _, r in ipairs(sent) do
                if pendingData[r.id] == nil then
                    pendingData[r.id] = r.data
                end
            end
        end, rows)
    end

    -- a procedure about to write the item's data itself supersedes what is waiting
    local function dropPendingData(itemId)
        pendingData[itemId] = nil
    end
    M.dropPending, M.encodeData = dropPendingData, encodeData -- server/staff.lua: a staff edit, move or destroy

    -- ...and when it fails the item's data in hand is still the latest, so it waits again
    local function requeueHeld(player, itemId)
        local cur = state.held[player]
        if cur and cur.id == itemId then
            M.queueData(cur)
        end
    end

    -- Bending animation for pickup and drop (#121). In MTA setPedAnimation runs as a primary task and blocks WASD
    -- (issue #3915), so only timed animations are played here; the carry pose held while walking is a bone pose each
    -- client applies (client/attach.lua, shared/logic/carry.lua). Two-handed types (useCarryAnim) lift and put down
    -- with upstream's CARRY animations (SIF item.inc PlayerPickUpItem / PlayerDropItem).
    local CARRY_LIFT_MS = 400
    local function anim(player, ...)
        if setPedAnimation and isElement(player) then
            setPedAnimation(player, ...)
        end
    end
    local function isCarried(uname)
        local t = itemType(uname)
        return t ~= nil and t.useCarryAnim == true
    end
    -- itemZ: where the item lay; one at waist height (a table) is lifted with liftup105, one on the floor with liftup
    function M.pickupAnim(player, uname, itemZ)
        if not isCarried(uname) then
            return anim(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
        end
        local _, _, pz = getElementPosition(player)
        local name = (itemZ == nil or pz - itemZ < 0.3) and "liftup105" or "liftup"
        anim(player, "CARRY", name, CARRY_LIFT_MS, false, false, true, false)
    end
    function M.dropAnim(player, uname)
        if isCarried(uname) then
            return anim(player, "CARRY", "putdwn", CARRY_LIFT_MS, false, false, true, false)
        end
        anim(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
    end

    function M.clearHeld(player)
        publish(player, "items.held", nil)
        publishAmmo(player, nil)
        local item = state.held[player]
        if item then
            if item.data then
                M.queueData(item)
            end
            M.flushData(item.id)
        end
        if item and isElement(player) then
            local w = baseWeapon(itemType(item.uname))
            if w then
                takeWeapon(player, w)
            end
        end
        state.held[player] = nil
        if state.torchOn[player] then
            state.torchOn[player] = nil -- a Flashlight leaves the hand switched off
            M.publishTorch(player)
        end
    end

    -- GTA's weapon for a held weapon item of type t: its loaded rounds, or none when empty. Staff on duty hold no
    -- GTA weapon at all (the item stays in hand, unseen); M.dutyChanged arms them again when duty ends.
    -- reloaded: a new magazine went in. GTA only ever holds the magazine, so the round that empties it runs GTA's
    -- weapon dry (the auto reload), and giving that same weapon back only tops up its ammo (GTA re-adds the model in
    -- the hand only for a new weapon or a slot change): the gun stayed out of the hand until put away and drawn again.
    -- It is taken first and given anew, the way drawing it does (upstream resets the weapons before giving it back).
    local function armHeld(player, t, data, reloaded)
        local w = baseWeapon(t)
        if not w then
            return
        end
        if getElementData(player, "staff.duty") == true then
            return takeWeapon(player, w)
        end
        local rounds = ammoFor(t, data)
        if rounds > 0 then
            if reloaded then
                takeWeapon(player, w)
            end
            giveWeapon(player, w, rounds, true)
            if setWeaponAmmo then
                setWeaponAmmo(player, w, rounds, rounds)
            end
        else
            takeWeapon(player, w)
            toast(player, "items.toast.weaponNoAmmo")
        end
    end

    -- staff.duty went on or off: drop or give back the GTA weapon of what is in hand (server/main.lua)
    function M.dutyChanged(player)
        local item = state.held[player]
        if not item or not isElement(player) then
            return
        end
        local t = itemType(item.uname)
        local w = baseWeapon(t)
        if not w then
            return
        end
        if getElementData(player, "staff.duty") == true then
            takeWeapon(player, w)
        elseif ammoFor(t, item.data) > 0 then
            armHeld(player, t, item.data)
        end
    end

    -- item = { id, uname, hp, data } or nil; client receives { id, uname, hp, data }
    function M.setHeld(player, item)
        M.clearHeld(player)
        if not isElement(player) then
            return
        end
        if item then
            local t = itemType(item.uname)
            if ammo and ammo.isCalibreWeapon(t) then
                local defA = defAmmoFor(t)
                local ws = ammo.weaponState(t, item.data, defA)
                if ws.mag == 0 and ws.reserve > 0 then
                    local _, reloaded = ammo.reload(t, ws, defA)
                    ws = reloaded
                end
                item.data = ws
            end
            item.cid = charId(player) -- server-only: the quit drop runs after character has forgotten the player
            state.held[player] = item
            -- Ammo first: the client decides the held model from items.ammo when items.held arrives.
            publishAmmo(player, item)
            publish(player, "items.held", item)
            armHeld(player, t, item.data)
        end
        M.sendHeld(player, item and { id = item.id, uname = item.uname, hp = item.hp, data = item.data } or false)
    end

    -- reloaded: nextData is a reload's new magazine (armHeld gives the GTA weapon anew)
    local function syncHeldData(player, item, nextData, reloaded)
        item.data = nextData
        publishAmmo(player, item)
        M.queueData(item)
        if isElement(player) then
            armHeld(player, itemType(item.uname), nextData, reloaded)
        end
        M.sendHeld(player, { id = item.id, uname = item.uname, hp = item.hp, data = item.data })
    end

    M.syncHeldData = syncHeldData

    -- Restores the held item and the worn bag from the DB (spawn and resource restart).
    function M.rebuildCarried(player)
        local cid = charId(player)
        if not cid then
            return
        end
        db.query(
            "SELECT id, type_uname AS uname, hitpoints AS hp, data, holder_kind AS kind FROM items "
                .. "WHERE holder_char_id = ? AND holder_kind IS NOT NULL",
            { cid },
            function(rows, c)
                if not isElement(c.player) or rows == false then
                    return
                end
                local held, bag
                local gear = { hat = nil, mask = nil, eyes = nil, armour = nil, holster = nil, parachute = nil }
                local isGear = { hat = true, mask = true, eyes = true, armour = true, holster = true, parachute = true }
                for _, row in ipairs(rows) do
                    row.data = decodeData(row.data)
                    if row.kind == "bag" then
                        bag = row
                    elseif row.kind == "held" then
                        held = row
                    elseif isGear[row.kind] then
                        gear[row.kind] = row
                    end
                end
                M.setHeld(c.player, held)
                M.setWorn(c.player, bag)
                for slot, item in pairs(gear) do
                    M.setGear(c.player, slot, item)
                end
            end,
            { player = player }
        )
    end

    -- The hand in memory and the row in the database disagree (a callback that never ran, a restart mid-move): the
    -- database is right. A refusal that only makes sense the other way round (HANDS_FULL with nothing in the hand,
    -- NOT_HELD with an item in it) reloads the hand and the gear from the rows, at most once a second per player.
    local lastResync = {}
    function M.resyncIf(player, code)
        if not isElement(player) or not charId(player) then
            return false
        end
        local held = state.held[player] ~= nil
        if not ((code == "HANDS_FULL" and not held) or (code == "NOT_HELD" and held)) then
            return false
        end
        local now = getTickCount()
        if lastResync[player] and now - lastResync[player] < 1000 then
            return false
        end
        lastResync[player] = now
        log.event("item.handResynced", { player = player, code = code, held = held }, "warn")
        M.rebuildCarried(player)
        return true
    end

    addEventHandler("onPlayerQuit", root, function()
        lastResync[source] = nil
    end)

    addEventHandler("onPlayerWeaponFire", root, function()
        if not ammo then
            return
        end
        local item = state.held[source]
        if not item then
            return
        end
        local t = itemType(item.uname)
        if ammo.isLiquidWeapon(t) then
            local left = ammo.fuelUnits(item.data) - 1
            if left > 0 then -- the running count only waits for the next flush; the last unit takes the weapon away
                item.data = { mag = left, reserve = 0 }
                M.queueData(item)
                return
            end
            return syncHeldData(source, item, { mag = 0, reserve = 0 })
        end
        if not ammo.isCalibreWeapon(t) then
            return
        end
        local ok, nextData, autoReloaded = ammo.fire(t, item.data, defAmmoFor(t))
        if not ok then
            return
        end
        if autoReloaded and setPedAnimation then
            setPedAnimation(source, "COLT45", "colt45_reload", -1, false, false, false, false)
        end
        syncHeldData(source, item, nextData, autoReloaded)
    end)

    -- Spray Paint and the Extinguisher send no shots (onPlayerWeaponFire is for bullets), so the charge GTA has
    -- left in the can is read once a second into data.mag. GTA takes the weapon away at 0 and then stops syncing
    -- its count, so a can no longer in the hand with under SPRAY_DREGS left counts as used up: the item model is
    -- held from then on and picking it up again never refills it.
    local SPRAY_SLOT, SPRAY_DREGS = 9, 15
    setTimer(function()
        if not ammo then
            return
        end
        for player, item in pairs(state.held) do
            local t = isElement(player) and itemType(item.uname)
            if t and ammo.isSprayWeapon(t) and not isPedDead(player) then
                local had = ammo.sprayUnits(t, item.data)
                if had > 0 then
                    local inSlot = getPedWeapon(player, SPRAY_SLOT) == baseWeapon(t)
                    local left = inSlot and math.min(had, getPedTotalAmmo(player, SPRAY_SLOT) or had) or 0
                    local inHand = inSlot and getPedWeaponSlot(player) == SPRAY_SLOT
                    if not inHand and not getPedOccupiedVehicle(player) and (not inSlot or left < SPRAY_DREGS) then
                        left = 0
                    elseif not inHand then
                        left = had
                    end
                    if left <= 0 then
                        syncHeldData(player, item, { mag = 0 })
                    elseif left < had then
                        item.data = { mag = left }
                        M.queueData(item)
                    end
                end
            end
        end
    end, 1000, 0)

    -- A liquid weapon's petrol burnt by work rather than the trigger (a Chainsaw felling a tree, world/server/
    -- trees.lua), the way a shot burns it above. Returns the units left, or false when no liquid weapon is in hand.
    function M.burnFuel(player, units)
        local item = state.held[player]
        if not (item and ammo and ammo.isLiquidWeapon(itemType(item.uname))) then
            return false
        end
        local left = math.max(0, ammo.fuelUnits(item.data) - math.max(0, math.floor(tonumber(units) or 0)))
        if left > 0 then
            item.data = { mag = left, reserve = 0 }
            M.queueData(item)
            return left
        end
        syncHeldData(player, item, { mag = 0, reserve = 0 })
        return 0
    end

    -- petrol from a fuel pump into the held liquid weapon (vehicles/server/main.lua): up to `litres`, as much as fits;
    -- the litres taken (0 when full), false without one in hand or for another fuel
    function M.fillFuel(player, liquid, litres)
        local item = state.held[player]
        local t = item and itemType(item.uname)
        if not (ammo and ammo.isLiquidWeapon(t)) or t.categoryData.liquid ~= liquid then
            return false
        end
        local units = ammo.fuelUnits(item.data)
        local per = ammo.FUEL_UNITS_PER_LITRE
        local add = math.min(ammo.fuelCapacity(t) - units, math.floor(math.max(0, tonumber(litres) or 0) * per))
        if add <= 0 then
            return 0
        end
        syncHeldData(player, item, { mag = units + add, reserve = 0 })
        return add / per
    end

    net.handler("itemReloadRequested", function(player)
        if not ammo or (isIncapacitated and isIncapacitated(player)) then
            return
        end
        local item = state.held[player]
        if not item then
            return
        end
        local now = getTickCount()
        if lastReload[player] and now - lastReload[player] < RELOAD_COOLDOWN_MS then
            return
        end
        local t = itemType(item.uname)
        if not ammo.isCalibreWeapon(t) then
            return
        end
        local ok, nextData = ammo.reload(t, item.data, defAmmoFor(t))
        if not ok then
            return
        end
        lastReload[player] = now
        if setPedAnimation then
            setPedAnimation(player, "COLT45", "colt45_reload", -1, false, false, false, false)
        end
        syncHeldData(player, item, nextData, true)
    end, { rate = 3 })

    net.handler("itemUnloadRequested", function(player)
        if not ammo or (isIncapacitated and isIncapacitated(player)) then
            return
        end
        local cid, item = charId(player), state.held[player]
        if not cid or not item then
            return
        end
        local t = itemType(item.uname)
        if not ammo.isCalibreWeapon(t) then
            return
        end
        local ok, unloadedState, spawned = ammo.unload(t, item.data, defAmmoFor(t))
        if not ok then
            return toast(player, unloadedState)
        end
        local function unload(_, _, dx, dy, z, rz)
            if state.held[player] ~= item then
                return
            end
            local valid, latest, tin = ammo.unload(t, item.data, defAmmoFor(t))
            if not valid or tin.uname ~= spawned.uname then
                return
            end
            unloadedState, spawned = latest, tin
            local params = {
                cid,
                item.id,
                ammo.encodeData(unloadedState),
                spawned.uname,
                ammo.encodeData(spawned.data),
                dx,
                dy,
                z,
                rz,
                getElementInterior(player),
                getElementDimension(player),
            }
            dropPendingData(item.id)
            db.call("weapon_unload", params, function(res, c)
                logProc("weapon.unloaded", c.player, res, {
                    item_id = c.itemId,
                    uname = c.uname,
                    rounds = c.rounds,
                    ammo_uname = c.ammoUname,
                    ammo_item_id = res and res.ok and res.payload and res.payload.ammo_item_id or nil,
                    character_id = cid,
                })
                if not isElement(c.player) then
                    return
                end
                if not res or not res.ok then
                    requeueHeld(c.player, c.itemId)
                    return toast(c.player, res and res.code or "DB_ERROR")
                end
                local cur = state.held[c.player]
                if cur and cur.id == c.itemId then
                    syncHeldData(c.player, cur, c.unloadedState)
                end
                if setPedAnimation then
                    setPedAnimation(c.player, "COLT45", "colt45_reload", -1, false, false, false, false)
                end
                world.syncPlayer(c.player)
                if res.payload and res.payload.ammo_item_id then
                    triggerEvent("itemCreated", resourceRoot, res.payload.ammo_item_id)
                end
            end, {
                player = player,
                itemId = item.id,
                uname = item.uname,
                rounds = spawned.data.rounds,
                ammoUname = spawned.uname,
                unloadedState = unloadedState,
            })
        end
        local requested, err = M.requestPlacement(player, spawned.uname, { ahead = 0.5, level = true }, unload)
        if not requested then
            toast(player, err)
        end
    end, { rate = 3 })

    -- a liquid weapon in hand and a Petrol Can on the ground: a litre a press into the weapon (weapon/interact.pwn)
    local function refuelWeaponFromCan(player, held, heldType, row)
        local rowType = itemType(row.uname)
        local amount, liquid = liquids.decode(rowType, decodeData(row.data))
        local ok, code, nextData, canLeft, litres = ammo.refuel(heldType, held.data, amount, liquid)
        if not ok then
            log.event(
                "item.weaponRefuelled",
                { player = player, item_id = held.id, can_id = row.id, ok = false, code = code }
            )
            return toast(player, code)
        end
        local canData = toJSON({ amount = canLeft, liquid = liquid }, true)
        local sql = "UPDATE items SET data = ? WHERE id = ? AND x IS NOT NULL AND IFNULL(data, '') = ?"
        local was = (row.data and row.data ~= false) and row.data or ""
        db.exec(sql, { canData, row.id, was }, function(done, _, affected)
            if not done or tonumber(affected) ~= 1 or not isElement(player) then
                return
            end
            world.resendEverywhere(row.id)
            local cur = state.held[player]
            if cur and cur.id == held.id then
                syncHeldData(player, cur, nextData)
            end
            local fuel = nextData.mag / ammo.FUEL_UNITS_PER_LITRE
            local cap = ammo.fuelCapacity(heldType) / ammo.FUEL_UNITS_PER_LITRE
            toast(player, lang.formatFor(player, "items.gear.weaponRefuelled", fuel, cap))
            log.event("item.weaponRefuelled", {
                player = player,
                item_id = held.id,
                can_id = row.id,
                ok = true,
                litres = litres,
                fuel = fuel,
            })
            if setPedAnimation then
                setPedAnimation(player, "BOMBER", "BOM_Plant_In", -1, false, false, false, false)
            end
        end)
    end

    -- anticheat's hacker traps veto the pickup of the item they planted (cancels itemPickupAttempted)
    local function pickupVetoed(player, itemId)
        triggerEvent("itemPickupAttempted", player, itemId)
        return wasEventCancelled()
    end

    local function tryTransferFromWorld(player, cid, held, heldType, row)
        if pickupVetoed(player, row.id) then
            return
        end
        local worldType = itemType(row.uname)
        if not ammo or (not ammo.isCalibreWeapon(worldType) and not ammo.isAmmoItem(worldType)) then
            return toast(player, "HANDS_FULL")
        end
        local worldData = decodeData(row.data)
        local defA = defAmmoFor(heldType) or defAmmoFor(worldType)
        local ok, code, nextHeld, nextWorld, moved, delWorld, delHeld =
            ammo.interactTransfer(heldType, held.data, worldType, worldData, defA)
        if not ok then
            return toast(player, code)
        end
        if moved <= 0 then
            return toast(player, "HANDS_FULL")
        end
        local params = {
            cid,
            held.id,
            row.id,
            ammo.encodeData(nextHeld),
            ammo.encodeData(nextWorld),
            delWorld and 1 or 0,
            delHeld and 1 or 0,
        }
        dropPendingData(held.id)
        db.call("item_transfer_world", params, function(res, c)
            logProc("item.transferred", c.player, res, {
                item_id = c.held.id,
                uname = c.held.uname,
                world_item_id = c.worldId,
                world_uname = c.worldUname,
                moved = c.moved,
                held_deleted = c.delHeld,
                world_deleted = c.delWorld,
                character_id = cid,
            })
            if res and res.ok then
                world.forgetEverywhere(c.worldId)
                if c.delWorld then
                    triggerEvent("itemDestroyed", resourceRoot, c.worldId)
                end
            end
            if not isElement(c.player) then
                return
            end
            if not res or not res.ok then
                requeueHeld(c.player, c.held.id)
                return toast(c.player, res and res.code or "DB_ERROR")
            end
            if c.delHeld then
                M.setHeld(c.player, nil)
                triggerEvent("itemDestroyed", resourceRoot, c.held.id)
            else
                M.setHeld(c.player, { id = c.held.id, uname = c.held.uname, hp = c.held.hp, data = c.nextHeld })
            end
            if not c.delWorld then
                world.syncPlayer(c.player)
            end
            if setPedAnimation then
                setPedAnimation(c.player, "COLT45", "colt45_reload", -1, false, false, false, false)
            end
            toast(c.player, string.format("AMTRANS:%d", c.moved))
        end, {
            player = player,
            held = held,
            worldId = row.id,
            worldUname = row.uname,
            nextHeld = nextHeld,
            delWorld = delWorld,
            delHeld = delHeld,
            moved = moved,
        })
    end

    local function findNearbyPlayer(player, maxDist)
        if not getElementsByType or not getDistanceBetweenPoints3D then
            return nil
        end
        local px, py, pz = getElementPosition(player)
        local int, dim = getElementInterior(player), getElementDimension(player)
        local best, bestDist = nil, maxDist
        for _, p in ipairs(getElementsByType("player")) do
            if
                p ~= player
                and charId(p)
                and not isPedDead(p)
                and not getElementData(p, "replay.shield") -- watching a replay (/replay show): out of reach
                and getElementInterior(p) == int
                and getElementDimension(p) == dim
            then
                local tx, ty, tz = getElementPosition(p)
                local d = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
                if d <= bestDist then
                    best, bestDist = p, d
                end
            end
        end
        return best
    end

    local function tryPlayerInteraction(player, cid, held)
        local target = findNearbyPlayer(player, 2.0)
        if not target then
            return false
        end
        if cuffsSrv and cuffsSrv.tryStart(player, held, target) then
            return true
        end
        if not held and isKnockedOut and isKnockedOut(target) and state.held[target] then
            local tItem = state.held[target]
            local tCid = charId(target)
            if tCid then
                db.call("item_disarm", { cid, tCid, tItem.id }, function(res, c)
                    logProc("item.disarmed", c.player, res, {
                        item_id = c.item.id,
                        uname = c.item.uname,
                        target = c.target,
                        target_character_id = tCid,
                        character_id = cid,
                    })
                    if not isElement(c.player) or not res or not res.ok then
                        return
                    end
                    if isElement(c.target) and state.held[c.target] and state.held[c.target].id == c.item.id then
                        M.setHeld(c.target, nil)
                    end
                    M.setHeld(c.player, c.item)
                    triggerEvent("itemMoved", c.player, c.item.id, "held", "held")
                    toast(c.player, "DISARMED")
                end, { player = player, target = target, item = tItem })
                return true
            end
        end
        return false
    end

    local BARBECUE = { "Barbecue" }
    -- the Petrol Can also fuels the three machines (server/machines.lua, #145)
    local TARGETS = {
        GasCan = { "Barbecue", "ScrapMachine", "RefineMachine", "WaterMachine", "Generator" },
        FireLighter = BARBECUE,
    }

    -- the barbecue list plus whatever the small items reach for (the Petrol Can also fills an Empty Molotov)
    local function withSmallTargets(uname, base)
        local extra = small and small.targets(uname)
        if not extra then
            return base
        end
        local list = {}
        for _, u in ipairs(base or {}) do
            list[#list + 1] = u
        end
        for _, u in ipairs(extra) do
            list[#list + 1] = u
        end
        return list
    end

    local defenceTargets = nil
    local function getDefenceTargets()
        if defenceTargets and #defenceTargets > 0 then
            return defenceTargets
        end
        local list = {}
        local all = exports.data and exports.data:itemTypes()
        if all and #all > 0 then
            for _, u in ipairs(all) do
                local t = itemType(u)
                -- a defence, or a crate of a kind that may come locked (world/shared/logic/boxes.lua LOCKED):
                -- the Crowbar forces its hasp
                local fill = t and t.category == "safebox" and t.categoryData and t.categoryData.fill
                if t and (t.defence or fill == "crate" or fill == "weapons") then
                    list[#list + 1] = u
                end
            end
            defenceTargets = list
        end
        return list
    end

    -- the defences plus every box: a Motor, a Keypad or a Crowbar in hand still opens a box to be put away in it
    local fittingTargets = nil
    local function getFittingTargets()
        if fittingTargets and #fittingTargets > 0 then
            return fittingTargets
        end
        local list = {}
        for _, u in ipairs(getDefenceTargets()) do
            list[#list + 1] = u
        end
        local all = #list > 0 and exports.data:itemTypes() or {}
        for _, u in ipairs(all) do
            local t = itemType(u)
            if t and t.category == "safebox" and not t.defence then
                list[#list + 1] = u
            end
        end
        if #list > 0 then
            fittingTargets = list
        end
        return list
    end

    -- Crowbar, Motor, Keypad and AdvancedKeypad reach defences (building resource) and boxes
    local function targetsFor(uname)
        if ammo and ammo.isLiquidWeapon(itemType(uname)) then
            return { "GasCan" } -- F with a liquid weapon in hand reaches a Petrol Can lying near
        end
        if uname == "Motor" or uname == "Keypad" or uname == "AdvancedKeypad" or uname == "Crowbar" then
            return getFittingTargets()
        end
        return withSmallTargets(uname, TARGETS[uname])
    end

    local function buildingRunning()
        local res = getResourceFromName and getResourceFromName("building")
        return res and getResourceState(res) == "running"
    end

    -- the item data's built-defence state ({ active = true, pose, rx, ry }, building/shared/logic/defences.lua)
    local function builtDefence(data)
        local d = type(data) == "table" and (data.defence or (type(data[1]) == "table" and data[1].defence))
        return type(d) == "table" and d.active == true
    end

    -- Hammer, Screwdriver, Wrench, ...: the tools of the ground recipes (crafting/shared/logic/craft.lua)
    local function isConstructionTool(uname)
        local res = uname and getResourceFromName and getResourceFromName("crafting")
        if not res or getResourceState(res) ~= "running" then
            return false
        end
        return exports.crafting:isConstructionTool(uname) == true
    end

    -- furnitureId (groundCraft): no recipe matching puts the tool on that furniture instead (#148); false when the
    -- crafting resource is not running
    -- targetId (deconstruct): the item the HUD outlined, sent with the press
    local function runCrafting(action, player, furnitureId, targetId)
        local res = getResourceFromName and getResourceFromName("crafting")
        if not res or getResourceState(res) ~= "running" then
            return false
        end
        if action == "deconstruct" then
            exports.crafting:deconstruct(player, targetId)
        elseif action == "groundCraft" then
            exports.crafting:groundCraft(player, furnitureId)
        elseif action == "workbenchCraft" then
            exports.crafting:workbenchCraft(player)
        end
        return true
    end

    -- the Workbench each player used a tool on, until crafting answers (built, or workbenchRecipeMissed)
    local workbenchAsked = {}
    addEventHandler("workbenchRecipeMissed", root, function()
        local row = workbenchAsked[source]
        workbenchAsked[source] = nil
        if row and containers and isElement(source) then
            containers.openWorldContainer(source, row)
        end
    end)
    addEventHandler("onPlayerQuit", root, function()
        workbenchAsked[source] = nil
    end)

    -- row = { id, uname, hp, data (JSON text) } of a world item: into the empty hand
    function M.pickup(player, cid, row)
        if pickupVetoed(player, row.id) then
            return
        end
        if vendingSrv and vendingSrv.is(row.uname) then
            return -- a snack machine stays where it stands
        end
        -- a Workbench on a static spawn (world data/features.lua) stays where it stands; one a player built is lifted
        if row.uname == "Workbench" and exports.world:isFixtureSpot(row.uname, row.x, row.y) then
            return
        end
        db.call("item_pickup", { row.id, cid }, function(res, c)
            logProc(
                "item.pickedUp",
                c.player,
                res,
                atPlayer(c.player, { item_id = c.row.id, uname = c.row.uname, character_id = cid })
            )
            if res and res.ok then
                world.forgetEverywhere(c.row.id)
            end
            if not isElement(c.player) then
                return
            end
            if not res or not res.ok then
                return toast(c.player, res and res.code or "DB_ERROR")
            end
            M.setHeld(c.player, { id = c.row.id, uname = c.row.uname, hp = c.row.hp, data = decodeData(c.row.data) })
            M.pickupAnim(c.player, c.row.uname, c.row.z)
            triggerEvent("itemMoved", c.player, c.row.id, "world", "held")
        end, { player = player, row = row })
    end

    local PANEL_QUERY_RADIUS = 6.0
    -- the tools that work a built defence's panel wherever on it they are put (a Crowbar takes it down, a Motor or a
    -- Keypad is fitted): the client names the defence and building measures to the panel, not to its origin
    local PANEL_TOOLS = { Crowbar = true, Motor = true, Keypad = true, AdvancedKeypad = true }
    net.handler("itemPickupRequested", function(player, selection, targetId)
        local cid = charId(player)
        if not cid then
            return
        end
        -- staff on duty touch nothing in the world but a built defence's door or keypad (building interactDefence)
        local dutyOnly = false
        if isBadInteract(player) then
            if not isStaffOnDuty(player) or isBadInteract(player, true) then
                return
            end
            dutyOnly = true
        end
        if state.lastHolster and state.lastHolster[player] and (getTickCount() - state.lastHolster[player] < 1000) then
            return
        end
        local held = state.held[player]
        if targetId ~= nil then
            targetId = tonumber(targetId)
            if not targetId or targetId <= 0 or targetId % 1 ~= 0 or targetId > 2147483647 then
                return
            end
        end
        if not targetId and not dutyOnly and tryPlayerInteraction(player, cid, held) then
            return
        end
        if type(selection) ~= "table" or type(selection.candidates) ~= "table" then
            return
        end
        local ids = world.cleanIds(selection.candidates)
        local r = tonumber(state.settings["items.pickup_radius"]) or 2.0
        -- the engine-bay key (E) at a built defence's door: whatever is in hand, it only works that door
        local door = selection.door == true
        local unames = not door and held and targetsFor(held.uname) or nil
        local function interact(row, c)
            if
                not isElement(c.player)
                or charId(c.player) ~= c.charId
                or state.held[c.player] ~= c.held
                or isBadInteract(c.player, c.dutyOnly)
            then
                return
            end
            local rowType = row and itemType(row.uname)
            local recessed = c.held
                and PANEL_TOOLS[c.held.uname]
                and rowType
                and rowType.defence
                and builtDefence(decodeData(row.data))
            -- a built defence under a panel tool is found by PANEL_QUERY_RADIUS and building measures to the panel;
            -- anything else found that far off was not found at all (the Crowbar then tries what it takes apart)
            if row and not recessed and c.queryRadius > c.radius then
                local px, py, pz = getElementPosition(c.player)
                -- (a crate at the player's feet lies about a metre under the point the player is measured from: it
                -- counts as found when the ordinary reach test finds it, or a Crowbar never met a locked crate)
                if
                    getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) > c.radius
                    and not world.inPickupReach(c.player, row, c.radius, rowType, false)
                then
                    row, rowType = nil, nil
                end
            end
            local reach = recessed and c.queryRadius or c.radius
            if row and not world.inPickupReach(c.player, row, reach, rowType, recessed) then
                return toast(c.player, "ITEM_WALL_BLOCKED")
            end
            local isBuilt = row
                and rowType
                and rowType.defence
                and buildingRunning()
                and builtDefence(decodeData(row.data))
            if c.door then
                if isBuilt then
                    return exports.building:interactDefence(c.player, row, "door")
                end
                return
            end
            if c.dutyOnly then
                if isBuilt then
                    return exports.building:interactDefence(c.player, row, "use")
                end
                return
            end
            local curHeld = state.held[c.player]
            local curUname = curHeld and curHeld.uname
            if not row then
                if not curHeld and c.blocked then
                    return toast(c.player, "ITEM_WALL_BLOCKED")
                end
                if curUname == "Crowbar" then
                    runCrafting("deconstruct", c.player, nil, c.targetId)
                elseif curUname == "FireLighter" then
                    runCrafting("groundCraft", c.player)
                elseif curHeld and furnitureSrv then -- none of the item's own targets near: a table may take it
                    furnitureSrv.interactNear(c.player, c.charId, curHeld, c.radius, c.ids, true)
                end
                return
            end
            local rData = decodeData(row.data)

            -- Defences: a Hammer builds one through the interaction chooser (building defenceBuildRequested), never
            -- here; once built it is never picked up again, a Crowbar takes it down from behind and anything else
            -- works its door or keypad
            if curUname == "MobilePhone" and rowType and rowType.explosive and rowType.explosive.trigger == "RADIO" then
                local expRes = getResourceFromName("explosives")
                if expRes and getResourceState(expRes) == "running" then
                    return exports.explosives:linkPhoneBomb(c.player, curHeld, row)
                end
            end
            if rowType and rowType.explosive and rowType.explosive.trigger == "MOTION" then
                local expRes = getResourceFromName("explosives")
                if expRes and getResourceState(expRes) == "running" then
                    if exports.explosives:checkTripMine(c.player, row) then
                        return
                    end
                end
            end
            if rowType and rowType.defence and buildingRunning() then
                local built = builtDefence(rData)
                if built and curUname == "Crowbar" then
                    return exports.building:removeDefence(c.player, row.id)
                elseif built then
                    return exports.building:interactDefence(c.player, row, "use")
                end
            end

            -- a snack machine: its glass holds, or it opens to be emptied (server/vending.lua)
            if vendingSrv and vendingSrv.interact(c.player, c.charId, curHeld, row) then
                return
            end

            -- A Crowbar takes apart what crafting's removal recipes list. A box (#15) goes on below like it does
            -- for anything else in hand: it opens and the Crowbar can be put away in it, and a locked crate has its
            -- hasp forced (containers.lua boxLock). A box the Crowbar also takes apart (a Locker, a Workbench) that
            -- the HUD named to deconstruct (selection.deconstruct) is taken apart while empty and opens otherwise.
            if curUname == "Crowbar" then
                local boxType = itemType(row.uname)
                if not (boxType and boxType.category == "safebox") then
                    return runCrafting("deconstruct", c.player, nil, c.targetId)
                end
                if c.deconstruct and c.targetId == tonumber(row.id) and containers then
                    return db.one(
                        "SELECT k.sealed, (SELECT COUNT(*) FROM items i WHERE i.container_id = k.id) AS inside "
                            .. "FROM containers k WHERE k.owner_item_id = ? LIMIT 1",
                        { row.id },
                        function(box)
                            if not isElement(c.player) or state.held[c.player] ~= curHeld then
                                return
                            end
                            local locked = box and (tonumber(box.sealed) or 0) >= 10
                            if not locked and (not box or (tonumber(box.inside) or 0) == 0) then
                                return runCrafting("deconstruct", c.player, nil, c.targetId)
                            end
                            containers.openWorldContainer(c.player, row)
                        end
                    )
                end
            end

            -- Locator on a phone, a Stun Gun on a Tool Battery, a Petrol Can on an empty Molotov (smallitems.lua)
            if small and curHeld and small.interact(c.player, curHeld, row) then
                return
            end

            -- desks, tables and the gun case (server/furniture.lua); a construction tool builds from the parts around
            -- first and goes on the furniture only when nothing can be built
            local onFurniture = furnitureSrv and furnitureSrv.is(row.uname)
            if onFurniture and curHeld and isConstructionTool(curUname) then
                if runCrafting("groundCraft", c.player, row.id) then
                    return
                end
            end
            if furnitureSrv and furnitureSrv.interact(c.player, c.charId, curHeld, row, c.ids, c.radius) then
                return
            end

            -- campfires and barbecues (server/cooking.lua), and the food they are cooking
            if cooking and cooking.interact(c.player, c.charId, curHeld, row) then
                return
            end

            -- a machine (server/machines.lua): the tap opens its container or says how long the cook has left
            if machinesSrv and machinesSrv.interact(c.player, c.charId, curHeld, row) then
                return
            end

            -- a tool in hand on a Workbench builds what lies inside it (upstream workbench.pwn OnPlayerUseItemWithItem)
            -- (when no recipe takes what lies inside, workbenchRecipeMissed opens the container instead)
            if row.uname == "Workbench" and curHeld and isConstructionTool(curUname) then
                workbenchAsked[c.player] = row
                if runCrafting("workbenchCraft", c.player) then
                    return
                end
                workbenchAsked[c.player] = nil
            end

            -- Safebox world containers
            local t = itemType(row.uname)
            if t and t.category == "safebox" then
                return containers and containers.openWorldContainer(c.player, row)
            end

            -- a construction tool in hand next to the ingredients on the ground builds (crafting, #116)
            if curHeld and isConstructionTool(curUname) then
                return runCrafting("groundCraft", c.player)
            end

            local curType = curHeld and itemType(curHeld.uname) or nil
            if curHeld and row.uname == "GasCan" and ammo and ammo.isLiquidWeapon(curType) and liquids then
                return refuelWeaponFromCan(c.player, curHeld, curType, row)
            end
            if curHeld and (not ammo or (not ammo.isCalibreWeapon(curType) and not ammo.isAmmoItem(curType))) then
                if furnitureSrv then -- the nearest item may lie on a table: the table takes this one too
                    return furnitureSrv.interactNear(c.player, c.charId, curHeld, c.radius, c.ids)
                end
                return toast(c.player, "HANDS_FULL")
            end

            if curHeld then
                return tryTransferFromWorld(c.player, c.charId, curHeld, curType, row)
            end
            M.pickup(c.player, c.charId, row)
        end
        -- A panel tool's target (the Crowbar's outline, the defence a Motor or Keypad is fitted to) may be a built
        -- defence whose origin lies further off than its near end (a sheet 3.8 m wide): the row is looked up within
        -- PANEL_QUERY_RADIUS, and building (removeDefence, interactDefence) then measures to the panel itself.
        -- Anything else found there still has to lie within the pickup radius.
        local queryRadius = (targetId and held and PANEL_TOOLS[held.uname]) and PANEL_QUERY_RADIUS or r
        local request = {
            player = player,
            charId = cid,
            radius = r,
            queryRadius = queryRadius,
            targetId = targetId,
            deconstruct = selection.deconstruct == true, -- the HUD named the target to take apart (a Crowbar)
            blocked = selection.blocked == true,
            door = door,
            dutyOnly = dutyOnly,
            held = held,
            ids = ids,
        }
        if #ids == 0 then
            return interact(nil, request)
        end
        local x, y, z = getElementPosition(player)
        local int, dim = getElementInterior(player), getElementDimension(player)
        local sql = world.findNearestSql(x, y, queryRadius, int, dim, unames, { z = z, ids = ids, targetId = targetId })
        db.one(sql, {}, interact, request)
    end, { rate = 5 })

    -- a hold of the interact key on a bag or a box lying there (upstream "Hold F to pick up / Press F to open"): the
    -- item goes to the empty hand with whatever lies inside it
    net.handler("itemLongPickupRequested", function(player, worldItemId)
        worldItemId = tonumber(worldItemId)
        local cid = charId(player)
        if not cid or not worldItemId or isBadInteract(player) then
            return
        end
        if state.lastHolster and state.lastHolster[player] and (getTickCount() - state.lastHolster[player] < 1000) then
            return
        end
        if state.held[player] then
            return toast(player, "HANDS_FULL")
        end
        local radius = tonumber(state.settings["items.pickup_radius"]) or 2.0
        local sql = "SELECT i.id, i.type_uname AS uname, i.hitpoints AS hp, i.data, i.x, i.y, i.z, i.interior, "
            .. "i.dimension "
            .. "FROM items i WHERE i.id = ? AND i.container_id IS NULL AND i.holder_char_id IS NULL "
            .. "AND i.holder_kind IS NULL AND i.x IS NOT NULL"
        db.one(sql, { worldItemId }, function(row, c)
            if
                not isElement(c.player)
                or charId(c.player) ~= c.charId
                or isBadInteract(c.player)
                or state.held[c.player]
                or not row
            then
                return
            end
            local t = itemType(row.uname)
            -- bags, boxes and the Generator (a tap on it tells its fuel, server/machines.lua)
            if not t or (t.category ~= "bag" and t.category ~= "safebox" and row.uname ~= "Generator") then
                return
            end
            if not world.inPickupReach(c.player, row, c.radius, t) then
                return
            end
            M.pickup(c.player, c.charId, row)
        end, { player = player, charId = cid, radius = radius })
    end, { rate = 5 })

    -- An emptied drink dropped on the ground (liquids.isLitter: nothing left, a type nothing refills) despawns after
    -- items.empty_despawn_minutes like untouched loot (ev_despawn_items); 0 keeps it. Picking it up clears the timer
    -- (item_pickup), and carried or stored empties are left alone.
    local function markLitter(itemId, uname, data)
        if not liquids or not liquids.isLitter(itemType(uname), data) then
            return
        end
        local minutes = tonumber(state.settings["items.empty_despawn_minutes"]) or 15
        if minutes <= 0 then
            return
        end
        db.exec(
            "UPDATE items SET despawn_at = NOW() + INTERVAL ? SECOND WHERE id = ? AND x IS NOT NULL",
            { math.floor(minutes * 60), itemId }
        )
    end

    -- Where a dropped item comes to rest. In the main world the server's own world (lib geom.lua) gives the ground
    -- under the spot, and loot's rest data lays the item flush on it, tilted to the slope; when its footprint lands
    -- on items already lying there it lies on top of them or leans on them (exports.loot:restPose), whatever they
    -- are, and tips into the pose its own shape rests in (a door on its wing mirror and far edge, not level over the
    -- mirror), which can turn its heading a little. Built defences are walls, not a pile. The server's world has no
    -- built defences, so a ramp or floor built of them is the surface the client saw under its drop spot (surface =
    -- { z, nx, ny }), taken only when it lies above the server's ground and a built defence stands next to the spot.
    -- Outside the server collision map the streamed floor and measured mesh give the resting height.
    local geom = assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))()
    local LYING_REACH = 4.5 -- metres: the furthest two lying items' footprints reach towards each other
    local SURFACE_REACH = 5.0 -- metres: how near a built defence's origin must be for the client's surface to count
    local LYING_SQL = "SELECT i.type_uname, i.x, i.y, i.z, i.rz, i.ground_nx, i.ground_ny,"
        .. " (i.data IS NOT NULL AND i.data LIKE '%\"defence\"%') AS is_defence"
        .. " FROM world_items_pos p JOIN items i ON i.id = p.item_id"
        .. " WHERE ST_Contains(ST_GeomFromText(?), p.pos) AND IFNULL(i.interior, 0) = 0"
        .. " AND IFNULL(i.dimension, 0) = 0"
    local function restOnGround(player, uname, x, y, z, rz, cb, surface, ground, base, modelz)
        local function useMeasuredGround()
            local nz = math.sqrt(math.max(0.01, 1 - ground[2] ^ 2 - ground[3] ^ 2))
            return cb(ground[1] + base / nz - modelz, ground[2], ground[3])
        end
        local loot = getResourceFromName("loot")
        if
            getElementInterior(player) ~= 0
            or getElementDimension(player) ~= 0
            or not geom.ready()
            or not loot
            or getResourceState(loot) ~= "running"
        then
            return useMeasuredGround()
        end
        local gz, snx, sny = geom.below(x, y, z, 1.0, 2.5) -- nil while the server's world is not ready
        if not gz and not surface then
            return useMeasuredGround()
        end
        local r = LYING_REACH
        local box = string.format(
            "POLYGON((%g %g,%g %g,%g %g,%g %g,%g %g))",
            x - r,
            y - r,
            x + r,
            y - r,
            x + r,
            y + r,
            x - r,
            y + r,
            x - r,
            y - r
        )
        db.query(LYING_SQL, { box }, function(rows)
            local lying, nearDefence = {}, false
            for _, row in ipairs(rows or {}) do
                if tonumber(row.is_defence) == 1 then
                    local ox, oy = tonumber(row.x), tonumber(row.y)
                    if ox and oy and (ox - x) ^ 2 + (oy - y) ^ 2 <= SURFACE_REACH ^ 2 then
                        nearDefence = true
                    end
                else
                    lying[#lying + 1] = row
                end
            end
            if surface and nearDefence and (not gz or surface[1] > gz + 0.05) then
                gz, snx, sny = surface[1], surface[2], surface[3]
            end
            if not gz then
                return useMeasuredGround()
            end
            local lz, nx, ny, lrz, box = exports.loot:restPose(uname, x, y, gz, snx, sny, rz, lying, true)
            if not lz then
                return useMeasuredGround()
            end
            cb(lz, nx or nil, ny or nil, tonumber(lrz), box or nil)
        end)
    end

    -- The item and its placement intent stay together until the exact resting pose is confirmed.
    local pendingDrops = {}
    local nextDrop = 0

    local function search(player, p)
        triggerClientEvent(
            player,
            "itemDropSpotRequested",
            player,
            false,
            p.id,
            p.shape,
            p.opts.ahead or 1,
            p.opts.turn or 0,
            p.opts.below or false,
            p.avoid
        )
    end

    -- A long item's near spot is taken: search the same line again, far enough out to clear the player's back.
    local function reachFurther(player, p)
        local copy = {}
        for k, v in pairs(p.opts) do
            copy[k] = v
        end
        copy.ahead, p.opts, p.reach = p.reach, copy, nil
        return search(player, p)
    end

    local function endSearch(pending)
        if pendingDrops[pending.id] ~= pending then
            return
        end
        pendingDrops[pending.id] = nil
        pending.item.placementPending = nil
        if isTimer(pending.timer) then
            killTimer(pending.timer)
        end
    end

    local function refuse(player, pending)
        endSearch(pending)
        if isElement(player) then
            logProc("item.dropped", player, { ok = false, code = "ITEM_NO_DROP_SPACE" }, {
                item_id = pending.item.id,
                uname = pending.uname,
                character_id = pending.cid,
            })
            toast(player, "ITEM_NO_DROP_SPACE")
        end
    end

    local function current(player, pending)
        return isElement(player)
            and state[pending.opts.slot or "held"][player] == pending.item
            and charId(player) == pending.cid
            and getElementDimension(player) == pending.dim
            and getElementInterior(player) == pending.int
            and (pending.opts.slot or not (isIncapacitated and isIncapacitated(player)))
    end

    local function commitDrop(player, pending, dx, dy, dz, drz, nx, ny)
        local item, cid, opts = pending.item, pending.cid, pending.opts
        if opts.data then
            item.data = opts.data
        elseif type(item.data) == "table" and item.data.placed then
            -- 0, not nil: a shield's data is only { placed }, and an emptied table encodes to nothing, so the row
            -- would keep placed = 1 and the dropped shield would stand again
            item.data.placed = 0
        end
        if item.data then
            M.queueData(item)
        end
        M.flushData(item.id)
        local int, dim = getElementInterior(player), getElementDimension(player)
        item.dropping = true
        local params = { item.id, cid, dx, dy, dz, drz, int, dim, nx, ny, n = 10 }
        db.call("item_drop", params, function(res, c)
            item.dropping = nil
            logProc("item.dropped", c.player, res, {
                item_id = c.itemId,
                uname = c.uname,
                x = math.floor(c.x),
                y = math.floor(c.y),
                z = math.floor(c.z),
                int = c.int,
                dim = c.dim,
                character_id = cid,
            })
            if res and res.ok then
                markLitter(c.itemId, c.uname, c.data)
            end
            if not isElement(c.player) then
                return
            end
            if not res or not res.ok then
                return toast(c.player, res and res.code or "DB_ERROR")
            end
            if state.held[c.player] == item then
                M.setHeld(c.player, nil)
            end
            M.dropAnim(c.player, c.uname)
            world.syncPlayer(c.player) -- the dropped item appears without waiting for the next tick
            triggerEvent("itemMoved", c.player, c.itemId, "held", "world", opts.action, item.uname)
            if opts.onDropped then
                opts.onDropped()
            end
        end, {
            player = player,
            itemId = item.id,
            uname = item.uname,
            data = item.data,
            x = dx,
            y = dy,
            z = dz,
            rz = drz,
            int = int,
            dim = dim,
        })
    end

    -- A player leaving with something in their hands: it falls where they stood (beside the vehicle when they sat in
    -- one). The character id comes from the item (setHeld), as character has already forgotten the player by now.
    function M.dropOnQuit(player)
        local item = state.held[player]
        local cid = item and item.cid
        if not cid or not isElement(player) then
            return false
        end
        local loot = getResourceFromName("loot")
        if
            getElementDimension(player) ~= 0
            or getElementInterior(player) ~= 0
            or not geom.ready()
            or not loot
            or getResourceState(loot) ~= "running"
            or item.dropping
        then
            return false -- no client will be here to confirm a pose; keep the held row for login
        end
        local rest = exports.loot:restData(item.uname)
        if not rest or type(sageomGetModelBounds) ~= "function" then
            return false
        end
        local x, y, z = getElementPosition(player)
        local _, _, rz = getElementRotation(player)
        local veh = getPedOccupiedVehicle(player)
        local ahead = 1
        if veh then
            local _, _, heading = getElementRotation(veh)
            rz, ahead = heading + 90, 2.5
        end
        local obstacles = {}
        for _, kind in ipairs({ "vehicle", "object", "ped", "player" }) do
            for _, el in ipairs(getElementsWithinRange(x, y, z, 40, kind, 0, 0)) do
                if el ~= player then
                    local ox, oy, oz = getElementPosition(el)
                    local radius = (kind == "player" or kind == "ped") and 1.5 or 40
                    if kind == "vehicle" or kind == "object" then
                        local x0, y0, z0, x1, y1, z1 = sageomGetModelBounds(getElementModel(el))
                        if x0 then
                            radius = math.sqrt(
                                math.max(x0 * x0, x1 * x1) + math.max(y0 * y0, y1 * y1) + math.max(z0 * z0, z1 * z1)
                            )
                        end
                    end
                    obstacles[#obstacles + 1] = { ox, oy, oz, radius }
                end
            end
        end
        local modelz = (itemType(item.uname) or {}).modelz or 0
        local function visible(tx, ty, tz)
            return geom.clear(x, y, z + 0.5, tx, ty, tz) == true
        end
        local function occupied(tx, ty, tz, r)
            for _, o in ipairs(obstacles) do
                if (tx - o[1]) ^ 2 + (ty - o[2]) ^ 2 + (tz - o[3]) ^ 2 <= (r + o[4]) ^ 2 then
                    return true
                end
            end
            return false
        end
        if item.data then
            M.queueData(item)
        end
        M.flushData(item.id)
        local box = geometry.polygonWKT(x - 16, y - 16, x + 16, y + 16)
        db.query(LYING_SQL, { box }, function(rows)
            if not rows then
                return
            end
            for _, row in ipairs(rows) do
                local other = exports.loot:restData(row.type_uname)
                -- A sphere around the origin covers every heading and tilt of a loose or built item.
                local radius = other
                        and math.sqrt(
                            (math.abs(other[2]) + other[6] / 2) ^ 2
                                + (math.abs(other[3]) + other[7] / 2) ^ 2
                                + (math.abs(other[1]) + other[8]) ^ 2
                        )
                    or 12
                obstacles[#obstacles + 1] = { tonumber(row.x), tonumber(row.y), tonumber(row.z), radius }
            end
            local dz, nx, ny
            local dx, dy = geometry.freeSpot(x, y, rz, ahead, function(cx, cy)
                local gz, snx, sny, nz = geom.below(cx, cy, z - 0.9, 1, 2.5)
                if not nz or nz < 0.5 then
                    return true
                end
                dz, nx, ny = gz + rest[1] / nz - modelz, snx, sny
                return not geometry.placementClear(rest, cx, cy, dz + modelz, rz, nx, ny, visible, occupied)
            end)
            if not dx then
                return logProc(
                    "item.dropped",
                    nil,
                    { ok = false, code = "ITEM_NO_DROP_SPACE" },
                    { item_id = item.id, uname = item.uname, reason = "quit", character_id = cid }
                )
            end
            local int, dim = 0, 0
            db.call("item_drop", { item.id, cid, dx, dy, dz, rz, int, dim, nx, ny, n = 10 }, function(res, c)
                log.event("item.dropped", {
                    item_id = c.itemId,
                    uname = c.uname,
                    reason = "quit",
                    ok = res and res.ok or false,
                    code = res and res.code or "DB_ERROR",
                    x = math.floor(c.x),
                    y = math.floor(c.y),
                    z = math.floor(c.z),
                    int = c.int,
                    dim = c.dim,
                    character_id = cid,
                })
                if res and res.ok then
                    markLitter(c.itemId, c.uname, c.data)
                end
            end, {
                itemId = item.id,
                uname = item.uname,
                data = item.data,
                x = dx,
                y = dy,
                z = dz,
                int = int,
                dim = dim,
            })
        end)
        return true
    end

    -- The nearest other player within hand-over reach, in the same interior and dimension (upstream's player area)
    local function nearestOther(player)
        local px, py, pz = getElementPosition(player)
        local int, dim = getElementInterior(player), getElementDimension(player)
        local best, bestDist = nil, GIVE_REACH
        for _, p in ipairs(getElementsByType("player")) do
            if
                p ~= player
                and getElementInterior(p) == int
                and getElementDimension(p) == dim
                and not getElementData(p, "replay.shield") -- watching a replay (/replay show): out of reach
            then
                local tx, ty, tz = getElementPosition(p)
                local d = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
                if d <= bestDist then
                    best, bestDist = p, d
                end
            end
        end
        return best
    end

    -- Hand the held item to the player next to you (upstream OnPlayerGiveItem / OnPlayerGivenItem): their hands must be
    -- empty and neither of you cuffed, knocked out or mid-holster. The one row changes holder, nothing is dropped.
    function M.giveHeld(player)
        local cid, item = charId(player), state.held[player]
        if not cid or (isIncapacitated and isIncapacitated(player)) or isBadInteract(player) then
            return false, "INCAPACITATED"
        end
        if not item then
            return false, "NOT_HELD"
        end
        local target = nearestOther(player)
        local tcid = target and charId(target)
        if not tcid then
            return false, "NOBODY_NEAR"
        end
        if isBadInteract(target) or (isIncapacitated and isIncapacitated(target)) then
            return false, "TARGET_BUSY"
        end
        local now = getTickCount()
        local lh = state.lastHolster
        if lh and ((lh[player] and now - lh[player] < 1000) or (lh[target] and now - lh[target] < 1000)) then
            return false, "TARGET_BUSY"
        end
        if state.held[target] then
            return false, "TARGET_HANDS_FULL"
        end
        if item.data then
            M.queueData(item)
        end
        M.flushData(item.id)
        db.call("item_give", { item.id, cid, tcid }, function(res, c)
            logProc("item.given", c.player, res, {
                item_id = c.item.id,
                uname = c.item.uname,
                to = c.target,
                to_character_id = tcid,
                character_id = cid,
            })
            if not res or not res.ok then
                return isElement(c.player) and toast(c.player, res and res.code or "DB_ERROR")
            end
            if isElement(c.player) and state.held[c.player] and state.held[c.player].id == c.item.id then
                M.setHeld(c.player, nil)
                anim(c.player, "KISSING", "gift_give", 1800, false, false, false, false)
                toast(c.player, "GAVE_ITEM")
            end
            if isElement(c.target) then
                if not state.held[c.target] then
                    M.setHeld(c.target, { id = c.item.id, uname = c.item.uname, hp = c.item.hp, data = c.item.data })
                else
                    -- the row is theirs (item_give saw an empty hand) while the memory shows another item: the
                    -- database decides what they hold
                    M.rebuildCarried(c.target)
                end
                anim(c.target, "KISSING", "gift_get", 1800, false, false, false, false)
                toast(c.target, "GOT_ITEM")
            end
            triggerEvent("itemMoved", c.player, c.item.id, "held", "held")
        end, { player = player, target = target, item = item })
        return true
    end

    -- A worn hat, mask or pair of goggles knocked off (char/headgear-pop.pwn, weapons on a headshot): the one row it
    -- is moves to the ground at the player's feet, the slot empties and the clients around see it lie there.
    function M.popGear(player, slot)
        local cid, item = charId(player), state[slot] and state[slot][player]
        if not cid or not item then
            return false
        end
        local function pop(_, _, x, y, z, rz, nx, ny)
            db.exec(
                "UPDATE items SET holder_char_id = NULL, holder_kind = NULL, x = ?, y = ?, z = ?, rz = ?, "
                    .. "ground_nx = ?, ground_ny = ?, interior = ?, dimension = ? WHERE id = ? "
                    .. "AND holder_char_id = ? AND holder_kind = ?",
                { x, y, z, rz, nx, ny, getElementInterior(player), getElementDimension(player), item.id, cid, slot },
                function(ok, c, affected)
                    ok = ok and affected == 1
                    log.event("item.dropped", {
                        player = c.player,
                        item_id = c.item.id,
                        uname = c.item.uname,
                        reason = "headgear_popped",
                        slot = c.slot,
                        ok = ok,
                        code = ok and "OK" or "DB_ERROR",
                        x = math.floor(c.x),
                        y = math.floor(c.y),
                        z = math.floor(c.z),
                        character_id = cid,
                    })
                    if not ok or not isElement(c.player) then
                        return
                    end
                    if state[c.slot][c.player] and state[c.slot][c.player].id == c.item.id then
                        M.setGear(c.player, c.slot, nil)
                    end
                    world.syncPlayer(c.player)
                    triggerEvent("itemMoved", c.player, c.item.id, c.slot, "world")
                end,
                { player = player, slot = slot, item = item, x = x, y = y, z = z }
            )
        end
        return M.requestPlacement(player, item.uname, { slot = slot, ahead = 0.6 }, pop)
    end

    -- `box` ({ bounds, rz, nx, ny }) is the volume of a pose that tipped out of its rest rotation (loot's restPose):
    -- both checks probe it instead of the rest row, which turned by the tipped normal digs a corner into the floor
    -- (the Electronic Lock Pick Kit, a slanted slab that lies 29 degrees over, could be dropped nowhere).
    local function checkPose(player, pending, x, y, z, rz, nx, ny, box)
        if pendingDrops[pending.id] ~= pending or not current(player, pending) then
            return
        end
        -- The server owns the pose. The client can veto it, never move it on acknowledgement.
        pending.pose = { x, y, z, rz, nx or 0, ny or 0 }
        pending.box = not pending.shape.standing and not pending.shape.face and box or nil
        triggerClientEvent(
            player,
            "itemDropPoseRequested",
            player,
            pending.id,
            #pending.avoid,
            pending.shape,
            pending.pose,
            pending.box or false
        )
    end

    function M.requestPlacement(player, uname, opts, commit)
        local item, cid = state[opts.slot or "held"][player], charId(player)
        if not item or not cid or (not opts.slot and isIncapacitated and isIncapacitated(player)) then
            return false, "NOT_HELD"
        end
        if item.dropping or item.placementPending then
            return false, "BUSY"
        end
        nextDrop = nextDrop + 1
        local loot = getResourceFromName("loot")
        local rest = loot and getResourceState(loot) == "running" and exports.loot:restData(uname)
        -- The item lies with its depth along the line to the player: a long one (a gate, a workbench) set 1 m ahead
        -- reaches back past the player into whatever stands behind them (the car it was unloaded from). If that spot
        -- is refused, the next search sets it far enough out for its near edge to stay in front. The near spot is
        -- tried first: a panel set 1.6 m ahead in a small room hits the far wall and is moved aside.
        local reach
        if rest and not opts.at and not opts.below then
            reach = rest[7] / 2 + math.abs(rest[3]) + 0.35
            if reach <= (opts.ahead or 1) then
                reach = nil
            end
        end
        local pending = {
            id = nextDrop,
            player = player,
            avoid = {},
            item = item,
            uname = uname,
            cid = cid,
            opts = opts,
            reach = reach,
            commit = commit,
            dim = getElementDimension(player),
            int = getElementInterior(player),
            shape = {
                uname = uname,
                slot = opts.slot,
                rest = rest or false,
                standing = opts.data and opts.data.placed == 1,
                face = opts.data and opts.data.face,
            },
        }
        pendingDrops[pending.id] = pending
        item.placementPending = true
        pending.timer = setTimer(function()
            if pendingDrops[pending.id] == pending then
                refuse(player, pending)
            end
        end, 3500, 1)
        if opts.at then
            local at = opts.at
            checkPose(player, pending, at.x, at.y, at.z, at.rz)
        else
            search(player, pending)
        end
        return true
    end

    function M.dropHeld(player, opts)
        local item = state.held[player]
        if not item then
            return false, "NOT_HELD"
        end
        opts = opts or {}
        if item.uname == "Dice" then
            opts.ahead, opts.data = 1 + ctx.small.DICE_THROW, { face = ctx.small.rollDice() }
        end
        return M.requestPlacement(player, item.uname, opts, commitDrop)
    end

    function M.requestDrop(player)
        local ok, err = M.dropHeld(player)
        if not ok then
            toast(player, err)
        end
    end
    net.handler("itemDropRequested", M.requestDrop, { rate = 5 })

    local function within(v, lo, hi)
        return type(v) == "number" and v >= lo and v <= hi
    end

    net.handler("itemDropSpotChosen", function(player, id, x, y, gz, nx, ny, defence, base)
        local p = pendingDrops[id]
        if not p or p.player ~= player or p.resolving or p.pose or not current(player, p) then
            return
        end
        local px, py, pz = getElementPosition(player)
        local _, _, heading = getElementRotation(player)
        local opts, feet = p.opts, pz - 0.9
        if
            not within(x, px - 4, px + 4)
            or not within(y, py - 4, py + 4)
            or not geometry.isDropSpot(px, py, heading, opts.ahead or 1, x, y, 0.35, 10)
            or not within(gz, feet - 2.5, feet + 1)
            or not within(nx, -1, 1)
            or not within(ny, -1, 1)
            or nx * nx + ny * ny > 1.001
            or not within(base, -8, 8)
        then
            -- A player walking while the client searched answers for where they stood: ask again from here.
            p.respots = (p.respots or 0) + 1
            if x and p.respots <= 2 then
                return search(player, p)
            end
            if not x and p.reach then
                return reachFurther(player, p)
            end
            return refuse(player, p)
        end
        p.resolving = true
        local rz = (math.deg(math.atan2(px - x, y - py)) + (opts.turn or 0)) % 360
        local ground = { gz, nx, ny }
        local offset = p.shape.rest and p.shape.rest[1] or base
        local modelz = (itemType(p.uname) or {}).modelz or 0
        local function pose(z, snx, sny, srz, box)
            -- weapon_unload stores a level tin. Validate the rotation the row actually gets.
            if opts.level then
                snx, sny, box = 0, 0, nil
            end
            checkPose(player, p, x, y, z, srz or rz, snx, sny, box)
        end
        if opts.below then
            pose(gz + 0.9 - opts.below)
        else
            restOnGround(player, p.uname, x, y, feet, rz, pose, defence and ground, ground, offset, modelz)
        end
    end, { rate = 24 })

    net.handler("itemDropPoseChecked", function(player, id, attempt, clear)
        local p = pendingDrops[id]
        if not p or p.player ~= player or attempt ~= #p.avoid or not p.pose then
            return
        end
        local px, py, pz = getElementPosition(player)
        local x, y, z, rz, nx, ny = unpack(p.pose)
        local function visible(tx, ty, tz)
            return geom.clear(px, py, pz + 0.5, tx, ty, tz) == true
        end
        local staticClear = true
        if p.int == 0 and p.dim == 0 and geom.ready() then
            local rest = p.shape.rest
            if rest and not p.shape.standing and not p.shape.face then
                local brz, bnx, bny = rz, nx, ny
                if p.box then
                    rest, brz, bnx, bny = unpack(p.box)
                end
                staticClear = geometry.placementClear(
                    rest,
                    x,
                    y,
                    z + ((itemType(p.uname) or {}).modelz or 0),
                    brz,
                    bnx,
                    bny,
                    visible
                )
            else
                staticClear = visible(x, y, z + 0.08)
            end
        end
        if not current(player, p) or getDistanceBetweenPoints3D(px, py, pz, x, y, z) > (p.opts.at and 6 or 5) then
            return refuse(player, p)
        end
        if clear ~= true or not staticClear then
            if p.reach then
                p.pose, p.resolving = nil, nil
                return reachFurther(player, p)
            end
            if not p.opts.at and #p.avoid < 4 then
                p.avoid[#p.avoid + 1] = { x, y }
                p.pose, p.resolving = nil, nil
                return search(player, p)
            end
            return refuse(player, p)
        end
        endSearch(p)
        p.commit(player, p, x, y, z, rz, nx, ny)
    end, { rate = 24 })

    addEventHandler("onPlayerQuit", root, function()
        for _, p in pairs(pendingDrops) do
            if p.player == source then
                endSearch(p)
            end
        end
    end)

    net.handler("itemGiveRequested", function(player)
        local ok, err = M.giveHeld(player)
        if not ok and err and isElement(player) then
            toast(player, err)
        end
    end, { rate = 5 })

    return M
end
