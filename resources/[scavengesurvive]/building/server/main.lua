-- Server-side building interactions, defences, keypads, and plot poles.
-- Ported from upstream Scavenge & Survive (core/itemtype/defences.pwn, core/item/plot-pole.pwn).
local db = assert(loadstring(exports.lib:getModule("db"), "=lib/db.lua"))()
local net = assert(loadstring(exports.lib:getModule("net"), "=lib/net.lua"))()
local util = assert(loadstring(exports.lib:getModule("util"), "=lib/util.lua"))()
local lang = assert(loadstring(exports.lib:getModule("lang"), "=lib/lang.lua"))()
local log = assert(loadstring(exports.lib:getModule("log"), "=lib/log.lua"))()
db.connect("building")

local function loadModule(path)
    local f = assert(fileOpen(path, true), "building: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=building/" .. path))()
end

local defences = loadModule("shared/logic/defences.lua")
local collisionModels = loadModule("server/defence_collision_models.lua")
local touchesDefence = loadModule("server/defence_collision.lua")(collisionModels)
local plotPoleColshapes = {} -- itemId -> colshape
local activeBreaks = {} -- player -> timer
local movingDefences = {} -- itemId -> timer
local pendingSetup = {} -- player -> defence itemId
local pendingOpen = {} -- player -> defence itemId
local passCooldown = {} -- player -> duration in ms (cooldown)
local passFails = {} -- player -> fail count
local lastPassEntry = {} -- player -> timestamp (tick count)
local keypadTries = {} -- player -> { defence id, wrong codes since the last right one }

local DEFENCE_ROW = "SELECT id, type_uname, data, x, y, z, rz, ground_nx, ground_ny, interior, dimension FROM items "
    .. "WHERE id = ? AND container_id IS NULL AND holder_char_id IS NULL"

local geom = assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))()

