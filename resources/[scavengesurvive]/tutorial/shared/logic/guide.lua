-- Presentation only. The server decides the job and the client knows what the arrow points to.
local E, F, N, Y, W, T = "E", "F", "N", "Y", "W", "T"
local SEAT, TAB, MOUSE = "ENTER_EXIT", "TAB", "MOUSE1"

-- lang:begin
local STEPS = {
    "tutorial.step.openBonnet",
    "tutorial.step.repairEngine",
    "tutorial.step.changeTyres",
    "tutorial.step.fillTank",
    "tutorial.step.startEngine",
    "tutorial.step.drive",
}

-- Action, detail, control, hold. Keep the original detail keys and their format arguments so
-- players whose language has no short actions yet still get the instructions in their language.
local HINTS = {
    LOADING = { "tutorial.action.loading", "tutorial.hint.welcome" },
    APPROACH = { "tutorial.action.approach", "tutorial.hint.approach" },
    BONNET_OPEN = { "tutorial.action.bonnet", "tutorial.hint.bonnetOpen", E },
    BONNET_EMPTY = { "tutorial.action.drop", "tutorial.hint.bonnetEmpty", N },
    PICK_UP = { "tutorial.action.pickUp", "tutorial.hint.pickUpTool", F },
    PUT_DOWN = { "tutorial.action.drop", "tutorial.hint.putDownPickUp", N },
    STORED = { "tutorial.action.stored", "tutorial.hint.stored", TAB },
    EXIT_REPAIR = { "tutorial.action.exit", "tutorial.hint.exitRepair", SEAT },
    ENGINE_FIX = { "tutorial.action.repair", "tutorial.hint.engineFix", E },
    TYRES_ENGINE_OFF = { "tutorial.action.stop", "tutorial.hint.engineOff", Y },
    TYRES_REMOVE = { "tutorial.action.remove", "tutorial.hint.tyresRemove", F },
    TYRES_HUB = { "tutorial.action.pickUp", "tutorial.hint.wheelOff", F },
    SPARE_DROP = { "tutorial.action.drop", "tutorial.hint.spareDrop", N },
    SPARE_PICK = { "tutorial.action.spare", "tutorial.hint.sparePick", F },
    TYRES_PLACE = { "tutorial.action.place", "tutorial.hint.placeWheel", N },
    TYRES_FIT = { "tutorial.action.fit", "tutorial.hint.fitWheel", F },
    NUTS = { "tutorial.action.nuts", "tutorial.hint.nuts", MOUSE, true },
    FUEL_POUR = { "tutorial.action.refuel", "tutorial.hint.fuelPour", F, true },
    START_ENTER = { "tutorial.action.enter", "tutorial.hint.getIn", SEAT },
    START_EMPTY = { "tutorial.action.drop", "tutorial.hint.getInEmpty", N },
    START_EXIT_TOOL = { "tutorial.action.exit", "tutorial.hint.getOutForTool", SEAT },
    START_EXIT_SEAT = { "tutorial.action.exit", "tutorial.hint.getOutForSeat", SEAT },
    START_INTACT = { "tutorial.action.ignition", "tutorial.hint.noKey", Y, true },
    START_FORCED = { "tutorial.action.start", "tutorial.hint.startForced", Y, true },
    START_TWIST = { "tutorial.action.twist", "tutorial.hint.twistWires", Y, true },
    START_TWIST_MENU = { "tutorial.action.start", "tutorial.hint.twistMenu", Y, true },
    DRIVE = { "tutorial.action.drive", "tutorial.hint.driveForward", W, true },
    DONE = { "tutorial.action.done", "tutorial.msg.complete", T },
}
-- lang:end

local function bound(keys, control)
    -- The old bag tips named H. Vehicle entry and interact share F only on the default bindings.
    if control == "H" then
        control = TAB
    end
    return (keys and keys[control]) or (control == SEAT and F) or control
end

local function bind(text, keys)
    return (text:gsub("%[([%u%d_]+)%]", function(control)
        return "[" .. bound(keys, control) .. "]"
    end))
end

local function build(lang, hint, tool, keys)
    local row = HINTS[hint] or HINTS.LOADING
    local action, detail, control, hold = unpack(row)
    local arg
    if hint == "NUTS" then
        arg = tonumber(tool) or 6
    elseif hint == "START_TWIST_MENU" then
        arg = lang.text("common.step.twistWires")
    elseif tool then
        arg = lang.itemName(tool)
    end
    -- The petrol can takes a different article from the tools in Portuguese.
    if hint == "PICK_UP" and tool == "GasCan" then
        action = "tutorial.action.pickCan"
    end
    local steps = {}
    for i, label in ipairs(STEPS) do
        steps[i] = lang.text(label)
    end
    local text = lang.format(detail, arg)
    if row == HINTS.LOADING and text:find("/exit", 1, true) then
        -- Some older welcome texts still tell players to quit the game.
        text = lang.text("tutorial.msg.goal")
    elseif control == SEAT or hint == "START_EMPTY" then
        text = text:gsub("%[F%]", "[ENTER_EXIT]")
    end
    return {
        title = lang.text("tutorial.step.checklist"),
        good = lang.text("tutorial.step.good"),
        tipsLabel = lang.text("tutorial.step.tips"),
        steps = steps,
        key = control and bound(keys, control),
        verb = control and (hold and lang.text("tutorial.action.hold") or lang.text("tutorial.action.press")),
        action = lang.format(action, arg),
        detail = bind(text, keys),
    }
end

return { bind = bind, build = build }
