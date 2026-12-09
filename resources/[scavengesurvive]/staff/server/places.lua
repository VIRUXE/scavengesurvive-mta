-- The places /tp can go to, from three sources: landmarks (shared/data/places.lua, by hand), game spots taken from
-- other resources' data (power sites, puzzle fixtures, ladder bases and zipline starts) and places staff saved
-- (staff_places, shared by every staff member). A place is { key, name, source, x, y, z, interior, dimension } and
-- saved ones also carry `id` and `created_by`.
return function(ctx)
    local db, logic = ctx.db, ctx.logic

    local SOURCES = {
        { id = "landmark", title = "Landmarks" },
        { id = "game", title = "Game spots" },
        { id = "saved", title = "Saved by staff", actions = true },
    }
    local RESERVED = { save = true, del = true, list = true }
    local NAME_MAX = 32
    -- readable names for the puzzle fixtures (world/data/puzzles.lua, first field)
    local FIXTURE_NAMES = {
        Battery = "Mount Chiliad battery",
        Fusebox = "Mount Chiliad fuse box",
        Key = "Ranch quarry key",
        HardDrive = "Ranch hard drive",
    }

    local landmarks = nil -- built on first use
    local saved = {} -- key -> place

    local function readFile(path)
        local f = fileOpen(path, true)
        if not f then
            return nil
        end
        local src = fileRead(f, fileGetSize(f))
        fileClose(f)
        local fn = loadstring(src, "=staff/" .. path)
        if not fn then
            return nil
        end
        local ok, data = pcall(fn)
        return ok and data or nil
    end

    local function keyOf(name)
        return name:lower()
    end

    local function landmarkList()
        if landmarks then
            return landmarks
        end
        landmarks = {}
        for _, e in ipairs(readFile("shared/data/places.lua") or {}) do
            landmarks[#landmarks + 1] = {
                key = keyOf(e[1]),
                name = e[1],
                source = "landmark",
                x = e[2],
                y = e[3],
                z = e[4],
                interior = e[5] or 0,
                dimension = e[6] or 0,
            }
        end
        return landmarks
    end

    local function gameList()
        local out = {}
        local function add(name, x, y, z, interior, dimension)
            out[#out + 1] = {
                key = keyOf(name),
                name = name,
                source = "game",
                x = x,
                y = y,
                z = z,
                interior = interior or 0,
                dimension = dimension or 0,
            }
        end
        local ok, sites = pcall(function()
            return exports.power:getSites()
        end)
        for _, s in ipairs(ok and sites or {}) do
            local rad = math.rad(s.box[4] or 0)
            add(
                "Power: " .. s.name,
                s.box[1] - math.sin(rad) * 1.5,
                s.box[2] + math.cos(rad) * 1.5,
                (s.floor or s.box[3]) + 1,
                s.interior,
                s.dimension
            )
        end
        local puzzles = readFile(":world/data/puzzles.lua")
        for _, f in ipairs(puzzles and puzzles.fixtures or {}) do
            add(FIXTURE_NAMES[f[1]] or ("Puzzle " .. f[1]), f[2], f[3], f[4] + 1)
        end
        local features = readFile(":world/data/features.lua")
        local count = {}
        for _, l in ipairs(features and features.ladders or {}) do
            local zone = tostring(l[6]):upper()
            count[zone] = (count[zone] or 0) + 1
            add(string.format("Ladder %s %d", zone, count[zone]), l[1], l[2], l[3] + 1)
        end
        count = {}
        for _, z in ipairs(features and features.ziplines or {}) do
            local zone = tostring(z[7]):upper()
            count[zone] = (count[zone] or 0) + 1
            add(string.format("Zipline %s %d", zone, count[zone]), z[1], z[2], z[3] + 1)
        end
        return out
    end

    -- Every place in display order (landmarks, game spots, saved by name).
    local function all()
        local out = {}
        for _, p in ipairs(landmarkList()) do
            out[#out + 1] = p
        end
        for _, p in ipairs(gameList()) do
            out[#out + 1] = p
        end
        local names = {}
        for _, p in pairs(saved) do
            names[#names + 1] = p
        end
        table.sort(names, function(a, b)
            return a.key < b.key
        end)
        for _, p in ipairs(names) do
            out[#out + 1] = p
        end
        return out
    end

    local function load()
        local sql = "SELECT id, name, x, y, z, interior, dimension, created_by FROM staff_places"
        db.query(sql, {}, function(rows)
            if rows == false then
                return
            end
            saved = {}
            for _, r in ipairs(rows) do
                saved[keyOf(r.name)] = {
                    id = r.id,
                    key = keyOf(r.name),
                    name = r.name,
                    source = "saved",
                    x = r.x,
                    y = r.y,
                    z = r.z,
                    interior = r.interior,
                    dimension = r.dimension,
                    created_by = r.created_by or nil,
                }
            end
        end)
    end

    -- Saves where `p` stands as a place. cb(ok, codeOrPlace): ok false carries a code (BAD_NAME, TAKEN, DB_ERROR).
    local function save(p, name, cb)
        name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if name == "" or #name > NAME_MAX or tonumber(name) or RESERVED[name:lower()] or name:find("[%c#]") then
            return cb(false, "BAD_NAME")
        end
        for _, e in ipairs(all()) do
            if e.key == keyOf(name) then
                return cb(false, "TAKEN")
            end
        end
        local x, y, z = getElementPosition(p)
        local interior, dimension = getElementInterior(p), getElementDimension(p)
        local account = ctx.accountId(p)
        local sql =
            "INSERT INTO staff_places (name, x, y, z, interior, dimension, created_by) VALUES (?, ?, ?, ?, ?, ?, ?)"
        db.exec(sql, { name, x, y, z, interior, dimension, account, n = 7 }, function(ok, _, _, insertId)
            if not ok then
                return cb(false, "DB_ERROR")
            end
            local place = {
                id = insertId,
                key = keyOf(name),
                name = name,
                source = "saved",
                x = x,
                y = y,
                z = z,
                interior = interior,
                dimension = dimension,
                created_by = account,
            }
            saved[place.key] = place
            cb(true, place)
        end)
    end

    -- Deletes a saved place. cb(ok, code).
    local function delete(place, cb)
        if place.source ~= "saved" or not saved[place.key] then
            return cb(false, "NOT_SAVED")
        end
        db.exec("DELETE FROM staff_places WHERE id = ?", { place.id }, function(ok)
            if not ok then
                return cb(false, "DB_ERROR")
            end
            saved[place.key] = nil
            cb(true)
        end)
    end

    -- A place by name: exact, unique prefix or unique substring. Returns place | nil, code.
    local function find(query)
        return logic.matchPlace(query, all())
    end

    local function byKey(key)
        for _, p in ipairs(all()) do
            if p.key == key then
                return p
            end
        end
        return nil
    end

    local function rows()
        return logic.placeRows(all(), SOURCES)
    end

    return {
        load = load,
        all = all,
        find = find,
        byKey = byKey,
        rows = rows,
        save = save,
        delete = delete,
    }
end