-- A defence lying flat (built so, or opened by a Motor) lies on the slope under it, as a dropped item does: the
-- ground's normal goes into the built state as gnx / gny, which the items client tilts it by. The row's own
-- ground_nx / ground_ny cannot carry it: the items_ground_reset trigger clears them whenever the row's z moves, which
-- standing a defence up and every Motor toggle do. Main world only (the server's own world, lib geom.lua), only when
-- that ground is within reach of where the panel lies (not a built floor under it); a standing defence keeps none.
-- The slope is read at nine points under the panel (a 3 x 3 grid TILT_STEP apart), never from the one face under
-- its origin: that ray took the 7 cm bevel between two floor slabs, a kerb's side or a wall's foot for a 40 degree
-- hillside and the panel hung in the air at that angle (2026-12-04 and 2026-12-11). The panel lies along the median
-- of the nine faces' normals, so a bevel, kerb or wall under one or two points changes nothing, and only where the
-- nine heights sit on that plane (within TILT_FIT) and the ground is within TILT_REACH of the panel's origin. A
-- step, a ledge's edge, a hole or a face steeper than 45 degrees is nothing a panel lies along: it lies level.
local TILT_MAX = math.sin(math.rad(45))
local TILT_STEP, TILT_FIT, TILT_REACH = 0.6, 0.08, 0.6
local function median(values)
    table.sort(values)
    return values[(#values + 1) / 2]
end
local function setGroundTilt(st, x, y, z, int, dim)
    st.gnx, st.gny = nil, nil
    if st.pose ~= "horizontal" or (int or 0) ~= 0 or (dim or 0) ~= 0 then
        return st
    end
    local points = {}
    for i = -1, 1 do
        for j = -1, 1 do
            points[#points + 1] = { x + i * TILT_STEP, y + j * TILT_STEP, z + 1.0 }
        end
    end
    local hits = geom.groundMany(points)
    if not hits then
        return st
    end
    local nxs, nys, mean = {}, {}, 0
    for n = 1, #points do
        local hit = hits[n]
        if not hit then
            return st
        end
        nxs[n], nys[n], mean = hit[2], hit[3], mean + hit[1] / #points
    end
    if math.abs(hits[5][1] - z) > TILT_REACH then -- the middle of the grid: the ground under the panel's origin
        return st
    end
    local nx, ny = median(nxs), median(nys)
    local flat = nx * nx + ny * ny
    if flat < 0.0025 or flat > TILT_MAX * TILT_MAX then
        return st
    end
    -- the plane with that normal through the middle of the grid at the mean height: gz = mean + sx * dx + sy * dy
    local nz = math.sqrt(1 - flat)
    for n, p in ipairs(points) do
        local gz = mean - (nx * (p[1] - x) + ny * (p[2] - y)) / nz
        if math.abs(hits[n][1] - gz) > TILT_FIT then
            return st
        end
    end
    st.gnx = math.floor(nx * 10000 + 0.5) / 10000
    st.gny = math.floor(ny * 10000 + 0.5) / 10000
    return st
end

local function charId(player)
    return exports.character:getCharacterId(player)
end

-- the id of the plot pole whose circle holds the point, nil outside every plot
local function plotAt(x, y)
    for id, col in pairs(plotPoleColshapes) do
        if isElement(col) then
            local cx, cy = getElementPosition(col)
            if defences.isInsidePlotPole(x, y, cx, cy, 20.0) then
                return id
            end
        end
    end
    return nil
end

-- a defence's log line: its item id, type, position (x y z int dim zone) and plot next to the given fields
local function defenceLine(row, fields)
    fields.defence_id, fields.uname = row.id, row.type_uname or row.uname
    fields.x, fields.y, fields.z = row.x, row.y, row.z
    fields.int, fields.dim = row.interior or 0, row.dimension or 0
    local ok, zone = pcall(function()
        return exports.maps:getZoneAt(row.x, row.y)
    end)
    fields.zone = ok and zone or nil
    fields.plot_id = row.x and plotAt(row.x, row.y) or nil
    return fields
end

local function heldUname(player)
    local held = exports.items:getHeld(player)
    return held and held.uname
end

-- upstream defences.pwn plays COP_AMBIENT/COPBROWSE_LOOP while a defence is built, modified or removed, and clears
-- it when the hold stops
local function cancelBreak(player)
    if activeBreaks[player] and isTimer(activeBreaks[player]) then
        killTimer(activeBreaks[player])
        if isElement(player) then
            setPedAnimation(player)
            triggerClientEvent(player, "itemHoldTargetsCleared", player)
        end
    end
    activeBreaks[player] = nil
end

addEventHandler("onPlayerQuit", root, function()
    cancelBreak(source)
    pendingSetup[source] = nil
    pendingOpen[source] = nil
    passCooldown[source] = nil
    passFails[source] = nil
    lastPassEntry[source] = nil
    keypadTries[source] = nil
end)

addEventHandler("characterDied", root, function()
    cancelBreak(source)
    pendingSetup[source] = nil
    pendingOpen[source] = nil
    passCooldown[source] = nil
    passFails[source] = nil
    lastPassEntry[source] = nil
end)

net.handler("holdActionCancelRequested", function(player)
    cancelBreak(player)
end)

local function toast(player, code)
    triggerClientEvent(player, "toastShown", player, code)
end

local function decodeData(data)
    if not data or data == "" or data == false then
        return {}
    end
    if type(data) == "table" then
        return data
    end
    if type(data) == "string" then
        local t = fromJSON(data)
        return type(t) == "table" and t or {}
    end
    return {}
end

local function encodeData(t)
    return toJSON(t, true)
end

-- nudging a built defence or a constructed item (server/tweak.lua, #133)
local tweak = loadModule("server/tweak.lua")({
    db = db,
    net = net,
    util = util,
    log = log,
    defences = defences,
    tweak = loadModule("shared/logic/tweak.lua"),
    decodeData = decodeData,
    toast = toast,
    DEFENCE_ROW = DEFENCE_ROW,
    touchesDefence = touchesDefence,
})

local function isPasscodeUnset(passcode)
    if not passcode or passcode == "" then
        return true
    end
    local n = tonumber(passcode)
    return n == nil or n == 0
end

local function isPlayerNearDefence(player, row, maxDist)
    if not isElement(player) or not row then
        return false
    end
    local px, py, pz = getElementPosition(player)
    if getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) > (maxDist or 3.0) then
        return false
    end
    if getElementInterior(player) ~= (row.interior or 0) then
        return false
    end
    if getElementDimension(player) ~= (row.dimension or 0) then
        return false
    end
    return true
end

-- How far a player's chest (px, py, pz + 0.5) is from a built defence: to the nearest point of its model's bounds
-- (a Rusty Corrugated Metal sheet is 3.8 m wide, its middle may be 3 m from a player standing against its end),
-- never more than the distance from the player to its origin. The object's rotation is ZXY, as in
-- defence_collision.lua; a lying defence's ground tilt is left out.
local function defenceDistance(row, t, st, px, py, pz)
    local centre = getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z)
    local shape = t and collisionModels[t.model]
    if not shape or not st then
        return centre
    end
    local ax, ay, az = math.rad(st.rx or 0), math.rad(st.ry or 0), math.rad(row.rz or 0)
    local sx, cx, sy, cy, sz, cz = math.sin(ax), math.cos(ax), math.sin(ay), math.cos(ay), math.sin(az), math.cos(az)
    local dx, dy, dz = px - row.x, py - row.y, pz + 0.5 - row.z
    local x1, y1 = dx * cz + dy * sz, -dx * sz + dy * cz
    local y2, z2 = y1 * cx + dz * sx, -y1 * sx + dz * cx
    local mx, my, mz = x1 * cy - z2 * sy, y2, x1 * sy + z2 * cy
    local b = shape.bounds
    local ex = math.max(b[1] - mx, mx - b[4], 0)
    local ey = math.max(b[2] - my, my - b[5], 0)
    local ez = math.max(b[3] - mz, mz - b[6], 0)
    return math.min(centre, math.sqrt(ex * ex + ey * ey + ez * ez))
end

-- A point of the defence's model (its own axes, as the COL bounds are written) in the world: defenceDistance's turn
-- undone (ry, then rx, then rz).
local function panelToWorld(row, st, lx, ly, lz)
    local ax, ay, az = math.rad(st.rx or 0), math.rad(st.ry or 0), math.rad(row.rz or 0)
    local sx, cx, sy, cy, sz, cz = math.sin(ax), math.cos(ax), math.sin(ay), math.cos(ay), math.sin(az), math.cos(az)
    local x1, z2 = lx * cy + lz * sy, -lx * sy + lz * cy
    local y1, dz = ly * cx - z2 * sx, ly * sx + z2 * cx
    return row.x + x1 * cz - y1 * sz, row.y + x1 * sz + y1 * cz, row.z + dz
end

-- A crowbar, motor or keypad works on a panel from straight behind it (not upstream; the 2026-12-08 raid on a motel
-- corridor took doors down from the roof a storey above them and from 1.4 m past a door's edge). isBehind only says
-- which side of the panel's line the player is on; this also wants the player's chest within the panel's span:
-- a standing panel's width (along its face, BACK_REACH either side) and height (BACK_BELOW under, BACK_ABOVE over),
-- a lying panel's area (BACK_REACH round it) and no higher than FLAT_ABOVE over it. The span is the model's COL
-- bounds turned into the world.
local BACK_REACH, BACK_BELOW, BACK_ABOVE, FLAT_ABOVE = 1.0, 1.0, 0.5, 2.0
local function inBackReach(row, t, st, px, py, pz)
    local shape = t and t.defence and st and collisionModels[t.model]
    if not shape then
        return true
    end
    local b = shape.bounds
    local cz = pz + 0.5
    local poseRotZ = (st.pose and t.defence[st.pose] and t.defence[st.pose][3]) or 0
    local f = math.rad((row.rz or 0) - poseRotZ)
    local ux, uy = math.cos(f), math.sin(f) -- along the face (isBehind's facing turned 90 degrees)
    local minA, maxA, minX, maxX, minY, maxY, minZ, maxZ =
        math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
    for _, lx in ipairs({ b[1], b[4] }) do
        for _, ly in ipairs({ b[2], b[5] }) do
            for _, lz in ipairs({ b[3], b[6] }) do
                local x, y, z = panelToWorld(row, st, lx, ly, lz)
                local a = (x - row.x) * ux + (y - row.y) * uy
                minA, maxA = math.min(minA, a), math.max(maxA, a)
                minX, maxX, minY, maxY = math.min(minX, x), math.max(maxX, x), math.min(minY, y), math.max(maxY, y)
                minZ, maxZ = math.min(minZ, z), math.max(maxZ, z)
            end
        end
    end
    if st.pose == "horizontal" then
        return px >= minX - BACK_REACH
            and px <= maxX + BACK_REACH
            and py >= minY - BACK_REACH
            and py <= maxY + BACK_REACH
            and cz <= maxZ + FLAT_ABOVE
    end
    local a = (px - row.x) * ux + (py - row.y) * uy
    return a >= minA - BACK_REACH and a <= maxA + BACK_REACH and cz >= minZ - BACK_BELOW and cz <= maxZ + BACK_ABOVE
end

-- distance(player): how far the player is from the defence when the hold ends (the Crowbar's defenceDistance);
-- without it the distance to the row's origin
local function holdDefenceAction(player, row, tool, label, ms, finish, distance)
    cancelBreak(player)
    triggerClientEvent(player, "vehicleHoldStarted", player, label, ms)
    triggerClientEvent(player, "itemHoldTargetsShown", player, { row.id }, ms) -- the defence stays outlined
    setPedAnimation(player, "COP_AMBIENT", "COPBROWSE_LOOP", -1, true, false, false, false)
    activeBreaks[player] = setTimer(function(pl, itemId, x, y, z)
        activeBreaks[pl] = nil
        if not isElement(pl) then
            return
        end
        setPedAnimation(pl)
        if heldUname(pl) ~= tool then
            return
        end
        local px, py, pz = getElementPosition(pl)
        local far = distance and distance(pl) or getDistanceBetweenPoints3D(px, py, pz, x, y, z)
        if far > 3.5 then
            return
        end
        db.one(DEFENCE_ROW, { itemId }, function(cur, c)
            if cur and isElement(c.player) then
                finish(c.player, cur)
            end
        end, { player = pl })
    end, ms, 1, player, row.id, row.x, row.y, row.z)
end

local function moveDefence(itemId, player)
    itemId = tonumber(itemId)
    if not itemId then
        return
    end
    if isTimer(movingDefences[itemId]) then
        return
    end
    movingDefences[itemId] = setTimer(function(id, pl)
        movingDefences[id] = nil
        db.one(DEFENCE_ROW, { id }, function(row, c)
            if not row then
                return
            end
            local d = decodeData(row.data)
            local st = defences.state(d)
            local t = exports.data:itemType(row.type_uname)
            if not st or not (t and t.defence) then
                return
            end

            -- Upstream MoveDefence: after 1500 ms, if any player is within 4.0 of the item retry 1500 ms later
            local itemInt = row.interior or 0
            local itemDim = row.dimension or 0
            for _, p in ipairs(getElementsByType("player")) do
                if getElementInterior(p) == itemInt and getElementDimension(p) == itemDim then
                    local px, py, pz = getElementPosition(p)
                    if getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) < 4.0 then
                        moveDefence(id, c.player)
                        return
                    end
                end
            end

            -- otherwise toggle pose vertical<->horizontal
            local newX, newY, newZ, newRz, newSt = defences.toggle(t.defence, st, row.x, row.y, row.z, row.rz)
            d.defence = setGroundTilt(newSt, newX, newY, newZ, itemInt, itemDim)
            db.exec(
                "UPDATE items SET x = ?, y = ?, z = ?, rz = ?, data = ? WHERE id = ? AND x IS NOT NULL",
                { newX, newY, newZ, newRz, encodeData(d), row.id },
                function()
                    exports.items:resendWorldItem(row.id)
                    local moved = { id = row.id, type_uname = row.type_uname, x = newX, y = newY, z = newZ }
                    moved.interior, moved.dimension = itemInt, itemDim
                    log.event("building.moved", defenceLine(moved, { player = c.player, pose = newSt.pose }))
                end
            )
        end, { player = pl })
    end, 1500, 1, itemId, player)
end

-- upstream largeframe.pwn: the covering goes on or comes off; it is part of the built state, so it stays across a
-- restart (upstream's OnDefenceLoad) and goes with the defence when a Crowbar takes it down
-- Only its builder, from below the roof (defences.coveringAccess); the row is read again so the owner is current, and
-- a frame with no owner yet (built before owners were stored) becomes the user's.
local function toggleCovering(itemId, player, cid)
    db.one(DEFENCE_ROW, { itemId }, function(row, c)
        local d = row and decodeData(row.data)
        local st = d and defences.state(d)
        if not st or not isElement(c.player) then
            return
        end
        local _, _, pz = getElementPosition(c.player)
        local ok, code = defences.coveringAccess(st, c.cid, pz, row.z)
        if not ok then
            log.event("building.coverDenied", defenceLine(row, { player = c.player, code = code }))
            return toast(c.player, code)
        end
        d.defence = defences.toggleCovering(st)
        local claimed = d.defence.owner == nil
        d.defence.owner = d.defence.owner or c.cid
        db.exec("UPDATE items SET data = ? WHERE id = ?", { encodeData(d), row.id }, function()
            exports.items:resendWorldItem(row.id)
            local fields = { player = c.player, covered = d.defence.covered == true, claimed = claimed or nil }
            log.event("building.covered", defenceLine(row, fields))
        end)
    end, { player = player, cid = cid })
end

local function staffOnDuty(player)
    local res = getResourceFromName("staff")
    return res and getResourceState(res) == "running" and exports.staff:isOnDuty(player) == true
end

-- Nothing is done to a defence through a wall (user decision 2026-11-30): no takedown, no Motor or Keypad fitted, no
-- keypad used. A Crowbar reaches a panel sunk a little behind a surface (items' client check), which also let it
-- work through a whole wall from the room behind the panel's back. A wall here is a surface seen from both ends
-- of the line from the player's chest to the panel, WALL_THICK or more apart (a house wall's two faces are 15 cm
-- apart); a panel sunk into one face, or behind a window's single collision plane, is not behind a wall. Main
-- world only, and never when the server's world is not loaded. The lines end at the middle of the panel's shape
-- and 30 cm above and below it: the old ends, 15 and 60 cm over the origin, assumed a bottom origin, and on a
-- centred panel built up against a lintel the upper end lay inside the lintel, where both rays meet the same face
-- and the wall vanished (2026-12-08 raid).
local WALL_THICK = 0.08
local function wallTargets(row)
    local t = exports.data:itemType(row.type_uname or row.uname)
    local st = defences.state(decodeData(row.data))
    local shape = t and st and collisionModels[t.model]
    local x, y, z = row.x, row.y, row.z
    if shape then
        local b = shape.bounds
        x, y, z = panelToWorld(row, st, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[3] + b[6]) / 2)
    end
    return { { x, y, z }, { x, y, z + 0.3 }, { x, y, z - 0.3 } }
end

local function behindWall(player, row)
    if (row.interior or 0) ~= 0 or (row.dimension or 0) ~= 0 or not geom.ready() then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local sz = pz + 0.5
    for _, target in ipairs(wallTargets(row)) do
        local tx, ty, tz = target[1], target[2], target[3]
        local ax, ay, az = geom.ray(px, py, sz, tx, ty, tz)
        if not ax then
            return false
        end
        local bx, by, bz = geom.ray(tx, ty, tz, px, py, sz)
        if not bx or getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz) < WALL_THICK then
            return false
        end
    end
    return true
end

-- mode "door" (the engine-bay key, E) moves a defence with a motor, behind its keypad's code; "use" (the interact key,
-- F) fits a Motor or a Keypad from behind and puts a Large Frame's covering on or takes it off
local function handleDefenceInteract(player, row, mode)
    local door = mode == "door"
    local cid = charId(player)
    if not cid then
        return
    end
    local d = decodeData(row.data)
    local st = defences.state(d)
    if not st then
        return
    end
    local t = exports.data:itemType(row.type_uname or row.uname)
    if not (t and t.defence) then
        return
    end

    if behindWall(player, row) then
        return toast(player, "ITEM_WALL_BLOCKED")
    end

    local held = exports.items:getHeld(player)
    local tool = held and held.uname

    -- a Motor or a Keypad reaches the defence's panel anywhere along it (items looks the row up by the id the client
    -- sent, up to 6 m from its origin): measured to the panel, as the Crowbar's takedown is
    local px, py, pz = getElementPosition(player)
    local function distance(pl)
        local x, y, z = getElementPosition(pl)
        return defenceDistance(row, t, st, x, y, z)
    end
    if defenceDistance(row, t, st, px, py, pz) > 3.0 then
        return
    end
    local isBehind = defences.isBehind(t.defence, row.rz, row.x, row.y, px, py, st.pose)
        and inBackReach(row, t, st, px, py, pz)

    -- 1. Installing a Motor: works only from the back side
    if not door and tool == "Motor" and isBehind then
        if not t.defence.movable then
            return toast(player, "items.defence.motorNotAllowed")
        end
        local ms = exports.character:skillTimeModifier(player, 6000, "Construction")
        local label = lang.formatFor(player, "building.progress.modifying", lang.itemName(t.uname, player))
        holdDefenceAction(player, row, "Motor", label, ms, function(pl, cur)
            local curData = decodeData(cur.data)
            local curSt = defences.state(curData)
            if not curSt then
                return
            end
            local curHeld = exports.items:getHeld(pl)
            if not curHeld or curHeld.uname ~= "Motor" then
                return
            end
            curSt.motor = true
            curData.defence = curSt
            exports.items:destroyItem(curHeld.id, pl)
            db.exec("UPDATE items SET data = ? WHERE id = ?", { encodeData(curData), cur.id }, function()
                exports.items:resendWorldItem(cur.id)
                if isElement(pl) then
                    exports.character:gainSkill(pl, "Construction")
                    toast(pl, "items.defence.motorInstalled")
                end
            end)
        end, distance)
        return
    end

    -- 2. Installing a Keypad or AdvancedKeypad: works only from the back side
    if not door and (tool == "Keypad" or tool == "AdvancedKeypad") and isBehind then
        if not st.motor then
            return toast(player, "items.defence.motorFirst")
        end
        local keypadType = (tool == "AdvancedKeypad") and 2 or 1
        local toastCode = (tool == "AdvancedKeypad") and "items.defence.advancedKeypadInstalled"
            or "items.defence.keypadInstalled"
        local ms = exports.character:skillTimeModifier(player, 6000, "Construction")
        local label = lang.formatFor(player, "building.progress.modifying", lang.itemName(t.uname, player))
        holdDefenceAction(player, row, tool, label, ms, function(pl, cur)
            local curData = decodeData(cur.data)
            local curSt = defences.state(curData)
            if not curSt then
                return
            end
            local curHeld = exports.items:getHeld(pl)
            if not curHeld or curHeld.uname ~= tool then
                return
            end
            curSt.keypad = keypadType
            curData.defence = curSt
            exports.items:destroyItem(curHeld.id, pl)
            db.exec("UPDATE items SET data = ? WHERE id = ?", { encodeData(curData), cur.id }, function()
                exports.items:resendWorldItem(cur.id)
                if isElement(pl) then
                    exports.character:gainSkill(pl, "Construction")
                    toast(pl, toastCode)
                    pendingSetup[pl] = cur.id
                    triggerClientEvent(pl, "keypadOpened", pl, cur.id, true)
                end
            end)
        end, distance)
        return
    end

    -- 3. Interacting (empty hand / any other item, or Motor/Keypad from front): F works the covering, E the door
    if not door then
        if defences.isCoverable(row.type_uname or row.uname) then
            toggleCovering(row.id, player, cid)
        end
        return
    end
    if not st.motor then
        -- Without a motor, interacting does nothing beyond upstream (no swing)
        return
    end

    if st.keypad and staffOnDuty(player) then
        -- staff on duty open a keypad's defence without its code (and never set one on a keypad that has none);
        -- every such opening is a staff_actions row
        log.event("building.keypadBypassed", defenceLine(row, { player = player }))
        pcall(function()
            exports.staff:logAction(
                getPlayerName(player),
                "defence_open",
                tostring(row.type_uname or row.uname),
                string.format("id=%s pos=%.1f,%.1f,%.1f", tostring(row.id), row.x or 0, row.y or 0, row.z or 0)
            )
        end)
        toast(player, "items.defence.moving")
        moveDefence(row.id, player)
    elseif st.keypad then
        if isPasscodeUnset(st.passcode) then
            -- keypad installed and no passcode set (nil, "", "0000", or 0) -> setup UI
            pendingSetup[player] = row.id
            triggerClientEvent(player, "keypadOpened", player, row.id, true)
        else
            -- keypad + passcode -> enter-passcode UI
            pendingOpen[player] = row.id
            triggerClientEvent(player, "keypadOpened", player, row.id, false)
        end
    else
        -- No keypad -> toast items.defence.moving and move
        toast(player, "items.defence.moving")
        moveDefence(row.id, player)
    end
end

-- Makes a lying item a built defence (upstream ConvertItemToDefenceItem): the pose's rotation and height, no despawn
-- timer, no longer a loot spawn's item; done(x, y, z, rz, data) once the row is written
local function activateDefence(row, t, pose, done, player)
    local x, y, z, rz, st = defences.build(t.defence, pose, row.x, row.y, row.z, row.rz)
    st = setGroundTilt(st, x, y, z, row.interior, row.dimension)
    if tweak.blocked(player, row, touchesDefence(row, t.model, st, x, y, z, rz), "items.tweak.blockingBuild") then
        return
    end
    local d = decodeData(row.data)
    -- the builder's character: only they work a Large Frame's covering (defences.coveringAccess)
    st.owner = player and isElement(player) and charId(player) or nil
    -- where it was built: every later Adjust measures its 3 m from here, not from where the last one left it (the
    -- 2026-12-08 raid walked a panel 8 m over thin air in four adjusts)
    st.ox, st.oy = x, y
    d.defence = st
    local sql = "UPDATE items SET x = ?, y = ?, z = ?, rz = ?, data = ?, despawn_at = NULL, loot_spawn_id = NULL "
        .. "WHERE id = ? AND x IS NOT NULL"
    db.exec(sql, { x, y, z, rz, encodeData(d), row.id }, function()
        exports.items:resendWorldItem(row.id)
        local placed = { id = row.id, type_uname = row.type_uname, x = x, y = y, z = z }
        placed.interior, placed.dimension = row.interior, row.dimension
        log.event("building.placed", defenceLine(placed, { player = player, pose = st.pose }))
        done(x, y, z, rz, d)
    end)
end

-- Building and taking down defences (upstream StartBuildingDefence and the crowbar in _InteractDefenceWithItem).
-- A build comes from the interaction chooser's "Build standing up" / "Build lying flat" entries with a Hammer in hand
-- (defenceBuildRequested), a takedown from items' interact key with a Crowbar. Both re-check the tool, the distance
-- and the row when the hold ends, so walking off or swapping tools cancels.
function buildDefence(player, itemId, pose)
    local tool = heldUname(player)
    itemId = tonumber(itemId)
    if not charId(player) or tool ~= defences.BUILD_TOOL or not defences.POSES[pose] or not itemId then
        return
    end
    db.one(DEFENCE_ROW, { itemId }, function(row, c)
        if not row or not isElement(c.player) then
            return
        end
        local t = exports.data:itemType(row.type_uname)
        if not (t and t.defence) or defences.state(decodeData(row.data)) then
            return
        end
        local px, py, pz = getElementPosition(c.player)
        if getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z) > 3.0 then
            return
        end
        local ms = exports.character:skillTimeModifier(c.player, defences.BUILD_MS, "Construction")
        local label = lang.formatFor(c.player, "building.progress.building", lang.itemName(t.uname, c.player))
        holdDefenceAction(c.player, row, c.tool, label, ms, function(pl, cur)
            if defences.state(decodeData(cur.data)) then
                return
            end
            activateDefence(cur, t, c.pose, function(x, y, z, rz, d)
                if isElement(pl) then
                    exports.character:gainSkill(pl, "Construction")
                    toast(pl, "DEFENCE_BUILT")
                    -- upstream: the builder then nudges it into place, the arrow showing its front
                    cur.x, cur.y, cur.z, cur.rz, cur.data = x, y, z, rz, d
                    tweak.start(pl, cur, true)
                end
            end, pl)
        end)
    end, { player = player, tool = tool, pose = pose })
end

-- crafting's ground construction (upstream SetCraftSetConstructible tweak = true): the finished item is tweaked
-- where it was built; a built defence also gets the arrow. With a pose (a set marked .defence = true) the item is
-- made a defence in that pose first.
function tweakItem(player, itemId, pose)
    itemId = tonumber(itemId)
    if not charId(player) or not itemId then
        return false
    end
    db.one(DEFENCE_ROW, { itemId }, function(row, c)
        if not row or not isElement(c.player) then
            return
        end
        local t = exports.data:itemType(row.type_uname)
        local built = t and t.defence and defences.state(decodeData(row.data)) ~= nil
        if c.pose and t and t.defence and not built then
            return activateDefence(row, t, c.pose, function(x, y, z, rz, d)
                if isElement(c.player) then
                    row.x, row.y, row.z, row.rz, row.data = x, y, z, rz, d
                    tweak.start(c.player, row, true)
                end
            end, c.player)
        end
        tweak.start(c.player, row, built == true)
    end, { player = player, pose = pose })
    return true
end

-- The nudge pad again on a defence that already stands (not upstream, where a defence built off the mark was taken
-- down and built again): the interaction chooser's "Adjust" entry with a Hammer in hand. Only the character that
-- built it (state.owner) or staff on duty: anyone else could walk somebody's wall aside, so a defence from before
-- owners were stored is nobody's to adjust. The pad starts from where the defence stands now.
local function adjustDefence(player, itemId)
    itemId = tonumber(itemId)
    local cid = charId(player)
    if not cid or heldUname(player) ~= defences.BUILD_TOOL or not itemId or tweak.isTweaking(player) then
        return
    end
    db.one(DEFENCE_ROW, { itemId }, function(row, c)
        if not row or not isElement(c.player) then
            return
        end
        local t = exports.data:itemType(row.type_uname)
        local st = t and t.defence and defences.state(decodeData(row.data))
        if not st or not isPlayerNearDefence(c.player, row, 10.0) then
            return
        end
        local px, py, pz = getElementPosition(c.player)
        local code
        if defenceDistance(row, t, st, px, py, pz) > 3.0 then
            return
        elseif behindWall(c.player, row) then
            code = "ITEM_WALL_BLOCKED"
        elseif movingDefences[row.id] then
            code = "items.defence.moving"
        elseif tonumber(st.owner) ~= c.cid and not staffOnDuty(c.player) then
            code = "DEFENCE_ADJUST_OWNER"
        end
        log.event("building.adjusted", defenceLine(row, { player = c.player, ok = code == nil, code = code }))
        if code then
            return toast(c.player, code)
        end
        tweak.start(c.player, row, true)
    end, { player = player, cid = cid })
end

function finishTweak(player)
    return tweak.commit(player)
end

-- A completed crowbar action asks the existing client drop search for a clear spot; in the main world the server
-- also checks it against walls in its own world (lib geom.lua). Never fall back to the old wall position if the
-- search fails or the client disappears.
local removalSpots = {}
local function clearRemovalSpot(player)
    local pending = removalSpots[player]
    if pending and isTimer(pending.timer) then
        killTimer(pending.timer)
    end
    removalSpots[player] = nil
    return pending
end
addEventHandler("onPlayerQuit", root, function()
    clearRemovalSpot(source)
end)
net.handler("defenceRemovalSpotChosen", function(player, id, x, y, z, nx, ny)
    local pending = clearRemovalSpot(player)
    if not pending or id ~= pending.id then
        return
    end
    local px, py, pz = getElementPosition(player)
    if
        type(x) ~= "number"
        or type(y) ~= "number"
        or x ~= x
        or y ~= y
        or type(z) ~= "number"
        or not (z >= pz - 4 and z <= pz + 2)
        or type(nx) ~= "number"
        or type(ny) ~= "number"
        or nx ~= nx
        or ny ~= ny
        or nx * nx + ny * ny > 1.001
        or (x - px) ^ 2 + (y - py) ^ 2 < 0.4
        or (x - px) ^ 2 + (y - py) ^ 2 > 6.6
    then
        return toast(player, "DEFENCE_NO_DROP_SPACE")
    end
    local row = pending.row
    if
        not charId(player)
        or heldUname(player) ~= "Crowbar"
        or getElementInterior(player) ~= (row.interior or 0)
        or getElementDimension(player) ~= (row.dimension or 0)
        or pending.distance(player) > 3
    then
        return
    end
    -- a wall between the player's chest and the spot at ground height, low and a little higher (items' drop check)
    local sz, gz = pz + 0.5, pz - 0.9
    if
        (row.interior or 0) == 0
        and (row.dimension or 0) == 0
        and geom.clear(px, py, sz, x, y, gz + 0.15) == false
        and geom.clear(px, py, sz, x, y, gz + 0.6) == false
    then
        return toast(player, "DEFENCE_NO_DROP_SPACE")
    end
    pending.finish(x, y, z, nx, ny)
end, { rate = 5 })

