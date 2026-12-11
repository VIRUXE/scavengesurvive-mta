-- Ghosts of lost keyed vehicles. When a vehicle whose key exists somewhere blows up or sinks, a record of it stays in
-- vehicle_ghosts. Two kinds of player see a translucent, non-solid copy of it with a label (client/ghosts.lua):
-- - The characters the vehicle's keys count for. A key counts for the living character carrying it (on them, held,
--   or in a bag they wear); a key nobody carries (on the ground, in a box, in another vehicle's trunk) counts for
--   whoever left it there, the last character that handled it. They see the ghost for one session only: the session
--   it was first shown in, or their next login if they were offline at the time. Respawns and a vehicles restart
--   inside that session keep it; after a new login it is gone.
-- - Staff on duty. They see every ghost of the last KEEP_DAYS, with who was near, the last driver and the key holders.
-- A vehicle with a key code but no Key item (every ignition has a code) leaves no ghost. An exploded one carries its
-- cause (server/blasts.lua): the player behind it and whether another vehicle's explosion set it off.
-- ctx = { db, net, log, info } built by server/main.lua.
return function(ctx)
    local db, log, info = ctx.db, ctx.log, ctx.info

    local KEEP_DAYS = 30
    local NEAR_M = 150 -- players this close when it went are listed for staff
    local SESSION = "vehicles.ghostSession" -- server-only element data: when this connection's first spawn was

    local ghosts = {} -- id -> ghost, every ghost younger than KEEP_DAYS
    local own = {} -- player -> { [ghostId] = true }: the ghosts that player's character sees this session
    local ready = {} -- player -> true once client/ghosts.lua has asked (it cannot get the event before that)

    -- Every Key item cut for this code, and the alive character carrying it, if one is. A key in a bag is walked up
    -- through the bags it sits in to whoever wears or holds the outermost one. The vehicle's own glovebox and trunk
    -- do not count: a key that went up with the vehicle makes nobody its owner.
    local KEY_HOLDERS = "WITH RECURSIVE k (id, container_id, holder, d) AS ("
        .. " SELECT i.id, i.container_id, i.holder_char_id, 0 FROM items i"
        .. " LEFT JOIN containers c0 ON c0.id = i.container_id"
        .. " WHERE i.type_uname = 'Key'"
        .. " AND CAST(COALESCE(JSON_VALUE(i.data, '$[0].code'), JSON_VALUE(i.data, '$.code')) AS UNSIGNED) = ?"
        .. " AND NOT (c0.owner_vehicle_id <=> ?)"
        .. " UNION ALL"
        .. " SELECT k.id, b.container_id, b.holder_char_id, k.d + 1 FROM k"
        .. " JOIN containers c ON c.id = k.container_id JOIN items b ON b.id = c.owner_item_id"
        .. " WHERE k.holder IS NULL AND k.d < 6)"
        .. " SELECT k.id AS key_id, ch.id AS char_id, a.name AS name FROM k"
        .. " LEFT JOIN containers c ON c.id = k.container_id"
        .. " LEFT JOIN characters ch ON ch.id = COALESCE(k.holder, c.owner_char_id) AND ch.alive = 1"
        .. " LEFT JOIN accounts a ON a.id = ch.account_id"

    -- A key no living character carries counts for whoever left it there: the last character game_log names for that
    -- key (a drop, a put-away, a move). game_log keeps 90 days, items history only 14. %s: key ids from KEY_HOLDERS.
    local LAST_HANDLER = "SELECT g.item_id AS key_id, ch.id AS char_id, a.name AS name FROM game_log g"
        .. " JOIN characters ch ON ch.id = g.character_id AND ch.alive = 1"
        .. " JOIN accounts a ON a.id = ch.account_id"
        .. " WHERE g.id IN (SELECT MAX(id) FROM game_log WHERE item_id IN (%s) AND character_id IS NOT NULL"
        .. " GROUP BY item_id)"

    local LAST_DRIVER = "SELECT name FROM vehicle_events WHERE vehicle_id = ? AND seat = 0 AND action = 'enter' "
        .. "ORDER BY id DESC LIMIT 1"

    local SELECT_GHOSTS = "SELECT id, vehicle_id, type_uname, model, x, y, z, rx, ry, rz, interior, dimension, colors, "
        .. "reason, last_driver, nearby, holders, cause_by, cause_weapon, chain_vehicle_id, chain_uname, "
        .. "UNIX_TIMESTAMP(at) AS ts, DATE_FORMAT(at, '%Y-%m-%d %H:%i') AS at_text FROM vehicle_ghosts"

    local function onDuty(p)
        return getElementData(p, "staff.duty") == true
    end

    -- MTA's toJSON wraps its value in an array: the columns hold the plain JSON array (json() / decode())
    local function json(t)
        return toJSON(t, true):sub(2, -2)
    end

    local function decode(s)
        if type(s) ~= "string" or s == "" then
            return {}
        end
        return fromJSON("[" .. s .. "]") or {}
    end

    local function fromRow(r)
        return {
            id = tonumber(r.id),
            vehicleId = tonumber(r.vehicle_id),
            uname = r.type_uname or nil,
            model = tonumber(r.model),
            x = tonumber(r.x),
            y = tonumber(r.y),
            z = tonumber(r.z),
            rx = tonumber(r.rx) or 0,
            ry = tonumber(r.ry) or 0,
            rz = tonumber(r.rz) or 0,
            int = tonumber(r.interior) or 0,
            dim = tonumber(r.dimension) or 0,
            colors = decode(r.colors),
            reason = r.reason,
            driver = r.last_driver or nil,
            nearby = decode(r.nearby),
            holders = decode(r.holders),
            by = r.cause_by or nil,
            weapon = tonumber(r.cause_weapon),
            chainId = tonumber(r.chain_vehicle_id),
            chainUname = r.chain_uname or nil,
            ts = tonumber(r.ts) or getRealTime().timestamp,
            atText = r.at_text or "",
        }
    end

    -- one ghost as a client gets it: an age, not a time, so the client's clock does not matter
    local function entry(g, staff, now)
        local e = {
            id = g.id,
            uname = g.uname,
            model = g.model,
            x = g.x,
            y = g.y,
            z = g.z,
            rx = g.rx,
            ry = g.ry,
            rz = g.rz,
            int = g.int,
            dim = g.dim,
            colors = g.colors,
            reason = g.reason,
            by = g.by,
            chain = g.chainId ~= nil,
            age = math.max(0, now - g.ts),
        }
        if staff then
            e.staff = true
            e.vehicleId = g.vehicleId
            e.driver = g.driver
            e.nearby = g.nearby
            e.holders = g.holders
            e.weapon = g.weapon
            e.chainId = g.chainId
            e.chainUname = g.chainUname
            e.atText = g.atText
        end
        return e
    end

    local function send(p)
        if not isElement(p) or not ready[p] then
            return
        end
        local staff, mine, now = onDuty(p), own[p] or {}, getRealTime().timestamp
        local list = {}
        for id, g in pairs(ghosts) do
            if staff or mine[id] then
                list[#list + 1] = entry(g, staff, now)
            end
        end
        triggerClientEvent(p, "vehicleGhostsChanged", p, list)
    end

    local function sendAll()
        for p in pairs(ready) do
            send(p)
        end
    end

    -- Which ghosts this character sees this session: the ones never shown yet, and the ones first shown since this
    -- connection's first spawn (so a vehicles restart or a respawn does not lose them).
    local function loadOwn(p, charId)
        if not isElement(p) or not charId then
            return
        end
        local start = getElementData(p, SESSION)
        if type(start) ~= "number" then
            start = getRealTime().timestamp
            setElementData(p, SESSION, start, false)
        end
        db.query(
            "SELECT ghost_id, shown_at IS NULL AS fresh FROM vehicle_ghost_viewers "
                .. "WHERE character_id = ? AND (shown_at IS NULL OR shown_at >= FROM_UNIXTIME(?))",
            { charId, start },
            function(rows)
                if not isElement(p) or rows == false then
                    return
                end
                local mine, fresh = {}, {}
                for _, r in ipairs(rows) do
                    local id = tonumber(r.ghost_id)
                    if ghosts[id] then
                        mine[id] = true
                        if tonumber(r.fresh) == 1 then
                            fresh[#fresh + 1] = id
                        end
                    end
                end
                own[p] = mine
                if #fresh > 0 then
                    db.exec(
                        "UPDATE vehicle_ghost_viewers SET shown_at = NOW() WHERE character_id = ? AND ghost_id IN ("
                            .. table.concat(fresh, ",")
                            .. ")",
                        { charId }
                    )
                    log.event("vehicle.ghostShown", { player = p, character_id = charId, ghosts = fresh })
                end
                send(p)
            end
        )
    end

    local function characterOf(p)
        local ok, cid = pcall(function()
            return exports.character:getCharacterId(p)
        end)
        return ok and tonumber(cid) or nil
    end

    local function playerOf(charId)
        local ok, p = pcall(function()
            return exports.character:getPlayerByCharacterId(charId)
        end)
        return ok and isElement(p) and p or nil
    end

    -- The characters the keys count for (see the header): KEY_HOLDERS, then LAST_HANDLER for the keys nobody carries.
    -- cb(viewers, names), or nothing at all when no key for this code is left.
    local function keyOwners(code, vid, cb)
        db.query(KEY_HOLDERS, { code, vid }, function(rows)
            if not rows or #rows == 0 then
                return -- no key was ever cut, or it went up with the vehicle
            end
            local carried, loose = {}, {}
            for _, r in ipairs(rows) do
                local kid = tonumber(r.key_id)
                if kid then
                    carried[kid] = carried[kid] or tonumber(r.char_id) ~= nil
                end
            end
            for kid, has in pairs(carried) do
                if not has then
                    loose[#loose + 1] = kid
                end
            end
            local function done(all)
                local viewers, names, seen = {}, {}, {}
                for _, r in ipairs(all) do
                    local cid = tonumber(r.char_id)
                    if cid and not seen[cid] then
                        seen[cid] = true
                        viewers[#viewers + 1] = cid
                        names[#names + 1] = r.name or ("#" .. cid)
                    end
                end
                cb(viewers, names)
            end
            if #loose == 0 then
                return done(rows)
            end
            db.query(LAST_HANDLER:format(table.concat(loose, ",")), {}, function(more)
                for _, r in ipairs(more or {}) do
                    rows[#rows + 1] = r
                end
                done(rows)
            end)
        end)
    end

    -- the ghost is stored: keep it, show it to its online viewers and to staff on duty
    local function added(gid, g, viewers, online)
        ghosts[gid] = g
        -- an online holder sees it now, in this session; an offline one at their next login
        for _, cid in ipairs(viewers) do
            local p = online[cid]
            if p and isElement(p) then
                own[p] = own[p] or {}
                own[p][gid] = true
                send(p)
            end
        end
        for p in pairs(ready) do
            if onDuty(p) then
                send(p)
            end
        end
        log.event("vehicle.ghostCreated", {
            vehicle_id = g.vehicleId,
            ghost_id = gid,
            uname = g.uname,
            reason = g.reason,
            viewers = viewers,
            x = g.x,
            y = g.y,
            z = g.z,
        })
    end

    -- v is going (reason "exploded" or "sunk"): record it if a key for it exists, and show it to who should see it.
    -- cause (exploded only, server/blasts.lua): { by = name, weapon, chainId, chainUname }, any of them nil.
    local function record(v, reason, cause)
        local i = info[v]
        if not i or not i.keyCode or i.keyCode == 0 or not i.id then
            return
        end
        cause = cause or {}
        local x, y, z = getElementPosition(v)
        local rx, ry, rz = getElementRotation(v)
        local now = getRealTime().timestamp
        local g = {
            vehicleId = i.id,
            uname = i.uname,
            model = getElementModel(v),
            x = x,
            y = y,
            z = z,
            rx = rx,
            ry = ry,
            rz = rz,
            int = getElementInterior(v),
            dim = getElementDimension(v),
            colors = { getVehicleColor(v, true) },
            reason = reason,
            nearby = {},
            by = cause.by,
            weapon = cause.weapon,
            chainId = cause.chainId,
            chainUname = cause.chainUname,
            ts = now,
            atText = os.date("%Y-%m-%d %H:%M", now),
        }
        for _, p in ipairs(getElementsByType("player")) do
            local px, py, pz = getElementPosition(p)
            local d = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
            if getElementDimension(p) == g.dim and d <= NEAR_M then
                g.nearby[#g.nearby + 1] = string.format("%s %dm", getPlayerName(p), math.floor(d + 0.5))
            end
        end
        local code = i.keyCode
        keyOwners(code, g.vehicleId, function(viewers, names)
            g.holders = names
            db.one(LAST_DRIVER, { g.vehicleId }, function(d)
                g.driver = d and d.name or nil
                local online, list = {}, {}
                for _, cid in ipairs(viewers) do
                    online[cid] = playerOf(cid)
                    list[#list + 1] = { char = cid, online = online[cid] and 1 or 0 }
                end
                db.call("vehicle_ghost_add", {
                    g.vehicleId,
                    g.uname,
                    g.model,
                    x,
                    y,
                    z,
                    rx,
                    ry,
                    rz,
                    g.int,
                    g.dim,
                    json(g.colors),
                    code,
                    reason,
                    g.driver,
                    json(g.nearby),
                    json(names),
                    json(list),
                    n = 18,
                }, function(res)
                    local gid = res and res.ok and res.payload and tonumber(res.payload.ghost_id)
                    if not gid then
                        return
                    end
                    g.id = gid
                    if g.by or g.weapon or g.chainId then
                        db.exec(
                            "UPDATE vehicle_ghosts SET cause_by = ?, cause_weapon = ?, chain_vehicle_id = ?, "
                                .. "chain_uname = ? WHERE id = ?",
                            { g.by, g.weapon, g.chainId, g.chainUname, gid }
                        )
                    end
                    added(gid, g, viewers, online)
                end)
            end)
        end)
    end

    -- v came back up: its sunk ghost is wrong now
    local function surfaced(v)
        local i = info[v]
        if not i or not i.id then
            return
        end
        local gone = false
        for id, g in pairs(ghosts) do
            if g.vehicleId == i.id and g.reason == "sunk" then
                ghosts[id] = nil
                gone = true
            end
        end
        if gone then
            db.exec("DELETE FROM vehicle_ghosts WHERE vehicle_id = ? AND reason = 'sunk'", { i.id })
            sendAll()
        end
    end

    local function purge()
        db.exec("DELETE FROM vehicle_ghosts WHERE at < NOW() - INTERVAL ? DAY", { KEEP_DAYS })
        local cut, gone = getRealTime().timestamp - KEEP_DAYS * 86400, false
        for id, g in pairs(ghosts) do
            if g.ts < cut then
                ghosts[id] = nil
                gone = true
            end
        end
        if gone then
            sendAll()
        end
    end

    addEventHandler("characterSpawned", root, function(charId)
        loadOwn(source, tonumber(charId))
    end)

    ctx.net.handler("vehicleGhostsRequested", function(p)
        ready[p] = true
        send(p)
    end, { rate = 2 })

    addEventHandler("onElementDataChange", root, function(key)
        if key == "staff.duty" and getElementType(source) == "player" then
            send(source)
        end
    end)

    addEventHandler("onPlayerQuit", root, function()
        own[source], ready[source] = nil, nil
    end)

    -- after server/main.lua's own onResourceStart handler, which opens the connection (registered before this one)
    addEventHandler("onResourceStart", resourceRoot, function()
        db.exec("DELETE FROM vehicle_ghosts WHERE at < NOW() - INTERVAL ? DAY", { KEEP_DAYS }, function()
            db.query(SELECT_GHOSTS, {}, function(rows)
                for _, r in ipairs(rows or {}) do
                    local g = fromRow(r)
                    ghosts[g.id] = g
                end
                -- a vehicles restart: everyone already playing gets their session's ghosts back
                for _, p in ipairs(getElementsByType("player")) do
                    loadOwn(p, characterOf(p))
                end
                sendAll()
            end)
        end)
    end)
    setTimer(purge, 3600000, 0)

    return { record = record, surfaced = surfaced }
end
