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
        HANDS_FULL = "You are already holding an item",
        LIQUID_EMPTY = "It is empty",
        CARRY_NO_VEHICLE = "Put that down before getting in",
        WHEEL_LAY = "Lay the wheel beside the vehicle, then hold a Tyre Wrench to fit it.",
        NOT_IN_WORLD = "It is gone",
        CONTAINER_FULL = "Extra slots required",
        PUT_AWAY = "Put away",
        BAG_WORN = "You put on the bag",
        BAG_SLOT_USED = "You already wear a bag",
        NOT_HELD = "Nothing in hand",
        NOBODY_NEAR = "Nobody is close enough",
        TARGET_BUSY = "They cannot take it right now",
        TARGET_HANDS_FULL = "Their hands are full",
        GAVE_ITEM = "You handed it over",
        GOT_ITEM = "You were handed an item",
        ATE = "You ate it",
        NOT_HUNGRY = "You are not hungry",
        NOT_THIRSTY = "You are not thirsty",
        DB_ERROR = "Server error",
        NOT_OWNER = "Not yours",
        NOT_OWNED = "Not yours",
        NOT_IN_CONTAINER = "It is not there any more",
        SELF_CONTAINMENT = "It does not fit inside itself",
        WEAPNOAMMOL = "There is no ammo loaded in this weapon",
        WEAPAUNLOAD = "Weapon is already unloaded",
        AMWRONGCALI = "Calibre does not match weapon",
        AMDIFFATYPE = "Ammo type does not match weapon's loaded ammo",
        AMMIXINTINS = "You cannot mix two ammo types in one tin",
        CUFFED = "Handcuffed player",
        UNCUFFED = "Removed handcuffs",
        DISARMED = "Disarmed player",
        EQUIPPED = "Equipped",
        REMOVED = "Removed",
        NOT_WEARABLE = "This item cannot be worn",
        PARABAGWORN = "You can't wear a parachute while you are wearing a bag",
        PARAWORN = "You are already wearing a parachute",
        BAGPARAWORN = "You can't wear a bag while you are wearing a parachute",
        NOT_WORN = "Nothing equipped in that slot",
        INVENTORY_FULL = "Pockets are full",
        TOO_BIG = "Too big to put away, it goes in a vehicle or a box",
        -- the snack machine (server/vending.lua)
        TAKE_ONLY = "Nothing goes back into the machine",
        GLASS_INTACT = "The glass is in the way, break it first",
        CLOTHESWRGE = "Wrong gender for clothes",
        CLOTHES_ON_DUTY = "Go off duty before changing clothes",
        -- Cooking (#95): upstream's texts where it had one
        FIRELITSTAR = "Food added\n1 minute cook time",
        BBQFOODADDE = "Food added",
        BBQALREADYC = "Food already cooked",
        BBQADDPETRO = "1L of petrol added\n10 BBQ uses",
        BBQFUELEMPT = "Needs fuel from a Petrol Can",
        BBQLITSTART = "BBQ Lit\nCook time: 30 seconds",
        PETROLEMPTY = "Petrol can empty",
        BBQ_FULL = "The grill is full",
        BBQ_LIT = "It is already lit",
        BUSY = "Something is already cooking",
        COOKING = "Still cooking",
        -- Vehicles
        TRUNKLOCKED = "Trunk is locked",
        NO_TRUNK = "This vehicle has no trunk",
        NO_GLOVEBOX = "This vehicle has no glovebox",
        GLOVEBOX_SMALL = "Only small items fit in the glovebox",
        TRUNK_SHUT = "Open the trunk first",
        DOORLOCKED = "Door is locked",
        LOCKUSECROW = "This vehicle is locked. Pick the lock, or force it with a Screwdriver",
        LOCKCUSTOML = "This vehicle has a custom lock, you need a key to open it",
        LOCKNODOORS = "This vehicle does not have doors to lock",
        LOCKALREADY = "This vehicle already has a lock",
        LOCKCHNDOOR = "A lock and chain only fits a vehicle without doors, use a Locksmith Kit",
        LOCKCHNOKEY = "That lock and chain has no key.",
        LOCKCHNREKEY = "The padlock is locked onto the chain and can't be re-keyed.",
        LOCKCHN_LOCKED = "Locked with the lock and chain.",
        LOCKPADNOKEY = "That padlock has no key. Use a Locksmith Kit on it first.",
        COMBOSHUT = "Open the padlock first: its shackle goes through the chain.",
        PADLOCK_CODE_SET = "Code set.",
        LOCKVNOLOCK = "This vehicle does not have a lock",
        LOCKKEYNCUT = "This key is not cut for any lock",
        LOCKKEYNFIT = "This key does not fit this lock",
        NEEDANOTOOL = "You need another tool to continue repairing this vehicle",
        LOCKED = "Vehicle locked",
        UNLOCKED = "Vehicle unlocked",
        LOCKBROKEN = "Lock broken",
        DOORARMOURED = "The door is armoured: its lock cannot be reached",
        LOCKBUSTED = "This lock has been forced. It does not lock any more",
        LOCKBUSTDONE = "Lock forced. It will never lock again",
        TRUNKBUSTDONE = "Trunk lock forced. The trunk will never lock again",
        LOCKBUSTNO = "There is nothing here for a Screwdriver to turn",
        LOCKPICKKEYPAD = "A keypad only yields to an Electronic Lock Pick Kit",
        LOCKPICKBUSY = "Someone is already working on this lock",
        LOCKPICKFLAT = "The Electronic Lock Pick Kit is flat: press [F] at a Tool Battery with it in hand",
        LOCKPICKFULL = "The Electronic Lock Pick Kit is already fully charged",
        LOCKPICKCHARGED = "Electronic Lock Pick Kit charged",
        LOCKPICKREACH = "You cannot reach the lock from here",
        SCREWDRIVERSPENT = "The Screwdriver's tip is twisted off",
        CONTAINERLOCKED = "It is locked. A Lock Pick Kit opens it, or a Crowbar forces the hasp",
        CONTAINERLOCKEDHARD = "It is locked, and too well for a Crowbar. It takes a Lock Pick Kit",
        CONTAINERUNLOCKED = "The lock is off. Open it",
        NO_KEY = "No key. With a Lock Pick Kit or a Screwdriver in hand, hold the engine key to work on the ignition",
        IGN_NEED_SCREWDRIVER = "The ignition has been forced: only a Screwdriver turns it now",
        IGN_SPARK = "The wires spark. Twist them again",
        IGN_BUSTDONE = "Ignition forced. Any Screwdriver starts it now, and no key ever will",
        IGN_HOTWIRED = "Hotwired. Twist the wires to start it from now on",
        IGN_CUTTING = "Cutting a key to the ignition barrel...",
        KEY_CRAFTED_HOTWIRED = "Key cut. It will not start the engine until the wiring is put back",
        IGN_RESTORED = "The wiring is back as it was. A key works again",
        IGN_FUSED = "A fuse blew in this loom. Give it a few minutes",
        IGN_NEED_COVER = "You need a Screwdriver in hand to pry the column cover off",
        GASB_MOUNTED = "You mounted the gas bottle",
        GASB_REMOVED = "You took the gas bottle off",
        GASB_SLOTFULL = "There is a bottle on that mount already",
        GASB_NONE = "There is no bottle on that mount",
        WELD_NOPANEL = "Attach a defence first, then weld it on with the torch",
        WELD_NOGAS = "The gas hooked up to the Welder has too little left for this defence",
        WELD_NOCYLINDER = "Hook a Gas Cylinder or Gas Bottle up to the Welder",
        HOSE_ON = "Hooked up to the Welder",
        HOSE_OFF = "Unhooked from the Welder",
        HOSE_NOWELDER = "Lay a Welder down within 2.5 metres of it first",
        WELD_NOPOWER = "The Welder needs a fuelled Generator within 8 metres",
        WELDED = "Panel welded on",
        WELD_NOSLOTS = "This vehicle takes no defences",
        WELD_TORCH = "Lay the Welder down and take its torch",
        TORCH_STOWED = "The torch went back on the Welder",
        ATTACHED = "Defence attached: weld it on to fortify",
        ATTACH_MISS = "Aim at the trailer",
        ATTACH_DOOR_ONLY = "A door only goes on the trailer's door",
        ATTACH_NOT_DOOR = "Only a door goes on the trailer's door",
        ATTACH_UNSUPPORTED = "It would hang off the trailer there",
        ATTACH_BLOCKS_DOOR = "It would block the door",
        ATTACH_CLASH = "It would hit another defence",
        ATTACH_NOT_METAL = "Only metal defences can be welded on",
        ATTACH_NOT_DEFENCE = "Hold a defence to attach it",
        ATTACH_FAR = "Get closer to where it goes",
        PRIED = "Panel pried off",
        PRY_WELDED = "A welded panel will not come off with a crowbar, grind it off with an Angle Grinder",
        GRIND_NOPANEL = "No welded panel within reach to grind",
        NO_BATTERY = "The engine won't turn over: there is no battery",
        BATTERY_FLAT = "The battery is flat",
        BONNET_LOCKED = "The bonnet is locked: unlock the vehicle first",
        NO_BATTERY_IN = "There is no battery under the bonnet",
        BATTERY_ALREADY = "There is already a battery under the bonnet",
        BONNET_SHUT = "Open the bonnet first",
        COWL_LOCKED = "The engine cover is locked: unlock the vehicle first",
        COWL_SHUT = "Open the engine cover first",
        BATTERY_FITTED = "Battery fitted",
        BATTERY_PLACED = "Battery placed loose: tighten it with a Ratchet",
        BATTERY_UNBOLTED = "Battery unbolted: the car will not start until you tighten it",
        BATTERY_TIGHTENED = "Battery tightened",
        STARTER_BAD = "The engine won't turn over: the starter motor is dead",
        STARTER_OK = "The starter motor works, there is nothing to replace",
        STARTER_ENGINE_ON = "Switch the engine off first",
        STARTER_FITTED = "Starter motor replaced",
        STARTER_PLACED = "Starter motor placed loose: tighten it with a Ratchet",
        STARTER_REMOVED = "Starter motor taken out",
        STARTER_IN = "The starter motor is still in",
        STARTER_UNBOLTED = "Starter motor unbolted: the car will not start until you tighten it",
        STARTER_TIGHTENED = "Starter motor tightened",
        TIGHTEN_BATTERY = "Tighten the battery: the car will not start",
        TIGHTEN_STARTER = "Tighten the starter motor: the car will not start",
        ENGINE_RATCHET = "You need a Ratchet",
        GRIND_NOBATTERY = "The Angle Grinder needs a charged Tool Battery in your pockets or bag",
        GRIND_NODISC = "The Angle Grinder needs a Grinding Disc in your pockets or bag",
        GRIND_CUT = "The panel's welds are cut through and it comes off",
        KEY_CRAFTED = "Key crafted",
        REFUELLED = "Refuelled",
        REPAIRED = "Vehicle repaired",
        PART_NOT_HERE = "Stand by the matching part of an unlocked, parked vehicle",
        PART_SLOT_TAKEN = "There is a part there already. Take it off with a Ratchet first",
        PART_MISSING = "There is no part left there to take off",
        PART_WRENCH = "Hold a Ratchet to take a body part off",
        PUSH_TOO_HEAVY = "Too heavy to push. A higher Strength skill moves heavier vehicles.",
        PUSH_HANDBRAKE = "The handbrake is on. Get in and release it first.",
        PART_REMOVED = "Body part taken off",
        PART_INSTALLED = "Body part fitted loosely, tighten it with a Ratchet or it will shake off",
        PART_SECURED = "Body part tightened",
        PART_FAILED = "Could not change the body part, your items are kept",
        TANKFULL = "Tank is full",
        CANFULL = "Petrol can is full",
        EMPTY = "Empty",
        NO_FUEL = "Out of fuel",
        ENGINE_BROKEN = "Engine is broken",
        ENGINE_STALL = "Engine stalled",
        TRAILER_ATTACHED = "Trailer attached",
        TRAILER_DETACHED = "Trailer detached",
        VEH_FULL_REPAIR = "Vehicle is already fully repaired",
        CONTAINER_NOT_EMPTY = "Container is not empty",
        PICKED_UP = "Picked up",
        CRAFTED = "Crafted",
        DECONSTRUCTED = "Deconstructed",
        NO_RECIPE = "Cannot craft these items",
        NEED_TOOL = "Missing required tool",
        KEYPAD_ALREADY = "Keypad already installed",
        KEYPAD_HACKED = "Keypad hacked",
        KEYPAD_INSTALLED = "Keypad installed",
        ACCESS_GRANTED = "Access granted",
        WRONG_PASSCODE = "Incorrect passcode",
        LOCKUP_OPEN = "Unlocked: the lockup's door lets you in now",
        DOOR_OPENED = "Opened",
        DOOR_CLOSED = "Closed",
        DEFENCE_BUILT = "Defence built",
        DEFENCE_REMOVED = "Defence removed",
        DEFENCE_NO_DROP_SPACE = "No clear space nearby. Make room before removing this defence.",
        DEFENCE_CHANGED = "The defence changed while you worked on it. Try again.",
        ITEM_NO_DROP_SPACE = "No clear space to place this item.",
        ITEM_WALL_BLOCKED = "Blocked by a wall. Move around to reach the item.",
        DEFENCE_FRONT = "You can only remove a defence from the inside",
        DEFENCE_BELOW = "You can't remove a flat defence from below",
        DEFENCE_REACH = "Stand right behind the defence to remove it",
        DEFENCE_NOT_OWNER = "Only whoever built this frame can open or close its roof",
        DEFENCE_ROOF_BELOW = "Open or close the roof from below it",
        DEFENCE_ADJUST_OWNER = "Only its builder can adjust this",
        DEFNOTMOVAB = "You cannot install a motor on that type of defence",
        DEFINSTMOTO = "Motor installed to defence",
        DEFNEEDMOTO = "You must install a motor before installing a keypad!",
        DEFINSTKEYP = "Keypad installed to defence",
        DEFINSTADKP = "Advanced Keypad installed to defence",
        DEFMOVINGIT = "Moving defence, please stand back.",
        DEFCODEZERO = "Leaving the code at 0 will allow the code to be set again.",
        PLOTPOLEENT = "Entering claimed territory",
        LOCATORDIS = "Unable to trace the mobile phone",
        LOCATORSYNC = "Locator synced, you can now locate the phone.",
        STUNGUNCHAR = "Stun Gun Charged",
        MASK_SPENT = "Your mask is used up and falls apart",
        FILTER_SPENT = "Your mask's filter is spent",
        FILTER_FITTED = "Fresh filter fitted",
        FILTER_NO_MASK = "Wear a respirator or a gas mask to fit a filter",
        GOGGLES_FLAT = "The goggles' battery is flat: use a Tool Battery from your hand to change it",
        GOGGLES_BATTERY = "Battery changed: the old one is in your hand",
        GOGGLES_NO_GAIN = "The battery in the goggles holds as much as this one",
        GOGGLES_TOOL_FLAT = "That Tool Battery is flat",
        STUNGUNOUTC = "Out of charge",
        MOLOPOURBOT = "Fuel poured in bottle",
        FUELNOTPETR = "Fuel can does not contain petrol",
        BODYDECOMPD = "The body has decomposed too much to harvest",
        FISHFISHING = "Fishing...\nPress [F] to cancel",
        FISHLINETUG = "The line is tugging...",
        FISHNCLOSER = "You need to be closer to the water",
        FISHUNLUCKY = "Unlucky!",
        POTADDSEEDS = "Added seeds to plant pot",
        POTADDWATER = "Added 1 water to plant pot",
        POTBOTEMPTY = "Bottle is empty",
        POTBOTNOWAT = "Bottle does not contain water",
        POTHARVESTE = "Plant harvested",
        POTINVASEED = "Invalid seed type.",
        POTNOACPLNT = "Pot doesn't contain an active plant.",
        POTNOTGROWN = "The plant has not fully grown yet.",
        LOCKERFRONT = "Open the locker from the front, facing its door",
        BAGSEALED = "Put the bag down to tear it open",
        BODYHARVEST = "The body has already been harvested of the edible (tasty) parts",
        ITEMTWKFINI = "Tweaking finished",
        ITEMTWKMOVE = "Cannot move item with players nearby",
        ITEMTWKTFAR = "Too far from original build position",
        ITEMTWKBLOC = "You are blocking an item from being built, please stand back",
        PLOTPOLEEXT = "Leaving claimed territory",
    }
    -- lang:end
    -- the gear tiles' titles (upstream's captions)
    -- lang:begin
    local SLOT_NAMES = {
        hat = "HEAD",
        mask = "FACE",
        eyes = "EYES",
        held = "HAND",
        holster = "HOLSTER",
        armour = "TORSO",
        bag = "BACK",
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
            triggerServerEvent("inventoryOpenRequested", localPlayer)
        end
    end)

    -- an upstream language key (explosives' ARMEDBOMB, world's NEARBYKEYP...): data's line in the player's language
    local function upstreamLine(code)
        if type(code) ~= "string" or not code:match("^[A-Z][A-Z0-9_]+$") then
            return nil
        end
        local line = exports.data:t(lang.code(), code)
        return type(line) == "string" and line ~= "" and line ~= code and line:gsub("^ >  ", "") or nil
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
        local msg = combo and lang.format("Locked. Your combination is %s. Remember it: nothing else opens it.", combo)
            or made and lang.format("Lock and chain made. Its combination is %s: write it down.", made)
            or charge and lang.format("Car Battery: %d%%", tonumber(charge) or 0)
            or fuseArmed and lang.format("Live explosive! Detonates within %d s. Move away.", tonumber(fuseArmed))
            or fuseHeld and lang.format(
                "Fuse still burning! Drop it and move away. Detonates within %d s.",
                tonumber(fuseHeld)
            )
            or needTool and lang.format(
                "You need a %s to continue repairing this vehicle",
                toolType and toolType.name or needTool
            )
            or n and lang.format("Transferred %d rounds", tonumber(n) or 0)
            or dist and lang.format("Distance: %.3f", tonumber(dist) or 0) -- upstream DISTANCEVAL
            or ground and lang.format("Grinding: %s of %s passes cut", ground, passes)
            or MESSAGES[code] and lang.text(MESSAGES[code])
            or upstreamLine(code)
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
        actions[#actions + 1] = { id = "radio:settings", label = lang.text("Radio settings") }
        actions[#actions + 1] = { id = "radio:power", label = on and lang.text("Turn off") or lang.text("Turn on") }
    end

    -- a row's actions (also the web inventory's, client/webinventory.lua): held is the item in hand (Combine with
    -- it), side and droppable as rowsFor's, inTrunk the row lies in the side container
    local function itemActions(it, t, moveActions, held, side, droppable, inTrunk)
        local actions = { { id = "take", label = lang.text("Equip") } }
        if usableFromInventory(it.uname, t) then
            actions[#actions + 1] = { id = "use", label = lang.text("Use") }
        end
        radioActions(it, actions, inTrunk)
        if it.uname == "Key" then
            actions[#actions + 1] = { id = "key:rename", label = lang.text("Rename") }
        end
        if droppable then
            actions[#actions + 1] = { id = "drop", label = lang.text("Drop") }
        end
        if (apparel and apparel.isWearable(it.uname)) or it.uname == "Clothes" then
            actions[#actions + 1] = { id = "wear", label = lang.text("Wear") }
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
            actions[#actions + 1] = { id = "combine", label = lang.text("Combine") }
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
        local emptyRow = { label = lang.text("<Empty>"), empty = true }
        if emptyAction then
            emptyRow = {
                id = emptyAction.id,
                label = lang.text("<Empty>"),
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
        return t and t.name or lang.text("Bag")
    end

    -- refresh: update the list already showing in place (someone else changed the container) instead of opening it;
    -- false when the inventory list is not the one open
    local function open(p, refresh)
        local title, rows
        local bname = bagName(p)
        local tname = p.capacity and p.capacity.trunk and p.capacity.trunk.uname or lang.text("Trunk")
        if view == "trunk" and p.trunk then
            title = string.format("%s (%d/%d)", tname, p.capacity.trunk.used, p.capacity.trunk.size)
            local moveActions = { { id = "move:inventory", label = lang.text("Move to Pockets") } }
            if p.bag then
                moveActions[#moveActions + 1] = { id = "move:bag", label = lang.format("Move to %s", bname) }
            end
            local emptyAction = last
                    and last.held
                    and not p.takeOnly
                    and { id = "put_held:trunk", label = lang.format("Store in %s", tname) }
                or nil
            rows = rowsFor(p.trunk, p.capacity.trunk, moveActions, emptyAction, p.takeOnly or p.machine)
            rows[#rows + 1] = { id = "nav:inventory", label = lang.text("My Pockets") .. " >" }
            if p.bag then
                rows[#rows + 1] = { id = "nav:bag", label = bname .. " >" }
            end
            if p.containerWorldItemId and #p.trunk == 0 then
                rows[#rows + 1] = {
                    id = "action:pickup_container:" .. tostring(p.containerWorldItemId),
                    label = "[" .. lang.text("Pick up container") .. "]",
                }
            end
        elseif view == "bag" and p.bag then
            title = string.format("%s (%d/%d)", bname, p.capacity.bag.used, p.capacity.bag.size)
            local moveActions = { { id = "move:inventory", label = lang.text("Move to Pockets") } }
            if p.trunk and not p.takeOnly then
                moveActions[#moveActions + 1] = { id = "move:trunk", label = lang.format("Move to %s", tname) }
            end
            local emptyAction = last
                    and last.held
                    and { id = "put_held:bag", label = lang.format("Store in %s", bname) }
                or nil
            rows = rowsFor(p.bag, p.capacity.bag, moveActions, emptyAction)
            rows[#rows + 1] = { id = "nav:inventory", label = lang.text("My Pockets") .. " >" }
            if p.trunk then
                rows[#rows + 1] = { id = "nav:trunk", label = tname .. " >" }
            end
        else
            view = "inventory"
            title = lang.format("Pockets (%d/%d)", p.capacity.inv.used, p.capacity.inv.size)
            local moveActions = {}
            if p.bag then
                moveActions[#moveActions + 1] = { id = "move:bag", label = lang.format("Move to %s", bname) }
            end
            if p.trunk and not p.takeOnly then
                moveActions[#moveActions + 1] = { id = "move:trunk", label = lang.format("Move to %s", tname) }
            end
            local emptyAction = last
                    and last.held
                    and { id = "put_held:inventory", label = lang.text("Store in Pockets") }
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
                lang.text("Rename key"),
                lang.text("Name this key (leave blank to clear it):"),
                lang.text("Accept"),
                lang.text("Cancel")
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
            return string.upper(lang.text("<Empty>"))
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
            extra[#extra + 1] = { lang.text("Food Infect"), tocolor(255, 0, 0, 255), "bad" }
        end
        if infection.wound then
            extra[#extra + 1] = { lang.text("Wound Infect"), tocolor(255, 0, 0, 255), "bad" }
        end
        -- poison from the toxic cloud: its level, amber while it only shows and red once it costs health
        local toxic = math.floor((tonumber(stats.toxic) or 0) + 0.5)
        if toxic >= 1 then
            local colour = toxic >= 40 and tocolor(255, 0, 0, 255) or tocolor(200, 220, 60, 255)
            extra[#extra + 1] = { lang.format("Poison: %d%%", toxic), colour, toxic >= 40 and "bad" or "warn" }
        end
        local drugs = type(stats.drugs) == "table" and stats.drugs or {}
        -- lang:begin
        for _, name in ipairs({ "Antibiotic", "Painkill", "Lsd", "Air", "Morphine", "Adrenaline", "Heroin" }) do
            -- lang:end
            if drugs[name] then
                extra[#extra + 1] = { lang.text(name), tocolor(255, 255, 0, 255), "warn" }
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
            { name = "Head", count = on(7) },
            { name = "Torso", count = on(1) },
            { name = "Arm R", count = on(4) },
            { name = "Arm L", count = on(3) },
            { name = "Groin", count = on(2) },
            { name = "Leg R", count = on(6) },
            { name = "Leg L", count = on(5) },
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
            lang.text("Health Status"),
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
        local bleedText = lang.format("Bleed: %.2f", bleed)
        local bleedCol = isBleeding(bleed) and tocolor(255, 60, 60, 255) or tocolor(50, 220, 50, 255)
        dxDrawText(bleedText, px + 8 * s, statusY, px + pw, statusY + lineH, bleedCol, 0.85 * s, "default-bold")
        local function needCol(v)
            local tone = needTone(v)
            return tone == "bad" and tocolor(255, 60, 60, 255)
                or (tone == "warn" and tocolor(255, 200, 50, 255) or tocolor(50, 220, 50, 255))
        end
        local needs = {
            lang.format("Hunger: %d%%", math.floor(food)),
            lang.format("Thirst: %d%%", math.floor(thirst)),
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
            lang.format("%.1f%% Unconscious", koChance(charStats)),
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
