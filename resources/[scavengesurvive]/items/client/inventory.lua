-- The inventory, bag and trunk dialogs (inventory-dialog.inc / container-dialog.inc through the ui resource) and
-- the action-text messages the server sends.
return function(ctx)
    local ammo = ctx and ctx.ammo
    local apparel = ctx and ctx.apparel
    local clothes = ctx and ctx.clothes -- shared/logic/clothes.lua: which skin a Clothes item holds
    local models = ctx and ctx.models -- client/models.lua: which model id draws an item type on this client
    local preview = ctx and ctx.preview -- client/preview.lua: live dxDrawModel3D previews inside the gear tiles
    local cooking = ctx and ctx.cooking -- shared/logic/cooking.lua: "(Cooked)" / "(Uncooked)" on food
    local small = ctx and ctx.small -- shared/logic/smallitems.lua: the Note's message and the Stun Gun's charge
    local gardening = ctx and ctx.gardening -- shared/logic/gardening.lua: what a bag of Seeds holds
    local liquids = ctx and ctx.liquids -- shared/logic/liquids.lua: "(Water 0.4/0.50)" on liquid containers
    local gas = ctx and ctx.gas -- shared/logic/gas.lua: "(6.3/11 kg)" on a Gas Bottle
    local masks = ctx and ctx.masks -- shared/logic/masks.lua: "(filter 63%)" on a mask
    local goggles = ctx and ctx.goggles -- shared/logic/goggles.lua: "(battery 63%)" on goggles
    -- client/webinventory.lua: the web inventory, the inventory UI. The list below only stands in for a client whose
    -- browser cannot be made or whose page never became ready; it goes after the first verification in game.
    local web = ctx and ctx.web
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")() -- names in the player's language
    -- lang:begin
    local MESSAGES = {
        HANDS_FULL = "items.toast.handsFull",
        BOTTLE_FILLED_SeaWater = "liquid.SeaWater",
        BOTTLE_FILLED_InlandWater = "liquid.InlandWater",
        BOTTLE_FILLED_PoolWater = "liquid.PoolWater",
        LIQUID_EMPTY = "items.toast.liquidEmpty",
        CARRY_NO_VEHICLE = "items.toast.carryNoVehicle",
        WHEEL_LAY = "items.vehicle.layWheel",
        NOT_IN_WORLD = "items.toast.notInWorld",
        CONTAINER_FULL = "items.toast.containerFull",
        PUT_AWAY = "common.weapon.putAway",
        BAG_WORN = "items.toast.bagWorn",
        BAG_SLOT_USED = "items.toast.bagSlotUsed",
        NOT_HELD = "items.toast.notHeld",
        NOBODY_NEAR = "items.toast.nobodyNear",
        TARGET_BUSY = "items.toast.targetBusy",
        TARGET_HANDS_FULL = "items.toast.targetHandsFull",
        GAVE_ITEM = "items.toast.gaveItem",
        GOT_ITEM = "items.toast.gotItem",
        ATE = "items.toast.ate",
        NOT_HUNGRY = "items.toast.notHungry",
        NOT_THIRSTY = "items.toast.notThirsty",
        DB_ERROR = "items.toast.dbError",
        NOT_OWNER = "items.toast.notOwner",
        NOT_OWNED = "items.toast.notOwner",
        NOT_IN_CONTAINER = "items.toast.notInContainer",
        SELF_CONTAINMENT = "items.toast.selfContainment",
        CUFFED = "items.toast.cuffedPlayer",
        UNCUFFED = "items.toast.uncuffed",
        DISARMED = "items.toast.disarmedPlayer",
        EQUIPPED = "items.toast.equipped",
        REMOVED = "items.toast.removed",
        NOT_WEARABLE = "items.toast.notWearable",
        PARABAGWORN = "items.toast.parachuteBagWorn",
        PARAWORN = "items.toast.parachuteWorn",
        BAGPARAWORN = "items.toast.bagParachuteWorn",
        NOT_WORN = "items.toast.notWorn",
        INVENTORY_FULL = "items.toast.inventoryFull",
        TOO_BIG = "items.toast.tooBig",
        -- the snack machine (server/vending.lua)
        TAKE_ONLY = "items.toast.takeOnly",
        GLASS_INTACT = "items.toast.glassIntact",
        CLOTHES_ON_DUTY = "items.toast.clothesOnDuty",
        -- Cooking (#95); upstream's lines (items.bbq.*) come as their keys
        BBQ_FULL = "items.bbq.grillFull",
        BBQ_LIT = "items.bbq.alreadyLit",
        BUSY = "items.bbq.busy",
        COOKING = "items.bbq.cooking",
        -- Vehicles (vehicles sends these codes, upstream's names among them; the texts are the port's own)
        TRUNKLOCKED = "items.lock.trunkLocked",
        NO_TRUNK = "items.lock.noTrunk",
        NO_GLOVEBOX = "items.lock.noGlovebox",
        GLOVEBOX_SMALL = "items.lock.gloveboxSmall",
        TRUNK_SHUT = "items.lock.trunkShut",
        DOORLOCKED = "items.lock.doorLocked",
        LOCKUSECROW = "items.lock.lockpickOrForce",
        LOCKCUSTOML = "items.lock.customLock",
        LOCKNODOORS = "items.lock.noDoors",
        LOCKALREADY = "items.lock.alreadyHasLock",
        LOCKCHNOKEY = "items.lock.chainNoKey",
        LOCKCHN_LOCKED = "items.lock.chainLocked",
        LOCKCHNDOOR = "items.lock.chainNeedsNoDoors",
        COMBOSHUT = "items.lock.openPadlockFirst",
        PADLOCK_CODE_SET = "items.lock.codeSet",
        LOCKVNOLOCK = "items.lock.noLock",
        LOCKKEYNCUT = "items.lock.keyNotCut",
        LOCKKEYNFIT = "items.lock.keyNoFit",
        NEEDANOTOOL = "items.vehicle.needAnotherTool",
        LOCKED = "items.lock.vehicleLocked",
        UNLOCKED = "items.lock.vehicleUnlocked",
        LOCKBROKEN = "items.lock.broken",
        DOORARMOURED = "items.lock.doorArmoured",
        LOCKBUSTED = "items.lock.forcedNoLock",
        LOCKBUSTDONE = "items.lock.forcedDone",
        TRUNKBUSTDONE = "items.lock.trunkForcedDone",
        LOCKBUSTNO = "items.lock.screwdriverNothing",
        LOCKPICKKEYPAD = "items.lock.keypadNeedsKit",
        LOCKPICKBUSY = "items.lock.pickBusy",
        LOCKPICKFLAT = "items.lock.pickFlat",
        LOCKPICKFULL = "items.lock.pickFull",
        LOCKPICKCHARGED = "items.lock.pickCharged",
        LOCKPICKREACH = "items.lock.cannotReach",
        SCREWDRIVERSPENT = "items.lock.screwdriverSpent",
        CONTAINERLOCKED = "items.lock.containerLocked",
        CONTAINERLOCKEDHARD = "items.lock.containerLockedHard",
        CONTAINERUNLOCKED = "items.lock.containerUnlocked",
        NO_KEY = "items.lock.ignitionNoKey",
        IGN_NEED_SCREWDRIVER = "items.lock.ignitionForcedNeedScrew",
        IGN_SPARK = "items.lock.ignitionSpark",
        IGN_BUSTDONE = "items.lock.ignitionForcedDone",
        IGN_HOTWIRED = "items.lock.hotwired",
        IGN_CUTTING = "items.lock.ignitionCutting",
        KEY_CRAFTED_HOTWIRED = "items.lock.keyCutHotwired",
        IGN_RESTORED = "items.lock.ignitionRestored",
        IGN_FUSED = "items.lock.ignitionFused",
        IGN_NEED_COVER = "items.lock.ignitionNeedCover",
        GASB_MOUNTED = "items.vehicle.gasBottleMounted",
        GASB_REMOVED = "items.vehicle.gasBottleRemoved",
        GASB_SLOTFULL = "items.vehicle.gasBottleSlotFull",
        GASB_NONE = "items.vehicle.gasBottleNone",
        WELD_NOPANEL = "items.weld.noPanel",
        WELD_NOGAS = "items.weld.noGas",
        WELD_NOCYLINDER = "items.weld.noCylinder",
        HOSE_ON = "items.weld.hoseOn",
        HOSE_OFF = "items.weld.hoseOff",
        HOSE_NOWELDER = "items.weld.hoseNoWelder",
        WELD_NOPOWER = "items.weld.noPower",
        WELDED = "items.weld.welded",
        WELD_NOSLOTS = "items.weld.noSlots",
        WELD_TORCH = "items.weld.takeTorch",
        TORCH_STOWED = "items.weld.torchStowed",
        ATTACHED = "items.weld.attached",
        ATTACH_MISS = "common.weld.attachMiss",
        ATTACH_DOOR_ONLY = "common.weld.attachDoorOnly",
        ATTACH_NOT_DOOR = "items.weld.attachNotDoor",
        ATTACH_UNSUPPORTED = "items.weld.attachUnsupported",
        ATTACH_BLOCKS_DOOR = "common.weld.attachBlocksDoor",
        ATTACH_CLASH = "common.weld.attachClash",
        ATTACH_NOT_METAL = "common.weld.attachNotMetal",
        ATTACH_NOT_DEFENCE = "items.weld.attachNotDefence",
        ATTACH_FAR = "items.weld.attachFar",
        PRIED = "items.weld.pried",
        PRY_WELDED = "items.weld.priWelded",
        GRIND_NOPANEL = "items.weld.grindNoPanel",
        NO_BATTERY = "items.vehicle.noBattery",
        BATTERY_FLAT = "items.vehicle.batteryFlat",
        BONNET_LOCKED = "items.vehicle.bonnetLocked",
        NO_BATTERY_IN = "items.vehicle.noBatteryIn",
        BATTERY_ALREADY = "items.vehicle.batteryAlready",
        BONNET_SHUT = "items.vehicle.bonnetShut",
        COWL_LOCKED = "items.vehicle.cowlLocked",
        COWL_SHUT = "items.vehicle.cowlShut",
        BATTERY_FITTED = "items.vehicle.batteryFitted",
        BATTERY_PLACED = "items.vehicle.batteryPlaced",
        BATTERY_UNBOLTED = "items.vehicle.batteryUnbolted",
        BATTERY_TIGHTENED = "items.vehicle.batteryTightened",
        STARTER_BAD = "items.vehicle.starterBad",
        STARTER_OK = "items.vehicle.starterOk",
        STARTER_ENGINE_ON = "items.vehicle.engineOn",
        STARTER_FITTED = "items.vehicle.starterFitted",
        STARTER_PLACED = "items.vehicle.starterPlaced",
        STARTER_REMOVED = "items.vehicle.starterRemoved",
        STARTER_IN = "items.vehicle.starterIn",
        STARTER_UNBOLTED = "items.vehicle.starterUnbolted",
        STARTER_TIGHTENED = "items.vehicle.starterTightened",
        TIGHTEN_BATTERY = "items.vehicle.tightenBattery",
        TIGHTEN_STARTER = "items.vehicle.tightenStarter",
        ENGINE_RATCHET = "items.vehicle.needRatchet",
        GRIND_NOBATTERY = "items.weld.grindNoBattery",
        GRIND_NODISC = "items.weld.grindNoDisc",
        GRIND_CUT = "items.weld.grindCut",
        KEY_CRAFTED = "items.lock.keyCrafted",
        REFUELLED = "items.vehicle.refuelled",
        REPAIRED = "items.vehicle.repaired",
        PART_NOT_HERE = "items.vehicle.partNotHere",
        PART_SLOT_TAKEN = "items.vehicle.partSlotTaken",
        PART_MISSING = "items.vehicle.partMissing",
        PART_WRENCH = "items.vehicle.partWrench",
        PUSH_TOO_HEAVY = "items.vehicle.pushTooHeavy",
        PUSH_HANDBRAKE = "items.vehicle.pushHandbrake",
        PART_REMOVED = "items.vehicle.partRemoved",
        PART_INSTALLED = "items.vehicle.partInstalled",
        PART_SECURED = "items.vehicle.partSecured",
        PART_FAILED = "items.vehicle.partFailed",
        TANKFULL = "items.vehicle.tankFull",
        CANFULL = "items.vehicle.canFull",
        EMPTY = "items.inventory.empty",
        NO_FUEL = "items.vehicle.noFuel",
        ENGINE_BROKEN = "items.vehicle.engineBroken",
        ENGINE_STALL = "items.vehicle.engineStalled",
        TRAILER_ATTACHED = "items.vehicle.trailerAttached",
        TRAILER_DETACHED = "items.vehicle.trailerDetached",
        VEH_FULL_REPAIR = "items.vehicle.alreadyRepaired",
        CONTAINER_NOT_EMPTY = "items.container.notEmpty",
        PICKED_UP = "items.inventory.pickedUp",
        CRAFTED = "items.craft.crafted",
        DECONSTRUCTED = "items.craft.deconstructed",
        NO_RECIPE = "items.craft.noRecipe",
        NEED_TOOL = "items.craft.needTool",
        KEYPAD_ALREADY = "items.keypad.alreadyInstalled",
        KEYPAD_HACKED = "items.keypad.hacked",
        KEYPAD_INSTALLED = "items.keypad.installed",
        ACCESS_GRANTED = "items.keypad.accessGranted",
        WRONG_PASSCODE = "items.keypad.wrongPasscode",
        LOCKUP_OPEN = "items.door.lockupOpen",
        DOOR_OPENED = "items.door.opened",
        DOOR_CLOSED = "items.door.closed",
        DEFENCE_BUILT = "items.defence.built",
        DEFENCE_REMOVED = "items.defence.removed",
        DEFENCE_NO_DROP_SPACE = "items.defence.noDropSpace",
        DEFENCE_CHANGED = "items.defence.changed",
        ITEM_NO_DROP_SPACE = "items.inventory.noDropSpace",
        ITEM_WALL_BLOCKED = "items.inventory.wallBlocked",
        DEFENCE_FRONT = "items.defence.onlyFromInside",
        DEFENCE_BELOW = "items.defence.flatFromBelow",
        DEFENCE_REACH = "items.defence.standBehind",
        DEFENCE_NOT_OWNER = "items.defence.roofOwnerOnly",
        DEFENCE_ROOF_BELOW = "items.defence.roofFromBelow",
        DEFENCE_ADJUST_OWNER = "items.defence.adjustOwnerOnly",
        MASK_SPENT = "items.gear.maskUsedUp",
        FILTER_SPENT = "items.gear.filterSpent",
        FILTER_FITTED = "items.gear.filterFitted",
        FILTER_NO_MASK = "items.gear.filterNeedsMask",
        GOGGLES_FLAT = "items.gear.gogglesFlat",
        GOGGLES_BATTERY = "items.gear.batteryChanged",
        GOGGLES_NO_GAIN = "items.gear.gogglesNoGain",
        GOGGLES_TOOL_FLAT = "common.battery.flat",
        LOCKERFRONT = "items.container.lockerFront",
        BAGSEALED = "items.container.bagSealed",
        PLOTPOLEEXT = "items.plot.leaving",
    }
    -- lang:end
    -- the gear tiles' titles (upstream's captions)
    -- lang:begin
    local SLOT_NAMES = {
        hat = "items.slot.head",
        mask = "items.slot.face",
        eyes = "items.slot.eyes",
        held = "items.slot.hand",
        holster = "items.slot.holster",
        armour = "items.slot.torso",
        bag = "items.slot.back",
    }
    -- lang:end
    local view = "inventory" -- which dialog is up: "inventory", "bag" or "trunk"
    local last = nil -- the last payload, re-rendered when the view switches
    local charStats = { hp = 100, food = 100, thirst = 100, bleed = 0, wounds = 0 }

    addEventHandler("characterStatsSynced", root, function(s)
        if s then
            charStats = s
        end
    end)

    -- the list is the one open (ui's listIsOpen answers for the web inventory as well, which asks for itself)
    local function listShowing()
        return last ~= nil and not (web and web.isOpen()) and exports.ui:listIsOpen() == true
    end

    addEventHandler("heldItemChanged", root, function()
        -- the dialog's contents depend on the hand (Equip empties a slot): ask for a fresh one
        if listShowing() then
            triggerServerEvent("inventoryOpenRequested", localPlayer, true)
        end
    end)

    -- a translation key sent as the code (explosives' "explosives.bomb.armed", world's "world.puzzle.keypadNearby"...):
    -- its text in the player's language, without upstream's " >  " lead
    local function keyLine(code)
        if type(code) ~= "string" or not code:match("^%l%w*%.[%w_%.]+$") or not lang.has(code) then
            return nil
        end
        return (lang.text(code):gsub("^ >  ", ""))
    end

    -- the text a toast code shows, and true when it stays up long (a combination to write down)
    local function toastText(code)
        local n = type(code) == "string" and code:match("^AMTRANS:(%d+)$")
        local dist = type(code) == "string" and code:match("^DISTANCE:([%d%.]+)$")
        local ground, passes = nil, nil
        if type(code) == "string" then
            ground, passes = code:match("^GRIND_PASS:(%d+):(%d+)$")
        end
        local combo = type(code) == "string" and code:match("^LOCKCHN_COMBO:(%d%d%d%d)$")
        local made = type(code) == "string" and code:match("^COMBOCHAIN_MADE:(%d%d%d%d)$")
        local charge = type(code) == "string" and code:match("^BATTERY_LEVEL:(%d+)$")
        local fuseArmed = type(code) == "string" and code:match("^TIMED_FUSE_ARMED:(%d+)$")
        local fuseHeld = type(code) == "string" and code:match("^TIMED_FUSE_HELD:(%d+)$")
        local needTool = type(code) == "string" and code:match("^NEEDANOTOOL:(%w+)$")
        local toolType = needTool and lang.itemType(needTool)
        local msg = combo and lang.format("items.lock.combinationLocked", combo)
            or made and lang.format("items.lock.chainMade", made)
            or charge and lang.format("items.inventory.carBattery", tonumber(charge) or 0)
            or fuseArmed and lang.format("items.toast.explosiveLive", tonumber(fuseArmed))
            or fuseHeld and lang.format("items.toast.fuseBurning", tonumber(fuseHeld))
            or needTool and lang.format("items.vehicle.needTool", toolType and toolType.name or needTool)
            or n and lang.format("items.inventory.transferredRounds", tonumber(n) or 0)
            or dist and lang.format("items.inventory.distance", tonumber(dist) or 0) -- upstream DISTANCEVAL
            or ground and lang.format("items.inventory.grindingPasses", ground, passes)
            or MESSAGES[code] and lang.text(MESSAGES[code])
            or keyLine(code)
            or tostring(code)
        return msg, (combo or made) and true or false
    end

    addEventHandler("toastShown", root, function(code)
        local msg, long = toastText(code)
        exports.ui:actionTextShow(msg, long and 10000 or 3000)
    end)

    local function itemType(uname)
        return lang.itemType(uname)
    end

    local function vehicleTypeByModel(model)
        return exports.data:vehicleTypeByModel(model)
    end

    local function calibreName(cal)
        return lang.calibreName(cal)
    end

    local function defaultAmmo(cal)
        local list = cal and exports.data:ammoTypesForCalibre(cal)
        return list and list[1] or nil
    end

    local function formatLabel(t, it)
        local name = t and t.name or it.uname
        if clothes and it.uname == "Clothes" then
            name = clothes.label(clothes.skinFor(it.id, it.data))
        elseif it.uname == "Pills" or it.uname == "AutoInjec" or it.uname == "DoctorBag" then
            name = exports.character:medicalLabel(it.uname, name, it.data)
        elseif small and it.uname == "Note" then
            name = small.noteLabel(name, it.data)
        elseif small and it.uname == "CodePart" then
            name = small.codeLabel(name, it.data)
        elseif small and it.uname == "StunGun" then
            name = small.stunLabel(name, it.data)
        elseif small and it.uname == small.LOCKPICK_UNAME then
            name = small.lockpickLabel(name, it.data)
        elseif small and it.uname == "Battery" then
            name = small.carBatteryLabel(
                name,
                small.carBatteryCharge(it.id, it.data),
                small.carBatteryCapacity(it.id, it.data)
            )
        elseif small and it.uname == "Key" then
            name = small.keyLabel(name, it.data, vehicleTypeByModel)
        elseif small and (it.uname == "WheelLock" or it.uname == "Padlock") then
            name = small.lockLabel(name, it.data)
        elseif small and it.uname == "ComboPadlock" then
            name = small.comboLabel(name, it.data)
        elseif gardening and it.uname == gardening.BAG then
            name = gardening.seedLabel(name, gardening.seedsFor(it.id, it.data))
        elseif gas and it.uname == gas.UNAME then
            name = gas.label(name, it.data)
        elseif masks and masks.spec(it.uname) then
            name = masks.label(name, it.uname, it.data, lang.text)
        elseif goggles and goggles.spec(it.uname) then
            name = goggles.label(name, it.uname, it.data, lang.text)
        elseif cooking and cooking.isFood(t) then
            name = cooking.label(t, name, it.data)
        elseif liquids and liquids.isContainer(t) then
            name = liquids.label(t, name, it.data)
        elseif ammo and t then
            local defA = t.categoryData and defaultAmmo(t.categoryData.calibre) or nil
            name = ammo.displayName(t, it.data, itemType, calibreName, defA)
        end
        return string.format("[%02d]%s", t and t.size or 1, name)
    end

    -- Only these types and food handle Use from the inventory (server/use.lua).
    -- Other items are equipped and used with the interact key.
    local INVENTORY_USABLE = { Clothes = true, Note = true, Locator = true, HerpDerp = true, ComboPadlock = true }
    local function usableFromInventory(uname, t)
        return INVENTORY_USABLE[uname] == true or (t ~= nil and t.category == "food")
    end

    -- the radio resource's device logic, read on first use (radio may start after items): false while unreadable
    local radioDevices = nil
    local function radioKindOf(uname)
        if radioDevices == nil then
            local f = fileOpen(":radio/shared/logic/devices.lua", true)
            if not f then
                return nil
            end
            local src = fileRead(f, fileGetSize(f))
            fileClose(f)
            local chunk = src and loadstring(src, "=radio/devices.lua")
            radioDevices = chunk and chunk() or false
        end
        return radioDevices and radioDevices.kindOfItem(uname) or nil
    end
    local radioOn = {} -- item id -> switched on, for the rows' "Turn on" / "Turn off"

    -- a radio carried in the inventory or the bag: its settings panel and its power switch (radio resource);
    -- inTrunk: the row lies in the side container
    local function radioActions(it, actions, inTrunk)
        if inTrunk or not radioKindOf(it.uname) then
            return
        end
        local on = radioDevices.data(it.data).on == 1
        radioOn[tostring(it.id)] = on
        actions[#actions + 1] = { id = "radio:settings", label = lang.text("items.inventory.radioSettings") }
        actions[#actions + 1] = {
            id = "radio:power",
            label = on and lang.text("items.inventory.turnOff") or lang.text("items.inventory.turnOn"),
        }
    end

    -- a row's actions (also the web inventory's, client/webinventory.lua): held is the item in hand (Combine with
    -- it), side and droppable as rowsFor's, inTrunk the row lies in the side container
    local function itemActions(it, t, moveActions, held, side, droppable, inTrunk)
        local actions = { { id = "take", label = lang.text("items.inventory.equip") } }
        if usableFromInventory(it.uname, t) then
            actions[#actions + 1] = { id = "use", label = lang.text("common.action.use") }
        end
        radioActions(it, actions, inTrunk)
        if it.uname == "Key" then
            actions[#actions + 1] = { id = "key:rename", label = lang.text("items.inventory.rename") }
        end
        if droppable then
            actions[#actions + 1] = { id = "drop", label = lang.text("common.inventory.drop") }
        end
        if (apparel and apparel.isWearable(it.uname)) or it.uname == "Clothes" then
            actions[#actions + 1] = { id = "wear", label = lang.text("common.action.wear") }
        end
        if moveActions then
            if moveActions.id then
                actions[#actions + 1] = moveActions
            else
                for _, act in ipairs(moveActions) do
                    actions[#actions + 1] = act
                end
            end
        end
        if held and not side then
            actions[#actions + 1] = { id = "combine", label = lang.text("items.inventory.combine") }
        end
        return actions
    end

    -- "[%02d]%s": the type size then the name, one "<Empty>" per free slot
    -- side: the side container is take-only (a snack machine) or a machine's, where Combine is not offered
    -- droppable: the inventory list, whose rows offer Drop after Equip and Use as inventory-dialog's did (a container's
    -- list had Equip / Move to inventory only)
    local function rowsFor(list, cap, moveActions, emptyAction, side, droppable)
        local rows = {}
        for _, it in ipairs(list or {}) do
            local t = itemType(it.uname)
            rows[#rows + 1] = {
                id = it.id,
                label = formatLabel(t, it),
                actions = itemActions(it, t, moveActions, last and last.held, side, droppable, view == "trunk"),
            }
        end
        local emptyRow = { label = lang.text("items.inventory.emptySlot"), empty = true }
        if emptyAction then
            emptyRow = {
                id = emptyAction.id,
                label = lang.text("items.inventory.emptySlot"),
                actions = { emptyAction },
            }
        end
        for _ = 1, math.max(0, (cap.size or 0) - (cap.used or 0)) do
            rows[#rows + 1] = emptyRow
        end
        return rows
    end

    local function bagName(p)
        local uname = p.capacity and p.capacity.bag and p.capacity.bag.uname
        local t = uname and itemType(uname)
        return t and t.name or lang.text("common.inventory.bag")
    end

    -- refresh: update the list already showing in place (someone else changed the container) instead of opening it;
    -- false when the inventory list is not the one open
    local function open(p, refresh)
        local title, rows
        local bname = bagName(p)
        local tname = p.capacity and p.capacity.trunk and p.capacity.trunk.uname or lang.text("common.part.trunk")
        if view == "trunk" and p.trunk then
            title = string.format("%s (%d/%d)", tname, p.capacity.trunk.used, p.capacity.trunk.size)
            local moveActions = { { id = "move:inventory", label = lang.text("items.inventory.moveToPockets") } }
            if p.bag then
                moveActions[#moveActions + 1] =
                    { id = "move:bag", label = lang.format("items.inventory.moveTo", bname) }
            end
            local emptyAction = last
                    and last.held
                    and not p.takeOnly
                    and { id = "put_held:trunk", label = lang.format("items.inventory.storeIn", tname) }
                or nil
            rows = rowsFor(p.trunk, p.capacity.trunk, moveActions, emptyAction, p.takeOnly or p.machine)
            rows[#rows + 1] = { id = "nav:inventory", label = lang.text("items.inventory.myPockets") .. " >" }
            if p.bag then
                rows[#rows + 1] = { id = "nav:bag", label = bname .. " >" }
            end
            if p.containerWorldItemId and #p.trunk == 0 then
                rows[#rows + 1] = {
                    id = "action:pickup_container:" .. tostring(p.containerWorldItemId),
                    label = "[" .. lang.text("items.inventory.pickUpContainer") .. "]",
                }
            end
        elseif view == "bag" and p.bag then
            title = string.format("%s (%d/%d)", bname, p.capacity.bag.used, p.capacity.bag.size)
            local moveActions = { { id = "move:inventory", label = lang.text("items.inventory.moveToPockets") } }
            if p.trunk and not p.takeOnly then
                moveActions[#moveActions + 1] =
                    { id = "move:trunk", label = lang.format("items.inventory.moveTo", tname) }
            end
            local emptyAction = last
                    and last.held
                    and { id = "put_held:bag", label = lang.format("items.inventory.storeIn", bname) }
                or nil
            rows = rowsFor(p.bag, p.capacity.bag, moveActions, emptyAction)
            rows[#rows + 1] = { id = "nav:inventory", label = lang.text("items.inventory.myPockets") .. " >" }
            if p.trunk then
                rows[#rows + 1] = { id = "nav:trunk", label = tname .. " >" }
            end
        else
            view = "inventory"
            title = lang.format("items.inventory.pocketsCount", p.capacity.inv.used, p.capacity.inv.size)
            local moveActions = {}
            if p.bag then
                moveActions[#moveActions + 1] =
                    { id = "move:bag", label = lang.format("items.inventory.moveTo", bname) }
            end
            if p.trunk and not p.takeOnly then
                moveActions[#moveActions + 1] =
                    { id = "move:trunk", label = lang.format("items.inventory.moveTo", tname) }
            end
            local emptyAction = last
                    and last.held
                    and { id = "put_held:inventory", label = lang.text("items.inventory.storeInPockets") }
                or nil
            rows = rowsFor(p.inventory, p.capacity.inv, #moveActions > 0 and moveActions or nil, emptyAction, nil, true)
            if p.bag then
                rows[#rows + 1] = { id = "nav:bag", label = bname .. " >" }
            end
            if p.trunk then
                rows[#rows + 1] = { id = "nav:trunk", label = tname .. " >" }
            end
            -- upstream's extra list items (AddInventoryListItem): radio.pwn's "Radio" is gone, a radio is an item
            -- with its own "Radio settings" now; skills.pwn's "Skills" is the HUD's skill bars (hud/client/main.lua)
        end
        if refresh then
            return exports.ui:listUpdate("inventory", rows, title)
        end
        exports.ui:listOpen("inventory", title, rows)
        return true
    end

    -- Equip and Use close the dialog; the server answers each with a refreshed inventory (inventoryOpened), which would
    -- reopen it, so refreshes inside this window only update `last`.
    local CLOSE_QUIET_MS = 1500
    local quietUntil = 0

    addEventHandler("inventoryOpened", root, function(p)
        -- the web inventory shows it, unless this client has no page for it (or the list stood in for one that was
        -- not ready yet and is still open: it keeps the container it showed until it closes)
        if web and not listShowing() and web.takes(p) then
            return
        end
        -- a pushed refresh (another player changed the container open here) only updates a list already showing
        if p.refresh and not listShowing() then
            return
        end
        if p.trunk and (not last or p.trunkContainerId ~= last.trunkContainerId) then
            view = "trunk"
        end
        last = p
        if not p.trunk and view == "trunk" then
            view = "inventory"
        end
        if getTickCount() < quietUntil then
            return
        end
        open(p, p.refresh)
    end)

    local KEY_NAME_DIALOG = "items:keyname"
    local renamingKey = nil -- the Key's item id the name dialog was opened for

    addEventHandler("uiDialogResponded", root, function(id, accepted, text)
        if id ~= KEY_NAME_DIALOG or not renamingKey then
            return
        end
        local itemId = renamingKey
        renamingKey = nil
        if accepted then
            triggerServerEvent("keyRenamed", localPlayer, itemId, tostring(text or ""))
        end
    end)

    -- a row's action (rowId: the item id), from the list or from the web inventory (fromWeb: no list to close, the
    -- web inventory closes itself where the list did for a dialog or a panel)
    local function runAction(rowId, actionId, fromWeb)
        if actionId == "take" then
            triggerServerEvent("itemTakeRequested", localPlayer, rowId)
            if not fromWeb then
                quietUntil = getTickCount() + CLOSE_QUIET_MS
                exports.ui:listClose()
            end
        elseif actionId == "drop" then
            -- into the hand, then the drop key's drop (server/containers.lua)
            triggerServerEvent("itemTakeRequested", localPlayer, rowId, "drop")
            if not fromWeb then
                quietUntil = getTickCount() + CLOSE_QUIET_MS
                exports.ui:listClose()
            end
        elseif actionId == "use" then
            triggerServerEvent("itemUseRequested", localPlayer, rowId)
            if not fromWeb then
                quietUntil = getTickCount() + CLOSE_QUIET_MS
                exports.ui:listClose()
            end
        elseif actionId == "wear" then
            triggerServerEvent("itemWearRequested", localPlayer, rowId)
        elseif actionId == "move:bag" then
            triggerServerEvent("itemContainerMoveRequested", localPlayer, rowId, "bag")
        elseif actionId == "move:trunk" then
            triggerServerEvent("itemContainerMoveRequested", localPlayer, rowId, "trunk")
        elseif actionId == "move:inventory" then
            triggerServerEvent("itemContainerMoveRequested", localPlayer, rowId, "inventory")
        elseif actionId == "put_held:bag" then
            triggerServerEvent("itemPutAwayRequested", localPlayer, "bag")
        elseif actionId == "put_held:trunk" then
            triggerServerEvent("itemPutAwayRequested", localPlayer, "trunk")
        elseif actionId == "put_held:inventory" then
            triggerServerEvent("itemPutAwayRequested", localPlayer, "inventory")
        elseif actionId == "combine" then
            triggerServerEvent("combineRequested", localPlayer, rowId)
        elseif actionId == "key:rename" then
            renamingKey = tonumber(rowId)
            if not fromWeb then
                exports.ui:listClose()
            end
            exports.ui:dialogOpen(
                KEY_NAME_DIALOG,
                "input",
                lang.text("items.lock.renameKey"),
                lang.text("items.lock.nameKeyPrompt"),
                lang.text("common.prompt.accept"),
                lang.text("common.action.cancel")
            )
        elseif actionId == "radio:settings" then
            if not fromWeb then
                exports.ui:listClose()
            end
            exports.radio:panelOpen("item:" .. tostring(rowId))
        elseif actionId == "radio:power" then
            -- the server answers with a refreshed inventory, whose row then reads the other way
            triggerServerEvent(
                "radioSettingChanged",
                localPlayer,
                "item:" .. tostring(rowId),
                "on",
                not radioOn[tostring(rowId)]
            )
        end
    end

    addEventHandler("uiListActionSelected", root, function(listId, rowId, actionId)
        if listId ~= "inventory" then
            return
        end
        if actionId == "select" then
            if rowId == "nav:bag" then
                view = "bag"
            elseif rowId == "nav:trunk" then
                view = "trunk"
            elseif rowId == "nav:inventory" then
                view = "inventory"
            elseif string.match(rowId, "^action:pickup_container:(%d+)$") then
                local itId = tonumber(string.match(rowId, "^action:pickup_container:(%d+)$"))
                triggerServerEvent("containerPickupRequested", localPlayer, itId)
                return exports.ui:listClose()
            end
            if last then
                open(last)
            end
        else
            runAction(rowId, actionId)
        end
    end)

    local function drawPanel(x, y, w, h)
        dxDrawRectangle(x, y, w, h, tocolor(0, 0, 0, 215))
        dxDrawLine(x, y, x + w, y, tocolor(190, 190, 190, 255))
        dxDrawLine(x, y + h, x + w, y + h, tocolor(190, 190, 190, 255))
        dxDrawLine(x, y, x, y + h, tocolor(190, 190, 190, 255))
        dxDrawLine(x + w, y, x + w, y + h, tocolor(190, 190, 190, 255))
    end

    -- Tiles: a title bar on top of a see-through square (the preview model shows through, upstream filled the
    -- tile 0xFFFFFF08) and a caption below, two columns by three rows to the right of the dialog, and the goggles'
    -- tile (the port's own slot) in a third column beside the head and the face.
    local TILE_TITLE_H, TILE_CAPTION_H = 14, 20
    local function getLayout()
        local sw, sh = guiGetScreenSize()
        local s = sh / 480
        local dialogW, dialogH = 280 * s, 203 * s
        local dialogX, dialogY = (sw - dialogW) / 2, (sh - dialogH) / 2
        local L = { s = s, panelW = 135 * s, panelH = dialogH, panelY = dialogY, gearY = dialogY }
        L.panelX = dialogX - L.panelW - 10 * s
        L.gearX = dialogX + dialogW + 10 * s
        L.tileW, L.tileH, L.gap = 65 * s, 65 * s, 6 * s
        L.titleH, L.captionH = TILE_TITLE_H * s, TILE_CAPTION_H * s
        L.pitchX, L.pitchY = L.tileW + L.gap, L.tileH + L.captionH + L.gap
        return L
    end

    local function gearSlots()
        local gear = last.gear or {}
        return {
            { id = "hat", name = SLOT_NAMES.hat, item = gear.hat, col = 0, row = 0 },
            { id = "mask", name = SLOT_NAMES.mask, item = gear.mask, col = 1, row = 0 },
            { id = "eyes", name = SLOT_NAMES.eyes, item = gear.eyes, col = 2, row = 0 },
            { id = "held", name = SLOT_NAMES.held, item = last.held, col = 0, row = 1 },
            { id = "holster", name = SLOT_NAMES.holster, item = gear.holster, col = 1, row = 1 },
            { id = "armour", name = SLOT_NAMES.armour, item = gear.armour, col = 0, row = 2 },
            {
                id = "bag",
                name = SLOT_NAMES.bag,
                item = (last.capacity and last.capacity.bag) or gear.parachute,
                col = 1,
                row = 2,
            },
        }
    end

    local function tileRect(L, sl)
        return L.gearX + sl.col * L.pitchX, L.gearY + sl.row * L.pitchY, L.tileW, L.tileH
    end

    -- upstream caption: the item name in capitals, "<EMPTY>", the hand slot as "(size) NAME" with weapon state
    local function tileCaption(sl)
        if not sl.item then
            return string.upper(lang.text("items.inventory.emptySlot"))
        end
        local t = itemType(sl.item.uname)
        local name = t and t.name or sl.item.uname
        if sl.id == "held" then
            local state = (formatLabel(t, sl.item):gsub("^%[%d+%]", ""))
            name = string.format("(%02d) %s", t and t.size or 1, state)
        end
        if sl.id == "armour" and type(sl.item.data) == "table" and sl.item.data.ap then
            name = string.format("%s (%d)", name, sl.item.data.ap)
        end
        if sl.id == "mask" and masks then
            name = masks.label(name, sl.item.uname, sl.item.data, lang.text)
        end
        if sl.id == "eyes" and goggles then
            name = goggles.label(name, sl.item.uname, sl.item.data, lang.text)
        end
        return string.upper(name)
    end

    -- The health panel's status rows under the needs (also the web inventory's vitals), { text, colour, tone }:
    -- upstream ShowPlayerHealthInfo: "Food Infect" and "Wound Infect" in red, each active drug in yellow (#94)
    local function statusRows(stats)
        local extra = {}
        local infection = type(stats.infection) == "table" and stats.infection or {}
        if infection.food then
            extra[#extra + 1] = { lang.text("items.inventory.foodInfect"), tocolor(255, 0, 0, 255), "bad" }
        end
        if infection.wound then
            extra[#extra + 1] = { lang.text("items.inventory.woundInfect"), tocolor(255, 0, 0, 255), "bad" }
        end
        -- poison from the toxic cloud: its level, amber while it only shows and red once it costs health
        local toxic = math.floor((tonumber(stats.toxic) or 0) + 0.5)
        if toxic >= 1 then
            local colour = toxic >= 40 and tocolor(255, 0, 0, 255) or tocolor(200, 220, 60, 255)
            extra[#extra + 1] =
                { lang.format("items.inventory.poison", toxic), colour, toxic >= 40 and "bad" or "warn" }
        end
        local drugs = type(stats.drugs) == "table" and stats.drugs or {}
        -- character's drug ids (stats.drugs keys) and the key of each one's name
        local DRUG_NAMES = {
            { "Antibiotic", "common.drugs.antibiotic" },
            { "Painkill", "common.drugs.painkill" },
            { "Lsd", "items.drug.lsd" },
            { "Air", "common.drugs.air" },
            { "Morphine", "character.drugs.morphine" },
            { "Adrenaline", "character.drugs.adrenaline" },
            { "Heroin", "common.drugs.heroin" },
        }
        for _, d in ipairs(DRUG_NAMES) do
            if drugs[d[1]] then
                extra[#extra + 1] = { lang.text(d[2]), tocolor(255, 255, 0, 255), "warn" }
            end
        end
        return extra
    end

    -- the wounds the character carries on each body part (upstream GetPlayerWoundsPerBodypart): woundParts counts
    -- torso, groin, left arm, right arm, left leg, right leg, head
    local function bodyParts(stats)
        local wp = type(stats.woundParts) == "table" and stats.woundParts or {}
        local function on(i)
            return tonumber(wp[i]) or 0
        end
        -- lang:begin
        return {
            { name = "items.body.head", count = on(7) },
            { name = "items.body.torso", count = on(1) },
            { name = "items.body.armRight", count = on(4) },
            { name = "items.body.armLeft", count = on(3) },
            { name = "items.body.groin", count = on(2) },
            { name = "items.body.legRight", count = on(6) },
            { name = "items.body.legLeft", count = on(5) },
        }
        -- lang:end
    end

    -- bleed is only ever dealt with to two decimals: what reads 0.00 is no bleeding
    local function isBleeding(bleed)
        return string.format("%.2f", bleed) ~= "0.00"
    end

    -- hunger and thirst: red under 20, amber under 50
    local function needTone(v)
        return v < 20 and "bad" or (v < 50 and "warn" or "ok")
    end

    local function koChance(stats)
        local wounds, bleed = stats.wounds or 0, stats.bleed or 0
        return math.min(100, (wounds + 1) * 0.2 * ((bleed * 50) + 1) * 10)
    end

    local function renderBodyPanel(px, py, pw, ph, s)
        local extra = statusRows(charStats)
        -- seven body parts, bleed, hunger and thirst, the status rows and the footer: the panel grows past its usual
        -- height when every row would not fit (a stack of drugs dropped the last ones)
        local lineH = 13 * s
        ph = math.max(ph, 22 * s + (10 + #extra) * lineH + 4 * s + 22 * s)
        drawPanel(px, py, pw, ph)
        dxDrawRectangle(px, py, pw, 18 * s, tocolor(50, 50, 50, 255))
        dxDrawText(
            lang.text("items.inventory.healthStatus"),
            px,
            py,
            px + pw,
            py + 18 * s,
            tocolor(255, 255, 255, 255),
            1.0 * s,
            "default-bold",
            "center",
            "center"
        )

        local bleed = charStats.bleed or 0
        local food, thirst = charStats.food or 100, charStats.thirst or 100
        local parts = bodyParts(charStats)

        local startY = py + 22 * s
        for i, pt in ipairs(parts) do
            local col = pt.count > 0 and tocolor(255, 60, 60, 255) or tocolor(220, 220, 220, 255)
            dxDrawText(
                string.format("%s: %d", lang.text(pt.name), pt.count),
                px + 8 * s,
                startY + (i - 1) * lineH,
                px + pw,
                startY + i * lineH,
                col,
                0.9 * s,
                "default-bold"
            )
        end

        local statusY = startY + #parts * lineH + 4 * s
        -- what reads 0.00 is green
        local bleedText = lang.format("items.inventory.bleed", bleed)
        local bleedCol = isBleeding(bleed) and tocolor(255, 60, 60, 255) or tocolor(50, 220, 50, 255)
        dxDrawText(bleedText, px + 8 * s, statusY, px + pw, statusY + lineH, bleedCol, 0.85 * s, "default-bold")
        local function needCol(v)
            local tone = needTone(v)
            return tone == "bad" and tocolor(255, 60, 60, 255)
                or (tone == "warn" and tocolor(255, 200, 50, 255) or tocolor(50, 220, 50, 255))
        end
        local needs = {
            lang.format("items.inventory.hunger", math.floor(food)),
            lang.format("items.inventory.thirst", math.floor(thirst)),
        }
        for i, text in ipairs(needs) do
            local y = statusY + lineH * i
            dxDrawText(
                text,
                px + 8 * s,
                y,
                px + pw,
                y + lineH,
                needCol(i == 1 and food or thirst),
                0.85 * s,
                "default-bold"
            )
        end

        local footerY = py + ph - 18 * s
        for i, row in ipairs(extra) do
            local y = statusY + lineH * (i + 2)
            dxDrawText(row[1], px + 8 * s, y, px + pw, y + lineH, row[2], 0.85 * s, "default-bold")
        end
        dxDrawRectangle(px, footerY, pw, 18 * s, tocolor(50, 50, 50, 255))
        dxDrawText(
            lang.format("items.inventory.unconscious", koChance(charStats)),
            px,
            footerY,
            px + pw,
            footerY + 18 * s,
            tocolor(255, 255, 255, 255),
            0.85 * s,
            "default-bold",
            "center",
            "center"
        )
    end

    local function drawTileFrame(x, y, w, h)
        dxDrawRectangle(x, y, w, h, tocolor(255, 255, 255, 8))
        dxDrawLine(x, y, x + w, y, tocolor(190, 190, 190, 255))
        dxDrawLine(x, y + h, x + w, y + h, tocolor(190, 190, 190, 255))
        dxDrawLine(x, y, x, y + h, tocolor(190, 190, 190, 255))
        dxDrawLine(x + w, y, x + w, y + h, tocolor(190, 190, 190, 255))
    end

    -- Draws the six tiles and hands the models to the preview module, which draws them in world space under the
    -- see-through tile centres on the next pre-render.
    local function renderGearTiles(L)
        local s = L.s
        local white, grey = tocolor(255, 255, 255, 255), tocolor(150, 150, 150, 255)
        local entries = {}
        for _, sl in ipairs(gearSlots()) do
            local tx, ty, tw, th = tileRect(L, sl)
            drawTileFrame(tx, ty, tw, th)
            dxDrawRectangle(tx, ty, tw, L.titleH, tocolor(70, 70, 70, 255))
            local slotName = lang.text(sl.name)
            dxDrawText(slotName, tx, ty, tx + tw, ty + L.titleH, white, 0.85 * s, "default-bold", "center", "center")
            local t = sl.item and itemType(sl.item.uname)
            if t and preview and models then
                local area = preview.logic.area(tx, ty, tw, th, L.titleH)
                entries[#entries + 1] = { model = models.forType(t), area = area, itemType = t }
            end
            local cx0, cx1, cy0, cy1 = tx - 5 * s, tx + tw + 5 * s, ty + th + 2 * s, ty + th + L.captionH
            local col = sl.item and white or grey
            dxDrawText(tileCaption(sl), cx0, cy0, cx1, cy1, col, 0.65 * s, "default-bold", "center", "top", true, true)
        end
        if preview then
            preview.show(entries)
        end
    end

    addEventHandler("onClientRender", root, function()
        if not listShowing() then
            if preview then
                preview.hide()
            end
            return
        end
        local L = getLayout()
        renderBodyPanel(L.panelX, L.panelY, L.panelW, L.panelH, L.s)
        renderGearTiles(L)
    end)

    addEventHandler("onClientClick", root, function(btn, pressState, mx, my)
        if btn ~= "left" or pressState ~= "down" or not listShowing() then
            return
        end
        local L = getLayout()
        for _, sl in ipairs(gearSlots()) do
            local tx, ty, tw, th = tileRect(L, sl)
            if mx >= tx and mx <= tx + tw and my >= ty and my <= ty + th then
                if sl.id == "bag" and last.bag then
                    view = (view == "bag") and "inventory" or "bag"
                    open(last)
                elseif sl.id == "held" and last.held then
                    local target = (view == "bag" and "bag") or (view == "trunk" and "trunk") or nil
                    triggerServerEvent("itemPutAwayRequested", localPlayer, target)
                elseif sl.id ~= "bag" and sl.id ~= "held" then
                    local isEquipped = last.gear and last.gear[sl.id]
                    if isEquipped then
                        triggerServerEvent("itemUnwearRequested", localPlayer, sl.id)
                    elseif
                        last.held
                        and (
                            (apparel and apparel.slotFor(last.held.uname) == sl.id)
                            or (sl.id == "armour" and last.held.uname == "Clothes")
                        )
                    then
                        if last.held.uname == "Clothes" then
                            exports.ui:listClose()
                        end
                        triggerServerEvent("itemWearRequested", localPlayer, last.held.id)
                    end
                end
                break
            end
        end
    end)

    addEventHandler("uiListClosed", root, function(listId)
        if listId == "inventory" then
            if last and last.trunk then
                triggerServerEvent("trunkCloseRequested", localPlayer)
            end
            view = "inventory"
            last = nil
        end
    end)

    -- a restart of items forgets on the server who has a trunk open (the lid could then be shut on a viewer), while
    -- the list lives in ui and would stay up: it goes with the resource
    addEventHandler("onClientResourceStop", resourceRoot, function()
        if last then
            exports.ui:listClose()
        end
    end)

    -- what the web inventory shares with the list: its labels, row actions, toast texts and health panel
    if web then
        web.bind({
            fallback = function(p)
                last = p
                view = p.trunk and "trunk" or "inventory"
                open(p, false)
            end,
            itemType = itemType,
            formatLabel = formatLabel,
            itemActions = itemActions,
            bagName = bagName,
            runAction = runAction,
            toastText = toastText,
            slotNames = SLOT_NAMES,
            stats = function()
                return charStats
            end,
            statusRows = statusRows,
            bodyParts = bodyParts,
            isBleeding = isBleeding,
            needTone = needTone,
            koChance = koChance,
        })
    end
end
