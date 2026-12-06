-- Radio hardware, pure logic (the port's own; upstream had one free radio per character, core/ui/radio.pwn).
-- A radio is a device: an item (its state in items.data) or a vehicle's set (vehicles.radio). Chat on a frequency,
-- radio voice and the stations all need one that is switched on and has power.
--
-- Device state, the same shape wherever it is stored:
--   { on = 1 | nil, freq = 87.5 .. 108.0, vol = 0 .. VOL_MAX, battery = charge | nil, ear = 1 | nil,
--     mem = { f1, f2, f3 }, mode = "broadcast" | nil }
-- battery is an installed Tool Battery's charge in its own units (0 .. BATTERY_CHARGES, as the Flood Light keeps it).
local FREQ_MIN, FREQ_MAX, FREQ_DEFAULT = 87.5, 108.0, 98.12
local KNOB_STEP, FINE_STEP = 0.5, 0.01
local VOL_MAX, VOL_DEFAULT = 10, 6
local MEMORIES = 3
local BATTERY_UNAME = "ToolBattery"
local BATTERY_CHARGES = 3 -- a full Tool Battery (carmour.BATTERY_CHARGES)
local UNLIMITED = math.huge

-- Every kind of radio. tx: it can transmit (two-way). reach: metres its own transmission carries (signal.lua).
-- hear: metres around it that its speaker is heard and its chat lines are read by people standing near.
-- minutes: how long a full Tool Battery runs it switched on (nil: it runs off something else).
-- power: "battery" (a Tool Battery in it), "supply" (a running Generator within SUPPLY_REACH or lit mains),
-- "vehicle" (the key in ACC or the engine running, and a battery in the bay).
-- stations: it plays broadcast stations aloud. sky: it only works outdoors (interior 0).
local KINDS = {
    -- handTune: the frequency changes only while the item is in the player's hand.
    handheld = {
        tx = true,
        reach = 800,
        hear = 6,
        minutes = 120,
        power = "battery",
        stations = true,
        earpiece = true,
        handTune = true,
    },
    satphone = {
        tx = true,
        reach = UNLIMITED,
        hear = 4,
        minutes = 45,
        power = "battery",
        sky = true,
        earpiece = true,
        handTune = true,
    },
    field = {
        tx = true,
        reach = 3000,
        hear = 10,
        minutes = 180,
        power = "battery",
        stations = true,
        earpiece = true,
        handTune = true,
    },
    boombox = {
        tx = false,
        reach = 0,
        hear = 45,
        minutes = 90,
        power = "battery",
        stations = true,
        handTune = true,
    },
    set = { tx = true, reach = 5000, hear = 25, power = "supply", stations = true, broadcast = true },
    -- vehicle sets, one per dashboard family (hud/shared/logic/dashboard.lua designs)
    car_classic = { tx = false, reach = 0, hear = 20, power = "vehicle", stations = true },
    car_standard = { tx = false, reach = 0, hear = 20, power = "vehicle", stations = true },
    car_sports = { tx = false, reach = 0, hear = 25, power = "vehicle", stations = true },
    cb = { tx = true, reach = 2500, hear = 15, power = "vehicle", stations = true },
    marine = { tx = true, reach = 2500, hear = 15, power = "vehicle", stations = true },
    air = { tx = true, reach = 4000, hear = 10, power = "vehicle", altitude = true },
    dispatch = { tx = true, reach = 3000, hear = 15, power = "vehicle" },
}

-- item type uname -> kind
local ITEM_KIND = {
    Radio = "handheld",
    SatellitePhone = "satphone",
    FieldRadio = "field",
    Boombox = "boombox",
    RadioSet = "set",
}

-- dashboard design -> vehicle radio kind; a design left out has no radio (motorbike, scooter, quad)
local DESIGN_KIND = {
    classic = "car_classic",
    standard = "car_standard",
    sports = "car_sports",
    offroad = "cb",
    truck = "cb",
    plant = "cb",
    boat = "marine",
    hovercraft = "marine",
    helicopter = "air",
    plane = "air",
    jet = "air",
    tank = "air",
}

-- vehicle type unames that carry a dispatch set whatever their dashboard
local DISPATCH = {}
local DISPATCH_NAMES = "Police1 Police2 Police3 Ranger Enforcer FbiTruck FbiRancher HPV1000 Ambulance Firetruck "
    .. "FiretruckLA Barracks Patriot SWAT Coastguard Predator PoliceMaverick"
for name in DISPATCH_NAMES:gmatch("%S+") do
    DISPATCH[name] = true
end

-- the texts the server and the panel show (formatted in the player's language)
-- lang:begin
local TEXT = {
    NO_RADIO = "You need a radio that is switched on to do that",
    NO_TRANSMIT = "This radio only receives",
    NO_POWER = "The radio has no power",
    NO_BATTERY = "No power: install a Tool Battery",
    NO_SUPPLY = "No power: run a fuelled Generator within 8 metres, or use a building with the mains on",
    NO_SKY = "The Satellite Phone needs open sky",
    HAS_BATTERY = "There is a battery in it already",
    FLAT = "That Tool Battery is flat",
    INSTALLED = "Tool Battery installed: %d%%",
    REMOVED = "Tool Battery taken out: %d%%",
    ON = "Radio on: %.2f",
    OFF = "Radio off",
    TUNED = "Tuned to %.2f",
    STORED = "Memory %d set to %.2f",
    BUSY = "Someone is already broadcasting on %.2f",
    RESERVED = "%.2f belongs to a station",
    BROADCASTING = "Broadcasting on %.2f",
    TWO_WAY = "TWO-WAY",
    STATIC = "STATIC",
    NOT_HELD = "Hold the radio in your hand to tune it",
}
local KIND_NAMES = {
    handheld = "Radio",
    satphone = "Satellite Phone",
    field = "Field Radio",
    boombox = "Boombox",
    set = "Radio Set",
    car_classic = "Car Radio",
    car_standard = "Car Radio",
    car_sports = "Car Radio",
    cb = "CB Radio",
    marine = "Marine Radio",
    air = "Comms",
    dispatch = "Dispatch Radio",
}
-- lang:end

local function round2(f)
    return math.floor(f * 100 + 0.5) / 100
end

local function clampFreq(f)
    f = round2(tonumber(f) or FREQ_DEFAULT)
    return math.max(FREQ_MIN, math.min(FREQ_MAX, f))
end

-- "101.3" -> 101.3; nil when not a number or outside the band
local function parseFreq(text)
    local f = tonumber(text)
    if not f or f < FREQ_MIN or f > FREQ_MAX then
        return nil
    end
    return round2(f)
end

-- upstream: within 0.05 MHz counts as the same channel
local function sameFrequency(a, b)
    return math.abs((a or 0) - (b or 0)) < 0.05
end

local function first(data)
    local d = type(data) == "table" and data or {}
    return type(d[1]) == "table" and d[1] or d
end

-- a device's stored state as a plain table, every field valid (either JSON shape, or nil for a fresh device)
local function dataOf(data)
    local d = first(data)
    local mem = {}
    if type(d.mem) == "table" then
        for i = 1, MEMORIES do
            mem[i] = parseFreq(d.mem[i])
        end
    end
    local battery = tonumber(d.battery)
    return {
        on = tonumber(d.on) == 1 and 1 or nil,
        freq = clampFreq(d.freq),
        vol = math.max(0, math.min(VOL_MAX, math.floor(tonumber(d.vol) or VOL_DEFAULT))),
        battery = battery and math.max(0, math.min(BATTERY_CHARGES, battery)) or nil,
        ear = tonumber(d.ear) == 1 and 1 or nil,
        mem = mem,
        mode = d.mode == "broadcast" and "broadcast" or nil,
    }
end

local function kindOfItem(uname)
    return ITEM_KIND[uname]
end

-- design: the vehicle's dashboard design (hud dashboard logic.design), uname: its type
local function kindOfVehicle(uname, design)
    if DISPATCH[uname] then
        return "dispatch"
    end
    return DESIGN_KIND[design]
end

-- a Tool Battery's charge from its own item data: none is a full one
local function toolCharge(data)
    local n = tonumber(first(data).charge)
    return n == nil and BATTERY_CHARGES or math.max(0, math.min(BATTERY_CHARGES, n))
end

local function percent(charge)
    return math.floor((tonumber(charge) or 0) / BATTERY_CHARGES * 100 + 0.5)
end

-- what `seconds` switched on takes from the battery of a device of this kind
local function batteryDraw(kind, seconds)
    local k = KINDS[kind]
    if not k or not k.minutes then
        return 0
    end
    return BATTERY_CHARGES * seconds / (k.minutes * 60)
end

-- Whether a device works right now. ctx = { supply = bool (generator or mains in reach), vehiclePower = bool,
-- interior = number }. Returns true, or false and a TEXT key.
local function working(kind, data, ctx)
    local k = KINDS[kind]
    if not k then
        return false, "NO_RADIO"
    end
    if data.on ~= 1 then
        return false, "NO_RADIO"
    end
    if k.power == "battery" and (data.battery or 0) <= 0 then
        return false, "NO_BATTERY"
    elseif k.power == "supply" and not ctx.supply then
        return false, "NO_SUPPLY"
    elseif k.power == "vehicle" and not ctx.vehiclePower then
        return false, "NO_POWER"
    end
    if k.sky and (ctx.interior or 0) ~= 0 then
        return false, "NO_SKY"
    end
    return true
end

-- how far its speaker carries: nothing through the earpiece, less at low volume
local function audible(kind, data)
    local k = KINDS[kind]
    if not k or (k.earpiece and data.ear == 1) then
        return 0
    end
    return k.hear * (0.25 + 0.75 * data.vol / VOL_MAX)
end

-- Which of a player's radios R opens while none is the talk radio (the server's talkOf: the first one switched
-- on): the vehicle's, else the one opened last if still theirs, else the first one
-- on, else the first. list = { { ref = string, kind = string, on = bool, vehicle = bool } }.
local function active(list, lastRef)
    local firstOn
    for _, d in ipairs(list) do
        if d.vehicle then
            return d
        end
    end
    for _, d in ipairs(list) do
        if d.ref == lastRef then
            return d
        end
        firstOn = firstOn or (d.on and d)
    end
    return firstOn or list[1]
end

-- A carried radio is tuned only in the hand. A Radio Set and a vehicle radio have no such flag.
-- Returns true, or false and the TEXT key.
local function canTune(kind, where)
    local k = KINDS[kind]
    if k and k.handTune and where ~= "held" then
        return false, "NOT_HELD"
    end
    return true
end

-- The values a client may set through radioSettingChanged, each checked: returns the new state table or nil.
local function apply(kind, data, key, value)
    local k = KINDS[kind]
    local d = dataOf(data)
    if not k then
        return nil
    end
    if key == "on" then
        d.on = (value == true or value == 1) and 1 or nil
    elseif key == "freq" then
        local f = parseFreq(value)
        if not f then
            return nil
        end
        d.freq = f
    elseif key == "vol" then
        local v = tonumber(value)
        if not v or v < 0 or v > VOL_MAX then
            return nil
        end
        d.vol = math.floor(v)
    elseif key == "ear" then
        if not k.earpiece then
            return nil
        end
        d.ear = (value == true or value == 1) and 1 or nil
    elseif key == "mem" then
        local slot = tonumber(value)
        if not slot or slot < 1 or slot > MEMORIES or slot % 1 ~= 0 then
            return nil
        end
        d.mem[slot] = d.freq
    elseif key == "mode" then
        if not k.broadcast then
            return nil
        end
        d.mode = value == "broadcast" and "broadcast" or nil
    else
        return nil
    end
    return d
end

return {
    FREQ_MIN = FREQ_MIN,
    FREQ_MAX = FREQ_MAX,
    FREQ_DEFAULT = FREQ_DEFAULT,
    KNOB_STEP = KNOB_STEP,
    FINE_STEP = FINE_STEP,
    VOL_MAX = VOL_MAX,
    MEMORIES = MEMORIES,
    BATTERY_UNAME = BATTERY_UNAME,
    BATTERY_CHARGES = BATTERY_CHARGES,
    SUPPLY_REACH = 8.0, -- a Generator's cable, as the Flood Light's
    REACH = 2.5, -- metres a player works a placed radio from
    TICK_MS = 30000, -- the server draws batteries this often
    UNLIMITED = UNLIMITED,
    KINDS = KINDS,
    ITEM_KIND = ITEM_KIND,
    DESIGN_KIND = DESIGN_KIND,
    TEXT = TEXT,
    KIND_NAMES = KIND_NAMES,
    clampFreq = clampFreq,
    parseFreq = parseFreq,
    sameFrequency = sameFrequency,
    data = dataOf,
    kindOfItem = kindOfItem,
    kindOfVehicle = kindOfVehicle,
    toolCharge = toolCharge,
    percent = percent,
    batteryDraw = batteryDraw,
    working = working,
    canTune = canTune,
    audible = audible,
    active = active,
    apply = apply,
}
