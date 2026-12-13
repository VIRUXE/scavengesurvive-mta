local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local util = loadstring(exports.lib:getModule("util"), "=lib/util.lua")()
local budget = loadstring(exports.lib:getModule("budget"), "=lib/budget.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local geom = loadstring(exports.lib:getModule("geom"), "=lib/geom.lua")()
local function loadFile(path)
    local f = assert(fileOpen(path, true), "loot: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=loot/" .. path))()
end
local roll = loadFile("shared/logic/roll.lua")
local itemRest = loadFile("shared/item_rest.lua")
local settle = loadFile("shared/logic/settle.lua")
local dropsLogic = loadFile("shared/logic/drops.lua")
local lockupLogic = loadFile("shared/logic/lockup.lua")
local settings = {}
local tableCache = {}
local busy = {}
local warnedTables = {}
local allowance = {} -- zone -> items the zone may still spawn (cache of world_budget.allowance between refill ticks)
local refillTimer = nil
local budgetBusy = true -- serialize placement and refill; startup loads the persisted budget first
local fillWorld -- the refill's placement over the whole map, after rollSpawn below
local vendingTick -- the snack machines' budget tick, with stockContainer below

-- Per-zone carrying capacity: enabled points × items_per_point × cap_multiplier. House points (weight 60, three times
-- the usual 20) count three times, so their richer rolls do not take loot from the rest of the zone.
-- New zones earn their first allowance on the refill tick; restarts never mint supply.
local UPSERT_BUDGETS = "INSERT INTO world_budget (category, zone, cap, remainder, allowance) "
    .. "SELECT 'loot', zone, ROUND(SUM(IF(weight >= 60, 3, 1)) * ? * ?), 0, 0 "
    .. "FROM loot_spawns WHERE enabled = 1 GROUP BY zone "
    .. "ON DUPLICATE KEY UPDATE cap = VALUES(cap), allowance = LEAST(allowance, VALUES(cap))"

-- alive = every item that came from a loot point of the zone, wherever it is now (ADR 0001: carried stock counts);
-- loot.count_carried = 0 counts only items in the world or in containers. The condition is left out of the SQL when
-- carried stock counts: even a "? = 1 OR ..." that is always true kept the count from being read off the index alone.
local function selectBudgets()
    local held = tonumber(settings["loot.count_carried"]) == 0 and " AND i.holder_char_id IS NULL" or ""
    return "SELECT b.zone, b.cap, b.remainder, b.allowance, (SELECT COUNT(*) FROM items i "
        .. "WHERE i.loot_zone = b.zone"
        .. held
        .. ") AS alive FROM world_budget b WHERE b.category = 'loot'"
end

-- The cap is passed in: the stored cap scaled for the players online.
local UPDATE_BUDGET = "UPDATE world_budget SET remainder = ?, "
    .. "allowance = LEAST(?, GREATEST(? - ?, 0)) WHERE category = 'loot' AND zone = ?"

local function setting(key, default)
    return tonumber(settings[key]) or default
end

-- Players with a character in the world, for loot.player_scale.
local function onlinePlayers()
    local n = 0
    for _, p in ipairs(getElementsByType("player")) do
        if exports.character:getCharacterId(p) then
            n = n + 1
        end
    end
    return n
end

-- The stored zone cap scaled for the players online (budget.playerScale with loot.player_scale).
local function scaledCap(cap, scale)
    return math.floor((tonumber(cap) or 0) * scale + 0.5)
end

