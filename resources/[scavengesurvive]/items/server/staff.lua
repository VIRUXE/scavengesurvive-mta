-- Staff item management (the staff resource's item manager): create, edit, move and destroy any item through the
-- item_admin_* procedures, then put every online player's view right without a reconnect: the hands and gear in
-- memory, the inventories and open containers, and the world projection. The staff resource checks level and duty
-- before it calls; these only check their arguments. cb(ok, code, payload) is called exactly once on every path, a
-- refusal of the arguments included (then before the function returns). A function does not cross an export, so
-- the exported wrappers in server/main.lua take a token instead and answer with the itemStaffOpFinished event.
-- ctx = { db, log, state, world, hands, containers, machines, furniture, vending, type, charId } built by
-- server/main.lua (furniture: shared/logic/furniture.lua, vending: server/vending.lua).
return function(ctx)
    local db, log, state, world = ctx.db, ctx.log, ctx.state, ctx.world
    local hands, containers = ctx.hands, ctx.containers
    local itemType, charId = ctx.type, ctx.charId
    local M = {}

    local MAX_IDS = 500 -- item_admin_create / item_admin_destroy refuse more (TOO_MANY)
    local MAX_ROWS = 60
    local MAX_INTERIOR = 127 -- items.interior and item_admin_move's p_interior are signed TINYINT
    local MAX_DIMENSION = 65535 -- MTA's highest dimension (items.dimension is an INT)
    -- carried slot (items.holder_kind) -> the state table holding it in memory
    local SLOTS = {
        held = "held",
        bag = "worn",
        hat = "hat",
        mask = "mask",
        eyes = "eyes",
        armour = "armour",
        holster = "holster",
        parachute = "parachute",
    }
    local KINDS = { world = true, container = true, held = true }

    -- Items whose state another module keeps in memory, or trusts from their data, in a way the item_admin_*
    -- procedures and the events sent here cannot keep in step. These are refused with LIVE_STATE:
    -- - explosives: an armed mine keeps its proximity sphere where it was armed, and a lit fuse is a timer in
    --   explosives that follows the id. A mine moved there would then go off in its new place, even in someone's
    --   hands. No move from the world, and no move of an armed one. No data edit, and no create with `armed`.
    -- - a running Generator, a plugged Extension Cord, a lit Flood Light: generators.lua and floodlight.lua stop
    --   them only when a player lifts them, so they cannot be moved.
    -- - a machine cooking: its timer lives in machines.lua, so no move and no data edit.
    -- - a Snack Machine: vending.lua redraws its shelves only on its own events, so no move and no data edit.
    -- - a PlotPole: building keeps a 20 m claim sphere that it never moves, so no world-to-world move.
    -- - an item riding in a walk-in trailer's cargo (vehicles.cargo): vehicles writes it back into the trailer,
    --   so it cannot be moved.
    -- - a built defence (data.defence.active): only building's dismantling clears the flag, and the item would
    --   stand built again wherever it was next dropped. It moves within the world only.
    -- Destroying is allowed for all of them: whatever is left behind finds the row gone and stops.
    local MACHINE_TYPES = { ScrapMachine = true, RefineMachine = true, WaterMachine = true, Generator = true }
    local function first(d)
        return type(d) == "table" and type(d[1]) == "table" and d[1] or (type(d) == "table" and d or {})
    end
    local function inCargo(itemId)
        for _, v in ipairs(getElementsByType("vehicle")) do
            local list = getElementData(v, "vehicles.cargo")
            if type(list) == "table" then
                for _, e in ipairs(list) do
                    if type(e) == "table" and tonumber(e[1]) == itemId then
                        return true
                    end
                end
            end
        end
        return false
    end
    -- op: "create", "edit" (setData: the data changes) or "move" (to: the destination kind)
    local function liveState(uname, data, where, op, itemId, to, setData)
        local t = itemType(uname)
        local d = first(data)
        local st = MACHINE_TYPES[uname] and ctx.machines.state(data) or nil
        if t and t.explosive then
            if
                (op == "create" and d.armed ~= nil)
                or (op == "edit" and setData)
                or (op == "move" and (where == "world" or tonumber(d.armed) == 1))
            then
                return "LIVE_STATE"
            end
        end
        if op == "edit" then
            if setData and (uname == "SnackMachine" or (st and st.cooking)) then
                return "LIVE_STATE"
            end
            return nil
        end
        if op ~= "move" then
            return nil
        end
        if
            uname == "SnackMachine"
            or (st and (st.cooking or st.running))
            or (uname == "ExtensionCord" and (d.site or d.gen))
            or (uname == "FloodLight" and d.lit)
            or (uname == "PlotPole" and where == "world" and to == "world")
            or (where == "world" and itemId and inCargo(itemId))
            or (to ~= "world" and type(d.defence) == "table" and d.defence.active == true)
        then
            return "LIVE_STATE"
        end
        return nil
    end

    local function isId(v)
        v = tonumber(v)
        return v ~= nil and v >= 1 and v <= 2147483647 and v % 1 == 0 and v or nil
    end

    local function num(v)
        v = tonumber(v)
        return v ~= nil and v == v and math.abs(v) < 1e7 and v or nil
    end

    -- the caller's callback, kept from taking the rest of the refresh down when it fails (its resource stopped)
    local function reply(cb, ok, code, payload)
        if type(cb) ~= "function" then
            return
        end
        local fine, err = pcall(cb, ok, code, payload)
        if not fine then
            outputDebugString("[items] staff callback failed: " .. tostring(err), 2)
        end
    end

    -- An item's data as its row holds it: a weapon's or ammo's in the fixed form hands flushes (item_data_flush), a
    -- keyed table as a plain JSON object (what machines.lua and generators.lua write, and what the SQL that reads
    -- '$.pot', '$.doneAt', '$.machine', '$.display', '$.glass' needs), an array as MTA's toJSON gives it. nil: NULL.
    local function encodeData(data)
        if type(data) ~= "table" or next(data) == nil then
            return nil
        end
        local text = hands.encodeData(data)
        if type(text) == "string" and data[1] == nil and text:sub(1, 1) == "[" then
            return text:sub(2, -2) -- toJSON's outer array off
        end
        return text
    end

    local function actorOf(actor)
        return isElement(actor) and getElementType(actor) == "player" and actor or nil
    end

    local function playerOf(cid)
        cid = tonumber(cid)
        local p = cid and exports.character:getPlayerByCharacterId(cid)
        return isElement(p) and p or nil
    end

    -- the item in some player's hands or gear: player, slot (holder_kind), the item as kept
    local function findLive(itemId)
        for kind, key in pairs(SLOTS) do
            for p, item in pairs(state[key]) do
                if type(item) == "table" and item.id == itemId then
                    return p, kind, item
                end
            end
        end
        return nil
    end

    local function sortedKeys(t)
        local keys = {}
        if type(t) == "table" then
            for k in pairs(t) do
                keys[#keys + 1] = tostring(k)
            end
        end
        table.sort(keys)
        return table.concat(keys, ","):sub(1, 200)
    end

    -- where a payload location ({container_id, holder_char_id, holder_kind, x, ...}) is, as itemMoved names it
    local function kindOf(loc)
        if type(loc) ~= "table" then
            return nil
        end
        if loc.holder_kind then
            return loc.holder_kind
        end
        if loc.container_id then
            return "container"
        end
        if loc.x then
            return "world"
        end
        return nil
    end

    local function addPos(fields, loc)
        if type(loc) == "table" and tonumber(loc.x) then
            fields.x, fields.y, fields.z = math.floor(loc.x), math.floor(loc.y), math.floor(loc.z)
            fields.int, fields.dim = loc.interior, loc.dimension
        end
        return fields
    end

    -- Refreshes collected over one operation: the side-container viewers and the owners' inventories of every
    -- container touched, the inventory of every carrier touched, the actor's world projection at once (everyone
    -- else's follows within the 2 s sync).
    local OWNERS_SQL = "SELECT c.id, c.owner_char_id AS char_id, o.id AS owner_item_id, o.type_uname AS owner_uname,"
        .. " IF(o.holder_kind = 'bag', o.holder_char_id, NULL) AS bag_char_id FROM containers c"
        .. " JOIN JSON_TABLE(?, '$[*]' COLUMNS (id INT PATH '$')) j ON j.id = c.id"
        .. " LEFT JOIN items o ON o.id = c.owner_item_id"

    -- A Gun Case or Cupboard shows the first item it holds (data.display, as furniture_display_put and
    -- furniture_display_take leave it): set again from what its container holds now, then drawn again.
    local SHOWN_SQL = "SELECT type_uname AS uname FROM items WHERE container_id = ? ORDER BY slot ASC LIMIT 1"
    local function refreshDisplay(caseId, containerId)
        db.one(SHOWN_SQL, { containerId }, function(row)
            if row == false then
                return
            end
            local sql = "UPDATE items SET data = JSON_REMOVE(data, '$.display') WHERE id = ? AND data IS NOT NULL"
            local params = { caseId }
            if row then
                sql = "UPDATE items SET data = JSON_SET(IFNULL(data, '{}'), '$.display', ?) WHERE id = ?"
                params = { row.uname, caseId }
            end
            db.exec(sql, params, function(ok)
                if ok then
                    world.resendEverywhere(caseId)
                end
            end)
        end)
    end

    local function newTouch()
        return { players = {}, containers = {}, closed = {}, world = false }
    end

    local function applyTouch(t, actor)
        for id in pairs(t.closed) do
            containers.closeViewers(id)
            t.containers[id] = nil
        end
        local ids = {}
        for id in pairs(t.containers) do
            containers.containerChanged(id)
            ids[#ids + 1] = id
        end
        for p in pairs(t.players) do
            if isElement(p) then
                containers.refreshInventory(p)
            end
        end
        if #ids > 0 then
            db.query(OWNERS_SQL, { toJSON(ids, true):sub(2, -2) }, function(rows)
                local seen = {}
                for _, r in ipairs(rows or {}) do
                    local p = playerOf(r.char_id or r.bag_char_id)
                    if p and not t.players[p] and not seen[p] then
                        seen[p] = true
                        containers.refreshInventory(p)
                    end
                    -- what the container's owner shows of its contents: a Snack Machine's coils, a display case
                    local ownerId = tonumber(r.owner_item_id)
                    if ownerId and ctx.vending and ctx.vending.is(r.owner_uname) then
                        ctx.vending.refresh(ownerId)
                    elseif ownerId and ctx.furniture and ctx.furniture.isDisplay(r.owner_uname) then
                        refreshDisplay(ownerId, tonumber(r.id))
                    elseif ownerId and ctx.weaponrack and ctx.weaponrack.is(r.owner_uname) then
                        db.exec("CALL weapon_rack_sync(?)", { ownerId }, function(ok)
                            if ok then
                                world.resendEverywhere(ownerId)
                            end
                        end)
                    end
                end
            end)
        end
        actor = actorOf(actor)
        if t.world and actor and state.sent[actor] then
            world.syncPlayer(actor)
        end
    end

    -- An item that left a carrier's hand or gear: the slot in memory empties as the game's own drop does (the
    -- weapon taken, the element data cleared). Memory that never had it (out of step) is reloaded from the rows.
    local function leaveSlot(p, kind, itemId, t)
        local key = SLOTS[kind]
        local cur = key and state[key][p]
        if cur and cur.id == itemId then
            if kind == "held" then
                hands.setHeld(p, nil)
            elseif kind == "bag" then
                hands.setWorn(p, nil)
            else
                hands.setGear(p, kind, nil)
            end
        elseif key then
            hands.rebuildCarried(p)
        end
        hands.dropPending(itemId)
        t.players[p] = true
    end

    -- An item put in a character's hands: loaded into memory as a pickup does, then done()
    local HELD_SQL = "SELECT id, type_uname AS uname, hitpoints AS hp, data FROM items"
        .. " WHERE id = ? AND holder_char_id = ? AND holder_kind = 'held'"
    local function loadHeld(p, itemId, done)
        local cid = charId(p)
        if not cid then
            return done()
        end
        db.one(HELD_SQL, { itemId, cid }, function(row)
            if row and isElement(p) then
                row.data = hands.decodeData(row.data)
                hands.setHeld(p, row)
                containers.refreshInventory(p)
            end
            done()
        end)
    end

    -- Rows the caller may have built by hand: every field typed and bounded, nothing else passed on
    local function cleanRow(r)
        if type(r) ~= "table" or type(r.u) ~= "string" or #r.u == 0 or #r.u > 32 then
            return nil, "BAD_ROW"
        end
        local k = r.k or "world"
        if not KINDS[k] then
            return nil, "BAD_KIND"
        end
        local n = r.n == nil and 1 or isId(r.n)
        if not n or n > MAX_IDS then
            return nil, "BAD_QUANTITY"
        end
        local out = { u = r.u, n = n, k = k }
        if r.hp ~= nil then
            out.hp = num(r.hp)
            if not out.hp then
                return nil, "BAD_ROW"
            end
            out.hp = math.floor(out.hp)
        end
        if type(r.d) == "table" then
            out.d = next(r.d) ~= nil and r.d or nil
        elseif type(r.d) == "string" then
            local decoded = fromJSON(r.d)
            if type(decoded) ~= "table" then
                return nil, "BAD_DATA"
            end
            out.d = next(decoded) ~= nil and decoded or nil
        elseif r.d ~= nil and r.d ~= false then
            return nil, "BAD_DATA"
        end
        if k == "world" then
            out.x, out.y, out.z = num(r.x), num(r.y), num(r.z)
            if not out.x or not out.y or not out.z then
                return nil, "NO_POSITION"
            end
            out.rz = num(r.rz) or 0
            out.i = math.floor(num(r.i) or 0)
            out.dim = math.floor(num(r.dim) or 0)
            if out.i < 0 or out.i > MAX_INTERIOR or out.dim < 0 or out.dim > MAX_DIMENSION then
                return nil, "NO_POSITION"
            end
            local despawn = num(r.despawn)
            out.despawn = despawn and despawn > 0 and math.floor(despawn) or nil
        elseif k == "container" then
            out.c = isId(r.c)
            if not out.c then
                return nil, "NO_CONTAINER"
            end
        else
            out.ch = isId(r.ch) or (isElement(r.ch) and charId(r.ch)) or nil
            if not out.ch then
                return nil, "NO_CHARACTER"
            end
        end
        local denied = liveState(out.u, out.d, k, "create")
        if denied then
            return nil, denied
        end
        return out
    end

    -- staffCreateItems: rows [{u, n, hp, d, k = "world"|"container"|"held", x, y, z, rz, i, dim, c, ch, despawn}]
    function M.create(actor, rows, cb, by)
        if type(rows) ~= "table" or #rows == 0 or #rows > MAX_ROWS then
            reply(cb, false, "BAD_ARGS")
            return false
        end
        local clean = {}
        for i = 1, #rows do
            local row, code = cleanRow(rows[i])
            if not row then
                reply(cb, false, code)
                return false
            end
            clean[i] = row
        end
        db.call("item_admin_create", { toJSON(clean, true) }, function(res)
            local payload = res and res.payload or nil
            local ids = type(payload) == "table" and type(payload.ids) == "table" and payload.ids or {}
            if #ids == 0 then
                log.event("item.created", {
                    actor = actorOf(actor),
                    by = by,
                    source = "staff",
                    ok = false,
                    code = res and res.code or "DB_ERROR",
                    count = 0,
                })
                return reply(cb, false, res and res.code or "DB_ERROR", payload)
            end
            local t = newTouch()
            local held = {} -- player -> item id put in their hands
            -- the ids come back in row order, n of each, up to where the run stopped
            local at = 1
            for _, row in ipairs(clean) do
                for _ = 1, row.n do
                    local id = tonumber(ids[at])
                    if not id then
                        break
                    end
                    at = at + 1
                    local fields = {
                        actor = actorOf(actor),
                        by = by,
                        item_id = id,
                        uname = row.u,
                        source = "staff",
                        where = row.k,
                        ok = true,
                        code = "OK",
                    }
                    if row.k == "world" then
                        t.world = true
                        addPos(fields, { x = row.x, y = row.y, z = row.z, interior = row.i, dimension = row.dim })
                    elseif row.k == "container" then
                        t.containers[row.c] = true
                        fields.container_id = row.c
                    else
                        fields.character_id = row.ch
                        local p = playerOf(row.ch)
                        if p then
                            held[p] = id
                        end
                    end
                    log.event("item.created", fields)
                    triggerEvent("itemCreated", resourceRoot, id)
                end
            end
            if payload.stopped_code then
                log.event("item.created", {
                    actor = actorOf(actor),
                    by = by,
                    source = "staff",
                    ok = false,
                    code = payload.stopped_code,
                    count = #ids,
                })
            end
            for p, id in pairs(held) do
                loadHeld(p, id, function() end)
            end
            applyTouch(t, actor)
            reply(cb, res.ok, res.code, payload)
        end)
        return true
    end

    -- patch.data: a table, a JSON object as text, or false to clear it
    local function patchData(v)
        if v == false then
            return true, nil
        end
        if type(v) == "string" then
            v = fromJSON(v)
        end
        if type(v) ~= "table" then
            return false
        end
        return true, v
    end

    local function copy(v, depth)
        if type(v) ~= "table" or (depth or 0) > 16 then
            return v
        end
        local out = {}
        for k, x in pairs(v) do
            out[k] = copy(x, (depth or 0) + 1)
        end
        return out
    end

    local function clampHp(uname, hp)
        local t = itemType(uname)
        local max = math.max(1, math.floor(tonumber(t and t.maxHitpoints) or 1))
        return math.max(1, math.min(math.floor(hp), max))
    end

    -- the edit on an item kept in memory: the copy in memory first (it is what the next flush writes), then the
    -- client as each slot tells it
    local function applyLive(p, kind, item, hp, setData, data)
        if hp then
            item.hp = clampHp(item.uname, hp)
        end
        if setData then
            -- a copy: the caller's table stays the caller's
            item.data = data and copy(data) or {}
        end
        if kind == "held" then
            if setData then
                hands.syncHeldData(p, item, item.data) -- ammo, the GTA weapon's rounds and the client's hand
                hands.publish(p, "items.held", item) -- a bin bag's torn model
            else
                hands.sendHeld(p, item)
            end
        elseif kind == "eyes" then
            hands.publishEyes(p)
        elseif kind == "mask" then
            hands.publishMask(p)
        elseif kind == "armour" then
            hands.publishArmour(p)
        end
        containers.refreshInventory(p)
    end

    local function editSql(hp, setData, encoded, itemId)
        local sets, params = {}, {}
        if hp then
            sets[#sets + 1] = "hitpoints = ?"
            params[#sets] = hp
        end
        if setData then
            sets[#sets + 1] = "data = ?"
            params[#sets] = encoded or nil -- nil: NULL (params.n keeps the slot)
        end
        params[#sets + 1] = itemId
        params.n = #sets + 1
        return "UPDATE items SET " .. table.concat(sets, ", ") .. " WHERE id = ?", params
    end

    local function logEdit(actor, by, itemId, uname, where, hp, setData, data, ok, code)
        local changed = {}
        if hp then
            changed[#changed + 1] = "hp"
        end
        if setData then
            changed[#changed + 1] = "data"
        end
        log.event("item.edited", {
            actor = actorOf(actor),
            by = by,
            item_id = itemId,
            uname = uname,
            where = where,
            changed = table.concat(changed, ","),
            data_keys = setData and sortedKeys(data) or nil, -- names only: a key's or keypad's code stays out
            ok = ok,
            code = code,
        })
    end

    -- A pickup hands over the row it read before item_pickup ran (hands.pickup): one read before the UPDATE of an
    -- edit and landing after it would put the older hp and data in the hand, and the next flush would write them
    -- back. The edits of world items wait here for RECENT_MS; itemMoved from the world gives the hand the edit.
    local RECENT_MS = 2000
    local recent = {} -- item id -> { at, hp, setData, data }
    local function remember(itemId, hp, setData, data)
        local now = getTickCount()
        for id, e in pairs(recent) do
            if now - e.at > RECENT_MS then
                recent[id] = nil
            end
        end
        recent[itemId] = { at = now, hp = hp, setData = setData, data = data }
    end
    addEventHandler("itemMoved", root, function(itemId, from)
        local e = recent[itemId]
        if not e or from ~= "world" then
            return
        end
        recent[itemId] = nil
        local p, kind, item = findLive(itemId)
        if item and getTickCount() - e.at <= RECENT_MS then
            applyLive(p, kind, item, e.hp, e.setData, e.data)
            hands.dropPending(itemId)
        end
    end)

    local ROW_SQL = "SELECT type_uname AS uname, data, x, container_id, holder_char_id, holder_kind FROM items"
        .. " WHERE id = ?"

    -- staffEditItem: patch = { hp = number, data = table | JSON text | false }
    function M.edit(actor, itemId, patch, cb, by)
        itemId = isId(itemId)
        if not itemId or type(patch) ~= "table" then
            reply(cb, false, "BAD_ARGS")
            return false
        end
        local hp = patch.hp ~= nil and num(patch.hp) or nil
        local setData, data = false, nil
        if patch.data ~= nil then
            setData, data = patchData(patch.data)
            if not setData then
                reply(cb, false, "BAD_DATA")
                return false
            end
        end
        if (patch.hp ~= nil and not hp) or (not hp and not setData) then
            reply(cb, false, "BAD_ARGS")
            return false
        end
        local p, kind, item = findLive(itemId)
        if item then
            local denied = liveState(item.uname, item.data, kind, "edit", itemId, nil, setData)
                or liveState(item.uname, data, kind, "edit", itemId, nil, setData)
            if denied then
                logEdit(actor, by, itemId, item.uname, kind, hp, setData, data, false, denied)
                reply(cb, false, denied)
                return false
            end
            applyLive(p, kind, item, hp, setData, data)
            -- memory is the truth now: what waits to be flushed is older than the edit
            hands.dropPending(itemId)
            local sql, params = editSql(hp and item.hp, setData, setData and encodeData(item.data), itemId)
            db.exec(sql, params, function(ok)
                local code = ok and "OK" or "DB_ERROR"
                logEdit(actor, by, itemId, item.uname, kind, hp, setData, data, ok, code)
                reply(cb, ok, code, { item_id = itemId, uname = item.uname, where = kind, live = true })
            end)
            return true
        end
        db.one(ROW_SQL, { itemId }, function(row)
            if not row then
                reply(cb, false, row == false and "DB_ERROR" or "NOT_FOUND")
                return
            end
            local where = row.holder_kind or (row.container_id and "container") or (row.x and "world") or nil
            local denied = liveState(row.uname, hands.decodeData(row.data), where, "edit", itemId, nil, setData)
                or liveState(row.uname, data, where, "edit", itemId, nil, setData)
            if denied then
                logEdit(actor, by, itemId, row.uname, where, hp, setData, data, false, denied)
                return reply(cb, false, denied)
            end
            local clean = setData and data and copy(data) or nil
            -- a flush failed and waiting again must not write the older data over this edit
            hands.dropPending(itemId)
            local sql, params = editSql(hp and clampHp(row.uname, hp), setData, encodeData(clean), itemId)
            db.exec(sql, params, function(ok)
                local code = ok and "OK" or "DB_ERROR"
                logEdit(actor, by, itemId, row.uname, where, hp, setData, data, ok, code)
                if ok then
                    -- picked up while the UPDATE waited: the hand in memory read the row before it, so it gets the edit
                    local lp, lkind, litem = findLive(itemId)
                    if litem then
                        applyLive(lp, lkind, litem, hp, setData, clean)
                        hands.dropPending(itemId)
                    end
                    local t = newTouch()
                    if row.x then
                        if not litem then
                            remember(itemId, hp, setData, clean)
                        end
                        world.resendEverywhere(itemId) -- every client showing it gets the row again
                        t.world = true
                    elseif row.container_id then
                        t.containers[tonumber(row.container_id)] = true
                    elseif row.holder_char_id and not litem then
                        local holder = playerOf(row.holder_char_id)
                        if holder then
                            hands.rebuildCarried(holder) -- carried but not in memory: out of step, reload
                            t.players[holder] = true
                        end
                    end
                    applyTouch(t, actor)
                end
                reply(cb, ok, code, { item_id = itemId, uname = row.uname, where = where, live = false })
            end)
        end)
        return true
    end

    -- staffMoveItem: dest = { kind = "world", x, y, z, rz, interior, dimension } | { kind = "container",
    -- containerId } | { kind = "held", charId or player }
    function M.move(actor, itemId, dest, cb, by)
        itemId = isId(itemId)
        if not itemId or type(dest) ~= "table" or not KINDS[dest.kind] then
            reply(cb, false, "BAD_ARGS")
            return false
        end
        local params = { itemId, dest.kind, nil, nil, nil, nil, nil, nil, nil, nil, n = 10 }
        if dest.kind == "world" then
            params[5], params[6], params[7] = num(dest.x), num(dest.y), num(dest.z)
            if not params[5] or not params[6] or not params[7] then
                reply(cb, false, "NO_POSITION")
                return false
            end
            params[8] = num(dest.rz) or 0
            params[9] = math.floor(num(dest.interior) or 0)
            params[10] = math.floor(num(dest.dimension) or 0)
            if params[9] < 0 or params[9] > MAX_INTERIOR or params[10] < 0 or params[10] > MAX_DIMENSION then
                reply(cb, false, "NO_POSITION")
                return false
            end
        elseif dest.kind == "container" then
            params[3] = isId(dest.containerId)
            if not params[3] then
                reply(cb, false, "NO_CONTAINER")
                return false
            end
        else
            params[4] = isId(dest.charId) or (isElement(dest.player) and charId(dest.player)) or nil
            if not params[4] then
                reply(cb, false, "NO_CHARACTER")
                return false
            end
        end
        db.one(ROW_SQL, { itemId }, function(row)
            if not row then
                return reply(cb, false, row == false and "DB_ERROR" or "NOT_FOUND")
            end
            local _, _, live = findLive(itemId)
            local where = row.holder_kind or (row.container_id and "container") or (row.x and "world") or nil
            local data = live and live.data or hands.decodeData(row.data)
            local denied = liveState(row.uname, data, where, "move", itemId, dest.kind)
            if denied then
                log.event("item.relocated", {
                    actor = actorOf(actor),
                    by = by,
                    item_id = itemId,
                    uname = row.uname,
                    from = where,
                    to = dest.kind,
                    ok = false,
                    code = denied,
                })
                return reply(cb, false, denied)
            end
            -- the rounds fired since the last flush reach the row before it moves
            hands.flushData(itemId)
            db.call("item_admin_move", params, function(res)
                local payload = res and res.payload or nil
                if not res or not res.ok or type(payload) ~= "table" then
                    log.event("item.relocated", {
                        actor = actorOf(actor),
                        by = by,
                        item_id = itemId,
                        uname = row.uname,
                        from = where,
                        to = dest.kind,
                        ok = false,
                        code = res and res.code or "DB_ERROR",
                    })
                    return reply(cb, false, res and res.code or "DB_ERROR", payload)
                end
                local from, to = payload.from or {}, payload.to or {}
                local fromKind, toKind = kindOf(from), kindOf(to)
                local t = newTouch()
                local source = nil
                -- where it was
                if from.holder_char_id then
                    local p = playerOf(from.holder_char_id)
                    if p then
                        leaveSlot(p, from.holder_kind, itemId, t)
                        source = p
                    end
                elseif from.container_id then
                    t.containers[tonumber(from.container_id)] = true
                elseif from.x then
                    world.forgetEverywhere(itemId) -- gone from where it lay for every client showing it
                end
                hands.dropPending(itemId)
                -- whoever had it open as a side container (a bag in hand, a box on the ground) is closed
                if payload.own_container_id then
                    t.closed[tonumber(payload.own_container_id)] = true
                end
                -- where it is
                local newHolder = nil
                if to.holder_char_id then
                    newHolder = playerOf(to.holder_char_id)
                    if newHolder then
                        t.players[newHolder] = true
                    end
                elseif to.container_id then
                    t.containers[tonumber(to.container_id)] = true
                elseif to.x then
                    t.world = true
                end
                local fields = addPos({
                    actor = actorOf(actor),
                    by = by,
                    item_id = itemId,
                    uname = payload.uname or row.uname,
                    from = fromKind,
                    to = toKind,
                    from_container_id = from.container_id,
                    from_character_id = from.holder_char_id,
                    container_id = to.container_id,
                    character_id = to.holder_char_id,
                    ok = true,
                    code = "OK",
                }, to)
                local function finish()
                    log.event("item.relocated", fields)
                    -- as the game's own moves: source is the player it left (or reached), extra the container
                    triggerEvent(
                        "itemMoved",
                        source or newHolder or resourceRoot,
                        itemId,
                        fromKind,
                        toKind,
                        to.container_id or "staff",
                        payload.uname or row.uname
                    )
                    applyTouch(t, actor)
                    reply(cb, true, "OK", payload)
                end
                if newHolder then
                    -- the hand is in memory before itemMoved, as a pickup's is (a Generator lifted stops)
                    loadHeld(newHolder, itemId, finish)
                else
                    finish()
                end
            end)
        end)
        return true
    end

    -- staffDestroyItems: ids = { id, ... } or one id; withContents deletes what a bag or box holds with it
    function M.destroy(actor, ids, withContents, cb, by)
        if type(ids) ~= "table" then
            ids = { ids }
        end
        local list, seen = {}, {}
        for i = 1, #ids do
            local id = isId(ids[i])
            if not id then
                reply(cb, false, "BAD_ARGS")
                return false
            end
            if not seen[id] then
                seen[id] = true
                list[#list + 1] = id
            end
        end
        if #list == 0 then
            reply(cb, false, "NO_IDS")
            return false
        end
        if #list > MAX_IDS then
            reply(cb, false, "TOO_MANY")
            return false
        end
        -- nothing to refuse here (liveState): what another module keeps for an item finds the row gone and stops
        local failed, keep = {}, list
        for _, id in ipairs(keep) do
            hands.flushData(id) -- kept if the procedure refuses it (CONTAINER_NOT_EMPTY)
        end
        db.call("item_admin_destroy", { toJSON(keep, true), withContents and 1 or 0 }, function(res)
            local payload = res and res.payload or nil
            if type(payload) ~= "table" then
                log.event("item.destroyed", {
                    actor = actorOf(actor),
                    by = by,
                    reason = "staff",
                    ok = false,
                    code = res and res.code or "DB_ERROR",
                    count = #keep,
                })
                return reply(cb, false, res and res.code or "DB_ERROR", { destroyed = {}, failed = failed })
            end
            local t = newTouch()
            for _, d in ipairs(payload.destroyed or {}) do
                local id = tonumber(d.id)
                if d.holder_char_id then
                    local p = playerOf(d.holder_char_id)
                    if p then
                        leaveSlot(p, d.holder_kind, id, t)
                        -- as a move out of the hand or gear, for whoever follows it there (a cast line, the radios)
                        triggerEvent("itemMoved", p, id, d.holder_kind, "destroyed", "staff", d.uname)
                    end
                elseif d.container_id then
                    t.containers[tonumber(d.container_id)] = true
                elseif d.x then
                    world.forgetEverywhere(id)
                end
                if d.own_container_id then
                    t.closed[tonumber(d.own_container_id)] = true
                end
                hands.dropPending(id)
                local contents = type(d.content_ids) == "table" and d.content_ids or {}
                log.event(
                    "item.destroyed",
                    addPos({
                        actor = actorOf(actor),
                        by = by,
                        item_id = id,
                        uname = d.uname,
                        reason = "staff",
                        where = kindOf(d),
                        container_id = d.container_id,
                        character_id = d.holder_char_id,
                        contents = #contents > 0 and #contents or nil,
                        content_ids = #contents > 0 and table.concat(contents, ","):sub(1, 1000) or nil,
                        ok = true,
                        code = "OK",
                    }, d)
                )
                triggerEvent("itemDestroyed", resourceRoot, id)
                for _, cid in ipairs(contents) do
                    cid = tonumber(cid)
                    if cid then
                        hands.dropPending(cid)
                        world.forgetEverywhere(cid)
                        triggerEvent("itemDestroyed", resourceRoot, cid)
                    end
                end
            end
            for _, f in ipairs(payload.failed or {}) do
                failed[#failed + 1] = f
                log.event("item.destroyed", {
                    actor = actorOf(actor),
                    by = by,
                    item_id = tonumber(f.id),
                    reason = "staff",
                    ok = false,
                    code = f.code,
                })
            end
            payload.failed = failed
            applyTouch(t, actor)
            reply(cb, res.ok, res.code, payload)
        end)
        return true
    end

    -- staffLiveItem: the copy in memory of an item in someone's hands or gear (unflushed rounds included), or false
    function M.live(itemId)
        itemId = isId(itemId)
        local p, kind, item = nil, nil, nil
        if itemId then
            p, kind, item = findLive(itemId)
        end
        if not item then
            return false
        end
        return { id = item.id, uname = item.uname, hp = item.hp, data = item.data, slot = kind, player = p }
    end

    return M
end