function removeDefence(player, itemId)
    itemId = tonumber(itemId)
    if not charId(player) or heldUname(player) ~= "Crowbar" or not itemId then
        return
    end
    db.one(DEFENCE_ROW, { itemId }, function(row, c)
        if not row or not isElement(c.player) then
            return
        end
        local t = exports.data:itemType(row.type_uname)
        local d = decodeData(row.data)
        local st = defences.state(d)
        if not (t and t.defence and st) then
            return
        end
        local function distance(pl)
            local x, y, z = getElementPosition(pl)
            return defenceDistance(row, t, st, x, y, z)
        end
        -- a defence lying flat is never taken down from underneath it
        local function refuseBelow(pl, cur, plz)
            if not defences.isBelowFlat(st, cur.z, plz) then
                return false
            end
            log.event("building.removed", defenceLine(cur, { player = pl, ok = false, code = "DEFENCE_BELOW" }), "warn")
            toast(pl, "DEFENCE_BELOW")
            return true
        end
        local function refuse(pl, cur, code)
            log.event("building.removed", defenceLine(cur, { player = pl, ok = false, code = code }), "warn")
            toast(pl, code)
            return true
        end
        -- from the back side, straight behind the panel, not through a wall (user decision 2026-11-30): checked
        -- when the hold starts and again when it ends, from where the player stands then
        local function refuseFromHere(pl, cur, curSt)
            local x, y, z = getElementPosition(pl)
            if not defences.isBehind(t.defence, cur.rz, cur.x, cur.y, x, y, curSt.pose) then
                return refuse(pl, cur, "DEFENCE_FRONT")
            end
            if not inBackReach(cur, t, curSt, x, y, z) then
                return refuse(pl, cur, "DEFENCE_REACH")
            end
            if refuseBelow(pl, cur, z) then
                return true
            end
            if behindWall(pl, cur) then
                return refuse(pl, cur, "ITEM_WALL_BLOCKED")
            end
            return false
        end
        if distance(c.player) > 3.0 then
            return
        end
        if refuseFromHere(c.player, row, st) then
            return
        end
        local ms = exports.character:skillTimeModifier(c.player, defences.REMOVE_MS, "Construction")
        local label = lang.formatFor(c.player, "building.progress.removing", lang.itemName(t.uname, c.player))
        holdDefenceAction(c.player, row, "Crowbar", label, ms, function(pl, cur)
            local curData = decodeData(cur.data)
            local curSt = defences.state(curData)
            if not curSt or refuseFromHere(pl, cur, curSt) then
                return
            end
            if movingDefences[cur.id] and isTimer(movingDefences[cur.id]) then
                killTimer(movingDefences[cur.id])
                movingDefences[cur.id] = nil
            end
            clearRemovalSpot(pl)
            local pending = { id = cur.id, row = cur, distance = distance }
            removalSpots[pl] = pending
            pending.timer = setTimer(function()
                if removalSpots[pl] == pending then
                    clearRemovalSpot(pl)
                    if isElement(pl) then
                        toast(pl, "DEFENCE_NO_DROP_SPACE")
                    end
                end
            end, 3000, 1)
            local _, _, _, rz = defences.unbuild(t.defence, curSt, cur.x, cur.y, cur.z, cur.rz)
            pending.finish = function(x, y, z, nx, ny)
                curData.defence = nil
                curData.keypad = nil
                curData.passcode = nil
                -- Compare the original row so a concurrent move/removal cannot overwrite a newer state. x, y, z are
                -- 32-bit FLOAT columns: an exact = never matches the value read back, so they compare within 1 cm.
                db.exec(
                    "UPDATE items SET x = ?, y = ?, z = ?, rz = ?, ground_nx = ?, ground_ny = ?, data = ? WHERE id = ? "
                        .. "AND ABS(x - ?) < 0.01 AND ABS(y - ?) < 0.01 AND ABS(z - ?) < 0.01 AND data = ? "
                        .. "AND holder_char_id IS NULL AND container_id IS NULL",
                    { x, y, z, rz, nx, ny, encodeData(curData), cur.id, cur.x, cur.y, cur.z, cur.data },
                    function(ok, _, affected)
                        if not ok or affected ~= 1 then
                            if isElement(pl) then
                                toast(pl, "DEFENCE_CHANGED")
                            end
                            log.event(
                                "building.removed",
                                defenceLine(
                                    cur,
                                    { player = pl, ok = false, code = ok and "DEFENCE_CHANGED" or "DB_ERROR" }
                                ),
                                "warn"
                            )
                            return
                        end
                        exports.items:resendWorldItem(cur.id)
                        if isElement(pl) then
                            toast(pl, "DEFENCE_REMOVED")
                        end
                        log.event(
                            "building.removed",
                            defenceLine(cur, { player = pl, rz = cur.rz, drop_x = x, drop_y = y, drop_z = z })
                        )
                    end
                )
            end
            triggerClientEvent(
                pl,
                "itemDropSpotRequested",
                pl,
                cur.id,
                false,
                { uname = cur.type_uname, rest = exports.loot:restData(cur.type_uname), rz = rz }
            )
        end, distance)
    end, { player = player })
