-- Server side of gardening (#142, shared/logic/gardening.lua): Seeds, a bottle or a Knife used on a Plant Pot lying
-- there (hands.lua's held-with-world chain, through server/smallitems.lua), a growth step for every active pot on a
-- timer (one pot_grow call, the pots re-sent to the clients that draw the plant), and the pot's status on a tap of F.
-- Every write is a procedure that changes the pot as the database holds it then: a row read earlier only says
-- whether to try.
-- ctx = { db, net, state, type, toast, world, gardening, liquids, decodeData, updateHeldData } built by
-- server/main.lua.
return function(ctx)
    local db, net, toast = ctx.db, ctx.net, ctx.toast
    local gardening, liquids, itemType, decodeData = ctx.gardening, ctx.liquids, ctx.type, ctx.decodeData
    local POT_ROW = "SELECT id, data, x, y, z, rz, interior, dimension FROM items WHERE id = ? "
        .. "AND type_uname = 'PlantPot' AND x IS NOT NULL AND container_id IS NULL AND holder_char_id IS NULL"
    local REACH = 3.0
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
    local M = {}

    -- one event per procedure callback: ok and code come from the db.call result (res == false: the query failed)
    local function logProc(kind, player, res, fields)
        fields.player = player
        fields.ok = res and res.ok or false
        fields.code = res and res.code or "DB_ERROR"
        log.event(kind, fields)
    end

    -- A seed (kind) or water units into the pot. The caller has already taken them from the held item, in memory, so
    -- a second press before the answer finds them gone; when the pot refuses (picked up meanwhile), refund(data)
    -- gives the held item's data with them back in, worked out from what it holds by then.
    local function addToPot(player, held, row, add, refund)
        db.call("pot_add", { row.id, add.kind or 0, add.water or 0 }, function(res, c)
            logProc(add.event, c.player, res, {
                item_id = row.id,
                held_item_id = held.id,
                seed_kind = add.kind,
                water = add.water,
            })
            if res and res.ok then
                ctx.world.resendEverywhere(row.id)
                return toast(c.player, add.done)
            end
            local cur = ctx.state.held[c.player]
            if cur and cur.id == held.id then
                ctx.updateHeldData(c.player, refund(cur.data))
            end
            toast(c.player, res and res.code or "DB_ERROR")
        end, { player = player })
    end

    local function plant(player, held, row)
        local ok, nextSeeds = gardening.plant(gardening.seedsFor(held.id, held.data))
        if not ok then
            return true -- an empty bag does nothing, as upstream
        end
        ctx.updateHeldData(player, { seeds = nextSeeds })
        local add = { event = "plant.seeded", kind = nextSeeds.kind, done = "items.plant.seedsAdded" }
        addToPot(player, held, row, add, function(data)
            local seeds = gardening.seedsFor(held.id, data)
            return { seeds = { amount = seeds.amount + 1, kind = seeds.kind } }
        end)
        return true
    end

    local function water(player, held, row)
        local t = itemType(held.uname)
        local before = liquids.decode(t, held.data)
        local ok, units, nextData = gardening.water(liquids, t, held.data)
        if not ok then
            toast(player, units)
            return true
        end
        ctx.updateHeldData(player, nextData)
        local add = { event = "plant.watered", water = units, done = "items.plant.waterAdded" }
        addToPot(player, held, row, add, function(data)
            local amount, liquid = liquids.decode(t, data)
            if liquid and liquid ~= nextData.liquid then
                return data -- filled with something else meanwhile
            end
            return { amount = amount + before - nextData.amount, liquid = nextData.liquid }
        end)
        return true
    end

    -- pot_harvest's refusals as toasts (any other code is a toast code itself); OTHER_PLANT was planted just now
    -- lang:begin
    local HARVEST_REFUSED = {
        NO_PLANT = "items.plant.noActivePlant",
        OTHER_PLANT = "items.plant.notGrown",
        NOT_GROWN = "items.plant.notGrown",
        UNKNOWN_TYPE = "items.toast.dbError",
    }
    -- lang:end

    -- row may be out of date by now: pot_harvest checks the plant again under a lock, then empties the pot and makes
    -- the crop in one transaction, so a refusal or an error leaves the plant standing
    local function harvest(player, _, row)
        local pot = gardening.pot(decodeData(row.data))
        local grown, crop = gardening.harvest(pot)
        if not grown then
            toast(player, crop)
            return true
        end
        -- n: crop is nil for a bush
        local params = { row.id, pot.kind, gardening.SEEDS[pot.kind].grows, crop, n = 4 }
        db.call("pot_harvest", params, function(res, c)
            logProc("plant.harvested", c.player, res, {
                item_id = row.id,
                seed_kind = pot.kind,
                growth = pot.growth,
                crop = crop,
                x = math.floor(row.x),
                y = math.floor(row.y),
                z = math.floor(row.z),
            })
            if not res or not res.ok then
                local code = res and res.code or "DB_ERROR"
                return toast(c.player, HARVEST_REFUSED[code] or code)
            end
            ctx.world.resendEverywhere(row.id)
            toast(c.player, "items.plant.harvested")
            if not crop then
                return
            end
            triggerEvent("itemCreated", resourceRoot, res.payload.item_id)
            logProc("item.created", c.player, res, {
                item_id = res.payload.item_id,
                uname = crop,
                source = "harvest",
                pot_id = row.id,
                x = math.floor(row.x),
                y = math.floor(row.y),
                z = math.floor(row.z),
            })
            if isElement(c.player) then
                ctx.world.syncPlayer(c.player)
            end
        end, { player = player })
        return true
    end

    -- hands.lua's held-with-world chain: true when a pot took the held item
    function M.interact(player, held, row)
        if row.uname ~= gardening.POT or not held then
            return false
        end
        local t = itemType(held.uname)
        if held.uname == gardening.BAG then
            return plant(player, held, row)
        elseif liquids.isContainer(t) then
            return water(player, held, row)
        elseif held.uname == "Knife" then
            return harvest(player, held, row)
        end
        return false
    end

    -- the world unames a held uname reaches for because of the pots
    function M.targets(uname)
        if uname == gardening.BAG or uname == "Knife" or liquids.isContainer(itemType(uname)) then
            return { gardening.POT }
        end
        return nil
    end

    net.handler("potInspectRequested", function(player, itemId)
        itemId = tonumber(itemId)
        if not itemId then
            return
        end
        db.one(POT_ROW, { itemId }, function(row, c)
            if not isElement(c.player) or not row then
                return
            end
            local px, py, pz = getElementPosition(c.player)
            if getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) > REACH then
                return
            end
            setPedAnimation(c.player, "BOMBER", "BOM_Plant_In", 450, false, false, true, false)
            triggerClientEvent(
                c.player,
                "potInspected",
                c.player,
                gardening.status(gardening.pot(decodeData(row.data)), function(text)
                    return lang.textFor(c.player, text)
                end)
            )
        end, { player = player })
    end, { rate = 5 })

    -- one growth step for every active pot in the world (the rule is in pot_grow, sql/schema.sql)
    local function growAll()
        db.call("pot_grow", {}, function(res)
            if not res or not res.ok then
                return log.event("plant.grown", { ok = false, code = res and res.code or "DB_ERROR" }, "warn")
            end
            local ids = res.payload.ids
            for _, id in ipairs(ids) do
                ctx.world.resendEverywhere(id)
            end
            log.event("plant.grown", { ok = true, count = #ids }, "debug")
        end)
    end

    setTimer(growAll, gardening.GROW_MS, 0)

    return M
end
