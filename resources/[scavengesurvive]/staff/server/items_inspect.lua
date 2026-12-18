-- Item manager, the read and edit side: the Inspector, History and Economy tabs of the staff Items window and the
-- /item, /items, /itemfind, /itemhist, /itemstats, /itemdel, /itemhp and /itemmove commands. Reading is level 1;
-- editing, moving, deleting, going to and opening an item need ctx.items.canEdit (level 3, on duty below lead), and
-- an item a character holds (in hand, worn, in their inventory or a bag or box they carry) also needs the caller to
-- outrank that character's account. The items resource's staff exports (items/server/staff.lua) do the changes and
-- put every client's view right; this module checks who may, rebuilds every position on the server and logs.
-- Loaded after server/items.lua, which builds ctx.items (the shared surface, see the header there).
local spatial = loadstring(exports.lib:getModule("spatial"), "=lib/spatial.lua")()

return function(ctx)
    local db, state = ctx.db, ctx.state
    local I = assert(ctx.items, "staff: server/items_inspect.lua needs ctx.items (load it after server/items.lua)")
    local catalog, contents, history, resolve, expr =
        I.logic.catalog, I.logic.contents, I.logic.history, I.logic.resolve, I.logic.expr

    local SCOPE_MAX = 200
    local IDS_MAX = 60
    local NEAR_RADIUS = 30
    local TEXT_MAX = 64
    local RAW_MAX = 1024
    local HISTORY_ROWS = 400
    local HISTORY_IN_MAX = 200 -- ids in one IN (...) list
    local STATS_TTL_MS = 60000
    local CHAT_MAX = 200

    -- ---------------------------------------------------------------------------------------------------------
    -- Small helpers

    local function isId(v)
        v = tonumber(v)
        return v ~= nil and v >= 1 and v <= 2147483647 and v % 1 == 0 and v or nil
    end

    local function dbv(v) -- DB NULL arrives as false
        if v == false then
            return nil
        end
        return v
    end

    local function num(v)
        return tonumber(dbv(v))
    end

    local function trim(s, max)
        s = tostring(s or ""):match("^%s*(.-)%s*$")
        return s:sub(1, max or TEXT_MAX)
    end

    local function sortedKeys(t)
        local keys = {}
        for k in pairs(type(t) == "table" and t or {}) do
            keys[#keys + 1] = tostring(k)
        end
        table.sort(keys)
        return keys
    end

    -- item data as the game stores it ('{"mag":5}', or MTA's '[{...}]') -> a table or nil
    local function decodeData(text)
        text = dbv(text)
        if type(text) == "table" then
            return text
        end
        if type(text) ~= "string" or text == "" then
            return nil
        end
        local ok, v = pcall(fromJSON, text)
        if not ok or type(v) ~= "table" then
            return nil
        end
        if type(v[1]) == "table" and next(v, 1) == nil then
            return v[1]
        end
        return v
    end

    local function resourceUp(name)
        local res = getResourceFromName(name)
        return res ~= false and res ~= nil and getResourceState(res) == "running"
    end

    local function itemsUp()
        return resourceUp("items")
    end

    -- the in-memory copy of an item in someone's hands or gear (unflushed rounds included), or nil
    local function liveItem(id)
        if not itemsUp() then
            return nil
        end
        local ok, v = pcall(function()
            return exports.items:staffLiveItem(id)
        end)
        return ok and type(v) == "table" and v or nil
    end

    local limitsCache, limitsAt = nil, -STATS_TTL_MS
    local function lootLimits()
        if not limitsCache or getTickCount() - limitsAt > STATS_TTL_MS then
            limitsCache, limitsAt = exports.data:lootLimits() or {}, getTickCount()
        end
        return limitsCache
    end

    local function typeName(uname)
        local def = I.def(uname)
        return def and def.name or tostring(uname)
    end

    -- Readable text for an export or procedure code: ctx.items.refuseText first, these when it has none.
    local CODES = {
        LIVE_STATE = "that item has live state (armed, running, cargo) and cannot be moved/edited; delete it instead",
        NOT_FOUND = "that item no longer exists",
        DB_ERROR = "database error",
        BAD_ARGS = "bad arguments",
        BAD_DATA = "the data is not a JSON object",
        NO_POSITION = "no position to put it at",
        NO_CONTAINER = "no such container",
        NO_CHARACTER = "that player has no character in the world",
        HANDS_FULL = "the hands are full",
        CONTAINER_FULL = "the container is full",
        CONTAINER_NOT_EMPTY = "it holds items; delete it with its contents",
        SAME_LOCATION = "it is there already",
        SELF_CONTAINMENT = "a container cannot go into itself or into something inside it",
        TOO_MANY = "too many items at once",
        ITEMS_DOWN = "the items resource is not running",
        TIMEOUT = "the items resource did not answer",
    }
    local function why(code)
        code = tostring(code or "DB_ERROR")
        if CODES[code] then
            return CODES[code]
        end
        -- ctx.items.refuseText always answers (an unknown code comes back in lower case)
        local text = I.refuseText and I.refuseText(code)
        return type(text) == "string" and text ~= "" and text or code
    end

    local function discord(text)
        if not resourceUp("discordchat") then
            return
        end
        pcall(function()
            exports.discordchat:sendStaffLog(catalog.cut(text, 1500))
        end)
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Where an item is, as rows and texts

    local CKIND = { inventory = "inv", bag = "bag", safebox = "box", vehicle = "trunk", glovebox = "glove" }

    local function rowKind(r)
        if num(r.x) then
            return "world"
        end
        if num(r.container_id) then
            return "container"
        end
        return dbv(r.holder_kind) or "held"
    end

    -- r: { x, y, z, interior, dimension, container_id, ckind, veh_id, holder_char_id, holder_kind, owner_name }
    local function whereText(r)
        if num(r.x) then
            local x, y, z = num(r.x), num(r.y) or 0, num(r.z) or 0
            local int, dim = num(r.interior) or 0, num(r.dimension) or 0
            -- the zone only outdoors: an interior's coordinates lie under some unrelated place
            local zone = int == 0 and getZoneName(x, y, z) or nil -- luacheck: ignore 113 (MTA function)
            local s =
                string.format("world %s%.0f, %.0f, %.0f", zone and zone ~= "Unknown" and (zone .. " ") or "", x, y, z)
            if int ~= 0 or dim ~= 0 then
                s = s .. string.format(" i%d d%d", int, dim)
            end
            return s
        end
        local name = dbv(r.owner_name)
        local cid = num(r.container_id)
        if cid then
            local kind = dbv(r.ckind)
            local s = (CKIND[kind] or kind or "c") .. " c:" .. cid
            if num(r.veh_id) then
                s = s .. " v" .. num(r.veh_id)
            end
            if name then
                s = s .. " (" .. name .. ")"
            end
            return s
        end
        local holder = num(r.holder_char_id)
        if holder then
            return (dbv(r.holder_kind) or "held") .. " " .. (name or ("char " .. holder))
        end
        return "?"
    end

    -- short location for staff_actions details: "world", "c:12", "held:Bob"
    local function locText(r)
        if num(r.x) then
            return "world"
        end
        if num(r.container_id) then
            return "c:" .. num(r.container_id)
        end
        local who = dbv(r.owner_name) or ("char" .. tostring(num(r.holder_char_id)))
        return (dbv(r.holder_kind) or "held") .. ":" .. who
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Players and characters named in a lookup

    local CHAR_BY_ID_SQL = "SELECT ch.id, a.name, ch.alive FROM characters ch JOIN accounts a ON a.id = ch.account_id"
        .. " WHERE ch.id = ?"
    local CHAR_BY_NAME_SQL = "SELECT ch.id, a.name FROM accounts a JOIN characters ch ON ch.alive_account = a.id"
        .. " WHERE a.name = ?"

    -- "ch:ID", "me", an online player's (partial) name or an offline account's exact name -> cb(charId, name) or
    -- cb(nil, reason)
    local function findCharacter(p, text, cb)
        local cid = isId(text:match("^[cC][hH]:(%d+)$"))
        if cid then
            return db.one(CHAR_BY_ID_SQL, { cid }, function(row)
                if not row then
                    return cb(nil, row == false and "Database error." or ("No character #" .. cid .. "."))
                end
                cb(cid, tostring(row.name))
            end)
        end
        local entry, code = ctx.findEntry(p, text)
        if entry then
            local id = tonumber(exports.character:getCharacterId(entry.player))
            if id then
                return cb(id, entry.name)
            end
            return cb(nil, entry.name .. " has no character in the world.")
        end
        if code == "AMBIGUOUS" then
            return cb(nil, string.format("'%s' matches more than one online player; type more of the name.", text))
        end
        db.one(CHAR_BY_NAME_SQL, { text }, function(row)
            if not row then
                local why0 = row == false and "Database error."
                    or string.format("No player or account named '%s' with a living character.", text)
                return cb(nil, why0)
            end
            cb(tonumber(row.id), tostring(row.name))
        end)
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Scope: the Inspector's list (staffItemScopeRequested). One SQL per kind: an id set, then the shared columns.

    local ROW_COLS = "SELECT i.id, i.type_uname AS uname, i.hitpoints AS hp, i.data, i.x, i.y, i.z, i.interior,"
        .. " i.dimension, i.container_id, i.slot, i.holder_char_id, i.holder_kind, c.kind AS ckind,"
        .. " c.owner_vehicle_id AS veh_id, oc.id AS own, a.name AS owner_name, COUNT(*) OVER () AS total FROM ("
    -- STRAIGHT_JOIN: the id set drives the join. Left to itself the optimiser walked every current item for the
    -- player scope (195 ms on prod, 28k items; 6 ms this way), and the Inspector asks again every 5 s.
    local ROW_JOINS = ") s STRAIGHT_JOIN items i ON i.id = s.id LEFT JOIN containers c ON c.id = i.container_id"
        .. " LEFT JOIN items oi ON oi.id = c.owner_item_id"
        .. " LEFT JOIN characters ch ON ch.id = COALESCE(i.holder_char_id, c.owner_char_id, oi.holder_char_id)"
        .. " LEFT JOIN accounts a ON a.id = ch.account_id LEFT JOIN containers oc ON oc.owner_item_id = i.id "

    local function scopeSql(ids, order, with)
        return (with or "") .. ROW_COLS .. ids .. ROW_JOINS .. order .. " LIMIT " .. SCOPE_MAX
    end

    -- the item and what is in it
    local ITEM_SQL = scopeSql(
        "SELECT ? AS id UNION SELECT x.id FROM containers k JOIN items x ON x.container_id = k.id"
            .. " WHERE k.owner_item_id = ?",
        "ORDER BY i.id <> ?, i.slot"
    )
    local CONTAINER_SQL = scopeSql("SELECT id FROM items WHERE container_id = ?", "ORDER BY i.slot")
    local VEHICLE_SQL = scopeSql(
        "SELECT x.id FROM containers k JOIN items x ON x.container_id = k.id"
            .. " WHERE k.owner_vehicle_id = ? AND k.kind IN ('vehicle', 'glovebox')",
        "ORDER BY c.kind DESC, i.slot"
    )
    -- everything a character holds: hands and gear, the inventory, the contents of a worn or held bag or box, and
    -- one level deeper (a box carried in the inventory or a bag)
    local PLAYER_SQL = scopeSql(
        "SELECT id FROM h UNION ALL SELECT x.id FROM items x JOIN c1 ON x.container_id = c1.id"
            .. " UNION ALL SELECT x.id FROM items x JOIN c2 ON x.container_id = c2.id",
        "ORDER BY i.holder_char_id IS NULL, i.container_id, i.slot, i.id",
        "WITH h AS (SELECT id FROM items WHERE holder_char_id = ?),"
            .. " c1 AS (SELECT id FROM containers WHERE owner_char_id = ? AND kind = 'inventory'"
            .. " UNION SELECT k.id FROM containers k JOIN h ON k.owner_item_id = h.id),"
            .. " c2 AS (SELECT k.id FROM c1 JOIN items x ON x.container_id = c1.id"
            .. " JOIN containers k ON k.owner_item_id = x.id) "
    )
    -- /itemfind's where words, as the Economy tab's columns
    local WHERE_SQL = {
        world = "x.x IS NOT NULL",
        loot = "x.x IS NOT NULL AND x.loot_spawn_id IS NOT NULL",
        inv = "k.kind = 'inventory'",
        bag = "k.kind = 'bag'",
        box = "k.kind = 'safebox'",
        veh = "k.kind IN ('vehicle', 'glovebox')",
        supply = "k.kind = 'supply'",
        carried = "x.holder_char_id IS NOT NULL",
    }
    local function typeSql(where)
        local ids = "SELECT x.id FROM items x LEFT JOIN containers k ON k.id = x.container_id WHERE x.type_uname = ?"
        if where then
            ids = ids .. " AND " .. WHERE_SQL[where]
        end
        return scopeSql(ids, "ORDER BY i.id DESC")
    end
    -- numbers formatted into the SQL: the position is the caller's, read on the server
    local function nearSql(x, y, interior, dimension)
        local ids = "SELECT p.item_id AS id FROM world_items_pos p JOIN items x ON x.id = p.item_id WHERE "
            .. spatial.bounds(x, y, NEAR_RADIUS)
            .. string.format(
                " AND ST_Distance(p.pos, POINT(%.3f, %.3f)) <= %d AND IFNULL(x.interior, 0) = %d"
                    .. " AND IFNULL(x.dimension, 0) = %d",
                x,
                y,
                NEAR_RADIUS,
                interior,
                dimension
            )
        return scopeSql(ids, string.format("ORDER BY POW(i.x - %.3f, 2) + POW(i.y - %.3f, 2)", x, y))
    end

    local function toRow(r, lvl)
        local id = num(r.id)
        local hp, data, live = num(r.hp), dbv(r.data), false
        if dbv(r.holder_kind) then
            local l = liveItem(id)
            if l then
                hp, data, live = tonumber(l.hp) or hp, l.data, true
            end
        end
        return {
            id = id,
            uname = r.uname,
            hp = hp,
            kind = rowKind(r),
            where = whereText(r),
            slot = num(r.slot),
            containerId = num(r.container_id),
            own = num(r.own),
            sum = catalog.dataSummary(I.def(r.uname), data, lvl),
            live = live,
        }
    end

    local function sendScope(p, scope, rows, meta)
        if isElement(p) then
            triggerClientEvent(p, "staffItemScopeShown", p, scope, rows, meta)
        end
    end

    local function scopeError(p, scope, text)
        sendScope(p, scope, {}, { total = 0, truncated = false, error = text })
    end

    local function runScope(p, lvl, scope, sql, params)
        db.query(sql, params, function(found)
            if not isElement(p) then
                return
            end
            if found == false then
                return scopeError(p, scope, "Database error.")
            end
            local rows, total = {}, 0
            for i, r in ipairs(found) do
                rows[i] = toRow(r, lvl)
                total = num(r.total) or total
            end
            local meta = { total = total, truncated = total > #rows }
            if #rows == 0 then
                meta.error = "Nothing found."
            end
            sendScope(p, scope, rows, meta)
        end)
    end

    -- "t:Type [where]" -> uname, where | nil, error text
    local function resolveType(p, query)
        local where
        local head, last = query:match("^(.-)%s+(%S+)$")
        if head and head ~= "" and WHERE_SQL[last:lower()] then
            query, where = head, last:lower()
        end
        local res = resolve.resolve(query, I.catalog(ctx.lang(p)))
        if res.best then
            return res.best, where
        end
        local names = {}
        for i, c in ipairs(res.candidates or {}) do
            names[i] = c.uname
        end
        local text = tostring(res.error or "No such item type")
        if #names > 0 then
            text = text .. ": " .. table.concat(names, ", ")
        end
        return nil, text
    end

    -- The same for a chat command: cb(uname, where) once the type is certain. A query matching several types asks
    -- in the staff list (I.chooseType) and goes on with the pick; no match and a closed list answer in chat.
    local function askType(p, command, query, cb)
        local where
        local head, last = query:match("^(.-)%s+(%S+)$")
        if head and head ~= "" and WHERE_SQL[last:lower()] then
            query, where = head, last:lower()
        end
        local ask = {
            command = command,
            query = query,
            allowed = function()
                return isElement(p) and ctx.level(p) >= 1
            end,
        }
        I.chooseType(p, ask, function(uname)
            cb(uname, where)
        end)
    end

    local function requestScope(p, lvl, text)
        text = trim(text)
        local scope = { kind = "none", key = text, label = "" }
        if text == "" then
            return scopeError(p, scope, "Type an item id, a player, c:ID, v:ID, t:Type or near.")
        end
        if text:lower() == "near" then
            local x, y = getElementPosition(p)
            scope.kind, scope.label = "near", string.format("World items within %d m", NEAR_RADIUS)
            return runScope(p, lvl, scope, nearSql(x, y, getElementInterior(p), getElementDimension(p)), {})
        end
        local id = text:match("^#?(%d+)$")
        if id then
            id = isId(id)
            if not id then
                return scopeError(p, scope, "Not an item id.")
            end
            scope.kind, scope.label = "item", string.format("Item #%d and what it holds", id)
            return runScope(p, lvl, scope, ITEM_SQL, { id, id, id })
        end
        local prefix, rest = text:match("^(%a+):%s*(.+)$")
        prefix = prefix and prefix:lower()
        if prefix == "c" or prefix == "v" then
            local n = isId(rest)
            if not n then
                return scopeError(p, scope, "Not an id: " .. rest)
            end
            if prefix == "c" then
                scope.kind, scope.label = "container", "Container c:" .. n
                return runScope(p, lvl, scope, CONTAINER_SQL, { n })
            end
            scope.kind, scope.label = "vehicle", string.format("Vehicle #%d trunk and glovebox", n)
            return runScope(p, lvl, scope, VEHICLE_SQL, { n })
        end
        if prefix == "t" then
            scope.kind = "type"
            local uname, where = resolveType(p, rest)
            if not uname then
                scope.label = rest
                return scopeError(p, scope, where)
            end
            scope.label = uname .. (where and (" (" .. where .. ")") or "")
            return runScope(p, lvl, scope, typeSql(where), { uname })
        end
        scope.kind = "player"
        findCharacter(p, text, function(cid, name)
            if not isElement(p) then
                return
            end
            if not cid then
                return scopeError(p, scope, name)
            end
            scope.label = string.format("%s (char %d)", name, cid)
            runScope(p, lvl, scope, PLAYER_SQL, { cid, cid })
        end)
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Inspect: one item in full (staffItemInspectRequested, /item, goto and open)

    local DETAIL_SQL = "SELECT i.id, i.type_uname AS uname, i.hitpoints AS hp, i.data, i.x, i.y, i.z, i.interior,"
        .. " i.dimension, i.container_id, i.slot, i.holder_char_id, i.holder_kind, i.loot_spawn_id, i.loot_zone,"
        .. " i.despawn_at, i.created_at, i.updated_at, oc.id AS own, oc.size AS own_size, oc.kind AS own_kind,"
        .. " (SELECT COUNT(*) FROM items x WHERE x.container_id = oc.id) AS own_count,"
        .. " (SELECT COALESCE(SUM(t.size), 0) FROM items x JOIN item_types t ON t.uname = x.type_uname"
        .. " WHERE x.container_id = oc.id) AS own_used, a.name AS holder_name, ch.account_id AS holder_account"
        .. " FROM items i LEFT JOIN containers oc ON oc.owner_item_id = i.id"
        .. " LEFT JOIN characters ch ON ch.id = i.holder_char_id LEFT JOIN accounts a ON a.id = ch.account_id"
        .. " WHERE i.id = ?"
    -- the containers around an item, innermost first, each with what owns it (up to 8 levels)
    local CHAIN_SQL = "WITH RECURSIVE up (depth, cid) AS (SELECT 0, CAST(? AS INT) UNION ALL"
        .. " SELECT up.depth + 1, o.container_id FROM up JOIN containers k ON k.id = up.cid"
        .. " JOIN items o ON o.id = k.owner_item_id WHERE o.container_id IS NOT NULL AND up.depth < 8)"
        .. " SELECT up.depth, k.id, k.kind, k.size, k.owner_char_id, k.owner_vehicle_id, k.owner_item_id,"
        .. " o.type_uname AS owner_uname, o.container_id AS owner_container, o.holder_char_id, o.holder_kind,"
        .. " o.x, o.y, o.z, o.interior, o.dimension, ch.id AS char_id, a.name AS char_name,"
        .. " ch.account_id AS char_account FROM up JOIN containers k ON k.id = up.cid"
        .. " LEFT JOIN items o ON o.id = k.owner_item_id"
        .. " LEFT JOIN characters ch ON ch.id = COALESCE(k.owner_char_id, o.holder_char_id)"
        .. " LEFT JOIN accounts a ON a.id = ch.account_id ORDER BY up.depth"

    -- cb(info) with info = { row, chain }, nil when there is no such item, false on a database error
    local function loadInfo(id, cb)
        db.one(DETAIL_SQL, { id }, function(row)
            if not row then
                return cb(row)
            end
            if not num(row.container_id) then
                return cb({ row = row, chain = {} })
            end
            db.query(CHAIN_SQL, { num(row.container_id) }, function(chain)
                cb({ row = row, chain = chain or {} })
            end)
        end)
    end

    local function posOf(r)
        return {
            x = num(r.x),
            y = num(r.y) or 0,
            z = num(r.z) or 0,
            interior = num(r.interior) or 0,
            dimension = num(r.dimension) or 0,
        }
    end

    local function elementPos(e)
        local x, y, z = getElementPosition(e)
        return { x = x, y = y, z = z, interior = getElementInterior(e), dimension = getElementDimension(e) }
    end

    -- What an item's location comes down to: the chain texts, the root owner (charId, name, account, online,
    -- player | vehicleId, vehicle), a position (an online holder's or a spawned vehicle's where it is now) and the
    -- container it sits in (parentKind, parentSize, parentVehicle).
    local function rootOf(info)
        local row, out = info.row, { chain = {} }
        if num(row.x) then
            out.pos = posOf(row)
            out.chain[1] = string.format("in the world at %.1f, %.1f, %.1f", out.pos.x, out.pos.y, out.pos.z)
        elseif num(row.holder_char_id) then
            out.charId, out.name, out.account = num(row.holder_char_id), dbv(row.holder_name), num(row.holder_account)
            out.chain[1] = (dbv(row.holder_kind) or "held") .. " by " .. (out.name or ("char " .. out.charId))
        end
        for i, k in ipairs(info.chain) do
            local kind = dbv(k.kind)
            local text = string.format("c:%d %s", num(k.id), CKIND[kind] or tostring(kind))
            if dbv(k.owner_uname) then
                text = text .. string.format(" of %s #%d", tostring(k.owner_uname), num(k.owner_item_id))
            end
            out.chain[#out.chain + 1] = text
            if i == 1 then
                out.parentKind, out.parentSize, out.parentVehicle = kind, num(k.size), num(k.owner_vehicle_id)
            end
            if i == #info.chain then
                if num(k.char_id) then
                    out.charId, out.name, out.account = num(k.char_id), dbv(k.char_name), num(k.char_account)
                    local how = num(k.owner_char_id) and "inventory of " or ((dbv(k.holder_kind) or "held") .. " by ")
                    out.chain[#out.chain + 1] = how .. (out.name or ("char " .. out.charId))
                elseif num(k.owner_vehicle_id) then
                    out.vehicleId = num(k.owner_vehicle_id)
                    out.chain[#out.chain + 1] = "vehicle #" .. out.vehicleId
                elseif num(k.x) then
                    out.pos = posOf(k)
                    out.chain[#out.chain + 1] = string.format(
                        "%s #%d in the world at %.1f, %.1f, %.1f",
                        tostring(k.owner_uname),
                        num(k.owner_item_id),
                        out.pos.x,
                        out.pos.y,
                        out.pos.z
                    )
                elseif num(k.owner_container) then
                    out.chain[#out.chain + 1] = "... (nested deeper)"
                else
                    out.chain[#out.chain + 1] = "no owner (a supply container)"
                end
            end
        end
        if out.charId then
            local pl = exports.character:getPlayerByCharacterId(out.charId)
            out.online = isElement(pl)
            if out.online then
                out.player, out.pos = pl, elementPos(pl)
            end
        elseif out.vehicleId then
            local v = resourceUp("vehicles") and exports.vehicles:getVehicleById(out.vehicleId) or nil
            if isElement(v) then
                out.vehicle, out.pos = v, elementPos(v)
            end
        end
        return out
    end

    local function buildDetail(info, root, lvl)
        local row = info.row
        local id = num(row.id)
        local def = I.def(row.uname)
        local hp, data, live = num(row.hp), decodeData(row.data), false
        if dbv(row.holder_kind) then
            local l = liveItem(id)
            if l then
                hp, data, live = tonumber(l.hp) or hp, l.data, true
            end
        end
        local values = nil
        if def then
            local v = contents.decode(def, I.contentsCtx(def), data)
            values = next(v) ~= nil and v or nil
        end
        local where = whereText({
            x = row.x,
            y = row.y,
            z = row.z,
            interior = row.interior,
            dimension = row.dimension,
            container_id = row.container_id,
            ckind = root.parentKind,
            veh_id = root.parentVehicle,
            holder_char_id = row.holder_char_id,
            holder_kind = row.holder_kind,
            owner_name = root.name,
        })
        local restricted = catalog.restricted(def, lootLimits())
        return {
            id = id,
            uname = row.uname,
            hp = hp,
            maxHp = def and tonumber(def.maxHitpoints) or nil,
            kind = rowKind(row),
            where = where,
            slot = num(row.slot),
            containerId = num(row.container_id),
            chain = root.chain,
            holder = root.charId and {
                charId = root.charId,
                name = root.name or ("char " .. root.charId),
                online = root.online == true,
            } or nil,
            pos = root.pos,
            data = data and catalog.maskData(data, lvl) or nil,
            values = values,
            live = live,
            own = num(row.own) and {
                containerId = num(row.own),
                size = num(row.own_size),
                used = num(row.own_used) or 0,
                count = num(row.own_count) or 0,
            } or nil,
            created = tostring(dbv(row.created_at) or ""),
            updated = tostring(dbv(row.updated_at) or ""),
            loot = num(row.loot_spawn_id) and { spawnId = num(row.loot_spawn_id), zone = dbv(row.loot_zone) } or nil,
            despawn = dbv(row.despawn_at) and tostring(row.despawn_at) or nil,
            restricted = restricted == true,
        }
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Actions (staffItemActionIssued and the /itemdel, /itemhp, /itemmove commands)

    local ACTION = {
        hp = "item_edit",
        contents = "item_edit",
        raw = "item_edit",
        move = "item_move",
        delete = "item_delete",
        ["goto"] = "item_goto",
        open = "item_open",
    }
    local MOVE_TO = { feet = true, hands = true, inv = true, c = true, player = true }

    local function answer(p, text, bad)
        I.answer(p, text, bad)
    end

    local function refused(p, sub, code, text, itemId)
        ctx.event(p, ACTION[sub], nil, nil, nil, { ok = false, code = code, item_id = itemId })
        answer(p, text, true)
    end

    -- Every item and its root owner character (in hand or gear, inventory, or a bag or box they hold at any depth).
    local ROOTS_SQL = "WITH RECURSIVE up (item_id, depth, cid, hchar) AS ("
        .. "SELECT i.id, 0, i.container_id, i.holder_char_id FROM JSON_TABLE(?, '$[*]' COLUMNS (id INT PATH '$')) j"
        .. " JOIN items i ON i.id = j.id"
        .. " UNION ALL SELECT up.item_id, up.depth + 1, o.container_id, COALESCE(k.owner_char_id, o.holder_char_id)"
        .. " FROM up JOIN containers k ON k.id = up.cid LEFT JOIN items o ON o.id = k.owner_item_id"
        .. " WHERE up.depth < 8),"
        .. " r AS (SELECT item_id, MAX(hchar) AS root_char FROM up GROUP BY item_id)"
        .. " SELECT i.id, i.type_uname AS uname, i.hitpoints AS hp, i.data, i.x, i.y, i.z, i.interior, i.dimension,"
        .. " i.container_id, i.holder_char_id, i.holder_kind, c.kind AS ckind, c.owner_vehicle_id AS veh_id,"
        .. " r.root_char, a.name AS owner_name, ch.account_id AS owner_account"
        .. " FROM r JOIN items i ON i.id = r.item_id LEFT JOIN containers c ON c.id = i.container_id"
        .. " LEFT JOIN characters ch ON ch.id = r.root_char LEFT JOIN accounts a ON a.id = ch.account_id"

    -- cb(allowed rows, refused count): rows whose root owner character the caller outranks (or with none)
    local function checkOwners(p, lvl, rows, cb)
        local verdict, chars = {}, {}
        for _, r in ipairs(rows) do
            local c = num(r.root_char)
            if c and verdict[c] == nil then
                verdict[c] = "?"
                chars[#chars + 1] = c
            end
        end
        local pending = #chars
        local function finish()
            local ok, refusedCount = {}, 0
            for _, r in ipairs(rows) do
                local c = num(r.root_char)
                if not c or verdict[c] == true then
                    ok[#ok + 1] = r
                else
                    refusedCount = refusedCount + 1
                end
            end
            cb(ok, refusedCount)
        end
        if pending == 0 then
            return finish()
        end
        for _, c in ipairs(chars) do
            I.outranksOwner(p, lvl, c, function(allowed)
                verdict[c] = allowed == true
                pending = pending - 1
                if pending == 0 then
                    finish()
                end
            end)
        end
    end

    -- runs step(item, next) over the list one after the other, then finish(); next(true) skips the rest (items
    -- stopped answering: 60 items would otherwise each wait out their timeout)
    local function each(list, step, finish)
        local i = 0
        local function nextOne(stop)
            i = stop and #list + 1 or i + 1
            if i > #list then
                return finish()
            end
            step(list[i], nextOne)
        end
        nextOne()
    end

    local function itemsGone(code)
        return code == "TIMEOUT" or code == "ITEMS_DOWN"
    end

    -- "Edited 3 items; #12: the container is full" (notes = earlier refusals)
    local function report(p, verb, done, fails, notes)
        local parts = {}
        for _, n in ipairs(notes or {}) do
            parts[#parts + 1] = n
        end
        for _, f in ipairs(fails) do
            parts[#parts + 1] = f
        end
        local text = done > 0 and string.format("%s %d item%s", verb, done, done == 1 and "" or "s")
            or string.format("Nothing %s", verb:lower())
        if #parts > 0 then
            text = text .. "; " .. table.concat(parts, "; ")
        end
        answer(p, catalog.cut(text, CHAT_MAX), done == 0)
    end

    -- The data keys a type's contents fields write (fuel is kept as mag/reserve), cleared before the new values go
    -- over the current data so a value the form emptied (ammoItem of an empty gun) does not linger.
    local FIELD_DATA_KEYS = { fuel = { "mag", "reserve" } }
    local function mergeContents(current, encoded, fields)
        local out = {}
        for k, v in pairs(type(current) == "table" and current or {}) do
            out[k] = v
        end
        for _, f in ipairs(fields) do
            for _, k in ipairs(FIELD_DATA_KEYS[f.key] or { f.key }) do
                out[k] = nil
            end
        end
        for k, v in pairs(encoded or {}) do
            out[k] = v
        end
        return out
    end

    -- the patch for one item: patch, change (for the details) or nil, reason
    local function buildPatch(sub, r, args)
        local def = I.def(r.uname)
        if not def then
            return nil, nil, "unknown type " .. tostring(r.uname)
        end
        if sub == "hp" then
            local max = math.max(1, math.floor(tonumber(def.maxHitpoints) or 1))
            local hp = math.max(1, math.min(max, math.floor(args.hp)))
            return { hp = hp }, { hp = { num(r.hp) or 0, hp } }
        end
        if sub == "raw" then
            local data = args.data
            return { data = next(data) ~= nil and data or false }, { keys = sortedKeys(data), raw = true }
        end
        local cctx = I.contentsCtx(def)
        local fields = contents.fields(def, cctx)
        if #fields == 0 then
            return nil, nil, def.uname .. " has no contents"
        end
        local text, err = contents.encode(def, args.values, cctx)
        if err then
            return nil, nil, tostring(err)
        end
        local encoded = text and decodeData(text) or {}
        local current = decodeData(r.data)
        if dbv(r.holder_kind) then
            local l = liveItem(num(r.id))
            if l then
                current = l.data
            end
        end
        local merged = mergeContents(current, encoded, fields)
        return { data = next(merged) ~= nil and merged or false }, { keys = sortedKeys(encoded) }
    end

    local function doEdit(p, sub, rows, args, notes)
        local done, fails, lines = 0, {}, {}
        each(rows, function(r, nextOne)
            local id = num(r.id)
            local patch, change, err = buildPatch(sub, r, args)
            if not patch then
                fails[#fails + 1] = string.format("#%d: %s", id, err)
                ctx.event(p, "item_edit", nil, nil, nil, { ok = false, code = "BAD_VALUES", item_id = id })
                return nextOne()
            end
            I.call("staffEditItem", function(ok, code)
                if ok then
                    done = done + 1
                    local details = catalog.details.edit(id, r.uname, change)
                    lines[#lines + 1] = details
                    ctx.log(p, "item_edit", dbv(r.owner_name), num(r.owner_account), details, { item_id = id })
                else
                    fails[#fails + 1] = string.format("#%d: %s", id, why(code))
                    ctx.event(p, "item_edit", nil, nil, nil, { ok = false, code = tostring(code), item_id = id })
                end
                nextOne(itemsGone(code))
            end, p, id, patch)
        end, function()
            if not isElement(p) then
                return
            end
            report(p, "Edited", done, fails, notes)
            if #lines > 0 then
                discord(string.format(":pencil2: **%s** edited %s", ctx.name(p), table.concat(lines, "; ")))
            end
        end)
    end

    -- The destinations of a move, rebuilt here from the caller: dests[i] for rows[i], a label for the details and
    -- the player whose inventory it goes into. nil, reason when it cannot be.
    local function moveDests(p, lvl, n, args)
        local to = args.to
        -- "feet" while spectating: the watched player's (the caller is parked frozen and invisible elsewhere);
        -- hands and inv stay the caller's own
        local at = to == "feet" and I.spectated(p) or p
        local x, y, z = getElementPosition(at)
        local _, _, rz = getElementRotation(at)
        local interior, dimension = getElementInterior(at), getElementDimension(at)
        local dests = {}
        if to == "feet" then
            if interior > (I.INTERIOR_MAX or 127) then
                return nil, string.format("Items cannot lie in interior %d (0-127 only).", interior)
            end
            local spots = {}
            if n == 1 then
                local sx, sy, sz, srz = expr.calculateSpawnPosition(x, y, z, rz)
                spots[1] = { x = sx, y = sy, z = sz, rz = srz }
            else
                spots = expr.ring(n, x, y, z, rz)
            end
            for i, s in ipairs(spots) do
                dests[i] =
                    { kind = "world", x = s.x, y = s.y, z = s.z, rz = s.rz, interior = interior, dimension = dimension }
            end
            return dests, { kind = "feet" }
        end
        if to == "hands" then
            if n > 1 then
                return nil, "Only one item fits in your hands."
            end
            dests[1] = { kind = "held", player = p }
            return dests, { kind = "hands" }
        end
        local cid, label, target
        if to == "inv" then
            cid = isId(exports.character:getInventoryContainerId(p))
            if not cid then
                return nil, "You have no character inventory."
            end
            label = { kind = "inv", id = cid }
        elseif to == "c" then
            cid = isId(args.id)
            if not cid then
                return nil, "Give the container id (c:ID)."
            end
            label = { kind = "c", id = cid }
        elseif to == "player" then
            local entry, code = ctx.findEntry(p, args.player)
            if not entry then
                return nil,
                    code == "AMBIGUOUS" and "That name matches more than one player; type more of it." or string.format(
                        "No player named '%s' is online.",
                        tostring(args.player)
                    )
            end
            target = entry.player
            if not ctx.logic.outranks(lvl, ctx.level(target), target == p) then
                return nil, string.format("%s is staff of your level or higher.", entry.name)
            end
            cid = isId(exports.character:getInventoryContainerId(target))
            if not cid then
                return nil, entry.name .. " has no character inventory."
            end
            label = { kind = "inv", id = cid }
        end
        for i = 1, n do
            dests[i] = { kind = "container", containerId = cid }
        end
        return dests, label, target
    end

    local function doMove(p, lvl, rows, args, notes)
        local dests, label, target = moveDests(p, lvl, #rows, args)
        if not dests then
            return refused(p, "move", "BAD_DEST", label)
        end
        local done, fails, lines, at = 0, {}, {}, 0
        each(rows, function(r, nextOne)
            at = at + 1
            local id = num(r.id)
            I.call("staffMoveItem", function(ok, code)
                if ok then
                    done = done + 1
                    local details = catalog.details.move(id, r.uname, locText(r), label)
                    lines[#lines + 1] = details
                    local who, account = dbv(r.owner_name), num(r.owner_account)
                    if not who and isElement(target) then
                        who, account = getPlayerName(target), ctx.accountId(target)
                    end
                    ctx.log(p, "item_move", who, account, details, { item_id = id })
                else
                    fails[#fails + 1] = string.format("#%d: %s", id, why(code))
                    ctx.event(p, "item_move", nil, nil, nil, { ok = false, code = tostring(code), item_id = id })
                end
                nextOne(itemsGone(code))
            end, p, id, dests[at])
        end, function()
            if not isElement(p) then
                return
            end
            report(p, "Moved", done, fails, notes)
            if #lines > 0 then
                discord(string.format(":package: **%s** moved %s", ctx.name(p), table.concat(lines, "; ")))
            end
        end)
    end

    local function doDelete(p, rows, args, notes)
        local withContents = args.withContents == true
        local ids, byId = {}, {}
        for i, r in ipairs(rows) do
            ids[i] = num(r.id)
            byId[ids[i]] = r
        end
        local typed = #rows > 1 or withContents
        local what = #rows == 1 and string.format("#%d %s (%s)", ids[1], typeName(rows[1].uname), whereText(rows[1]))
            or string.format("%d items", #rows)
        local body = string.format("Delete %s%s?", what, withContents and " and everything in it" or "")
        if typed then
            body = body .. "\nType DELETE to go ahead."
        end
        local style = typed and "input" or "msgbox"
        ctx.openDialog(p, "itemDelete", style, "Delete items", body, { "Delete", "Cancel" }, function(accepted, text)
            if not accepted or not isElement(p) then
                return
            end
            local lvl = ctx.level(p)
            if lvl < 3 or not I.canEdit(p, lvl) then
                return
            end
            if typed and text ~= "DELETE" then
                return answer(p, "Not deleted: type DELETE to confirm.", true)
            end
            I.call("staffDestroyItems", function(_, code, payload)
                if not isElement(p) then
                    return
                end
                payload = type(payload) == "table" and payload or {}
                local done, fails, gone = 0, {}, {}
                for _, d in ipairs(type(payload.destroyed) == "table" and payload.destroyed or {}) do
                    local id = tonumber(d.id)
                    local r = id and byId[id]
                    if r then
                        done = done + 1
                        gone[#gone + 1] = { id = id, uname = r.uname }
                        local details = catalog.details.delete({ { id = id, uname = r.uname } }, withContents)
                        ctx.log(p, "item_delete", dbv(r.owner_name), num(r.owner_account), details, { item_id = id })
                    end
                end
                for _, f in ipairs(type(payload.failed) == "table" and payload.failed or {}) do
                    fails[#fails + 1] = string.format("#%s: %s", tostring(f.id), why(f.code))
                    ctx.event(p, "item_delete", nil, nil, nil, { ok = false, code = f.code, item_id = tonumber(f.id) })
                end
                if done == 0 and #fails == 0 then
                    fails[1] = why(code)
                    ctx.event(p, "item_delete", nil, nil, nil, { ok = false, code = tostring(code) })
                end
                report(p, "Deleted", done, fails, notes)
                if done > 0 then
                    discord(
                        string.format(
                            ":wastebasket: **%s** deleted %s",
                            ctx.name(p),
                            catalog.details.delete(gone, withContents)
                        )
                    )
                end
            end, p, ids, withContents)
        end)
    end

    local function confirmRaw(p, rows, args, notes)
        local r = rows[1]
        local body = string.format(
            "Replace the data of #%d %s with the JSON typed (%d bytes)?",
            num(r.id),
            typeName(r.uname),
            #args.json
        )
        ctx.openDialog(p, "itemRaw", "msgbox", "Raw data", body, { "Replace", "Cancel" }, function(accepted)
            if not accepted or not isElement(p) then
                return
            end
            local lvl = ctx.level(p)
            if lvl < 5 or not I.canEdit(p, lvl) then
                return
            end
            doEdit(p, "raw", { r }, args, notes)
        end)
    end

    local function teleportTo(p, pos)
        ctx.teleportGrace(p)
        if getPedOccupiedVehicle(p) then
            removePedFromVehicle(p)
        end
        setElementInterior(p, pos.interior or 0)
        setElementDimension(p, pos.dimension or 0)
        setElementPosition(p, pos.x, pos.y, pos.z)
    end

    local function doGoto(p, info, root)
        local row = info.row
        local id = num(row.id)
        if root.player == p then
            return refused(p, "goto", "SELF", string.format("#%d is on you.", id), id)
        end
        if not root.pos then
            local text = "That item has no position to go to."
            if root.charId and not root.online then
                text = string.format("%s is offline; #%d has no position now.", root.name or "Its holder", id)
            elseif root.vehicleId then
                text = string.format("Vehicle #%d is not in the world.", root.vehicleId)
            end
            return refused(p, "goto", "NO_POSITION", text, id)
        end
        local x, y, z = getElementPosition(p)
        local from = string.format("%.1f,%.1f,%.1f i%d d%d", x, y, z, getElementInterior(p), getElementDimension(p))
        local dest = { x = root.pos.x, y = root.pos.y, z = root.pos.z + 1, interior = root.pos.interior }
        dest.dimension = root.pos.dimension
        if root.player then
            dest.x, dest.z = dest.x + 1, root.pos.z + 0.5
        elseif root.vehicle then
            dest.z = root.pos.z + 2
        end
        teleportTo(p, dest)
        local details = catalog.cut(string.format("#%d %s from %s", id, tostring(row.uname), from))
        ctx.log(p, "item_goto", root.name, root.account, details, { item_id = id })
        answer(p, string.format("Teleported to #%d %s (%s)", id, typeName(row.uname), root.chain[#root.chain] or ""))
    end

    -- Opens the item's own container, else the one it is in, as a side container beside the caller (the supply
    -- crate path: reach is 4 m from where the caller stands). A character's inventory is not opened this way.
    local function doOpen(p, info, root)
        local row = info.row
        local id = num(row.id)
        local cid, kind, size, title
        if num(row.own) then
            cid, kind, size = num(row.own), dbv(row.own_kind), num(row.own_size)
            title = string.format("%s #%d", typeName(row.uname), id)
        elseif num(row.container_id) then
            cid, kind, size = num(row.container_id), root.parentKind, root.parentSize
            title = string.format("Container c:%d", cid)
        else
            return refused(p, "open", "NO_CONTAINER", string.format("#%d is no container and is in none.", id), id)
        end
        if kind == "inventory" then
            return refused(
                p,
                "open",
                "INVENTORY",
                "A character's inventory cannot be opened as a side container; use the Inspector's Move or Delete.",
                id
            )
        end
        if not exports.character:getCharacterId(p) then
            return refused(p, "open", "NO_CHARACTER", "You need a character in the world to open a container.", id)
        end
        local x, y, z = getElementPosition(p)
        local opened = false
        if itemsUp() then
            local ok, res = pcall(function()
                return exports.items:openSupplyContainer(p, cid, title, size or 8, x, y, z)
            end)
            opened = ok and res == true
        end
        if not opened then
            return refused(p, "open", "OPEN_FAILED", "The container could not be opened.", id)
        end
        local details = catalog.cut(string.format("c:%d of #%d %s", cid, id, tostring(row.uname)))
        ctx.log(p, "item_open", root.name, root.account, details, { item_id = id })
        answer(p, string.format("Opened %s (stay within 4 m of where you stand)", title))
    end

    -- Sanitised arguments of a sub-action, or nil and a reason.
    local function cleanArgs(sub, args, lvl)
        args = type(args) == "table" and args or {}
        if sub == "hp" then
            local hp = tonumber(args.hp)
            if not hp or hp ~= hp or hp < 1 or hp > 32767 then
                return nil, "Give a condition of 1 or more."
            end
            return { hp = hp }
        end
        if sub == "contents" then
            if type(args.values) ~= "table" then
                return nil, "No contents given."
            end
            local values, n = {}, 0
            for k, v in pairs(args.values) do
                n = n + 1
                if n > 16 or type(k) ~= "string" or #k > 16 then
                    return nil, "Bad contents fields."
                end
                if type(v) == "number" then
                    values[k] = v
                elseif type(v) == "string" then
                    values[k] = v:sub(1, 32)
                end
            end
            return { values = values }
        end
        if sub == "raw" then
            if lvl < 5 then
                return nil, "Raw data needs level 5.", "LEVEL"
            end
            local json = type(args.json) == "string" and trim(args.json, RAW_MAX + 1) or ""
            if #json > RAW_MAX then
                return nil, string.format("Raw data is limited to %d characters.", RAW_MAX)
            end
            -- an object, also as MTA's toJSON writes one ("[ { ... } ]")
            local data = (json:sub(1, 1) == "{" or json:match("^%[%s*{")) and decodeData(json) or nil
            if type(data) ~= "table" or #data > 0 then
                return nil, "Raw data must be a JSON object ({...})."
            end
            return { data = data, json = json }
        end
        if sub == "move" then
            local to = tostring(args.to or ""):lower()
            if not MOVE_TO[to] then
                return nil, "Move to feet, hands, inv, c:ID or a player."
            end
            return { to = to, id = isId(args.id), player = trim(args.player, 24) }
        end
        if sub == "delete" then
            return { withContents = args.withContents == true }
        end
        return {}
    end

    -- The one path of every item action: level and duty, the sub-action's own checks, the items as they are now,
    -- the owners the caller must outrank, the confirmation, then the export.
    local function runAction(p, lvl, ids, sub, args)
        if not ACTION[sub] then
            return
        end
        if not I.canEdit(p, lvl) then
            return ctx.event(p, ACTION[sub], nil, nil, nil, { ok = false, code = "NOT_ALLOWED" })
        end
        local clean, reason, code = cleanArgs(sub, args, lvl)
        if not clean then
            return refused(p, sub, code or "BAD_ARGS", reason)
        end
        if #ids == 0 then
            return answer(p, "Pick an item first.", true)
        end
        if sub == "goto" or sub == "open" then
            return loadInfo(ids[1], function(info)
                if not isElement(p) then
                    return
                end
                if not info then
                    local text = info == false and "Database error." or string.format("No item #%d.", ids[1])
                    return refused(p, sub, info == false and "DB_ERROR" or "NOT_FOUND", text, ids[1])
                end
                local root = rootOf(info)
                if sub == "goto" then
                    return doGoto(p, info, root)
                end
                -- what a character carries opens only for someone who outranks them, as editing it does
                I.outranksOwner(p, lvl, root.charId, function(allowed)
                    if not isElement(p) then
                        return
                    end
                    if not allowed then
                        local text = "That belongs to staff of your level or higher."
                        return refused(p, sub, "OUTRANKED", text, ids[1])
                    end
                    doOpen(p, info, root)
                end)
            end)
        end
        db.query(ROOTS_SQL, { "[" .. table.concat(ids, ",") .. "]" }, function(rows)
            if not isElement(p) then
                return
            end
            if rows == false then
                return refused(p, sub, "DB_ERROR", "Database error.")
            end
            local notes = {}
            if #rows < #ids then
                notes[#notes + 1] = string.format("%d not found", #ids - #rows)
            end
            if #rows == 0 then
                local none = #ids == 1 and string.format("No item #%d.", ids[1]) or "None found."
                return refused(p, sub, "NOT_FOUND", none)
            end
            checkOwners(p, lvl, rows, function(allowed, refusedCount)
                if not isElement(p) then
                    return
                end
                if refusedCount > 0 then
                    notes[#notes + 1] =
                        string.format("%d held by staff of your level or higher (left alone)", refusedCount)
                    ctx.event(p, ACTION[sub], nil, nil, nil, { ok = false, code = "OUTRANKED", count = refusedCount })
                end
                if #allowed == 0 then
                    return answer(p, catalog.cut("Nothing done: " .. table.concat(notes, "; "), CHAT_MAX), true)
                end
                if sub == "delete" then
                    return doDelete(p, allowed, clean, notes)
                end
                if sub == "move" then
                    return doMove(p, lvl, allowed, clean, notes)
                end
                if sub == "raw" then
                    if #allowed > 1 then
                        return refused(p, sub, "BAD_ARGS", "Raw data goes on one item at a time.")
                    end
                    return confirmRaw(p, allowed, clean, notes)
                end
                doEdit(p, sub, allowed, clean, notes)
            end)
        end)
    end

    local function cleanIds(ids)
        local out, seen = {}, {}
        if type(ids) ~= "table" then
            ids = { ids }
        end
        for i = 1, math.min(#ids, IDS_MAX) do
            local id = isId(ids[i])
            if id and not seen[id] then
                seen[id] = true
                out[#out + 1] = id
            end
        end
        return out
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- History (staffItemHistoryRequested)

    local VERSION_COLS = "v.id, v.type_uname, v.hitpoints, v.data, v.x, v.y, v.z, v.interior, v.dimension,"
        .. " v.container_id, v.slot, v.holder_char_id, v.holder_kind, v.loot_spawn_id, v.created_at, v.row_start,"
        .. " v.row_end"
    local LOG_COLS = "at, kind, resource, account_id, character_id, item_id, data"
    -- the newest 500: an item in daily use passes that (each ammo flush is a version), and the timeline must end
    -- at what it is now (item_history marks a first version that is not the creation by its created_at)
    local ITEM_VERSIONS_SQL = "SELECT "
        .. VERSION_COLS
        .. " FROM items FOR SYSTEM_TIME ALL v WHERE v.id = ? ORDER BY v.row_start DESC LIMIT 500"
    local ITEM_LOG_SQL = "SELECT " .. LOG_COLS .. " FROM game_log WHERE item_id = ? ORDER BY at DESC LIMIT 300"
    -- every version, in the 14 days kept, of the items a character held or had in their inventory
    local CHAR_VERSIONS_SQL = "SELECT "
        .. VERSION_COLS
        .. " FROM (SELECT id FROM items FOR SYSTEM_TIME ALL WHERE holder_char_id = ?"
        .. " AND row_end > NOW() - INTERVAL 14 DAY UNION SELECT id FROM items FOR SYSTEM_TIME ALL"
        .. " WHERE container_id = (SELECT inventory_container_id FROM characters WHERE id = ?)"
        .. " AND row_end > NOW() - INTERVAL 14 DAY) s JOIN items FOR SYSTEM_TIME ALL v ON v.id = s.id"
        .. " ORDER BY v.row_start DESC LIMIT 500"
    local CHAR_LOG_SQL = "SELECT "
        .. LOG_COLS
        .. " FROM game_log WHERE character_id = ? AND item_id IS NOT NULL AND at > NOW() - INTERVAL 14 DAY"
        .. " ORDER BY at DESC LIMIT 300"
    local CONTAINER_VERSIONS_SQL = "SELECT "
        .. VERSION_COLS
        .. " FROM (SELECT DISTINCT id FROM items FOR SYSTEM_TIME ALL WHERE container_id = ?"
        .. " AND row_end > NOW() - INTERVAL 14 DAY) s JOIN items FOR SYSTEM_TIME ALL v ON v.id = s.id"
        .. " ORDER BY v.row_start DESC LIMIT 500"
    -- %s: a list of ids read from the database
    local ITEMS_LOG_SQL = "SELECT "
        .. LOG_COLS
        .. " FROM game_log WHERE item_id IN (%s) AND at > NOW() - INTERVAL 14 DAY ORDER BY at DESC LIMIT 300"
    local CHAR_NAMES_SQL = "SELECT ch.id, a.name FROM characters ch JOIN accounts a ON a.id = ch.account_id"
        .. " WHERE ch.id IN (%s)"
    local ACCOUNT_NAMES_SQL = "SELECT id, name FROM accounts WHERE id IN (%s)"
    local CONTAINER_NAMES_SQL = "SELECT k.id, k.kind, k.owner_vehicle_id, k.owner_item_id,"
        .. " o.type_uname AS owner_uname, a.name FROM containers k LEFT JOIN items o ON o.id = k.owner_item_id"
        .. " LEFT JOIN characters ch ON ch.id = COALESCE(k.owner_char_id, o.holder_char_id)"
        .. " LEFT JOIN accounts a ON a.id = ch.account_id WHERE k.id IN (%s)"

    local function idSet(set)
        local list = {}
        for id in pairs(set) do
            if #list >= HISTORY_IN_MAX then
                break
            end
            list[#list + 1] = math.floor(id)
        end
        return list
    end

    local function containerLabel(r)
        local kind = dbv(r.kind)
        local s = CKIND[kind] or tostring(kind)
        if num(r.owner_vehicle_id) then
            s = s .. " v" .. num(r.owner_vehicle_id)
        elseif dbv(r.owner_uname) then
            s = s .. string.format(" %s #%d", tostring(r.owner_uname), num(r.owner_item_id))
        end
        if dbv(r.name) then
            s = s .. " (" .. tostring(r.name) .. ")"
        end
        return s
    end

    -- names = { characters, accounts, containers } for the ids the versions and log rows mention; cb(names)
    local function loadNames(versions, logs, cb)
        local chars, accounts, containers = {}, {}, {}
        for _, v in ipairs(versions) do
            if num(v.holder_char_id) then
                chars[num(v.holder_char_id)] = true
            end
            if num(v.container_id) then
                containers[num(v.container_id)] = true
            end
        end
        for _, l in ipairs(logs) do
            if num(l.character_id) then
                chars[num(l.character_id)] = true
            end
            if num(l.account_id) then
                accounts[num(l.account_id)] = true
            end
        end
        local names = { characters = {}, accounts = {}, containers = {} }
        local jobs = {
            { CHAR_NAMES_SQL, idSet(chars), "characters" },
            { ACCOUNT_NAMES_SQL, idSet(accounts), "accounts" },
            { CONTAINER_NAMES_SQL, idSet(containers), "containers" },
        }
        local pending = 0
        for _, j in ipairs(jobs) do
            if #j[2] > 0 then
                pending = pending + 1
            end
        end
        if pending == 0 then
            return cb(names)
        end
        for _, j in ipairs(jobs) do
            if #j[2] > 0 then
                db.query(string.format(j[1], table.concat(j[2], ",")), {}, function(rows)
                    for _, r in ipairs(rows or {}) do
                        local id = num(r.id)
                        if id then
                            names[j[3]][id] = j[3] == "containers" and containerLabel(r) or tostring(r.name)
                        end
                    end
                    pending = pending - 1
                    if pending == 0 then
                        cb(names)
                    end
                end)
            end
        end
    end

    local function sendHistory(p, key, rows, meta)
        if isElement(p) then
            triggerClientEvent(p, "staffItemHistoryShown", p, key, rows, meta)
        end
    end

    -- versions and log rows of one or more items -> the timeline rows (ascending), the newest HISTORY_ROWS kept
    local function timelineRows(versions, logs, names, withIds)
        local vById, lById, order = {}, {}, {}
        local function slot(id)
            if not vById[id] then
                vById[id], lById[id] = {}, {}
                order[#order + 1] = id
            end
        end
        for _, v in ipairs(versions) do
            local id = num(v.id)
            slot(id)
            table.insert(vById[id], v)
        end
        for _, l in ipairs(logs) do
            local id = num(l.item_id) or 0
            slot(id)
            table.insert(lById[id], l)
        end
        local rows = {}
        for _, id in ipairs(order) do
            for _, r in ipairs(history.timeline(vById[id], lById[id], names)) do
                rows[#rows + 1] = {
                    at = tostring(r.at or ""),
                    event = tostring(r.event or ""),
                    where = tostring(r.where or ""),
                    who = tostring(r.who or ""),
                    change = tostring(r.change or ""),
                    id = withIds and id ~= 0 and id or nil,
                    seq = #rows,
                }
            end
        end
        table.sort(rows, function(a, b)
            if a.at ~= b.at then
                return a.at < b.at
            end
            return a.seq < b.seq
        end)
        local out = {}
        for i = math.max(1, #rows - HISTORY_ROWS + 1), #rows do
            local r = rows[i]
            r.seq = nil
            out[#out + 1] = r
        end
        return out, #rows > HISTORY_ROWS
    end

    -- runs the versions query, then the log query (logSql or a function building it from the item ids), the names,
    -- and sends the timeline
    local function runHistory(p, key, label, vSql, vParams, logSql, logParams, withIds)
        db.query(vSql, vParams, function(versions)
            if not isElement(p) then
                return
            end
            if versions == false then
                return sendHistory(p, key, {}, { label = label, truncated = false, error = "Database error." })
            end
            local sql = logSql
            if type(logSql) == "function" then
                local set = {}
                for _, v in ipairs(versions) do
                    set[num(v.id)] = true
                end
                sql = next(set) and logSql(idSet(set)) or nil
            end
            local function withLogs(logs)
                loadNames(versions, logs, function(names)
                    if not isElement(p) then
                        return
                    end
                    local rows, cut = timelineRows(versions, logs, names, withIds)
                    local meta = {
                        label = label,
                        truncated = cut or #versions >= 500 or #logs >= 300,
                    }
                    if #rows == 0 then
                        meta.error = "No history in the last 14 days."
                    end
                    sendHistory(p, key, rows, meta)
                end)
            end
            if not sql then
                return withLogs({})
            end
            db.query(sql, logParams or {}, function(logs)
                withLogs(logs or {})
            end)
        end)
    end

    local function requestHistory(p, text)
        local key = trim(text)
        if key == "" then
            local hint = "Type an item id, a player or c:ID."
            return sendHistory(p, key, {}, { label = "", truncated = false, error = hint })
        end
        local id = key:match("^#?(%d+)$")
        if id then
            id = isId(id)
            if not id then
                return sendHistory(p, key, {}, { label = key, truncated = false, error = "Not an item id." })
            end
            return runHistory(p, key, "Item #" .. id, ITEM_VERSIONS_SQL, { id }, ITEM_LOG_SQL, { id }, false)
        end
        local cid = key:match("^[cC]:%s*(%d+)$")
        if cid then
            cid = isId(cid)
            if not cid then
                return sendHistory(p, key, {}, { label = key, truncated = false, error = "Not a container id." })
            end
            local logSql = function(ids)
                return string.format(ITEMS_LOG_SQL, table.concat(ids, ","))
            end
            return runHistory(p, key, "Container c:" .. cid, CONTAINER_VERSIONS_SQL, { cid }, logSql, nil, true)
        end
        findCharacter(p, key, function(charId, name)
            if not isElement(p) then
                return
            end
            if not charId then
                return sendHistory(p, key, {}, { label = key, truncated = false, error = name })
            end
            local label = string.format("%s (char %d)", name, charId)
            runHistory(p, key, label, CHAR_VERSIONS_SQL, { charId, charId }, CHAR_LOG_SQL, { charId }, true)
        end)
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Economy (staffItemStatsRequested, /itemstats): counts per type by location, cached 60 s

    -- both statements read every item on purpose and say so in a "slow-ok" comment, which keeps them out of the
    -- slow query report (ops/slow-report); the result is cached, so they run at most once a minute
    local STATS_SQL = "SELECT /* slow-ok: staff item statistics */ i.type_uname AS uname,"
        .. " SUM(i.x IS NOT NULL) AS world,"
        .. " SUM(i.x IS NOT NULL AND i.loot_spawn_id IS NOT NULL) AS loot, SUM(c.kind = 'inventory') AS inv,"
        .. " SUM(c.kind = 'bag') AS bag, SUM(c.kind = 'safebox') AS box,"
        .. " SUM(c.kind IN ('vehicle', 'glovebox')) AS veh, SUM(c.kind = 'supply') AS supply,"
        .. " SUM(i.holder_char_id IS NOT NULL) AS carried, COUNT(*) AS total"
        .. " FROM items i LEFT JOIN containers c ON c.id = i.container_id GROUP BY i.type_uname"
    -- measured 2026-12-08 on prod (28k items, 190k versions): ~100 ms; STATS_SQL ~200 ms
    local BEFORE_SQL = "SELECT /* slow-ok: staff item statistics */ type_uname AS uname, COUNT(*) AS total"
        .. " FROM items FOR SYSTEM_TIME AS OF TIMESTAMP NOW() - INTERVAL 24 HOUR GROUP BY type_uname"
    local COMPARE_ENABLED = true
    local STAT_COLS = { "world", "loot", "inv", "bag", "box", "veh", "supply", "carried", "total" }

    local function stamp()
        local t = getRealTime()
        return string.format(
            "%04d-%02d-%02d %02d:%02d:%02d",
            t.year + 1900,
            t.month + 1,
            t.monthday,
            t.hour,
            t.minute,
            t.second
        )
    end

    -- a cached query: get(cb) runs it at most once per STATS_TTL_MS, callers waiting on one run share it
    local function cachedQuery(sql, build)
        local c = { at = -STATS_TTL_MS }
        function c.fresh()
            return c.value ~= nil and getTickCount() - c.at < STATS_TTL_MS
        end
        function c.get(cb)
            if c.fresh() or not state.ready then
                return cb(c.value ~= nil)
            end
            if c.waiting then
                c.waiting[#c.waiting + 1] = cb
                return
            end
            c.waiting = { cb }
            db.query(sql, {}, function(found)
                local waiting = c.waiting
                c.waiting = nil
                if found ~= false then
                    c.value, c.at, c.stamp = build(found), getTickCount(), stamp()
                end
                for _, f in ipairs(waiting) do
                    f(found ~= false)
                end
            end)
        end
        return c
    end

    local stats = cachedQuery(STATS_SQL, function(found)
        local rows, totals = {}, {}
        for i, r in ipairs(found) do
            local row = { uname = tostring(r.uname) }
            for _, k in ipairs(STAT_COLS) do
                row[k] = tonumber(r[k]) or 0
            end
            rows[i], totals[row.uname] = row, row.total
        end
        return { rows = rows, totals = totals }
    end)

    local before = cachedQuery(BEFORE_SQL, function(found)
        local totals = {}
        for _, r in ipairs(found) do
            totals[tostring(r.uname)] = tonumber(r.total) or 0
        end
        return totals
    end)

    -- the Items window's meta.counts: totals per type from the last stats run (nil until one ran), refreshed in
    -- the background when stale
    I.counts = function()
        if not stats.fresh() then
            stats.get(function() end)
        end
        return stats.value and stats.value.totals or nil
    end

    local function statRows(compare)
        local limits = lootLimits()
        local rows, seen = {}, {}
        local was = compare and before.value or nil
        for i, r in ipairs(stats.value.rows) do
            local row = {}
            for k, v in pairs(r) do
                row[k] = v
            end
            row.limit = limits[r.uname]
            if was then
                row.delta = r.total - (was[r.uname] or 0)
            end
            rows[i], seen[r.uname] = row, true
        end
        for uname, total in pairs(was or {}) do
            if not seen[uname] then
                local row = { uname = uname, limit = limits[uname], delta = -total }
                for _, k in ipairs(STAT_COLS) do
                    row[k] = 0
                end
                rows[#rows + 1] = row
            end
        end
        table.sort(rows, function(a, b)
            return a.uname < b.uname
        end)
        return rows
    end

    local function requestStats(p, compare)
        compare = compare == true and COMPARE_ENABLED
        stats.get(function(ok)
            if not isElement(p) then
                return
            end
            if not ok then
                return triggerClientEvent(p, "staffItemStatsShown", p, {}, {
                    at = "",
                    compare = false,
                    error = "Database error.",
                })
            end
            local function send(withBefore)
                if not isElement(p) then
                    return
                end
                local meta = { at = stats.stamp or "", compare = withBefore }
                if compare and not withBefore then
                    meta.error = "The 24 h comparison failed."
                end
                triggerClientEvent(p, "staffItemStatsShown", p, statRows(withBefore), meta)
            end
            if not compare then
                return send(false)
            end
            before.get(function(beforeOk)
                send(beforeOk)
            end)
        end)
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Window requests. net.handler authorises nothing: each one reads the level itself.

    ctx.net.handler("staffItemScopeRequested", function(player, text)
        local lvl = ctx.level(player)
        if lvl >= 1 and state.ready then
            requestScope(player, lvl, text)
        end
    end, { rate = 3 })

    ctx.net.handler("staffItemInspectRequested", function(player, id)
        local lvl = ctx.level(player)
        id = isId(id)
        if lvl < 1 or not id or not state.ready then
            return
        end
        loadInfo(id, function(info)
            if not isElement(player) then
                return
            end
            local detail = info and buildDetail(info, rootOf(info), lvl) or false
            triggerClientEvent(player, "staffItemInspected", player, id, detail)
        end)
    end, { rate = 4 })

    ctx.net.handler("staffItemActionIssued", function(player, ids, sub, args)
        local lvl = ctx.level(player)
        sub = tostring(sub or ""):lower()
        if lvl < 3 or not ACTION[sub] or not state.ready then
            return
        end
        runAction(player, lvl, cleanIds(ids), sub, args)
    end, { rate = 3 })

    ctx.net.handler("staffItemHistoryRequested", function(player, text)
        if ctx.level(player) >= 1 and state.ready then
            requestHistory(player, text)
        end
    end, { rate = 1 })

    ctx.net.handler("staffItemStatsRequested", function(player, compare)
        if ctx.level(player) >= 1 then
            requestStats(player, compare == true)
        end
    end, { rate = 1 })

    -- ---------------------------------------------------------------------------------------------------------
    -- Commands

    local FIND_CHAT = 10 -- /itemfind lines in chat

    local function argId(word)
        return isId((tostring(word or ""):gsub("^#", "")))
    end

    ctx.command({
        name = "item",
        level = 1,
        playerOnly = true,
        usage = "/item <id>",
        help = "One item in chat, and the Items window's Inspector on it",
        fn = function(p, args, lvl)
            local id = argId(args[1])
            if not id then
                return ctx.say(p, " >  Usage: /item <id>")
            end
            loadInfo(id, function(info)
                if not isElement(p) then
                    return
                end
                if info == false then
                    return ctx.say(p, " >  The database is unavailable; try again shortly.")
                end
                if not info then
                    return ctx.say(p, " >  No item #%d (/itemhist %d shows a destroyed one).", id, id)
                end
                local d = buildDetail(info, rootOf(info), ctx.level(p))
                local sum = catalog.dataSummary(I.def(d.uname), d.data, lvl)
                local line = string.format(
                    "#%d %s hp %s/%s, %s%s%s",
                    id,
                    tostring(d.uname),
                    tostring(d.hp),
                    tostring(d.maxHp or "?"),
                    d.chain[#d.chain] or d.where,
                    sum ~= "" and (", " .. sum) or "",
                    d.live and " (live)" or ""
                )
                ctx.say(p, " >  %s", catalog.cut(line, CHAT_MAX))
                I.open(p, "inspector", { scope = tostring(id), id = id })
            end)
        end,
    })

    ctx.command({
        name = "items",
        level = 1,
        playerOnly = true,
        usage = "/items [player]",
        help = "The Items window's Inspector on everything a player holds (default yourself)",
        needsDb = false,
        fn = function(p, args)
            local who = trim(table.concat(args, " "), 24)
            I.open(p, "inspector", { scope = who ~= "" and who or getPlayerName(p) })
        end,
    })

    local function findInChat(p, uname, where)
        db.query(typeSql(where), { uname }, function(found)
            if not isElement(p) then
                return
            end
            if found == false then
                return ctx.say(p, " >  The database is unavailable; try again shortly.")
            end
            local total = found[1] and num(found[1].total) or #found
            local label = uname .. (where and (" (" .. where .. ")") or "")
            if #found == 0 then
                ctx.say(p, " >  %s: none.", label)
            else
                ctx.say(p, " >  %s: %d, newest first (/itemgoto <id> goes to one):", label, total)
                for i = 1, math.min(#found, FIND_CHAT) do
                    local row = toRow(found[i], ctx.level(p))
                    ctx.say(p, " >  #%d %s", row.id, catalog.cut(row.where, CHAT_MAX - 16))
                end
                if total > FIND_CHAT then
                    ctx.say(p, " >  ... and %d more in the Items window.", total - FIND_CHAT)
                end
            end
            I.open(p, "inspector", { scope = "t:" .. uname .. (where and (" " .. where) or "") })
        end)
    end

    ctx.command({
        name = "itemfind",
        level = 1,
        playerOnly = true,
        usage = "/itemfind <type> [where]",
        help = "Every item of a type (200 at most); where = world, loot, inv, bag, box, veh, supply or carried",
        fn = function(p, args)
            local q = trim(table.concat(args, " "))
            if q == "" then
                return ctx.say(p, " >  Usage: /itemfind <type> [world|loot|inv|bag|box|veh|supply|carried]")
            end
            -- the newest few in chat (usable without the window: /itemgoto <id> goes to one), then the Inspector
            askType(p, "/itemfind", q, function(uname, where)
                findInChat(p, uname, where)
            end)
        end,
    })

    ctx.command({
        name = "itemgoto",
        level = 3,
        playerOnly = true,
        usage = "/itemgoto <id>",
        help = "Teleport to an item: where it lies, or to the player, vehicle or box it is in (on duty)",
        duty = { exemptFrom = 4 }, -- I.canEdit
        fn = function(p, args, lvl)
            local id = argId(args[1])
            if not id then
                return ctx.say(p, " >  Usage: /itemgoto <id>")
            end
            runAction(p, lvl, { id }, "goto", {})
        end,
    })

    local function statsInChat(p, uname)
        stats.get(function(ok)
            if not isElement(p) then
                return
            end
            if not ok then
                return ctx.say(p, " >  The database is unavailable; try again shortly.")
            end
            local r = {}
            for _, row in ipairs(stats.value.rows) do
                if row.uname == uname then
                    r = row
                    break
                end
            end
            local limit = lootLimits()[uname]
            ctx.say(
                p,
                " >  %s: %d in all; world %d (loot %d), inv %d, bag %d, box %d, veh %d, supply %d, carried %d%s",
                uname,
                r.total or 0,
                r.world or 0,
                r.loot or 0,
                r.inv or 0,
                r.bag or 0,
                r.box or 0,
                r.veh or 0,
                r.supply or 0,
                r.carried or 0,
                limit and string.format("; server limit %d", limit) or ""
            )
        end)
    end

    ctx.command({
        name = "itemhist",
        level = 1,
        playerOnly = true,
        usage = "/itemhist <id>",
        help = "The Items window's History of an item (also a player or c:ID), 14 days back",
        needsDb = false,
        fn = function(p, args)
            local key = trim(table.concat(args, " "))
            if key == "" then
                return ctx.say(p, " >  Usage: /itemhist <id | player | c:ID>")
            end
            I.open(p, "history", { key = key })
        end,
    })

    ctx.command({
        name = "itemstats",
        level = 1,
        playerOnly = true,
        usage = "/itemstats [type]",
        help = "The Items window's Economy tab, or with a type its counts in chat",
        fn = function(p, args)
            local q = trim(table.concat(args, " "))
            if q == "" then
                return I.open(p, "economy")
            end
            askType(p, "/itemstats", q, function(uname)
                statsInChat(p, uname)
            end)
        end,
    })

    ctx.command({
        name = "itemdel",
        level = 3,
        playerOnly = true,
        usage = "/itemdel <id> [all]",
        help = "Delete an item (asks first); all = with what is in it (on duty)",
        duty = { exemptFrom = 4 }, -- I.canEdit
        fn = function(p, args, lvl)
            local id = argId(args[1])
            if not id then
                return ctx.say(p, " >  Usage: /itemdel <id> [all]")
            end
            runAction(p, lvl, { id }, "delete", { withContents = tostring(args[2] or ""):lower() == "all" })
        end,
    })

    ctx.command({
        name = "itemhp",
        level = 3,
        playerOnly = true,
        usage = "/itemhp <id> <hp>",
        help = "Set an item's condition, up to its type's maximum (on duty)",
        duty = { exemptFrom = 4 }, -- I.canEdit
        fn = function(p, args, lvl)
            local id, hp = argId(args[1]), tonumber(args[2])
            if not id or not hp then
                return ctx.say(p, " >  Usage: /itemhp <id> <hp>")
            end
            runAction(p, lvl, { id }, "hp", { hp = hp })
        end,
    })

    ctx.command({
        name = "itemmove",
        level = 3,
        playerOnly = true,
        usage = "/itemmove <id> <dest>",
        help = "Move an item: dest = feet, hands, inv, c:ID or a player's name (their inventory) (on duty)",
        duty = { exemptFrom = 4 }, -- I.canEdit
        fn = function(p, args, lvl)
            local id = argId(args[1])
            local dest = trim(table.concat(args, " ", 2), 32)
            if not id or dest == "" then
                return ctx.say(p, " >  Usage: /itemmove <id> <feet | hands | inv | c:ID | player>")
            end
            local low = dest:lower()
            local moveArgs
            if low == "feet" or low == "hands" or low == "inv" then
                moveArgs = { to = low }
            elseif low:match("^c:%s*%d+$") then
                moveArgs = { to = "c", id = tonumber(low:match("(%d+)$")) }
            else
                moveArgs = { to = "player", player = dest }
            end
            runAction(p, lvl, { id }, "move", moveArgs)
        end,
    })

    return {}
end
