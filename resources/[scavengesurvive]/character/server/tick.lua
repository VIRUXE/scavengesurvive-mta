-- Survival tick, stat sync to the owning client and the periodic DB flush of every spawned character.
-- ctx = { db, util, survival, bleeding, blood, skills, medical, state, die, treatment, travel } built by
-- server/main.lua; die comes from server/death.lua, treatment (server/medical.lua) and travel (server/travel.lua)
-- are set after this loads.
return function(ctx)
    local db, util, survival, skills, state = ctx.db, ctx.util, ctx.survival, ctx.skills, ctx.state
    local medical, bleeding = ctx.medical, ctx.bleeding
    local FLUSH_MS = 10000
    local M = {}
    -- leg wounds limp (shared/logic/wounds.lua): a GTA move style every client sees; checked every tick, so a spawn
    -- or a skin change that put the style back is undone on the next one
    local LIMP_STYLE = 120 -- MOVE_OLDMAN
    local wounds
    do
        local f = fileOpen("shared/logic/wounds.lua", true)
        local src = fileRead(f, fileGetSize(f))
        fileClose(f)
        wounds = assert(loadstring(src, "=character/wounds.lua"))()
    end

    local function walk(player, limp)
        local style = limp and LIMP_STYLE or 0
        if getPedWalkingStyle(player) ~= style then
            setPedWalkingStyle(player, style)
        end
    end

    -- Poison makes the character cough (survival.coughGap): the game's own choking, two seconds at a time, which
    -- every client sees and hears. Not in a vehicle, where it would take the hands off the wheel.
    local COUGH_MS = 2000
    local function cough(player, st)
        local gap = survival.coughGap(st.toxic, math.random)
        if not gap then
            st.coughIn = nil
            return
        end
        st.coughIn = (st.coughIn or gap) - 1
        if st.coughIn > 0 or getPedOccupiedVehicle(player) then
            return
        end
        st.coughIn = gap
        setPedChoking(player, true)
        setTimer(function(p)
            if isElement(p) then
                setPedChoking(p, false)
            end
        end, COUGH_MS, 1, player)
    end

    function M.sendStats(player, force)
        local st = state.byPlayer[player]
        if not st then
            return
        end
        local changed = force
            or math.abs(st.hp - st.lastSent.hp) >= 0.5
            or math.abs(st.food - st.lastSent.food) >= 0.5
            or math.abs(st.thirst - st.lastSent.thirst) >= 0.5
            or math.abs(st.bleed - st.lastSent.bleed) >= 0.01
            or #st.wounds ~= st.lastSent.wounds
            or math.abs(st.toxic - (st.lastSent.toxic or 0)) >= 0.5
        if not changed then
            return
        end
        local payload = { hp = st.hp, food = st.food, thirst = st.thirst, bleed = st.bleed, wounds = #st.wounds }
        payload.woundParts = survival.woundsPerPart(st.wounds)
        payload.infection, payload.drugs, payload.toxic = st.infection, st.drugs, st.toxic
        payload.crashMs = st.crashMs or 0 -- adrenaline's come-down, memory only (server/medical.lua)
        st.lastSent = payload
        triggerClientEvent(player, "characterStatsSynced", player, payload)
        triggerEvent("characterStatsChanged", player, payload)
    end

    setTimer(function()
        for player, st in pairs(state.byPlayer) do
            if
                isElement(player)
                and st.hp > 0
                and not st.dead
                and not getElementData(player, "auth.reauthProtection")
                and ctx.onDuty(player)
            then
                -- staff on duty: stats frozen where they were (no hunger, bleeding or drug timers), no blood spray
                if st.bleedShown then
                    st.bleedShown = false
                    setElementData(player, "character.bleeding", false, "broadcast", "deny")
                end
                walk(player, false)
                if ctx.travel then
                    ctx.travel.pause(player) -- no travel stats either
                end
                setElementHealth(player, math.max(1, st.hp))
            elseif
                isElement(player)
                and st.hp > 0
                and not st.dead
                and not getElementData(player, "auth.reauthProtection")
            then
                local vx, vy, vz = getElementVelocity(player)
                local speed = math.sqrt(vx * vx + vy * vy + vz * vz)
                local inVehicle = getPedOccupiedVehicle(player) ~= false
                local mult = survival.movementMultiplier(speed, inVehicle)
                local bleedBefore = st.bleed
                local s, events = survival.tick(st, mult, math.random)
                st.hp, st.food, st.thirst, st.bleed, st.dirty = s.hp, s.food, s.thirst, s.bleed, true
                st.toxic = s.toxic
                cough(player, st)
                -- the spray every client draws (client/blood.lua) and the pool trail (server/blood.lua)
                local blocked = inVehicle
                local shown = bleeding.visible(st.bleedShown, st.bleed, blocked, math.random)
                if shown ~= (st.bleedShown or false) then
                    st.bleedShown = shown
                    setElementData(player, "character.bleeding", shown, "broadcast", "deny")
                end
                if shown then
                    ctx.blood.drop(player)
                end
                ctx.treatment.tick(player, st, 1000)
                walk(player, wounds.limps(survival.woundsPerPart(st.wounds), st.drugs))
                if ctx.travel then
                    ctx.travel.tick(player, 1000) -- travel stats and Endurance (#138)
                end
                setElementHealth(player, math.max(1, st.hp))
                M.sendStats(player, false)
                for _, e in ipairs(events) do
                    if e == "died" then
                        local cause = survival.deathCause(bleedBefore, st.food, st.thirst, st.toxic)
                        if ctx.treatment.onDied then
                            ctx.treatment.onDied(player, st)
                        end
                        ctx.die(player, cause, false)
                    end
                end
            end
        end
    end, 1000, 0)

    -- Where the character is: a dev tool holding the ped somewhere else (the studio) records the real spot, so a
    -- flush never stores the studio set or its private dimension.
    local function placeOf(player)
        local real = getElementData(player, "character.realPosition")
        if type(real) == "table" then
            return real[1], real[2], real[3], real[4], real[5]
        end
        local x, y, z = getElementPosition(player)
        return x, y, z, getElementInterior(player), getElementDimension(player)
    end

    -- Where the character is saved: seated in a road vehicle, the spot beside its door on the seat's side, not
    -- the seat. A character kicked or cut off at the wheel came back standing inside the body and could not
    -- move (2026-11-30). Boats and aircraft keep the seat's place: beside them is water or air.
    local BESIDE = { Automobile = 1.9, ["Monster Truck"] = 2.4, Quad = 1.2, Bike = 1.0, BMX = 1.0 }
    local function savedPlaceOf(player)
        local x, y, z, int, dim = placeOf(player)
        local vehicle = getPedOccupiedVehicle(player)
        local side = vehicle and BESIDE[getVehicleType(vehicle)]
        if not side or type(getElementData(player, "character.realPosition")) == "table" then
            return x, y, z, int, dim
        end
        local m = getElementMatrix(vehicle)
        local seat = getPedOccupiedVehicleSeat(player) or 0
        local k = (seat % 2 == 0) and -side or side -- seats 0 and 2 are on the left
        return m[4][1] + m[1][1] * k, m[4][2] + m[1][2] * k, z + 0.3, int, dim
    end

    -- Trail for the staff dashboard: a point every TRAIL_MS when the character moved TRAIL_MIN metres (or changed
    -- interior/dimension, vehicle or seat), buffered per player and sent with the next flush as
    -- { msAgo, x, y, z, int, dim, vehicleModel, seat }. Seat -1 means on foot.
    local TRAIL_MS, TRAIL_MIN, TRAIL_KEEP = 2000, 1.5, 60
    -- player -> last place/vehicle/seat and buffered { tick, x, y, z, int, dim, veh, seat } points
    local trail = {}

    local function sampleTrail()
        local now = getTickCount()
        for player, st in pairs(state.byPlayer) do
            if isElement(player) and st.hp > 0 and not st.dead then
                local x, y, z, int, dim = placeOf(player)
                local vehicle = getPedOccupiedVehicle(player)
                local veh = vehicle and getElementModel(vehicle) or 0
                local seat = vehicle and getPedOccupiedVehicleSeat(player) or -1
                local t = trail[player]
                if not t then
                    t = { points = {} }
                    trail[player] = t
                end
                local l = t.last
                local moved = not l
                    or l[4] ~= int
                    or l[5] ~= dim
                    or l[6] ~= veh
                    or l[7] ~= seat
                    or (x - l[1]) ^ 2 + (y - l[2]) ^ 2 + (z - l[3]) ^ 2 >= TRAIL_MIN * TRAIL_MIN
                if moved then
                    t.last = { x, y, z, int, dim, veh, seat }
                    t.points[#t.points + 1] = { now, x, y, z, int, dim, veh, seat }
                    if #t.points > TRAIL_KEEP then
                        table.remove(t.points, 1)
                    end
                end
            end
        end
    end

    -- Points since the last flush, oldest first, as offsets from now; clears the buffer.
    local function takeTrail(player)
        local t = trail[player]
        if not t or #t.points == 0 then
            return nil
        end
        local now, out = getTickCount(), {}
        for i, p in ipairs(t.points) do
            out[i] = { now - p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8] }
        end
        t.points = {}
        return out
    end

    addEventHandler("onPlayerQuit", root, function()
        trail[source] = nil
    end)

    -- on quit: written even when nothing else changed, the life's online seconds always did
    function M.flushOne(player, st)
        if st.dead then
            return
        end
        local x, y, z, int, dim = savedPlaceOf(player)
        local _, _, rz = getElementRotation(player)
        local sql = "UPDATE characters SET hp = ?, food = ?, thirst = ?, bleed = ?, x = ?, y = ?, z = ?, rz = ?,"
            .. " interior = ?, dimension = ?, skills = ?, infection = ?, drugs = ?, wounds = ?, toxic = ?,"
            .. " alive_s = alive_s + ? WHERE id = ? AND alive = 1"
        local inf, drugs = medical.encodeInfection(st.infection), medical.encodeDrugs(st.drugs)
        local own = st.dutyKeep or st -- on staff duty: the character's own hp and bleed, not the duty ones
        db.exec(sql, {
            own.hp,
            st.food,
            st.thirst,
            own.bleed,
            x,
            y,
            z,
            rz,
            int,
            dim,
            skills.encode(st.skills),
            inf,
            drugs,
            survival.encodeWounds(st.wounds),
            st.toxic,
            state.aliveUnsaved(st),
            st.id,
        })
        st.dirty, st.skillsDirty = false, false
    end

    function M.flushAll(force)
        local rows = {}
        for player, st in pairs(state.byPlayer) do
            if isElement(player) and (st.dirty or force) and st.hp > 0 and not st.dead then
                local x, y, z, int, dim = savedPlaceOf(player)
                local _, _, rz = getElementRotation(player)
                local own = st.dutyKeep or st -- on staff duty: the character's own hp and bleed, not the duty ones
                local row = {
                    id = st.id,
                    hp = own.hp,
                    food = st.food,
                    thirst = st.thirst,
                    bleed = own.bleed,
                    x = x,
                    y = y,
                    z = z,
                    rz = rz,
                }
                -- skills change a few times a minute at most: sent only when they did (the procedure keeps the column)
                row.skills = st.skillsDirty and skills.encode(st.skills) or nil
                row.infection, row.drugs = medical.encodeInfection(st.infection), medical.encodeDrugs(st.drugs)
                row.wounds = survival.encodeWounds(st.wounds)
                row.toxic = st.toxic
                row.interior, row.dimension = int, dim
                row.path = takeTrail(player)
                row.alive_add = state.aliveUnsaved(st)
                rows[#rows + 1] = row
                st.dirty, st.skillsDirty = false, false
            end
        end
        if #rows == 0 then
            return
        end
        -- MTA's toJSON wraps its argument in an outer array: {r1, r2} -> "[[r1, r2]]"; the procedure reads '$[0][*]'.
        db.call("character_flush", { toJSON(rows) }, function(res)
            if not res or not res.ok then
                util.log("character", "error", "character_flush failed: %s", res and res.code or "db")
            end
        end)
    end

    setTimer(sampleTrail, TRAIL_MS, 0)
    setTimer(function()
        M.flushAll(false)
    end, FLUSH_MS, 0)

    return M
end
