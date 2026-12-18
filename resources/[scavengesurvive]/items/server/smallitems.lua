-- Server side of the small item behaviours (#136, shared/logic/smallitems.lua has the rules):
--   Note: Use opens it on the client (write when blank, read / tear when written), the answer comes back as
--     noteWritten / noteTearRequested and is checked against the item the player opened;
--   Sign: the interact key on a sign lying in reach opens its text for editing (signEditRequested), the text comes
--     back as signTextSubmitted and the world item is re-sent so every client draws it;
--   Dice: a drop rolls them on and stores the face that landed up;
--   Locator: used with a Mobile Phone lying there it syncs to it, used alone it says how far that phone is;
--   Stun Gun: used with a Tool Battery it charges, a fist hit with it (weapons resource) knocks the target out;
--   Electronic Lock Pick Kit: used with a Tool Battery lying there it charges, by the battery's share of 5 locks;
--   Molotov: a Petrol Can used with an Empty Molotov pours 0.5 L and the bottle becomes a Molotov.
--   Chainsaw, Flamer: a Petrol Can used with one lying there pours a litre into it.
--   Shield: used from the hand it is planted standing in front of the player (weapons stops the shots it covers);
--   HerpDerp: used, one of 25 random animations;
--   Firework Box (#150): a Fire Lighter used on one lying there plants it, and 6 s later every client draws the
--     rocket and its bursts (fireworkLaunched), at most one launch every 3 s across all boxes;
--   Torso (the body a death leaves, #139): a tap of the interact key investigates it (bodyInspectRequested), a Knife
--     used on it holds 3 s and takes one raw Meat, once, within a day.
-- ctx = { db, net, state, type, charId, toast, destroy, destroyWorldItem, world, updateHeldData, decodeData,
--         small, liquids, ammo, sendInventory, ownedSql, dropHeld, garden, floodlight } built by server/main.lua;
--         garden (server/gardening.lua, #142) takes the Plant Pot pairs first, floodlight (server/floodlight.lua) the
--         Tool Battery into a Flood Light.
return function(ctx)
    local db, net, state = ctx.db, ctx.net, ctx.state
    local itemType, charId, toast = ctx.type, ctx.charId, ctx.toast
    local small, liquids, decodeData = ctx.small, ctx.liquids, ctx.decodeData
    local firework = ctx.firework
    local SIGN_REACH = 2.5
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
    local openNotes = {} -- player -> { itemId, fromHand, openContainerId }
    local openSigns = {} -- player -> itemId
    local M = {}

    -- one event per procedure callback: ok and code come from the db.call result (res == false: the query failed)
    local function logProc(kind, player, res, fields)
        fields.player = player
        fields.ok = res and res.ok or false
        fields.code = res and res.code or "DB_ERROR"
        log.event(kind, fields)
    end

    local function encode(t)
        return toJSON(t, true):sub(2, -2)
    end

    -- the held item's data (batched with the hand's other changes), or an inventory item's row, rewritten in place
    local function writeData(player, itemId, data, fromHand)
        if fromHand then
            return ctx.updateHeldData(player, data)
        end
        db.exec("UPDATE items SET data = ? WHERE id = ?", { encode(data), itemId }, function(ok, c)
            if ok and isElement(c.player) then
                ctx.sendInventory(c.player)
            end
        end, { player = player })
    end

    -- Note ------------------------------------------------------------------------------------------------------

    function M.useNote(player, itemId, data, fromHand, openContainerId)
        openNotes[player] = { itemId = itemId, fromHand = fromHand, openContainerId = openContainerId }
        triggerClientEvent(player, "noteOpened", player, itemId, small.text(data))
    end

    -- the item the player answered about must be the one they opened, and still theirs
    local function withOpenNote(player, itemId, fn)
        local open = openNotes[player]
        itemId = tonumber(itemId)
        local cid = charId(player)
        if not open or not cid or open.itemId ~= itemId then
            return
        end
        openNotes[player] = nil
        local held = state.held[player]
        if held and held.id == itemId then
            return fn(player, cid, itemId, true, held.data)
        end
        local cont = open.openContainerId or -1
        db.one(ctx.ownedSql, { itemId, cid, cid, cid, cont }, function(row, c)
            if not isElement(c.player) or not row or row.uname ~= "Note" then
                return
            end
            fn(c.player, c.cid, c.itemId, false, decodeData(row.data), c.openContainerId)
        end, { player = player, cid = cid, itemId = itemId, openContainerId = open.openContainerId })
    end

    net.handler("noteWritten", function(player, itemId, text)
        withOpenNote(player, itemId, function(pl, _, id, fromHand, data)
            if small.text(data) ~= "" then
                return -- written once, as upstream (a filled note only reads)
            end
            local clean = small.cleanText(text, small.NOTE_MAX)
            if clean == "" then
                return
            end
            writeData(pl, id, { text = clean }, fromHand)
        end)
    end, { rate = 5 })

    net.handler("noteTearRequested", function(player, itemId)
        withOpenNote(player, itemId, function(pl, _, id, fromHand)
            ctx.destroy(id, pl, function(ok)
                if ok and not fromHand then
                    ctx.sendInventory(pl)
                end
            end, "used")
        end)
    end, { rate = 5 })

    -- Key -------------------------------------------------------------------------------------------------------
    -- keyRenamed(itemId, text): the owner gives a Key a name (data.name, shown after its kind), blank clears it.
    -- Only the label reads it, the cut code and model stay as they were.

    net.handler("keyRenamed", function(player, itemId, text)
        itemId = tonumber(itemId)
        local cid = charId(player)
        if not cid or not itemId or type(text) ~= "string" or ctx.isBadInteract(player) then
            return
        end
        local clean = small.cleanText(text, small.KEY_NAME_MAX)
        local function apply(pl, fromHand, data)
            local out = {}
            local src = type(data) == "table" and (type(data[1]) == "table" and data[1] or data) or {}
            for k, v in pairs(src) do
                out[k] = v
            end
            out.name = clean ~= "" and clean or nil
            writeData(pl, itemId, out, fromHand)
            log.event(
                "item.renamed",
                { player = pl, item_id = itemId, uname = "Key", cleared = clean == "" and 1 or 0, ok = true }
            )
        end
        local held = state.held[player]
        if held and held.id == itemId then
            if held.uname ~= "Key" then
                return
            end
            return apply(player, true, held.data)
        end
        local openContainerId = ctx.openContainerId(player)
        db.one(ctx.ownedSql, { itemId, cid, cid, cid, openContainerId or -1 }, function(row, c)
            if not isElement(c.player) then
                return
            end
            if
                row
                and openContainerId
                and tonumber(row.container_id) == tonumber(openContainerId)
                and ctx.openContainerId(c.player) ~= openContainerId
            then
                row = nil
            end
            if not row or row.uname ~= "Key" then
                log.event(
                    "item.renamed",
                    { player = c.player, item_id = itemId, uname = "Key", ok = false, code = "NOT_OWNED" }
                )
                return
            end
            apply(c.player, false, decodeData(row.data))
        end, { player = player })
    end, { rate = 5 })

    -- Combination Padlock ---------------------------------------------------------------------------------------
    -- It comes open with a code of its own on its dials (the items_combo_code trigger). Use opens a close-up of it
    -- (client/combo.lua) where the dials turn and the shackle is pushed, and every move comes back as
    -- comboPadlockActed(itemId, action, dials), checked here against the item that was opened:
    --   set   (open) the code becomes what the dials show, as a real resettable padlock's does;
    --   push  (open) the shackle goes down and it is shut; (shut) it springs open if the dials show the code, else
    --         it stays shut. The client never has the code;
    --   leave the close-up is gone: the dials stay where they were turned (scrambled, or still on the code).

    local openCombos = {} -- player -> { itemId, openContainerId }

    function M.useComboPadlock(player, itemId, data, _, openContainerId)
        openCombos[player] = { itemId = itemId, openContainerId = openContainerId }
        local shut = small.comboShut(data)
        triggerClientEvent(
            player,
            "comboPadlockOpened",
            player,
            itemId,
            shut,
            small.comboDials(data),
            not shut and small.comboCode(data) or nil
        )
    end

    -- fn(player, fromHand, data) with the padlock the player opened, still theirs
    local function withOpenCombo(player, itemId, fn)
        local open = openCombos[player]
        local cid = charId(player)
        if not open or open.itemId ~= itemId or not cid then
            return
        end
        local held = state.held[player]
        if held and held.id == itemId then
            return fn(player, true, held.data)
        end
        db.one(ctx.ownedSql, { itemId, cid, cid, cid, open.openContainerId or -1 }, function(row, c)
            if isElement(c.player) and row and row.uname == "ComboPadlock" then
                fn(c.player, false, decodeData(row.data))
            end
        end, { player = player })
    end

    net.handler("comboPadlockActed", function(player, itemId, action, dials)
        itemId, dials = tonumber(itemId), small.fourDigits(dials)
        if not itemId or not dials then
            return
        end
        withOpenCombo(player, itemId, function(pl, fromHand, data)
            local code = small.comboCode(data) or "0000"
            local shut = small.comboShut(data)
            local nextData = { combo = code, dials = dials, shut = shut and 1 or nil }
            if action == "leave" then
                openCombos[pl] = nil
            elseif action == "set" then
                if shut then
                    return
                end
                nextData.combo = dials
                triggerClientEvent(pl, "comboPadlockChanged", pl, itemId, false, nil, dials)
                log.event("item.codeSet", { player = pl, item_id = itemId, uname = "ComboPadlock", ok = true })
                toast(pl, "PADLOCK_CODE_SET")
            elseif action == "push" then
                if not shut then
                    nextData.shut = 1
                elseif dials == code then
                    nextData.shut = nil
                else
                    return triggerClientEvent(pl, "comboPadlockChanged", pl, itemId, true, false)
                end
                local opened = nextData.shut == nil
                local line = { player = pl, item_id = itemId, uname = "ComboPadlock", shut = opened and 0 or 1 }
                log.event("item.lockToggled", line)
                triggerClientEvent(pl, "comboPadlockChanged", pl, itemId, not opened, true, opened and code or nil)
            else
                return
            end
            writeData(pl, itemId, nextData, fromHand)
        end)
    end, { rate = 10 })

    -- Sign ------------------------------------------------------------------------------------------------------

    local SIGN_ROW = "SELECT id, data, x, y, z, interior, dimension FROM items WHERE id = ? AND type_uname = 'Sign' "
        .. "AND x IS NOT NULL AND container_id IS NULL AND holder_char_id IS NULL"

    local function signInReach(player, row)
        if not row then
            return false
        end
        local px, py, pz = getElementPosition(player)
        return getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) <= SIGN_REACH
            and getElementInterior(player) == (row.interior or 0)
            and getElementDimension(player) == (row.dimension or 0)
    end

    net.handler("signEditRequested", function(player, itemId)
        itemId = tonumber(itemId)
        if not charId(player) or not itemId then
            return
        end
        db.one(SIGN_ROW, { itemId }, function(row, c)
            if not isElement(c.player) or not signInReach(c.player, row) then
                return
            end
            openSigns[c.player] = row.id
            triggerClientEvent(c.player, "signEditOpened", c.player, row.id, small.text(decodeData(row.data)))
        end, { player = player })
    end, { rate = 5 })

    net.handler("signTextSubmitted", function(player, itemId, text)
        itemId = tonumber(itemId)
        if not itemId or openSigns[player] ~= itemId then
            return
        end
        openSigns[player] = nil
        local clean = small.cleanText(text, small.SIGN_MAX)
        if clean == "" then
            return
        end
        db.one(SIGN_ROW, { itemId }, function(row, c)
            if not isElement(c.player) or not signInReach(c.player, row) then
                return
            end
            db.exec("UPDATE items SET data = ? WHERE id = ? AND x IS NOT NULL", { encode({ text = c.text }), row.id })
            ctx.world.resendEverywhere(row.id)
        end, { player = player, text = clean })
    end, { rate = 5 })

    -- Locator ---------------------------------------------------------------------------------------------------

    -- where an item is: in the world, in a hand or inventory (the player), in a world container (its item)
    local WHERE_SQL = "SELECT i.x, i.y, i.z, i.holder_char_id, c.owner_char_id, c.kind, "
        .. "o.x AS ox, o.y AS oy, o.z AS oz, o.holder_char_id AS oholder FROM items i "
        .. "LEFT JOIN containers c ON c.id = i.container_id LEFT JOIN items o ON o.id = c.owner_item_id "
        .. "WHERE i.id = ? AND i.type_uname = 'MobilePhone'"

    local function playerPos(cid)
        local p = cid and exports.character:getPlayerByCharacterId(cid)
        if p and isElement(p) then
            return getElementPosition(p)
        end
        return nil
    end

    local function locate(row)
        if not row then
            return nil
        end
        if row.x then
            return row.x, row.y, row.z
        end
        if row.holder_char_id then
            return playerPos(row.holder_char_id)
        end
        if row.owner_char_id then
            return playerPos(row.owner_char_id)
        end
        if row.ox then
            return row.ox, row.oy, row.oz
        end
        if row.oholder then
            return playerPos(row.oholder)
        end
        return nil -- a trunk or a crate: nothing to trace
    end

    local function traceLocator(player, data)
        local phoneId = small.locatorPhone(data)
        if not phoneId then
            return toast(player, "items.phone.traceFailed")
        end
        db.one(WHERE_SQL, { phoneId }, function(row, c)
            if not isElement(c.player) then
                return
            end
            local x, y, z = locate(row)
            if not x then
                return toast(c.player, "items.phone.traceFailed")
            end
            local px, py, pz = getElementPosition(c.player)
            toast(c.player, string.format("DISTANCE:%.3f", getDistanceBetweenPoints3D(px, py, pz, x, y, z)))
        end, { player = player })
    end

    -- Shield and HerpDerp (use from the hand) ------------------------------------------------------------------

    function M.useShield(player, itemId)
        local held = state.held[player]
        if not held or held.id ~= itemId then
            return
        end
        setPedAnimation(player, "BOMBER", "BOM_Plant_In", small.SHIELD_PLANT_MS, false, false, true, false)
        setTimer(function(pl, id)
            local cur = isElement(pl) and state.held[pl]
            if cur and cur.id == id then
                ctx.dropHeld(
                    pl,
                    { ahead = small.SHIELD_AHEAD, below = small.SHIELD_DROP, turn = 180, data = { placed = 1 } }
                )
            end
        end, small.SHIELD_PLANT_MS, 1, player, itemId)
    end

    function M.useHerpDerp(player)
        local block, anim = small.herpAnim()
        setPedAnimation(player, block, anim, -1, false, true, true, false)
    end

    -- Held item used with a world item (hands.lua itemPickupRequested): true when a pair here took it ---------

    local function syncLocator(player, _, row)
        ctx.updateHeldData(player, { phone = row.id })
        toast(player, "items.phone.locatorSynced")
        return true
    end

    -- F with the Locator in hand (hud sends a use): a Mobile Phone lying within reach is synced, as upstream's
    -- OnPlayerUseItemWithItem came first; with none there the Locator traces the phone it is synced to
    function M.useLocator(player, _, data)
        local x, y = getElementPosition(player)
        local reach = tonumber(state.settings["items.pickup_radius"]) or 2.0
        local int, dim = getElementInterior(player), getElementDimension(player)
        local sql = ctx.world.findNearestSql(x, y, reach, int, dim, { "MobilePhone" })
        db.one(sql, {}, function(phone, c)
            if not isElement(c.player) then
                return
            end
            if phone then
                return syncLocator(c.player, nil, phone)
            end
            traceLocator(c.player, c.data)
        end, { player = player, data = data })
    end

    local function chargeStunGun(player, _, row)
        -- the charge only once the battery is really gone (one picked up meanwhile charges nothing)
        ctx.destroyWorldItem(row.id, "used", false, function(gone)
            local cur = isElement(player) and state.held[player]
            if not gone or not cur or cur.uname ~= "StunGun" then
                return
            end
            ctx.updateHeldData(player, { charged = 1 })
            toast(player, "items.gear.stunGunCharged")
        end)
        return true
    end

    -- an Electronic Lock Pick Kit in hand on a Tool Battery lying in reach: the battery goes, then the kit charges
    -- (only once the battery is really gone, so one picked up meanwhile charges nothing)
    local function chargeLockpick(player, held, row)
        local nextData, code = small.lockpickRecharge(held.data, decodeData(row.data))
        if not nextData then
            toast(player, code)
            log.event("items.lockpickCharged", {
                player = player,
                item_id = held.id,
                battery_id = row.id,
                ok = false,
                code = code,
            })
            return true
        end
        ctx.destroyWorldItem(row.id, "used", false, function(gone)
            local cur = isElement(player) and state.held[player]
            if not gone or not cur or cur.id ~= held.id then
                return
            end
            ctx.updateHeldData(player, nextData)
            setPedAnimation(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
            toast(player, "LOCKPICKCHARGED")
            log.event("items.lockpickCharged", {
                player = player,
                item_id = held.id,
                battery_id = row.id,
                ok = true,
                charges = code,
            })
        end)
        return true
    end

    local function pourMolotov(player, held, row)
        local ok, nextData = small.pourMolotov(liquids, itemType(held.uname), held.data)
        if not ok then
            toast(player, nextData)
            return true
        end
        -- the petrol leaves the can and the Molotov appears only once the empty bottle is really gone: one picked
        -- up meanwhile would otherwise come out twice
        ctx.destroyWorldItem(row.id, "used", false, function(gone)
            if not gone or not isElement(player) then
                return
            end
            local cur = state.held[player]
            if cur and cur.id == held.id then
                ctx.updateHeldData(player, nextData)
            end
            local params = { small.MOLOTOV_TO, 2, nil, row.x, row.y, row.z, row.rz, row.interior, row.dimension }
            params[10], params[11], params.n = nil, nil, 11
            db.call("item_create", params, function(res, c)
                if res and res.ok then
                    triggerEvent("itemCreated", resourceRoot, res.payload.item_id)
                end
                logProc("item.created", c.player, res, {
                    item_id = res and res.ok and res.payload.item_id or nil,
                    uname = small.MOLOTOV_TO,
                    source = "molotov",
                    x = math.floor(row.x),
                    y = math.floor(row.y),
                    z = math.floor(row.z),
                })
                if isElement(c.player) then
                    ctx.world.syncPlayer(c.player)
                end
            end, { player = player })
            setPedAnimation(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
            toast(player, "items.gear.fuelPoured")
        end)
        return true
    end

    -- a Petrol Can in hand at a Chainsaw or Flamer lying there: a litre a press into it, as with the weapon in hand
    -- at the can (hands.lua refuelWeaponFromCan)
    local function fuelWorldWeapon(player, held, row)
        local weaponType = itemType(row.uname)
        local amount, liquid = liquids.decode(itemType(held.uname), held.data)
        local ok, code, nextData, canLeft, litres = ctx.ammo.refuel(weaponType, decodeData(row.data), amount, liquid)
        if not ok then
            log.event(
                "item.weaponRefuelled",
                { player = player, item_id = row.id, can_id = held.id, ok = false, code = code }
            )
            toast(player, code)
            return true
        end
        local sql = "UPDATE items SET data = ? WHERE id = ? AND x IS NOT NULL AND IFNULL(data, '') = ?"
        local was = (row.data and row.data ~= false) and row.data or ""
        db.exec(sql, { encode(nextData), row.id, was }, function(done, _, affected)
            if not done or tonumber(affected) ~= 1 or not isElement(player) then
                return
            end
            ctx.world.resendEverywhere(row.id)
            local cur = state.held[player]
            if cur and cur.id == held.id then
                ctx.updateHeldData(player, { amount = canLeft, liquid = liquid })
            end
            local fuel = nextData.mag / ctx.ammo.FUEL_UNITS_PER_LITRE
            local cap = ctx.ammo.fuelCapacity(weaponType) / ctx.ammo.FUEL_UNITS_PER_LITRE
            toast(player, lang.formatFor(player, "items.gear.weaponRefuelled", fuel, cap))
            log.event("item.weaponRefuelled", {
                player = player,
                item_id = row.id,
                can_id = held.id,
                ok = true,
                litres = litres,
                fuel = fuel,
            })
            setPedAnimation(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
        end)
        return true
    end

    local BODY_ROW = "SELECT id, data, x, y, z, rz, interior, dimension FROM items WHERE id = ? "
        .. "AND type_uname = 'Torso' AND x IS NOT NULL AND container_id IS NULL AND holder_char_id IS NULL"
    local HARVEST_REACH = 3.0

    local function bodyInReach(player, row)
        if not row then
            return false
        end
        local px, py, pz = getElementPosition(player)
        return getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) <= HARVEST_REACH
            and getElementInterior(player) == (row.interior or 0)
            and getElementDimension(player) == (row.dimension or 0)
    end

    local function finishHarvest(player, row)
        local d = decodeData(row.data)
        local ok, code = small.bodyCanHarvest(d, getRealTime().timestamp)
        if not ok then
            return toast(player, code)
        end
        d.harvest = 0
        db.exec("UPDATE items SET data = ? WHERE id = ?", { encode(d), row.id }, function(wrote)
            if wrote then
                ctx.world.resendEverywhere(row.id)
            end
        end)
        local params = { "Meat", 3, encode({ cooked = 0 }), row.x, row.y, row.z + small.MEAT_LIFT, row.rz }
        params[8], params[9], params[10], params[11], params.n = row.interior, row.dimension, nil, nil, 11
        db.call("item_create", params, function(res, c)
            if res and res.ok then
                triggerEvent("itemCreated", resourceRoot, res.payload.item_id)
            end
            logProc("item.created", c.player, res, {
                item_id = res and res.ok and res.payload.item_id or nil,
                uname = "Meat",
                source = "body",
                body_id = row.id,
                x = math.floor(row.x),
                y = math.floor(row.y),
                z = math.floor(row.z),
            })
            if isElement(c.player) then
                ctx.world.syncPlayer(c.player)
            end
        end, { player = player })
    end

    local function harvestBody(player, _, row)
        local ok, code = small.bodyCanHarvest(decodeData(row.data), getRealTime().timestamp)
        if not ok then
            toast(player, code)
            return true
        end
        local label = lang.textFor(player, "items.progress.harvesting")
        triggerClientEvent(player, "vehicleHoldStarted", player, label, small.HARVEST_MS)
        setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", small.HARVEST_MS, true, false, false, false)
        local harvestTimer = setTimer(function(pl, bodyId)
            state.holdCancel[pl] = nil
            if not isElement(pl) then
                return
            end
            setPedAnimation(pl)
            local cur = state.held[pl]
            if not cur or cur.uname ~= "Knife" then
                return
            end
            db.one(BODY_ROW, { bodyId }, function(cur2, c)
                if isElement(c.player) and bodyInReach(c.player, cur2) then
                    finishHarvest(c.player, cur2)
                end
            end, { player = pl })
        end, small.HARVEST_MS, 1, player, row.id)
        state.holdCancel[player] = function()
            if isTimer(harvestTimer) then
                killTimer(harvestTimer)
            end
        end
        return true
    end

    net.handler("bodyInspectRequested", function(player, itemId)
        itemId = tonumber(itemId)
        if not charId(player) or not itemId then
            return
        end
        db.one(BODY_ROW, { itemId }, function(row, c)
            if not isElement(c.player) or not bodyInReach(c.player, row) then
                return
            end
            local name, reason = small.bodyText(decodeData(row.data))
            setPedAnimation(c.player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
            triggerClientEvent(c.player, "bodyInspected", c.player, name, reason)
        end, { player = player })
    end, { rate = 5 })

    -- Firework Box (upstream firework.pwn): the box stays, so it can go up again once the cooldown has passed
    local lastLaunch
    local function launchFirework(player, _, row)
        local now = getTickCount()
        if lastLaunch and now - lastLaunch <= firework.COOLDOWN_MS then
            return true
        end
        lastLaunch = now
        setPedAnimation(player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
        local x, y, z, int, dim = row.x, row.y, row.z, row.interior or 0, row.dimension or 0
        setTimer(function()
            triggerClientEvent(root, "fireworkLaunched", resourceRoot, x, y, z, int, dim)
        end, firework.FUSE_MS, 1)
        return true
    end

    local PAIRS = {
        FireLighter = { FireworkBox = launchFirework },
        Locator = { MobilePhone = syncLocator },
        StunGun = { ToolBattery = chargeStunGun },
        GasCan = { [small.MOLOTOV_FROM] = pourMolotov, Chainsaw = fuelWorldWeapon, Flamer = fuelWorldWeapon },
        Knife = { Torso = harvestBody },
    }

    -- the world item unames a held uname reaches for (hands.lua targetsFor)
    function M.targets(uname)
        local list = ctx.garden and ctx.garden.targets(uname) or nil
        local lights = ctx.floodlight and ctx.floodlight.targets(uname)
        if lights then
            list = list or {}
            for _, u in ipairs(lights) do
                list[#list + 1] = u
            end
        end
        local byWorld = PAIRS[uname]
        if not byWorld then
            return list
        end
        list = list or {}
        for worldUname in pairs(byWorld) do
            list[#list + 1] = worldUname
        end
        return list
    end

    function M.interact(player, held, row)
        if ctx.garden and ctx.garden.interact(player, held, row) then
            return true
        end
        -- a Tool Battery into a Flood Light (server/floodlight.lua)
        if ctx.floodlight and ctx.floodlight.interact(player, held, row) then
            return true
        end
        -- not a PAIRS entry: the kit's reach stays every item (a locked crate is picked), a battery is only one
        if held and held.uname == small.LOCKPICK_UNAME and row.uname == small.TOOL_BATTERY_UNAME then
            return chargeLockpick(player, held, row)
        end
        local fn = held and PAIRS[held.uname] and PAIRS[held.uname][row.uname]
        if not fn then
            return false
        end
        return fn(player, held, row)
    end

    -- Stun gun hit (weapons: a fist hit while holding one): true when the stun gun took the hit ----------------

    function M.meleeHit(attacker, victim)
        local held = state.held[attacker]
        if not held or held.uname ~= "StunGun" then
            return false
        end
        if not small.isCharged(held.data) then
            toast(attacker, "items.gear.outOfCharge")
            return true
        end
        ctx.updateHeldData(attacker, { charged = 0 })
        exports.character:knockOutPlayer(victim, small.STUN_KO_MS)
        return true
    end

    addEventHandler("onPlayerQuit", root, function()
        openNotes[source] = nil
        openCombos[source] = nil
        openSigns[source] = nil
    end)

    return M
end
