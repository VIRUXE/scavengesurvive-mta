-- Death and /dropall: the character_death_drop / character_drop_all procedures, the kill animation and the death
-- screen. ctx = { db, net, util, drop, state, bodies } built by server/main.lua; state.byPlayer / state.byId are
-- shared with it. Both drops put items on the ground and slope measured under each spot (drop.lua): by the server's
-- own world (lib geom.lua) in the main world, by the player's client elsewhere (interiors, house shells); a death in
-- the air over the main world drops on the ground or water under it (landing). The body itself is a Torso item
-- (shared/logic/bodies.lua, #139) created after the drop.
return function(ctx)
    local db, net, util, drop, state, bodies = ctx.db, ctx.net, ctx.util, ctx.drop, ctx.state, ctx.bodies
    local log = ctx.log
    local M = {}
    local GROUND_WAIT_MS = 1000
    local PROBE_ABOVE, PROBE_BELOW = 1.0, 6.0 -- as client/ground.lua: a floor under the feet wins over a ceiling
    local geom = assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))()
    local BODY_HP, BODY_DROP = 6, 0.9 -- the Torso type's hitpoints; items lie this far below the ped's origin

    -- upstream CreateGravestone: the Torso where the character died, named, with how they died
    local function leaveBody(c, x, y, z, rz, int, dim)
        local reason = bodies.reason(c.cause, isElement(c.killer))
        local data = toJSON(bodies.data(c.name, reason, getRealTime().timestamp), true):sub(2, -2)
        local params = { "Torso", BODY_HP, data, x, y, z - BODY_DROP, rz, int, dim }
        params[10], params[11], params.n = nil, nil, 11
        db.call("item_create", params, function(res)
            if res and res.ok then
                triggerEvent("itemCreated", resourceRoot, res.payload.item_id)
            else
                util.log("character", "warn", "no body for %d: %s", c.charId, res and res.code or "DB_ERROR")
            end
        end)
    end

    -- Ground and slope under the drop spots. In the main world the server's world answers at once, whoever the player
    -- is (a combat logger and a studio-held ped too). Elsewhere, or while that world is not ready, the client answers
    -- groundSurfaceReported, or after GROUND_WAIT_MS (or at once when measure is false) every spot takes the fallback
    -- height. One question per player at a time.
    local pending = {} -- player -> { id, spots, z, cb, timer }
    local nextId = 0

    local function answer(player, hits, moved)
        local q = pending[player]
        if not q then
            return
        end
        pending[player] = nil
        if isTimer(q.timer) then
            killTimer(q.timer)
        end
        q.cb(drop.settle(drop.applyMoved(q.spots, moved, q.x, q.y), hits, q.z))
    end

    -- as items' hand drop (server/hands.lua reachable): from the chest to the spot's floor, low or a little higher
    local function walled(x, y, z)
        local sz, gz = z + 0.5, z - BODY_DROP
        return function(px, py)
            return geom.clear(x, y, sz, px, py, gz + 0.15) == false and geom.clear(x, y, sz, px, py, gz + 0.6) == false
        end
    end

    local function groundSpots(player, x, y, z, int, dim, measure, cb)
        answer(player, nil)
        local spots = drop.spots(x, y)
        local room = isElement(player) and getElementData(player, "tutorial.room")
        if type(room) == "table" and int == 0 and dim == room.dim then
            drop.pullIn(spots, x, y, function(px, py)
                return px <= room.minX or px >= room.maxX or py <= room.minY or py >= room.maxY
            end)
            return cb(drop.settle(spots, nil, room.z + drop.FLOOR_OFFSET))
        end
        if int == 0 and dim == 0 and geom.ready() then
            drop.pullIn(spots, x, y, walled(x, y, z))
            local hits = {}
            for i, s in ipairs(spots) do
                local hz, nx, ny, nz = geom.below(s[1], s[2], z, PROBE_ABOVE, PROBE_ABOVE + PROBE_BELOW)
                hits[i] = hz and { hz, nx, ny, nz } or false
            end
            return cb(drop.settle(spots, hits, z))
        end
        if not measure or not isElement(player) then
            return cb(drop.settle(spots, nil, z))
        end
        nextId = nextId + 1
        local q = { id = nextId, spots = spots, x = x, y = y, z = z, cb = cb }
        q.timer = setTimer(answer, GROUND_WAIT_MS, 1, player, nil)
        pending[player] = q
        triggerClientEvent(player, "groundSurfaceRequested", player, q.id, spots, x, y, z)
    end

    -- The height to drop from: z itself, unless the player died in the air over the main world (2026-12-06: Kaija shot
    -- down in a Hunter, her gear and body left 17 m over Area 69). With nothing within PROBE_BELOW under them the
    -- drop goes down to the first surface under them, or to the water over it, as if they stood there. Never up.
    local LAND_DEPTH = 1500
    local function landing(x, y, z, int, dim)
        if int ~= 0 or dim ~= 0 or not geom.ready() or geom.below(x, y, z, PROBE_ABOVE, PROBE_ABOVE + PROBE_BELOW) then
            return z
        end
        local level = geom.below(x, y, z, 0, LAND_DEPTH)
        local wz = geom.water(x, y)
        if wz and wz < z and (not level or wz > level) then
            level = wz
        end
        return level and math.min(z, level + drop.FLOOR_OFFSET) or z
    end

    -- moved: the spots the client pulled in from walls (client/ground.lua), checked by drop.applyMoved
    net.handler("groundSurfaceReported", function(player, id, hits, moved)
        local q = pending[player]
        if q and q.id == id and type(hits) == "table" then
            answer(player, hits, moved)
        end
    end)

    addEventHandler("onPlayerQuit", root, function()
        answer(source, nil)
    end)

    -- silent: the player is leaving (combat log); no kill animation and no death screen, only the drop
    function M.die(player, cause, killer, silent)
        local st = state.byPlayer[player]
        if not st or st.dead or getElementData(player, "auth.reauthProtection") or ctx.onDuty(player) then
            return false
        end
        -- the tutorial's character never dies for real: its resource ends the tutorial (kit, vehicle, new character)
        if getElementData(player, "tutorial.active") == true then
            triggerEvent("tutorialCharacterDied", player, cause)
            return false
        end
        local aliveAdd = state.aliveUnsaved(st)
        st.aliveFinal = state.aliveSeconds(st) -- the life's online time stops here (the ranking)
        st.dead, st.hp = true, 0
        db.exec("UPDATE characters SET alive_s = alive_s + ? WHERE id = ?", { aliveAdd, st.id })
        if state.clearStatuses then
            state.clearStatuses(player, not silent)
        end
        local x, y, z = getElementPosition(player)
        local int, dim = getElementInterior(player), getElementDimension(player)
        -- a dev tool holding the ped somewhere else (the studio) records where the character really is: drop there,
        -- on the fallback heights (the client's collision is around the ped, not there)
        local measure = not silent
        local real = getElementData(player, "character.realPosition")
        if type(real) == "table" then
            x, y, z, int, dim = real[1], real[2], real[3], real[4], real[5]
            measure = false
        end
        local diedZ = z
        z = landing(x, y, z, int, dim)
        local c = { player = player, st = st, charId = st.id, cause = cause, killer = killer, silent = silent }
        c.name = getPlayerName(player)
        triggerEvent(
            "characterDeathLogged",
            player,
            c.name,
            cause,
            isElement(killer) and getElementType(killer) == "player" and getPlayerName(killer) or false
        )
        local _, _, rz = getElementRotation(player)
        groundSpots(player, x, y, z, int, dim, measure, function(spots)
            local ring, clothes = drop.split(spots)
            local params = { c.charId, x, y, z, int, dim, toJSON(ring, true), toJSON(clothes, true) }
            db.call("character_death_drop", params, function(res)
                -- logged before the element check: a combat logger's element is gone by the time the drop commits
                local ok = res and res.ok
                log.event("character.died", {
                    player = isElement(c.player) and c.player or nil,
                    name = c.name,
                    account_id = c.st.accountId,
                    character_id = c.charId,
                    ok = ok and true or false,
                    code = not ok and (res and res.code or "DB_ERROR") or nil,
                    cause = c.cause,
                    killer = isElement(c.killer) and c.killer or nil,
                    silent = c.silent and true or nil,
                    x = x,
                    y = y,
                    z = z,
                    died_z = diedZ ~= z and diedZ or nil, -- in the air: where they died, z is where the drop went
                    int = int,
                    dim = dim,
                    age_s = c.st.born and math.max(0, getRealTime().timestamp - c.st.born) or nil,
                    items_dropped = ok and tonumber(res.payload.dropped) or nil,
                }, ok and "info" or "error")
                if not isElement(c.player) then
                    return
                end
                -- not ok: the character stays alive in the DB, a reconnect loads it again (no orphaned items)
                if ok then
                    if not c.silent then
                        state.awaitingRespawn[c.player] = true
                    end
                    leaveBody(c, x, y, z, rz, int, dim)
                end
                triggerEvent("characterDied", c.player, c.charId, c.cause, c.killer)
                if state.byId[c.charId] == c.player then
                    state.byId[c.charId] = nil
                end
                -- a respawn may already have installed the next character; only drop the dead one
                if state.byPlayer[c.player] == c.st then
                    state.byPlayer[c.player] = nil
                end
            end)
        end)
        if silent then
            return true
        end
        if not isPedDead(player) then
            killPed(player, isElement(killer) and killer or nil)
        end
        setTimer(function(p)
            if isElement(p) then
                triggerClientEvent(p, "deathScreenShown", p, true, cause)
            end
        end, 1500, 1, player)
        return true
    end

    addEventHandler("onPlayerWasted", root, function(_, killer, weapon)
        local st = state.byPlayer[source]
        if not st or st.dead then
            return
        end
        if ctx.onDuty(source) then
            -- a native death (a killPed, a fall) must not end a staff member on duty: stand them up where they fell
            local x, y, z = getElementPosition(source)
            local _, _, rz = getElementRotation(source)
            spawnPlayer(
                source,
                x,
                y,
                z,
                rz,
                getElementModel(source),
                getElementInterior(source),
                getElementDimension(source)
            )
            setElementHealth(source, math.max(1, st.hp))
            exports.staff:reapplyDutySkin(source)
            return
        end
        local cause = weapon == 53 and "drowned" or weapon == 54 and "fall" or weapon == 37 and "burned" or "killed"
        M.die(source, cause, isElement(killer) and getElementType(killer) == "player" and killer or false)
    end)

    -- /dropall (upstream commands.pwn): hands up and everything carried, worn and in the inventory on the ground,
    -- the death drop without dying; characterItemsDropped lets items clear the hands and gear.
    addCommandHandler("dropall", function(player)
        local st = getElementType(player) == "player" and state.byPlayer[player]
        if not st or st.dead then
            return
        end
        local x, y, z = getElementPosition(player)
        local int, dim = getElementInterior(player), getElementDimension(player)
        z = landing(x, y, z, int, dim)
        groundSpots(player, x, y, z, int, dim, true, function(spots)
            local params = { st.id, toJSON((drop.split(spots)), true), int, dim }
            db.call("character_drop_all", params, function(res)
                if not isElement(player) then
                    return
                end
                if not res or not res.ok then
                    log.event("character.dropAll", {
                        player = player,
                        character_id = st.id,
                        ok = false,
                        code = res and res.code or "DB_ERROR",
                    }, res and res.code == "NOT_ALIVE" and "info" or "warn")
                    return
                end
                log.event("character.dropAll", {
                    player = player,
                    character_id = st.id,
                    items = tonumber(res.payload.dropped),
                })
                triggerEvent("characterItemsDropped", player, st.id)
                setPedAnimation(player, "ROB_BANK", "SHP_HandsUp_Scr", -1, false, false, true, true)
            end)
        end)
    end)

    return M
end
