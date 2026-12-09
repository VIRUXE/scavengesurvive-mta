-- Machines (upstream core/itemtype/machine.pwn with item/scrap-machine.pwn, refine-machine.pwn and
-- water-purifier.pwn): three constructed items, each with a 12-slot container and a fuel tank filled from a Petrol
-- Can. A cook runs 90 s per item plus up to 30 s, burns 3.5 fuel per item and turns the contents into Scrap Metal
-- (by the scrap value of each item, anything else destroyed), Refined Metal (one per Scrap Metal) or Water (every
-- bottle of sea water, its amount kept). State is the machine's item data: { machine = { fuel, cooking = { at, ms },
-- running } } with at the cook's unix start and ms its length; running = 1 while a Generator's engine runs. Pure: no
-- MTA calls at file scope.
local M = {}

-- M.tr(text): a label word in the reader's language; the client sets it to lib lang.text, identity elsewhere
M.tr = function(s)
    return s
end
local function tr(s)
    return M.tr(s)
end

-- Generator is the port's own: a fuel-only machine (no container, no cook) that powers the Welder (vehicles, carmour),
-- the Flood Light and a building's mains (power). It is a Honda EU2200i: a 3.6 L tank, its engine started and
-- stopped by hand, burning GEN_IDLE_LPH at no load up to GEN_FULL_LPH at its GEN_RATED_W (Honda's figures: 8.1 h on a
-- tank at a quarter load, 3.2 h at the rated one). Its fuel is in litres, the Petrol Can's own unit.
M.TYPES = { ScrapMachine = "scrap", RefineMachine = "refine", WaterMachine = "water", Generator = "generator" }
M.GENERATOR_UNAME = "Generator"
M.CONTAINER_SIZE = 12 -- DefineMachineType(..., 12)
M.MAX_FUEL = 100.0 -- MAX_MACHINE_FUEL
M.FUEL_PER_ITEM = 3.5 -- MACHINE_FUEL_USAGE
M.MAX_ITEMS = 12 -- MAX_MACHINE_ITEMS: the scrap machine yields at most MAX_ITEMS - 1
M.COOK_S_PER_ITEM = 90 -- machine.pwn _machine_StartCooking: (itemcount * 90) + random(30)
M.COOK_JITTER_S = 30
M.REFUEL_STEP = 1.1 -- machine.pwn OnHoldActionUpdate: 1.1 a tick from the can into the tank
M.GEN_TANK = 3.6 -- litres
M.GEN_REFUEL_STEP = 0.06 -- litres a tick from the can (a full tank in 6 s)
M.GEN_RATED_W = 1800
M.GEN_IDLE_LPH = 0.3 -- litres an hour at no load (Eco Throttle)
M.GEN_FULL_LPH = 1.05 -- litres an hour at the rated load
M.REFUEL_TICK_MS = 100
M.REFUEL_REACH = 4.0 -- the hold ends when the player walks off (the side container's own limit)
M.RESULTS = { scrap = "ScrapMetal", refine = "RefinedMetal", water = "Bottle" }
-- lang:begin
M.ACCEPTS = { refine = "Scrap Metal", water = "Water Bottle (Sea Water)" } -- MACHITEMTYP
-- lang:end
M.PETROL = "Petrol"
M.SMOKE_EFFECT = "smoke30lit" -- the port's stand-in for SA-MP's smoke object 18726 (to pick on screen)
-- where the smoke leaves a machine, in its model's space (tools/make_props.py SCRAP_EXHAUST: the stack's tip); a
-- machine without a row smokes from 0.5 m above its origin
M.EXHAUST = { ScrapMachine = { -0.331, -0.231, 1.09 } }

