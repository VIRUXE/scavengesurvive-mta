-- luacheck: read globals Matrix Vector3 testSphereAgainstWorld getElementCollisionsEnabled
-- luacheck: read globals isElementWaitingForGroundToLoad isElementLocal
-- The client sees streamed collision, including vehicles, built structures and loose item models.
return function(ctx)
    local world, geometry = ctx.world, ctx.geometry

    -- Prefer the measured mesh. Types without rest data, and items placed in a different pose,
    -- use the actual model bounds rotated into that pose at zero yaw.
    local function bounds(shape, object)
        if shape.rest and not shape.standing and not shape.face then
            return shape.rest
        end
        local t = exports.data:itemType(shape.uname)
        if not t or not isElement(object) or getElementModel(object) ~= ctx.models.forType(t) then
            return
        end
        local x0, y0, z0, x1, y1, z1 = ctx.models.bounds(object)
        if not x0 then
            return
        end
        local rx, ry, rz = t.rotx or 0, t.roty or 0, t.rotz or 0
        if shape.standing then
            rx, ry, rz = ctx.small.SHIELD_RX, 0, 0
        elseif shape.face then
            rx, ry = ctx.small.diceRotation(shape.face)
            rz = 0
        end
        -- An object drawn at (rx, ry, rz) turns by R = Rz * Rx * Ry (setElementRotation's default order).
        -- Matrix(Vector3(rx, ry, rz)) composes in another order: at a type's 90/90 rest (Crate Door) it stood
        -- the door's width up instead of its thickness and every drop floated 0.78 m off the ground.
        local a, b, c = math.rad(rx), math.rad(ry), math.rad(rz)
        local ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
        local minx, miny, minz = math.huge, math.huge, math.huge
        local maxx, maxy, maxz = -math.huge, -math.huge, -math.huge
        for _, x in ipairs({ x0, x1 }) do
            for _, y in ipairs({ y0, y1 }) do
                for _, z in ipairs({ z0, z1 }) do
                    local x1r, z1r = x * cb + z * sb, -x * sb + z * cb
                    local y2, vz = y * ca - z1r * sa, y * sa + z1r * ca
                    local vx, vy = x1r * cc - y2 * sc, x1r * sc + y2 * cc
                    minx, miny, minz = math.min(minx, vx), math.min(miny, vy), math.min(minz, vz)
                    maxx, maxy, maxz = math.max(maxx, vx), math.max(maxy, vy), math.max(maxz, vz)
                end
            end
        end
        return { -minz, (minx + maxx) / 2, (miny + maxy) / 2, 0, 0, maxx - minx, maxy - miny, maxz - minz }
    end

    local function probes()
        local px, py, pz = getElementPosition(localPlayer)
        local int, dim = getElementInterior(localPlayer), getElementDimension(localPlayer)
        local boxes = {}
        local function addBox(el, box)
            local x0, y0, z0, x1, y1, z1 = box(el)
            local m = getElementMatrix(el)
            if x0 and m then
                boxes[#boxes + 1] = { m = m, low = { x0, y0, z0 }, high = { x1, y1, z1 } }
            end
        end
        -- Loose items lying about are no obstacle: a drop may touch or cross them (Kaija, 2026-12-04). Built
        -- structures collide, so the sphere and line probes below still keep a drop out of them.
        for _, el in ipairs(getElementsByType("vehicle", root, true)) do
            local x, y, z = getElementPosition(el)
            -- Local vehicles (the ghosts of other players' cars) are only pictures.
            if
                not isElementLocal(el)
                and getElementInterior(el) == int
                and getElementDimension(el) == dim
                and getDistanceBetweenPoints3D(px, py, pz, x, y, z) < 40
            then
                addBox(el, getElementBoundingBox)
            end
        end
        local function visible(x, y, z)
            return isLineOfSightClear(
                px,
                py,
                pz + 0.5,
                x,
                y,
                z,
                true,
                true,
                true,
                true,
                true,
                false,
                false,
                localPlayer
            )
        end
        local function occupied(x, y, z, r)
            return testSphereAgainstWorld(x, y, z, r, localPlayer, true, true, true, true, true, false)
        end
        -- Project the whole drop box onto each obstacle's local axes. This also catches a thin
        -- non-colliding item between probes or entirely enclosed by the item being dropped.
        local function overlaps(x, y, z, axes, hx, hy, hz)
            for _, box in ipairs(boxes) do
                local m = box.m
                local dx, dy, dz = x - m[4][1], y - m[4][2], z - m[4][3]
                local separated = false
                for i = 1, 3 do
                    local axis = m[i]
                    local function projection(v)
                        return math.abs(v[1] * axis[1] + v[2] * axis[2] + v[3] * axis[3])
                    end
                    local centre = dx * axis[1] + dy * axis[2] + dz * axis[3]
                    local extent = hx * projection(axes[1]) + hy * projection(axes[2]) + hz * projection(axes[3])
                    if centre + extent <= box.low[i] + 0.001 or centre - extent >= box.high[i] - 0.001 then
                        separated = true
                        break
                    end
                end
                if not separated then
                    return true
                end
            end
            return false
        end
        return visible, occupied, overlaps
    end

    -- Other items are no obstacle either (Kaija, 2026-12-04): a sheet laid down may touch or cross a built wall,
    -- floor or ramp, so it can be built right next to it. Their collision is off while the item's volume is probed
    -- (no frame passes, nobody falls). The line from the player to the spot itself still stops at them: nothing is
    -- put down through somebody's wall.
    local function clearOfWorld(rest, x, y, z, rz, nx, ny, visible, occupied, overlaps)
        if not visible(x, y, z + 0.1) then
            return false
        end
        local px, py, pz = getElementPosition(localPlayer)
        local solid = {}
        for _, el in ipairs(world.itemObjectsNear(px, py, pz, 18)) do
            if getElementCollisionsEnabled(el) then
                solid[#solid + 1] = el
                setElementCollisionsEnabled(el, false)
            end
        end
        local ok, clear = pcall(geometry.placementClear, rest, x, y, z, rz, nx, ny, visible, occupied, overlaps)
        for _, el in ipairs(solid) do
            if isElement(el) then
                setElementCollisionsEnabled(el, true)
            end
        end
        return ok and clear
    end

    addEventHandler("itemDropSpotRequested", localPlayer, function(removalId, id, shape, ahead, turn, below, avoid)
        local object = removalId and world.objectOf(removalId)
            or ctx.attach.heldObject(localPlayer, shape and shape.slot)
        local rest = shape and bounds(shape, object)
        local t = shape and exports.data:itemType(shape.uname)
        local x, y, z = getElementPosition(localPlayer)
        local _, _, rz = getElementRotation(localPlayer)
        local gz, nx, ny, floor, origin
        local visible, occupied, overlaps = probes()
        local function blocked(cx, cy)
            for _, spot in ipairs(avoid or {}) do
                if (spot[1] - cx) ^ 2 + (spot[2] - cy) ^ 2 < 0.12 ^ 2 then
                    return true
                end
            end
            gz, nx, ny, floor = world.dropSurface(cx, cy, z - 0.9)
            if not gz then
                return true
            end
            local bearing = shape.rz or (math.deg(math.atan2(x - cx, cy - y)) + (turn or 0))
            local nz = math.sqrt(math.max(0.01, 1 - nx * nx - ny * ny))
            origin = below and gz + 0.9 - below or gz + rest[1] / nz - (t.modelz or 0)
            return not clearOfWorld(
                rest,
                cx,
                cy,
                origin + (t.modelz or 0),
                bearing,
                below and 0 or nx,
                below and 0 or ny,
                visible,
                occupied,
                overlaps
            )
        end
        local cx, cy
        if rest and t and isElementWaitingForGroundToLoad(localPlayer) == false then
            cx, cy = geometry.freeSpot(x, y, rz, ahead or 1, blocked)
        end
        if removalId then
            triggerServerEvent(
                "defenceRemovalSpotChosen",
                localPlayer,
                removalId,
                cx or false,
                cy or false,
                origin or false,
                nx or 0,
                ny or 0
            )
        else
            triggerServerEvent(
                "itemDropSpotChosen",
                localPlayer,
                id,
                cx or false,
                cy or false,
                gz or false,
                nx or 0,
                ny or 0,
                floor and true or false,
                rest and rest[1] or false
            )
        end
    end)

    -- `box` ({ bounds, rz, nx, ny }) comes with a pose that tipped out of the type's rest rotation: the volume it
    -- fills then, which the rest row turned by the pose's normal is not.
    addEventHandler("itemDropPoseRequested", localPlayer, function(id, attempt, shape, pose, box)
        local t = exports.data:itemType(shape.uname)
        local rest = bounds(shape, ctx.attach.heldObject(localPlayer, shape and shape.slot))
        local rz, nx, ny = pose[4], pose[5], pose[6]
        if box and rest then
            rest, rz, nx, ny = unpack(box)
        end
        local visible, occupied, overlaps = probes()
        local clear = t
            and rest
            and not isElementWaitingForGroundToLoad(localPlayer)
            and clearOfWorld(rest, pose[1], pose[2], pose[3] + (t.modelz or 0), rz, nx, ny, visible, occupied, overlaps)
        triggerServerEvent("itemDropPoseChecked", localPlayer, id, attempt, clear == true)
    end)
end
