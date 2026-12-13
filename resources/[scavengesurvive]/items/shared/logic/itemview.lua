-- Pure logic for the web inventory (client/webinventory.lua, the page's contract web/src/bridge/protocol.ts): item
-- keys, a list label split into name and state, which toast codes refuse a request, and the server requests a drag
-- from one box to another makes.

-- "<box id>:<item id>" -> box id, item id (a box id may hold a colon itself: "gear:hat")
local function parseKey(key)
    if type(key) ~= "string" then
        return nil
    end
    local box, id = key:match("^(.+):([^:]+)$")
    return box, id
end

-- The list's label without its size (formatLabel) split into the type's name and its state: "Water Bottle (Water
-- 0.4/0.50)" -> "Water Bottle", "Water 0.4/0.50". A label that does not start with the name (Clothes, a named Key
-- written its own way) stays whole as the name.
local function splitLabel(full, base)
    full = tostring(full or "")
    if type(base) ~= "string" or base == "" or #full <= #base or full:sub(1, #base) ~= base then
        return full, nil
    end
    local rest = full:sub(#base + 1):match("^%s*(.-)%s*$")
    local inner = rest:match("^%((.*)%)$")
    if inner and not inner:find("[()]") then
        rest = inner
    end
    if rest == "" then
        return full, nil
    end
    return base, rest
end

-- Toast codes that say a request worked (or tell something beside it): any other code arriving while a request
-- waits refuses it.
local SUCCESS = {
    EQUIPPED = true,
    REMOVED = true,
    BAG_WORN = true,
    PICKED_UP = true,
    PUT_AWAY = true,
    GAVE_ITEM = true,
    GOT_ITEM = true,
    ATE = true,
    CRAFTED = true,
    DECONSTRUCTED = true,
    KEY_CRAFTED = true,
    REFUELLED = true,
    FILTER_FITTED = true,
    GOGGLES_BATTERY = true,
    ["items.gear.fuelPoured"] = true,
    ["items.bbq.foodAddedFire"] = true,
    ["items.bbq.foodAdded"] = true,
    ["items.bbq.petrolAdded"] = true,
    ["items.bbq.lit"] = true,
    ["items.plant.seedsAdded"] = true,
    ["items.plant.waterAdded"] = true,
    ["items.plant.harvested"] = true,
    ["items.gear.stunGunCharged"] = true,
    ["items.phone.locatorSynced"] = true,
    HOSE_ON = true,
    HOSE_OFF = true,
    LOCKPICKCHARGED = true,
    PADLOCK_CODE_SET = true,
    LOCKCHN_LOCKED = true,
    DOOR_OPENED = true,
    DOOR_CLOSED = true,
    CONTAINERUNLOCKED = true,
    ACCESS_GRANTED = true,
    GASB_MOUNTED = true,
    GASB_REMOVED = true,
    ["items.plot.entering"] = true,
    PLOTPOLEEXT = true,
    ["items.fish.casting"] = true,
    ["items.fish.lineTugging"] = true,
}
local SUCCESS_PREFIXES = {
    "^AMTRANS:",
    "^BATTERY_LEVEL:",
    "^DISTANCE:",
    "^LOCKCHN_COMBO:",
    "^COMBOCHAIN_MADE:",
    "^TIMED_FUSE_ARMED:",
    "^TIMED_FUSE_HELD:",
    "^GRIND_PASS:",
}

local function isRefusal(code)
    if type(code) ~= "string" or SUCCESS[code] then
        return false
    end
    for _, prefix in ipairs(SUCCESS_PREFIXES) do
        if code:match(prefix) then
            return false
        end
    end
    return true
end

local function set(list)
    local out = {}
    for _, v in ipairs(list) do
        out[v] = true
    end
    return out
end

-- The codes each request's server handler (and the procedures it calls) can toast back as a refusal, read from
-- items/server/containers.lua, clothes.lua, parachute.lua, hands.lua (requestDrop) and sql/schema.sql (container_take,
-- container_move, container_put, item_wear, item_unwear, bag_wear, clothes_swap, item_drop).
local DROP = { "NOT_HELD", "BUSY", "ITEM_NO_DROP_SPACE", "DB_ERROR" }
local function with(base, more)
    local out = {}
    for _, list in ipairs({ base, more }) do
        for _, v in ipairs(list) do
            out[#out + 1] = v
        end
    end
    return out
end
local WEAR = { "NOT_WEARABLE", "ALREADY_WORN", "HANDS_FULL", "NOT_OWNER", "NOT_OWNED", "NO_CHARACTER", "DB_ERROR" }
local REFUSALS = {
    itemTakeRequested = set(with({ "HANDS_FULL", "NOT_IN_CONTAINER" }, DROP)), -- with "drop": the drop's own codes
    itemContainerMoveRequested = set({
        "TOO_BIG",
        "TAKE_ONLY",
        "GLOVEBOX_SMALL",
        "ALREADY_IN_CONTAINER",
        "CONTAINER_FULL",
        "CONTAINER_NOT_FOUND",
        "NOT_IN_CONTAINER",
        "NOT_OWNER",
        "SELF_CONTAINMENT",
        "DB_ERROR",
    }),
    itemPutAwayRequested = set(with({
        "NOT_HELD",
        "TOO_BIG",
        "CONTAINER_FULL",
        "INVENTORY_FULL",
        "TAKE_ONLY",
        "GLOVEBOX_SMALL",
        "NOT_OWNER",
        "SELF_CONTAINMENT",
        "BAGPARAWORN",
        "BAG_SLOT_USED",
        "PARABAGWORN",
        "PARAWORN",
        "NOT_WORN",
    }, WEAR)),
    itemWearRequested = set(with({ "CLOTHES_ON_DUTY", "items.toast.clothesWrongGender" }, WEAR)),
    itemUnwearRequested = set({ "INVENTORY_FULL", "NOT_WORN", "DB_ERROR" }),
    itemDropRequested = set(DROP),
    itemBagOpenRequested = set({
        "LOCKERFRONT",
        "CONTAINERLOCKED",
        "CONTAINERLOCKEDHARD",
        "LOCKPICKBUSY",
        "LOCKPICKFLAT",
        "LOCKPICKREACH",
        "BAGSEALED",
    }),
}
-- a machine's refusal arrives as its text, already translated (containers.lua machineAccepts): any toast that is not
-- a code counts for the requests that put something into the side container
local TEXT_REFUSES = { itemContainerMoveRequested = true, itemPutAwayRequested = true }
-- Toasts that come by themselves, whatever the player asked: never the answer to a request with a wide handler
-- (a pickup, a use, a combine), whose codes are not listed above
local AMBIENT = set({
    "MASK_SPENT",
    "FILTER_SPENT",
    "GOGGLES_FLAT",
    "items.plot.entering",
    "PLOTPOLEEXT",
    "ENGINE_STALL",
    "NO_FUEL",
    "items.fish.lineTugging",
    "items.fish.unlucky",
    "common.bomb.proximityPrimed",
    "IGN_FUSED",
    "GOT_ITEM",
    "CUFFED",
    "UNCUFFED",
    "DISARMED",
    "items.defence.moving",
    "LOCKED",
    "UNLOCKED",
    "TIMED_FUSE_ARMED",
    "TIMED_FUSE_HELD",
})

-- true when the toast code answers a request of that event with a refusal
local function refuses(event, code)
    if not isRefusal(code) then
        return false
    end
    local codes = REFUSALS[event]
    if codes then
        -- a code is a port one ("HANDS_FULL", "BATTERY_LEVEL:40") or a translation key ("items.defence.moving")
        local isCode = code:match("^[%u%d_]+[%w_:%.]*$") or code:match("^%l%w*%.[%w_%.:]+$")
        return codes[code] == true or (TEXT_REFUSES[event] == true and not isCode)
    end
    return not AMBIENT[code:match("^[^:]+") or code]
end

-- the target of itemPutAwayRequested / itemContainerMoveRequested for each storage box
local TARGET = { pockets = "inventory", bag = "bag", side = "trunk" }

-- a server request: { event, args..., n = how many values unpack(step, 2, n) passes after the event }
local function ev(name, ...)
    local step = { name, ... }
    step.n = select("#", ...) + 1
    return step
end

-- the item can be worn in the gear slot: its apparel slot, Clothes on the torso (the gear tile took them there)
local function wearsIn(uname, slot, slotFor)
    return (slotFor and slotFor(uname) == slot) or (slot == "armour" and uname == "Clothes")
end

-- What a drag of the item src into the box `to` asks of the server.
-- src: { box = "pockets"|"bag"|"side"|"hand"|"ground"|"gear", boxId, id, uname, slot (gear: the slot it is worn on,
--   "bag" or "parachute" for the back), kind (ground: "item"|"bag"|"box"|"fixed"|"machine"), carry (ground: a hold
--   lifts it) }
-- st: { handEmpty, hasBag, side (a side container is open), takeOnly, slotFor (apparel.slotFor) }
-- Returns { steps = { step, step2 }, wait = { id, uname }, close = true } or nil and a reason: "SAME" (nothing to
-- do), "HANDS_FULL", "HAND_EMPTY" (it goes through the hand, which holds something), "TAKE_ONLY", "NOT_WORN_THERE",
-- "CANNOT_LIFT". With wait, step 2 goes once the hand holds that item (id, or the type when the id is unknown).
local function plan(src, to, st)
    if type(src) ~= "table" or type(to) ~= "string" or to == src.boxId then
        return nil, "SAME"
    end
    local toSlot = to:match("^gear:(.+)$")
    local toKind = toSlot and "gear" or to
    if toKind ~= "hand" and toKind ~= "ground" and toKind ~= "gear" and not TARGET[toKind] then
        return nil, "SAME"
    end
    if (toKind == "bag" and not st.hasBag) or (toKind == "side" and not st.side) then
        return nil, "SAME"
    end
    if toKind == "side" and st.takeOnly then
        return nil, "TAKE_ONLY"
    end
    local from = src.box
    -- a Parachute goes on the back only from the hand: itemPutAwayRequested with no target equips it before it looks
    -- for a side container to put it in (containers.lua), so an open one does not stand in the way
    local chute = src.uname == "Parachute" and toSlot == "bag"
    if toKind == "gear" and from ~= "gear" and not chute and not wearsIn(src.uname, toSlot, st.slotFor) then
        return nil, "NOT_WORN_THERE"
    end
    local closes = src.uname == "Clothes" -- changing clothes: the gear tile closed the list for it

    if TARGET[from] then
        if toKind == "hand" then
            if not st.handEmpty then
                return nil, "HANDS_FULL"
            end
            return { steps = { ev("itemTakeRequested", src.id) } }
        elseif TARGET[toKind] then
            return { steps = { ev("itemContainerMoveRequested", src.id, TARGET[toKind]) } }
        elseif toKind == "ground" then
            -- into the hand and dropped (the list's Drop): the hand has to be free for it
            if not st.handEmpty then
                return nil, "HAND_EMPTY"
            end
            return { steps = { ev("itemTakeRequested", src.id, "drop") } }
        end
        if chute then
            return nil, "NOT_WORN_THERE"
        end
        return { steps = { ev("itemWearRequested", src.id) }, close = closes }
    elseif from == "hand" then
        if TARGET[toKind] then
            return { steps = { ev("itemPutAwayRequested", TARGET[toKind]) } }
        elseif toKind == "ground" then
            return { steps = { ev("itemDropRequested") } }
        elseif toKind == "gear" then
            if chute then
                return { steps = { ev("itemPutAwayRequested") } }
            end
            return { steps = { ev("itemWearRequested", src.id) }, close = closes }
        end
        return nil, "SAME"
    elseif from == "ground" then
        if not st.handEmpty then
            return nil, toKind == "hand" and "HANDS_FULL" or "HAND_EMPTY"
        end
        local lift
        if src.carry then
            lift = ev("itemLongPickupRequested", src.id)
        elseif src.kind == "item" then
            local selection = { candidates = { src.id }, blocked = false, deconstruct = false, door = false }
            lift = ev("itemPickupRequested", selection, src.id)
        else
            return nil, "CANNOT_LIFT"
        end
        if toKind == "hand" then
            return { steps = { lift } }
        end
        local wait = { id = src.id, uname = src.uname }
        if TARGET[toKind] then
            return { steps = { lift, ev("itemPutAwayRequested", TARGET[toKind]) }, wait = wait }
        end
        if chute then
            return nil, "NOT_WORN_THERE"
        end
        return { steps = { lift, ev("itemWearRequested", src.id) }, wait = wait, close = closes }
    elseif from == "gear" then
        if toKind == "gear" then
            return nil, "NOT_WORN_THERE"
        end
        -- item_unwear puts it in the empty hand, else in the inventory
        local off = ev("itemUnwearRequested", src.slot)
        if toKind == "hand" then
            if not st.handEmpty then
                return nil, "HANDS_FULL"
            end
            return { steps = { off } }
        end
        if not st.handEmpty then
            if toKind == "pockets" then
                return { steps = { off } }
            end
            return nil, "HAND_EMPTY"
        end
        local second = toKind == "ground" and ev("itemDropRequested") or ev("itemPutAwayRequested", TARGET[toKind])
        return { steps = { off, second }, wait = { id = src.id, uname = src.uname } }
    end
    return nil, "SAME"
end

return {
    parseKey = parseKey,
    splitLabel = splitLabel,
    isRefusal = isRefusal,
    refuses = refuses,
    TARGET = TARGET,
    ev = ev,
    plan = plan,
}
