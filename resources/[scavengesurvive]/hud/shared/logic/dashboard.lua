-- The driver's dashboard, bottom centre: an analog cluster (speedometer, tachometer, fuel gauge, voltmeter and a row
-- of tell-tale lamps), lit from the vehicle's state (battery, damage, fuel, headlights) and playing a short
-- "performance" when the engine is cranked or stalls, so each way a start can fail looks different (vehicles'
-- engineCranked / engineStalled).
-- Pure logic: no MTA calls at file scope. Levels are percent, times are milliseconds.
local M = {}

-- vehicles/shared/logic/battery.lua START_MIN: under it the engine will not turn over
M.BATTERY_FLAT = 10
M.BATTERY_LOW = 25
M.FUEL_LOW = 0.15 -- share of the tank: the lamp comes on
M.FUEL_RESERVE = 0.05 -- the lamp goes red
-- vehicles/shared/logic/vehicle.lua HEALTH_CHUNK_1..3: wrecked (no start), broken (stalls), a bit broken
M.HEALTH_WRECKED, M.HEALTH_BROKEN, M.HEALTH_WORN = 300, 450, 650

M.IDLE_RPM, M.MAX_RPM, M.REDLINE = 800, 7000, 0.85
M.SHIFT = 0.9 -- the share of the scale the needle reaches at the top of a gear, just into the red
M.SLOW_MS, M.FAST_MS = 500, 125 -- half periods of a slow and a fast flash

local RED = { 0xFF, 0x22, 0x22 }
local AMBER = { 0xFF, 0xA8, 0x00 }
local GREEN = { 0x33, 0xFF, 0x33 }

-- left to right; colour is the lamp's lit colour
M.LAMPS = {
    { key = "bat", label = "BAT", colour = RED },
    { key = "chk", label = "CHK", colour = AMBER },
    { key = "lgt", label = "LGT", colour = GREEN },
    { key = "dor", label = "DOR", colour = GREEN },
    { key = "hbk", label = "BRK", colour = RED },
}
M.RED = RED
-- the low-fuel lamp: the pump tell-tale in the middle of the row
M.FUEL_LAMP = { key = "fuel", colour = AMBER }

-- Weapon heat on the armed vehicles (vehicles/shared/logic/overheat.lua: its MODELS and isWarning): their dashboards
-- carry a weapon temperature gauge and an overheat caption that flashes over this share of the scale.
M.ARMED_MODELS = { [432] = true, [425] = true, [520] = true } -- Rhino, Hunter, Hydra
M.HEAT_WARN = 0.8

-- the share of the gauge a heat of `heat` out of `max` reads, 0 .. 1
function M.heatShare(heat, max)
    if not heat or not max or max <= 0 then
        return 0
    end
    return math.max(0, math.min(1, heat / max))
end

function M.heatWarning(share)
    return (share or 0) > M.HEAT_WARN
end

