-- The in-game guide. Placeholders use the same key lookup as the rotating tips.
local help = {}

-- lang:begin
local T = {
    guide = "chat.help.guide",
    wiki = "chat.help.wiki",
    search = "chat.help.search",
    none = "chat.help.none",
    defaults = "chat.help.defaults",
    title = "chat.help.title",
    hint = "chat.help.hint",
    back = "chat.help.back",
    next = "chat.help.next",
    close = "common.help.close",
    key = "chat.help.keyHeader",
    action = "chat.help.actionHeader",
    command = "chat.list.command",
    description = "chat.list.description",
    hold = "chat.help.hold",
    tipLabel = "chat.help.tipLabel",
    warnLabel = "chat.help.warnLabel",

    startTitle = "chat.help.startTitle",
    startSteps = {
        "chat.help.startSearch",
        "chat.help.startPickup",
        "chat.help.itemsPockets",
        "chat.help.itemsSee",
        "chat.help.aliveEat",
        "chat.help.aliveDrink",
        "chat.help.aliveBandage",
    },
    startWarn = "chat.help.startPlayers",

    keysTitle = "chat.help.keysTitle",
    keysTip = "chat.help.keysTip",

    aliveTitle = "chat.help.aliveTitle",
    aliveSteps = {
        "chat.help.aliveEat",
        "chat.help.aliveDrink",
        "chat.help.aliveLowBars",
        "chat.help.gas",
        "chat.help.aliveBleed",
        "chat.help.aliveBandage",
        "chat.tips.wounds",
        "chat.tips.dirtyBandage",
        "chat.tips.antibiotics",
        "chat.help.aliveInventory",
        "tutorial.hint.bars",
    },
    aliveWarn = "chat.help.aliveWarn",

    itemsTitle = "chat.help.itemsTitle",
    itemsSteps = {
        "chat.help.itemsHands",
        "chat.help.chooser",
        "chat.help.itemsPockets",
        "chat.help.itemsBig",
        "chat.help.itemsBag",
        "chat.help.itemsSee",
        "chat.help.itemsChoose",
        "chat.help.itemsGround",
    },
    itemsTip = "chat.help.itemsTip",

    weaponsTitle = "chat.help.weaponsTitle",
    weaponsSteps = {
        "chat.help.weaponsAmmo",
        "chat.help.weaponsLoad",
        "chat.help.weaponsReload",
        "chat.help.weaponsHolster",
        "chat.help.weaponsMelee",
        "chat.tips.raiseHands",
        "chat.help.disarm",
    },
    weaponsWarn = "chat.help.weaponsWarn",

    carsTitle = "chat.help.carsTitle",
    carsSteps = {
        "chat.help.carsCondition",
        "chat.help.carsEnter",
        "chat.help.carsEngine",
        "tutorial.hint.dashboard",
        "chat.help.carsFuel",
        "chat.help.carsBonnet",
        "chat.help.carsRepair",
        "chat.help.tyres",
        "chat.help.carsTrunk",
        "chat.help.carsLock",
        "chat.tips.carMoved",
        "chat.tips.carLock",
    },

    craftTitle = "chat.help.craftTitle",
    craftSteps = {
        "chat.help.craftMake",
        "chat.help.craftRecipes",
        "chat.help.craftCombine",
        "chat.help.craftGround",
        "chat.help.craftWorkbench",
    },
    craftTip = "chat.help.craftTip",

    deathTitle = "chat.help.deathTitle",
    deathSteps = {
        "chat.help.deathFinal",
        "chat.help.deathLoot",
        "chat.help.deathRespawn",
        "chat.help.deathQuit",
        "chat.tips.quitHurt",
    },
    deathTip = "chat.help.deathTip",

    talkTitle = "chat.help.talkTitle",
    talkSteps = {
        "chat.help.talkPress",
        "chat.help.talkChannels",
        "chat.help.chatKeys",
        "chat.help.voice",
        "tutorial.hint.radio",
        "chat.tips.radio",
        "chat.help.talkAdmins",
        "chat.help.talkReport",
        "chat.help.talkBug",
        "chat.help.talkRules",
    },
    talkTip = "chat.help.talkTip",

    commandsTitle = "chat.help.commandsTitle",
    cmdReport = "chat.help.cmdReport",
    cmdBug = "chat.help.cmdBug",
    tutorialTitle = "chat.help.tutorialTitle",
    tutorialSteps = { "tutorial.msg.goal", "chat.help.tutorialExit" },
    foodTitle = "chat.help.foodTitle",
    foodSteps = { "chat.tips.rawFood", "chat.tips.campfire", "chat.tips.salty", "chat.help.fish", "item.SeedBag.tip" },
    buildTitle = "chat.help.buildTitle",
    buildSteps = { "chat.tips.defences", "chat.help.placement", "chat.tips.keypad", "chat.help.doors" },
    rankTitle = "ranking.window.title",
    rankSteps = { "chat.help.ranking", "chat.help.skills" },
}
-- lang:end