-- init.pwn:905-1004 SetItemTypeScrapValue
M.SCRAP = {
    Knuckles = 1,
    GolfClub = 2,
    Knife = 1,
    Spade = 2,
    Sword = 3,
    Chainsaw = 5,
    Extinguisher = 4,
    Camera = 1,
    HardDrive = 1,
    Key = 1,
    FireLighter = 1,
    Timer = 1,
    Battery = 1,
    ToolBattery = 1,
    Fusebox = 1,
    Armour = 3,
    FishRod = 1,
    Wrench = 1,
    Crowbar = 1,
    Hammer = 1,
    Flashlight = 1,
    StunGun = 1,
    LaserPoint = 1,
    Screwdriver = 1,
    MobilePhone = 1,
    Pager = 1,
    Rake = 1,
    HandCuffs = 1,
    Bucket = 2,
    GasMask = 1,
    MotionSense = 1,
    Accelerometer = 1,
    GasCan = 2,
    Capsule = 2,
    RadioPole = 2,
    SignShot = 2,
    Mailbox = 2,
    Barbecue = 6,
    Headlight = 1,
    MetPanel = 3,
    MetalGate = 4,
    CrateDoor = 4,
    CorPanel = 9,
    RustyMetal = 9,
    ShipDoor = 12,
    SmallPanel = 4,
    Keypad = 1,
    Ammo9mm = 1,
    Ammo50 = 1,
    AmmoBuck = 1,
    Ammo556 = 1,
    Ammo357 = 1,
    AmmoRocket = 1,
    PowerSupply = 1,
    StorageUnit = 1,
    Fluctuator = 1,
    IoUnit = 1,
    FluxCap = 1,
    DataInterface = 1,
    HackDevice = 1,
    HerpDerp = 1,
    Gyroscope = 1,
    Motor = 1,
    StarterMotor = 1,
    FlareGun = 1,
    LocksmithKit = 2,
    AdvancedKeypad = 1,
    Ammo9mmFMJ = 1,
    AmmoFlechette = 1,
    AmmoHomeBuck = 1,
    Ammo556Tracer = 1,
    Ammo556HP = 1,
    Ammo357Tracer = 1,
    Ammo762 = 1,
    Ammo50BMG = 1,
    Ammo308 = 1,
    Sledgehammer = 1,
    Spanner = 1,
    Ratchet = 1,
    OilCan = 2,
    BigSword = 1,
    Spatula = 1,
    Pan = 1,
    Knife2 = 1,
    FryingPan = 1,
    WheelLock = 1,
    Chain = 1,
    ComboPadlock = 1,
    ComboLockChain = 1,
    RedPanel = 2,
    Fork = 1,
    Knife3 = 1,
    Padlock = 1,
    OilDrum = 8,
    Canister = 3,
    Generator = 6,
    FloodLight = 3,
    GasBottle = 2,
    Welder = 3,
    Locator = 1,
    Radio = 1,
    Locker = 12,
    GearBox = 5,
    ToolBox = 8,
    MetalFrame = 16,
    LockBreaker = 1,
    LockpickKit = 1,
    ControlBox = 2,
    Computer = 2,
    TallFrame = 8,
    RemoteControl = 1,
}

function M.kind(uname)
    return M.TYPES[uname]
end

function M.isMachine(uname)
    return M.TYPES[uname] ~= nil
end

-- The world point a cooking machine smokes from: its row's x, y, z, heading in degrees and its type's modelz.
function M.smokeAt(uname, x, y, z, rz, modelz)
    local at = M.EXHAUST[uname]
    if not at then
        return x, y, z + 0.5
    end
    local a = math.rad(rz or 0)
    local c, s = math.cos(a), math.sin(a)
    return x + at[1] * c - at[2] * s, y + at[1] * s + at[2] * c, z + (modelz or 0) + at[3]
end

local function unwrap(data)
    if type(data) ~= "table" then
        return {}
    end
    if type(data[1]) == "table" then
        return data[1]
    end
    return data
end

-- the kind's tank: litres for the Generator, upstream's fuel units for the others
function M.maxFuel(kind)
    return kind == "generator" and M.GEN_TANK or M.MAX_FUEL
end

-- litres a Generator burns in `seconds` with `watts` of load on it
function M.genBurn(watts, seconds)
    local load = math.max(0, math.min(1, (tonumber(watts) or 0) / M.GEN_RATED_W))
    return (M.GEN_IDLE_LPH + (M.GEN_FULL_LPH - M.GEN_IDLE_LPH) * load) * seconds / 3600
end

-- { fuel, cooking = { at, ms } | nil, running = true | nil } from the item data (either JSON shape)
function M.state(data)
    local m = unwrap(data).machine
    m = type(m) == "table" and m or {}
    local st = { fuel = math.max(0, tonumber(m.fuel) or 0), cooking = nil }
    st.running = (tonumber(m.running) == 1 and st.fuel > 0) or nil
    local c = type(m.cooking) == "table" and m.cooking or nil
    if c and tonumber(c.at) and tonumber(c.ms) then
        st.cooking = { at = tonumber(c.at), ms = tonumber(c.ms) }
    end
    return st
end

-- the item data with the machine state written into it (the other keys kept)
function M.encode(data, st)
    local d = unwrap(data)
    local out = {}
    for k, v in pairs(d) do
        out[k] = v
    end
    out.machine = { fuel = st.fuel, running = st.running and 1 or nil }
    if st.cooking then
        out.machine.cooking = { at = st.cooking.at, ms = st.cooking.ms }
    end
    return out
end

-- OnItemAddToContainer: true, or false and the name of what the machine takes
function M.accepts(kind, t, data, liquids)
    if kind == "refine" then
        return (t and t.uname == "ScrapMetal") and true or false, M.ACCEPTS.refine
    elseif kind == "water" then
        if t and t.uname == "Bottle" then
            local amount, liquid = liquids.decode(t, data)
            if liquid == "SeaWater" and amount > 0 then
                return true
            end
        end
        return false, M.ACCEPTS.water
    end
    return true
end

-- a can of petrol in hand: the amount it holds, or nil
function M.petrolIn(t, data, liquids)
    if not liquids.isContainer(t) then
        return nil
    end
    local amount, liquid = liquids.decode(t, data)
    if liquid ~= M.PETROL or amount <= 0 then
        return nil
    end
    return amount
end