end

-- the interaction chooser's build entries (items' interactionActions with a Hammer in hand): pose is "vertical"
-- (standing up) or "horizontal" (lying flat)
net.handler("defenceBuildRequested", function(player, itemId, pose)
    buildDefence(player, itemId, pose)
end, { rate = 3 })

net.handler("defenceAdjustRequested", function(player, itemId)
    adjustDefence(player, itemId)
end, { rate = 3 })

net.handler("buildingInteractRequested", function(player, itemId)
    local cid = charId(player)
    itemId = tonumber(itemId)
    if not cid or not itemId then
        return
    end
    db.one(DEFENCE_ROW, { itemId }, function(row, c)
        if not isElement(c.player) or not row then
            return
        end
        local px, py, pz = getElementPosition(c.player)
        local d = getDistanceBetweenPoints3D(px, py, pz, row.x, row.y, row.z)
        if d > 3.0 then
            return
        end
        handleDefenceInteract(c.player, row)
    end, { player = player })
end, { rate = 3 })

net.handler("keypadSubmitted", function(player, defenceId, enteredCode)
    local cid = charId(player)
    defenceId = tonumber(defenceId)
    if not cid or not defenceId then
        return
    end

    if pendingOpen[player] ~= defenceId then
        return
    end

    -- Throttle check: upstream def_LastPassEntry / def_Cooldown
    local now = getTickCount()
    local cooldown = passCooldown[player] or 2000
    local lastEntry = lastPassEntry[player] or 0
    if now - lastEntry < cooldown then
        return
    end

    db.one(DEFENCE_ROW, { defenceId }, function(row, c)
        if not isElement(c.player) or not row then
            return
        end
        -- Distance, interior, dimension check: must be near the defence
        if not isPlayerNearDefence(c.player, row, 3.0) then
            return
        end

        local d = decodeData(row.data)
        local st = defences.state(d)
        if not st or not st.motor or not st.keypad then
            return
        end

        if defences.verifyPasscode(st.passcode, c.enteredCode) then
            -- Reset cooldown and fails on correct code
            passCooldown[c.player] = nil
            passFails[c.player] = nil
            lastPassEntry[c.player] = nil
            pendingOpen[c.player] = nil
            local tries = keypadTries[c.player]
            local attempts = (tries and tries[1] == row.id and tries[2] or 0) + 1
            keypadTries[c.player] = nil
            log.event("building.keypadOpened", defenceLine(row, { player = c.player, attempts = attempts }))

            triggerClientEvent(c.player, "keypadClosed", c.player)
            toast(c.player, "items.defence.moving")
            moveDefence(row.id, c.player)
        else
            -- Upstream wrong-code throttle: after 5 fails, cooldown grows by 4000 ms
            local fails = (passFails[c.player] or 0) + 1
            if fails >= 5 then
                passCooldown[c.player] = cooldown + 4000
                passFails[c.player] = 0
            else
                passFails[c.player] = fails
                passCooldown[c.player] = 2000
            end
            lastPassEntry[c.player] = getTickCount()

            toast(c.player, "WRONG_PASSCODE")
            -- the code entered is never logged, only how many wrong ones this player has tried on the defence
            local tries = keypadTries[c.player]
            if not tries or tries[1] ~= row.id then
                tries = { row.id, 0 }
                keypadTries[c.player] = tries
            end
            tries[2] = tries[2] + 1
            log.event("building.keypadFailed", defenceLine(row, { player = c.player, attempts = tries[2] }))
        end
    end, { player = player, enteredCode = enteredCode })
end, { rate = 3 })

