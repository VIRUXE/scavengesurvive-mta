-- Supply drops and weapons caches (server half). Upstream: core/world/supply-crate.pwn and weapons-cache.pwn.
-- A supply drop is a pair of crate objects that descend from z 1000 at 3.5 u/s; on landing they stay where they
-- are and a 32-slot "Supply Crate" container is filled from the type's airdrop table. A weapons cache appears at
-- once (object 964, a 32-slot "Weapon Cache" container) and three bearing/distance signals point at it 200 s
-- apart. One crate of each kind exists at a time (the next one replaces it, contents included, as upstream's
-- DestroyContainer does); crates persist in world_crates so a restart rebuilds them. Players open a crate with
-- the interact key next to it (supplyCrateOpenRequested -> items:openSupplyContainer).
-- ctx = { db, net, util, log, roll, drops, settings(), lootTable(name) } from server/main.lua.
return function(ctx)
    local db, net, util, roll, drops = ctx.db, ctx.net, ctx.util, ctx.roll, ctx.drops
    local log = ctx.log
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local M = {}
    local rng = math.random
    local function rand()
        return rng()
    end
    local typeState = drops.newTypeState(drops.TYPES, getTickCount(), rng)
    local lastSupplyDrop = nil -- tick of the last landing
    local inFlight = nil -- { typeIdx, x, y, z, objects, blip, timer }
    local activeCache = nil -- { x, y, z, timer }
    local cachePoints = {} -- every weapon_cache_points row, for the signal reference
    local crates = {} -- kind -> { id, kind, containerId, x, y, z, objects }
    local warnedEmpty = {}

    local function num(key, default)
        return tonumber(ctx.settings()[key]) or default
    end

    -- the map zone name at a point, nil outside every zone or while maps is not running
    local function zoneAt(x, y)
        local ok, zone = pcall(function()
            return exports.maps:getZoneAt(x, y)
        end)
        return ok and zone or nil
    end

    -- a broadcast in each player's language: build(player, format, tr) returns that player's line
    local function say(build)
        for _, p in ipairs(getElementsByType("player")) do
            local function format(fmt, ...)
                return lang.formatFor(p, fmt, ...)
            end
            local function tr(text)
                return lang.textFor(p, text)
            end
            outputChatBox(build(p, format, tr), p, 255, 255, 0, true)
        end
    end

    local function initialData(uname, tableName)
        local def = exports.data:itemType(uname)
        if not def then
            return nil
        end
        local cal = def.categoryData and def.categoryData.calibre
        local ammoTypes = cal and exports.data:ammoTypesForCalibre(cal) or nil
        local medical = roll.MEDICAL_DATA[uname] and exports.character:medicalLootData(uname)
        return medical or roll.initialItemData(def, tableName, ammoTypes, rng)
    end

    -- Crates -------------------------------------------------------------------------------------------------

    local function tagObjects(c)
        local first = c.objects[1]
        if isElement(first) then
            setElementData(first, "crate.id", c.id, "broadcast", "deny")
            setElementData(first, "crate.kind", c.kind, "broadcast", "deny")
        end
    end

    local function createObjects(kind, x, y, z)
        local out = {}
        for _, spec in ipairs(drops.crateObjects(kind, x, y, z)) do
            local o = createObject(spec.model, spec.x, spec.y, spec.z, spec.rx, spec.ry, spec.rz)
            if o then
                out[#out + 1] = o
            end
        end
        return out
    end

    local function destroyObjects(objects)
        for _, o in ipairs(objects or {}) do
            if isElement(o) then
                destroyElement(o)
            end
        end
    end

    local function removeCrate(kind)
        local c = crates[kind]
        if not c then
            return
        end
        crates[kind] = nil
        destroyObjects(c.objects)
        local itemsRes = getResourceFromName("items")
        if itemsRes and getResourceState(itemsRes) == "running" then
            exports.items:closeContainerViewers(c.containerId) -- whoever was looking into the old crate
        end
        -- the container row cascades to its items and to the world_crates row
        db.exec("DELETE FROM containers WHERE id = ?", { c.containerId })
    end

    -- Fills a crate container like upstream FillContainerWithLoot: every item that fits goes in, one that does not
    -- (container slots count item size units) is skipped, nothing is created outside the crate. `entries` is
    -- { { uname, data } }; an entry without data gets the loot defaults of `tableName` (initialData).
    local LOG_KINDS = { supply = "loot.supplyDropped", cache = "loot.cacheSpawned", lockup = "loot.lockupStocked" }
    local function fillContainer(crate, entries, tableName, label)
        local containerId = crate.containerId
        local placed = 0
        local function finish()
            local line = {
                crate_id = crate.id,
                container_id = containerId,
                msg = label,
                items = placed,
                rolled = #entries,
                x = crate.x,
                y = crate.y,
                z = crate.z,
                zone = zoneAt(crate.x, crate.y),
            }
            log.event(LOG_KINDS[crate.kind] or "loot.cacheSpawned", line)
        end
        local function place(i)
            local e = entries[i]
            if not e then
                return finish()
            end
            db.call("item_create_in_container", { e.uname, containerId }, function(res)
                if res and res.ok then
                    placed = placed + 1
                    local data = e.data or initialData(e.uname, tableName)
                    if data and res.payload and res.payload.item_id then
                        db.exec("UPDATE items SET data = ? WHERE id = ?", { data, res.payload.item_id })
                    end
                elseif not res or res.code ~= "CONTAINER_FULL" then
                    local why = res and res.code or "db"
                    util.log("loot", "warn", "drop: item_create_in_container %s failed: %s", e.uname, why)
                end
                place(i + 1)
            end)
        end
        place(1)
    end

    -- `count` items rolled from loot table `tableName`, as fillContainer's entries
    local function rolledEntries(tableName, count)
        local tbl = ctx.lootTable(tableName)
        if not tbl then
            util.log("loot", "warn", "drop: unknown loot table %s", tableName)
            return {}
        end
        local out = {}
        for i, uname in
            ipairs(roll.fill(tbl, count, function()
                return rng()
            end))
        do
            out[i] = { uname = uname }
        end
        return out
    end

    -- Replaces the crate of `kind` with a new one at (x, y, z); `objects` reuses the landed drop objects.
    -- `entries()` gives the contents once the crate exists (fillContainer's entries, rolled from `tableName`).
    local function createCrate(kind, x, y, z, objects, tableName, entries, label)
        removeCrate(kind)
        local where = string.format("%.1f, %.1f, %.1f", x, y, z)
        -- db.exec callbacks get (ok, ctx, affectedRows, insertId)
        local insertContainer = "INSERT INTO containers (kind, size) VALUES ('supply', ?)"
        db.exec(insertContainer, { drops.crateSize(kind) }, function(ok, _, _, cid)
            local containerId = ok and tonumber(cid)
            if not containerId then
                destroyObjects(objects)
                return util.log("loot", "warn", "%s at %s: container insert failed", label, where)
            end
            local sql = "INSERT INTO world_crates (kind, container_id, x, y, z) VALUES (?, ?, ?, ?, ?)"
            db.exec(sql, { kind, containerId, x, y, z }, function(ok2, _, _, crateId)
                local id = ok2 and tonumber(crateId)
                if not id then
                    destroyObjects(objects)
                    return util.log("loot", "warn", "%s at %s: world_crates insert failed", label, where)
                end
                local c = { id = id, kind = kind, containerId = containerId, x = x, y = y, z = z, objects = objects }
                if not c.objects or #c.objects == 0 then
                    c.objects = createObjects(kind, x, y, z)
                end
                -- rebuildCrates may have put the old crate back while the two inserts ran (loot and world starting
                -- together): it goes now, or its row and items stay behind for good
                removeCrate(kind)
                crates[kind] = c
                tagObjects(c)
                fillContainer(c, entries(), tableName, label)
            end)
        end)
    end

    local function rebuildCrates()
        db.query("SELECT id, kind, container_id, x, y, z FROM world_crates ORDER BY id", {}, function(rows)
            -- one crate per kind, the newest: an older row of the same kind is a leftover (a crate made while this
            -- query was out) and is deleted with its container and items
            for _, r in ipairs(rows or {}) do
                local current = crates[r.kind]
                if current and current.id >= r.id then
                    if current.id ~= r.id then
                        db.exec("DELETE FROM containers WHERE id = ?", { r.container_id })
                    end
                else
                    removeCrate(r.kind)
                    local c = { id = r.id, kind = r.kind, containerId = r.container_id, x = r.x, y = r.y, z = r.z }
                    c.objects = createObjects(r.kind, r.x, r.y, r.z)
                    crates[r.kind] = c
                    tagObjects(c)
                end
            end
            if rows and #rows > 0 then
                util.log("loot", "info", "%d crate(s) rebuilt from world_crates", #rows)
            end
            -- the lockup always has its stash: world restocks it with every new code, this covers a first start
            if not crates[ctx.lockup.KIND] then
                M.stockLockup()
            end
        end)
    end

    -- The interact key next to a crate: the items resource shows the container like a trunk or safebox.
    net.handler("supplyCrateOpenRequested", function(p, crateId)
        crateId = tonumber(crateId)
        if not crateId then
            return
        end
        for kind, c in pairs(crates) do
            if c.id == crateId then
                local px, py, pz = getElementPosition(p)
                if getDistanceBetweenPoints3D(px, py, pz, c.x, c.y, c.z) > drops.OPEN_RADIUS + 1.0 then
                    return
                end
                local title, size = lang.textFor(p, drops.TITLES[kind]), drops.crateSize(kind)
                local line = { player = p, crate_id = c.id, container_id = c.containerId, kind = kind }
                line.x, line.y, line.z, line.zone = c.x, c.y, c.z, zoneAt(c.x, c.y)
                log.event("world.crateOpened", line)
                exports.items:openSupplyContainer(p, c.containerId, title, size, c.x, c.y, c.z)
                return
            end
        end
    end, { rate = 5 })

    -- Supply drops -------------------------------------------------------------------------------------------

    local function land()
        local d = inFlight
        if not d then
            return
        end
        inFlight = nil
        if isElement(d.blip) then
            destroyElement(d.blip)
        end
        if isElement(d.objects[1]) then
            removeElementData(d.objects[1], "supply.dropZ")
        end
        for _, p in ipairs(getElementsByType("player")) do
            local px, py, pz = getElementPosition(p)
            if math.abs(pz - d.z) < 5 then
                local nx, ny = drops.pushOut(px, py, d.x, d.y, drops.LAND_PUSH_RADIUS)
                if nx then
                    setElementPosition(p, nx, ny, d.z + 1.0)
                end
            end
        end
        local t = drops.TYPES[d.typeIdx]
        local count = drops.supplyCount(rand)
        local function entries()
            return rolledEntries(t.table, count)
        end
        createCrate("supply", d.x, d.y, d.z, d.objects, t.table, entries, "supply crate (" .. t.name .. ")")
        triggerClientEvent(root, "supplyCrateLanded", resourceRoot, d.x, d.y, d.z)
        triggerEvent("supplyCrateLanded", resourceRoot, d.typeIdx, d.x, d.y, d.z)
        lastSupplyDrop = getTickCount()
    end

    function M.dropSupply(typeIdx, x, y, z, locationName)
        typeIdx = tonumber(typeIdx) or 1
        local t = drops.TYPES[typeIdx]
        if not t then
            return false, "BAD_TYPE"
        end
        if inFlight then
            return false, "IN_FLIGHT"
        end
        local ms = drops.descentMs(drops.DROP_HEIGHT, z, drops.DROP_SPEED)
        local specs = drops.crateObjects("supply", x, y, z)
        local objects = {}
        for i, spec in ipairs(specs) do
            local startZ = spec.z - z + drops.DROP_HEIGHT
            local o = createObject(spec.model, spec.x, spec.y, startZ, spec.rx, spec.ry, spec.rz)
            if not o then
                destroyObjects(objects)
                return false, "NO_OBJECT"
            end
            objects[i] = o
            moveObject(o, ms, spec.x, spec.y, spec.z, 0, 0, 720)
        end
        local blip = createBlipAttachedTo(objects[1], 0, 2, 255, 200, 0, 255, 0, 99999)
        -- clients hang the parachute over the bottom crate while this is set (late joiners included)
        setElementData(objects[1], "supply.dropZ", z, "broadcast", "deny")
        inFlight = { typeIdx = typeIdx, x = x, y = y, z = z, objects = objects, blip = blip }
        -- upstream lands the drop when its parachute finishes moving, not the crates (supply-crate.pwn:338-341)
        local landMs = drops.parachuteMs(z, drops.DROP_SPEED)
        inFlight.timer = setTimer(land, landMs, 1)
        triggerClientEvent(root, "supplyDropStarted", resourceRoot, objects[1], x, y, z)
        local shown = drops.announceName(drops.TYPE_NAMES[typeIdx] or t.name, rand)
        say(function(_, format, tr)
            return drops.supplyText(tr(shown), locationName or tr(drops.UNKNOWN_LOCATION), format)
        end)
        local target = string.format("%s (%s) falling to %.1f, %.1f, %.1f", t.name, locationName or "?", x, y, z)
        util.log("loot", "info", "supply drop %s in %d s", target, landMs / 1000)
        return true
    end

    local function supplyTick()
        if inFlight then
            return
        end
        local now = getTickCount()
        if lastSupplyDrop and now - lastSupplyDrop < num("loot.supply_cooldown_s", 600) * 1000 then
            return
        end
        local idx = drops.pickType(drops.TYPES, typeState, getPlayerCount(), now)
        if not idx then
            return
        end
        local sql = "SELECT id, name, x, y, z FROM supply_drop_points"
            .. " WHERE used_at IS NULL OR used_at < NOW() - INTERVAL ? HOUR ORDER BY RAND() LIMIT 1"
        db.one(sql, { num("loot.drop_point_reuse_hours", 24) }, function(row)
            if not row then
                if not warnedEmpty.supply then
                    warnedEmpty.supply = true
                    util.log("loot", "warn", "supply drops: every drop point was used recently")
                end
                return
            end
            if inFlight then
                return
            end
            db.exec("UPDATE supply_drop_points SET used_at = NOW() WHERE id = ?", { row.id })
            drops.markDropped(drops.TYPES, typeState, idx, getTickCount(), rand)
            M.dropSupply(idx, row.x, row.y, row.z, row.name)
        end)
    end

    -- Weapons caches -----------------------------------------------------------------------------------------

    local function signal(x, y, z, count)
        local ref = drops.signalReference(cachePoints, x, y, function()
            return rng()
        end)
        if ref then
            -- GTA's own area name at the reference (what the HUD shows a player standing there), in capitals like
            -- the rest of the line
            local area = getZoneName(ref.x, ref.y, ref.z)
            local origin = area and area ~= "Unknown" and area:upper() or false
            say(function(_, format, tr)
                return drops.signalText(ref, x, y, origin or tr(drops.UNKNOWN_LOCATION):upper(), format)
            end)
        else
            util.log("loot", "warn", "weapons cache: no reference point within %d m", drops.CACHE_REFERENCE_RADIUS)
        end
        if count < drops.CACHE_SIGNALS and activeCache then
            activeCache.timer = setTimer(signal, drops.CACHE_SIGNAL_INTERVAL_S * 1000, 1, x, y, z, count + 1)
        else
            activeCache = nil
        end
    end

    function M.dropWeaponCache(x, y, z)
        if activeCache then
            return false, "ACTIVE"
        end
        activeCache = { x = x, y = y, z = z }
        local count = drops.cacheCount(rand)
        local function entries()
            return rolledEntries(drops.CACHE_TABLE, count)
        end
        createCrate("cache", x, y, z, nil, drops.CACHE_TABLE, entries, "weapons cache")
        triggerEvent("weaponCacheDropped", resourceRoot, x, y, z)
        signal(x, y, z, 1)
        return true
    end

    local function playersNear(x, y, z, radius)
        for _, p in ipairs(getElementsByType("player")) do
            local px, py, pz = getElementPosition(p)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) < radius then
                return true
            end
        end
        return false
    end

    local function scheduleCache()
        local ms = (num("loot.cache_interval_s", 1500) + rng() * num("loot.cache_jitter_s", 600)) * 1000
        setTimer(function()
            if not activeCache and getPlayerCount() >= num("loot.cache_min_players", 4) then
                local sql = "SELECT id, x, y, z FROM weapon_cache_points"
                    .. " WHERE used_at IS NULL OR used_at < NOW() - INTERVAL ? HOUR ORDER BY RAND() LIMIT 25"
                db.query(sql, { num("loot.drop_point_reuse_hours", 24) }, function(rows)
                    for _, r in ipairs(rows or {}) do
                        if not playersNear(r.x, r.y, r.z, drops.CACHE_CLEAR_RADIUS) then
                            db.exec("UPDATE weapon_cache_points SET used_at = NOW() WHERE id = ?", { r.id })
                            M.dropWeaponCache(r.x, r.y, r.z)
                            return
                        end
                    end
                    if not rows or #rows == 0 then
                        if not warnedEmpty.cache then
                            warnedEmpty.cache = true
                            util.log("loot", "warn", "weapons caches: every cache point was used recently")
                        end
                    end
                end)
            end
            scheduleCache()
        end, math.floor(ms), 1)
    end

    -- The SF lockup's stash (shared/logic/lockup.lua): a new haul replaces the last one, leftovers included, each time
    -- the code hunt draws a new code (world's start)
    function M.stockLockup()
        local p = ctx.lockup.POS
        local function entries()
            return ctx.lockup.haul(function(uname)
                return exports.data:itemType(uname)
            end, function(cal)
                return exports.data:ammoTypesForCalibre(cal)
            end, rng)
        end
        createCrate(ctx.lockup.KIND, p[1], p[2], p[3], nil, nil, entries, "lockup stash")
        return true
    end

    function M.types()
        local out = {}
        for i, t in ipairs(drops.TYPES) do
            out[i] = { name = t.name, table = t.table, required = t.required }
        end
        return out
    end

    function M.status()
        local out = {
            inFlight = inFlight and drops.TYPES[inFlight.typeIdx].name or false,
            activeCache = activeCache and { x = activeCache.x, y = activeCache.y } or false,
            lastSupplyDropAgoS = lastSupplyDrop and math.floor((getTickCount() - lastSupplyDrop) / 1000) or false,
            crates = {},
        }
        for kind, c in pairs(crates) do
            out.crates[kind] = { id = c.id, containerId = c.containerId, x = c.x, y = c.y, z = c.z }
        end
        return out
    end

    function M.start()
        db.query("SELECT x, y, z FROM weapon_cache_points", {}, function(rows)
            cachePoints = rows or {}
        end)
        rebuildCrates()
        setTimer(supplyTick, num("loot.supply_tick_s", 60) * 1000, 0)
        scheduleCache()
    end

    function M.stop()
        if inFlight then
            destroyObjects(inFlight.objects)
            if isElement(inFlight.blip) then
                destroyElement(inFlight.blip)
            end
            inFlight = nil
        end
        for kind, c in pairs(crates) do
            destroyObjects(c.objects)
            crates[kind] = nil
        end
        activeCache = nil
    end

    return M
end
