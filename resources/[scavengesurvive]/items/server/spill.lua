-- A sealed box torn open (port: the bin bags the world fills, world/server/boxes.lua, come sealed). The first player
-- to open one lying on the ground crouches over it for spill.TEAR_MS while every client near shakes the bag
-- (bagTearStarted), then container_spill puts everything inside on the ground around it and breaks the seal: from then
-- on it opens like any box. Each item lands on a spot of shared/logic/spill.lua, pulled in from walls and laid flush
-- on the ground the server's world measures there (lib geom.lua, loot's restPose), on top of whatever already lies
-- there; in an interior, or while that world is not ready, at the box's own height. The clients that see the bag are
-- told which items came out of it (bagSpilled), so they draw them tumbling out instead of appearing. What nobody
-- picks up despawns after items.spill_despawn_minutes (0 keeps it).
-- ctx = { db, state, spill = shared/logic/spill.lua, world, charId, isBadInteract, log }
return function(ctx)
    local db, state, logic, world, log = ctx.db, ctx.state, ctx.spill, ctx.world, ctx.log
    local charId, isBadInteract = ctx.charId, ctx.isBadInteract
    local geom = assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))()

    local tearing = {} -- player -> the item id of the box they are tearing open
    local torn = {} -- box item id -> true while someone tears it open

    local INSIDE_SQL = "SELECT i.id, i.type_uname AS uname FROM containers c JOIN items i ON i.container_id = c.id "
        .. "WHERE c.owner_item_id = ? ORDER BY i.slot"
    -- as hands.lua's drop: what lies near enough for a footprint to land on it, built defences aside (walls)
    local LYING_REACH = 4.5
    local LYING_SQL = "SELECT i.type_uname, i.x, i.y, i.z, i.rz, i.ground_nx, i.ground_ny"
        .. " FROM world_items_pos p JOIN items i ON i.id = p.item_id"
        .. " WHERE ST_Contains(ST_GeomFromText(?), p.pos) AND IFNULL(i.interior, 0) = 0"
        .. " AND IFNULL(i.dimension, 0) = 0 AND NOT (i.data IS NOT NULL AND i.data LIKE '%\"defence\"%')"

    -- the players whose client draws this world item
    local function viewers(itemId)
        local out = {}
        for p, sent in pairs(state.sent) do
            if sent[itemId] and isElement(p) then
                out[#out + 1] = p
            end
        end
        return out
    end

    -- cb(rows): { { id, x, y, z, rz, nx, ny }, ... } for container_spill, one per item of `inside`
    local function layOut(row, inside, cb)
        local list = logic.spots(#inside, row.x, row.y, math.random)
        local loot = getResourceFromName("loot")
        local measured = (row.interior or 0) == 0
            and (row.dimension or 0) == 0
            and geom.ready()
            and loot
            and getResourceState(loot) == "running"
        if not measured then
            local rows = {}
            for i, s in ipairs(list) do
                rows[i] = { id = tonumber(inside[i].id), x = s[1], y = s[2], z = row.z, rz = s[3] }
            end
            return cb(rows)
        end
        logic.pullIn(list, row.x, row.y, function(px, py)
            return geom.clear(row.x, row.y, row.z + 0.6, px, py, row.z + 0.25) == false
                and geom.clear(row.x, row.y, row.z + 0.6, px, py, row.z + 0.7) == false
        end)
        local r = logic.FAR + LYING_REACH
        local x, y = row.x, row.y
        local box = string.format(
            "POLYGON((%g %g,%g %g,%g %g,%g %g,%g %g))",
            x - r,
            y - r,
            x + r,
            y - r,
            x + r,
            y + r,
            x - r,
            y + r,
            x - r,
            y - r
        )
        db.query(LYING_SQL, { box }, function(lying)
            lying = lying or {}
            local rows = {}
            for i, s in ipairs(list) do
                local uname = inside[i].uname
                local gz, nx, ny = logic.ground(row.z, geom.below(s[1], s[2], row.z, 0.6, 1.0))
                local z, rz = gz, s[3]
                local lz, lnx, lny, lrz = exports.loot:restPose(uname, s[1], s[2], gz, nx, ny, rz, lying, true)
                if lz then
                    z, nx, ny, rz = lz, lnx or 0, lny or 0, tonumber(lrz) or rz
                    -- the next one out may land on this one
                    lying[#lying + 1] = {
                        type_uname = uname,
                        x = s[1],
                        y = s[2],
                        z = z,
                        rz = rz,
                        ground_nx = lnx,
                        ground_ny = lny,
                    }
                end
                rows[i] = {
                    id = tonumber(inside[i].id),
                    x = s[1],
                    y = s[2],
                    z = z,
                    rz = rz,
                    nx = nx ~= 0 and nx or nil,
                    ny = ny ~= 0 and ny or nil,
                }
            end
            cb(rows)
        end)
    end

    local function spill(player, row)
        db.query(INSIDE_SQL, { row.id }, function(inside)
            if not inside then
                return
            end
            layOut(row, inside, function(rows)
                local minutes = tonumber(state.settings["items.spill_despawn_minutes"]) or 30
                local ids = {}
                for i, r in ipairs(rows) do
                    ids[i] = r.id
                end
                db.call("container_spill", { row.id, toJSON(rows, true), math.floor(minutes * 60) }, function(res)
                    local ok = res and res.ok or false
                    log.event("item.spilled", {
                        player = player,
                        ok = ok,
                        code = res and res.code or "DB_ERROR",
                        item_id = row.id,
                        uname = row.uname,
                        items = ok and tonumber(res.payload.spilled) or 0,
                        item_ids = table.concat(ids, ","),
                        x = math.floor(row.x),
                        y = math.floor(row.y),
                        z = math.floor(row.z),
                        int = row.interior or 0,
                        dim = row.dimension or 0,
                    })
                    if not ok then
                        return
                    end
                    local seeing = viewers(row.id)
                    world.resendEverywhere(row.id) -- its row now says torn: every client redraws it torn open
                    for _, p in ipairs(seeing) do
                        triggerClientEvent(p, "bagSpilled", resourceRoot, row.id, ids)
                        world.syncPlayer(p) -- the items appear without waiting for the next tick
                    end
                end)
            end)
        end)
    end

    -- row: the sealed box's world row (id, uname, x, y, z, interior, dimension). True when the tearing started or
    -- is already under way.
    local function tear(player, row)
        local cid = charId(player)
        if not cid or not row.x or isBadInteract(player) then
            return false
        end
        if tearing[player] or torn[row.id] then
            return true
        end
        tearing[player], torn[row.id] = row.id, true
        local px, py = getElementPosition(player)
        setElementRotation(player, 0, 0, math.deg(math.atan2(px - row.x, row.y - py)) % 360, "default", true)
        setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", logic.TEAR_MS, true, false, false, false)
        for _, p in ipairs(viewers(row.id)) do
            triggerClientEvent(p, "bagTearStarted", player, row.id, logic.TEAR_MS)
        end
        setTimer(function()
            tearing[player], torn[row.id] = nil, nil
            if not isElement(player) then
                return
            end
            setPedAnimation(player)
            if charId(player) ~= cid or isBadInteract(player) then
                return
            end
            local x, y = getElementPosition(player)
            if getDistanceBetweenPoints2D(x, y, row.x, row.y) > logic.REACH then
                return -- walked off before it gave: the bag stays sealed
            end
            spill(player, row)
        end, logic.TEAR_MS, 1)
        return true
    end

    return { tear = tear }
end
