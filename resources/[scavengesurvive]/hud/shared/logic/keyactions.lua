-- The key-actions list (core/ui/key-actions.pwn, _UpdateKeyActions): which "KEY verb" lines the HUD shows for the
-- player's state and held item. Ported line for line; a line whose action the port does not implement yet is
-- gated by ctx.supports so the HUD never advertises a key that does nothing.
local M = {}

-- M.tr(text): a line in the reader's language; the client sets it to lib lang.text, identity elsewhere
M.tr = function(s)
    return s
end
local function tr(s)
    return M.tr(s)
end

-- Per-item verbs on the interact key (upstream's single-item table), by item type uname. A held Sign and a held
-- Wheel have none: a sign is dropped and then edited where it lies ("Edit sign", the nearInspectable line below), and a
-- Wheel is laid beside the vehicle and fitted with the Tyre Wrench (F with it in hand only toasts WHEEL_LAY).
-- lang:begin
M.SPECIAL = {
    Armour = "Wear armour",
    SpecialArmour = "Wear armour",
    Crowbar = "Deconstruct",
    Shield = "Place shield",
    Clothes = "Wear clothes",
    Pills = "Take Pills",
    HerpDerp = "Herp-a-derp",
    Note = "Read note", -- not upstream lines: the port's note and locator use the interact key (#136)
    Locator = "Locate phone",
    FishRod = "Cast line", -- #141
    NightVision = "Wear goggles", -- the port's own goggles (items goggles.lua)
    ThermalVision = "Wear goggles",
    Filter = "Fit filter", -- into the worn respirator or gas mask (items masks.lua)
}
M.BODY_PART_VERB = "Install body part"
-- The engine key's line in the driver's seat by the ignition (hud ignitionHint): nil is "Toggle engine"
M.IGNITION = {
    nokey = "No key",
    pick = "(Hold) Pick the ignition",
    tools = "(Hold) Hotwire or force",
    twist = "(Hold) Twist the wires",
    rewire = "(Hold) Twist or rewire",
    forced = "Needs a Screwdriver",
    turn = "(Hold) Turn the barrel",
    cut = "(Hold) Cut a key",
}
-- The interact key at a locked vehicle's door or trunk with a tool in hand (hud lockWorkHint)
M.LOCKWORK = {
    pick = "Pick the lock",
    force = "Force the lock",
    picktrunk = "Pick the trunk lock",
    forcetrunk = "Force the trunk lock",
}
M.GLOVEBOX_VERB = "Open glovebox" -- listed so tools/lang_qa collects it
-- lang:end

-- The interact verb next to a landed crate, by the loot resource's crate kind.
-- lang:begin
M.CRATES = {
    supply = "Open supply crate",
    cache = "Open weapon cache",
    lockup = "Open the stash",
    dumpster = "Open dumpster",
}
-- The interact verb with a Tow Bar or a Rope in hand at a vehicle, by vehicles' towHint.
M.TOW = { fit = "(Hold) Fit tow bar", hitch = "Tie rope to tow bar", front = "Tie rope here", untie = "Untie rope" }
-- the world resource's button labels (puzzles.lua, area69.lua, doors.lua), listed so tools/lang_qa collects them
M.BUTTON_LABELS = {
    "Activate",
    "Activate door",
    "Activate gate",
    "Climb down the ladder",
    "Climb up the ladder",
    "Enter",
    "Go inside",
    "Interact",
    "Leave",
    "Locked",
    "Use",
    "Use the lift",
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
--   atFuelCap (a Petrol Can, or a jet fuel pump's nozzle, in hand at a vehicle's fuel cap, facing it and looking at it),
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
        add("goggles", ctx.flashlight == "on" and tr("Flashlight off") or tr("Flashlight on"))
        if ctx.goggles then
            add("goggles", ctx.goggles == "on" and tr("(Hold) Goggles off") or tr("(Hold) Goggles on"))
        end
    elseif ctx.goggles then
        add("goggles", ctx.goggles == "on" and tr("Goggles off") or tr("Goggles on"))
    end
    if ctx.driver then
        add("engine", M.IGNITION[ctx.ignition] and tr(M.IGNITION[ctx.ignition]) or tr("Toggle engine"), "engine")
        add("lights", tr("Toggle lights"), "lights")
        add("doors", tr("Toggle locks"), "doors")
        if ctx.handbrake then
            add("handbrake", tr("(Tap) Handbrake"), "handbrake")
        end
        if ctx.radio then
            add("radio", ctx.held and ctx.held.isWeapon and tr("(Hold) Open radio") or tr("Open radio"), "radio")
        end
        -- not an upstream line: its trailer key (KEY_ACTION, vehicle/trailer.pwn) went unlisted
        if ctx.hitch then
            add("hitch", ctx.hitch == "unhitch" and tr("Unhitch trailer") or tr("Hitch trailer"))
        end
        -- not an upstream line either: the glovebox in the dash (G)
        if ctx.glovebox then
            add("glovebox", tr("Open glovebox"))
        end
        add("inventory", tr("Open inventory"))
        return out
    end
    -- a front passenger has the glovebox in reach too
    if ctx.glovebox then
        add("glovebox", tr("Open glovebox"))
        add("inventory", tr("Open inventory"))
        return out
    end
    -- A reachable world item consumes F before nearby world, crate or vehicle actions.
    if ctx.nearItem and not ctx.held then
        local cm = ctx.carmour
        if cm == "welder" then
            add("interact", tr("Take torch"))
            add("interact", tr("(Hold) Pick up welder"))
        elseif cm == "gas" or cm == "gasoff" then
            add("interact", cm == "gas" and tr("Hook up to welder") or tr("Unhook from welder"))
            add("interact", tr("(Hold) Pick up"))
        elseif ctx.nearContainer then
            add("interact", tr("Open"))
            if ctx.nearContainer ~= "fixed" then -- the snack machine opens but is never carried off
                add("interact", tr("(Hold) Pick up"))
            end
        elseif ctx.nearInspectable then
            local inspectText = { Sign = tr("Edit sign"), PlantPot = tr("Inspect plant pot") }
            add("interact", inspectText[ctx.nearInspectable] or tr("Investigate"))
            add("interact", tr("(Hold) Pick up"))
        elseif ctx.nearMachine == "Generator" then
            add("interact", ctx.nearMachineRunning and tr("Stop generator") or tr("Start generator"))
            add("interact", tr("(Hold) Pick up"))
        elseif ctx.nearMachine then
            add("interact", tr("Access machine"))
            add("interact", tr("(Hold) Machine menu"))
        else
            add("interact", tr("Pick up"))
        end
        add("inventory", tr("Open inventory"))
        return out
    end
    -- ladders and ziplines (world resource): the F line replaces everything else while climbing or riding
    local feature = ctx.nearFeature
    if feature == "ladder_on" or feature == "zipline_on" then
        add("interact", tr("Let go"))
        return out
    elseif feature == "ladder" then
        add("interact", tr("Climb ladder"))
    elseif feature == "zipline" then
        add("interact", tr("Grab zipline"))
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
        add("interact", tr("Attach here"))
        add("drop", tr("Cancel"))
        return out
    elseif cm == "weld" or cm == "torch" then
        add("interact", cm == "weld" and tr("Weld panel") or tr("Put torch back"))
        add("drop", tr("Put torch back"))
        return out
    elseif cm == "defence" then
        add("interact", tr("Attach to trailer"))
    elseif cm == "grind" then
        add("interact", tr("Grind panel off"))
    elseif cm == "welder" then
        add("interact", tr("Take torch"))
        add("interact", tr("(Hold) Pick up welder"))
    elseif cm == "gas" or cm == "gasoff" then
        add("interact", cm == "gas" and tr("Hook up to welder") or tr("Unhook from welder"))
        add("interact", tr("(Hold) Pick up"))
    end
    local busyF = cm ~= nil
    -- a walk-in vehicle door (vehicles, not an upstream line): on the engine-bay key, E, as every door is
    if ctx.nearDoor and not busyF then
        local doorText = { open = tr("Close door"), locked = tr("Door locked") }
        add("bay", doorText[ctx.nearDoor] or tr("Open door"))
    end
    if not busyF then
        if ctx.combinationLock == "fit" and not ctx.nearDoor then
            add("interact", tr("(Hold) Fit combination lock"))
        elseif ctx.combinationLock == "enter" then
            add("enter", tr("Enter combination"))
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
        add("interact", tr("(Hold) Refuel"))
    end
    -- a machine (items, #145): upstream's button "Press F to access machine / Hold F to open menu"; a Crowbar in
    -- hand takes it down instead (Deconstruct, a port deviation: upstream left it a TODO)
    -- the Generator: the tap starts or stops it, the hold lifts it or, with a Petrol Can in hand, refuels it
    if ctx.nearMachine == "Generator" and not busyF and not (ctx.held and ctx.held.uname == "Crowbar") then
        add("interact", ctx.nearMachineRunning and tr("Stop generator") or tr("Start generator"))
        if not ctx.held then
            add("interact", tr("(Hold) Pick up"))
        elseif ctx.held.uname == "GasCan" then
            add("interact", tr("(Hold) Refuel"))
        end
    elseif ctx.nearMachine and not busyF and not (ctx.held and ctx.held.uname == "Crowbar") then
        add("interact", tr("Access machine"))
        add("interact", tr("(Hold) Machine menu"))
    end
    -- a bag or box lying within reach (items): upstream's button "Hold F to pick up / Press F to open"; with
    -- something in hand only the tap opens it, the hold says the hands are full
    if ctx.nearContainer and not busyF and not (ctx.held and ctx.held.uname == "Crowbar") then
        add("interact", tr("Open"))
        if not ctx.held then
            add("interact", tr("(Hold) Pick up"))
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
        add("interact", close and tr("Close Trunk") or tr("Open Trunk"), "trunk")
    end
    if ctx.nearBonnet and not busyF then
        local bonnetText = {
            open = tr("Close Bonnet"),
            cowl_open = tr("Close Engine Cover"),
            cowl_closed = tr("Open Engine Cover"),
            pickup_battery = tr("Take out battery"),
            pickup_starter = tr("Take out starter motor"),
        }
        add("bay", bonnetText[ctx.nearBonnet] or tr("Open Bonnet"))
    end
    local h = ctx.held
    if not h then
        if ctx.hasHolster then
            add("putaway", tr("Draw weapon"), "holster")
        end
        if ctx.cuffedNearby then
            add("interact", tr("Remove handcuffs"), "uncuff")
        end
        add("inventory", tr("Open inventory"))
        if ctx.hasBag then
            add("drop", tr("Remove bag"), "removebag")
        end
        if ctx.radio then
            add("radio", tr("Open radio"), "radio")
        end
        return out
    end
    if h.uname == "Crowbar" and ctx.crowbarTarget then
        local verb = ctx.crowbarOpens and tr("Open") or tr(M.SPECIAL.Crowbar)
        add("interact", verb .. " · " .. ctx.crowbarTarget, "special")
    elseif ctx.installPart then -- a vehicle body part held at the empty slot it fits (hud installPartHint)
        add("interact", tr(M.BODY_PART_VERB), "special")
    elseif h.uname == "ToolBattery" and ctx.goggles and not ctx.nearItem then
        add("interact", tr("Change goggles battery"), "special")
    elseif M.SPECIAL[h.uname] then
        add("interact", tr(M.SPECIAL[h.uname]), "special")
    elseif h.category == "food" then
        add("interact", ctx.nearCooker and tr("Cook") or tr("Eat"), "eat")
    elseif h.category == "bag" then
        add("interact", tr("Open satchel"), "openbag")
        add("putaway", tr("Wear"), "wearbag")
    elseif h.category == "safebox" then
        add("interact", tr("Open"), "openbag")
    elseif h.category == "liquid" and h.uname ~= "GasCan" then -- F with a Petrol Can fills or pours, never drinks
        add("interact", tr("Drink"), "drink")
    end
    if h.isWeapon then
        out = {} -- upstream clears the list for weapons
        add("putaway", supports.holster and tr("Holster weapon") or tr("Put away"))
        add("reload", tr("Reload"), "reload")
        add("drop", tr("(Hold) Unload"), "unload")
    else
        add("putaway", tr("Put away"))
    end
    if ctx.nearPlayer and supports.give then
        add("drop", tr("Give item"))
    else
        add("drop", tr("Drop item"))
    end
    add("inventory", tr("Open inventory"))
    -- R opens the radio (radio resource); with a reloadable gun in hand R reloads, so it is held instead
    if ctx.radio then
        add("radio", h.isWeapon and tr("(Hold) Open radio") or tr("Open radio"), "radio")
    end
    return out
end

return M
