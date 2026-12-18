-- Vehicle logic: fuel drain, engine stall, repair tools, lock states, key matching and trailer hitches.
-- Pure logic: no MTA calls at file scope.
local M = {}

M.LOCK_OPEN = 0
M.LOCK_EXTERNAL = 1
M.LOCK_DEFAULT = 2

M.HEALTH_MIN = 250
M.HEALTH_CHUNK_1 = 300 -- wrecked, won't start
M.HEALTH_CHUNK_2 = 450 -- broken, screwdriver / stall chance
M.HEALTH_CHUNK_3 = 650 -- a bit broken, hammer
M.HEALTH_CHUNK_4 = 800 -- slightly broken, ratchet
M.HEALTH_MAX = 990 -- maximum field repair health

-- Calculate angle relative to vehicle heading.
-- 0 deg = front, 90 deg = passenger/right, 180 deg = rear/trunk, 270 deg = driver/left.
function M.angleToVehicle(px, py, vx, vy, vrz)
    local rad = math.rad(vrz or 0)
    local sinR, cosR = math.sin(rad), math.cos(rad)
    local dx, dy = px - vx, py - vy
    local localX = dx * cosR + dy * sinR
    local localY = -dx * sinR + dy * cosR
    local angle = math.deg(math.atan2(localX, localY))
    if angle < 0 then
        angle = angle + 360
    end
    return angle
end

function M.isFront(angle)
    return angle < 25 or angle > 335
end

function M.isRear(angle)
    return angle > 155 and angle < 205
end

-- Engine covers. A car's engine sits under its bonnet (door 0). An aircraft has no bonnet. The Maverick's engine
-- sits under a cowl: two panels on the hump behind the rotor mast (frames cowl_l and cowl_r of files/maverick.dff,
-- built by tools/build_maverick_cowl.py). Each panel turns about its frame's Y (the ridge) by side * openDeg. It is
-- reached from beside the hump, within reach of (x, y) in the vehicle's frame. The other aircraft have no cover yet:
-- their engine is reached at the nose and is never shut.
M.COWLS = {
    [487] = { frames = { cowl_l = 1, cowl_r = -1 }, openDeg = 90, x = 0, y = -0.72, reach = 2.2 },
}

-- Models with a serviceable engine bay whose bonnet (door 0) never opens on a client: no bonnet component, so
-- setVehicleDoorOpenRatio(v, 0, 1) reads back 0 once streamed in (client scan of every car model, 2026-11-28).
local NO_BONNET = {
    [406] = true, -- Dumper
    [407] = true, -- Firetruck
    [431] = true, -- Bus
    [432] = true, -- Rhino
    [434] = true, -- Hotknife
    [437] = true, -- Coach
    [444] = true, -- Monster
    [483] = true, -- Camper
    [532] = true, -- Combine Harvester
    [541] = true, -- Bullet
    [544] = true, -- Firetruck LA
    [556] = true, -- Monster A
    [573] = true, -- Duneride
    [574] = true, -- Sweeper
    [578] = true, -- DFT-30, Steamroller, APC-30
    [583] = true, -- Tug
    [588] = true, -- Hotdog
    [601] = true, -- S.W.A.T.
}

-- "bonnet", "cowl", or nil for an engine with nothing over it (vt.category: the vehicle type's)
function M.engineCover(model, category)
    if M.COWLS[model] then
        return "cowl"
    end
    if NO_BONNET[model] or category == "helicopter" or category == "plane" then
        return nil
    end
    return "bonnet"
end

-- Engine access uses the Rhino's rear deck, a cowl's service area, or the front cone.
function M.atEngine(model, px, py, vx, vy, vrz)
    local cowl = M.COWLS[model]
    if not cowl and model ~= 432 then
        return M.isFront(M.angleToVehicle(px, py, vx, vy, vrz))
    end
    local rad = math.rad(vrz or 0)
    local sinR, cosR = math.sin(rad), math.cos(rad)
    local dx, dy = px - vx, py - vy
    local lx, ly = dx * cosR + dy * sinR, -dx * sinR + dy * cosR
    if model == 432 then
        -- The Rhino's engine is behind the turret. Service it from either rear flank.
        return math.abs(lx) <= 3.5 and ly >= -5 and ly <= -1.5
    end
    return (lx - cowl.x) ^ 2 + (ly - cowl.y) ^ 2 <= cowl.reach ^ 2
end

-- Ped heading uses the same rotation as vehicles: forward is (-sin(rz), cos(rz)).
function M.facingVehicle(px, py, prz, vx, vy)
    local dx, dy = vx - px, vy - py
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance < 0.001 then
        return false
    end
    local heading = math.rad(prz)
    return (-math.sin(heading) * dx + math.cos(heading) * dy) / distance >= math.cos(math.rad(45))
end

-- Refuelling happens only at the fuel cap: the player stands within FUEL_CAP_REACH of it (flat distance), faces it
-- within FUEL_CAP_FACE_DEG and (client only: the server has no camera) looks at it within FUEL_CAP_LOOK_DEG. The cap is
-- the model's gas_cap dummy, which only a client can read, so the client sends its offset in the vehicle's frame and
-- the server checks the stand and the facing again on every pour tick, with the HOLD slack for sync lag.
M.FUEL_CAP_REACH, M.FUEL_CAP_FACE_DEG, M.FUEL_CAP_LOOK_DEG = 1.4, 45, 35
M.FUEL_CAP_HOLD_REACH, M.FUEL_CAP_HOLD_FACE_DEG, M.FUEL_CAP_HOLD_LOOK_DEG = 1.9, 70, 50
M.FUEL_CAP_HEIGHT = 1.8 -- the cap is at most this far above or below the player's centre

-- The fuel a vehicle's tank takes, by the model of its type: turbine aircraft burn jet fuel and refuse petrol (a
-- Petrol Can at the cap); everything else, piston aircraft (Sparrow, Rustler, Skimmer, Beagle, Cropduster,
-- Stuntplane, Nevada, Dodo) included, takes petrol. Where jet fuel comes from is still to be designed: a jet fuel
-- item hooks in here, by asking fuelKind.
M.FUEL_KIND_BY_MODEL = {
    [417] = "jet", -- Leviathan
    [425] = "jet", -- Hunter
    [447] = "jet", -- Seasparrow
    [487] = "jet", -- Maverick
    [488] = "jet", -- News Chopper
    [497] = "jet", -- Police Maverick
    [519] = "jet", -- Shamal
    [520] = "jet", -- Hydra
    [563] = "jet", -- Raindance
    [577] = "jet", -- AT-400
    [592] = "jet", -- Andromada
}