net.handler("keypadInstallRequested", function(player, defenceId, newPasscode)
    local cid = charId(player)
    defenceId = tonumber(defenceId)
    if not cid or not defenceId or not newPasscode then
        return
    end
    -- Must have a pending setup for this defence id
    if pendingSetup[player] ~= defenceId then
        return
    end
    pendingSetup[player] = nil

    db.one(DEFENCE_ROW, { defenceId }, function(row, c)
        if not isElement(c.player) or not row then
            return
        end
        -- Distance, interior, dimension check: must be near the defence
        if not isPlayerNearDefence(c.player, row, 3.0) then
            return
        end
        local d = decodeData(row.data)
        local st = defences.state(d)
        -- Defence must be built with a keypad
        if not st or not st.keypad then
            return
        end
        -- Passcode must be unset or "0000" / 0
        if not isPasscodeUnset(st.passcode) then
            return
        end

        local codeNum = tonumber(c.newPasscode) or 0
        st.passcode = string.format("%04d", codeNum)
        d.defence = st
        db.exec("UPDATE items SET data = ? WHERE id = ?", { encodeData(d), row.id }, function()
            exports.items:resendWorldItem(row.id)
            log.event("building.keypadInstalled", defenceLine(row, { player = c.player }))
            if isElement(c.player) then
                toast(c.player, "KEYPAD_INSTALLED")
                if codeNum == 0 then
                    toast(c.player, "items.defence.codeZeroHint")
                end
            end
        end)
    end, { player = player, newPasscode = newPasscode })
end, { rate = 3 })

