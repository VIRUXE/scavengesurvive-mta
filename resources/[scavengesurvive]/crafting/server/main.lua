local spatial = loadstring(exports.lib:getModule("spatial"), "=lib/spatial.lua")()
-- Crafting system: in-hand combine, ground construction, deconstruction, and workbench crafting.
-- Ported from upstream Scavenge & Survive (core/world/craft-construct.pwn, core/item/workbench.pwn).
local db = assert(loadstring(exports.lib:getModule("db"), "=lib/db.lua"))()
local net = assert(loadstring(exports.lib:getModule("net"), "=lib/net.lua"))()
local util = assert(loadstring(exports.lib:getModule("util"), "=lib/util.lua"))()
local lang = assert(loadstring(exports.lib:getModule("lang"), "=lib/lang.lua"))()
local log = assert(loadstring(exports.lib:getModule("log"), "=lib/log.lua"))()
db.connect("crafting")

local function loadModule(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=crafting/" .. path))()
end

local craft = loadModule("shared/logic/craft.lua")
local activeHold = {} -- player -> { timer = timer, action = string }

local function charId(player)
    return exports.character:getCharacterId(player)
end

local function toast(player, code)
    triggerClientEvent(player, "toastShown", player, code)
end

-- the end of a craft that asked the database for its result: crafting.finished or crafting.failed with the recipe,
-- the input unames and the output, plus the item.created of the result. fields: recipe, mode, inputs, input_ids,
-- output_uname and optionally x y z int dim; ok, code and output_id come from the db.call result (false = DB failure)
local function logCraft(player, res, fields)
    local ok = res and res.ok or false
    fields.player = player
    fields.ok = ok
    fields.code = res and res.code or "DB_ERROR"
    fields.output_id = ok and res.payload and tonumber(res.payload.item_id) or nil
    log.event(ok and "crafting.finished" or "crafting.failed", fields, fields.code == "DB_ERROR" and "warn" or "info")
    log.event("item.created", {
        player = player,
        item_id = fields.output_id,
        uname = fields.output_uname,
        source = "craft",
        recipe = fields.recipe,
        ok = ok,
        code = fields.code,
        x = fields.x,
        y = fields.y,
        z = fields.z,
        int = fields.int,
        dim = fields.dim,
    })
end

-- a craft that stopped before the database was asked (missing tool, parts moved, set changed)
local function logCraftRefused(player, code, fields)
    fields.player = player
    fields.ok = false
    fields.code = code
    log.event("crafting.failed", fields)
end

-- a Key row's cut code (data as the vehicles resource writes it, toJSON({ code, model })), or nil for a blank key
local function keyCode(data)
    local t = type(data) == "string" and fromJSON(data)
    if type(t) == "table" and type(t[1]) == "table" then
        t = t[1]
    end
    return type(t) == "table" and tonumber(t.code) or nil
end

-- an item's data as a table (a row's JSON string or the held item's table, either JSON shape)
local function dataTable(data)
    local t = type(data) == "string" and fromJSON(data) or data
    if type(t) == "table" and type(t[1]) == "table" then
        t = t[1]
    end
    return type(t) == "table" and t or {}
end

-- how many of each type a list of item rows holds: { uname = n }
local function rowCounts(rows)
    local out = {}
    for _, r in ipairs(rows) do
        out[r.type_uname] = (out[r.type_uname] or 0) + 1
    end
    return out
end

-- a combine recipe's lock code, by hand or on a Workbench: the result takes the copyData ingredient's (srcData, that
-- item's data), or the rekey ingredient and the result, a Key, both get a new one. Returns the code that refuses it
-- (a keyed padlock needs its key cut; a combination one has its code, but goes on open), else nil, the result's data
-- and the rekeyed ingredient's
local function lockData(r, srcData)
    if r.copyData then
        local src = dataTable(srcData)
        local code, combo = tonumber(src.code), src.combo and tostring(src.combo)
        local refused = (r.copyData == "Padlock" and not code and "items.lock.padlockNoKey")
            or (r.copyData == "ComboPadlock" and (tonumber(src.shut) == 1 or src.shut == true) and "COMBOSHUT")
        if refused then
            return refused
        end
        return nil, code and { code = code } or { combo = combo or "0000" }
    elseif r.rekey then
        local code = math.random(100000, 999999)
        return nil, { code = code }, { code = code }
    end
    return nil, r.result.data
end

-- a recipe whose result has data (the Lock and Chain's cut) refuses an ingredient of the result's type that already
-- has it: cutting a cut lock would only burn the kit
local function alreadyDone(r, a, b)
    local want = r.result.data
    if not want then
        return false
    end
    for _, it in ipairs({ a, b }) do
        if it.uname == r.result.uname then
            local d = dataTable(it.data)
            for k, v in pairs(want) do
                if d[k] == v then
                    return true
                end
            end
        end
    end
    return false
end

-- upstream craft-construct.pwn plays BOMBER/BOM_Plant_Loop while a construction or removal holds and clears it after
local function playHoldAnim(player)
    setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true, false, false, false)
end

local function clearHoldAnim(player)
    if isElement(player) then
        setPedAnimation(player)
    end
end

local function cancelHold(player)
    local h = activeHold[player]
    if h then
        if isTimer(h.timer) then
            killTimer(h.timer)
        end
        activeHold[player] = nil
        if h.anim then
            clearHoldAnim(player)
        end
        triggerClientEvent(player, "craftHoldStopped", player)
        triggerClientEvent(player, "itemHoldTargetsCleared", player)
    end
end

-- the client lets go of the interact key (or walks off) mid-hold: the job stops where it is
net.handler("craftHoldCancelRequested", function(player)
    cancelHold(player)
end, { rate = 5 })

addEventHandler("onPlayerQuit", root, function()
    cancelHold(source)
end)

addEventHandler("characterDied", root, function()
    cancelHold(source)
end)

-- 1. In-Hand Combine: Combine held item with an inventory item
net.handler("combineRequested", function(player, invItemId)
    local cid = charId(player)
    invItemId = tonumber(invItemId)
    if not cid or not invItemId then
        return
    end
    local held = exports.items:getHeld(player)
    if not held then
        return toast(player, "NOT_HELD")
    end
    local openId = exports.items:getOpenContainerId(player, true) or -1
    -- an item in the character's own inventory or worn bag, or in the trunk, box or crate open in reach (upstream
    -- combined in any container dialog; craft_combine checks the same reach), never a snack machine's or a machine's;
    -- a stale list or forged id must not reach anyone else's
    db.one(
        "SELECT i.id, i.type_uname AS uname, i.container_id, i.data FROM items i "
            .. "JOIN containers c ON c.id = i.container_id LEFT JOIN items owner ON owner.id = c.owner_item_id "
            .. "WHERE i.id = ? AND (c.owner_char_id = ? OR owner.holder_char_id = ? OR c.id = ?)",
        { invItemId, cid, cid, openId },
        function(row, c)
            if not isElement(c.player) or not row then
                return
            end
            local match = craft.matchCombine(c.held.uname, row.uname)
            if not match then
                local heldType = exports.data:itemType(c.held.uname)
                local invType = exports.data:itemType(row.uname)
                local heldExp = heldType and heldType.explosive
                local invExp = invType and invType.explosive
                if
                    (c.held.uname == "MobilePhone" and invExp and invExp.trigger == "RADIO")
                    or (row.uname == "MobilePhone" and heldExp and heldExp.trigger == "RADIO")
                then
                    local expRes = getResourceFromName("explosives")
                    if expRes and getResourceState(expRes) == "running" then
                        return exports.explosives:linkPhoneBomb(c.player, c.held, row)
                    end
                end
                -- a padlock locked onto its chain is past re-keying
                local pair = { [c.held.uname] = true, [row.uname] = true }
                if pair.WheelLock and pair.LocksmithKit then
                    return toast(c.player, "items.lock.chainNoRekey")
                end
                return toast(c.player, "NO_RECIPE")
            end
            local r = match.recipe
            local inputs = { c.held.uname, row.uname }
            if alreadyDone(r, c.held, row) then
                logCraftRefused(c.player, "ALREADY_DONE", {
                    recipe = r.name,
                    mode = "combine",
                    inputs = inputs,
                    input_ids = { c.held.id, row.id },
                    output_uname = r.result.uname,
                })
                return toast(c.player, "NO_RECIPE")
            end
            -- a lock code: the result takes the named ingredient's (copyData), or the named kept ingredient and the
            -- result, a Key, both get a new one (rekey)
            local src = r.copyData and (c.held.uname == r.copyData and c.held or row)
            local refused, resultData, keptData = lockData(r, src and src.data)
            if refused then
                logCraftRefused(c.player, refused, {
                    recipe = r.name,
                    mode = "combine",
                    inputs = inputs,
                    input_ids = { c.held.id, row.id },
                    output_uname = r.result.uname,
                })
                return toast(c.player, refused)
            end
            local kept = r.rekey and (c.held.uname == r.rekey and c.held or row) or nil
            local logFields = {
                recipe = r.name,
                mode = "combine",
                inputs = inputs,
                input_ids = { c.held.id, row.id },
                output_uname = r.result.uname,
                character_id = c.cid,
                rekeyed_id = kept and kept.id or nil,
            }
            local resultJson = resultData and toJSON(resultData) or nil
            -- one craft_combine call: the used-up inputs go, a re-keyed one takes its new code and the result appears
            -- (in the hand when the held one is used up, else in the other's container) together, or nothing changes;
            -- two separate destroys and a create could leave one input gone with no result, or a result with an input
            -- kept
            local params = {
                c.cid,
                c.held.id,
                row.id,
                c.openId > 0 and c.openId or nil,
                match.consumeA and 1 or 0,
                match.consumeB and 1 or 0,
                r.result.uname,
                resultJson,
                kept and kept.id or nil,
                keptData and toJSON(keptData) or nil,
                n = 10,
            }
            db.call("craft_combine", params, function(res, c2)
                logCraft(c2.player, res, logFields)
                if not isElement(c2.player) then
                    return
                end
                if not res or not res.ok then
                    return toast(c2.player, res and res.code or "DB_ERROR")
                end
                local p = res.payload or {}
                local newId = tonumber(p.item_id)
                if match.consumeA then
                    triggerEvent("itemDestroyed", resourceRoot, c.held.id)
                end
                if match.consumeB then
                    triggerEvent("itemDestroyed", resourceRoot, row.id)
                end
                if newId then
                    triggerEvent("itemCreated", resourceRoot, newId)
                end
                if tonumber(p.held) == 1 and newId then
                    local def = exports.data:itemType(r.result.uname)
                    exports.items:setHeld(c2.player, {
                        id = newId,
                        uname = r.result.uname,
                        hp = def and def.maxHitpoints or 5,
                        data = resultData or {},
                    })
                end
                -- the hand's copy is written back when the item leaves it: it has to hold the new code too
                if kept and kept.id == c.held.id then
                    exports.items:updateHeldData(c2.player, keptData)
                end
                exports.items:sendInventory(c2.player)
                -- a Combination Lock and Chain keeps its padlock's code, and the vehicle it locks opens only to it:
                -- say the code now, while the player can still note it (a player lost a bike to an unset code)
                local combo = r.copyData == "ComboPadlock" and resultData and resultData.combo
                toast(c2.player, combo and ("COMBOCHAIN_MADE:" .. combo) or (r.rekey and "KEY_CRAFTED" or "CRAFTED"))
            end, { player = c.player })
        end,
        { player = player, held = held, cid = cid, openId = openId }
    )
end, { rate = 3 })

-- 2. Ground Construction: Combine ground ingredients with held tool
-- furnitureId (items, #148): the desk or table the interact key was on; with nothing to build the tool goes on it
local function tryGroundCraft(player, _cid, held, px, py, pz, rz, int, dim, quiet, furnitureId)
    local toolUname = held and held.uname
    local query = "SELECT i.id, i.type_uname, i.x, i.y, i.z, i.data FROM world_items_pos p "
        .. "JOIN items i ON i.id = p.item_id "
        .. "WHERE "
        .. spatial.bounds(px, py, 2.5)
        .. " AND ST_Distance(p.pos, POINT(?, ?)) <= 2.5 "
        .. "AND i.container_id IS NULL AND i.holder_char_id IS NULL "
        .. "AND IFNULL(i.interior, 0) = ? AND IFNULL(i.dimension, 0) = ?"
    db.query(query, { px, py, int or 0, dim or 0 }, function(rows, c)
        if not isElement(c.player) then
            return
        end
        if not rows or #rows == 0 then
            if c.furnitureId then
                exports.items:placeOnFurniture(c.player, c.furnitureId)
            end
            return
        end
        local counts = {}
        local itemsByUname = {}
        for _, r in ipairs(rows) do
            counts[r.type_uname] = (counts[r.type_uname] or 0) + 1
            itemsByUname[r.type_uname] = itemsByUname[r.type_uname] or {}
            table.insert(itemsByUname[r.type_uname], r)
        end
        local matches = craft.matchGround(counts, c.toolUname)
        if #matches == 0 then
            if c.furnitureId then
                return exports.items:placeOnFurniture(c.player, c.furnitureId)
            end
            if c.quiet then
                return
            end
            -- upstream workbench.pwn OnPlayerConstruct: a workbench set on the ground with its tool says so
            if craft.matchNeedsWorkbench(counts, c.toolUname) then
                return toast(c.player, "crafting.craft.needWorkbench")
            end
            return toast(c.player, "NO_RECIPE")
        end
        local recipe = matches[1]
        -- a key copy uses up a blank key first and keeps the cut one, whose data the copy then takes
        local source
        if recipe.copyData then
            local list = itemsByUname[recipe.copyData]
            table.sort(list, function(a, b)
                return (keyCode(a.data) and 1 or 0) < (keyCode(b.data) and 1 or 0)
            end)
            source = keyCode(list[#list].data) and list[#list].data or nil
            -- the copy starts unnamed: the name a player gave the cut key stays on that key
            local cut = source and dataTable(source)
            if cut and cut.name ~= nil then
                local plain = {}
                for k, v in pairs(cut) do
                    plain[k] = v
                end
                plain.name = nil
                source = toJSON(plain, true):sub(2, -2)
            end
        end
        -- the rows the set takes: consumed ones from the front of each type's list (the blank keys), kept ones from
        -- the back (the cut key)
        local used, consumed = {}, {}
        for _, ing in ipairs(recipe.ingredients) do
            local list = itemsByUname[ing.uname] or {}
            for i = 1, ing.count do
                local it = ing.keep and list[#list + 1 - i] or list[i]
                if it then
                    used[#used + 1] = it
                    if not ing.keep then
                        consumed[#consumed + 1] = it
                    end
                end
            end
        end
        local inputNames, consumedIds = {}, {}
        for i, it in ipairs(used) do
            inputNames[i] = it.type_uname
        end
        for i, it in ipairs(consumed) do
            consumedIds[i] = it.id
        end
        -- upstream craft-construct.pwn OnHoldActionFinish: the result stands at the mean position of the parts
        local sx, sy, sz, n = 0, 0, 0, 0
        for _, it in ipairs(used) do
            local ix, iy, iz = tonumber(it.x), tonumber(it.y), tonumber(it.z)
            if ix and iy and iz then
                sx, sy, sz, n = sx + ix, sy + iy, sz + iz, n + 1
            end
        end
        local mx, my, mz = px, py, pz - 0.8
        if n > 0 then
            mx, my, mz = sx / n, sy / n, sz / n
        end
        cancelHold(c.player)
        -- upstream craft-construct.pwn: the skill is the result's uniqueid, its value shortens the build time
        local ms = exports.character:skillTimeModifier(c.player, recipe.buildTime, recipe.result.uname)
        local label =
            lang.formatFor(c.player, "crafting.progress.constructing", lang.itemName(recipe.result.uname, c.player))
        triggerClientEvent(c.player, "craftHoldStarted", c.player, label, ms)
        -- the parts stay outlined while the hold lasts (items itemHoldTargetsShown)
        local partIds = {}
        for i, it in ipairs(used) do
            partIds[i] = tonumber(it.id)
        end
        triggerClientEvent(c.player, "itemHoldTargetsShown", c.player, partIds, ms)
        playHoldAnim(c.player)
        -- the parts that get used up, as the JSON array craft_ground takes
        local idsJson = "[" .. table.concat(consumedIds, ",") .. "]"
        local function finish(pl, rec, crz, cint, cdim, src)
            -- one craft_ground call: upstream's rule that every part must still lie there, or nothing is built (a
            -- part picked up mid-build would otherwise come out twice), checked and acted on in one transaction
            local args = { idsJson, rec.result.uname, src, mx, my, mz, crz, cint, cdim, n = 9 }
            local ctx = { player = pl, skill = rec.result.uname, tweak = rec.tweak ~= false, defence = rec.defence }
            ctx.logFields = {
                recipe = rec.name,
                mode = "ground",
                inputs = inputNames,
                input_ids = consumedIds,
                output_uname = rec.result.uname,
                tool = rec.tool,
                x = math.floor(mx),
                y = math.floor(my),
                z = math.floor(mz),
                int = cint,
                dim = cdim,
            }
            local function onCreated(res, c2)
                logCraft(c2.player, res, c2.logFields)
                if not isElement(c2.player) then
                    return
                end
                if res and res.ok then
                    local newId = res.payload and tonumber(res.payload.item_id)
                    for _, id in ipairs(consumedIds) do
                        exports.items:forgetWorldItem(id)
                        triggerEvent("itemDestroyed", resourceRoot, id)
                    end
                    if newId then
                        triggerEvent("itemCreated", resourceRoot, newId)
                    end
                    exports.items:refreshPlayer(c2.player)
                    exports.character:gainSkill(c2.player, c2.skill)
                    toast(c2.player, "CRAFTED")
                    -- upstream: the builder nudges the new item into place (building, #133), a set marked
                    -- .defence = true becoming a defence lying flat first (ConvertItemToDefenceItem, pose 0)
                    local building = c2.tweak and newId and getResourceFromName("building")
                    if building and getResourceState(building) == "running" then
                        exports.building:tweakItem(c2.player, newId, c2.defence)
                    end
                elseif res and res.code == "PARTS_MOVED" then
                    return -- a part left the ground during the hold: nothing is built, nothing is lost
                else
                    toast(c2.player, res and res.code or "DB_ERROR")
                end
            end
            db.call("craft_ground", args, onCreated, ctx)
        end
        local timer = setTimer(function(pl)
            activeHold[pl] = nil
            if not isElement(pl) then
                return
            end
            clearHoldAnim(pl)
            local curHeld = exports.items:getHeld(pl)
            if recipe.tool and (not curHeld or curHeld.uname ~= recipe.tool) then
                logCraftRefused(pl, "NEED_TOOL", {
                    recipe = recipe.name,
                    mode = "ground",
                    inputs = inputNames,
                    output_uname = recipe.result.uname,
                    tool = recipe.tool,
                })
                return toast(pl, "NEED_TOOL")
            end
            finish(pl, recipe, rz, int, dim, source)
        end, ms, 1, c.player)
        activeHold[c.player] = { timer = timer, action = "construct", anim = true }
    end, { player = player, toolUname = toolUname, quiet = quiet, furnitureId = furnitureId })
end

-- 3. Deconstruction: Dismantle world item with Crowbar. targetId: the item the player's HUD outlined (items
-- nearbyCrowbarTarget); only that one is taken apart, still within reach. Without one the nearest is.
local CROWBAR_TARGETS = "'" .. table.concat(craft.deconstructables("Crowbar"), "', '") .. "'"

local function tryDeconstruct(player, _cid, held, px, py, _pz, _rz, int, dim, targetId)
    if not held or held.uname ~= "Crowbar" then
        return
    end
    targetId = tonumber(targetId)
    if targetId and (targetId <= 0 or targetId % 1 ~= 0 or targetId > 2147483647) then
        return
    end
    local query = "SELECT i.id, i.type_uname, i.x, i.y, i.z FROM world_items_pos p "
        .. "JOIN items i ON i.id = p.item_id "
        .. "WHERE "
        .. spatial.bounds(px, py, 2.5)
        .. " AND ST_Distance(p.pos, POINT(?, ?)) <= 2.5 "
        .. "AND i.type_uname IN ("
        .. CROWBAR_TARGETS
        .. ") AND i.container_id IS NULL AND i.holder_char_id IS NULL "
        .. "AND IFNULL(i.interior, 0) = ? AND IFNULL(i.dimension, 0) = ? "
        .. (targetId and "AND i.id = ? " or "")
        .. "ORDER BY ST_Distance(p.pos, POINT(?, ?)) ASC LIMIT 1"
    local params = { px, py, int or 0, dim or 0 }
    if targetId then
        params[#params + 1] = targetId
    end
    params[#params + 1] = px
    params[#params + 1] = py
    db.one(query, params, function(target, c)
        if not isElement(c.player) or not target then
            return
        end
        local info = craft.getDeconstructInfo(target.type_uname, "Crowbar")
        if not info then
            return
        end
        cancelHold(c.player)
        -- upstream craft-construct.pwn: removal time shortened by the skill of the item being taken apart, no gain
        local ms = exports.character:skillTimeModifier(c.player, info.duration, target.type_uname)
        local label =
            lang.formatFor(c.player, "crafting.progress.deconstructing", lang.itemName(target.type_uname, c.player))
        triggerClientEvent(c.player, "craftHoldStarted", c.player, label, ms)
        triggerClientEvent(c.player, "itemHoldTargetsShown", c.player, { tonumber(target.id) }, ms)
        playHoldAnim(c.player)
        local timer = setTimer(function(pl, tgt, dInfo, cint, cdim)
            activeHold[pl] = nil
            if not isElement(pl) then
                return
            end
            clearHoldAnim(pl)
            local curHeld = exports.items:getHeld(pl)
            if not curHeld or curHeld.uname ~= "Crowbar" then
                return toast(pl, "NEED_TOOL")
            end
            -- upstream: each part at x + frandom(0.6), y + frandom(0.6), a random heading; one craft_deconstruct
            -- call takes the item down and lays the parts out together, and refuses a bench, locker or machine
            -- that still holds something (what it holds would go with it) or one carried off during the hold
            local parts, spots = {}, {}
            for _, ing in ipairs(dInfo.ingredients) do
                parts[#parts + 1] = ing.uname
                spots[#spots + 1] = {
                    u = ing.uname,
                    x = tgt.x + math.random() * 0.6,
                    y = tgt.y + math.random() * 0.6,
                    z = tgt.z,
                    rz = math.random() * 360,
                    int = cint,
                    dim = cdim,
                }
            end
            local partsJson = #spots > 0 and toJSON(spots, true):sub(2, -2) or "[]"
            db.call("craft_deconstruct", { tgt.id, partsJson }, function(res)
                local ok = res and res.ok or false
                local payload = ok and res.payload or {}
                log.event("crafting.finished", {
                    player = isElement(pl) and pl or nil,
                    recipe = dInfo.recipe.name,
                    mode = "deconstruct",
                    inputs = { tgt.type_uname },
                    input_ids = { tgt.id },
                    output_uname = parts,
                    tool = "Crowbar",
                    ok = ok,
                    code = res and res.code or "DB_ERROR",
                }, ok and "info" or "warn")
                if not ok then
                    if isElement(pl) and res and res.code == "CONTAINER_NOT_EMPTY" then
                        toast(pl, "CONTAINER_NOT_EMPTY")
                    end
                    return
                end
                log.event("item.created", {
                    player = isElement(pl) and pl or nil,
                    first_id = tonumber(payload.first) or nil,
                    count = tonumber(payload.count) or 0,
                    uname = parts,
                    source = "deconstruct",
                    ok = true,
                    code = "OK",
                    x = math.floor(tgt.x),
                    y = math.floor(tgt.y),
                    z = math.floor(tgt.z),
                })
                exports.items:forgetWorldItem(tgt.id)
                triggerEvent("itemDestroyed", resourceRoot, tgt.id)
                if isElement(pl) then
                    exports.items:refreshPlayer(pl)
                    toast(pl, "DECONSTRUCTED")
                end
            end)
        end, ms, 1, c.player, target, info, int, dim)
        activeHold[c.player] = { timer = timer, action = "deconstruct", anim = true }
    end, { player = player })
end

-- 4. Workbench Crafting: Craft from what lies in a Workbench's 16-slot container

-- the first of a list of item rows that is of a type, or nil
local function rowOfType(rows, uname)
    for _, it in ipairs(rows) do
        if it.type_uname == uname then
            return it
        end
    end
    return nil
end

-- a by-hand (combine) set laid in a Workbench, once the hold is done (rows: the bench's contents, that very set): the
-- used-up parts go, the kept ones stay in the bench (a rekeyed Padlock with its new code), and the result lies on the
-- bench with its lock code, in one craft_workbench_combine call
local function benchCombine(player, recipe, wb, contId, rows, bx, by, bz, int, dim)
    local byType = {}
    for _, it in ipairs(rows) do
        byType[it.type_uname] = byType[it.type_uname] or {}
        table.insert(byType[it.type_uname], it)
    end
    local consumed, kept, names, ids, rekeyRow = {}, {}, {}, {}, nil
    for _, ing in ipairs(recipe.ingredients) do
        local list = byType[ing.uname] or {}
        for i = 1, ing.count do
            local it = list[i]
            if it then
                local id = string.format("%d", it.id)
                names[#names + 1], ids[#ids + 1] = it.type_uname, id
                if not ing.keep then
                    consumed[#consumed + 1] = id
                else
                    kept[#kept + 1] = id
                    if ing.uname == recipe.rekey then
                        rekeyRow = it
                    end
                end
            end
        end
    end
    local fields = {
        recipe = recipe.name,
        mode = "workbench",
        inputs = names,
        input_ids = ids,
        output_uname = recipe.result.uname,
        workbench_id = wb.id,
        rekeyed_id = rekeyRow and tonumber(rekeyRow.id) or nil,
        x = math.floor(bx),
        y = math.floor(by),
        z = math.floor(bz + 0.95),
        int = int,
        dim = dim,
    }
    local src = recipe.copyData and rowOfType(rows, recipe.copyData)
    local refused, resultData, keptData = lockData(recipe, src and src.data)
    if refused then
        logCraftRefused(player, refused, fields)
        return toast(player, refused)
    end
    local rot = ((tonumber(wb.rz) or 0) - 95 + math.random() * 10) % 360
    local args = {
        contId,
        "[" .. table.concat(consumed, ",") .. "]",
        "[" .. table.concat(kept, ",") .. "]",
        recipe.result.uname,
        resultData and toJSON(resultData) or nil,
        rekeyRow and tonumber(rekeyRow.id) or nil,
        keptData and toJSON(keptData) or nil,
        bx,
        by,
        bz + 0.95,
        rot,
        int,
        dim,
        n = 13,
    }
    db.call("craft_workbench_combine", args, function(res, c)
        logCraft(c.player, res, fields)
        if res and res.ok then
            exports.items:refreshContainerViewers(contId) -- the bench shows what is left to whoever looks
            if res.payload and tonumber(res.payload.item_id) then
                triggerEvent("itemCreated", resourceRoot, tonumber(res.payload.item_id))
            end
        end
        if not isElement(c.player) then
            return
        end
        if res and res.ok then
            exports.items:refreshPlayer(c.player)
            exports.character:gainSkill(c.player, recipe.result.uname)
            local combo = recipe.copyData == "ComboPadlock" and resultData and resultData.combo
            toast(c.player, combo and ("COMBOCHAIN_MADE:" .. combo) or (recipe.rekey and "KEY_CRAFTED" or "CRAFTED"))
        elseif res and res.code == "SET_CHANGED" then
            return -- a part left the bench after the read: nothing is made, nothing is lost
        else
            toast(c.player, res and res.code or "DB_ERROR")
        end
    end, { player = player })
end

-- onMiss(player, why) runs when there is nothing to build (no bench, an empty one, or why == "recipe": contents no
-- recipe takes); the default tells `items` through workbenchRecipeMissed, which opens the container as upstream does
local function tryWorkbenchCraft(player, _cid, held, px, py, onMiss)
    onMiss = onMiss or function(pl)
        triggerEvent("workbenchRecipeMissed", pl)
    end
    local query = "SELECT i.id, i.x, i.y, i.z, i.rz, c.id AS cont_id FROM world_items_pos p "
        .. "JOIN items i ON i.id = p.item_id "
        .. "JOIN containers c ON c.owner_item_id = i.id "
        .. "WHERE "
        .. spatial.bounds(px, py, 2.5)
        .. " AND i.type_uname = 'Workbench' AND ST_Distance(p.pos, POINT(?, ?)) <= 2.5 "
        .. "AND IFNULL(i.interior, 0) = ? AND IFNULL(i.dimension, 0) = ? LIMIT 1"
    local int, dim = getElementInterior(player), getElementDimension(player)
    db.one(query, { px, py, int, dim }, function(wb, c)
        if not isElement(c.player) then
            return
        end
        if not wb then
            return onMiss(c.player)
        end
        local contId = wb.cont_id
        local contents = "SELECT id, type_uname, data FROM items WHERE container_id = ?"
        db.query(contents, { contId }, function(cRows, c2)
            if not isElement(c2.player) then
                return
            end
            if not cRows or #cRows == 0 then
                return onMiss(c2.player)
            end
            local toolUname = c2.held and c2.held.uname
            local recipe = craft.matchWorkbench(rowCounts(cRows), toolUname)[1]
            if not recipe then
                -- a press that makes nothing says so, and the bench opens (upstream) for the set to be put right
                local names, ids, has = {}, {}, {}
                for i, it in ipairs(cRows) do
                    names[i], ids[i], has[it.type_uname] = it.type_uname, string.format("%d", it.id), true
                end
                -- a padlock locked onto its chain is past re-keying
                local code = (#cRows == 2 and has.WheelLock and has.LocksmithKit) and "items.lock.chainNoRekey"
                    or "NO_RECIPE"
                logCraftRefused(c2.player, code, {
                    mode = "workbench",
                    workbench_id = wb.id,
                    inputs = names,
                    input_ids = ids,
                    tool = toolUname,
                })
                toast(c2.player, code)
                return onMiss(c2.player, "recipe")
            end
            -- a by-hand set the bench cannot make (an unkeyed padlock, a shut combination one) is refused before the
            -- hold, as by hand
            if recipe.kind == "combine" and recipe.copyData then
                local src = rowOfType(cRows, recipe.copyData)
                local refused = lockData(recipe, src and src.data)
                if refused then
                    logCraftRefused(c2.player, refused, {
                        recipe = recipe.name,
                        mode = "workbench",
                        workbench_id = wb.id,
                        output_uname = recipe.result.uname,
                    })
                    return toast(c2.player, refused)
                end
            end
            cancelHold(c2.player)
            -- upstream workbench.pwn: 3.6 s per item on the bench, shortened by the skill of the result's uniqueid
            local ms = exports.character:skillTimeModifier(c2.player, craft.workbenchTime(recipe), recipe.result.uname)
            local label =
                lang.formatFor(c2.player, "crafting.progress.crafting", lang.itemName(recipe.result.uname, c2.player))
            triggerClientEvent(c2.player, "craftHoldStarted", c2.player, label, ms)
            -- upstream _wb_StartWorking: the player turns to the bench and works the till (INT_SHOP/SHOP_CASHIER)
            local bx, by, bz = tonumber(wb.x) or px, tonumber(wb.y) or py, tonumber(wb.z) or 0
            local wpx, wpy = getElementPosition(c2.player)
            setElementRotation(c2.player, 0, 0, (-math.deg(math.atan2(bx - wpx, by - wpy))) % 360)
            setPedAnimation(c2.player, "INT_SHOP", "SHOP_CASHIER", -1, true, false, false, false)
            local timer = setTimer(function(pl)
                activeHold[pl] = nil
                if not isElement(pl) then
                    return
                end
                clearHoldAnim(pl)
                -- the bench must still hold that very set: an item taken out mid-craft cancels it
                db.query(contents, { contId }, function(now, c3)
                    if not isElement(c3.player) or not now then
                        return
                    end
                    if craft.matchWorkbench(rowCounts(now), toolUname)[1] ~= recipe then
                        logCraftRefused(c3.player, "SET_CHANGED", {
                            recipe = recipe.name,
                            mode = "workbench",
                            workbench_id = wb.id,
                            output_uname = recipe.result.uname,
                        })
                        return
                    end
                    if recipe.kind == "combine" then
                        return benchCombine(c3.player, recipe, wb, contId, now, bx, by, bz, int, dim)
                    end
                    -- upstream _wb_ClearWorkbench + _wb_CreateResult: the bench is emptied and the result lies on top
                    -- of it, z + 0.95, turned rz - 95 give or take 5 degrees; one craft_workbench call takes that
                    -- very set out and lays the result down together, SET_CHANGED (nothing touched) when a part
                    -- left the bench between this read and the call
                    local inputNames, inputIds = {}, {}
                    for i, it in ipairs(now) do
                        inputNames[i], inputIds[i] = it.type_uname, string.format("%d", it.id)
                    end
                    local rot = ((tonumber(wb.rz) or 0) - 95 + math.random() * 10) % 360
                    local idsJson = "[" .. table.concat(inputIds, ",") .. "]"
                    local args = { contId, idsJson, recipe.result.uname, bx, by, bz + 0.95, rot, int, dim }
                    db.call("craft_workbench", args, function(res, c4)
                        logCraft(c4.player, res, {
                            recipe = recipe.name,
                            mode = "workbench",
                            inputs = inputNames,
                            input_ids = inputIds,
                            output_uname = recipe.result.uname,
                            workbench_id = wb.id,
                            x = math.floor(bx),
                            y = math.floor(by),
                            z = math.floor(bz + 0.95),
                            int = int,
                            dim = dim,
                        })
                        if res and res.ok then
                            exports.items:refreshContainerViewers(contId) -- the bench shows empty to whoever looks
                            if res.payload and tonumber(res.payload.item_id) then
                                triggerEvent("itemCreated", resourceRoot, tonumber(res.payload.item_id))
                            end
                        end
                        if not isElement(c4.player) then
                            return
                        end
                        if res and res.ok then
                            exports.items:refreshPlayer(c4.player)
                            exports.character:gainSkill(c4.player, recipe.result.uname)
                            toast(c4.player, "CRAFTED")
                        elseif res and res.code == "SET_CHANGED" then
                            return -- a part left the bench after the read: nothing is made, nothing is lost
                        else
                            toast(c4.player, res and res.code or "DB_ERROR")
                        end
                    end, { player = c3.player })
                end, { player = pl })
            end, ms, 1, c2.player)
            activeHold[c2.player] = { timer = timer, action = "workbench", anim = true }
        end, { player = c.player, held = c.held })
    end, { player = player, held = held })
end

net.handler("groundCraftRequested", function(player)
    local cid = charId(player)
    if not cid then
        return
    end
    local held = exports.items:getHeld(player)
    local px, py, pz = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local int, dim = getElementInterior(player), getElementDimension(player)
    tryGroundCraft(player, cid, held, px, py, pz, rz, int, dim)
end, { rate = 3 })

net.handler("deconstructRequested", function(player)
    local cid = charId(player)
    if not cid then
        return
    end
    local held = exports.items:getHeld(player)
    local px, py, pz = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local int, dim = getElementInterior(player), getElementDimension(player)
    tryDeconstruct(player, cid, held, px, py, pz, rz, int, dim)
end, { rate = 3 })

net.handler("workbenchCraftRequested", function(player)
    local cid = charId(player)
    if not cid then
        return
    end
    local held = exports.items:getHeld(player)
    local px, py = getElementPosition(player)
    tryWorkbenchCraft(player, cid, held, px, py)
end, { rate = 3 })

addCommandHandler("craft", function(player)
    local cid = charId(player)
    if not cid then
        return
    end
    local held = exports.items:getHeld(player)
    local px, py, pz = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local int, dim = getElementInterior(player), getElementDimension(player)
    if held and held.uname == "Crowbar" then
        return tryDeconstruct(player, cid, held, px, py, pz, rz, int, dim)
    end
    tryWorkbenchCraft(player, cid, held, px, py, function() end) -- a set no recipe takes says NO_RECIPE itself
    tryGroundCraft(player, cid, held, px, py, pz, rz, int, dim, true) -- the workbench path already said NO_RECIPE
end)

function groundCraft(player, furnitureId)
    local cid = charId(player)
    if not cid then
        return false
    end
    local held = exports.items:getHeld(player)
    local px, py, pz = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local int, dim = getElementInterior(player), getElementDimension(player)
    tryGroundCraft(player, cid, held, px, py, pz, rz, int, dim, false, tonumber(furnitureId))
    return true
end

function deconstruct(player, targetId)
    local cid = charId(player)
    if not cid then
        return false
    end
    local held = exports.items:getHeld(player)
    local px, py, pz = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local int, dim = getElementInterior(player), getElementDimension(player)
    tryDeconstruct(player, cid, held, px, py, pz, rz, int, dim, targetId)
    return true
end

function workbenchCraft(player)
    local cid = charId(player)
    if not cid then
        return false
    end
    local held = exports.items:getHeld(player)
    local px, py = getElementPosition(player)
    tryWorkbenchCraft(player, cid, held, px, py)
    return true
end

-- /recipes asks what the character carries (hands and worn slots, inventory, worn bag) for its "you need" list:
-- { uname = count }
local CARRIED = "SELECT uname, COUNT(*) AS n FROM ("
    .. "SELECT type_uname AS uname FROM items WHERE holder_char_id = ? "
    .. "UNION ALL SELECT i.type_uname FROM containers c JOIN items i ON i.container_id = c.id "
    .. "WHERE c.owner_char_id = ? "
    .. "UNION ALL SELECT i.type_uname FROM items o JOIN containers c ON c.owner_item_id = o.id "
    .. "JOIN items i ON i.container_id = c.id WHERE o.holder_char_id = ?) t GROUP BY uname"
net.handler("recipeCarriedRequested", function(player)
    local cid = charId(player)
    if not cid then
        return
    end
    db.query(CARRIED, { cid, cid, cid }, function(rows, c)
        if not isElement(c.player) or not rows then
            return
        end
        local counts = {}
        for _, r in ipairs(rows) do
            counts[r.uname] = tonumber(r.n) or 0
        end
        triggerClientEvent(c.player, "recipeCarriedSent", c.player, counts)
    end, { player = player })
end, { rate = 2 })

-- items' interact key: a tool of a ground recipe in hand builds from the items on the ground (#116)
local GROUND_TOOLS = craft.groundTools()
function isConstructionTool(uname)
    return GROUND_TOOLS[tostring(uname)] == true
end

util.log("crafting", "info", "crafting engine initialized with %d recipes", #craft.RECIPES)
