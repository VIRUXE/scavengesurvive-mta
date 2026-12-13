-- The key-actions list (core/ui/key-actions.pwn, _UpdateKeyActions): which "KEY verb" lines the HUD shows for the
-- player's state and held item. Ported line for line; a line whose action the port does not implement yet is
-- gated by ctx.supports so the HUD never advertises a key that does nothing.
local M = {}

-- M.tr(key): a line in the reader's language; the client sets it to lib lang.text, English elsewhere
M.tr = function(key)
    return exports.data:t("en", key)
end
local function tr(key)
    return M.tr(key)
end

-- Per-item verbs on the interact key (upstream's single-item table), by item type uname. A held Sign and a held
-- Wheel have none: a sign is dropped and then edited where it lies ("Edit sign", the nearInspectable line below), and a
-- Wheel is laid beside the vehicle and fitted with the Tyre Wrench (F with it in hand only toasts WHEEL_LAY).
-- lang:begin
M.SPECIAL = {
    Armour = "hud.action.wearArmour",
    SpecialArmour = "hud.action.wearArmour",
    Crowbar = "hud.action.deconstruct",
    Shield = "hud.action.placeShield",
    Clothes = "hud.action.wearClothes",
    Pills = "hud.action.takePills",
    HerpDerp = "hud.action.herpDerp",
    Note = "hud.action.readNote", -- not upstream lines: the port's note and locator use the interact key (#136)
    Locator = "hud.action.locatePhone",
    FishRod = "hud.action.castLine", -- #141
    NightVision = "hud.action.wearGoggles", -- the port's own goggles (items goggles.lua)
    ThermalVision = "hud.action.wearGoggles",
    Filter = "hud.action.fitFilter", -- into the worn respirator or gas mask (items masks.lua)
}
M.BODY_PART_VERB = "hud.action.installBodyPart"
-- The engine key's line in the driver's seat by the ignition (hud ignitionHint): nil is "Toggle engine"
M.IGNITION = {
    nokey = "common.lock.noKey",
    pick = "hud.vehicle.holdPickIgnition",
    tools = "hud.vehicle.holdHotwireOrForce",
    twist = "hud.vehicle.holdTwistWires",
    rewire = "hud.vehicle.holdTwistOrRewire",
    forced = "hud.vehicle.needsScrewdriver",
    turn = "hud.lock.holdTurnBarrel",
    cut = "hud.lock.holdCutKey",
}
-- The interact key at a locked vehicle's door or trunk with a tool in hand (hud lockWorkHint)
M.LOCKWORK = {
    pick = "hud.lock.pickLock",
    force = "hud.lock.forceLock",
    picktrunk = "hud.lock.pickTrunkLock",
    forcetrunk = "hud.lock.forceTrunkLock",
}
-- lang:end

-- The interact verb next to a landed crate, by the loot resource's crate kind.
-- lang:begin
M.CRATES = {
    supply = "common.action.openSupplyCrate",
    cache = "common.action.openWeaponCache",
    lockup = "common.action.openStash",
    dumpster = "common.dumpster.open",
}
-- The interact verb with a Tow Bar or a Rope in hand at a vehicle, by vehicles' towHint.
M.TOW = {
    fit = "hud.vehicle.holdFitTowBar",
    hitch = "hud.vehicle.tieRopeToTowBar",
    front = "hud.vehicle.tieRopeHere",
    untie = "common.vehicle.untieRope",
}
-- lang:end

-- ctx = {
--   spawned, uiOpen, knockedOut, hudOff, driver, hitch ("hitch" / "unhitch"), nearTrunk ("open" / "shut"),
--   nearBonnet ("open" / "closed" / "cowl_open" / "cowl_closed" / "pickup_battery" / "pickup_starter": an engine
--     bonnet or cowl in reach with empty hands, the last two when a loose part lies in the bay), nearPlayer,
--   nearItem (a loose world item in pickup reach),
--   nearInspectable (the uname of a nearby sign, plant pot or body),
--   cuffedNearby, hasBag,
--   glovebox (seated in a front seat of a vehicle with a glovebox: "Open glovebox"),
--   nearFeature ("ladder" / "zipline" / "ladder_on" / "zipline_on" / "button:<label>" / "door:<label>" /
--   "hold:<label>", the last two on the engine-bay key), nearCrate ("supply" / "cache" / "lockup" / "dumpster"),
--   nearDoor ("open" / "closed" / "locked": a walk-in vehicle door in reach, on the engine-bay key),
--   ignition (a key of M.IGNITION: the engine line in the driver's seat; nil "Toggle engine"),
--   lockWork (a key of M.LOCKWORK: a kit or Screwdriver at a locked vehicle's door or trunk),
--   bodyPart ("(Hold) Remove Left Door" / "(Hold) Tighten Left Door", already in the reader's language: a Ratchet in
--     hand at a vehicle body part that is still on),
--   bayMenu ("(Hold) Engine menu", already in the reader's language: a Ratchet in hand at the open bonnet),
--   fitPart ("Fit battery" / "Fit starter motor", already in the reader's language: that part in hand at the open
--     bonnet with its slot empty),
--   installPart (a held body part is at its matching empty vehicle slot),
--   tow ("fit" / "hitch" / "front": vehicles' towHint, a Tow Bar or Rope in hand at a vehicle, M.TOW),
--   atFuelCap (a Petrol Can, or a jet fuel pump's nozzle, in hand at a vehicle's fuel cap, facing and looking at it),
--   goggles ("on" / "off": Night Vision or Thermal Vision goggles worn, switched on or not),
--   flashlight ("on" / "off": a Flashlight in the hand on foot, switched on or not; a tap of the goggles' key is
--     its own then and a hold the goggles'),
--   held = false | { uname, category, isWeapon },
--   crowbarTarget,                        -- the name of what F with a Crowbar works on, in the reader's
--                                         -- language (hud outlines it): "Deconstruct · <name>"
--   crowbarOpens,                         -- that target is a box the Crowbar opens (#15): "Open · <name>"
--   nearCooker,                           -- uncooked food in hand next to a campfire or barbecue (#95): "Cook"
--   nearMachine,                          -- the type of a machine in reach (#145): "Access machine" / "(Hold)
--                                         -- Machine menu"; the Generator: "Start generator" (or "Stop generator"
--                                         -- while nearMachineRunning) / "(Hold) Pick up"
--   nearContainer,                        -- a bag or box lying in reach: "Open" / "(Hold) Pick up"; "fixed" (the
--                                         -- snack machine): "Open" only
--   carmour,                              -- vehicles carmour: "attach" (placing a defence), "weld" (the Welder's
--                                         -- torch at a trailer), "torch" (it anywhere else), "defence" (one in hand
--                                         -- at a trailer), "grind" (an Angle Grinder at a trailer), "welder" (empty
--                                         -- hands at a Welder), "gas" / "gasoff" (empty hands at gas lying by a
--                                         -- Welder); F then does only that
--   radio,                                -- the player has a radio of their own (radio activeState): "Open radio"
--   supports = { [capability] = true },   -- eat, drink, openbag, wearbag, special, holster, reload, unload, give,
--                                         -- removebag, uncuff, trunk, repair, engine, lights, doors, radio
-- }
-- keys = { interact, putaway, drop, inventory, reload, engine, lights, doors, handbrake, radio, hitch, glovebox, bay,
-- goggles } (display
-- names; bay is the engine key, E: bonnet, cowl and the engine's parts)
-- Returns { { key = "F", text = "Open Trunk" }, ... } in upstream order.
function M.lines(ctx, keys)
    local out = {}
    local supports = ctx.supports or {}
    local function add(key, text, cap)
        if cap == nil or supports[cap] then
            out[#out + 1] = { key = keys[key] or "?", text = text }
        end
    end
    if not ctx.spawned or ctx.uiOpen or ctx.knockedOut or ctx.hudOff then
        return out
    end
    -- not an upstream line: worn goggles have a key of their own, on foot and at the wheel alike
    -- a Flashlight in the hand shares that key: a tap is its own, a hold the goggles' (items client/flashlight.lua)
    if ctx.flashlight then
        add("goggles", ctx.flashlight == "on" and tr("hud.action.flashlightOff") or tr("hud.action.flashlightOn"))
        if ctx.goggles then
            add("goggles", ctx.goggles == "on" and tr("hud.action.holdGogglesOff") or tr("hud.action.holdGogglesOn"))
        end
    elseif ctx.goggles then
        add("goggles", ctx.goggles == "on" and tr("hud.action.gogglesOff") or tr("hud.action.gogglesOn"))
    end
    if ctx.driver then
        add(
            "engine",
            M.IGNITION[ctx.ignition] and tr(M.IGNITION[ctx.ignition]) or tr("hud.action.toggleEngine"),
            "engine"
        )
        add("lights", tr("hud.action.toggleLights"), "lights")
        add("doors", tr("hud.action.toggleLocks"), "doors")
        if ctx.handbrake then
            add("handbrake", tr("hud.action.tapHandbrake"), "handbrake")
        end
        if ctx.radio then
            add(
                "radio",
                ctx.held and ctx.held.isWeapon and tr("hud.action.holdOpenRadio") or tr("hud.action.openRadio"),
                "radio"
            )
        end
        -- not an upstream line: its trailer key (KEY_ACTION, vehicle/trailer.pwn) went unlisted
        if ctx.hitch then
            add("hitch", ctx.hitch == "unhitch" and tr("hud.action.unhitchTrailer") or tr("hud.action.hitchTrailer"))
        end
        -- not an upstream line either: the glovebox in the dash (G)
        if ctx.glovebox then
            add("glovebox", tr("hud.action.openGlovebox"))
        end
        add("inventory", tr("hud.action.openInventory"))
        return out
    end
    -- a front passenger has the glovebox in reach too
    if ctx.glovebox then
        add("glovebox", tr("hud.action.openGlovebox"))
        add("inventory", tr("hud.action.openInventory"))
        return out
    end
    -- A reachable world item consumes F before nearby world, crate or vehicle actions.
    if ctx.nearItem and not ctx.held then
        local cm = ctx.carmour
        if cm == "welder" then
            add("interact", tr("common.action.takeTorch"))
            add("interact", tr("hud.action.holdPickUpWelder"))
        elseif cm == "gas" or cm == "gasoff" then
            add("interact", cm == "gas" and tr("hud.action.hookUpWelder") or tr("hud.action.unhookWelder"))
            add("interact", tr("hud.action.holdPickUp"))
        elseif ctx.nearContainer then
            add("interact", tr("hud.action.open"))
            if ctx.nearContainer ~= "fixed" then -- the snack machine opens but is never carried off
                add("interact", tr("hud.action.holdPickUp"))
            end
        elseif ctx.nearInspectable then
            local inspectText = { Sign = tr("common.action.editSign"), PlantPot = tr("common.action.inspectPlantPot") }
            add("interact", inspectText[ctx.nearInspectable] or tr("common.action.investigate"))
            add("interact", tr("hud.action.holdPickUp"))
        elseif ctx.nearMachine == "Generator" then
            add(
                "interact",
                ctx.nearMachineRunning and tr("common.action.stopGenerator") or tr("common.action.startGenerator")
            )
            add("interact", tr("hud.action.holdPickUp"))
        elseif ctx.nearMachine then
            add("interact", tr("common.action.accessMachine"))
            add("interact", tr("hud.action.holdMachineMenu"))
        else
            add("interact", tr("common.action.pickUp"))
        end
        add("inventory", tr("hud.action.openInventory"))
        return out
    end
    -- ladders and ziplines (world resource): the F line replaces everything else while climbing or riding
    local feature = ctx.nearFeature
    if feature == "ladder_on" or feature == "zipline_on" then
        add("interact", tr("hud.action.letGo"))
        return out
    elseif feature == "ladder" then
        add("interact", tr("hud.action.climbLadder"))
    elseif feature == "zipline" then
        add("interact", tr("hud.action.grabZipline"))
    elseif type(feature) == "string" and feature:sub(1, 7) == "button:" then
        -- a button (world: a puzzle, a passage): upstream's "Press F to <label>"
        add("interact", tr(feature:sub(8)))
    elseif type(feature) == "string" and feature:sub(1, 5) == "door:" then
        -- a button that moves a door or a gate (world): on the engine-bay key, E, as every door is
        add("bay", tr(feature:sub(6)))
    elseif type(feature) == "string" and feature:sub(1, 5) == "hold:" then
        -- a door hauled on a chain (world): held on the engine-bay key, E
        add("bay", tr(feature:sub(6)))
    end
    -- a landed supply crate or weapons cache (loot resource): upstream's button label next to the crate
    if M.CRATES[ctx.nearCrate] then
        add("interact", tr(M.CRATES[ctx.nearCrate]))
    end
    -- carmour (vehicles, not upstream lines): these lines replace everything else while attaching or with the torch
    local cm = ctx.carmour
    if cm == "attach" then
        add("interact", tr("hud.action.attachHere"))
        add("drop", tr("common.action.cancel"))
        return out
    elseif cm == "weld" or cm == "torch" then
        add("interact", cm == "weld" and tr("hud.action.weldPanel") or tr("hud.action.putTorchBack"))
        add("drop", tr("hud.action.putTorchBack"))
        return out
    elseif cm == "defence" then
        add("interact", tr("hud.action.attachTrailer"))
    elseif cm == "grind" then
        add("interact", tr("hud.action.grindPanelOff"))
    elseif cm == "welder" then
        add("interact", tr("common.action.takeTorch"))
        add("interact", tr("hud.action.holdPickUpWelder"))
    elseif cm == "gas" or cm == "gasoff" then
        add("interact", cm == "gas" and tr("hud.action.hookUpWelder") or tr("hud.action.unhookWelder"))
        add("interact", tr("hud.action.holdPickUp"))
    end
    local busyF = cm ~= nil
    -- a walk-in vehicle door (vehicles, not an upstream line): on the engine-bay key, E, as every door is
    if ctx.nearDoor and not busyF then
        local doorText = { open = tr("hud.action.closeDoor"), locked = tr("hud.action.doorLocked") }
        add("bay", doorText[ctx.nearDoor] or tr("hud.action.openDoor"))
    end
    if not busyF then
        if ctx.combinationLock == "fit" and not ctx.nearDoor then
            add("interact", tr("hud.lock.holdFitCombination"))
        elseif ctx.combinationLock == "enter" then
            add("enter", tr("hud.lock.enterCombination"))
        end
    end
    -- a Ratchet at a body part of a vehicle (vehicles bodyparts, not an upstream line): a hold takes the part off
    if ctx.bodyPart and not busyF then
        add("interact", ctx.bodyPart)
    end
    -- a Ratchet at the open bonnet: the engine key (E) opens the bay menu (engine repair, battery, starter motor)
    if ctx.bayMenu and not busyF then
        add("bay", ctx.bayMenu)
    end
    -- a Battery or Starter Motor in hand at the open bonnet: the engine key fits it into the empty slot
    if ctx.fitPart and not busyF then
        add("bay", ctx.fitPart)
    end
    -- a Tow Bar at the rear of a car that takes one, a Rope at a free hitch or, once tied there, at another front
    if M.TOW[ctx.tow] and not busyF then
        add("interact", tr(M.TOW[ctx.tow]))
    end
    -- a Petrol Can in hand at a vehicle's fuel cap, facing it and looking at it: hold F pours into the tank
    if ctx.atFuelCap and not busyF then
        add("interact", tr("hud.action.holdRefuel"))
    end
    -- a machine (items, #145): upstream's button "Press F to access machine / Hold F to open menu"; a Crowbar in
    -- hand takes it down instead (Deconstruct, a port deviation: upstream left it a TODO)
    -- the Generator: the tap starts or stops it, the hold lifts it or, with a Petrol Can in hand, refuels it
    if ctx.nearMachine == "Generator" and not busyF and not (ctx.held and ctx.held.uname == "Crowbar") then
        add(
            "interact",
            ctx.nearMachineRunning and tr("common.action.stopGenerator") or tr("common.action.startGenerator")
        )
        if not ctx.held then
            add("interact", tr("hud.action.holdPickUp"))
        elseif ctx.held.uname == "GasCan" then
            add("interact", tr("hud.action.holdRefuel"))
        end
    elseif ctx.nearMachine and not busyF and not (ctx.held and ctx.held.uname == "Crowbar") then
        add("interact", tr("common.action.accessMachine"))
        add("interact", tr("hud.action.holdMachineMenu"))
    end
    -- a bag or box lying within reach (items): upstream's button "Hold F to pick up / Press F to open"; with
    -- something in hand only the tap opens it, the hold says the hands are full
    if ctx.nearContainer and not busyF and not (ctx.held and ctx.held.uname == "Crowbar") then
        add("interact", tr("hud.action.open"))
        if not ctx.held then
            add("interact", tr("hud.action.holdPickUp"))
        end
    end
    -- a Lock Pick Kit or a Screwdriver at a locked vehicle's door or trunk: the lock is worked, not the trunk opened
    if M.LOCKWORK[ctx.lockWork] and not busyF then
        add("interact", tr(M.LOCKWORK[ctx.lockWork]))
    end
    -- the trunk at a vehicle's rear (hud nearTrunkHint, "open" / "shut"): empty hands shut an open one, anything
    -- else opens it (vehicles server Case 3)
    if ctx.nearTrunk and not busyF and not ctx.lockWork then
        local close = ctx.nearTrunk == "open" and not ctx.held
        add("interact", close and tr("hud.action.closeTrunk") or tr("hud.action.openTrunk"), "trunk")
    end
    if ctx.nearBonnet and not busyF then
        local bonnetText = {
            open = tr("hud.bay.closeBonnet"),
            cowl_open = tr("hud.bay.closeEngineCover"),
            cowl_closed = tr("hud.bay.openEngineCover"),
            pickup_battery = tr("common.bay.takeOutBattery"),
            pickup_starter = tr("common.bay.takeOutStarter"),
        }
        add("bay", bonnetText[ctx.nearBonnet] or tr("hud.bay.openBonnet"))
    end
    local h = ctx.held
    if not h then
        if ctx.hasHolster then
            add("putaway", tr("hud.weapon.drawWeapon"), "holster")
        end
        if ctx.cuffedNearby then
            add("interact", tr("hud.action.removeHandcuffs"), "uncuff")
        end
        add("inventory", tr("hud.action.openInventory"))
        if ctx.hasBag then
            add("drop", tr("hud.action.removeBag"), "removebag")
        end
        if ctx.radio then
            add("radio", tr("hud.action.openRadio"), "radio")
        end
        return out
    end
    if h.uname == "Crowbar" and ctx.crowbarTarget then
        local verb = ctx.crowbarOpens and tr("hud.action.open") or tr(M.SPECIAL.Crowbar)
        add("interact", verb .. " · " .. ctx.crowbarTarget, "special")
    elseif ctx.installPart then -- a vehicle body part held at the empty slot it fits (hud installPartHint)
        add("interact", tr(M.BODY_PART_VERB), "special")
    elseif h.uname == "ToolBattery" and ctx.goggles and not ctx.nearItem then
        add("interact", tr("hud.action.changeGogglesBattery"), "special")
    elseif M.SPECIAL[h.uname] then
        add("interact", tr(M.SPECIAL[h.uname]), "special")
    elseif h.category == "food" then
        add("interact", ctx.nearCooker and tr("hud.action.cook") or tr("hud.action.eat"), "eat")
    elseif h.category == "bag" then
        add("interact", tr("hud.action.openSatchel"), "openbag")
        add("putaway", tr("common.action.wear"), "wearbag")
    elseif h.category == "safebox" then
        add("interact", tr("hud.action.open"), "openbag")
    elseif h.category == "liquid" and h.uname ~= "GasCan" then -- F with a Petrol Can fills or pours, never drinks
        add("interact", tr("hud.action.drink"), "drink")
    end
    if h.isWeapon then
        out = {} -- upstream clears the list for weapons
        add("putaway", supports.holster and tr("hud.weapon.holsterWeapon") or tr("common.weapon.putAway"))
        add("reload", tr("common.weapon.reload"), "reload")
        add("drop", tr("hud.weapon.holdUnload"), "unload")
    else
        add("putaway", tr("common.weapon.putAway"))
    end
    if ctx.nearPlayer and supports.give then
        add("drop", tr("hud.action.giveItem"))
    else
        add("drop", tr("hud.action.dropItem"))
    end
    add("inventory", tr("hud.action.openInventory"))
    -- R opens the radio (radio resource); with a reloadable gun in hand R reloads, so it is held instead
    if ctx.radio then
        add("radio", h.isWeapon and tr("hud.action.holdOpenRadio") or tr("hud.action.openRadio"), "radio")
    end
    return out
end

return M
