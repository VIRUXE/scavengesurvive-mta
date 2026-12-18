-- The tutorial's fixed content (upstream core/player/tutorial.pwn) and the text clean-up. Pure: no MTA calls.
local M = {}

M.DIMENSION_BASE = 61000
M.DIMENSION_COUNT = 1000
M.TIP_MS = 20000
M.INTRO_MS = 25000
M.COMPLETE_MS = 6000 -- leave the completion message on its own before the extras tip
M.CHECK_MS = 1000
M.ROOM_RETRY_MS = 5000
M.VEHICLE_RETRY_MS = 10000 -- a Bobcat asked for and not there after this long is asked for again

-- The tutorial is complete when the Bobcat is repaired (the "a bit broken" band, vehicles HEALTH_CHUNK_3), refuelled
-- past what it started with, running, and driven at a walking pace or faster.
M.REPAIRED_HEALTH = 650
M.REFUELLED_LITRES = 1.0
M.DRIVEN_KMH = 5

-- The origin is at the centre of the floor. Match the inner dimensions in tools/build_tutorial_room.py.
M.ROOM = { x = 1080, y = 2130, z = 300, half = 30, height = 12 }
local room = M.ROOM
-- rz is set below, once the Bobcat's position is known: the newcomer starts facing it
M.SPAWN = { x = 1078.36194, y = 2139.40771, z = room.z + 0.8 }

-- upstream's kit: uname, position, random heading, data. Upstream laid the tools and wheels in a line right in front
-- of the Bobcat; here the bonnet opens with empty hands and F there would pick a tool up instead, so everything but
-- the Satchel lies 4 m further back (KIT_SHIFT_Y), out of the pickup radius of a player at the bonnet.
local KIT_SHIFT_Y = 4.0
M.ITEMS = {
    { uname = "Satchel", x = 1078.70325, y = 2132.96069, z = room.z },
    { uname = "Wrench", x = 1077.57263, y = 2125.35938 + KIT_SHIFT_Y, z = room.z, spin = true },
    { uname = "Spanner", x = 1078.7, y = 2125.35938 + KIT_SHIFT_Y, z = room.z, spin = true },
    { uname = "Screwdriver", x = 1076.52942, y = 2125.82959 + KIT_SHIFT_Y, z = room.z, spin = true },
    { uname = "Hammer", x = 1074.94214, y = 2126.51489 + KIT_SHIFT_Y, z = room.z, spin = true },
    { uname = "WheelLighttruck", x = 1073.59448, y = 2127.05786 + KIT_SHIFT_Y, z = room.z, spin = true },
    { uname = "WheelLighttruck", x = 1073.4965, y = 2125.6582 + KIT_SHIFT_Y, z = room.z, spin = true },
    -- a Petrol Can with 10 L: the Bobcat's tank starts all but empty. Keyed, as vehicles reads and writes a can's
    -- fill (data.amount); the Petrol Can holds only petrol (items/shared/logic/liquids.lua)
    { uname = "GasCan", x = 1071.55, y = 2124.92 + KIT_SHIFT_Y, z = room.z, spin = true, data = { amount = 10 } },
}

M.VEHICLE = {
    uname = "Bobcat",
    x = 1075.4344,
    y = 2121.3606,
    z = room.z + 0.94,
    rz = 355.6799,
    health = 321.9,
    maxStartFuel = 1.0, -- litres, a random amount up to this
    tires = { 0, 1, 1, 0 },
    loot = { "world_civilian", 5 },
}

-- The MTA heading (z rotation, degrees) that faces from one point towards another.
function M.headingTo(fromX, fromY, toX, toY)
    return (-math.deg(math.atan2(toX - fromX, toY - fromY))) % 360
end

M.SPAWN.rz = M.headingTo(M.SPAWN.x, M.SPAWN.y, M.VEHICLE.x, M.VEHICLE.y)

function M.inRoom(x, y, z)
    return math.abs(x - room.x) <= room.half
        and math.abs(y - room.y) <= room.half
        and z >= room.z - 0.25 -- leave room for the Bobcat's origin when it rests on a bare hub
        and z <= room.z + room.height
end

-- A random damage set as upstream's SetVehicleDamageData call: seven panels 0-3, four doors 0-4, four lights 0-1,
-- and the two flat tyres.
function M.damage(rng)
    local panels, doors, lights = {}, {}, {}
    for i = 1, 7 do
        panels[i] = rng(0, 3)
    end
    for i = 1, 4 do
        doors[i] = rng(0, 4)
        lights[i] = rng(0, 1)
    end
    return { panels = panels, doors = doors, lights = lights, tires = M.VEHICLE.tires }
end

