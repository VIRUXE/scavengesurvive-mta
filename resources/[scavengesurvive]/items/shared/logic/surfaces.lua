-- Pure logic for the web inventory (client/webinventory.lua): the surface a box is drawn on (protocol.ts
-- BoxView.surface), from plain values: the worn bag's type, the side container the server says is open (the
-- inventoryOpened payload's sideOf, server/containers.lua) and the vehicle type behind it.

-- the lining of a bag, by its type (item types of category "bag")
local BAG_LINING = {
    Backpack = "ripstop",
    Daypack = "ripstop",
    LargeBackpack = "cordura",
    Rucksack = "cordura",
    MediumBag = "canvas",
    ParaBag = "canvas",
    Satchel = "leather",
    HeartShapedBox = "satin",
}

local function bagLining(uname)
    return BAG_LINING[uname] or "ripstop"
end

-- pickups whose trunk is an open load bed (vehicles' pickup_beds.lua lists the ones that show their cargo); a type
-- with bedCovered (the Bobcat Camper) is not one
local OPEN_BEDS = {
    Bobcat = true,
    Yosemite = true,
    YosemiteDually = true,
    Sadler = true,
    SadlerBeater = true,
    Walton = true,
    Picador = true,
    Slamvan = true,
    DFT30 = true,
    Flatbed = true,
    Sandking = true,
    Dumper = true,
    Monster = true,
    MonsterA = true,
    MonsterB = true,
}

-- a trunk by the vehicle type's category (data/generated/vehicle_types.lua)
local BY_VEHICLE_CATEGORY = {
    truck = "plywood",
    car = "carpet",
    boat = "wood",
    helicopter = "steel",
    plane = "steel",
    motorbike = "leather",
    pushbike = "leather",
}

-- the trunk or glovebox of a vehicle; vt: { uname, category, bedCovered } of its type, or nil when unknown
local function vehicleSurface(vt, seated)
    if seated then
        return "glovebox"
    end
    if type(vt) ~= "table" then
        return "carpet"
    end
    if OPEN_BEDS[vt.uname] and not vt.bedCovered then
        return "bed"
    end
    return BY_VEHICLE_CATEGORY[vt.category] or "carpet"
end

-- world containers by item type (category "safebox", the machines, and what a bag or a suitcase is made of)
local BY_CONTAINER = {
    -- cardboard boxes
    Carton = "cardboard",
    CardboardBox = "cardboard",
    LargeCarton = "cardboard",
    OpenCardboardBox = "cardboard",
    OpenCarton = "cardboard",
    PackingBox = "cardboard",
    ShippingBox = "cardboard",
    -- wooden crates and furniture
    WoodenCrate = "wood",
    FruitCrate = "wood",
    SmallCrate = "wood",
    LongCrate = "wood",
    BigCrate = "wood",
    WeaponCrate = "wood",
    LargeBox = "wood",
    Workbench = "wood",
    Cupboard = "wood",
    -- safes, lockers, machines and metal boxes
    Locker = "steel",
    MediumBox = "steel",
    SmallBox = "steel",
    Capsule = "steel",
    GearBox = "steel",
    ToolBox = "steel",
    GunCase = "steel",
    SnackMachine = "steel",
    ScrapMachine = "steel",
    RefineMachine = "steel",
    WaterMachine = "steel",
    Generator = "steel",
    -- soft cases
    Suitcase = "leather",
    Holdall = "canvas",
    BinBag = "ripstop",
    RubbishBag = "ripstop",
    TrashBag = "ripstop",
}

-- a world container (or the bag held open in the hand) by its item type; category: the type's category
local function containerSurface(uname, category)
    if category == "bag" then
        return bagLining(uname)
    end
    if type(uname) ~= "string" then
        return "wood"
    end
    if BY_CONTAINER[uname] then
        return BY_CONTAINER[uname]
    end
    if uname:find("Tent") then
        return "canvas"
    end
    return "wood"
end

-- The side box's surface. sideOf: the payload's { model, vehicle, seated, uname, supply }; vt: the vehicle's type
-- (nil for a world container); category: the world container's item category
local function sideSurface(sideOf, vt, category)
    if type(sideOf) ~= "table" then
        return "wood"
    end
    if sideOf.model or sideOf.vehicle then
        return vehicleSurface(vt, sideOf.seated == true)
    end
    if sideOf.uname then
        return containerSurface(sideOf.uname, category)
    end
    if sideOf.supply then
        return "steel" -- a dumpster, a supply crate or a weapons cache
    end
    return "wood"
end

return {
    bagLining = bagLining,
    vehicleSurface = vehicleSurface,
    containerSurface = containerSurface,
    sideSurface = sideSurface,
}