-- one refuel tick: the tank and the can after up to a step moved, and whether the hold is over (tank full or can
-- empty)
function M.refuelStep(fuel, canAmount, kind)
    local max = M.maxFuel(kind)
    local step = kind == "generator" and M.GEN_REFUEL_STEP or M.REFUEL_STEP
    local move = math.min(step, canAmount, max - fuel)
    if move <= 0 then
        return fuel, canAmount, true
    end
    fuel, canAmount = fuel + move, canAmount - move
    return fuel, canAmount, fuel >= max - 1e-6 or canAmount <= 0
end

-- the hold's full length: upstream StartHoldAction(MAX_FUEL * 100, fuel * 100); the Generator's tank at its step
function M.refuelMs(fuel, kind)
    if kind == "generator" then
        return math.max(0, math.floor((M.GEN_TANK - fuel) / M.GEN_REFUEL_STEP * M.REFUEL_TICK_MS + 0.5))
    end
    return math.max(0, math.floor((M.MAX_FUEL - fuel) * 100 + 0.5))
end

-- starting a cook (_machine_StartCooking): true and the next state, or false and the reason
function M.start(st, itemCount, now, rnd)
    if st.cooking then
        return false, "MACHPROCESS"
    end
    if itemCount <= 0 then
        return false, "MACHNOITEMS"
    end
    if st.fuel < M.FUEL_PER_ITEM * itemCount then
        return false, "MACHNOTFUEL"
    end
    local ms = (itemCount * M.COOK_S_PER_ITEM + math.floor((rnd or math.random)() * M.COOK_JITTER_S)) * 1000
    return true, { fuel = st.fuel, cooking = { at = now, ms = ms } }
end

function M.remainingMs(st, now)
    if not st.cooking then
        return 0
    end
    return math.max(0, st.cooking.at * 1000 + st.cooking.ms - now * 1000)
end

-- MsToString(ms, "%m minutes %s seconds")
-- trFor translates for the reader (the server passes the player's), else M.tr
function M.timeText(ms, trFor)
    local s = math.floor(math.max(0, ms) / 1000)
    local fmt = (trFor or tr)(M.TIME)
    local ok, out = pcall(string.format, fmt, math.floor(s / 60), s % 60)
    return ok and out or string.format(M.TIME, math.floor(s / 60), s % 60)
end

-- the cook done (OnMachineFinish): the next state and the rows that replace the container's items, each
-- { uname, data | nil }. items = { { uname, data }, ... } as they lie in the container. liquids and itemType serve
-- the water purifier.
function M.finish(kind, st, items, liquids, itemType)
    local nextSt = { fuel = math.max(0, st.fuel - M.FUEL_PER_ITEM * #items), cooking = nil }
    local out = {}
    if kind == "scrap" then
        local n = 0
        for _, it in ipairs(items) do
            n = n + (M.SCRAP[it.uname] or 0) -- upstream added -1 for a type without a value; the port adds nothing
        end
        for i = 1, math.min(n, M.MAX_ITEMS - 1) do
            out[i] = { uname = M.RESULTS.scrap }
        end
    elseif kind == "refine" then
        for i = 1, #items do -- one for one (upstream's loop counted every item twice)
            out[i] = { uname = M.RESULTS.refine }
        end
    else
        for i, it in ipairs(items) do
            local amount = liquids.decode(itemType(it.uname), it.data)
            out[i] = { uname = M.RESULTS.water, data = { amount = amount, liquid = "Water" } }
        end
    end
    return nextSt, out
end

-- the messages the port shows (upstream language lines, formatted server-side in the player's language)
-- lang:begin
M.TIME = "%d minutes %d seconds"
M.TEXT = {
    MACHPROCESS = "The machine is currently processing\n%s left",
    MACHNOITEMS = "There are no items inside.",
    MACHNOTFUEL = "There is not enough fuel. Machine requires %.1f per item.",
    MACHCOOKTIM = "Cook time: %s",
    MACHITEMTYP = "This machine only accepts %s",
    REFUELLING = "Refuelling...",
    GENFUEL = "Generator fuel: %.2f / %.1f L",
    GENSTARTED = "Generator started: %.2f L in the tank",
    GENSTOPPED = "Generator stopped",
    GENEMPTY = "The Generator has no fuel",
    GENRUNNING = "Stop the Generator before refuelling it",
}
-- lang:end

-- the Start dialog's body (machine.pwn _mach_HoldInteract)
-- lang:begin
M.MENU = {
    scrap = "Press 'Start' to activate the machine and convert certain types of items into scrap.\nItems that "
        .. "cannot be turned into scrap metal will be destroyed.\n\nFuel amount: %.1f",
    refine = "Press 'Start' to activate the machine and refine scrap metal.\nEach piece of scrap metal becomes "
        .. "refined metal.\n\nFuel amount: %.1f",
    water = "Press 'Start' to activate the machine and purify sea water.\nEach bottle of sea water becomes a "
        .. "bottle of water.\n\nFuel amount: %.1f",
}
-- lang:end
function M.menuBody(kind, fuel)
    local fmt = M.MENU[kind] or M.MENU.water
    local ok, out = pcall(string.format, tr(fmt), fuel)
    return ok and out or string.format(fmt, fuel)
end

return M
