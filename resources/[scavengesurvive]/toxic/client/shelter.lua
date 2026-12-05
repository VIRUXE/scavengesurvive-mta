-- How sheltered the player is, and the gas seeping in where they shelter (client/main.lua gives this its ctx).
-- The shelter is the same reading the server takes for the poison (shared/logic/enclosure.lua), on this client's
-- own collision, which also has the doors and what players built. It is only shown: the server's reading decides
-- the dose.
-- Returns { openness = function() -> 0 sealed .. 1 the open air, draw = function(dt), busy = function() -> whether
-- a wisp is in the air }.
-- luacheck: read globals getVehicleType getVehiclePanelState getVehicleDoorState getVehicleDoorOpenRatio
return function(ctx)
    local enclosure = ctx.enclosure

    local SHELTER_MS = 2000
    local HEAD = 0.6 -- metres over the ped's position: where it breathes
    local ROOFLESS_TYPE = { Bike = true, BMX = true, Quad = true, Boat = true }
    local openness = 1 -- of where the player is, 0 sealed .. 1 the open air
    local openings = {} -- where the outside air comes into the place the player is in (enclosure.openings)
    local MAX_OPENINGS = 6
    local REPORT_STEP, REPORT_MS = 0.03, 8000 -- the server is told the openness when it changes, and now and then
    local reportedOpenness, reportedTick = nil, 0

    local function clientRay(x1, y1, z1, x2, y2, z2)
        local hit, hx, hy, hz = processLineOfSight(x1, y1, z1, x2, y2, z2, true, false, false, true, true, false, false)
        if hit then
            return hx, hy, hz
        end
        return nil
    end

    local function cabinOf(vehicle)
        local c = { doors = {}, ratios = {} }
        c.roofless = ROOFLESS_TYPE[getVehicleType(vehicle)] or false
        c.windscreen = getVehiclePanelState(vehicle, 4) < 3
        for door = 2, 5 do
            c.doors[#c.doors + 1] = getVehicleDoorState(vehicle, door)
            c.ratios[#c.ratios + 1] = getVehicleDoorOpenRatio(vehicle, door)
        end
        return enclosure.cabin(c)
    end

    setTimer(function()
        local active, served = ctx.active, ctx.served
        if not active and served <= 0 and not ctx.wornMask() then
            openness = 1
            return
        end
        local vehicle = getPedOccupiedVehicle(localPlayer)
        openings = {}
        if vehicle then
            openness = cabinOf(vehicle)
        elseif getElementInterior(localPlayer) ~= 0 then
            openness = 0
        else
            local x, y, z = getElementPosition(localPlayer)
            local found
            openness, found = enclosure.measure(clientRay, x, y, z + HEAD)
            -- the doorways and gaps are only looked for while there is gas outside to come through them
            if found.roof and active and ctx.gasAt(x, y, z) > 0 then
                openings = enclosure.openings(clientRay, found.away, MAX_OPENINGS)
            end
        end
        -- the server cannot see the doors and what players built: while there is gas about it is told what this
        -- client measures (server/exposure.lua decides where to believe it)
        local now = getTickCount()
        if active or served > 0 then
            local changed = not reportedOpenness or math.abs(openness - reportedOpenness) >= REPORT_STEP
            if changed or now - reportedTick >= REPORT_MS then
                reportedOpenness, reportedTick = openness, now
                triggerServerEvent("toxicShelterReported", localPlayer, openness)
            end
        end
    end, SHELTER_MS, 0)

    -- Gas seeping in --------------------------------------------------------------------------------------
    -- While the player is under a roof and the cloud is over the place, wisps of gas come in through every opening
    -- the fan found: small puffs born at the opening that drift inwards, sink a little, swell and fade. How many
    -- depends on the cloud's strength outside. A sealed room has no openings and gets none.

    local WISP_LIFE = 4.5 -- seconds
    local WISP_RATE = 5 -- puffs a second through one opening at full strength
    local WISP_SPEED = 0.9 -- metres a second inwards
    local WISP_MAX = 160
    local wisps = {} -- { x, y, z, vx, vy, vz, born (ms), size, place (in the shader's noise) }
    local wispDue = 0

    local function draw(dt)
        local now = getTickCount()
        if #openings > 0 and ctx.active then
            local x, y, z = getElementPosition(localPlayer)
            local strength = ctx.gasAt(x, y, z)
            wispDue = wispDue + dt / 1000 * WISP_RATE * strength * #openings
            while wispDue >= 1 and #wisps < WISP_MAX do
                wispDue = wispDue - 1
                local o = openings[math.random(#openings)]
                local sx, sy = (math.random() - 0.5) * 0.9, (math.random() - 0.5) * 0.9
                wisps[#wisps + 1] = {
                    x = o.x + sx,
                    y = o.y + sy,
                    z = o.z - 0.3 + math.random() * 0.8,
                    vx = o.ix * WISP_SPEED * (0.6 + math.random() * 0.8) + sx * 0.2,
                    vy = o.iy * WISP_SPEED * (0.6 + math.random() * 0.8) + sy * 0.2,
                    vz = -0.12 - math.random() * 0.1,
                    born = now,
                    size = 0.7 + math.random() * 0.6,
                    place = math.random(0, 15),
                }
            end
            wispDue = math.min(wispDue, 2)
        end
        if #wisps == 0 then
            return
        end
        local step = dt / 1000
        local quad, BLOB = ctx.quad, ctx.BLOB
        for i = #wisps, 1, -1 do
            local w = wisps[i]
            local t = (now - w.born) / 1000 / WISP_LIFE
            if t >= 1 then
                table.remove(wisps, i)
            else
                w.x, w.y, w.z = w.x + w.vx * step, w.y + w.vy * step, w.z + w.vz * step
                local size = w.size * (1 + 2.6 * t)
                local alpha = 150 * math.min(1, t * 5) * (1 - t)
                quad(
                    w.x,
                    w.y,
                    w.z + size / 2,
                    w.x,
                    w.y,
                    w.z - size / 2,
                    size,
                    alpha,
                    1,
                    BLOB,
                    size * 0.3,
                    2,
                    w.place,
                    0
                )
            end
        end
    end

    return {
        openness = function()
            return openness
        end,
        busy = function()
            return #wisps > 0
        end,
        draw = draw,
    }
end