help.T = T

-- the topics in reading order; kind "steps" is a numbered list, "keys" and "commands" are tables
help.TOPICS = {
    { id = "start", title = T.startTitle, steps = T.startSteps, warn = T.startWarn },
    { id = "keys", title = T.keysTitle, kind = "keys", tip = T.keysTip },
    { id = "tutorial", title = T.tutorialTitle, steps = T.tutorialSteps },
    { id = "alive", title = T.aliveTitle, steps = T.aliveSteps, warn = T.aliveWarn },
    { id = "food", title = T.foodTitle, steps = T.foodSteps },
    { id = "items", title = T.itemsTitle, steps = T.itemsSteps, tip = T.itemsTip },
    { id = "weapons", title = T.weaponsTitle, steps = T.weaponsSteps, warn = T.weaponsWarn },
    { id = "cars", title = T.carsTitle, steps = T.carsSteps },
    { id = "craft", title = T.craftTitle, steps = T.craftSteps, tip = T.craftTip },
    { id = "build", title = T.buildTitle, steps = T.buildSteps },
    { id = "death", title = T.deathTitle, steps = T.deathSteps, tip = T.deathTip },
    { id = "ranking", title = T.rankTitle, steps = T.rankSteps },
    { id = "talk", title = T.talkTitle, steps = T.talkSteps, tip = T.talkTip },
    { id = "commands", title = T.commandsTitle, kind = "commands" },
}

-- The controls are identifiers, only their descriptions are translated.
help.KEY_ROWS = {
    { "ranking", "ranking.window.title", hold = true },
    { "help", "chat.help.title" },
    { "interact", "chat.help.keyInteract" },
    { "interact", "chat.help.keyInteractHold", hold = true },
    { "enter_exit", "hud.action.enter" },
    { "wheel", "hud.action.chooseAction" },
    { "click", "chat.help.confirm" },
    { "putaway", "chat.help.keyPutaway" },
    { "dropitem", "chat.help.keyDropitem" },
    { "dropitem", "chat.help.removeGear" },
    { "inventory", "chat.help.keyInventory" },
    { "reloadweapon", "chat.help.keyReload" },
    { "dropitem", "hud.weapon.holdUnload" },
    { "interact", "hud.action.holdMachineMenu" },
    { "goggles", "chat.help.light" },
    { "enginebay", "chat.help.doors" },
    { "walk", "chat.help.placement" },
    { "crouch", "chat.help.sit", hold = true },
    { "sprint", "chat.help.surrender", combo = "crouch" },
    { "aim_weapon", "/aimshout", combo = "look_behind" },
    { "vehicle_look_behind", "/aimshout", combo = "horn" },
    { "chat", "chat.help.keyChat" },
    { "channel", "chat.help.channel" },
    { "voiceptt", "chat.help.voice" },
    { "radio", "chat.help.keyCarRadio" },
    { "enginebay", "chat.help.keyEngine" },
    { "putaway", "chat.help.accessory" },
    { "putaway", "chat.help.keyCarEngine", hold = true },
    { "dropitem", "chat.help.keyCarLights" },
    { "interact", "hud.action.openTrunk" },
    { "glovebox", "chat.help.glovebox" },
    { "handbrake", "hud.action.tapHandbrake" },
    { "sub_mission", "hud.action.toggleLocks" },
    { "vehicle_secondary_fire", "hud.action.hitchTrailer", alternate = "hud.action.unhitchTrailer" },
}

