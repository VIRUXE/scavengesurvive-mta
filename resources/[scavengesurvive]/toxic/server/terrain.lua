-- The terrain grid the gas lies on (shared/logic/terrain.lua), built on the server from its collision (ml_sageom).
-- On start the grid written by the previous run (FILE) is loaded at once, so the gas has terrain from the first
-- second. Then, once the collision is ready, the map is sampled afresh on the 12.5 m grid (481 x 481 rays from
-- the sky, a batch per timer tick so the server thread never stalls), built, packed and hashed; if the hash
-- differs from the loaded grid, the file is rewritten and the new grid swapped in. So buildings added since the
-- last start are picked up by a restart of this resource. Until any grid exists, current() is the flat fallback
-- (the old ceiling rule).
-- ctx = {
--   geom      lib geom module (groundMany, waterMany, ready);
--   logic     shared/logic/terrain.lua;
--   log       lib log module;
--   setting   setting(key, default) -> number (optional): toxic.depth_m, toxic.depth_sea_m, toxic.climb_top_m,
--             toxic.climb_fade_m override the logic's DEFAULTS;
--   onReady   fn(terrain, changed) (optional): called when a grid is loaded from the file and again when a fresh
--             build swaps in a different one (changed = true);
-- }
-- Returns { current(), bytes(), hash(), ready(), params(), setParams(p) }.
return function(ctx)
    local geom, logic, log = ctx.geom, ctx.logic, ctx.log
    local FILE = "terrain.bin" -- in this resource's folder, written by the server (not in meta.xml, not committed)
    local POLL_MS = 3000 -- how often to check that the collision is ready
    local TICK_MS = 50 -- sampling and building timer
    local BATCH = 500 -- sample points per tick
    local BUILD_BUDGET_MS = 6 -- build / pack work per tick (a step is a few grid rows, about 1 ms at worst)
    local BUILD_ROWS, PACK_ROWS = 2, 24

    local function setting(key, default)
        return ctx.setting and ctx.setting(key, default) or default
    end

    local function readParams()
        local d = logic.DEFAULTS
        return {
            depthLand = setting("toxic.depth_m", d.depthLand),
            depthSea = setting("toxic.depth_sea_m", d.depthSea),
            climbTop = setting("toxic.climb_top_m", d.climbTop),
            climbFade = setting("toxic.climb_fade_m", d.climbFade),
        }
    end

    local params = readParams()
    local active = logic.flat(params)
    local activeBytes, activeHash = nil, nil
    local timer = nil

    -- lib caches a module's source until lib restarts, so a running lib may hand out a geom without the batch calls
    local groundMany = geom.groundMany
        or function(points)
            if not geom.ready() then
                return nil
            end
            return sageomGroundMany(points, 0) or nil
        end
    local waterMany = geom.waterMany
        or function(points)
            if not geom.ready() then
                return nil
            end
            local out = {}
            for i = 1, #points do
                out[i] = sageomWaterLevel(points[i][1], points[i][2]) or false
            end
            return out
        end

    local function notify(changed)
        if ctx.onReady then
            ctx.onReady(active, changed)
        end
    end

    local function adopt(bytes, h)
        local t, why = logic.load(bytes, params)
        if not t then
            return false, why
        end
        active, activeBytes, activeHash = t, bytes, h or hash("md5", bytes)
        return true
    end

    local function readFile()
        if not fileExists(FILE) then
            return nil
        end
        local f = fileOpen(FILE, true)
        if not f then
            return nil
        end
        local bytes = fileRead(f, fileGetSize(f))
        fileClose(f)
        return bytes
    end

    local function writeFile(bytes)
        local f = fileCreate(FILE)
        if not f then
            return false
        end
        fileWrite(f, bytes)
        fileClose(f)
        return true
    end

    local function finish(bytes, started)
        local h = hash("md5", bytes)
        local changed = h ~= activeHash
        if changed then
            local ok, why = adopt(bytes, h)
            if not ok then
                log.event("toxic.terrainBuilt", { ok = false, code = why, ms = getTickCount() - started }, "warn")
                return
            end
            writeFile(bytes)
        end
        log.event("toxic.terrainBuilt", { ms = getTickCount() - started, changed = changed, hash = h })
        if changed then
            notify(true)
        end
    end

    -- pack a time slice per tick, then finish
    local function packing(layers, started)
        local p = logic.packer(layers)
        timer = setTimer(function()
            local t0 = getTickCount()
            repeat
                local done, bytes = p.step(PACK_ROWS)
                if done then
                    killTimer(timer)
                    timer = nil
                    finish(bytes, started)
                    return
                end
            until getTickCount() - t0 >= BUILD_BUDGET_MS
        end, TICK_MS, 0)
    end

    local function building(samples, water, started)
        local b = logic.builder(samples, water)
        timer = setTimer(function()
            local t0 = getTickCount()
            repeat
                local done, layers = b.step(BUILD_ROWS)
                if done then
                    killTimer(timer)
                    packing(layers, started)
                    return
                end
            until getTickCount() - t0 >= BUILD_BUDGET_MS
        end, TICK_MS, 0)
    end

    -- BATCH points a tick; a tick where the collision is not ready (a world reload) is retried on the next one
    local function sampling()
        local started = getTickCount()
        local total = logic.SAMPLES
        local samples, water = {}, {}
        local points = {}
        local nextK = 1
        timer = setTimer(function()
            local first = nextK
            local last = math.min(first + BATCH - 1, total)
            local m = 0
            for k = first, last do
                m = m + 1
                local x, y = logic.samplePoint(k)
                local p = points[m]
                if p then
                    p[1], p[2] = x, y
                else
                    points[m] = { x, y }
                end
            end
            for i = m + 1, #points do
                points[i] = nil
            end
            local hits = groundMany(points)
            local levels = hits and waterMany(points)
            if not hits or not levels then
                return
            end
            for i = 1, m do
                local hit, wz = hits[i], levels[i] or 0
                local z = hit and hit[1] or 0
                samples[first + i - 1] = math.max(z, wz, 0)
                water[first + i - 1] = wz
            end
            nextK = last + 1
            if nextK > total then
                killTimer(timer)
                building(samples, water, started)
            end
        end, TICK_MS, 0)
    end

    -- the previous run's grid, at once
    local saved = readFile()
    if saved and adopt(saved) then
        notify(false)
    end

    -- then a fresh one once the collision is in
    timer = setTimer(function()
        if geom.ready() then
            killTimer(timer)
            sampling()
        end
    end, POLL_MS, 0)

    local api = {}
    function api.current()
        return active
    end
    function api.bytes()
        return activeBytes
    end
    function api.hash()
        return activeHash
    end
    function api.ready()
        return activeBytes ~= nil
    end
    function api.params()
        local copy = {}
        for k, v in pairs(params) do
            copy[k] = v
        end
        return copy
    end
    -- p = nil re-reads the settings; a table overrides them
    function api.setParams(p)
        params = p or readParams()
        active.setParams(params)
    end
    return api
end