-- Unspent refill expires at the next tick (fillWorld spends each tick's allowance as soon as it is granted). On
-- restart, retain at most one interval (never award fresh allowance).
local function loadAllowances(cb)
    db.query(selectBudgets(), {}, function(rows)
        if not rows then
            allowance = {} -- fail closed until a successful refill reloads the budget
            budgetBusy = false
            return
        end
        local scale = budget.playerScale(onlinePlayers(), setting("loot.player_scale", 0.25))
        for _, r in ipairs(rows) do
            local quota = budget.refill(
                scaledCap(r.cap, scale),
                tonumber(r.alive),
                0.999999,
                setting("loot.refill_rate", 0.10),
                setting("loot.refill_floor", 0.02),
                setting("world.refill_interval_s", 300)
            )
            allowance[r.zone] = math.min(tonumber(r.allowance) or 0, quota)
            db.exec(
                "UPDATE world_budget SET allowance = LEAST(allowance, ?) WHERE category = 'loot' AND zone = ?",
                { allowance[r.zone], r.zone }
            )
        end
        -- FIFO DB queue: release placement only after the startup clamps have committed.
        db.query("SELECT 1", {}, function()
            budgetBusy = false
            if cb then
                cb()
            end
        end)
    end)
end

-- The ADR 0001 refill tick: each zone earns spawns in proportion to its deficit, never beyond it, and fillWorld
-- places them at once.
local function refillTick()
    if budgetBusy then
        return
    end
    budgetBusy = true
    local rate, floor = setting("loot.refill_rate", 0.10), setting("loot.refill_floor", 0.02)
    local interval = setting("world.refill_interval_s", 300)
    db.query(selectBudgets(), {}, function(rows)
        if not rows then
            budgetBusy = false
            return
        end
        local players = onlinePlayers()
        local scale = budget.playerScale(players, setting("loot.player_scale", 0.25))
        local zones, added, totalCap, totalAlive, totalAllow = 0, 0, 0, 0, 0
        for _, b in ipairs(rows) do
            local cap, alive = scaledCap(b.cap, scale), tonumber(b.alive) or 0
            local spawns, remainder = budget.refill(cap, alive, tonumber(b.remainder) or 0, rate, floor, interval)
            db.exec(UPDATE_BUDGET, { remainder, spawns, cap, alive, b.zone })
            allowance[b.zone] = spawns
            zones, added = zones + 1, added + spawns
            totalCap, totalAlive, totalAllow = totalCap + cap, totalAlive + alive, totalAllow + spawns
            log.event(
                "loot.refillTicked",
                { zone = b.zone, cap = cap, alive = alive, spawned = spawns, allowance = spawns }
            )
        end
        db.query("SELECT zone, allowance FROM world_budget WHERE category = 'loot'", {}, function(saved)
            if saved then
                for _, row in ipairs(saved) do
                    allowance[row.zone] = tonumber(row.allowance) or 0
                end
            else
                allowance = {}
            end
            budgetBusy = false
            fillWorld()
        end)
        vendingTick(scale, interval)
        log.event("loot.refillSummary", {
            zones = zones,
            alive = totalAlive,
            capacity = totalCap,
            allowance = totalAllow,
            added = added,
            players = players,
            scale = scale,
        })
    end)
end

-- Maintenance refill: grant every zone its whole deficit and place it at once through fillWorld, which still
-- enforces point cooldowns, occupied points, and distance from players. The fill is quiet (no lootSpawned per
-- point, so discordchat does not post thousands of item respawns); loot.refilledManually logs the total.
function refillNow()
    if budgetBusy then
        return false
    end
    budgetBusy = true
    db.query(selectBudgets(), {}, function(rows)
        if not rows then
            budgetBusy = false
            return
        end
        local scale = budget.playerScale(onlinePlayers(), setting("loot.player_scale", 0.25))
        local pending, granted = #rows, 0
        if pending == 0 then
            budgetBusy = false
            return
        end
        for _, row in ipairs(rows) do
            local cap = scaledCap(row.cap, scale)
            local deficit = math.max(cap - (tonumber(row.alive) or 0), 0)
            db.exec(
                "UPDATE world_budget SET allowance = ? WHERE category = 'loot' AND zone = ?",
                { deficit, row.zone },
                function(ok)
                    if ok then
                        allowance[row.zone] = deficit
                        granted = granted + deficit
                    end
                    pending = pending - 1
                    if pending == 0 then
                        budgetBusy = false
                        fillWorld(function(placed)
                            log.event(
                                "loot.refilledManually",
                                { granted = granted, placed = placed or 0, scale = scale }
                            )
                        end, true)
                    end
                end
            )
        end
    end)
    return true
end

-- Players in the overworld (interior 0, dimension 0, where every loot point is): loot never appears within
-- world.min_player_distance of one of them. A player in the tutorial's dimension or inside an interior stands near
-- no loot point, whatever their coordinates say.
local function playerPositions()
    local out = {}
    for _, p in ipairs(getElementsByType("player")) do
        if getElementDimension(p) == 0 and getElementInterior(p) == 0 then
            local x, y = getElementPosition(p)
            out[#out + 1] = { x = x, y = y }
        end
    end
    return out
end

local function lootTable(name)
    if tableCache[name] == nil then
        tableCache[name] = exports.data:lootTable(name) or false
    end
    return tableCache[name] or nil
end

local drops = loadFile("server/drops.lua")({
    db = db,
    net = net,
    util = util,
    roll = roll,
    drops = dropsLogic,
    lockup = lockupLogic,
    lootTable = lootTable,
    log = log,
    settings = function()
        return settings
    end,
})

-- An item type whose mesh sa-geom has no shape for: laid as upstream did, 0.1032 m up plus its modelz
local UNSHAPED = { 0.1032, 0, 0, 0, 0, 0.4, 0.4 }

-- Variety: uname -> { n, t }, how many of the type loot spawned lately (n decays with loot.repeat_halflife_minutes
-- from time t); roll.pick weighs each pick by roll.repeatFactor so the same few types do not fill the map.
local recentSpawns = {}
local function repeatFactorFn()
    local k = setting("loot.repeat_k", 2)
    local halfLife = setting("loot.repeat_halflife_minutes", 90) * 60
    if k <= 0 or halfLife <= 0 then
        return nil
    end
    local now = getRealTime().timestamp
    return function(uname)
        local r = recentSpawns[uname]
        return roll.repeatFactor(r and roll.decay(r.n, r.t, now, halfLife) or 0, k)
    end
end
local function countSpawn(uname)
    local now = getRealTime().timestamp
    local halfLife = setting("loot.repeat_halflife_minutes", 90) * 60
    local r = recentSpawns[uname]
    recentSpawns[uname] = { n = (r and roll.decay(r.n, r.t, now, halfLife) or 0) + 1, t = now }
end

-- An item lies as its shape comes to rest, not level on whatever sticks out of it (a door on its wing mirror): the
-- first time a type is laid the server takes the mesh its clients draw from the model pack that holds it (the pack's
-- modelDff export: a resource reads only its own files) and works out how it tips from its rest rotation
-- (shared/logic/settle.lua). Types on the game's own models have no file here and lie as declared.
local MODEL_PACKS = { "samp_models", "hat_models", "door_models", "prop_models", "box_models", "car_part_models" }
local NO_SETTLE = { Dice = true } -- lies on the face it rolled (items/client/world.lua)
local shapes = {}

local function modelDff(model)
    for _, name in ipairs(MODEL_PACKS) do
        local res = getResourceFromName(name)
        if res and getResourceState(res) == "running" then
            for _, fn in ipairs(getResourceExportedFunctions(res) or {}) do
                if fn == "modelDff" then
                    local ok, bytes = pcall(function()
                        return exports[name]:modelDff(model)
                    end)
                    if ok and type(bytes) == "string" then
                        return bytes
                    end
                end
            end
        end
    end
    return nil
end

local function itemShape(uname, def)
    local model = def and tonumber(def.model)
    if not model or NO_SETTLE[uname] then
        return nil, itemRest[uname]
    end
    if shapes[uname] == nil then
        local bytes = modelDff(model)
        if bytes then
            local ok, pose, bounds = pcall(function()
                local mesh = settle.mesh(bytes)
                if mesh then
                    return settle.pose(mesh, def.rotx, def.roty, def.rotz)
                end
            end)
            if not ok then
                util.log(
                    "loot",
                    "warn",
                    "%s: mesh of model %s not read (%s)",
                    uname,
                    tostring(def.model),
                    tostring(pose)
                )
            end
            shapes[uname] = { pose = ok and pose, bounds = ok and bounds }
        elseif itemRest[uname] then
            shapes[uname] = {}
        end
    end
    local shape = shapes[uname]
    return shape and shape.pose, itemRest[uname] or (shape and shape.bounds)
end

-- An item laid flush at origin (x, y, z) with heading rz on a surface of normal (nx, ny; nil when level), as
-- roll.layAt / roll.settle lay it, in the pose its shape tips into there: its origin moves along the normal by what
-- its rest height changes, and its heading and normal become those of the tipped pose. Returns x, y, z, rz, nx, ny,
-- unchanged for a type that lies well as declared.
local function settleByShape(uname, def, rest, x, y, z, rz, nx, ny)
    local pose = rest and itemShape(uname, def)
    if not pose then
        return x, y, z, rz, nx, ny
    end
    local sx, sy = nx or 0, ny or 0
    local sz = math.sqrt(math.max(0, 1 - sx * sx - sy * sy))
    local rise = pose.base - (rest[1] or 0)
    local lrz, lnx, lny = settle.lay(pose, rz, nx, ny)
    return x + sx * rise, y + sy * rise, z + sz * rise, lrz, lnx, lny
end

-- A bin bag rolled as loot comes as the map's own do (world/server/boxes.lua): tied shut with rubbish inside, torn
-- open by the first player to open it (items/server/spill.lua). Its contents ride in its data as { fill = { types } },
-- which loot_roll turns into the items inside and a sealed container. JSON text, or nil for any other type.
local function sealedFill(uname, def)
    if def.category ~= "safebox" or not (def.categoryData and def.categoryData.fill) then
        return nil
    end
    local world = getResourceFromName("world")
    if not world or getResourceState(world) ~= "running" then
        return nil
    end
    local fill = exports.world:sealedBoxFill(uname)
    if type(fill) ~= "table" or #fill == 0 then
        return nil
    end
    return toJSON({ fill = fill }, true):sub(2, -2)
end

-- One spawn's roll for loot_roll: { s = id, cd = cooldown seconds, items = { { u, data, x, y, z, rz, nx, ny } } },
-- or nil for a spawn whose loot table is unknown (disabled instead). `placed` holds the footprints already on the
-- ground around (the batch so far and items lying nearby). Try the loaded world's collision first, then the
-- measured slots if an item has no fit or the world is unavailable. `leaning` counts items placed on other loot.
local function rollSpawn(s, placed)
    -- now and then a point rolls a related table instead of its own (roll.CROSS_TABLES)
    local tableName = roll.crossTable(s.table_name, math.random, setting("loot.cross_table_multiplier", 1.0))
    if not lootTable(tableName) then
        tableName = s.table_name
    end
    local tbl = lootTable(tableName)
    if not tbl then
        -- disable the spawn so it is never re-selected; warn once per table name
        if not warnedTables[s.table_name] then
            warnedTables[s.table_name] = true
            util.log("loot", "warn", "unknown loot table %s (spawn %d and others disabled)", s.table_name, s.id)
        end
        db.exec("UPDATE loot_spawns SET enabled = 0 WHERE id = ?", { s.id })
        return nil
    end
    local mult = setting("loot.spawn_multiplier", 1.0)
    -- a rooftop point (loot_spawns.rooftop, tools/loot_rooftops.py) never rolls the types of roll.ROOF_BANNED
    local banned = tonumber(s.rooftop) == 1 and roll.ROOF_BANNED or nil
    local unames = roll.pick(tbl, s.size, s.weight, mult, math.random, banned, repeatFactorFn())
    -- the zone pays for this roll (loot_roll spends it); a roll bigger than what is left is trimmed
    local left = allowance[s.zone] or 0
    while #unames > left do
        unames[#unames] = nil
    end
    allowance[s.zone] = left - #unames
    -- the ground under every slot of the point (loot_spawns.ground, tools/spawn_ground.py)
    local ground = type(s.ground) == "string" and fromJSON(s.ground) or nil
    if type(ground) ~= "table" or type(ground.s) ~= "table" then
        ground = nil
    else
        ground.z = tonumber(ground.z) or s.z
    end
    local liveGround = (tonumber(s.interior) or 0) == 0
        and (tonumber(s.dimension) or 0) == 0
        and geom.ready()
        and (ground or { z = s.z, s = {} })
    local items, leaning = {}, 0
    for i, uname in ipairs(unames) do
        local def = exports.data:itemType(uname)
        if def then
            local item = {
                u = uname,
                data = initialData(def, tableName), -- JSON text or nil
                rz = math.random(0, 359),
            }
            item.data = item.data or sealedFill(uname, def)
            local pose, rest = itemShape(uname, def)
            local modelz = rest and (def.modelz or 0) or 0
            local x, y, z, rz, nx, ny, lean
            if liveGround and rest then
                x, y, z, rz, nx, ny = roll.placeWorldItem(
                    s.x,
                    s.y,
                    liveGround,
                    #unames,
                    i,
                    pose and pose.bounds or rest,
                    modelz,
                    item.rz,
                    placed,
                    geom,
                    settle.boxClear
                )
                if x and pose then
                    rz, nx, ny = settle.lay(pose, rz, nx, ny)
                end
            end
            if not x and ground then
                x, y, z, rz, nx, ny, lean =
                    roll.placeItem(s.x, s.y, ground, #unames, i, rest or UNSHAPED, modelz, math.random, placed)
                if x then
                    x, y, z, rz, nx, ny = settleByShape(uname, def, rest, x, y, z, rz, nx, ny)
                end
            end
            if not x then -- no measured ground: as upstream, on a ring at the point's height
                local ang = math.rad(i * (360 / #unames))
                x, y, z, rz = s.x + math.cos(ang) * 0.6, s.y + math.sin(ang) * 0.6, s.z + 0.1032, item.rz
                placed[#placed + 1] = roll.footprint(x, y, s.z, rz, rest or UNSHAPED)
            end
            item.x, item.y, item.z, item.rz, item.nx, item.ny = x, y, z, rz, nx, ny
            items[#items + 1] = item
            countSpawn(uname)
            if lean then
                leaning = leaning + 1
            end
        end
    end
    -- the point cools down from the roll: loot.cooldown_minutes ± jitter before it may roll again
    local base = setting("loot.cooldown_minutes", 360) * 60
    local secs = budget.cooldown(base, setting("loot.cooldown_jitter", 0.5), math.random)
    return { s = s.id, cd = secs, items = items, leaning = leaning }
end

-- A Heart Shaped Box that loot spawns comes with these inside (upstream item/heartshapedbox.pwn, #143): after a
-- roll, every box of the batch whose container is still empty gets them, one item_create_in_container each.
local LOVE_BOX, LOVE_BOX_CONTENTS = "HeartShapedBox", { "Dildo1", "Flowers", "AntiSepBandage", "ZorroMask" }
local function fillLoveBoxes(done)
    local ids = {}
    for _, r in ipairs(done) do
        ids[#ids + 1] = string.format("%d", tonumber(r.s) or 0)
    end
    if #ids == 0 then
        return
    end
    local sql = "SELECT c.id AS cid FROM items i JOIN containers c ON c.owner_item_id = i.id "
        .. "WHERE i.type_uname = '"
        .. LOVE_BOX
        .. "' AND i.loot_spawn_id IN ("
        .. table.concat(ids, ",")
        .. ") AND NOT EXISTS (SELECT 1 FROM items x WHERE x.container_id = c.id)"
    db.query(sql, {}, function(rows)
        for _, row in ipairs(rows or {}) do
            for _, uname in ipairs(LOVE_BOX_CONTENTS) do
                db.call("item_create_in_container", { uname, row.cid }, function(res)
                    if not res or not res.ok then
                        local code = res and res.code or "db"
                        util.log("loot", "warn", "love box %d: %s not added (%s)", row.cid, uname, code)
                    end
                end)
            end
        end
    end)
end

-- One item out of a loot table (upstream CreateLootItem): its uname and starting data (JSON text or nil), for the
-- anticheat's hacker traps. nil, nil for an unknown table.
function pickItem(tableName)
    local tbl = lootTable(tostring(tableName))
    if not tbl then
        return nil, nil
    end
    local unames = {}
    for _ = 1, 20 do
        unames = roll.pick(tbl, 1, 100, 1, math.random)
        if #unames > 0 then
            break
        end
    end
    local def = unames[1] and exports.data:itemType(unames[1])
    if not def then
        return nil, nil
    end
    return def.uname, initialData(def, tostring(tableName))
end

-- The starting data (JSON text or nil) loot gives an item of this type: medical rolls, a random liquid fill, a
-- partial magazine. `unameOrDef` is a type name or its definition; dev's /additem picker asks for it by name.
function initialData(unameOrDef, tableName)
    local def = type(unameOrDef) == "table" and unameOrDef or exports.data:itemType(unameOrDef)
    if not def then
        return nil
    end
    local cal = def.categoryData and def.categoryData.calibre
    local ammoTypes = cal and exports.data:ammoTypesForCalibre(cal) or nil
    local medical = roll.MEDICAL_DATA[def.uname] and exports.character:medicalLootData(def.uname)
    return medical or roll.initialItemData(def, tableName, ammoTypes, math.random)
end

-- Stocks a vehicle's trunk or glovebox container with up to `count` items rolled from tableName (the glovebox's
-- table holds small items only); one that does not fit is skipped. Returns the number rolled;
-- loot.vehicleContainerStocked follows with how many went in.
function stockVehicleContainer(containerId, tableName, count)
    containerId, count = tonumber(containerId), math.floor(tonumber(count) or 0)
    if not containerId or count < 1 then
        return 0
    end
    local rolled = {}
    for _ = 1, count do
        local uname, data = pickItem(tableName)
        if uname then
            rolled[#rolled + 1] = { uname = uname, data = data }
        end
    end
    local placed = 0
    local function place(i)
        local r = rolled[i]
        if not r then
            return log.event(
                "loot.vehicleContainerStocked",
                { container_id = containerId, rolled = #rolled, items = placed }
            )
        end
        db.call("item_create_in_container", { r.uname, containerId }, function(res)
            if res and res.ok then
                placed = placed + 1
                if r.data and res.payload and res.payload.item_id then
                    db.exec("UPDATE items SET data = ? WHERE id = ?", { r.data, res.payload.item_id })
                end
            elseif not res or res.code ~= "CONTAINER_FULL" then
                util.log(
                    "loot",
                    "warn",
                    "vehicle container %d: %s not added (%s)",
                    containerId,
                    r.uname,
                    res and res.code or "db"
                )
            end
            place(i + 1)
        end)
    end
    place(1)
    return #rolled
end

-- Rolls the due points in `rows` (loot_spawns rows: due when next_roll_at has passed and no item of the previous roll
-- is left) while their zone has allowance and no player is within world.min_player_distance, and places the batch
-- with one loot_roll call. done(ok, spots, items): ok false when the call failed (the caller reloads the allowance),
-- spots and items what was placed. A quiet batch emits no lootSpawned. The caller holds budgetBusy.
-- Include loot near the expanded placement search, with room for slot offsets and both item footprints.
-- The boxes go in as one JSON array and each is a range read of the spatial index. A single MULTIPOLYGON of every
-- box has a bounding box as wide as the points lie apart, and read all of world_items_pos (2 s for 60 points).
local NEAR = roll.WORLD_SEARCH_RADIUS + 6.5
local LYING_SQL = "SELECT DISTINCT i.id, i.type_uname, i.x, i.y, i.z, i.rz, i.ground_nx, i.ground_ny "
    .. "FROM JSON_TABLE(?, '$[0][*]' COLUMNS (x0 DOUBLE PATH '$[0]', y0 DOUBLE PATH '$[1]', "
    .. "x1 DOUBLE PATH '$[2]', y1 DOUBLE PATH '$[3]')) b "
    .. "JOIN world_items_pos p ON MBRContains(ENVELOPE(LINESTRING(POINT(b.x0, b.y0), POINT(b.x1, b.y1))), p.pos) "
    .. "JOIN items i ON i.id = p.item_id WHERE IFNULL(i.interior, 0) = 0 AND IFNULL(i.dimension, 0) = 0"
local function lyingNear(rows, cb)
    local boxes = {}
    for _, s in ipairs(rows) do
        boxes[#boxes + 1] = { s.x - NEAR, s.y - NEAR, s.x + NEAR, s.y + NEAR }
    end
    if #boxes == 0 then
        return cb({})
    end
    db.query(LYING_SQL, { toJSON(boxes) }, function(lying)
        local placed = {}
        for _, r in ipairs(lying or {}) do
            local x, y, z = tonumber(r.x), tonumber(r.y), tonumber(r.z)
            if x and y and z then
                -- its stored z is its origin less its type's modelz; its top face lies as it lies
                local def = exports.data:itemType(r.type_uname)
                local rest = itemRest[r.type_uname] or select(2, itemShape(r.type_uname, def))
                placed[#placed + 1] = roll.lyingFootprint(
                    x,
                    y,
                    z + (def and def.modelz or 0),
                    tonumber(r.rz) or 0,
                    rest,
                    r.ground_nx,
                    r.ground_ny
                )
            end
        end
        cb(placed)
    end)
end

-- Where an item dropped by hand comes to rest (items/server/hands.lua): on the ground at (x, y) (height gz, slope
-- normal snx, sny, from the server's world) with heading rz, flush as loot lies, and when its footprint lands on items
-- already lying there (`lying`: rows of type_uname, x, y, z, rz, ground_nx, ground_ny) it settles on their top faces as
-- they lie, as a rigid flat body would (roll.settle). Things taller than a metre are stepped around, not climbed.
-- With `byShape` it then tips into the pose its shape rests in there (settleByShape), which can turn its heading.
-- Returns z, nx, ny (false when flat), the heading and the box a tipped pose fills ({ bounds, rz, nx, ny }, false
-- when it lies as declared), or false for a type without rest data.
local CLIMB_MAX = 1.0

-- an item type's rest data (shared/item_rest.lua: { base, cx, cy, class, longX, sx, sy, sz }), false without any
function restData(uname)
    return itemRest[uname] or false
end

function restPose(uname, x, y, gz, snx, sny, rz, lying, byShape)
    local rest = itemRest[uname]
    x, y, gz, rz = tonumber(x), tonumber(y), tonumber(gz), tonumber(rz)
    if not rest or not x or not y or not gz or not rz then
        return false
    end
    local def = exports.data:itemType(uname)
    local placed = {}
    for _, r in ipairs(type(lying) == "table" and lying or {}) do
        local other = itemRest[r.type_uname]
        local ox, oy, oz = tonumber(r.x), tonumber(r.y), tonumber(r.z)
        if other and ox and oy and oz and (other[8] or 0) <= CLIMB_MAX then
            -- its stored z is its origin less its type's modelz; its top face lies as it lies (tilted by its normal)
            local odef = exports.data:itemType(r.type_uname)
            local fp = roll.lyingFootprint(
                ox,
                oy,
                oz + (odef and odef.modelz or 0),
                tonumber(r.rz) or 0,
                other,
                r.ground_nx,
                r.ground_ny
            )
            if fp.top - gz <= CLIMB_MAX then -- a pile grows no taller than that either
                placed[#placed + 1] = fp
            end
        end
    end
    local slot = { 0, 0, gz, tonumber(snx) or 0, tonumber(sny) or 0 }
    local _, _, z, _, nx, ny = roll.settle(x, y, slot, rest, def and def.modelz or 0, rz, false, placed)
    -- A tipped pose fills another box than the rest row: its own bounds, at the heading and normal it had before
    -- it tipped. Whoever checks the spot for room (items' drop) probes that box, not the row turned by the tilt.
    local box = false
    if byShape then
        local pose = itemShape(uname, def)
        if pose then
            box = { pose.bounds, rz, nx or 0, ny or 0 }
        end
        _, _, z, rz, nx, ny = settleByShape(uname, def, rest, x, y, z, rz, nx, ny)
    end
    return z, nx or false, ny or false, rz, box
end

local function placeRollsAmong(rows, done, quiet, placed)
    local players, minDist = playerPositions(), setting("world.min_player_distance", 150)
    local rolls, zoneOf, leaning = {}, {}, 0
    for _, s in ipairs(rows) do
        local clear = (allowance[s.zone] or 0) > 0 and budget.clearOfPlayers(s.x, s.y, players, minDist)
        if clear and not busy[s.id] then
            local r = rollSpawn(s, placed)
            leaning = leaning + (r and r.leaning or 0)
            if r then
                busy[s.id] = true
                zoneOf[s.id] = s.zone
                rolls[#rolls + 1] = r
            end
        end
    end
    if #rolls == 0 then
        return done(true, 0, 0)
    end
    local started = getTickCount()
    -- an item left untouched on its point lies loot.point_despawn_minutes (corpses keep loot.despawn_minutes)
    local despawn = setting("loot.point_despawn_minutes", 1440)
    db.call("loot_roll", { toJSON(rolls), despawn }, function(res, sent)
        local zoneSeen, zoneCount, itemCount = {}, 0, 0
        for _, r in ipairs(sent) do
            busy[r.s] = nil
            itemCount = itemCount + #r.items
            local zone = zoneOf[r.s]
            if zone and not zoneSeen[zone] then
                zoneSeen[zone] = true
                zoneCount = zoneCount + 1
            end
        end
        local line =
            { zones = zoneCount, spots = #sent, items = itemCount, leaning = leaning, ms = getTickCount() - started }
        if not res or not res.ok then
            line.ok, line.code = false, res and res.code or "DB_ERROR"
            log.event("loot.rolled", line, "warn")
            return done(false, 0, 0)
        end
        log.event("loot.rolled", line)
        if not quiet then
            for _, r in ipairs(sent) do
                triggerEvent("lootSpawned", resourceRoot, r.s, #r.items, r.items)
            end
        end
        fillLoveBoxes(sent)
        done(true, #sent, itemCount)
    end, rolls)
end

local function placeRolls(rows, done, quiet)
    lyingNear(rows, function(placed)
        placeRollsAmong(rows, done, quiet, placed)
    end)
end

-- Rolls the due points inside a box around (x, y) (the dev /rollloot), with the guards of the world fill.
function rollNear(x, y, radius, onDone)
    if budgetBusy then
        if onDone then
            onDone()
        end
        return false
    end
    budgetBusy = true
    local function finish()
        budgetBusy = false
        if onDone then
            onDone()
        end
    end
    local batch = setting("loot.roll_batch", 300)
    local sql = "SELECT s.id, s.x, s.y, s.z, s.zone, s.table_name, s.weight, s.size, s.rooftop, s.ground, s.interior, s.dimension "
        .. "FROM loot_spawns s "
        .. "JOIN loot_spawn_state st ON st.spawn_id = s.id WHERE s.enabled = 1 AND st.next_roll_at <= NOW() "
        .. "AND NOT EXISTS (SELECT 1 FROM items i WHERE i.loot_spawn_id = s.id) "
        .. string.format(
            "AND MBRContains(ST_GeomFromText('POLYGON((%g %g,%g %g,%g %g,%g %g,%g %g))'), s.pos) LIMIT %d",
            x - radius,
            y - radius,
            x + radius,
            y - radius,
            x + radius,
            y + radius,
            x - radius,
            y + radius,
            x - radius,
            y - radius,
            batch
        )
    db.query(sql, {}, function(rows)
        if not rows then
            return finish()
        end
        placeRolls(rows, function(ok)
            if ok then
                return finish()
            end
            loadAllowances(onDone) -- restore reservations from the rolled-back transaction
        end)
    end)
    return true
end

-- Due points of one zone in random order, from anywhere in the zone, weighted by roll.DRAW_WEIGHTS: the smallest
-- exponential key -LOG(1 - RAND()) / weight comes first, so a point of weight 20 is drawn 20 times as readily.
-- Every enabled point of the zone gets its key from the index alone (ix_loot_spawns_zone covers enabled and
-- table_name), the keys are sorted, and only then are points checked for being due and empty, in key order, until
-- LIMIT is reached (STRAIGHT_JOIN keeps that order): a few dozen lookups instead of one per point of the zone.
local DUE_IN_ZONE = "SELECT STRAIGHT_JOIN s.id, s.x, s.y, s.z, s.zone, s.table_name, s.weight, s.size, s.rooftop, s.ground, s.interior, s.dimension "
    .. "FROM (SELECT s.id, -LOG(1 - RAND()) / "
    .. roll.drawWeightSql("s.table_name")
    .. " AS k FROM loot_spawns s WHERE s.enabled = 1 AND s.zone = ?) p "
    .. "JOIN loot_spawn_state st ON st.spawn_id = p.id JOIN loot_spawns s ON s.id = p.id "
    .. "WHERE st.next_roll_at <= NOW() AND NOT EXISTS (SELECT 1 FROM items i WHERE i.loot_spawn_id = p.id) "
    .. "ORDER BY p.k LIMIT %d"

-- The refill's placement (ADR 0001 point 4, correction of 2026-11-12): every zone spends its allowance on due points
-- drawn at random from the whole zone, never near a player, zone after zone. Most points roll fewer items than they
-- could, many none, so a zone draws a few points per item it is owed, and draws again until its allowance is spent or
-- a draw rolls no point. onDone(items placed) follows; a quiet fill (refillNow) emits no lootSpawned.
function fillWorld(onDone, quiet)
    if budgetBusy then
        if onDone then
            onDone(0)
        end
        return false
    end
    budgetBusy = true
    local zones = {}
    for zone, left in pairs(allowance) do
        if left > 0 then
            zones[#zones + 1] = zone
        end
    end
    local i, placed = 1, 0
    local function step()
        local zone = zones[i]
        if not zone then
            budgetBusy = false
            if onDone then
                onDone(placed)
            end
            return
        end
        local left = allowance[zone] or 0
        if left <= 0 then
            i = i + 1
            return step()
        end
        local limit = math.floor(math.min(setting("loot.roll_batch", 300), left * 4 + 10))
        db.query(string.format(DUE_IN_ZONE, limit), { zone }, function(rows)
            if not rows or #rows == 0 then
                i = i + 1
                return step()
            end
            placeRolls(rows, function(ok, spots, items)
                if not ok then
                    return loadAllowances(onDone) -- restore reservations from the rolled-back transaction
                end
                placed = placed + items
                if spots == 0 then
                    i = i + 1
                end
                step()
            end, quiet)
        end)
    end
    step()
    return true
end

-- Maintenance: place the allowance there is now instead of waiting for the next refill tick. false while a
-- placement or refill is running.
function rollWorldNow()
    return fillWorld()
end

-- The snack machines' own budget (world/server/vending.lua through stockContainer), apart from the loot points': per
-- zone a capacity of loot.vending_fill of the slots of the machines there (scaled for the players online like the
-- loot cap), alive = what they were stocked with that still exists (loot_zone "v_<zone>", carried too while
-- loot.count_carried), refilled every tick by budget.refill at loot.vending_refill_rate with a floor of
-- loot.vending_refill_floor per hour, banked between restocks up to the deficit. Kept in memory: a restart starts
-- every zone at nothing and the ticks earn it back (ADR 0001: restarts never mint supply).
local VENDING = "v_"
local fixedContainers = {} -- container id -> { zone, size }, learned from stockContainer
local vendingAllowance, vendingRemainder = {}, {}

function vendingTick(scale, interval)
    local slots = {}
    for _, c in pairs(fixedContainers) do
        slots[c.zone] = (slots[c.zone] or 0) + c.size
    end
    if not next(slots) then
        return
    end
    local sql = "SELECT loot_zone, COUNT(*) AS n FROM items WHERE loot_zone LIKE 'v\\_%' "
        .. (setting("loot.count_carried", 1) == 0 and "AND holder_char_id IS NULL " or "")
        .. "GROUP BY loot_zone"
    db.query(sql, {}, function(rows)
        if not rows then
            return
        end
        local alive = {}
        for _, r in ipairs(rows) do
            alive[r.loot_zone] = tonumber(r.n) or 0
        end
        local rate, floor = setting("loot.vending_refill_rate", 0.5), setting("loot.vending_refill_floor", 0.05)
        for zone, n in pairs(slots) do
            local cap = math.floor(n * setting("loot.vending_fill", 0.5) * scale + 0.5)
            local have = alive[VENDING .. zone] or 0
            local spawns, rem = budget.refill(cap, have, vendingRemainder[zone] or 0, rate, floor, interval)
            vendingRemainder[zone] = rem
            vendingAllowance[zone] = math.min((vendingAllowance[zone] or 0) + spawns, math.max(cap - have, 0))
            log.event(
                "loot.vendingTicked",
                { zone = zone, cap = cap, alive = have, spawned = spawns, allowance = vendingAllowance[zone] }
            )
        end
    end)
end

-- Restocks a fixed container of `size` slots (the snack machines, world/server/vending.lua) out of its zone's vending
-- budget: up to `free` items rolled from `tableName` (one pick per free slot, two of a kind allowed), no more than
-- the budget still allows, appended by loot_stock_container with loot_zone "v_<zone>" (the zone is that of the
-- nearest loot point, looked up once). Every item of the table must be of size 1. Asynchronous:
-- lootContainerStocked (containerId, created) follows on resourceRoot when the call went through. false when nothing
-- was asked of the database.
function stockContainer(containerId, x, y, tableName, free, size)
    containerId, free, size = tonumber(containerId), tonumber(free) or 0, tonumber(size) or 0
    local tbl = lootTable(tostring(tableName))
    if not containerId or not tbl then
        return false
    end
    local function stock(zone)
        local left = vendingAllowance[zone] or 0
        local unames = roll.fill(tbl, math.min(free, left), math.random)
        if #unames == 0 then
            return
        end
        vendingAllowance[zone] = left - #unames
        local items = {}
        for i, uname in ipairs(unames) do
            items[i] = { u = uname }
        end
        db.call("loot_stock_container", { containerId, VENDING .. zone, toJSON(items) }, function(res)
            local made = res and res.ok and res.payload and tonumber(res.payload.created) or 0
            local line = { container_id = containerId, zone = zone, rolled = #unames, items = made }
            if not (res and res.ok) then
                vendingAllowance[zone] = (vendingAllowance[zone] or 0) + #unames -- the rolled-back call spent nothing
                line.ok, line.code = false, res and res.code or "DB_ERROR"
                return log.event("loot.containerStocked", line, "warn")
            end
            if made < #unames then
                vendingAllowance[zone] = (vendingAllowance[zone] or 0) + #unames - made
            end
            log.event("loot.containerStocked", line)
            triggerEvent("lootContainerStocked", resourceRoot, containerId, made)
        end)
    end
    local known = fixedContainers[containerId]
    if known then
        known.size = size > 0 and size or known.size
        if free > 0 then
            stock(known.zone)
        end
        return free > 0
    end
    local sql = string.format(
        "SELECT zone FROM loot_spawns WHERE enabled = 1 ORDER BY ST_Distance(pos, POINT(%f, %f)) LIMIT 1",
        tonumber(x) or 0,
        tonumber(y) or 0
    )
    db.one(sql, {}, function(row)
        if row and row.zone then
            fixedContainers[containerId] = { zone = row.zone, size = size }
            if free > 0 then
                stock(row.zone)
            end
        end
    end)
    return true
end

local overlay = loadFile("server/overlay.lua")({
    db = db,
    roll = roll,
    setting = setting,
    allowance = function()
        return allowance
    end,
})

-- The types with a server limit (data lootLimits: the Satellite Phone) and how many of each exist, for the roll
-- (roll.setLive). Counted before the first fill and every LIMIT_COUNT_MS after: items die and leave between counts.
local LIMIT_COUNT_MS = 60000

local function countLimited(done)
    local names = {}
    for uname in pairs(exports.data:lootLimits() or {}) do
        names[#names + 1] = "'" .. uname:gsub("[^%w_]", "") .. "'"
    end
    if #names == 0 then
        roll.setLive({})
        return done and done()
    end
    local sql = "SELECT type_uname, COUNT(*) AS n FROM items WHERE type_uname IN ("
        .. table.concat(names, ",")
        .. ") GROUP BY type_uname"
    db.query(sql, {}, function(rows)
        local counts = {}
        for _, r in ipairs(rows or {}) do
            counts[r.type_uname] = tonumber(r.n) or 0
        end
        roll.setLive(counts)
        return done and done()
    end)
end

addEventHandler("onResourceStart", resourceRoot, function()
    if not db.connect("loot") then
        return
    end
    db.settings(function(map)
        settings = map
        drops.start()
        overlay.start()
        local perPoint, mult = setting("loot.items_per_point", 2.0), setting("loot.cap_multiplier", 0.25)
        db.exec(UPSERT_BUDGETS, { perPoint, mult }, function()
            loadAllowances(function()
                countLimited(fillWorld)
            end)
        end)
        setTimer(countLimited, LIMIT_COUNT_MS, 0)
        if isTimer(refillTimer) then
            killTimer(refillTimer)
        end
        refillTimer = setTimer(refillTick, setting("world.refill_interval_s", 300) * 1000, 0)
    end)
    -- only the points that have no state yet: the anti-join reads two indexes and inserts nothing on a normal start
    db.exec(
        "INSERT IGNORE INTO loot_spawn_state (spawn_id, next_roll_at) SELECT s.id, NOW() FROM loot_spawns s "
            .. "WHERE NOT EXISTS (SELECT 1 FROM loot_spawn_state st WHERE st.spawn_id = s.id)",
        {}
    )
end)

addEventHandler("onResourceStop", resourceRoot, function()
    drops.stop()
end)

-- Export for staff tooling and the smoke test: the loot budget per zone as cached since the last refill tick
function lootAllowances()
    local out = {}
    for zone, n in pairs(allowance) do
        out[zone] = n
    end
    return out
end

-- Exports for staff (/sc, /wc) and other resources
function dropSupply(typeIdx, x, y, z, locationName)
    return drops.dropSupply(typeIdx, x, y, z, locationName)
end

function dropWeaponCache(x, y, z)
    return drops.dropWeaponCache(x, y, z)
end

function supplyDropTypes()
    return drops.types()
end

function dropStatus()
    return drops.status()
end

-- world's code hunt, on every new code: a new haul in the SF lockup's stash
function stockLockup()
    return drops.stockLockup()
end