-- the default tr: English, for a caller with no player to translate for
local function identity(s)
    return exports.data:t("en", s)
end

-- "[F]" for a command's key; keyOf(command) gives the bound key name or nil
local function keyLabel(command, keyOf)
    local key = keyOf(command)
    return "[" .. string.upper(tostring(key or "?")) .. "]"
end

-- a text with its {command} tokens replaced by the keys bound to them
function help.fill(text, keyOf)
    return (tostring(text):gsub("{([%w_]+)}", function(command)
        return keyLabel(command, keyOf)
    end))
end

-- the Keys table: { { "[F]", "Pick up, use, eat, open" }, ... } with texts through tr
function help.keyRows(keyOf, tr)
    tr = tr or identity
    local rows = {}
    for _, row in ipairs(help.KEY_ROWS) do
        local key = keyLabel(row[1], keyOf)
        if row.combo then
            key = key .. " + " .. keyLabel(row.combo, keyOf)
        end
        if row.hold then
            key = string.format(tr(T.hold), key)
        end
        local action = row[2]:sub(1, 1) == "/" and row[2] or tr(row[2])
        if row.alternate then
            action = action .. " / " .. tr(row.alternate)
        end
        rows[#rows + 1] = { key, help.fill(action, keyOf) }
    end
    return rows
end

-- Reuse the public chat registry. Only the two player reports live in the staff registry.
function help.commandRows(commands, tr)
    tr = tr or identity
    local rows = {}
    for _, command in ipairs(commands) do
        local usage = "/" .. command.name
        for _, param in ipairs(command.params or {}) do
            local name = param.choices and table.concat(param.choices, "|") or tr(param.name)
            usage = usage .. " " .. (param.optional and "[" .. name .. "]" or "<" .. name .. ">")
        end
        rows[#rows + 1] = { usage, tr(command.about) }
    end
    rows[#rows + 1] = { "/report", tr(T.cmdReport) }
    rows[#rows + 1] = { "/bug", tr(T.cmdBug) }
    return rows
end

-- Localised quick reference. The longer articles never cross the Lua bridge.
function help.view(code, commands, keyOf, tr)
    local topics, labels = {}, {}
    local names = { "guide", "wiki", "search", "none", "defaults", "title", "hint", "back", "next", "close" }
    for _, name in ipairs(names) do
        labels[name] = tr(T[name])
    end
    labels.tipLabel, labels.warnLabel = tr(T.tipLabel), tr(T.warnLabel)
    local function line(key)
        return key and help.fill(tr(key), keyOf)
    end
    for i, topic in ipairs(help.TOPICS) do
        local page = { id = topic.id, title = tr(topic.title), tip = line(topic.tip), warn = line(topic.warn) }
        if topic.kind == "keys" then
            page.columns = { tr(T.key), tr(T.action) }
            page.rows = help.keyRows(keyOf, tr)
        elseif topic.kind == "commands" then
            page.columns = { tr(T.command), tr(T.description) }
            page.rows = help.commandRows(commands, tr)
        else
            page.steps = {}
            for j, key in ipairs(topic.steps) do
                local item = key:match("^(item%.[^.]+)%.tip$")
                page.steps[j] = (item and tr(item .. ".name") .. " — " or "") .. line(key)
            end
        end
        topics[i] = page
    end
    return { code = code, labels = labels, topics = topics }
end

return help
