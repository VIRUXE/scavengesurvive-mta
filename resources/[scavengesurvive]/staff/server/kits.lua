-- Item kits (/kit): named lists of item rows { u, n, hp, d } in staff_item_kits, given through the same create path
-- as /additem (server/items.lua executeSpec: restricted types, caps, duty). Level 3 lists and (on duty) gives a
-- kit, level 4 saves one from an /additem expression or from a player's loadout and deletes one. A kit holds at
-- most 40 items; its min_level is 4 when it holds an explosive or loot-limited type, else 3.
return function(ctx)
    local db = ctx.db
    local items = ctx.items
    local contents, expr, catalog = items.logic.contents, items.logic.expr, items.logic.catalog

    local KIT_MAX = 40
    local LIST_MAX = 200
    local RESERVED = { list = true, save = true, snap = true, del = true, delete = true }
    local USAGE = "/kit <name|list|save|snap|del> [options]"

    local LIST_SQL = "SELECT name, min_level, created_by_name, updated_at, items FROM staff_item_kits"
        .. " ORDER BY name LIMIT "
        .. LIST_MAX
    local SAVE_SQL = "INSERT INTO staff_item_kits (name, items, min_level, created_by_account_id, created_by_name)"
        .. " VALUES (?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE items = VALUES(items), min_level = VALUES(min_level),"
        .. " created_by_account_id = VALUES(created_by_account_id), created_by_name = VALUES(created_by_name)"
    local DELETE_SQL = "DELETE FROM staff_item_kits WHERE name = ?"
    local SNAP_SQL = "SELECT i.id, i.type_uname AS u, i.hitpoints AS hp, i.data AS d, 1 AS carried FROM items i"
        .. " WHERE i.holder_char_id = ?"
        .. " UNION ALL SELECT i.id, i.type_uname, i.hitpoints, i.data, 0 FROM items i WHERE i.container_id = ?"
        .. " UNION ALL SELECT i.id, i.type_uname, i.hitpoints, i.data, 0 FROM items i"
        .. " JOIN containers c ON c.id = i.container_id JOIN items b ON b.id = c.owner_item_id"
        .. " WHERE b.holder_char_id = ? AND b.holder_kind = 'bag'"
        .. " LIMIT 400"

    local function running(name)
        local res = getResourceFromName(name)
        return res and getResourceState(res) == "running" or false
    end

    local function validName(name)
        return type(name) == "string" and #name >= 1 and #name <= 24 and name:match("^[%w_%-]+$") ~= nil
    end

    -- A stored row checked: { u, n, hp, d } or nil.
    local function cleanRow(r)
        if type(r) ~= "table" or not items.def(r.u) then
            return nil
        end
        local n = math.floor(tonumber(r.n) or 1)
        if n < 1 or n > KIT_MAX then
            return nil
        end
        local d = type(r.d) == "string" and r.d ~= "" and r.d or nil
        if d and not items.validJson(d) then
            d = nil
        end
        return { u = r.u, n = n, hp = tonumber(r.hp) and math.floor(tonumber(r.hp)) or nil, d = d }
    end

    local function decodeItems(text)
        if type(text) ~= "string" then
            return {}
        end
        local list = fromJSON("[" .. text .. "]")
        local out = {}
        for _, r in ipairs(type(list) == "table" and list or {}) do
            local row = cleanRow(r)
            if row then
                out[#out + 1] = row
            end
        end
        return out
    end

    local function encodeItems(rows)
        return toJSON(rows, true):sub(2, -2)
    end

    local function kitFromRow(r)
        return {
            name = tostring(r.name),
            minLevel = tonumber(r.min_level) or 3,
            by = r.created_by_name or "",
            updated = tostring(r.updated_at or ""),
            items = decodeItems(r.items),
        }
    end

    local function countOf(rows)
        local n = 0
        for _, r in ipairs(rows) do
            n = n + r.n
        end
        return n
    end

    -- Identical rows (type, hp and data) merged into one with their counts added.
    local function merge(rows)
        local out, byKey = {}, {}
        for _, r in ipairs(rows) do
            local key = r.u .. "|" .. tostring(r.hp) .. "|" .. tostring(r.d)
            local had = byKey[key]
            if had then
                had.n = had.n + r.n
            else
                local copy = { u = r.u, n = r.n, hp = r.hp, d = r.d }
                byKey[key] = copy
                out[#out + 1] = copy
            end
        end
        return out
    end

    local function minLevelFor(rows)
        local limits = exports.data:lootLimits() or {}
        for _, r in ipairs(rows) do
            if catalog.restricted(items.def(r.u), limits) then
                return 4
            end
        end
        return 3
    end

    local M = {}

    -- cb(map) with map[lower-case name] = { name, minLevel, by, updated, items }, or cb(nil) on a database error.
    function M.load(names, cb)
        if type(names) ~= "table" or #names == 0 then
            return cb({})
        end
        local marks = {}
        for i = 1, #names do
            marks[i] = "?"
        end
        local sql = "SELECT name, min_level, created_by_name, updated_at, items FROM staff_item_kits WHERE name IN ("
            .. table.concat(marks, ", ")
            .. ")"
        db.query(sql, names, function(rows)
            if rows == false then
                return cb(nil)
            end
            local map = {}
            for _, r in ipairs(rows or {}) do
                local kit = kitFromRow(r)
                map[kit.name:lower()] = kit
            end
            cb(map)
        end)
    end

    function M.list(cb)
        db.query(LIST_SQL, {}, function(rows)
            local out = {}
            for _, r in ipairs(rows or {}) do
                out[#out + 1] = kitFromRow(r)
            end
            cb(out, rows ~= false)
        end)
    end

    local function sendList(p)
        M.list(function(list)
            if isElement(p) then
                triggerClientEvent(p, "staffItemKitsShown", p, list)
            end
        end)
    end

    local function refuse(p, action, name, text, code)
        ctx.event(p, action, nil, nil, name and ("kit " .. tostring(name)) or nil, { ok = false, code = code })
        items.answer(p, text, true)
    end

    local function needLevel(p, lvl, need, action, name)
        if lvl >= need then
            return true
        end
        refuse(p, action, name, string.format("That needs level %d.", need), "LEVEL")
        return false
    end

    -- Stores rows as kit `name`; then(okText) after the write. from = the snapped player's name (snap only).
    local function store(p, name, rows, from, action)
        rows = merge(rows)
        local count = countOf(rows)
        if count == 0 then
            return refuse(p, action, name, "Nothing to save in the kit.", "EMPTY")
        end
        if count > KIT_MAX then
            return refuse(
                p,
                action,
                name,
                string.format("A kit holds at most %d items (%d given).", KIT_MAX, count),
                "QTY"
            )
        end
        local minLevel = minLevelFor(rows)
        local params = { name, encodeItems(rows), minLevel, ctx.accountId(p), ctx.name(p):sub(1, 24), n = 5 }
        db.exec(SAVE_SQL, params, function(ok)
            if not isElement(p) then
                return
            end
            if not ok then
                return refuse(p, action, name, "Could not save the kit (database error).", "DB_ERROR")
            end
            local details = catalog.details.kit(action == "kit_snap" and "snap" or "save", name, count, { from = from })
            ctx.log(p, "kit_save", from, nil, details)
            items.answer(p, string.format("Saved kit '%s': %d items, level %d to give.", name, count, minLevel))
            items.discordStaff(
                string.format(":package: **%s** saved kit **%s** (%d items)", ctx.name(p), name, count)
                    .. (from and (" from **" .. from .. "**") or "")
            )
            sendList(p)
        end)
    end

    -- "expr + expr" (the /additem grammar without @, >, ?, despawn or kits) -> cb(rows) or cb(nil, reason). A type
    -- query matching several types asks in the staff list first (items.chooseSegments); cancelling it never calls cb.
    local function rowsFromLine(p, words, cb)
        local spec, err = expr.parse(words, { lootTables = items.LOOT_TABLE_SET })
        if not spec then
            return cb(nil, err)
        end
        if spec.legacy then
            return cb(nil, "Use the new form (key=value) in a kit, not the specifier form.")
        end
        if spec.recipient or spec.dest.kind ~= "world" then
            return cb(nil, "A kit line takes no @player or >destination; give them with /kit <name>.")
        end
        for _, seg in ipairs(spec.segments) do
            if seg.kit then
                return cb(nil, "A kit cannot hold another kit.")
            end
            if seg.random or seg.despawnSeconds then
                return cb(nil, "A kit stores fixed contents: no ? random data or despawn:.")
            end
        end
        local function build()
            local lootLimits = exports.data:lootLimits() or {}
            local rows = {}
            for _, seg in ipairs(spec.segments) do
                local part, perr = items.checkSegment({
                    uname = seg.uname,
                    qty = seg.qty,
                    hp = seg.hp,
                    values = seg.pairs,
                    preset = seg.preset,
                    rawData = seg.rawData,
                }, ctx.level(p), lootLimits)
                if not part then
                    return nil, perr
                end
                rows[#rows + 1] = { u = part.uname, n = part.qty, hp = part.hp, d = part.data }
            end
            return rows
        end
        local ask = {
            command = "/kit save",
            allowed = function()
                return isElement(p) and ctx.level(p) >= 4
            end,
        }
        items.chooseSegments(p, spec, ask, function()
            cb(build())
        end)
    end

    -- Rows the window sent: types checked, counts bounded, data only as the type's contents fields allow (raw
    -- data passes at level 5 only).
    local function rowsFromClient(lvl, list)
        if type(list) ~= "table" or #list == 0 or #list > KIT_MAX then
            return nil, "Bad kit contents."
        end
        local rows = {}
        for i = 1, #list do
            local r = list[i]
            local def = type(r) == "table" and type(r.u) == "string" and items.def(r.u)
            if not def then
                return nil, "Bad kit contents (unknown type)."
            end
            local n = math.floor(tonumber(r.n) or 1)
            if n < 1 or n > KIT_MAX then
                return nil, "Bad kit contents (count)."
            end
            local hp = tonumber(r.hp) and items.hpFor(def, { value = tonumber(r.hp) }) or nil
            local d = r.d
            if type(d) == "table" then
                d = toJSON(d, true):sub(2, -2)
            end
            if type(d) ~= "string" or d == "" then
                d = nil
            end
            if d and lvl < ctx.logic.MAX_LEVEL then
                -- below level 5 only what the type's contents fields can express survives
                local cctx = items.contentsCtx(def)
                if #contents.fields(def, cctx) == 0 or #d > items.RAW_MAX then
                    d = nil
                else
                    d = contents.encode(def, contents.decode(def, cctx, fromJSON(d)), cctx)
                end
            elseif d and not items.validJson(d) then
                return nil, "Bad kit contents (data)."
            end
            rows[#rows + 1] = { u = def.uname, n = n, hp = hp, d = d }
        end
        return rows
    end

    function M.save(p, lvl, name, words, list)
        if not needLevel(p, lvl, 4, "kit_save", name) then
            return
        end
        if not validName(name) or RESERVED[name:lower()] then
            return refuse(p, "kit_save", name, "Kit names are 1-24 letters, digits, _ or -.", "BAD_NAME")
        end
        local function save(rows, err)
            if not rows then
                return refuse(p, "kit_save", name, err, "BAD_KIT")
            end
            store(p, name, rows, nil, "kit_save")
        end
        if words then
            rowsFromLine(p, words, save)
        else
            save(rowsFromClient(lvl, list))
        end
    end

    -- The player's hands, gear, inventory and worn bag contents (live copies for what they carry).
    function M.snap(p, lvl, name, query)
        if not needLevel(p, lvl, 4, "kit_save", name) then
            return
        end
        if not validName(name) or RESERVED[name:lower()] then
            return refuse(p, "kit_save", name, "Kit names are 1-24 letters, digits, _ or -.", "BAD_NAME")
        end
        local target = p
        if query and query ~= "" then
            target = ctx.findPlayer(p, query)
            if not target then
                return refuse(p, "kit_save", name, string.format("No player '%s' online.", query), "NO_PLAYER")
            end
        end
        local charId = exports.character:getCharacterId(target)
        if not charId then
            return refuse(p, "kit_save", name, getPlayerName(target) .. " has no character loaded.", "NO_CHARACTER")
        end
        local inv = tonumber(exports.character:getInventoryContainerId(target)) or 0
        local from = getPlayerName(target)
        db.query(SNAP_SQL, { charId, inv, charId }, function(dbRows)
            if not isElement(p) then
                return
            end
            if dbRows == false then
                return refuse(p, "kit_save", name, "Could not read the loadout (database error).", "DB_ERROR")
            end
            local live = running("items")
            local rows, dropped = {}, 0
            for _, r in ipairs(dbRows or {}) do
                local u, hp, d = r.u, tonumber(r.hp), type(r.d) == "string" and r.d ~= "" and r.d or nil
                if tonumber(r.carried) == 1 and live then
                    local mem = exports.items:staffLiveItem(tonumber(r.id))
                    if type(mem) == "table" then
                        hp = tonumber(mem.hp) or hp
                        if type(mem.data) == "table" then
                            d = toJSON(mem.data, true):sub(2, -2)
                        elseif type(mem.data) == "string" and mem.data ~= "" then
                            d = mem.data
                        end
                    end
                end
                if d and (#d > items.RAW_MAX or not items.validJson(d)) then
                    d, dropped = nil, dropped + 1
                end
                if items.def(u) then
                    rows[#rows + 1] = { u = u, n = 1, hp = hp and math.floor(hp) or nil, d = d }
                end
            end
            if dropped > 0 then
                items.answer(p, string.format("%d item(s) had data too large to keep; saved empty.", dropped))
            end
            store(p, name, rows, from, "kit_snap")
        end)
    end

    function M.delete(p, lvl, name)
        if not needLevel(p, lvl, 4, "kit_delete", name) then
            return
        end
        if not validName(name) then
            return refuse(p, "kit_delete", name, "No such kit.", "BAD_NAME")
        end
        local body = string.format("Delete the kit '%s'?", name)
        ctx.openDialog(p, "kitDelete", "msgbox", "Delete kit", body, { "Delete", "Cancel" }, function(accepted)
            if not accepted or not isElement(p) then
                return
            end
            if ctx.level(p) < 4 then
                return refuse(p, "kit_delete", name, "That needs level 4.", "LEVEL")
            end
            db.exec(DELETE_SQL, { name }, function(ok, _, affected)
                if not isElement(p) then
                    return
                end
                if not ok then
                    return refuse(p, "kit_delete", name, "Could not delete the kit (database error).", "DB_ERROR")
                end
                if (tonumber(affected) or 0) == 0 then
                    return refuse(p, "kit_delete", name, string.format("No kit named '%s'.", name), "NOT_FOUND")
                end
                ctx.log(p, "kit_delete", nil, nil, catalog.details.kit("delete", name))
                items.answer(p, string.format("Deleted kit '%s'.", name))
                items.discordStaff(string.format(":wastebasket: **%s** deleted kit **%s**", ctx.name(p), name))
                sendList(p)
            end)
        end)
    end

    -- Gives a kit: the /additem path with "!name" and the given options, logged as kit_give.
    function M.give(p, lvl, name, optionWords)
        if not validName(name) then
            return items.answer(p, string.format("No kit named '%s' (/kit list).", tostring(name)), true)
        end
        local words = { "!" .. name }
        for _, w in ipairs(optionWords or {}) do
            words[#words + 1] = w
        end
        items.runWords(p, lvl, words, { kitCommand = true })
    end

    local function listInChat(p)
        M.list(function(list, ok)
            if not isElement(p) then
                return
            end
            if not ok then
                return items.answer(p, "Could not read the kits (database error).", true)
            end
            if #list == 0 then
                return ctx.say(p, " >  No kits yet (/kit save <name> <items>).")
            end
            local parts = {}
            for _, k in ipairs(list) do
                parts[#parts + 1] = string.format("%s (%d, L%d)", k.name, countOf(k.items), k.minLevel)
            end
            ctx.say(p, " >  Kits:")
            -- chat drops long lines: four kits a line
            for i = 1, #parts, 4 do
                ctx.say(p, " >    %s", table.concat(parts, ", ", i, math.min(i + 3, #parts)))
            end
        end)
    end

    ctx.command({
        name = "kit",
        level = 3,
        playerOnly = true,
        usage = USAGE,
        help = "Give a kit (on duty; options as /additem: @player >inv x2), list them; level 4: save <name> <items"
            .. " + items>, snap <name> [player], del <name>",
        fn = function(p, args, lvl)
            local sub = args[1] and args[1]:lower() or nil
            if not sub then
                return items.open(p, "kits")
            end
            if sub == "list" then
                return listInChat(p)
            end
            if sub == "save" then
                if not args[2] or not args[3] then
                    return ctx.say(p, " >  Usage: /kit save <name> <item options + item options ...>")
                end
                return M.save(p, lvl, args[2], { unpack(args, 3) })
            end
            if sub == "snap" then
                if not args[2] then
                    return ctx.say(p, " >  Usage: /kit snap <name> [player]")
                end
                return M.snap(p, lvl, args[2], args[3])
            end
            if sub == "del" or sub == "delete" then
                if not args[2] then
                    return ctx.say(p, " >  Usage: /kit del <name>")
                end
                return M.delete(p, lvl, args[2])
            end
            M.give(p, lvl, args[1], { unpack(args, 2) })
        end,
    })

    ctx.net.handler("staffItemKitsRequested", function(player)
        if ctx.level(player) >= 3 then
            sendList(player)
        end
    end, { rate = 2 })

    local function str(v, max)
        return type(v) == "string" and v ~= "" and v:sub(1, max) or nil
    end

    ctx.net.handler("staffItemKitActionIssued", function(player, sub, name, payload)
        local lvl = ctx.level(player)
        if lvl < 3 then
            return
        end
        sub = str(sub, 8)
        name = str(name, 24)
        payload = type(payload) == "table" and payload or {}
        if not name then
            return items.answer(player, "Name the kit.", true)
        end
        if sub == "give" then
            local words = {}
            local recipient = str(payload.recipient, 32)
            if recipient and recipient:match("^%S+$") then
                words[#words + 1] = "@" .. recipient
            end
            local dest = type(payload.dest) == "table" and payload.dest or nil
            if dest and type(dest.kind) == "string" and expr.DEST_KINDS[dest.kind] then
                local id = tonumber(dest.id)
                id = id and id >= 1 and id <= 2147483647 and math.floor(id) or nil
                words[#words + 1] = ">" .. dest.kind .. (id and (":" .. id) or "")
            end
            M.give(player, lvl, name, words)
            sendList(player)
        elseif sub == "save" then
            if type(payload.line) == "string" then
                local words = expr.words(payload.line:sub(1, 1024))
                M.save(player, lvl, name, words)
            else
                M.save(player, lvl, name, nil, payload.items)
            end
        elseif sub == "snap" then
            M.snap(player, lvl, name, str(payload.player, 32))
        elseif sub == "del" then
            M.delete(player, lvl, name)
        end
    end, { rate = 2 })

    ctx.kits = M
    return M
end
