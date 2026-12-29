local spatial = loadstring(exports.lib:getModule("spatial"), "=lib/spatial.lua")()
-- Server side of the furniture (#148, shared/logic/furniture.lua has the offsets): the interact key with an item in
-- hand puts it on a Desk, Table, Barstool or Small Table, or into an empty Gun Case or Cupboard, which then shows it
-- (furniture_display_put); with empty hands it takes the shown item back (furniture_display_take) or whatever lies
-- on top; with nothing shown or on top, the furniture itself goes to the hands (port deviation: upstream's
-- OnPlayerPickUpItem breaks for furniture, which only a Crowbar took down).
-- A Weapon Rack (shared/logic/weaponrack.lua) works the same way with five bays: a long gun goes into the free one the
-- player looks at, and empty hands take the gun they look at (weapon_rack_put, weapon_rack_take).
-- ctx = { db, state, type, toast, world, hands, furniture, weaponrack, decodeData, charId } built by server/main.lua.
return function(ctx)
    local db, state, world, hands, furniture = ctx.db, ctx.state, ctx.world, ctx.hands, ctx.furniture
    local toast, decodeData, weaponrack = ctx.toast, ctx.decodeData, ctx.weaponrack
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

    function M.is(uname)
        return furniture.is(uname)
    end

    -- the rest data of an item type (loot's item_rest.lua), nil without it or while loot is down
    local function restData(uname)
        local loot = getResourceFromName("loot")
        if not loot or getResourceState(loot) ~= "running" then
            return nil
        end
        return exports.loot:restData(uname) or nil
    end

    -- the item's footprint centred on the furniture's top and lying flush on it, or on what already lies there
    -- (exports.loot:restPose stacks it like a drop); without rest data, upstream's offset
    local ON_TOP_SQL = "SELECT i.type_uname, i.x, i.y, i.z, i.rz, i.ground_nx, i.ground_ny FROM world_items_pos p "
        .. "JOIN items i ON i.id = p.item_id WHERE "
    local function putOnTop(player, row)
        local held = state.held[player]
        if not held then
            return
        end
        local fRest, iRest = restData(row.uname), restData(held.uname)
        local fDef, iDef = ctx.type(row.uname), ctx.type(held.uname)
        local x, y, top, rz = furniture.onTop(row, fRest, fDef and fDef.modelz, iRest)
        if not (fRest and iRest) then
            return hands.dropHeld(player, { at = { x = x, y = y, z = top, rz = rz } })
        end
        local flush = top + iRest[1] - (iDef and iDef.modelz or 0)
        local f = string.format
        local sql = ON_TOP_SQL
            .. spatial.bounds(tonumber(f("%f", x)), tonumber(f("%f", y)), tonumber(f("%f", furniture.ON_TOP_REACH)))
            .. f(" AND i.z > %f AND IFNULL(i.interior, 0) = %d", (row.z or 0) + 0.1, row.interior or 0)
            .. f(" AND IFNULL(i.dimension, 0) = %d AND i.id <> %d", row.dimension or 0, held.id)
        db.query(sql, {}, function(rows)
            if not isElement(player) or state.held[player] ~= held then
                return
            end
            local lying = {}
            for _, r in ipairs(rows or {}) do
                if not furniture.is(r.type_uname) then
                    lying[#lying + 1] = r
                end
            end
            local z = exports.loot:restPose(held.uname, x, y, top, 0, 0, rz, lying) or flush
            hands.dropHeld(player, { at = { x = x, y = y, z = z, rz = rz } })
        end)
    end

    -- the rack's bays from the one the player looks at outwards, as the JSON array its procedures take
    local function bays(player, row)
        local x, y = getElementPosition(player)
        local _, _, heading = getElementRotation(player)
        return "[" .. table.concat(weaponrack.bayOrder(row, x, y, heading), ",") .. "]"
    end

    local function putInCase(player, cid, held, row)
        local rack = weaponrack.is(row.uname)
        if rack and not weaponrack.takes(ctx.type(held.uname)) then
            return toast(player, lang.textFor(player, weaponrack.TEXT.refused))
        end
        if held.data then
            hands.queueData(held)
        end
        hands.flushData(held.id)
        local proc = rack and "weapon_rack_put" or "furniture_display_put"
        db.call(proc, { cid, held.id, row.id, rack and bays(player, row) or furniture.DISPLAY_SIZE }, function(res, c)
            logProc("item.putAway", c.player, res, {
                item_id = c.itemId,
                uname = c.uname,
                container_id = c.caseId,
                container_uname = c.caseUname,
                via = rack and "rack" or "display",
                character_id = cid,
            })
            if not isElement(c.player) then
                return
            end
            if res and res.code == "RACK_FULL" then
                return toast(c.player, lang.textFor(c.player, weaponrack.TEXT.full))
            end
            if res and res.code == "CONTAINER_FULL" then
                local required = res.payload and tonumber(res.payload.required) or 1
                return toast(c.player, lang.formatFor(c.player, furniture.TEXT.CNTEXTRASLO, required))
            end
            if not res or not res.ok then
                return -- OCCUPIED: upstream does nothing while the case shows an item
            end
            hands.setHeld(c.player, nil)
            triggerEvent("itemMoved", c.player, c.itemId, "held", "container")
            world.resendEverywhere(c.caseId)
            world.syncPlayer(c.player)
        end, { player = player, itemId = held.id, uname = held.uname, caseId = row.id, caseUname = row.uname })
    end

    local function takeFromCase(player, cid, row)
        local rack = weaponrack.is(row.uname)
        local proc = rack and "weapon_rack_take" or "furniture_display_take"
        db.call(proc, rack and { cid, row.id, bays(player, row) } or { cid, row.id }, function(res, c)
            logProc("item.taken", c.player, res, {
                item_id = res and res.ok and res.payload and tonumber(res.payload.item_id) or nil,
                container_id = c.caseId,
                container_uname = c.caseUname,
                via = rack and "rack" or "display",
                character_id = cid,
            })
            if res and res.code == "EMPTY" and isElement(c.player) and not state.held[c.player] then
                return hands.pickup(c.player, cid, c.row) -- nothing shown: the case itself
            end
            if not res or not res.ok then
                return
            end
            world.resendEverywhere(c.caseId)
            local itemId = res.payload and tonumber(res.payload.item_id)
            local sql = "SELECT id, type_uname AS uname, hitpoints AS hp, data FROM items WHERE id = ?"
            db.one(sql, { itemId }, function(item)
                if not item or not isElement(c.player) then
                    return
                end
                item.data = decodeData(item.data)
                hands.setHeld(c.player, item)
                hands.pickupAnim(c.player, item.uname)
                triggerEvent("itemMoved", c.player, item.id, "container", "held")
                world.syncPlayer(c.player)
            end)
        end, { player = player, caseId = row.id, caseUname = row.uname, row = row })
    end

    -- empty hands at a desk or table: the highest item lying on it (same x/y as the furniture, so the nearest item
    -- is a tie the furniture can win), else the furniture itself
    local function takeFromTop(player, cid, row, ids, radius)
        local f = string.format
        local sql = "SELECT i.id, i.type_uname AS uname, i.hitpoints AS hp, i.data, i.x, i.y, i.z,"
            .. " i.interior, i.dimension FROM world_items_pos p JOIN items i ON i.id = p.item_id WHERE "
            .. spatial.bounds(
                tonumber(f("%f", row.x)),
                tonumber(f("%f", row.y)),
                tonumber(f("%f", furniture.ON_TOP_REACH))
            )
            .. f(" AND ST_Distance(p.pos, POINT(%f, %f)) <= %f", row.x, row.y, furniture.ON_TOP_REACH)
            .. f(" AND i.z > %f AND IFNULL(i.interior, 0) = %d", (row.z or 0) + 0.1, row.interior or 0)
            .. f(" AND IFNULL(i.dimension, 0) = %d", row.dimension or 0)
            .. " AND i.id IN ("
            .. table.concat(ids, ", ")
            .. ")"
            .. " AND i.type_uname NOT IN ('"
            .. table.concat(furniture.unames(), "', '")
            .. "') ORDER BY i.z DESC LIMIT 1"
        db.one(sql, {}, function(top)
            if not isElement(player) or ctx.charId(player) ~= cid or state.held[player] then
                return
            end
            local target = top or row
            if world.inPickupReach(player, target, radius, ctx.type(target.uname)) then
                hands.pickup(player, cid, target)
            end
        end)
    end

    -- The interact key on a world item (hands.lua itemPickupRequested). true = handled here.
    function M.interact(player, cid, held, row, ids, radius)
        if not furniture.is(row.uname) then
            return false
        end
        local display = furniture.isDisplay(row.uname) or weaponrack.is(row.uname)
        if held then
            if display then
                putInCase(player, cid, held, row)
            else
                putOnTop(player, row)
            end
        elseif display then
            takeFromCase(player, cid, row)
        else
            takeFromTop(player, cid, row, ids, radius)
        end
        return true
    end

    -- an item in hand whose nearest world item was not furniture (an item already lying on a table is a tie with
    -- it, or the item looks for targets of its own): the nearest furniture in reach takes it, else the hands are
    -- full (quiet: say nothing)
    function M.interactNear(player, cid, held, radius, ids, quiet)
        if #ids == 0 then
            return not quiet and toast(player, "HANDS_FULL")
        end
        local x, y, z = getElementPosition(player)
        local int, dim = getElementInterior(player), getElementDimension(player)
        local sql = world.findNearestSql(x, y, radius, int, dim, furniture.unames(), { z = z, ids = ids })
        db.one(sql, {}, function(row)
            if not isElement(player) or not state.held[player] or state.held[player].id ~= held.id then
                return
            end
            if not row or not world.inPickupReach(player, row, radius, ctx.type(row.uname)) then
                return not quiet and toast(player, "HANDS_FULL")
            end
            M.interact(player, cid, held, row)
        end)
    end

    -- crafting found nothing to build with the tool in hand (exports.crafting:groundCraft's furnitureId): the
    -- furniture the interact key was on takes it after all
    function M.placeOn(player, furnitureId)
        local cid = ctx.charId(player)
        local held = state.held[player]
        if not cid or not held then
            return false
        end
        local sql = "SELECT id, type_uname AS uname, data, x, y, z, rz, interior, dimension FROM items "
            .. "WHERE id = ? AND x IS NOT NULL"
        db.one(sql, { furnitureId }, function(row)
            if row and furniture.is(row.uname) and isElement(player) and state.held[player] == held then
                M.interact(player, cid, held, row)
            end
        end)
        return true
    end

    return M
end
