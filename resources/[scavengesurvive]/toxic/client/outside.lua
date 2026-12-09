-- The plume seen from outside (client/main.lua gives this its ctx): banks of gas standing on the ground under
-- every lobe, drawn against the world's depth so hills and buildings hide it.
-- The game's own fog and clouds only exist around the camera, so a front seen from kilometres away has to be
-- drawn here. The far clip plane is nearer than that: a quad beyond it is drawn nearer along the line of sight and
-- smaller by the same ratio, which looks the same from where the camera stands.
-- What is drawn:
--   the body    the cloud's own puffs (shared/logic/cloud.lua, the same on every client), each a bank of the atlas
--               with its foot on the ground and as tall as the gas is deep there; over the sea a low wide sheet
--   billows     taller towers on the two head lobes, on land only
--   the front   more banks along the leading rim of the head, so the edge that advances reads as a wall
--   sheets      blobs lying flat at the top of the gas, which close the plume's upper side seen from above
--   wisps       streaks that run out ahead of the head and trail off the tail
-- Returns { draw = function(dt) }.
-- luacheck: read globals getFarClipDistance
return function(ctx)
    local ASPECT, BLOB = ctx.ASPECT, ctx.BLOB
    local sqrt, sin, cos, floor, min, max, abs, pi =
        math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi

    -- MTA draws the quads of a frame from the furthest to the nearest, by the middle of each line, so where a quad
    -- is drawn decides what it covers. Two rules move quads nearer along the line of sight (squeeze, below), both
    -- keeping their order:
    local FAR_PULL = 0.9 -- of the far clip distance: no quad is drawn further than this,
    local PULL_FROM = 0.78 -- and from this share of it on they are drawn nearer than they are;
    -- seen from above, the banks stand on the sheets, so they are drawn nearer than the middle of the nearest
    -- sheet (of its distance: from where on, and the furthest)
    local OVER_FROM, OVER_TO = 0.75, 0.97
    local OVER_ANGLE, OVER_ANGLE_FULL = 0.04, 0.1 -- the slope down to a quad from where the camera counts as above it
    local FAR_SOFT = 0.1 -- of the far clip distance: over this much more a quad drawn nearer hides what is behind it
    local RANGE = 12000 -- metres: nothing is drawn further than this
    local SWAY = 18 -- metres a puff drifts around its place
    local BANK_ALPHA = 208 -- of 255: how much one bank hides
    local OVER_FADE = 0.4 -- of that, lost seen from above
    local SOFT_MIN = 40 -- metres at least over which a bank fades into what stands in it
    local PUFF_HEIGHT = 1.4 -- of the gas depth: how tall a bank may stand over the ground
    local STRETCH = 1.45 -- how much wider than its own proportions a bank may be drawn
    local SEA_HEIGHT, SEA_STRETCH = 1.7, 1.9 -- the same for the sheets on the sea
    local SEA_EASE = 0.35 -- a second: how fast a puff changes between its land and its sea look
    local BILLOWS, FRONT = 26, 24 -- with the cloud's 90 puffs: 140 quads of body
    local SHEET_SIZE, SHEET_EXTRA = 2.7, 1.6 -- of the lobe's radius: a lobe's main sheet and its smaller ones
    local SHEET_UNDER = 0.45 -- of the gas depth: how far under the gas's top a sheet lies
    local SHEET_GRAIN = 210 -- metres: about the size of the noise's lumps on a sheet
    local WISPS_FRONT, WISPS_TAIL = 10, 6
    local WISP_S = 50 -- seconds a wisp takes to run out and fade
    local WISP_HEIGHT = 1.6 -- of the gas depth: how tall a wisp's quad may be (the streak is in its middle)
    local FEET = 8 -- a quad's ground is read again every this many frames

    local BODY, BILLOW, RIM, SHEET, WISP_F, WISP_T = 1, 2, 3, 4, 5, 6

    -- the quads, one index in every list
    local count = 0
    -- (in one table, taken apart where they are used: a function may not reach more than 60 outer locals)
    -- kind, lobeOf, ox, oy, wide, tall, base, phase, shade: what it is and where in its lobe
    -- cell (its land cell, + 8 mirrored), place (its part of the noise), coast (the land share it changes its look
    -- at), vary (0..1, its own size and proportions)
    -- ground, depth, land, sea: read from the terrain; sea: 0 its land look .. 1 its sea look
    -- dirX, dirY: the way each lobe is going (by lobe)
    local lists = {}
    for _, name in ipairs({
        "kind",
        "lobeOf",
        "ox",
        "oy",
        "wide",
        "tall",
        "base",
        "phase",
        "shade",
        "cell",
        "place",
        "coast",
        "vary",
        "ground",
        "depth",
        "land",
        "sea",
        "dirX",
        "dirY",
    }) do
        lists[name] = {}
    end
    local builtFor = nil -- the cloud (main's active) the lists were built for
    local frame = 0
    local sheetNear = RANGE -- how far the middle of the nearest sheet was drawn last frame (RANGE: none was)

    -- d, when it is past from, brought in between from and to: the further the nearer to, never reaching it
    local function squeeze(d, from, to)
        if d <= from then
            return d
        end
        local room = to - from
        local t = (d - from) / room
        return from + room * t / (1 + t)
    end

    local function add(k, lobe, x, y, w, h, b, ph, sh)
        local kind, lobeOf, ox, oy, wide, tall, base =
            lists.kind, lists.lobeOf, lists.ox, lists.oy, lists.wide, lists.tall, lists.base
        local phase, shade, cell, place, coast, vary =
            lists.phase, lists.shade, lists.cell, lists.place, lists.coast, lists.vary
        local ground, depth, land, sea = lists.ground, lists.depth, lists.land, lists.sea
        count = count + 1
        local i = count
        kind[i], lobeOf[i], ox[i], oy[i], wide[i], tall[i], base[i] = k, lobe, x, y, w, h, b
        phase[i], shade[i] = ph, sh
        local pick = floor(ph * 977) -- a puff's own numbers, from the one the cloud gives it
        cell[i] = (pick % 7 == 0 and 3 or pick % 3) + (floor(pick / 3) % 2) * 8
        vary[i] = (ph * 53) % 1
        place[i] = floor(pick / 6) % 16
        coast[i] = 0.3 + 0.4 * ((ph * 131) % 1)
        ground[i], depth[i], land[i], sea[i] = nil, nil, nil, nil
    end

    local function build(active)
        builtFor = active
        count = 0
        local cloud = active.cloud
        local lobes = #cloud.lobes
        for _, p in ipairs(active.puffs) do
            add(BODY, p.lobe, p.ox, p.oy, p.width, p.height, p.base, p.phase, p.shade)
        end
        -- everything else from a generator of its own (Park-Miller, as the cloud's): the same on every client
        local state = ((cloud.seed + 104729) % 2147483646) + 1
        local function rnd()
            state = (state * 16807) % 2147483647
            return state / 2147483647
        end
        for n = 1, BILLOWS do
            local lobe = (n % 3 == 0 and lobes >= 2) and 2 or 1
            local at, a = sqrt(rnd()) * 0.72, rnd() * 2 * pi
            -- tall: of the gas depth; wide: of its own proportions
            add(
                BILLOW,
                lobe,
                cos(a) * at,
                sin(a) * at,
                1 + rnd() * 0.25,
                1.7 + rnd() * 0.8,
                -8 + rnd() * 8,
                rnd(),
                0.7 + rnd() * 0.3
            )
        end
        local r = cloud.radius * cloud.lobes[1].rf
        for _ = 1, FRONT do
            -- ox, oy: along and across the way the head goes
            local at, a = 0.84 + rnd() * 0.16, (rnd() * 2 - 1) * 1.9
            local w = r * (0.4 + rnd() * 0.34)
            add(RIM, 1, cos(a) * at, sin(a) * at, w, w * (0.45 + rnd() * 0.25), -15 + rnd() * 25, rnd(), rnd())
        end
        for k = 1, lobes do
            add(SHEET, k, 0, 0, SHEET_SIZE, 0, 0, rnd(), 0.9)
            for _ = 1, k <= 3 and 3 or 1 do
                if count < BILLOWS + FRONT + #active.puffs + 20 then
                    local at, a = 0.35 + rnd() * 0.3, rnd() * 2 * pi
                    add(
                        SHEET,
                        k,
                        cos(a) * at,
                        sin(a) * at,
                        SHEET_EXTRA * (0.8 + rnd() * 0.4),
                        0,
                        0,
                        rnd(),
                        0.75 + rnd() * 0.25
                    )
                end
            end
        end
        for n = 1, WISPS_FRONT + WISPS_TAIL do
            local front = n <= WISPS_FRONT
            -- oy: across the way the lobe goes, of its radius; wide: metres; phase: where it is in its run
            add(
                front and WISP_F or WISP_T,
                front and 1 or lobes,
                0,
                (rnd() * 2 - 1) * 0.85,
                240 + rnd() * 200,
                0,
                0,
                rnd(),
                0.8 + rnd() * 0.2
            )
            lists.cell[count] = 6 + n % 2 + (rnd() < 0.5 and 8 or 0)
        end
    end

    local function draw(dt)
        local kind, lobeOf, ox, oy, wide, tall, base =
            lists.kind, lists.lobeOf, lists.ox, lists.oy, lists.wide, lists.tall, lists.base
        local phase, shade, cell, place, coast, vary =
            lists.phase, lists.shade, lists.cell, lists.place, lists.coast, lists.vary
        local ground, depth, land, sea = lists.ground, lists.depth, lists.land, lists.sea
        local dirX, dirY = lists.dirX, lists.dirY
        local active = ctx.active
        if builtFor ~= active then
            build(active)
        end
        local terrain, quad = ctx.terrain, ctx.quad
        local lobes, plan = active.lobes, active.cloud.lobes
        local life, wind = active.life, active.wind
        local camX, camY, camZ, lookX, lookY, lookZ = getCameraMatrix()
        local fwdX, fwdY, fwdZ = lookX - camX, lookY - camY, lookZ - camZ
        local fwd = sqrt(fwdX * fwdX + fwdY * fwdY + fwdZ * fwdZ)
        fwdX, fwdY, fwdZ = fwdX / fwd, fwdY / fwd, fwdZ / fwd
        local far = getFarClipDistance()
        local limit = far * FAR_PULL
        local nearest = RANGE
        local now = getTickCount() / 1000
        local old = ctx.mode == "old"
        local step = dt / 1000 * SEA_EASE
        frame = frame + 1
        for k = 1, #lobes do
            local o = lobes[k]
            local v = sqrt(o.vx * o.vx + o.vy * o.vy)
            if v > 1e-6 then
                dirX[k], dirY[k] = o.vx / v, o.vy / v
            else
                dirX[k], dirY[k] = 1, 0
            end
        end
        for i = 1, count do
            local k = kind[i]
            local lobe = lobes[lobeOf[i]]
            if lobe then
                local r = lobe.r
                local dx, dy = dirX[lobeOf[i]], dirY[lobeOf[i]]
                local swing = now * 0.05 + phase[i] * 6.283
                -- where it stands
                local x, y
                local run = 0
                if k == BODY or k == BILLOW then
                    x = lobe.x + ox[i] * r + sin(swing) * SWAY
                    y = lobe.y + oy[i] * r + cos(swing * 0.8) * SWAY
                elseif k == RIM then
                    x = lobe.x + (ox[i] * dx - oy[i] * dy) * r + sin(swing) * SWAY
                    y = lobe.y + (ox[i] * dy + oy[i] * dx) * r + cos(swing * 0.8) * SWAY
                elseif k == SHEET then
                    x, y = lobe.x + ox[i] * r, lobe.y + oy[i] * r
                else
                    run = (now / WISP_S + phase[i]) % 1
                    local along = k == WISP_F and 0.85 + 0.6 * run or -(0.6 + 0.9 * run)
                    x = lobe.x + (along * dx - oy[i] * dy) * r
                    y = lobe.y + (along * dy + oy[i] * dx) * r
                end
                if not ground[i] or (i + frame) % FEET == 0 then
                    local g = terrain.ground(x, y)
                    ground[i] = g
                    depth[i] = max(10, terrain.top(x, y, wind) - g)
                    land[i] = terrain.land(x, y)
                    sea[i] = sea[i] or (land[i] < coast[i] and 1 or 0)
                end
                local g, deep, shore = ground[i], depth[i], land[i]
                -- the sheet that tops the gas here, and how far over it the camera is (0 under it .. 1 well over)
                local level = g + deep * (1 - SHEET_UNDER)
                local above = (camZ - level + 15) / 45
                above = above < 0 and 0 or above > 1 and 1 or above
                if above > 0 then
                    -- and not from so low an angle that the sheet is seen edge on
                    local flat = sqrt((x - camX) * (x - camX) + (y - camY) * (y - camY))
                    above = min(above, max(0, ((camZ - level) / max(1, flat) - OVER_ANGLE) / OVER_ANGLE_FULL))
                end
                -- its look changes at the coast: it thins out, changes and thickens again
                local turn = 1
                local wet = sea[i]
                if k == BODY or k == RIM then
                    local to = shore < coast[i] and 1 or 0
                    if wet ~= to then
                        wet = wet < to and min(to, wet + step) or max(to, wet - step)
                        sea[i] = wet
                    end
                    turn = abs(2 * wet - 1)
                end
                -- its size, its cell and how strong it is
                local strength = plan[lobeOf[i]].strength
                local c, width, height, foot, top
                -- gas, not a wall: one bank lets the view through, the layers of them close it; and from above
                -- the sheets carry it, the banks only lump it
                local alpha = BANK_ALPHA * turn * (1 - OVER_FADE * above)
                local eaten = 3 + floor((1 - strength) * 6 + 0.5)
                local soft
                if k == BODY or k == RIM then
                    local nominal = active.cloud.radius * plan[lobeOf[i]].rf
                    local w = wide[i] * r / nominal -- wider over the sea
                    if wet > 0.5 then
                        c = 4 + i % 2 + (cell[i] >= 8 and 8 or 0)
                        height = deep * SEA_HEIGHT
                        width = min(w, height * ASPECT[4] * SEA_STRETCH)
                    else
                        c = cell[i]
                        -- no two alike: each has its own height, its own proportions
                        local own, lean = vary[i], coast[i]
                        height = min(tall[i], deep * PUFF_HEIGHT * (0.6 + 0.9 * own))
                        local a = ASPECT[c % 8] * (0.8 + lean)
                        width = max(min(w * (0.75 + 0.6 * own), height * a * STRETCH), height * a * 0.8)
                    end
                    foot = g + base[i] * (wet > 0.5 and 0.2 or 1)
                    alpha = alpha * (0.55 + 0.45 * strength) * (k == RIM and 0.75 or 1)
                    if wet > 0.5 then
                        -- a bank of fog on the water: flat, and dense
                        alpha = min(255, alpha * 1.2)
                        eaten = max(2, eaten - 1)
                    end
                    soft = max(SOFT_MIN, height * 0.5)
                elseif k == BILLOW then
                    foot = g + base[i]
                    if shore < 0.3 then
                        -- no towers over the sea: more of its flat banks, one on the other
                        c = 4 + i % 2 + (cell[i] >= 8 and 8 or 0)
                        height = deep * tall[i] * 0.85
                        width = height * ASPECT[4] * 1.5
                        alpha = alpha * max(0, min(1, (0.3 - shore) / 0.15))
                    else
                        c = 3 + (cell[i] >= 8 and 8 or 0)
                        height = deep * tall[i]
                        width = height * ASPECT[3] * wide[i]
                        alpha = alpha * max(0, min(1, (shore - 0.45) / 0.3))
                    end
                    soft = max(SOFT_MIN, height * 0.3)
                elseif k == SHEET then
                    width = wide[i] * r
                    c = BLOB + max(0, min(15, floor(width / SHEET_GRAIN) - 1))
                    height = 0
                    foot = level
                    -- seen from above only: from under it the fog and the sky of the inside view are the gas
                    alpha = 215 * above * (0.75 + 0.25 * strength)
                    eaten = 6
                    soft = deep * 0.5
                else
                    c = cell[i]
                    width = wide[i]
                    height = min(width / ASPECT[c % 8], deep * WISP_HEIGHT) -- low over the sea
                    foot = g + 1
                    alpha = 240 * sin(pi * run) * (k == WISP_F and 1 or 0.8) * (1 - above)
                    eaten = 3
                    soft = height * 0.3
                end
                -- from above, what stands under the sheet is out of sight: only the crowns come through it
                local sunk = 0
                if above > 0 and height > 0 and k <= RIM then
                    sunk = above * max(0, min(0.9, (level - foot) / height))
                end
                top = foot + height * (0.92 + 0.08 * sin(swing * 1.7))
                local midZ = (foot + top) / 2
                local ax, ay, az = x - camX, y - camY, midZ - camZ
                local d = sqrt(ax * ax + ay * ay + az * az)
                -- seen from above an upright card would show how flat it is: it leans back to face the camera, so
                -- the heap is seen whole (from the ground it stands upright)
                local topX, topY = x, y
                if above > 0 and k <= RIM and d > 1 then
                    local vx, vy, vz = ax / d, ay / d, az / d
                    local ux, uy, uz = -vz * vx * above, -vz * vy * above, 1 - vz * vz * above
                    local u = sqrt(ux * ux + uy * uy + uz * uz)
                    if u > 0.05 then
                        local h = top - foot
                        topX, topY, top = x + ux / u * h, y + uy / u * h, foot + uz / u * h
                    end
                end
                -- a quad the camera stands in would be a sheet across the screen: it thins out as the camera nears
                -- it (the shader takes the last metres)
                local near = 1
                if k ~= SHEET then
                    near = old and (d - width * 0.35) / (width * 0.6) or (d - width * 0.2) / (width * 0.5)
                    near = near < 0 and 0 or near > 1 and 1 or near
                end
                alpha = alpha * life * near * (1 - 0.4 * min(1, d / 4000))
                local ahead = ax * fwdX + ay * fwdY + az * fwdZ
                if alpha >= 2 and d < RANGE and ahead > -width then
                    local pull, deepen = 1, 0
                    if k == SHEET then
                        -- a sheet lies along the view: one past the far clip is brought inside whole, which looks
                        -- the same from above
                        if d > limit then
                            pull = limit / (d + width / 2)
                        end
                        nearest = min(nearest, d * pull)
                    else
                        local to = squeeze(d, far * PULL_FROM, far * FAR_PULL)
                        if to < d then
                            -- drawn nearer than it is, it stands before things it is behind: those sink into it
                            -- over the distance left to the far clip, as they do into the fog
                            deepen = limit - to + far * FAR_SOFT
                        end
                        if above > 0 and sheetNear < RANGE then
                            to = squeeze(to, sheetNear * OVER_FROM, sheetNear * OVER_TO)
                        end
                        pull = to / d
                    end
                    if pull < 1 then
                        x, y = camX + ax * pull, camY + ay * pull
                        topX, topY = camX + (topX - camX) * pull, camY + (topY - camY) * pull
                        foot, top = camZ + (foot - camZ) * pull, camZ + (top - camZ) * pull
                        width = width * pull
                    end
                    if k == SHEET then
                        local half = width / 2
                        quad(
                            x - dx * half,
                            y - dy * half,
                            foot,
                            x + dx * half,
                            y + dy * half,
                            foot,
                            width,
                            alpha,
                            shade[i],
                            c,
                            soft * pull,
                            eaten,
                            place[i],
                            0,
                            x,
                            y,
                            foot + 10000
                        )
                    else
                        quad(
                            topX,
                            topY,
                            top,
                            x,
                            y,
                            foot,
                            width,
                            alpha,
                            shade[i],
                            c,
                            max(soft * pull, deepen),
                            eaten,
                            place[i],
                            sunk
                        )
                    end
                end
            end
        end
        sheetNear = nearest
    end

    return { draw = draw }
end
