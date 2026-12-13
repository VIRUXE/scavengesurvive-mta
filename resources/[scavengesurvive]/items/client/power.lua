-- The Generator and the Extension Cord on the client (server/generators.lua has the rules): a running Generator
-- lying in the world hums (a looped engine sound on its object) and says so over it; a cord plugged into a
-- building's mains inlet (power) runs from the Generator's socket down to the ground and along it to the inlet,
-- round the building rather than through the walls, then up into the inlet, a tube drawn with
-- dxDrawMaterialPrimitive3D (depth-tested, so walls hide it) in the coil's own texture;
-- GTA's own ropes are only lines (CRope::Render) and MTA lights nothing it draws, so its faces are shaded here; an
-- Extension Cord in hand at an inlet offers to plug it in (cordPlugRequested).
-- ctx = { machines, lang } from client/main.lua.
return function(ctx)
    local machines, lang = ctx.machines, ctx.lang
    local tubes = loadstring(exports.lib:getModule("tube"), "=lib/tube.lua")()

    local CORD_UNAME = "ExtensionCord"
    local PLUG_REACH = 2.5 -- metres from the inlet (power shared/logic/mains.lua PLUG_REACH)
    local SOCKET = { -0.06, 0.17, 0.14 } -- the Generator's socket (tools/make_props.py build_generator), model space
    -- the Generator's footprint (0.52 x 0.32 m, the sockets on its +Y face): half its length and depth, and how far
    -- out from it the cord keeps when it goes round
    local GEN_HALF_X, GEN_HALF_Y, GEN_CLEAR = 0.26, 0.16, 0.18
    -- the tube: the coil's texture (prop_models cord_coil wears helixbarrier/yellow), its radius and sides,
    -- the yellow it falls back to without the texture; lit from above (LIGHT), AMBIENT of it on the faces turned
    -- away, all of it full by day or in a lit room and NIGHT_SHADE of it in the dark
    local CORD_TEXTURE = "yellow"
    local RADIUS, SIDES = 0.007, 6
    local CORD_RGB = { 225, 200, 20 }
    local LIGHT = { 0.3, 0.2, 0.93 }
    local AMBIENT = 0.45
    local NIGHT_SHADE = 0.35
    local STEP = 0.75 -- metres between the points that follow the ground
    local CORD_DRAW = 80 -- metres from the camera a cord is still drawn
    -- a site's room box is the lit volume, a little inside the walls. The cord may not enter the masonry just
    -- outside that box, and it runs further out so a bend still misses the corner.
    local SOLID_PAD = 0.12
    local CORD_PAD = 0.34
    local BEND = 0.2 -- metres of the arc that takes a corner, on the ground and up into the inlet
    -- the engine: a small engine's idle loop out of GTA's vehicle banks, pitched up (pick another with /sfx)
    local ENGINE = { bank = 0, sound = 0, speed = 1.35, volume = 0.36, reach = 25 }

    local gens = {} -- generator item id -> its world entry e
    local cords = {} -- cord item id -> { e, site, gen, mesh = { key, verts } }
    local inlets = {} -- site id -> { x, y, z } of its inlet (power, fixed)

    local function first(data)
        local d = type(data) == "table" and data or {}
        return type(d[1]) == "table" and d[1] or d
    end

    local function stopEngine(e)
        if isElement(e.engine) then
            destroyElement(e.engine)
        end
        e.engine = nil
    end

    local function clear(id, e)
        stopEngine(e)
        gens[id], cords[id] = nil, nil
    end

    -- the row came (again)
    local function update(id, e, r)
        if r.uname == machines.GENERATOR_UNAME then
            gens[id] = e
            local running = machines.state(r.data).running
            if running and not isElement(e.engine) and isElement(e.obj) then
                local s = playSFX3D("genrl", ENGINE.bank, ENGINE.sound, e.x, e.y, e.z, true)
                if s then
                    setSoundSpeed(s, ENGINE.speed)
                    setSoundVolume(s, ENGINE.volume)
                    setSoundMaxDistance(s, ENGINE.reach)
                    setElementInterior(s, r.interior or 0)
                    setElementDimension(s, r.dimension or 0)
                    attachElements(s, e.obj)
                    e.engine = s
                end
            elseif not running then
                stopEngine(e)
            end
        elseif r.uname == CORD_UNAME then
            local d = first(r.data)
            local plugged = type(d.site) == "string" and tonumber(d.gen)
            cords[id] = plugged and { e = e, site = d.site, gen = tonumber(d.gen) } or nil
            -- plugged, the cord is run out (the line drawn below), not lying coiled: its coil is hidden, though the
            -- item stays where it is so a pickup at the inlet unplugs it
            if isElement(e.obj) then
                setElementAlpha(e.obj, plugged and 0 or 255)
            end
        end
    end

    -- the name over a Generator: running or not, and its fuel
    local function label(name, data)
        local st = machines.state(data)
        if st.running then
            return lang.format("items.power.runningLabel", name, st.fuel)
        end
        return lang.format("items.power.offLabel", name, st.fuel)
    end

    local function powerRunning()
        local res = getResourceFromName("power")
        return res and getResourceState(res) == "running"
    end

    -- the chooser's entry with an Extension Cord in hand at a mains inlet
    local function heldActions(uname)
        if uname ~= CORD_UNAME or not powerRunning() then
            return {}
        end
        local site = exports.power:inletNear(PLUG_REACH)
        if not site then
            return {}
        end
        return {
            {
                id = "cord:plug:" .. site,
                label = lang.text("items.power.plugCord"),
                event = "cordPlugRequested",
                target = site,
            },
        }
    end

    local function apply(m, v)
        return m[1][1] * v[1] + m[2][1] * v[2] + m[3][1] * v[3] + m[4][1],
            m[1][2] * v[1] + m[2][2] * v[2] + m[3][2] * v[3] + m[4][2],
            m[1][3] * v[1] + m[2][3] * v[2] + m[3][3] * v[3] + m[4][3]
    end

    local function ground(x, y, z)
        local gz = getGroundPosition(x, y, z + 0.5)
        return (gz and gz ~= 0 and math.abs(gz - z) < 3) and gz + 0.03 or z
    end

    -- the coil's texture, read from a cord object's model (false until one is in: the tube is drawn untextured)
    local texture = false
    local function cordTexture(obj)
        if not texture and isElement(obj) then
            local found = engineGetModelTextures(getElementModel(obj), CORD_TEXTURE)
            texture = found and found[CORD_TEXTURE] or false
        end
        return texture or nil
    end

    -- t0, t1: where the segment overlaps the closed rectangle, or nil when it misses
    local function overlap(x1, y1, x2, y2, minx, miny, maxx, maxy)
        local dx, dy = x2 - x1, y2 - y1
        local t0, t1 = 0, 1
        local function clip(p, q)
            if p == 0 then
                return q >= 0
            end
            local r = q / p
            if p < 0 then
                if r > t1 then
                    return false
                end
                if r > t0 then
                    t0 = r
                end
            else
                if r < t0 then
                    return false
                end
                if r < t1 then
                    t1 = r
                end
            end
            return true
        end
        if
            not clip(-dx, x1 - minx)
            or not clip(dx, maxx - x1)
            or not clip(-dy, y1 - miny)
            or not clip(dy, maxy - y1)
        then
            return nil
        end
        if t0 > t1 then
            return nil
        end
        return t0, t1
    end

    -- the open segment passes through the rectangle's interior. Grazing a corner, or running along an edge, does not.
    local function enters(x1, y1, x2, y2, minx, miny, maxx, maxy)
        local t0, t1 = overlap(x1, y1, x2, y2, minx, miny, maxx, maxy)
        if not t0 or t1 - t0 < 1e-4 then
            return false
        end
        local t = (t0 + t1) / 2
        local x, y = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
        return x > minx + 1e-4 and x < maxx - 1e-4 and y > miny + 1e-4 and y < maxy - 1e-4
    end

    -- waypoints between the two points that keep the cord outside the room's walls, the short way round. None when
    -- the straight run already misses the masonry. room is x1, y1, z1, x2, y2, z2.
    local function routeAround(x1, y1, x2, y2, room)
        local sminx, sminy = room[1] - SOLID_PAD, room[2] - SOLID_PAD
        local smaxx, smaxy = room[4] + SOLID_PAD, room[5] + SOLID_PAD
        if not enters(x1, y1, x2, y2, sminx, sminy, smaxx, smaxy) then
            return {}
        end
        local cminx, cminy = room[1] - CORD_PAD, room[2] - CORD_PAD
        local cmaxx, cmaxy = room[4] + CORD_PAD, room[5] + CORD_PAD
        local corners = {
            { cminx, cminy },
            { cmaxx, cminy },
            { cmaxx, cmaxy },
            { cminx, cmaxy },
        }
        local function legHits(pts)
            local px, py = x1, y1
            for _, p in ipairs(pts) do
                if enters(px, py, p[1], p[2], sminx, sminy, smaxx, smaxy) then
                    return true
                end
                px, py = p[1], p[2]
            end
            return enters(px, py, x2, y2, sminx, sminy, smaxx, smaxy)
        end
        local function lengthOf(pts)
            local d, px, py = 0, x1, y1
            for _, p in ipairs(pts) do
                d = d + getDistanceBetweenPoints2D(px, py, p[1], p[2])
                px, py = p[1], p[2]
            end
            return d + getDistanceBetweenPoints2D(px, py, x2, y2)
        end
        local best, bestD
        local function consider(pts)
            if legHits(pts) then
                return
            end
            local d = lengthOf(pts)
            if not bestD or d < bestD then
                best, bestD = pts, d
            end
        end
        for i = 1, 4 do
            local j = i % 4 + 1
            consider({ corners[i] })
            consider({ corners[i], corners[j] })
            consider({ corners[i], corners[j], corners[j % 4 + 1] })
        end
        if not best then
            return {}
        end
        local out = {}
        for _, p in ipairs(best) do
            local prev = out[#out] or { x1, y1 }
            if
                getDistanceBetweenPoints2D(prev[1], prev[2], p[1], p[2]) > 0.05
                and getDistanceBetweenPoints2D(p[1], p[2], x2, y2) > 0.05
            then
                out[#out + 1] = p
            end
        end
        return out
    end

    local function norm3(x, y, z)
        local l = math.sqrt(x * x + y * y + z * z)
        if l < 1e-6 then
            return 0, 0, 0, 0
        end
        return x / l, y / l, z / l, l
    end

    -- a circular arc in place of a sharp corner, so the tube meets instead of kinking. Ends are kept.
    local function bend(pts, radius)
        if #pts < 3 then
            return pts
        end
        local out = { pts[1] }
        local prev = pts[1]
        for i = 2, #pts - 1 do
            local b, c = pts[i], pts[i + 1]
            local ax, ay, az, la = norm3(prev[1] - b[1], prev[2] - b[2], prev[3] - b[3])
            local cx, cy, cz, lc = norm3(c[1] - b[1], c[2] - b[2], c[3] - b[3])
            local dot = ax * cx + ay * cy + az * cz
            local delta = math.acos(math.max(-1, math.min(1, -dot)))
            local nx, ny, nz, nl = norm3(ax + cx, ay + cy, az + cz)
            local half = delta / 2
            local L = (nl > 1e-4 and half > 0.08) and math.min(radius * math.tan(half), la * 0.45, lc * 0.45) or 0
            if L < 0.015 then
                out[#out + 1] = b
                prev = b
            else
                local r = L / math.tan(half)
                local distC = r / math.sin(half)
                local ox, oy, oz = b[1] - nx * distC, b[2] - ny * distC, b[3] - nz * distC
                local sx, sy, sz = b[1] + ax * L, b[2] + ay * L, b[3] + az * L
                local ex, ey, ez = b[1] + cx * L, b[2] + cy * L, b[3] + cz * L
                local s1, s2, s3 = sx - ox, sy - oy, sz - oz
                local e1, e2, e3 = ex - ox, ey - oy, ez - oz
                local crx = s2 * e3 - s3 * e2
                local cry = s3 * e1 - s1 * e3
                local crz = s1 * e2 - s2 * e1
                local ang = math.atan2(math.sqrt(crx * crx + cry * cry + crz * crz), s1 * e1 + s2 * e2 + s3 * e3)
                local steps = math.max(1, math.ceil(ang / (math.pi / 6)))
                local kx, ky, kz = norm3(crx, cry, crz)
                local last = out[#out]
                if getDistanceBetweenPoints3D(last[1], last[2], last[3], sx, sy, sz) > 0.01 then
                    out[#out + 1] = { sx, sy, sz }
                end
                for s = 1, steps - 1 do
                    local t = ang * s / steps
                    local co, si = math.cos(t), math.sin(t)
                    local d = s1 * kx + s2 * ky + s3 * kz
                    out[#out + 1] = {
                        ox + s1 * co + (ky * s3 - kz * s2) * si + kx * d * (1 - co),
                        oy + s2 * co + (kz * s1 - kx * s3) * si + ky * d * (1 - co),
                        oz + s3 * co + (kx * s2 - ky * s1) * si + kz * d * (1 - co),
                    }
                end
                out[#out + 1] = { ex, ey, ez }
                prev = { ex, ey, ez }
            end
        end
        out[#out + 1] = pts[#pts]
        return out
    end

    -- the cord's centre line from the socket to the inlet (ix, iy, iz): out of the socket and down to the floor in
    -- front of it, round the Generator's nearer end when where it goes lies behind or beside it, along the floor
    -- through the site's floor points (path) a step at a time, following the ground, and up the wall into the inlet.
    -- With no floor points, room (the site's lit box) makes a run that would cross the walls go round them instead.
    -- m: the Generator's matrix (getElementMatrix)
    local function cordPoints(m, ix, iy, iz, path, floor, room)
        local sx, sy, sz = apply(m, SOCKET)
        local fx, fy = m[2][1], m[2][2] -- its front (+Y) and its length (+X) on the ground
        local lx, ly = m[1][1], m[1][2]
        local cx, cy = m[4][1], m[4][2]
        local ox, oy = sx + fx * 0.12, sy + fy * 0.12
        local px, py = sx + fx * GEN_CLEAR, sy + fy * GEN_CLEAR
        local pz = ground(px, py, sz)
        local pts = { { sx, sy, sz }, { ox, oy, sz }, { px, py, pz } }
        local targets = {}
        local aim = path[1] or { ix, iy }
        local tx, ty = aim[1] - cx, aim[2] - cy
        local ahead = tx * fx + ty * fy
        if ahead < GEN_HALF_Y + GEN_CLEAR then
            -- beside it: out to the front corner of the end nearer the way the cord goes; behind it: on round that
            -- end to the back corner too, never under it
            local side = (tx * lx + ty * ly) >= 0 and 1 or -1
            local reach = GEN_HALF_X + GEN_CLEAR
            targets[#targets + 1] = { cx + lx * side * reach + fx * GEN_CLEAR, cy + ly * side * reach + fy * GEN_CLEAR }
            if ahead < -GEN_HALF_Y then
                local back = GEN_HALF_Y + GEN_CLEAR
                targets[#targets + 1] = { cx + lx * side * reach - fx * back, cy + ly * side * reach - fy * back }
            end
        end
        for _, p in ipairs(path) do
            targets[#targets + 1] = p
        end
        if room then
            local from = targets[#targets]
            local x0, y0 = px, py
            if from then
                x0, y0 = from[1], from[2]
            end
            for _, p in ipairs(routeAround(x0, y0, ix, iy, room)) do
                targets[#targets + 1] = p
            end
        end
        targets[#targets + 1] = { ix, iy, last = true }
        for _, p in ipairs(targets) do
            local steps = math.max(1, math.floor(getDistanceBetweenPoints2D(px, py, p[1], p[2]) / STEP))
            local x0, y0 = px, py
            for i = 1, steps do
                local t = i / steps
                local x, y = x0 + (p[1] - x0) * t, y0 + (p[2] - y0) * t
                -- under the inlet the box itself would be the ground: the site's floor is. Only that last point:
                -- the run up to it follows the ground, or a slope would be held at the floor's height.
                local z = (p.last and i == steps and floor) and floor + RADIUS or ground(x, y, pz)
                pts[#pts + 1] = { x, y, z }
                px, py, pz = x, y, z
            end
        end
        pts[#pts + 1] = { ix, iy, iz }
        return bend(pts, BEND)
    end

    -- the tube round pts (lib tube): the coil's texture, or its yellow without it
    local function tube(pts, shade, textured)
        return tubes.build(pts, {
            radius = RADIUS,
            sides = SIDES,
            rgb = CORD_RGB,
            light = LIGHT,
            ambient = AMBIENT,
            shade = shade,
            textured = textured,
        })
    end

    addEventHandler("onClientRender", root, function()
        if not next(cords) or not powerRunning() then
            return
        end
        local cx, cy, cz = getCameraMatrix()
        local litSites = exports.power:litSites()
        local dim, int = getElementDimension(localPlayer), getElementInterior(localPlayer)
        local dark = tubes.night()
        for _, c in pairs(cords) do
            local g = gens[c.gen]
            local r = c.e.row
            if
                g
                and isElement(g.obj)
                and (r.dimension or 0) == dim
                and (r.interior or 0) == int
                and getDistanceBetweenPoints3D(cx, cy, cz, c.e.x, c.e.y, c.e.z) < CORD_DRAW
            then
                local at = inlets[c.site]
                if not at then
                    local x, y, z, path, floor, room = exports.power:inletOf(c.site)
                    at = { x, y, z, path or {}, floor, room }
                    inlets[c.site] = at
                end
                if at[1] then
                    local tex = cordTexture(c.e.obj)
                    local shade = litSites[c.site] and 1 or 1 - (1 - NIGHT_SHADE) * dark
                    local m = getElementMatrix(g.obj)
                    local sx, sy, sz = apply(m, SOCKET)
                    -- the mesh is built again only when the Generator moves, the light changes or the texture comes
                    local key = string.format("%.2f,%.2f,%.2f,%.2f,%s", sx, sy, sz, shade, tex and "t" or "c")
                    if not c.mesh or c.mesh.key ~= key then
                        -- a Generator inside the room runs its cord straight across the floor, not round by the way in.
                        -- Outside, with no authored floor points, the run goes round the walls instead of through them.
                        local room = at[6]
                        local inside = room and sx >= room[1] and sx <= room[4] and sy >= room[2] and sy <= room[5]
                        local path = inside and {} or at[4]
                        local avoid = (not inside and not path[1]) and room or nil
                        local pts = cordPoints(m, at[1], at[2], at[3], path, at[5], avoid)
                        c.mesh = { key = key, verts = tube(pts, shade, tex ~= nil) }
                    end
                    if tex then
                        dxDrawMaterialPrimitive3D("trianglelist", tex, "prefx", unpack(c.mesh.verts))
                    else
                        dxDrawPrimitive3D("trianglelist", "prefx", unpack(c.mesh.verts))
                    end
                end
            end
        end
    end)

    local function isPlugged(id)
        return cords[id] ~= nil
    end

    -- the chooser's entries at a Generator: unplug each cord running from it (the other end is at the mains box)
    local function generatorActions(genId, obj)
        local out = {}
        for id, c in pairs(cords) do
            if c.gen == genId then
                out[#out + 1] = {
                    id = "unplug:" .. id,
                    label = lang.text("items.power.unplugCord"),
                    event = "cordUnplugRequested",
                    target = id,
                    element = obj,
                    item = true,
                }
            end
        end
        return out
    end

    return {
        update = update,
        clear = clear,
        label = label,
        heldActions = heldActions,
        isPlugged = isPlugged,
        generatorActions = generatorActions,
        CORD_UNAME = CORD_UNAME,
    }
end