-- "jet" or "petrol" for a vehicle model (the type's model, baseModel on a client).
function M.fuelKind(model)
    return M.FUEL_KIND_BY_MODEL[tonumber(model)] or "petrol"
end

-- Where the model's own cap (the "petrolcap" frame, MTA's gas_cap dummy) is out of a player's way, or the model has
-- none and the client's fallback (the left edge of the collision box, so a wingtip on a plane) is no place to stand,
-- the cap is a fixed point in the vehicle's frame (x right, y forward, z up), on the left, where players look first.
-- Aircraft use a service point on the fuselage (a piston plane's behind or ahead of the wing, where a person fits);
-- the cars were rear-centre caps behind the number plate, which nobody finds (the Voodoo, 2026-12-12).
local FIXED_FUEL_CAP_OFFSETS = {
    -- cars whose cap sits in the middle of the tail, now on the left rear quarter
    [412] = { -1.05, -2.7, 0.0 }, -- Voodoo
    [466] = { -1.1, -2.3, 0.0 }, -- Glendale
    [604] = { -1.1, -2.3, 0.0 }, -- Glendale Beater
    [567] = { -1.05, -2.3, -0.1 }, -- Savanna
    [575] = { -1.0, -2.2, 0.0 }, -- Broadway
    [576] = { -1.0, -2.4, -0.05 }, -- Tornado
    [545] = { -1.0, -1.9, 0.0 }, -- Hustler
    -- BF Injection: off its centre line, which a 2.4 m wide buggy leaves 1.7 m from anyone at its side
    [424] = { -0.85, 1.08, 0.43 },
    -- Monster B: its own cap sits on the right, high over the rear wheel, out of reach on foot (WinFast, 2026-12-18);
    -- now on the left rear corner of the bed, behind the wheel
    [557] = { -1.2, -3.0, 0.3 },
    -- turbine aircraft
    [425] = { -1.15, -0.65, -0.7 }, -- Hunter, below the left weapons pylon
    [519] = { -1.15, 3.7, -0.65 }, -- Shamal, forward of the wing
    [520] = { -1.1, 2.5, -0.35 }, -- Hydra
    [577] = { -3.1, 14.0, 0.5 }, -- AT-400, front fuselage, left side
    [592] = { -1.9, 10.0, -0.3 }, -- Andromada, front fuselage, left side
    -- piston aircraft (no cap in the model; the fallback would put it on a wingtip)
    [476] = { -0.5, 2.0, -0.1 }, -- Rustler, left side of the cowl
    [513] = { -0.5, 1.2, 0.0 }, -- Stuntplane, cowl ahead of the wing
    [512] = { -0.5, 1.9, -0.08 }, -- Cropduster, left side of the cowl
    [511] = { -0.95, 1.2, -0.3 }, -- Beagle, left side of the fuselage
    [460] = { -0.8, -0.8, 0.0 }, -- Skimmer, behind the left door
    [593] = { -0.8, -0.3, 0.0 }, -- Dodo, behind the left door
    [553] = { -1.45, -1.5, -0.4 }, -- Nevada, left side of the fuselage
}

function M.fixedFuelCapOffset(model)
    local off = FIXED_FUEL_CAP_OFFSETS[model]
    if off then
        return off[1], off[2], off[3]
    end
end

-- A cap offset as sent by a client: three finite numbers inside a vehicle's extent, or nil.
function M.fuelCapOffset(lx, ly, lz)
    lx, ly, lz = tonumber(lx), tonumber(ly), tonumber(lz)
    if not lx or not ly or not lz or lx ~= lx or ly ~= ly or lz ~= lz then
        return nil
    end
    if math.abs(lx) > 3 or math.abs(ly) > 8 or math.abs(lz) > 3 then
        return nil
    end
    return lx, ly, lz
end

-- A point in an element's frame to world coordinates (m = getElementMatrix).
function M.toWorld(m, lx, ly, lz)
    return lx * m[1][1] + ly * m[2][1] + lz * m[3][1] + m[4][1],
        lx * m[1][2] + ly * m[2][2] + lz * m[3][2] + m[4][2],
        lx * m[1][3] + ly * m[2][3] + lz * m[3][3] + m[4][3]
end

-- The ped at (px, py, pz) with heading prz is at the point (cx, cy, cz) and faces it.
function M.atFuelCap(px, py, pz, prz, cx, cy, cz, reach, faceDeg)
    local dx, dy = cx - px, cy - py
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance > reach or math.abs(cz - pz) > M.FUEL_CAP_HEIGHT then
        return false
    end
    if distance < 0.15 then -- standing on top of it: any heading reaches it
        return true
    end
    local heading = math.rad(prz)
    return (-math.sin(heading) * dx + math.cos(heading) * dy) / distance >= math.cos(math.rad(faceDeg))
end

-- The camera at (camX, camY, camZ) looking at (lookX, lookY, lookZ) has the point (cx, cy, cz) within lookDeg.
function M.lookingAt(camX, camY, camZ, lookX, lookY, lookZ, cx, cy, cz, lookDeg)
    local fx, fy, fz = lookX - camX, lookY - camY, lookZ - camZ
    local tx, ty, tz = cx - camX, cy - camY, cz - camZ
    local fl = math.sqrt(fx * fx + fy * fy + fz * fz)
    local tl = math.sqrt(tx * tx + ty * ty + tz * tz)
    if fl < 0.001 or tl < 0.001 then
        return false
    end
    return (fx * tx + fy * ty + fz * tz) / (fl * tl) >= math.cos(math.rad(lookDeg))
end

function M.isDriverSide(angle)
    return angle > 225 and angle < 315
end

-- MTA wheel states are ordered front-left, rear-left, front-right, rear-right.
-- Pick the damaged wheel nearest the player in the vehicle's local XY plane.
function M.nearestDamagedWheel(x, y, tires)
    if type(tires) ~= "table" or #tires ~= 4 then
        return nil
    end
    local positions = { { -1, 1 }, { -1, -1 }, { 1, 1 }, { 1, -1 } }
    local best, bestDistance
    for i, state in ipairs(tires) do
        if state ~= 0 then
            local dx, dy = x - positions[i][1], y - positions[i][2]
            local distance = dx * dx + dy * dy
            if not bestDistance or distance < bestDistance then
                best, bestDistance = i, distance
            end
        end
    end
    return best
end

-- Server-side reach for roadside interaction, from the vehicle's centre. The client asks within 5.5 m (hud keys.lua);
-- the slack covers latency and position sync, a little more on longer vehicles.
local REACH = { small = 6.5, medium = 7.0, large = 8.0 }

function M.maxReachDistance(size)
    return REACH[size] or REACH.medium
end

-- Upstream: fuel -= ((fuelcons / 100) * (((speed / 60) / 60) / 10) + 0.0001) per tick, and its tick is
-- PlayerUpdateFast's 100 ms (the / 10 turns a second's distance into a tick's): ten of them a second. That makes
-- fuelcons litres per 100 km plus 3.6 l an hour for a running engine; taken once a second it burnt a tenth of that.
M.FUEL_TICKS_PER_SECOND = 10
function M.fuelDrain(fuel, consumptionRate, speedKmh, dtSeconds)
    if (fuel or 0) <= 0 then
        return 0
    end
    local dt = dtSeconds or 1
    local rate = consumptionRate or 15
    local speed = speedKmh or 0
    local speedDrain = (rate / 100) * (speed / 36000)
    local drain = (speedDrain + 0.0001) * M.FUEL_TICKS_PER_SECOND * dt
    return math.max(0, (fuel or 0) - drain)
end

function M.canStartEngine(health, fuel, noEngine, maxFuel)
    if noEngine or (maxFuel or 0) <= 0 then
        return true
    end
    if (health or 0) < M.HEALTH_CHUNK_1 then
        return false, "DAMAGED"
    end
    if (fuel or 0) <= 0 then
        return false, "NO_FUEL"
    end
    return true
end

-- Low-health engine stall check: between 300 and 450 HP at speed > 30 km/h
function M.checkStall(health, speedKmh, rng)
    local h = health or 1000
    if h <= M.HEALTH_CHUNK_1 then
        return true
    end
    if h <= M.HEALTH_CHUNK_2 and (speedKmh or 0) > 30 then
        local chance = 20 - ((h - M.HEALTH_CHUNK_1) / 7.5) -- chance from 20% down to 0% at 450
        if (rng or math.random)() * 100 < chance then
            return true
        end
    end
    return false
end

-- Required tool for repairing bonnet at current health
function M.repairToolForHealth(health)
    local h = health or 1000
    if h < M.HEALTH_CHUNK_2 then
        return "Spanner"
    elseif h < M.HEALTH_CHUNK_3 then
        return "Screwdriver"
    elseif h < M.HEALTH_CHUNK_4 then
        return "Hammer"
    elseif h < M.HEALTH_MAX then
        return "Ratchet"
    end
    return nil -- fully repaired
end

-- Help tip for a driver getting in (upstream key-actions.pwn _ShowRepairTip). Derived from repairToolForHealth so the
-- tip always names the tool that works at this health; nil when no tool would do anything (including the 990 cap).
local REPAIR_TIP_KEYS = {
    Spanner = "vehicles.repair.veryBroken",
    Screwdriver = "vehicles.repair.broken",
    Hammer = "vehicles.repair.bitBroken",
    Ratchet = "vehicles.repair.slightlyBroken",
}

function M.repairTipKey(health)
    local tool = M.repairToolForHealth(health)
    return tool and REPAIR_TIP_KEYS[tool]
end

-- What is left of a door lock (vehicles.lock_grade): forced with a Screwdriver it never locks or takes a key again.
M.GRADE_BUSTED = 0
M.GRADE_FACTORY = 1
M.GRADE_KIT = 3
M.PICK_TOOLS = { LockpickKit = true, LockBreaker = true }

-- The tumbler a lock is (lockpick/shared/logic/tumbler.lua TIERS): the factory lock, a padlock on a chain, a
-- Locksmith Kit's lock.
function M.lockTier(lockState, doorless)
    if doorless then
        return 2
    end
    return lockState == M.LOCK_EXTERNAL and 3 or 1
end

-- A Manual or Electronic Lock Pick Kit opens a lock and leaves it whole; a keypad only yields to the Electronic one.
function M.canPickLock(lockState, itemUname, hasKeypad)
    if not M.PICK_TOOLS[itemUname] then
        return false, "NEED_TOOL"
    end
    if lockState == M.LOCK_OPEN then
        return false, "NOT_LOCKED"
    end
    if hasKeypad and itemUname ~= "LockBreaker" then
        return false, "LOCKPICKKEYPAD"
    end
    return true
end

-- A Screwdriver forces a door lock or the trunk's, each on its own, and that is the end of that lock. A keypad and a chain's padlock have nothing
-- for it to turn.
function M.canBustLock(lockState, itemUname, hasKeypad, doorless)
    if itemUname ~= "Screwdriver" then
        return false, "NEED_TOOL"
    end
    if lockState == M.LOCK_OPEN then
        return false, "NOT_LOCKED"
    end
    if hasKeypad or doorless then
        return false, "LOCKBUSTNO"
    end
    return true
end

-- how stubborn a lock is to a Screwdriver (lockpick/shared/logic/force.lua levels): a Locksmith Kit's lock more
-- than the factory one
function M.bustLevel(lockState)
    return lockState == M.LOCK_EXTERNAL and 3 or 1
end

-- GTA SA models with no doors (RC toys left out), checked against gta3.img (no door_*_ok atomic in the dff): bicycles,
-- motorbikes, the quad, boats, the hovercraft and the open cars and utility vehicles. A Lock and Chain locks these,
-- a Locksmith Kit everything else.
M.DOORLESS_MODELS = {
    [481] = true, -- BMX
    [509] = true, -- Bike
    [510] = true, -- Mountain Bike
    [448] = true, -- Pizzaboy
    [461] = true, -- PCJ-600
    [462] = true, -- Faggio
    [463] = true, -- Freeway
    [468] = true, -- Sanchez
    [521] = true, -- FCR-900
    [522] = true, -- NRG-500
    [523] = true, -- HPV1000
    [581] = true, -- BF-400
    [586] = true, -- Wayfarer
    [471] = true, -- Quad
    [430] = true, -- Predator
    [446] = true, -- Squalo
    [452] = true, -- Speeder
    [453] = true, -- Reefer
    [454] = true, -- Tropic
    [472] = true, -- Coastguard
    [473] = true, -- Dinghy
    [484] = true, -- Marquis
    [493] = true, -- Jetmax
    [595] = true, -- Launch
    [539] = true, -- Vortex
    [424] = true, -- BF Injection
    [457] = true, -- Caddy
    [485] = true, -- Baggage
    [486] = true, -- Dozer
    [530] = true, -- Forklift
    [531] = true, -- Tractor
    [568] = true, -- Bandito
    [571] = true, -- Kart
    [572] = true, -- Mower
}

-- Side doors (MTA 2 front left, 3 front right, 4 rear left, 5 rear right) of the models that lack some, read from
-- gta3.img (the door_*_ok atomics in each dff, 2026-11-28). Every other model has all four, or none (DOORLESS_MODELS).
-- A door the model lacks still carries a state (spawn damage rolls all four), so nothing reads it as a missing door.
local SIDE_DOORS = {
    [401] = { 2, 3 }, -- Bravura
    [402] = { 2, 3 }, -- Buffalo
    [403] = { 2, 3 }, -- Linerunner
    [406] = { 2 }, -- Dumper
    [407] = { 2, 3 }, -- Firetruck
    [408] = { 2, 3 }, -- Trashmaster
    [410] = { 2, 3 }, -- Manana
    [411] = { 2, 3 }, -- Infernus
    [412] = { 2, 3 }, -- Voodoo
    [414] = { 2, 3 }, -- Mule
    [415] = { 2, 3 }, -- Cheetah
    [417] = { 2, 3 }, -- Leviathan
    [419] = { 2, 3 }, -- Esperanto
    [422] = { 2, 3 }, -- Bobcat
    [423] = { 2, 3 }, -- Mr Whoopee
    [425] = { 2 }, -- Hunter
    [429] = { 2, 3 }, -- Banshee
    [431] = { 2, 3 }, -- Bus
    [432] = { 2 }, -- Rhino
    [433] = { 2, 3 }, -- Barracks
    [434] = { 2, 3 }, -- Hotknife
    [436] = { 2, 3 }, -- Previon
    [437] = { 2, 3 }, -- Coach
    [439] = { 2, 3 }, -- Stallion
    [442] = { 2, 3 }, -- Romero
    [443] = { 2, 3 }, -- Packer
    [444] = { 2, 3 }, -- Monster
    [447] = { 2, 3 }, -- Seasparrow
    [449] = { 2, 3 }, -- tram
    [451] = { 2, 3 }, -- Turismo
    [455] = { 2, 3 }, -- Flatbed
    [456] = { 2, 3 }, -- Yankee
    [469] = { 2, 3 }, -- Sparrow
    [474] = { 2, 3 }, -- Hermes
    [475] = { 2, 3 }, -- Sabre
    [476] = { 2 }, -- Rustler
    [477] = { 2, 3 }, -- ZR-350
    [478] = { 2, 3 }, -- Walton
    [480] = { 2, 3 }, -- Comet
    [483] = { 2, 3, 4 }, -- Camper
    [488] = { 2, 3 }, -- News Chopper
    [489] = { 2, 3 }, -- Rancher
    [491] = { 2, 3 }, -- Virgo
    [494] = { 2, 3 }, -- Hotring Racer
    [495] = { 2, 3 }, -- Sandking
    [496] = { 2, 3 }, -- Blista Compact
    [499] = { 2, 3 }, -- Benson
    [500] = { 2, 3 }, -- Mesa
    [502] = { 2, 3 }, -- Hotring Racer A
    [503] = { 2, 3 }, -- Hotring Racer B
    [505] = { 2, 3 }, -- Rancher Lure
    [506] = { 2, 3 }, -- Super GT
    [508] = { 2, 3, 5 }, -- Journey
    [511] = { 2, 3 }, -- Beagle
    [512] = { 2 }, -- Cropduster
    [513] = { 2 }, -- Stuntplane
    [514] = { 2, 3 }, -- Petrol
    [515] = { 2, 3 }, -- Roadpain
    [517] = { 2, 3 }, -- Majestic
    [518] = { 2, 3 }, -- Buccaneer
    [519] = { 2 }, -- Shamal
    [520] = { 2 }, -- Hydra
    [524] = { 2, 3 }, -- Cement Truck
    [525] = { 2, 3 }, -- Tow Truck
    [526] = { 2, 3 }, -- Fortune
    [527] = { 2, 3 }, -- Cadrona
    [528] = { 2, 3 }, -- FBI Truck
    [532] = { 2 }, -- Combine
    [533] = { 2, 3 }, -- Feltzer
    [534] = { 2, 3 }, -- Remington
    [535] = { 2, 3 }, -- Slamvan
    [536] = { 2, 3 }, -- Blade
    [537] = { 2, 3 }, -- freight
    [538] = { 2, 3 }, -- streak
    [541] = { 2, 3 }, -- Bullet
    [542] = { 2, 3 }, -- Clover
    [543] = { 2, 3 }, -- Sadler
    [544] = { 2, 3 }, -- Firetruck LA
    [545] = { 2, 3 }, -- Hustler
    [549] = { 2, 3 }, -- Tampa
    [552] = { 2, 3 }, -- Utility
    [553] = { 2 }, -- Nevada
    [554] = { 2, 3 }, -- Yosemite
    [555] = { 2, 3 }, -- Windsor
    [556] = { 2, 3 }, -- Monster A
    [557] = { 2, 3 }, -- Monster B
    [558] = { 2, 3 }, -- Uranus
    [559] = { 2, 3 }, -- Jester
    [562] = { 2, 3 }, -- Elegy
    [563] = { 2, 3 }, -- Raindance
    [565] = { 2, 3 }, -- Flash
    [570] = { 2, 3 }, -- streakc
    [573] = { 2, 3 }, -- Duneride
    [574] = { 2, 3 }, -- Sweeper
    [575] = { 2, 3 }, -- Broadway
    [576] = { 2, 3 }, -- Tornado
    [577] = { 2, 3 }, -- AT-400
    [578] = { 2, 3 }, -- DFT-30
    [583] = { 2, 3 }, -- Tug
    [587] = { 2, 3 }, -- Euros
    [588] = { 2, 3 }, -- Hotdog
    [589] = { 2, 3 }, -- Club
    [590] = { 2, 3 }, -- freibox
    [592] = { 2, 3 }, -- Andromada
    [593] = { 2, 3 }, -- Dodo
    [599] = { 2, 3 }, -- Ranger
    [600] = { 2, 3 }, -- Picador
    [601] = { 2, 3 }, -- S.W.A.T.
    [602] = { 2, 3 }, -- Alpha
    [603] = { 3 }, -- Phoenix
    [605] = { 2, 3 }, -- Sadler Damaged
}
local ALL_SIDE_DOORS = { 2, 3, 4, 5 }

-- the MTA door ids of the model's side doors
function M.sideDoors(model)
    return SIDE_DOORS[model] or ALL_SIDE_DOORS
end

-- The models with a boot lid (MTA door 1), read from gta3.img (the boot_ok atomic in each dff, 2026-12-01). Only on
-- these does a missing lid open the trunk; others keep their trunk behind the lock (a bus's side lockers, the
-- Infernus's frunk, a box van's back doors).
local BOOT_LIDS = {
    [400] = true, -- Landstal
    [401] = true, -- Bravura
    [402] = true, -- Buffalo
    [404] = true, -- Peren
    [405] = true, -- Sentinel
    [409] = true, -- Stretch
    [410] = true, -- Manana
    [412] = true, -- Voodoo
    [414] = true, -- Mule
    [415] = true, -- Cheetah
    [418] = true, -- Moonbeam
    [419] = true, -- Esperanto
    [420] = true, -- Taxi
    [421] = true, -- Washing
    [422] = true, -- Bobcat
    [426] = true, -- Premier
    [429] = true, -- Banshee
    [434] = true, -- Hotknife
    [436] = true, -- Previon
    [438] = true, -- Cabbie
    [439] = true, -- Stallion
    [442] = true, -- Romero
    [445] = true, -- Admiral
    [456] = true, -- Yankee
    [458] = true, -- Solair
    [466] = true, -- Glendale
    [467] = true, -- Oceanic
    [470] = true, -- Patriot
    [474] = true, -- Hermes
    [475] = true, -- Sabre
    [478] = true, -- Walton
    [479] = true, -- Regina
    [480] = true, -- Comet
    [483] = true, -- Camper
    [489] = true, -- Rancher
    [490] = true, -- Fbiranch
    [491] = true, -- Virgo
    [492] = true, -- Greenwoo
    [495] = true, -- Sandking
    [496] = true, -- Blista Compact
    [499] = true, -- Benson
    [500] = true, -- Mesa
    [504] = true, -- Bloodra
    [505] = true, -- Rancher Lure
    [506] = true, -- Super GT
    [507] = true, -- Elegant
    [516] = true, -- Nebula
    [517] = true, -- Majestic
    [518] = true, -- Buccaneer
    [526] = true, -- Fortune
    [527] = true, -- Cadrona
    [529] = true, -- Willard
    [533] = true, -- Feltzer
    [534] = true, -- Remington
    [536] = true, -- Blade
    [540] = true, -- Vincent
    [541] = true, -- Bullet
    [542] = true, -- Clover
    [543] = true, -- Sadler
    [545] = true, -- Hustler
    [546] = true, -- Intruder
    [547] = true, -- Primo
    [549] = true, -- Tampa
    [550] = true, -- Sunrise
    [551] = true, -- Merit
    [552] = true, -- Utility
    [554] = true, -- Yosemite
    [555] = true, -- Windsor
    [558] = true, -- Uranus
    [559] = true, -- Jester
    [560] = true, -- Sultan
    [561] = true, -- Stratum
    [562] = true, -- Elegy
    [565] = true, -- Flash
    [566] = true, -- Tahoma
    [567] = true, -- Savanna
    [575] = true, -- Broadway
    [576] = true, -- Tornado
    [579] = true, -- Huntley
    [580] = true, -- Stafford
    [587] = true, -- Euros
    [588] = true, -- Hotdog
    [589] = true, -- Club
    [596] = true, -- Police_La
    [597] = true, -- Police_Sf
    [598] = true, -- Police_Vg
    [599] = true, -- Ranger
    [600] = true, -- Picador
    [602] = true, -- Alpha
    [603] = true, -- Phoenix
    [604] = true, -- Glendale
    [605] = true, -- Sadler Damaged
}

function M.hasBootLid(model)
    return BOOT_LIDS[model] == true
end

-- a vehicle type flagged not lockable upstream, or a doorless model
function M.isDoorless(model, notLockable)
    return notLockable == true or M.DOORLESS_MODELS[model] == true
end

-- a Lock and Chain's lock code (data either JSON shape): its padlock's, the code that padlock's key is cut to; nil
-- for one made before padlocks had keys
function M.lockCode(data)
    local t = type(data) == "table" and (type(data[1]) == "table" and data[1] or data) or {}
    local code = tonumber(t.code)
    return code and code ~= 0 and code or nil
end

-- a Combination Lock and Chain's code, its padlock's four digits ("0427"), or nil
function M.lockCombo(data)
    local t = type(data) == "table" and (type(data[1]) == "table" and data[1] or data) or {}
    local combo = t.combo ~= nil and tostring(t.combo) or ""
    return combo:match("^%d%d%d%d$")
end

-- upstream locksmith.pwn: the Locksmith Kit refuses doorless vehicles; the Lock and Chain (WheelLock) is the lock
-- for them, and the port keeps it to them (upstream let it lock cars too). Upstream cut the Lock and Chain with the
-- kit; here its padlock is keyed before it goes on the chain, so a lock without a code has no key to open it.
function M.canCraftKey(lockState, itemUname, doorless, currentKeyCode, lockCut, lockGrade)
    if itemUname == "LocksmithKit" then
        if doorless then
            return false, "LOCKNODOORS"
        end
    elseif itemUname == "WheelLock" or itemUname == "ComboLockChain" then
        if not doorless then
            return false, "LOCKCHNDOOR"
        end
        if not lockCut then
            return false, "LOCKCHNOKEY"
        end
    else
        return false, "NEED_TOOL"
    end
    if lockGrade == M.GRADE_BUSTED then
        return false, "LOCKBUSTED"
    end
    if (currentKeyCode or 0) ~= 0 or lockState == M.LOCK_EXTERNAL then
        return false, "LOCKALREADY"
    end
    return true
end

function M.canUseKey(keyData, vehicleKeyCode)
    if not vehicleKeyCode or vehicleKeyCode == 0 then
        return false, "LOCKVNOLOCK"
    end
    local code = type(keyData) == "table" and keyData.code or tonumber(keyData)
    if not code or code == 0 then
        return false, "LOCKKEYNCUT"
    end
    if code ~= vehicleKeyCode then
        return false, "LOCKKEYNFIT"
    end
    return true
end

-- The hitch a vehicle tows with: its type's own (trailerHitch, "small" or "large"), else the "small" one a fitted Tow
-- Bar gives it (vehicles.towbar), else nil. A type with a hitch of its own that also takes a Tow Bar (towbarFits:
-- the Yosemite Dually, a pickup with a fifth wheel) has "both" with one fitted.
function M.hitchOf(vehicleType, towbar)
    if not vehicleType then
        return nil
    end
    if towbar and vehicleType.trailerHitch and vehicleType.trailerHitch ~= "small" then
        return "both"
    end
    return vehicleType.trailerHitch or (towbar and "small") or nil
end

-- The trailers a stock hitch is limited to (type unames, as GTA's own towers: the Utility its Trailer, the Tug and the
-- Baggage the baggage carts, the Tractor the Airstream), nil for the large hitches and a fitted Tow Bar (any trailer of
-- its size).
function M.hitchTrailers(vehicleType, towbar)
    if not vehicleType or towbar then
        return nil
    end
    return vehicleType.hitchTrailers
end

-- A Tow Bar fits the rear of a wheeled car or truck that came without a hitch (no bikes, boats or aircraft, no
-- trailers, and no type that hitches already, unless its type says so: towbarFits).
function M.canFitTowbar(vehicleType)
    if not vehicleType or vehicleType.trailer or (vehicleType.trailerHitch and not vehicleType.towbarFits) then
        return false
    end
    return vehicleType.category == "car" or vehicleType.category == "truck"
end

-- `hitch`: the truck's hitch, M.hitchOf of its type and tow bar; `only`: M.hitchTrailers of them
function M.canAttachTrailer(hitch, trailerType, distance, maxDist, only)
    if not hitch or not trailerType then
        return false
    end
    if not trailerType.trailer then
        return false
    end
    if only then
        local listed = false
        for _, uname in ipairs(only) do
            listed = listed or uname == trailerType.uname
        end
        if not listed then
            return false
        end
    end
    if hitch ~= "both" and hitch ~= trailerType.size then
        return false
    end
    if distance and maxDist and distance > maxDist then
        return false
    end
    return true
end

-- Model lengths (bounding box along Y, metres) of the hitch vehicles and trailers: the server has no model sizes,
-- upstream read them from GetVehicleModelInfo(VEHICLE_MODEL_INFO_SIZE).
M.MODEL_LENGTH = {
    [403] = 9.00,
    [405] = 5.65,
    [422] = 5.25,
    [470] = 5.18,
    [479] = 5.69,
    [496] = 4.67,
    [500] = 4.67,
    [542] = 6.04,
    [549] = 5.49,
    [554] = 5.85,
    [579] = 5.71,
    [591] = 10.65,
    [610] = 7.56, -- the towable Airstream (airstream_trailer)
    [611] = 2.58,
}

-- A walk-in door (vehicle types with door = true, WALK_INS): one of the vehicle's doors, which the interact key opens
-- within DOOR_REACH of its hinge component (client) and the server accepts within DOOR_SERVER_REACH of the vehicle's
-- centre (it has no component positions).
M.DOOR_REACH = 1.8
M.DOOR_SERVER_REACH = 6.0
-- Vehicles whose front-left door is a walk-in door the same key works, without the trailer's lock, keypad, armour or
-- cargo rules (a type flagged door = true gets all of those, and loses its trunk): the Marquis's cabin door
-- (marquis_cabin).
M.CABIN_DOOR_MODELS = { [484] = true }
-- A boat's door ratio is not synced to clients, so the cabin door's state is element data (0 shut, 1 open) that
-- marquis_cabin turns into a swing of the leaf on every client.
M.CABIN_DOOR_DATA = "vehicles.cabinDoor"
-- the hinge frame of that door in the model (tools/marquis_cabin/cabin.py): not the standard door_lf_dummy, which the game
-- resets on a boat every frame
M.CABIN_DOOR_COMPONENT = "cabin_door"

-- Each walk-in vehicle type's door: which of its doors it is (setVehicleDoorOpenRatio), the frame its hinge is
-- (component, client), the hinge in the vehicle's frame (the server has no component positions; a lock tool or key
-- works within DOOR_LOCK_REACH of it, in the XY plane, inside or outside) and the room behind it (what it carries
-- while it moves, and where its locked door still opens from: |x| <= x, y0..y1, z0..z1 in the vehicle's frame, a
-- little margin for things lying against the walls).
-- The towable Airstream's is its front-left door (airstream_trailer/towable.lua `door`): walls at x +-1.06, the end
-- sections reach y -2.6 and 3.95, the floor is z -0.45 and the ceiling 1.8. The Bobcat Camper's is its rear door, the
-- truck's rear-right (tools/build_bobcat_camper.py DOOR): the room is y -2.87 to -0.51, floor -0.22, ceiling 2.0.
-- `reach`, when set, is where the door is reached from instead of its hinge (both client and server): the middle of
-- the camper's doorway, as its hinge is on the far edge of a door met head on.
M.WALK_INS = {
    Airstream = {
        door = 2,
        component = "door_lf_dummy",
        hinge = { x = -1.149, y = 1.460 },
        room = { x = 1.15, y0 = -2.7, y1 = 4.05, z0 = -0.6, z1 = 1.9 },
    },
    BobcatCamper = {
        door = 5,
        component = "door_rr_dummy",
        hinge = { x = 0.80, y = -2.92 },
        reach = { x = 0.41, y = -2.95, z = 0.55 },
        room = { x = 1.10, y0 = -2.97, y1 = -0.41, z0 = -0.35, z1 = 2.1 },
    },
}
M.DOOR_LOCK_REACH = 2.5

