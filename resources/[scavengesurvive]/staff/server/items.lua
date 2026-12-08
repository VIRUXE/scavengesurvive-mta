-- The item manager's create side: /additem (alias /spawnitem, moved here from dev), the Items window's spawn form
-- and the shared surface the other item modules use (ctx.items: the five shared logic modules, the per-language
-- type catalog, duty and rank checks, the window's answer line and the per-minute budget). Every create, typed or
-- from the window or a kit (server/kits.lua), runs through executeSpec: it checks the level, the types, the
-- quantities and the contents, finds the destination from the recipient on the server, then makes everything in one
-- items staffCreateItems call. Levels: 3 and on duty (4+ need no duty, as /veh); explosives and loot-limited types
-- need 4, raw data 5. Plan: section 3 of the item manager plan; contract: the wave 3 contract.
return function(ctx)
    local db, state = ctx.db, ctx.state

    local function loadLogic(name)
        local path = "shared/logic/" .. name .. ".lua"
        local f = assert(fileOpen(path, true), "staff: cannot open " .. path)
        local src = fileRead(f, fileGetSize(f))
        fileClose(f)
        return assert(loadstring(src, "=staff/" .. path))()
    end

    local logic = {
        contents = loadLogic("item_contents"),
        resolve = loadLogic("item_resolve"),
        expr = loadLogic("item_expr"),
        history = loadLogic("item_history"),
        catalog = loadLogic("item_catalog"),
    }
    local contents, resolve, expr, catalog = logic.contents, logic.resolve, logic.expr, logic.catalog

    local TABS = { types = true, inspector = true, history = true, kits = true, economy = true }
    local RAW_MAX = 1024 -- data:{json} and a kit row's data, in bytes
    local DESPAWN_MAX = 30 * 86400
    local NEAREST = 10 -- >trunk / >glove without an id: the vehicle within 10 m of the recipient
    local BUDGET_MS = 60000
    local ROWS_MAX = 60 -- items staffCreateItems takes at most 60 rows
    local DISCORD_STAFF_CHANNEL = "1563498523507425421" -- dev's fallback when discordchat is down
    local LOOT_TABLE_SET = {}
    for _, name in ipairs(catalog.LOOT_TABLES) do
        LOOT_TABLE_SET[name] = true
    end

    local BAG_SQL = "SELECT c.id FROM items i JOIN containers c ON c.owner_item_id = i.id"
        .. " WHERE i.holder_char_id = ? AND i.holder_kind = 'bag' LIMIT 1"
    local CONTAINER_SQL = "SELECT id FROM containers WHERE id = ?"
    local OWNER_LEVEL_SQL = "SELECT a.id, a.admin_level FROM characters c JOIN accounts a ON a.id = c.account_id"
        .. " WHERE c.id = ?"

    local REFUSE = {
        CONTAINER_FULL = "container full",
        HANDS_FULL = "hands full",
        NO_CONTAINER = "no such container",
        NO_CHARACTER = "no living character",
        NO_POSITION = "no position",
        UNKNOWN_TYPE = "unknown item type",
        BAD_KIND = "bad destination",
        BAD_QUANTITY = "bad quantity",
        BAD_DATA = "bad data",
        BAD_ROW = "bad item row",
        BAD_ARGS = "bad request",
        TOO_MANY = "too many items",
        NO_IDS = "no items given",
        NOT_FOUND = "item not found",
        LIVE_STATE = "the item is in use (armed, running or cooking)",
        CONTAINER_NOT_EMPTY = "the container is not empty",
        SAME_LOCATION = "it is already there",
        SELF_CONTAINMENT = "a container cannot go inside itself",
        DB_ERROR = "database error",
        RESOURCE_DOWN = "the items resource is not running",
        ITEMS_DOWN = "the items resource is not running",
        TIMEOUT = "the items resource did not answer",
        BAD_INTERIOR = "items cannot lie in that interior",
    }

    local viewing = {} -- player -> true while their Items window is open
    local budget = {} -- player -> { { tick, n }, ... } of the last minute's creates
    local catalogs = {} -- language -> item_resolve catalog

    local function running(name)
        local res = getResourceFromName(name)
        return res and getResourceState(res) == "running" or false
    end

    local function isPlayer(p)
        return isElement(p) and getElementType(p) == "player"
    end

    local items = { logic = logic, INTERIOR_MAX = 127 } -- items.interior is a signed tinyint
    ctx.items = items

    -- ---------------------------------------------------------------------------------------------------------
    -- Shared surface

    function items.catalog(lang)
        lang = type(lang) == "string" and lang ~= "" and lang or "en"
        local cat = catalogs[lang]
        if cat then
            return cat
        end
        local translate = nil
        if lang ~= "en" then
            translate = function(uname)
                return exports.data:itemName(lang, uname)
            end
        end
        local en = catalogs.en
        local itemType = function(uname)
            local e = en and en.byUname[uname]
            if e then
                return e.def
            end
            return exports.data:itemType(uname) or nil
        end
        cat = resolve.build(exports.data:itemTypes(), itemType, translate)
        catalogs[lang] = cat
        return cat
    end

    -- a creatable type's definition (nil for unknown names and the NULL placeholders)
    function items.def(uname)
        if type(uname) ~= "string" then
            return nil
        end
        local e = items.catalog("en").byUname[uname]
        return e and e.def or nil
    end

    -- The drugs, pills and injections medical items hold ({} while character is down).
    local function medicalChoices()
        if not running("character") then
            return {}
        end
        local ok, medical = pcall(function()
            return exports.character:medicalChoices()
        end)
        return ok and type(medical) == "table" and medical or {}
    end

    -- What item_contents needs to know about a type: the ammo its calibre takes and the medical choices.
    function items.contentsCtx(def)
        local cal = type(def) == "table" and def.categoryData and def.categoryData.calibre
        return { ammoTypes = cal and exports.data:ammoTypesForCalibre(cal) or {}, medical = medicalChoices() }
    end

    -- The items staff exports answer through an event, not a callback: a function does not cross from one resource
    -- to another (MTA hands the export nil). items.call(exportName, fn, ...) calls exports.items:<exportName>(...,
    -- token) and runs fn(ok, code, payload) exactly once: when items triggers itemStaffOpFinished(token, ok, code,
    -- payload) on its resource root (it may do so before the export returns, when it refuses the arguments), at
    -- once with "ITEMS_DOWN" when items is not running or the call failed, or with "TIMEOUT" when no answer came in
    -- OP_TIMEOUT_MS, so a chain of calls never stalls.
    local OP_TIMEOUT_MS = 20000
    local pending, opSeq = {}, 0 -- token -> { fn, timer }

    local function finishOp(token, ok, code, payload)
        local op = pending[token]
        if not op then
            return
        end
        pending[token] = nil
        if isTimer(op.timer) then
            killTimer(op.timer)
        end
        local fine, err = pcall(op.fn, ok, code, payload)
        if not fine then
            outputDebugString("[staff] item operation callback failed: " .. tostring(err), 1)
        end
    end

    function items.call(exportName, fn, ...)
        if not running("items") then
            return fn(false, "ITEMS_DOWN")
        end
        opSeq = opSeq + 1
        local token = string.format("staff:%d:%d", getTickCount(), opSeq)
        local op = { fn = fn }
        pending[token] = op -- before the call: items may answer before the export returns
        op.timer = setTimer(finishOp, OP_TIMEOUT_MS, 1, token, false, "TIMEOUT")
        local args, count = { ... }, select("#", ...)
        args[count + 1] = token
        local called, result = pcall(function()
            return exports.items[exportName](exports.items, unpack(args, 1, count + 1))
        end)
        if not called or result == nil then -- the call did not reach the export
            if not called then
                outputDebugString("[staff] items:" .. tostring(exportName) .. " failed: " .. tostring(result), 2)
            end
            finishOp(token, false, "ITEMS_DOWN")
        end
    end

    addEventHandler("itemStaffOpFinished", root, function(token, ok, code, payload)
        local res = getResourceFromName("items")
        if
            not res
            or source ~= getResourceRootElement(res)
            or (type(token) ~= "string" and type(token) ~= "number")
        then
            return
        end
        finishOp(token, ok == true, code, payload)
    end)

    -- the player the caller spectates, or nil
    function items.spectated(p)
        local s = ctx.state and ctx.state.spectating and ctx.state.spectating[p]
        local target = s and s.target
        if target and target ~= p and isElement(target) and getElementType(target) == "player" then
            return target
        end
        return nil
    end

    function items.refuseText(code)
        code = tostring(code or "DB_ERROR")
        return REFUSE[code] or code:lower():gsub("_", " ")
    end

    -- The window's status line (while it is open) and the chat line.
    function items.answer(p, text, bad)
        text = tostring(text)
        ctx.say(p, " >  %s", text)
        if viewing[p] and isPlayer(p) then
            triggerClientEvent(p, "staffItemActionAnswered", p, text, bad == true)
        end
    end

    function items.canEdit(p, lvl)
        lvl = lvl or ctx.level(p)
        if lvl < 3 then
            items.answer(p, "Creating and changing items needs level 3.", true)
            return false
        end
        if lvl < 4 and not state.duty[p] then
            items.answer(p, "You must be on duty (/duty) to do that.", true)
            return false
        end
        return true
    end

    -- cb(true) when p may change what character charId holds: no owner, their own, or an owner whose account level
    -- p outranks (online level, else the account's admin_level).
    function items.outranksOwner(p, lvl, charId, cb)
        charId = tonumber(charId)
        if not charId then
            return cb(true)
        end
        local owner = running("character") and exports.character:getPlayerByCharacterId(charId) or nil
        if isElement(owner) then
            return cb(owner == p or ctx.logic.outranks(lvl, ctx.level(owner), false))
        end
        db.one(OWNER_LEVEL_SQL, { charId }, function(row)
            if not row then
                return cb(true)
            end
            local own = ctx.accountId(p) ~= nil and tonumber(row.id) == ctx.accountId(p)
            cb(own or ctx.logic.outranks(lvl, tonumber(row.admin_level) or 0, false))
        end)
    end

    -- true, or false and a message: the items-a-minute budget below level 5 (counts what was asked for).
    function items.spend(p, lvl, n)
        local lim = expr.limits(lvl)
        if not lim.perMinute then
            return true
        end
        local now = getTickCount()
        local list, kept, used = budget[p] or {}, {}, 0
        for _, e in ipairs(list) do
            if now - e[1] < BUDGET_MS then
                kept[#kept + 1] = e
                used = used + e[2]
            end
        end
        budget[p] = kept
        if used + n > lim.perMinute then
            return false,
                string.format(
                    "That passes your %d items a minute (%d left right now).",
                    lim.perMinute,
                    math.max(0, lim.perMinute - used)
                )
        end
        kept[#kept + 1] = { now, n }
        return true
    end

    local function cleanPrefill(prefill)
        if type(prefill) ~= "table" then
            return nil
        end
        local out = {}
        for _, k in ipairs({ "query", "uname", "scope", "key", "name" }) do
            if type(prefill[k]) == "string" then
                out[k] = prefill[k]:sub(1, 64)
            end
        end
        local id = tonumber(prefill.id)
        if id and id >= 1 and id <= 2147483647 then
            out.id = math.floor(id)
        end
        return next(out) and out or nil
    end

    function items.meta(p)
        local lvl = ctx.level(p)
        local lim = expr.limits(lvl)
        local duty = state.duty[p] ~= nil
        local counts = nil
        if type(items.counts) == "function" then -- items_inspect.lua's cached stats, when it has them
            local ok, c = pcall(items.counts)
            counts = ok and type(c) == "table" and c or nil
        end
        return {
            level = lvl,
            duty = duty,
            canEdit = lvl >= 3 and (duty or lvl >= 4),
            caps = { qty = lim.qty, world = lim.world, confirmAbove = expr.CONFIRM_ABOVE, perMinute = lim.perMinute },
            medical = medicalChoices(),
            lootLimits = exports.data:lootLimits() or {},
            counts = counts,
        }
    end

    function items.open(p, tab, prefill)
        if not isPlayer(p) then
            return ctx.say(p, " >  (the Items window needs a connected player)")
        end
        tab = TABS[tab] and tab or "types"
        viewing[p] = true
        triggerClientEvent(p, "staffItemsShown", p, items.meta(p), tab, cleanPrefill(prefill))
    end

    function items.isViewing(p)
        return viewing[p] == true
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- Create

    -- Data JSON text -> what staffCreateItems stores as that same text. An object goes as its text. An array is
    -- decoded here and handed over as a table holding what it held: the export keeps a table as it is, where its
    -- fromJSON on the text would keep only the first element (dev's "[[...]]" data stays "[[...]]").
    local function dataArg(text)
        if type(text) == "table" then
            return text
        end
        if type(text) ~= "string" or text == "" then
            return nil
        end
        if text:match("^%s*%[") then
            return { fromJSON(text) }
        end
        return text
    end

    local function validJson(text)
        if type(text) ~= "string" or #text > RAW_MAX or not text:match("^%s*[%[{]") then
            return false
        end
        if text:match("^%s*%[%s*%]%s*$") or text:match("^%s*{%s*}%s*$") then
            return true
        end
        local first = fromJSON(text)
        if text:match("^%s*%[") then
            -- an array holds one table ("[[5,10]]", "[{...}]"): bare values ("[5,10]") store but read back empty
            return type(first) == "table"
        end
        return first ~= nil
    end

    local function shortIds(ids)
        local parts = {}
        for i = 1, math.min(#ids, 6) do
            parts[i] = "#" .. tostring(ids[i])
        end
        local s = table.concat(parts, ", ")
        if #ids > 6 then
            s = s .. string.format(" (+%d more)", #ids - 6)
        end
        return s
    end

    local function destLabel(dest)
        return dest.kind .. (dest.id and (":" .. dest.id) or "")
    end

    -- The vehicle for >trunk / >glove: by database id, else the one the recipient sits in, else the nearest within
    -- 10 m of them (as /veh picks).
    local function pickVehicle(r, id)
        if id then
            return exports.vehicles:getVehicleById(id) or nil
        end
        local v = getPedOccupiedVehicle(r)
        if v and exports.vehicles:getVehicleDbId(v) then
            return v
        end
        v = nil
        local x, y, z = getElementPosition(r)
        local best = NEAREST
        for _, o in ipairs(getElementsWithinRange(x, y, z, NEAREST, "vehicle")) do
            local d = getDistanceBetweenPoints3D(x, y, z, getElementPosition(o))
            if
                d <= best
                and getElementDimension(o) == getElementDimension(r)
                and exports.vehicles:getVehicleDbId(o)
            then
                v, best = o, d
            end
        end
        return v
    end

    -- cb(target) with target = { kind = "world"|"container"|"held", c, ch, x, y, z, rz, i, dim } or cb(nil, why).
    local function resolveDest(r, dest, cb)
        local kind = dest.kind
        if kind == "world" then
            local x, y, z = getElementPosition(r)
            local _, _, rz = getElementRotation(r)
            if getElementInterior(r) > items.INTERIOR_MAX then
                return cb(nil, string.format("Items cannot lie in interior %d (0-127 only).", getElementInterior(r)))
            end
            return cb({
                kind = "world",
                x = x,
                y = y,
                z = z,
                rz = rz,
                i = getElementInterior(r),
                dim = getElementDimension(r),
            })
        end
        local charId = running("character") and exports.character:getCharacterId(r) or nil
        if kind == "hands" then
            if not charId then
                return cb(nil, getPlayerName(r) .. " has no character loaded.")
            end
            return cb({ kind = "held", ch = charId })
        elseif kind == "inv" then
            local cid = running("character") and exports.character:getInventoryContainerId(r) or nil
            if not cid then
                return cb(nil, getPlayerName(r) .. " has no inventory (no character loaded).")
            end
            return cb({ kind = "container", c = cid })
        elseif kind == "bag" then
            if not charId then
                return cb(nil, getPlayerName(r) .. " has no character loaded.")
            end
            return db.one(BAG_SQL, { charId }, function(row)
                if not row or not tonumber(row.id) then
                    return cb(nil, getPlayerName(r) .. " wears no bag.")
                end
                cb({ kind = "container", c = tonumber(row.id) })
            end)
        elseif kind == "open" then
            local cid = exports.items:getOpenContainerId(r, true)
            if not cid then
                return cb(nil, getPlayerName(r) .. " has no container open.")
            end
            return cb({ kind = "container", c = cid })
        elseif kind == "trunk" or kind == "glove" then
            if not running("vehicles") then
                return cb(nil, "The vehicles resource is not running.")
            end
            local v = pickVehicle(r, dest.id)
            if not v then
                return cb(
                    nil,
                    dest.id and string.format("No vehicle with id %d.", dest.id)
                        or ("No vehicle by " .. getPlayerName(r) .. ": sit in one, stand within 10 m or give its id.")
                )
            end
            local d = exports.vehicles:getVehicleDetail(v)
            local cid = d and (kind == "trunk" and d.containerId or d.gloveboxId)
            if not cid then
                return cb(nil, string.format("Vehicle #%s has no %s.", tostring(d and d.id or "?"), kind))
            end
            return cb({ kind = "container", c = cid })
        elseif kind == "c" then
            return db.one(CONTAINER_SQL, { dest.id }, function(row)
                if not row then
                    return cb(nil, string.format("No container with id %s.", tostring(dest.id)))
                end
                cb({ kind = "container", c = tonumber(row.id) })
            end)
        end
        cb(nil, "Unknown destination.")
    end

    -- Discord, once per command below level 5 (dev's logItemSpawn, unchanged): discordchat, else the bridge.
    local function discordSpawn(p, lvl, what, firstId)
        if lvl >= ctx.logic.MAX_LEVEL then
            return
        end
        local actorName = ctx.name(p)
        local zone = isPlayer(p) and exports.maps:getPlayerZone(p) or nil
        local logged = false
        if running("discordchat") then
            local ok, res = pcall(function()
                return exports.discordchat:logItemSpawn(actorName, what, firstId, zone or nil)
            end)
            logged = ok and res or false
        end
        if not logged and running("discord") then
            local idStr = firstId and (" (ID: " .. tostring(firstId) .. ")") or ""
            local zoneStr = (zone and zone ~= "" and zone ~= "none") and (" in " .. tostring(zone)) or ""
            pcall(function()
                call(getResourceFromName("discord"), "send", "staff.log", {
                    player = actorName,
                    item = what,
                    id = firstId and tostring(firstId) or nil,
                    zone = zone or nil,
                    channel = DISCORD_STAFF_CHANNEL,
                    text = string.format(":package: **%s** spawned item **%s**%s%s", actorName, what, idStr, zoneStr),
                })
            end)
        end
    end

    function items.discordStaff(text)
        if running("discordchat") then
            pcall(function()
                exports.discordchat:sendStaffLog(tostring(text))
            end)
        end
    end

    local function hpFor(def, hp)
        if type(hp) ~= "table" or not tonumber(hp.value) then
            return nil
        end
        local max = math.max(1, math.floor(tonumber(def.maxHitpoints) or 1))
        local v = tonumber(hp.value)
        if hp.percent then
            v = max * math.min(100, math.max(0, v)) / 100
        end
        return math.max(1, math.min(max, math.floor(v + 0.5)))
    end

    -- One segment checked and turned into its parts: { def, qty, hp, data (text | nil) or random = tableName,
    -- keys, despawn } or nil, reason.
    local function checkSegment(seg, lvl, lootLimits)
        local def = items.def(seg.uname)
        if not def then
            return nil, string.format("'%s' is not an item type that can be created.", tostring(seg.uname))
        end
        local restricted, why = catalog.restricted(def, lootLimits)
        if restricted and lvl < 4 then
            return nil,
                string.format(
                    "%s needs level 4 (%s).",
                    def.uname,
                    why == "explosive" and "explosive" or "loot-limited type"
                )
        end
        local out = { def = def, uname = def.uname, qty = seg.qty, hp = hpFor(def, seg.hp), keys = {} }
        if seg.despawnSeconds then
            out.despawn = math.max(1, math.min(DESPAWN_MAX, math.floor(seg.despawnSeconds)))
        end
        if seg.dataText then -- legacy specifiers or a kit's stored row (checked when they were made)
            if not validJson(seg.dataText) then
                return nil, string.format("%s: the stored data is not valid JSON.", def.uname)
            end
            out.data = seg.dataText
        elseif seg.rawData then
            if lvl < ctx.logic.MAX_LEVEL then
                return nil, "data: (raw data) needs level 5."
            end
            if not validJson(seg.rawData) then
                return nil, string.format("data: must be a JSON object or array of at most %d bytes.", RAW_MAX)
            end
            out.data = seg.rawData
            out.keys[1] = "raw"
        elseif seg.random then
            local tbl = seg.random == true and "staff" or seg.random
            if tbl ~= "staff" and not LOOT_TABLE_SET[tbl] then
                return nil, string.format("Unknown loot table '%s'.", tostring(tbl))
            end
            if not running("loot") then
                return nil, "The loot resource is not running (needed for ? random data)."
            end
            out.random = tbl
        elseif seg.values or seg.preset then
            local cctx = items.contentsCtx(def)
            local fields = contents.fields(def, cctx)
            if #fields == 0 then
                return nil, string.format("%s has no contents to set.", def.uname)
            end
            local base = seg.preset and contents.preset(fields, seg.preset) or nil
            local values, err = contents.fromPairs(def, cctx, seg.values, base)
            if not values then
                return nil, err
            end
            local text, encErr = contents.encode(def, values, cctx)
            if encErr then
                return nil, encErr
            end
            out.data = text
            for _, f in ipairs(fields) do
                out.keys[#out.keys + 1] = f.key
            end
        end
        return out
    end

    -- The rows for staffCreateItems: one per world item (each on its own ring spot), one per segment otherwise
    -- (one per item for random data, each rolled on its own).
    local function buildRows(parts, target, total)
        local rows = {}
        local spots = nil
        if target.kind == "world" then
            spots = expr.ring(total, target.x, target.y, target.z, target.rz)
        end
        local at = 0
        for _, part in ipairs(parts) do
            local perItem = target.kind == "world" or part.random ~= nil
            local reps = perItem and part.qty or 1
            for _ = 1, reps do
                local d = part.data
                if part.random then
                    d = exports.loot:initialData(part.uname, part.random)
                end
                local row = { u = part.uname, n = perItem and 1 or part.qty, hp = part.hp, d = dataArg(d) }
                if target.kind == "world" then
                    at = at + 1
                    local s = spots[at]
                    row.k, row.x, row.y, row.z, row.rz = "world", s.x, s.y, s.z, s.rz
                    row.i, row.dim, row.despawn = target.i, target.dim, part.despawn
                elseif target.kind == "held" then
                    row.k, row.ch = "held", target.ch
                else
                    row.k, row.c = "container", target.c
                end
                rows[#rows + 1] = row
            end
        end
        return rows
    end

    -- for kits.lua: the same checks on a kit's rows
    items.checkSegment, items.validJson, items.hpFor = checkSegment, validJson, hpFor
    items.RAW_MAX, items.LOOT_TABLE_SET = RAW_MAX, LOOT_TABLE_SET

    local function refuse(p, action, recipientName, text, code)
        ctx.event(p, action, recipientName, nil, nil, { ok = false, code = code or "REFUSED" })
        items.answer(p, text, true)
    end

    -- The one create path. spec = { recipient = name|nil, dest = { kind, id }, segments = { { uname, qty, hp =
    -- { value, percent }, values, preset, random, rawData, despawnSeconds, dataText (server-side only: legacy and
    -- kit rows) } } }; opts = { kit = kit name (logged as kit_give), confirmed = true (skip the > 25 question) }.
    function items.executeSpec(p, lvl, spec, opts)
        opts = opts or {}
        local action = opts.kit and "kit_give" or "item_spawn"
        if not items.canEdit(p, lvl) then
            return ctx.event(p, action, nil, nil, nil, { ok = false, code = "NOT_ALLOWED" })
        end
        if not running("items") then
            return refuse(p, action, nil, "The items resource is not running.", "RESOURCE_DOWN")
        end
        if type(spec) ~= "table" or type(spec.segments) ~= "table" or #spec.segments == 0 then
            return refuse(p, action, nil, "Nothing to create.", "BAD_ARGS")
        end
        -- No recipient given: the caller, or while they spectate the player they watch (the caller is parked frozen
        -- and invisible then, so their own feet and hands mean nothing). @me is the caller even then, @spec the
        -- watched player.
        local recipient, spectated = p, false
        local given = type(spec.recipient) == "string" and spec.recipient:lower() or nil
        if given == "spec" or not given then
            local watched = items.spectated(p)
            if watched then
                recipient, spectated = watched, true
            elseif given then
                return refuse(p, action, nil, "You are not spectating anyone.", "NO_RECIPIENT")
            end
        elseif given ~= "me" then
            local entry, code = ctx.findEntry(p, spec.recipient)
            if not entry then
                local why = code == "AMBIGUOUS" and "'%s' matches more than one player; type more of the name."
                    or "No player named '%s' is online."
                return refuse(p, action, nil, string.format(why, tostring(spec.recipient)), "NO_RECIPIENT")
            end
            recipient = entry.player
        end
        if not isPlayer(recipient) then
            return refuse(p, action, nil, "Name a player to give the items to (@name).", "NO_RECIPIENT")
        end
        local rName = getPlayerName(recipient)
        local dest = type(spec.dest) == "table" and expr.DEST_KINDS[spec.dest.kind] and spec.dest or { kind = "world" }
        local lim = expr.limits(lvl)
        local lootLimits = exports.data:lootLimits() or {}
        local parts, total, keys, randomTable = {}, 0, {}, nil
        local seenKey = {}
        for _, seg in ipairs(spec.segments) do
            local part, err = checkSegment(seg, lvl, lootLimits)
            if not part then
                return refuse(p, action, rName, err, "BAD_SEGMENT")
            end
            if part.despawn and dest.kind ~= "world" then
                return refuse(p, action, rName, "despawn: is for world items only.", "BAD_SEGMENT")
            end
            total = total + part.qty
            parts[#parts + 1] = part
            for _, k in ipairs(part.keys) do
                if not seenKey[k] then
                    seenKey[k], keys[#keys + 1] = true, k
                end
            end
            randomTable = randomTable or part.random
        end
        if total > lim.qty then
            return refuse(
                p,
                action,
                rName,
                string.format("At most %d items per command at your level.", lim.qty),
                "QTY"
            )
        end
        if dest.kind == "world" and total > lim.world then
            return refuse(p, action, rName, string.format("At most %d world items per command.", lim.world), "QTY")
        end
        if dest.kind == "hands" and total > 1 then
            return refuse(p, action, rName, "Hands hold one item; use >inv or >bag for more.", "QTY")
        end
        if total > expr.CONFIRM_ABOVE and not opts.confirmed then
            local body = string.format("Create %d items for %s (>%s)?", total, rName, destLabel(dest))
            return ctx.openDialog(
                p,
                "itemSpawnConfirm",
                "msgbox",
                "Create items",
                body,
                { "Create", "Cancel" },
                function(accepted)
                    if accepted and isElement(p) then
                        local again = {}
                        for k, v in pairs(opts) do
                            again[k] = v
                        end
                        again.confirmed = true
                        items.executeSpec(p, ctx.level(p), spec, again)
                    end
                end
            )
        end
        local okBudget, budgetErr = items.spend(p, lvl, total)
        if not okBudget then
            return refuse(p, action, rName, budgetErr, "BUDGET")
        end
        resolveDest(recipient, dest, function(target, why)
            if not isElement(p) then
                return
            end
            if not target then
                return refuse(p, action, rName, why, "NO_DESTINATION")
            end
            if not isElement(recipient) and dest.kind ~= "c" then
                return refuse(p, action, rName, rName .. " left.", "NO_RECIPIENT")
            end
            local rows = buildRows(parts, target, total)
            if #rows > ROWS_MAX then
                return refuse(p, action, rName, "Too many different rows in one command; split it.", "TOO_MANY")
            end
            if not running("items") then
                return refuse(p, action, rName, "The items resource is not running.", "RESOURCE_DOWN")
            end
            items.call("staffCreateItems", function(_, code, payload)
                local ids = type(payload) == "table" and type(payload.ids) == "table" and payload.ids or {}
                local made = #ids
                if made == 0 then
                    code = type(payload) == "table" and payload.stopped_code or code
                    if isElement(p) then
                        refuse(p, action, rName, "Nothing created: " .. items.refuseText(code) .. ".", code)
                    end
                    return
                end
                local list = {}
                for _, part in ipairs(parts) do
                    list[#list + 1] = { uname = part.uname, n = part.qty }
                end
                local destText = destLabel(dest)
                local details
                if opts.kit then
                    details = catalog.details.kit("give", opts.kit, made, { dest = dest, recipient = rName })
                else
                    details = catalog.details.spawn(list, {
                        dest = dest,
                        recipient = recipient ~= p and rName or nil,
                        keys = keys,
                        random = randomTable and (randomTable == "staff" and true or randomTable) or nil,
                        ids = ids,
                    })
                end
                ctx.log(
                    p,
                    action,
                    rName,
                    ctx.accountId(recipient),
                    details,
                    { item_id = tonumber(ids[1]), count = made, ok = true }
                )
                local what = opts.kit and ("kit " .. opts.kit)
                    or (#parts == 1 and parts[1].uname or string.format("%d types", #parts))
                local stop = made < total and (payload and payload.stopped_code or code) or nil
                local head = stop and string.format("%d of %d created: %s.", made, total, items.refuseText(stop))
                    or string.format("Created %d x %s", made, what)
                local to = spectated and (" to " .. rName .. " (spectating)")
                    or (recipient ~= p and (" for " .. rName) or "")
                if isElement(p) then
                    items.answer(p, string.format("%s >%s%s: %s", head, destText, to, shortIds(ids)), stop ~= nil)
                end
                if opts.kit then
                    items.discordStaff(
                        string.format(
                            ":package: **%s** gave kit **%s** (%d items) to **%s**",
                            ctx.name(p),
                            opts.kit,
                            made,
                            rName
                        )
                    )
                else
                    local summary = {}
                    for _, it in ipairs(list) do
                        summary[#summary + 1] = it.uname .. (it.n > 1 and (" x" .. it.n) or "")
                    end
                    discordSpawn(p, lvl, catalog.cut(table.concat(summary, ", "), 120), tonumber(ids[1]))
                end
            end, p, rows)
        end)
    end

    -- ---------------------------------------------------------------------------------------------------------
    -- /additem

    -- A type query of a command -> one type. cb(uname) at once when the query is an exact uname, an exact name, a
    -- numeric id or matches one type only; when it matches several, never a guess: the staff list (ctx.openList)
    -- shows them best first and cb(uname) runs with the pick. No match says so with the three nearest names, closing
    -- the list says the command is cancelled; cb does not run then. o = { command = "/additem" (the title and the
    -- cancel line), query, guess = true (the legacy form: the first candidate, as ever), allowed = function() ->
    -- bool, checked again when the pick arrives }. The pending pick is kept here, per player: a newer one
    -- replaces it, a quit drops it.
    local PICK_MAX = 40
    local picking, pickSeq = {}, 0

    function items.chooseType(p, o, cb)
        local cat = items.catalog(ctx.lang(p))
        local res = resolve.resolve(o.query, cat, { guess = o.guess, strict = not o.guess, limit = PICK_MAX })
        if res.best then
            return cb(res.best)
        end
        picking[p] = nil
        if not res.ambiguous then
            local text = res.error or ("Unknown item '" .. tostring(o.query) .. "'")
            if #res.candidates == 0 and not tostring(o.query):match("^%s*%-?%d+%s*$") then
                local names = {}
                for i, c in ipairs(resolve.suggest(o.query, cat, 3)) do
                    names[i] = c.uname
                end
                if #names > 0 then
                    text = text .. ". Nearest: " .. table.concat(names, ", ")
                end
            end
            return items.answer(p, text, true)
        end
        local rows, known = {}, {}
        for i, c in ipairs(res.candidates) do
            local e = cat.byUname[c.uname]
            local category = e.category ~= "" and ("  [" .. e.category .. "]") or ""
            rows[i] = {
                id = c.uname,
                label = string.format("%s  —  %s  #%d%s", e.tname or e.name, c.uname, c.id, category),
            }
            known[c.uname] = true
        end
        pickSeq = pickSeq + 1
        local key = "itemtype" .. pickSeq
        local pick = { key = key }
        picking[p] = pick
        local title = string.format('%s: "%s" matches %d items', o.command, catalog.cut(o.query, 40), res.total)
        ctx.openList(p, key, title, rows, { "Select", "Cancel" }, function(rowId)
            if picking[p] ~= pick or not known[rowId] then
                return
            end
            picking[p] = nil
            ctx.closeList(p)
            if o.allowed and not o.allowed() then
                return
            end
            cb(rowId)
        end, function()
            if picking[p] == pick then
                picking[p] = nil
                items.answer(p, o.command .. " cancelled.", true)
            end
        end, { filter = "" })
    end

    -- chooseType over a parsed line's segments, left to right (a second ambiguous query asks after the first
    -- pick): each seg.query becomes seg.uname, every other token of the line stays as parsed; then done().
    function items.chooseSegments(p, spec, o, done)
        local segs = spec.segments
        local function step(i)
            while segs[i] and not segs[i].query do
                i = i + 1
            end
            if not segs[i] then
                return done()
            end
            local ask = { command = o.command, query = segs[i].query, guess = o.guess, allowed = o.allowed }
            items.chooseType(p, ask, function(uname)
                segs[i].uname = uname
                step(i + 1)
            end)
        end
        step(1)
    end

    -- A parsed line's kits (segments with .kit) replaced by their rows, then cb(spec) or cb(nil, reason).
    local function expandKits(lvl, spec, cb)
        local names, seen = {}, {}
        for _, seg in ipairs(spec.segments) do
            if seg.kit and not seen[seg.kit:lower()] then
                seen[seg.kit:lower()] = true
                names[#names + 1] = seg.kit
            end
        end
        if #names == 0 then
            return cb(spec)
        end
        if not ctx.kits or type(ctx.kits.load) ~= "function" then
            return cb(nil, "Kits are not available.")
        end
        ctx.kits.load(names, function(found)
            if not found then
                return cb(nil, "Could not read the kits (database error).")
            end
            local out = {}
            for _, seg in ipairs(spec.segments) do
                if seg.kit then
                    local kit = found[seg.kit:lower()]
                    if not kit then
                        return cb(nil, string.format("No kit named '%s' (/kit list).", seg.kit))
                    end
                    if lvl < kit.minLevel then
                        return cb(nil, string.format("Kit '%s' needs level %d.", kit.name, kit.minLevel))
                    end
                    for _, row in ipairs(kit.items) do
                        out[#out + 1] = {
                            uname = row.u,
                            qty = row.n * (seg.qty or 1),
                            hp = row.hp and { value = row.hp, percent = false } or nil,
                            dataText = row.d,
                            despawnSeconds = seg.despawnSeconds,
                        }
                    end
                    spec.kitName = spec.kitName or kit.name
                else
                    out[#out + 1] = seg
                end
            end
            spec.segments = out
            cb(spec)
        end)
    end

    -- Words typed after /additem (or built by /kit) -> a spawn. opts.kitCommand: /kit's own give (logged kit_give).
    function items.runWords(p, lvl, words, opts)
        opts = opts or {}
        if not items.canEdit(p, lvl) then
            return
        end
        local spec, err = expr.parse(words, { lootTables = LOOT_TABLE_SET })
        if not spec then
            return items.answer(p, err, true)
        end
        local ask = {
            command = opts.command or "/additem",
            guess = spec.legacy, -- the specifier form takes the first candidate, as it always did
            allowed = function()
                return isElement(p) and items.canEdit(p, ctx.level(p))
            end,
        }
        items.chooseSegments(p, spec, ask, function()
            local kitOnly = true
            for _, seg in ipairs(spec.segments) do
                if seg.query then
                    kitOnly = false
                    local def = items.def(seg.uname)
                    if spec.legacy then
                        seg.dataText, seg.rawData = seg.rawData, nil
                    else
                        seg.values, seg.pairs = seg.pairs, nil
                        local filled = seg.values or seg.preset or seg.random or seg.rawData
                        if not filled and #spec.segments == 1 and def then
                            -- a type with contents is chosen in the window (liquid, rounds, ...), as dev's picker did
                            if #contents.fields(def, items.contentsCtx(def)) > 0 then
                                return items.open(p, "types", { uname = seg.uname, query = seg.query })
                            end
                        end
                    end
                end
            end
            expandKits(ctx.level(p), spec, function(full, kitErr)
                if not isElement(p) then
                    return
                end
                if not full then
                    return items.answer(p, kitErr, true)
                end
                local kitName = (opts.kitCommand or kitOnly) and full.kitName or nil
                items.executeSpec(p, ctx.level(p), full, { kit = kitName })
            end)
        end)
    end

    ctx.command({
        name = "additem",
        aliases = { "spawnitem" },
        level = 3,
        playerOnly = true,
        usage = "/additem [item] [options]",
        help = "Alone: the Items window. Item words, then x5 hp:50% key=value =full ? @player >inv|hands|bag|open|"
            .. "trunk|glove|c:ID despawn:30m !kit, segments joined by +",
        fn = function(p, args, lvl)
            if #args == 0 then
                return items.open(p, "types")
            end
            items.runWords(p, lvl, args)
        end,
    })

    -- ---------------------------------------------------------------------------------------------------------
    -- The window

    ctx.net.handler("staffItemsRequested", function(player, tab, prefill)
        if ctx.level(player) < 1 then
            return
        end
        items.open(player, type(tab) == "string" and tab or "types", prefill)
    end, { rate = 2 })

    ctx.net.handler("staffItemsClosed", function(player)
        viewing[player] = nil
    end, { rate = 3 })

    local function str(v, max)
        return type(v) == "string" and v ~= "" and v:sub(1, max) or nil
    end

    local function intIn(v, lo, hi)
        v = tonumber(v)
        if not v or v ~= v then
            return nil
        end
        return math.max(lo, math.min(hi, math.floor(v)))
    end

    -- The window's spec rebuilt from nothing but checked scalars (no positions, no data from the client except
    -- the level-5 raw data, which executeSpec checks).
    local function cleanSpec(spec)
        if type(spec) ~= "table" or type(spec.segments) ~= "table" then
            return nil
        end
        local out = { recipient = str(spec.recipient, 32), segments = {} }
        local d = type(spec.dest) == "table" and spec.dest or {}
        local kind = type(d.kind) == "string" and expr.DEST_KINDS[d.kind] and d.kind or "world"
        out.dest = { kind = kind, id = intIn(d.id, 1, 2147483647) }
        if kind == "c" and not out.dest.id then
            return nil
        end
        if kind ~= "c" and kind ~= "trunk" and kind ~= "glove" then
            out.dest.id = nil
        end
        for i = 1, math.min(#spec.segments, expr.MAX_SEGMENTS) do
            local s = spec.segments[i]
            if type(s) ~= "table" or not str(s.uname, 32) then
                return nil
            end
            local seg = { uname = s.uname, qty = intIn(s.qty, 1, 200) or 1 }
            if type(s.hp) == "table" and tonumber(s.hp.value) then
                seg.hp = { value = math.max(0, math.min(1e6, tonumber(s.hp.value))), percent = s.hp.percent == true }
            end
            if type(s.values) == "table" then
                local values, n = {}, 0
                for k, v in pairs(s.values) do
                    n = n + 1
                    if n > 16 or type(k) ~= "string" or #k > 32 then
                        return nil
                    end
                    if type(v) == "number" and v == v then
                        values[k] = v
                    elseif type(v) == "string" then
                        values[k] = v:sub(1, 64)
                    end
                end
                seg.values = next(values) and values or nil
            end
            seg.preset = (s.preset == "full" or s.preset == "empty") and s.preset or nil
            if s.random == true then
                seg.random = true
            elseif type(s.random) == "string" and LOOT_TABLE_SET[s.random] then
                seg.random = s.random
            end
            if type(s.rawData) == "string" then
                if #s.rawData > RAW_MAX then
                    return nil
                end
                seg.rawData = s.rawData
            end
            if s.despawnSeconds ~= nil then
                seg.despawnSeconds = intIn(s.despawnSeconds, 1, DESPAWN_MAX)
            end
            out.segments[#out.segments + 1] = seg
        end
        return #out.segments > 0 and out or nil
    end

    ctx.net.handler("staffItemSpawnIssued", function(player, spec)
        local lvl = ctx.level(player)
        if lvl < 3 then
            return
        end
        local clean = cleanSpec(spec)
        if not clean then
            return items.answer(player, "That spawn request was malformed.", true)
        end
        items.executeSpec(player, lvl, clean, {})
    end, { rate = 2 })

    addEventHandler("onPlayerQuit", root, function()
        viewing[source] = nil
        budget[source] = nil
        picking[source] = nil
    end)

    return items
end