-- Upstream's strings carry SA-MP codes: `~>~` (an arrow glyph) becomes ">>", `~n~` a line break and `#RRGGBB` goes.
-- They also name /exit (MTA's console takes that for "quit"; the tutorial cannot be left before it is completed), so a
-- sentence naming /exit is dropped; the goal replaces it.
function M.clean(text)
    text = tostring(text or "")
    text = text:gsub("~>~", ">>"):gsub("~n~", "\n"):gsub("#%x%x%x%x%x%x", "")
    text = text:gsub("%s*[^%.!]*/exit[^%.!]*[%.!]", "")
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- every wheel fitted and holding air (getVehicleWheelStates: 0 is fine, 1 flat, 2 missing)
function M.wheelsOk(wheels)
    for i = 1, 4 do
        if (wheels and wheels[i] or 0) ~= 0 then
            return false
        end
    end
    return true
end

-- true when the vehicle and its driver meet the completion conditions (see REPAIRED_HEALTH)
function M.completed(health, fuel, engineOn, kmh, wheels)
    return engineOn == true
        and M.wheelsOk(wheels)
        and (tonumber(health) or 0) >= M.REPAIRED_HEALTH
        and (tonumber(fuel) or 0) > M.REFUELLED_LITRES
        and (tonumber(kmh) or 0) >= M.DRIVEN_KMH
end

-- The steps the checklist shows, in the order a newcomer does them.
M.STEPS = { "BONNET", "ENGINE", "TYRES", "FUEL", "START", "DRIVE" }

-- The tool the engine needs at this health (vehicles' repairToolForHealth, for the bands the Bobcat passes through)
function M.engineTool(health)
    return (tonumber(health) or 0) < 450 and "Spanner" or "Screwdriver"
end

-- What a step asks of a player's hands: nil when the right item is held, else the hint that gets them there.
local function needTool(held, tool)
    if held == tool then
        return nil
    end
    return held and "PUT_DOWN" or "PICK_UP"
end

-- The first unfinished task, even when repairs were undone or completed out of order.
local function nextAction(snap)
    local held = snap.held
    local health = tonumber(snap.health) or 0
    -- 1: the bonnet (nothing left to open once the engine is mended)
    if not snap.bonnetOpen and health < M.REPAIRED_HEALTH then
        return 1, held and "BONNET_EMPTY" or "BONNET_OPEN"
    end
    -- 2: the engine
    if health < M.REPAIRED_HEALTH then
        local tool = M.engineTool(health)
        return 2, needTool(held, tool) or "ENGINE_FIX", tool
    end
    -- 3: the tyres
    if not M.wheelsOk(snap.wheels) then
        if snap.driver and snap.engineOn then
            return 3, "TYRES_ENGINE_OFF"
        end
        local missing = false
        for i = 1, 4 do
            missing = missing or (snap.wheels and snap.wheels[i]) == 2
        end
        if missing then
            -- Only an inflated wheel of the Bobcat's style counts. The client knows whether one
            -- already lies beside the hub, so it can direct the player to the spare or the wrench.
            if held == "WheelLighttruck" then
                return 3, "TYRES_PLACE", held
            elseif held == "Wrench" then
                return 3, "TYRES_FIT", "Wrench"
            elseif held then
                return 3, "TYRES_WRONG", "Wrench"
            end
            return 3, "TYRES_HUB", "Wrench"
        end
        return 3, needTool(held, "Wrench") or "TYRES_REMOVE", "Wrench"
    end
    -- 4: the tank
    if (tonumber(snap.fuel) or 0) <= M.REFUELLED_LITRES then
        return 4, needTool(held, "GasCan") or "FUEL_POUR", "GasCan"
    end
    -- 5: the ignition
    if not (snap.engineOn and snap.driver) then
        local screwdriver = "Screwdriver"
        local hotwired = snap.ignition == "hotwired"
        if not snap.engineOn and not hotwired and held ~= screwdriver then
            return 5, snap.seated and "START_EXIT_TOOL" or needTool(held, screwdriver), screwdriver
        end
        if not snap.driver then
            if snap.seated then
                return 5, "START_EXIT_SEAT"
            end
            return 5, held and held ~= screwdriver and "START_EMPTY" or "START_ENTER"
        end
        if hotwired then
            return 5, held == screwdriver and "START_TWIST_MENU" or "START_TWIST"
        end
        if snap.ignition == "forced" then
            return 5, "START_FORCED", screwdriver
        end
        return 5, "START_INTACT"
    end
    -- 6: the road
    return 6, "DRIVE"
end

-- Only the active repair has a counter. A bare hub still needs work, and removing a good wheel
-- must not give credit for fixing a flat one.
local function repairProgress(step, snap)
    if step == 2 then
        local start = M.VEHICLE.health
        local repaired = math.max(0, (tonumber(snap.health) or 0) - start)
        return math.floor(100 * repaired / (M.REPAIRED_HEALTH - start))
    elseif step == 3 then
        local fixed = 0
        for i = 1, 4 do
            if M.VEHICLE.tires[i] ~= 0 then
                fixed = fixed + 1
            end
            if (snap.wheels[i] or 0) ~= 0 then
                fixed = fixed - 1
            end
        end
        return math.max(0, fixed)
    end
end

-- Returns the current STEPS index, hint, optional tool and optional progress (engine repair
-- percent or tyres fixed). Sitting inside prevents all work on foot, even with the right tool.
function M.guide(snap)
    local step, hint, tool = nextAction(snap)
    if step <= 4 and snap.seated and hint ~= "TYRES_ENGINE_OFF" then
        hint, tool = "EXIT_REPAIR", nil
    elseif snap.stored and snap.stored[tool] then
        if hint == "PICK_UP" then
            hint = "STORED"
        elseif hint == "TYRES_HUB" then
            hint = "TYRES_STORED"
        end
    end
    return step, hint, tool, repairProgress(step, snap)
end

-- The key of the tip an item move earns: (from, to) as itemMoved reports them, containerKind the kind of the
-- container a held item went into ("inventory", "bag" or anything else).
function M.moveTipKey(from, to, containerKind)
    if from == "held" and to == "bag" then
        return "tutorial.hint.accessBag"
    elseif from == "held" and to == "world" then
        return "tutorial.hint.dropItem"
    elseif from == "held" and to == "container" then
        if containerKind == "inventory" then
            return "tutorial.hint.addedPockets"
        elseif containerKind == "bag" then
            return "tutorial.hint.addedBag"
        end
        return "tutorial.hint.addedContainer"
    end
    return nil
end

return M