-- the walk-in door of a vehicle type, nil for a type without one
function M.walkIn(uname)
    return uname and M.WALK_INS[uname] or nil
end

function M.nearWalkInDoor(spec, lx, ly)
    local h = spec.reach or spec.hinge
    local dx, dy = lx - h.x, ly - h.y
    return dx * dx + dy * dy <= M.DOOR_LOCK_REACH * M.DOOR_LOCK_REACH
end

-- The two propane mounts on a trailer's A-frame (vehicles.gas_bottles keys "l" and "r"), where the tanks of the towable
-- Airstream stand in the vehicle's frame (tools/trailer_shells/towable.py splits them out as the gas_l / gas_r frames):
-- a Gas Bottle goes on, or comes off, within GAS_REACH of one in the XY plane, inside or outside.
M.GAS_MOUNTS = { l = { x = -0.251, y = 4.349 }, r = { x = 0.232, y = 4.331 } }
M.GAS_REACH = 1.7

-- The slot ("l" or "r") of the mount nearest to a point of the vehicle's frame, nil beyond GAS_REACH of both.
function M.nearGasMount(lx, ly)
    local best, bestD = nil, M.GAS_REACH * M.GAS_REACH
    for slot, m in pairs(M.GAS_MOUNTS) do
        local d = (lx - m.x) ^ 2 + (ly - m.y) ^ 2
        if d <= bestD then
            best, bestD = slot, d
        end
    end
    return best
end

-- What a walk-in vehicle carries while it moves (towed, or driven): the world items inside its room (WALK_INS), looked
-- for within CARGO_RADIUS of its centre.
M.CARGO_RADIUS = 5.5

function M.inCargoBox(spec, lx, ly, lz)
    local b = spec.room
    return math.abs(lx) <= b.x and ly >= b.y0 and ly <= b.y1 and lz >= b.z0 and lz <= b.z1
end

-- Upstream trailer.pwn: a trailer is in reach while the two centres are closer than both lengths and a metre.
function M.towReach(truckModel, trailerModel)
    return (M.MODEL_LENGTH[truckModel] or 5.0) + (M.MODEL_LENGTH[trailerModel] or 5.0) + 1.0
end

-- Per-model wheel fasteners; ordinary passenger vehicles default to five.
M.LUG_NUTS = {
    [496] = 4,
    [549] = 4,
    [422] = 6,
    [554] = 6,
    [470] = 8,
    [403] = 10,
    [514] = 10,
    [515] = 10,
    [431] = 10,
    [437] = 10,
}
function M.lugNutCount(model)
    return M.LUG_NUTS[model] or 5
end

return M