-- Speed in km/h from an element velocity (the same scale the tachometer's gear bands use).
function M.kmh(vx, vy, vz)
    return math.sqrt((vx or 0) ^ 2 + (vy or 0) ^ 2 + (vz or 0) ^ 2) * 180
end

-- Which dashboard a vehicle type's driver sees (a design of the web/src/dash page), nil for none: a vehicle with no
-- engine or no tank (a bicycle, a trailer) has no instruments. A type names its own with `dash` (a sports car:
-- dash = "sports"; likewise "classic", "offroad", "truck", "plant", "tank", "scooter", "quad", "hovercraft" and
-- "jet"), else its category decides: an ordinary car, van or pickup has the standard cluster.
M.DESIGN_BY_CATEGORY = {
    car = "standard",
    truck = "standard",
    motorbike = "motorbike",
    boat = "boat",
    helicopter = "helicopter",
    plane = "plane",
}
-- The types (data's unames) that have a design of their own instead of their category's. The list lives here, not
-- as a `dash` field in data: data is included by most resources, so restarting it restarts them all.
local OWN_DESIGN = {
    sports = "Infernus Cheetah Turismo Banshee Bullet SuperGT Comet ZR350 Jester Elegy Sultan Uranus Flash "
        .. "Euros Alpha Phoenix Buffalo Hotring HotringA HotringB",
    truck = "Linerunner Truckfort Roadpain Flatbed Yankee Dumper Packer Barracks DFT30 CementTruck "
        .. "Trashmaster Petrol Bus Coach SchoolBus Firetruck FiretruckLA Benson Mule Securicar Enforcer "
        .. "TowTruck Boxville BoxBurg Duneride",
    plant = "Tractor Combine Dozer Forklift Mower Sweeper Tug Baggage Caddy Kart Steamroll",
    classic = "Hermes Hustler Broadway Hotknife Tornado Voodoo Oceanic Glendale GlendaleBeater Savanna "
        .. "Blade Remington Buccaneer Slamvan Walton",
    offroad = "Mesa Patriot Sandking Rancher RancherLure FbiRancher Ranger Bandito BfInject Monster "
        .. "MonsterA MonsterB Huntley Landstalker",
    tank = "Rhino APC30 SWAT",
    jet = "Hydra Shamal AT400 Andromada",
    scooter = "Faggio Pizzaboy",
    quad = "Quad",
    hovercraft = "Vortex",
}
M.DESIGN_BY_TYPE = {}
for design, unames in pairs(OWN_DESIGN) do
    for uname in unames:gmatch("%S+") do
        M.DESIGN_BY_TYPE[uname] = design
    end
end
function M.design(vt)
    if not vt or vt.noEngine or (vt.maxFuel or 0) <= 0 then
        return nil
    end
    return vt.dash or M.DESIGN_BY_TYPE[vt.uname] or M.DESIGN_BY_CATEGORY[vt.category]
end

-- Marine and flight units: knots from km/h, feet from metres, feet per minute from an element's z velocity.
function M.knots(kmh)
    return (kmh or 0) / 1.852
end

function M.feet(metres)
    return (metres or 0) * 3.28084
end

function M.verticalFpm(vz)
    return (vz or 0) * 50 * 196.85
end

-- A knots dial's full scale and numbered step for a handling top speed in km/h: never under 40.
function M.knotScale(maxKmh)
    local top = math.max(40, M.knots((maxKmh or 100) * 1.1))
    local step = top > 80 and 20 or 10
    return math.ceil(top / step) * step, step
end

-- An attitude from an element matrix's right, forward and up rows: pitch (degrees, nose up positive), roll (degrees,
-- right wing down positive) and compass heading (0 .. 360, clockwise from north).
function M.attitude(right, forward, up)
    local pitch = math.deg(math.asin(math.max(-1, math.min(1, forward[3]))))
    local roll = math.deg(math.atan2(-right[3], up[3]))
    local heading = math.deg(math.atan2(forward[1], forward[2])) % 360
    return pitch, roll, heading
end

-- A helicopter's rotor speed as a share of its flying speed (getHelicopterRotorSpeed: 0.2 at full speed).
M.ROTOR_FULL, M.ROTOR_LOW = 0.2, 0.8
function M.rotorShare(speed)
    return math.max(0, (tonumber(speed) or 0) / M.ROTOR_FULL)
end

-- A propeller engine's revs as a share of its scale: idling, opened up on the throttle, eased back on the brake.
function M.propShare(engine, throttle, brake)
    if not engine then
        return 0
    end
    return throttle and 0.88 or brake and 0.22 or 0.45
end

-- A jet engine's thrust as a share of its gauge: idling, opened up on the throttle, pulled back on the brake.
function M.thrustShare(engine, throttle, brake)
    if not engine then
        return 0
    end
    return throttle and 1 or brake and 0.15 or 0.3
end

-- The speedometer's full scale for a handling top speed: rounded up to a step, never under 120 or over 320.
function M.speedScale(maxKmh)
    local top = math.max(120, math.min(320, (maxKmh or 160) * 1.1))
    local step = top > 160 and 40 or 20
    return math.ceil(top / step) * step
end

-- The numbered step on a speedometer of full scale `top`.
function M.speedStep(top)
    return top > 160 and 40 or 20
end

-- The voltmeter: 8 .. 16 V, red under VOLTS_LOW. Returns the needle's share 0 .. 1.
M.VOLTS_MIN, M.VOLTS_MAX, M.VOLTS_LOW = 8, 16, 10.5
function M.voltShare(v)
    return math.max(0, math.min(1, ((v or 0) - M.VOLTS_MIN) / (M.VOLTS_MAX - M.VOLTS_MIN)))
end

-- The needle's position on the fuel gauge: 0 (E) .. 1 (F).
function M.fuelShare(fuel, maxFuel)
    if (maxFuel or 0) <= 0 then
        return 0
    end
    return math.max(0, math.min(1, (fuel or 0) / maxFuel))
end

-- What each crank outcome looks like (the code vehicles sends; false: it started):
--   bulb  every lamp lit for its first ms, as a real dash checks its bulbs when the key turns
--   crank how the needle moves while the starter turns: "catch" fires up, "click" a solenoid clicking on a flat
--         battery, "grind" a starter fighting a wrecked engine, "steady" an even crank that never catches
--   ms    how long the starter turns; steady = the lamp that then stays lit for FLASH_MS (a lamp never flashes on a
--         failed start)
--   sound the file in hud/sounds (without .wav) played with it, cut to the same beats (tools/make_ignition_sounds.py)
M.FLASH_MS = 4000
M.CRANKS = {
    OK = { bulb = 700, crank = "catch", ms = 1400, sound = "crank_start" },
    ACC = { bulb = 700, ms = 700, sound = "acc_on" }, -- the key turned to ACC: only the bulb check, no starter
    NO_BATTERY = { ms = 0 }, -- nothing at all: the dash stays dark and silent
    BATTERY_FLAT = { crank = "click", ms = 1300, flicker = true, sound = "crank_flat" },
    -- a dead starter motor: the solenoid clicks on a healthy battery (no lamp: the charge lamp is the alternator's)
    STARTER_BAD = { bulb = 700, crank = "dead", ms = 1300, sound = "crank_dead" },
    DAMAGED = { bulb = 700, crank = "grind", ms = 2200, steady = "chk", sound = "crank_grind" },
    NO_FUEL = { bulb = 700, crank = "steady", ms = 2200, steady = "fuel", sound = "crank_steady" },
    -- the barrel will not turn at all: no key for it (vehicles/shared/logic/ignition.lua). No lamps, no sound:
    -- only the barrel's jiggle (ignitionAct)
    NO_KEY = { ms = 500 },
    -- hotwired wires twisted together that only spark: the lamps dip, a click, nothing turns
    SPARK = { bulb = 400, crank = "click", ms = 700, flicker = true, sound = "crank_flat" },
}
-- A stall: the needle drops, CHK (bar an empty tank) comes on (STALL_MS), the cause
-- flashes.
M.STALL_MS = 1500
M.STALLS = { NO_FUEL = "fuel", DAMAGED = "chk", STALL = "chk", BATTERY_FLAT = "chk", NO_BATTERY = "chk" }
M.STALL_SOUND = "engine_stall"

-- The sound file (hud/sounds, no extension) a performance plays, or nil for a silent one: p = { kind, code } as in
-- sample.
function M.soundFor(p)
    if p.kind == "stall" then
        return M.STALL_SOUND
    end
    local spec = M.CRANKS[p.code or "OK"] or M.CRANKS.OK
    return spec.sound
end

-- The ignition switch beside the strip: where the key points in each position, in degrees clockwise from straight up.
M.KEY_ORDER = { "off", "acc", "start" }
M.KEY_ANGLES = { off = -45, acc = 0, start = 45 }
M.KEY_DEG_PER_S = 700

-- Where the key sits: START while the starter turns (the performance's cranking phase), ACC with the key left there
-- or the engine running (the barrel has no position of its own for that: START springs back to ACC), else OFF.
function M.keyPosition(s, shot)
    if shot and shot.start then
        return "start"
    elseif s.engine or s.acc then
        return "acc"
    end
    return "off"
end

-- One step of the shown key angle towards `target` degrees.
function M.keyStep(angle, target, dtMs)
    local rate = M.KEY_DEG_PER_S * (dtMs or 0) / 1000
    if math.abs(target - angle) <= rate then
        return target
    end
    return angle + (target > angle and rate or -rate)
end

-- The ignition lock's own state (vehicles' element data vehicles.ignition; absent on a vehicle with no lock).
M.IGN_INTACT, M.IGN_HOTWIRED, M.IGN_FORCED = 0, 1, 2

-- What the barrel shows: "key" (the key in it: also every vehicle with no ignition lock), "empty" (an intact lock
-- and no key carried, or not yet known), "wires" (hotwired: the key is no use any more) or "forced".
function M.ignitionLook(ignition, hasKey)
    if type(ignition) ~= "number" then
        return "key"
    elseif ignition == M.IGN_HOTWIRED then
        return "wires"
    elseif ignition == M.IGN_FORCED then
        return "forced"
    end
    return hasKey and "key" or "empty"
end

-- How the ignition was turned (engineCranked's `how`) plays at the barrel, on the crank's own clock:
--   "twist"        the two bare ends swing together over TWIST_MS and spark as they touch; only then does the
--                  crank's performance (lamps, needle, sound) begin, so it is delayed by leadMs. They stay
--                  together while the starter turns and spring apart after it; on SPARK they part at once
--   "nokey"        the barrel is tried and will not turn: it shakes for JIGGLE_MS
--   "screwdriver"  the blade sits in the forced slot while the starter turns ("pick": the picks in the keyway)
M.TWIST_MS, M.SPARK_MS, M.JIGGLE_MS = 320, 170, 450
M.SPARK_HOLD_MS = 230 -- how long the ends stay touching when they only spark
M.SPRING_MS = 600 -- the ends swinging back to rest
M.TOOL_OUT_MS = 250 -- the tool stays in the slot this long after the starter stops
M.JIGGLE_DEG = 7
M.SPARK_SOUND = "ign_spark"

function M.leadMs(how)
    return how == "twist" and M.TWIST_MS or 0
end

-- The barrel's act at `elapsed` ms since the key was turned: { join (the two ends: 0 apart .. 1 touching, under 0
-- flung wider), spark (ms since the ends touched while they spark, else nil), flash (0..1), jiggle (degrees),
-- tool ("screwdriver" | "pick" | nil) }, or nil when it is over or `how` has none.
function M.ignitionAct(how, code, elapsed)
    local spec = M.CRANKS[code or "OK"] or M.CRANKS.OK
    if how == "twist" then
        local sparked = code == "SPARK"
        local release = M.TWIST_MS + (sparked and M.SPARK_HOLD_MS or (spec.ms or 0))
        if elapsed > release + M.SPRING_MS then
            return nil
        end
        local out = {}
        if elapsed < M.TWIST_MS then
            local u = elapsed / M.TWIST_MS
            out.join = u * u * (3 - 2 * u)
        elseif elapsed < release then
            out.join = 1
        else
            local u = elapsed - release
            out.join = math.exp(-u / 150) * math.cos(u / 48)
        end
        -- a wire that only sparks arcs twice as long, stuttering
        local since, long = elapsed - M.TWIST_MS, M.SPARK_MS * (sparked and 1.4 or 1)
        if since >= 0 and since < long then
            out.spark = since
            out.flash = 1 - since / long
            if sparked and math.floor(since / 45) % 2 == 1 then
                out.flash = out.flash * 0.35
            end
        end
        return out
    elseif how == "nokey" then
        if elapsed > M.JIGGLE_MS then
            return nil
        end
        return { jiggle = M.JIGGLE_DEG * math.sin(elapsed / 26) * (1 - elapsed / M.JIGGLE_MS) }
    elseif how == "screwdriver" or how == "pick" then
        if elapsed > (spec.ms or 0) + M.TOOL_OUT_MS then
            return nil
        end
        return { tool = how }
    end
    return nil
end

-- The loose wires under a hotwired barrel: four insulation colours picked from `seed` (the vehicle's id), the same
-- on every visit. The first is always red (the battery feed), no two alike.
M.WIRE_COLOURS = {
    { 196, 36, 30 }, -- red
    { 226, 190, 40 }, -- yellow
    { 40, 140, 64 }, -- green
    { 44, 92, 190 }, -- blue
    { 224, 220, 208 }, -- white
    { 120, 74, 40 }, -- brown
    { 226, 120, 30 }, -- orange
    { 64, 64, 70 }, -- black
    { 140, 70, 160 }, -- violet
}
M.WIRES = 4
function M.wireColours(seed)
    local n = math.floor(math.abs(tonumber(seed) or 0)) % 100003
    local pool, out = {}, { M.WIRE_COLOURS[1] }
    for i = 2, #M.WIRE_COLOURS do
        pool[#pool + 1] = M.WIRE_COLOURS[i]
    end
    while #out < M.WIRES do
        n = (n * 7919 + 104729) % 100003
        out[#out + 1] = table.remove(pool, n % #pool + 1)
    end
    return out
end

-- The wires swing with the vehicle: a damped spring pushed against the sideways acceleration (m/s2, to the
-- driver's right positive). st = { x, v } in the dashboard's units of sideways travel at the wire's end; `hz` is
-- the wire's own swing rate, so wires of different lengths do not move as one.
M.SWAY_MAX, M.SWAY_GAIN, M.SWAY_DAMPING = 4, 0.55, 0.22
function M.swayState()
    return { x = 0, v = 0 }
end

function M.swayStep(st, accel, dtMs, hz)
    local w = 2 * math.pi * (hz or 1.6)
    local push = -math.max(-12, math.min(12, accel or 0)) * M.SWAY_GAIN * w * w
    local left = math.max(0, math.min(100, dtMs or 0)) / 1000
    while left > 0 do
        local dt = math.min(left, 0.01)
        left = left - dt
        st.v = st.v + (push - w * w * st.x - 2 * M.SWAY_DAMPING * w * st.v) * dt
        st.x = st.x + st.v * dt
    end
    if st.x > M.SWAY_MAX or st.x < -M.SWAY_MAX then
        st.x, st.v = math.max(-M.SWAY_MAX, math.min(M.SWAY_MAX, st.x)), 0
    end
    return st
end

-- mode -> lit at tick `now`: "off" | "on" | "slow" | "fast"
function M.lit(mode, now)
    if mode == "on" then
        return true
    elseif mode == "slow" then
        return math.floor((now or 0) / M.SLOW_MS) % 2 == 0
    elseif mode == "fast" then
        return math.floor((now or 0) / M.FAST_MS) % 2 == 0
    end
    return false
end

-- The lamps for a vehicle state: s = { bay, battery (percent, nil: none fitted), alternator (false: bad), engine,
-- lights, health, fuel, maxFuel, locked, handbrake, kmh }. Returns key -> { mode, colour (nil: the lamp's own) }.
function M.lamps(s)
    local out = { fuel = { mode = "off" } }
    for _, lamp in ipairs(M.LAMPS) do
        out[lamp.key] = { mode = "off" }
    end
    -- BAT is the charge lamp: it means the alternator is not charging (s.alternator == false, with the engine
    -- running). A low, flat or missing battery or the key in ACC do not light it, and nothing in vehicles fails an
    -- alternator yet, so it stays dark until something sets that.
    if s.alternator == false and s.engine then
        out.bat.mode = "on"
    end
    local hp = s.health or 1000
    if hp <= M.HEALTH_WRECKED then
        out.chk = { mode = "on", colour = RED }
    elseif hp <= M.HEALTH_BROKEN then
        out.chk.mode = "on"
    elseif hp <= M.HEALTH_WORN then
        out.chk.mode = "on"
    end
    if (s.maxFuel or 0) > 0 then
        local share = (s.fuel or 0) / s.maxFuel
        if (s.fuel or 0) <= 0 then
            out.fuel = { mode = "on", colour = RED }
        elseif share <= M.FUEL_RESERVE then
            out.fuel = { mode = "on", colour = RED }
        elseif share <= M.FUEL_LOW then
            out.fuel.mode = "on"
        end
    end
    if s.lights then
        out.lgt.mode = "on"
    end
    -- BRK is the handbrake the driver set (vehicles.handbrake): steady at a standstill, flashing while the vehicle
    -- moves with it on
    if s.handbrake then
        out.hbk.mode = (s.kmh or 0) > 3 and "fast" or "on"
    end
    -- DOR is the door lock: lit green while the doors are open to anyone, red while they are locked
    out.dor = { mode = "on", colour = s.locked and RED or GREEN }
    return out
end

-- The panel has power: the key is in ACC or the engine runs, and the bonnet has a battery under it (bikes and boats
-- keep no battery level).
function M.powered(s)
    return (s.engine or s.acc or false) and (not s.bay or type(s.battery) == "number")
end

-- The voltage the needle shows for a charge, 14.1 V while the alternator charges it. Read as a gauge, not a
-- chemistry: a battery too flat to start (under BATTERY_FLAT) sits in the red, VOLTS_MIN .. VOLTS_LOW, and a dead one
-- pins the needle at the stop; from BATTERY_FLAT up it climbs VOLTS_LOW .. 12.7 V (full).
function M.volts(s)
    if not M.powered(s) then
        return 0
    end
    if s.engine then
        return 14.1
    end
    local level = math.max(0, math.min(100, s.bay and s.battery or 100))
    if level < M.BATTERY_FLAT then
        return M.VOLTS_MIN + (M.VOLTS_LOW - M.VOLTS_MIN) * level / M.BATTERY_FLAT
    end
    return M.VOLTS_LOW + (12.7 - M.VOLTS_LOW) * (level - M.BATTERY_FLAT) / (100 - M.BATTERY_FLAT)
end

-- The rev counter follows the engine the driver hears, which is not the gearbox. GTA's player engine sound
-- (gta-reversed, CAEVehicleAudioEntity::ProcessPlayerVehicleEngine) plays one recorded pull through the revs while
-- the throttle is down, and every time that recording ends it "changes up" and plays it again a little slower: the
-- changes come by time on the throttle, at whatever speed the car has reached by then, and there are at most as
-- many pulls as the vehicle has gears before it settles into a steady cruise note. Lifting off drops to an
-- overrun note that follows the speed; back on the throttle within a second it picks the pull up part-way.
-- ACCEL_SECONDS: the length of that recording by vehicle model (sound 0 of the model's player engine bank in
-- audio/SFX/GENRL), grouped by length. PULL_SPEED: how fast it is played in each audio gear, from 0.
M.ACCEL_DEFAULT = 3.2
M.PULL_SPEED = { [0] = 1.4, 1.22, 1.13, 1.075, 1.0, 0.925 }
M.MAX_AUDIO_GEAR = 5
-- By ear the changes come quicker than the recording's length gives (a player counted 6 where this showed 4,
-- 2026-11-30): the share of that length a pull takes.
M.PULL_TIME = 0.67
M.RESUME_MS = 1000 -- off the throttle this long, the next pull starts from the bottom
M.RESUME_MAX = 0.8 -- the furthest into the pull a resumed one starts
M.CRUISE_HOLD_MS = 2000 -- after a pull starts from a cruise, or a cruise from a pull, no change back this long
local ACCEL_GROUPS = {
    [0.6] = {
        485,
        530,
        574,
        583,
    },
    [1.4] = {
        448,
        462,
    },
    [1.43] = {
        571,
        572,
    },
    [1.77] = {
        468,
        471,
    },
    [2.43] = {
        521,
        568,
    },
    [2.53] = {
        503,
        555,
        603,
    },
    [2.67] = {
        523,
        586,
    },
    [2.69] = {
        419,
        496,
        517,
        533,
        559,
        565,
        566,
        589,
    },
    [2.76] = {
        408,
        427,
        433,
        455,
        528,
        573,
        601,
    },
    [2.77] = {
        424,
        434,
        535,
        545,
    },
    [2.79] = {
        461,
        522,
        581,
    },
    [2.81] = {
        478,
        486,
        531,
    },
    [2.89] = {
        444,
        504,
        556,
        557,
    },
    [2.92] = {
        466,
        467,
        541,
        576,
        604,
    },
    [2.95] = {
        532,
    },
    [3.01] = {
        463,
    },
    [3.05] = {
        400,
        470,
        489,
        490,
        495,
        505,
        579,
        599,
    },
    [3.13] = {
        412,
        439,
        475,
        518,
        536,
        542,
        567,
    },
    [3.22] = {
        404,
        410,
        418,
        421,
        422,
        442,
        479,
        491,
        492,
        543,
        549,
        605,
    },
    [3.34] = {
        438,
        526,
        529,
        540,
        546,
        550,
        554,
        600,
    },
    [3.4] = {
        423,
        440,
        456,
        483,
        498,
        588,
    },
    [3.5] = {
        401,
        436,
        458,
        477,
        500,
        516,
        527,
        547,
        551,
        558,
        562,
        587,
    },
    [3.52] = {
        402,
        411,
        494,
        502,
        602,
    },
    [3.59] = {
        415,
        429,
        451,
        480,
        506,
    },
    [3.65] = {
        431,
        437,
        578,
    },
    [3.72] = {
        474,
        534,
        575,
    },
    [3.93] = {
        405,
        409,
        420,
        426,
        445,
        507,
        560,
        561,
        580,
        585,
        596,
        597,
        598,
    },
    [4.9] = {
        413,
        414,
        416,
        428,
        459,
        482,
        508,
        525,
        552,
        582,
        609,
    },
    [4.91] = {
        403,
        406,
        407,
        432,
        443,
        499,
        514,
        515,
        524,
        544,
    },
}
local accelSeconds = {}
for seconds, models in pairs(ACCEL_GROUPS) do
    for _, model in ipairs(models) do
        accelSeconds[model] = seconds
    end
end

function M.accelSeconds(model)
    return accelSeconds[model] or M.ACCEL_DEFAULT
end

-- A new engine-sound state: idling.
function M.revState()
    return { mode = "idle", gear = 0, pos = 0, offMs = M.RESUME_MS, offPos = 0, holdMs = 0 }
end

-- One step of the engine-sound state `st`. inp: throttle (accelerating forwards), kmh, rising (the speed went up
-- since the last step), climbing (going uphill steeply: vertical over total speed above 0.2), realGear, gears,
-- model. The modes: "idle", "pull" (pos 0..1 through the recording, in audio gear st.gear), "cruise", "off".
function M.revStep(st, dtMs, inp)
    local gears = math.max(1, inp.gears or 5)
    local real = math.max(1, inp.realGear or 1)
    st.holdMs = math.max(0, st.holdMs - dtMs)
    if not inp.throttle then
        if st.mode == "pull" then
            st.offPos, st.offMs = st.pos, 0
        elseif st.mode == "cruise" then
            st.offPos, st.offMs = 0, M.RESUME_MS
        end
        st.offMs = math.min(M.RESUME_MS, st.offMs + dtMs)
        st.mode = (inp.kmh or 0) < 5 and "idle" or "off"
        return st
    end
    local function pull()
        st.gear = math.min(real, st.gear, gears - 1)
        st.pos = math.min(M.RESUME_MAX, st.offPos * (1 - st.offMs / M.RESUME_MS))
        st.offPos, st.offMs = 0, M.RESUME_MS
        st.mode = "pull"
    end
    if st.mode == "idle" or st.mode == "off" then
        pull()
    elseif st.mode == "cruise" then
        return st
    end
    local length = M.accelSeconds(inp.model) * 1000 * M.PULL_TIME / (M.PULL_SPEED[st.gear] or 1)
    st.pos = st.pos + dtMs / length
    if st.pos >= 1 then
        local was = st.gear
        st.gear = math.min(M.MAX_AUDIO_GEAR, st.gear + 1)
        -- By ear there are as many pulls as the engine sound has gears (MAX_AUDIO_GEAR + 1: a player counted 6,
        -- 2026-11-30), whatever the gearbox is doing; after the last one it cruises until the throttle is lifted.
        if was < M.MAX_AUDIO_GEAR then
            st.pos = 0
        else
            st.pos, st.mode = 0, "cruise"
        end
    end
    return st
end

-- The needle for an engine-sound state: a pull climbs from PULL_LOW of the scale to its top, starting a little
-- higher in each gear; the cruise note sits at CRUISE; the overrun follows the speed down to idle.
M.PULL_LOW, M.PULL_GEAR_STEP, M.CRUISE = 0.3, 0.04, 0.6
function M.rpm(st, kmh, maxKmh)
    local frac
    if st.mode == "pull" then
        local low = M.PULL_LOW + M.PULL_GEAR_STEP * st.gear
        frac = low + (1 - low) * math.min(1, st.pos)
    elseif st.mode == "cruise" then
        frac = M.CRUISE
    elseif st.mode == "off" then
        frac = 0.15 + 0.45 * math.max(0, math.min(1, (kmh or 0) / math.max(1, maxKmh or 160)))
    else
        frac = 0
    end
    return M.IDLE_RPM + frac * (M.MAX_RPM * M.SHIFT - M.IDLE_RPM)
end

-- One step of the shown needle towards `target` (needles lag; it falls faster than it climbs).
function M.needle(shown, target, dtMs)
    local rate = (target > shown and 6000 or 9000) * (dtMs or 0) / 1000
    if math.abs(target - shown) <= rate then
        return target
    end
    return shown + (target > shown and rate or -rate)
end

-- A playing performance at `elapsed` ms: { rpm, volts, glow (backlight 0..1), bulb, flash (lamp key), solid (lamp
-- keys lit), start (the key is in START) }, each nil when the performance leaves it to the live state; nil when it
-- is over.
-- p = { kind = "crank" | "stall", code }, rng () -> [0, 1).
function M.sample(p, elapsed, rng)
    rng = rng or math.random
    if p.kind == "stall" then
        local flash = M.STALLS[p.code] or "chk"
        if elapsed > M.FLASH_MS then
            return nil
        end
        local out = { flash = flash }
        if elapsed < M.STALL_MS then
            -- the engine cutting out: CHK comes on unless the cause is plain (an empty tank is no fault)
            out.solid = { chk = p.code ~= "NO_FUEL" or nil }
        end
        return out
    end
    local spec = M.CRANKS[p.code or "OK"] or M.CRANKS.OK
    local total = (spec.ms or 0) + ((spec.flash or spec.steady) and M.FLASH_MS or 0)
    if elapsed > total then
        return nil
    end
    local out = { bulb = spec.bulb and elapsed < spec.bulb or false }
    if elapsed >= (spec.ms or 0) then
        out.flash = spec.flash
        out.solid = spec.steady and { [spec.steady] = true } or nil
        return out
    end
    out.start = spec.crank ~= nil -- the key is held in START while the starter turns
    local t = elapsed
    if spec.crank == "catch" then
        if t < 600 then
            out.rpm, out.volts = 220 + 60 * math.sin(t / 45), 10.4 + 0.3 * rng()
        elseif t < 900 then
            out.rpm = 1600 * (t - 600) / 300 + 250
        else
            out.rpm = 1850 - (1850 - M.IDLE_RPM) * (t - 900) / 500
        end
    elseif spec.crank == "click" then
        -- the solenoid clicks every 220 ms: a twitch of the needle, the lights sag on each click
        local click = t % 220 < 60
        out.rpm = click and 30 + 30 * rng() or 0
        out.volts = (click and 6.2 or 8.4) + 0.6 * rng()
    elseif spec.crank == "dead" then
        -- the same solenoid click, but the battery holds up: only a small sag on each click
        local click = t % 220 < 60
        out.rpm = click and 30 + 30 * rng() or 0
        out.volts = (click and 10.8 or 11.8) + 0.3 * rng()
    elseif spec.crank == "grind" then
        -- a starter that binds: uneven, catching and dropping
        local bind = math.floor(t / 170) % 3 == 0
        out.rpm = bind and 40 + 60 * rng() or 180 + 160 * rng()
        out.volts = 9.6 + 0.8 * rng()
    elseif spec.crank == "steady" then
        out.rpm = 240 + 45 * math.sin(t / 70)
        out.volts = 10.2 + 0.2 * math.sin(t / 70)
    end
    if spec.flicker then
        out.glow = 0.15 + 0.35 * rng()
    end
    return out
end

return M