-- Plot Pole Colshapes
local function refreshPlotPoles()
    db.query(
        "SELECT id, x, y, z, interior, dimension FROM items "
            .. "WHERE type_uname = 'PlotPole' AND container_id IS NULL AND holder_char_id IS NULL",
        {},
        function(rows)
            if not rows then
                return
            end
            local activeIds = {}
            for _, r in ipairs(rows) do
                activeIds[r.id] = true
                if not plotPoleColshapes[r.id] then
                    local col = createColSphere(r.x, r.y, r.z, 20.0)
                    if col then
                        setElementInterior(col, r.interior or 0)
                        setElementDimension(col, r.dimension or 0)
                        setElementData(col, "plotpole.id", r.id, false)
                        addEventHandler("onColShapeHit", col, function(elem, matchingDim)
                            if matchingDim and getElementType(elem) == "player" then
                                toast(elem, "items.plot.entering")
                            end
                        end)
                        addEventHandler("onColShapeLeave", col, function(elem, matchingDim)
                            if matchingDim and getElementType(elem) == "player" then
                                toast(elem, "PLOTPOLEEXT")
                            end
                        end)
                        plotPoleColshapes[r.id] = col
                    end
                end
            end
            for id, col in pairs(plotPoleColshapes) do
                if not activeIds[id] then
                    if isElement(col) then
                        destroyElement(col)
                    end
                    plotPoleColshapes[id] = nil
                end
            end
        end
    )
end

setTimer(refreshPlotPoles, 5000, 0)
addEventHandler("onResourceStart", resourceRoot, refreshPlotPoles)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, col in pairs(plotPoleColshapes) do
        if isElement(col) then
            destroyElement(col)
        end
    end
    plotPoleColshapes = {}
    for _, timer in pairs(movingDefences) do
        if isTimer(timer) then
            killTimer(timer)
        end
    end
    movingDefences = {}
end)

function isInsideAnyPlotPole(x, y)
    for _, col in pairs(plotPoleColshapes) do
        if isElement(col) then
            local cx, cy = getElementPosition(col)
            if defences.isInsidePlotPole(x, y, cx, cy, 20.0) then
                return true
            end
        end
    end
    return false
end

function interactDefence(player, row, mode)
    return handleDefenceInteract(player, row, mode)
end

util.log("building", "info", "building system initialized")
