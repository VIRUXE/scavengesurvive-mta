-- The /help window's content (client/help.lua draws it): short topics in plain words for a player who has never
-- played a survival game. Upstream's /help was only the GENCOMDHELP command list (core/player/commands.pwn) and
-- its crafting help sat behind /recipes (core/player/recipes.pwn Dialog_ShowCraftHelp); the port gathers the basics
-- in one place. {interact}, {putaway}, {dropitem}, {inventory}, {reloadweapon}, {enginebay} and {chat} stand for
-- the key the player has bound to that command, so the text names the key they really press.
local help = {}

-- lang:begin
local T = {
    title = "chat.help.title",
    hint = "chat.help.hint",
    back = "chat.help.back",
    next = "chat.help.next",
    close = "common.help.close",
    key = "chat.help.keyHeader",
    action = "chat.help.actionHeader",
    command = "chat.list.command",
    hold = "chat.help.hold",
    tipLabel = "chat.help.tipLabel",
    warnLabel = "chat.help.warnLabel",

    startTitle = "chat.help.startTitle",
    startSteps = {
        "chat.help.startIntro",
        "chat.help.startDie",
        "chat.help.startFind",
        "chat.help.startSearch",
        "chat.help.startPickup",
        "chat.help.startBars",
        "chat.help.startPlayers",
    },
    startTip = "chat.help.startTip",

    keysTitle = "chat.help.keysTitle",
    keyInteract = "chat.help.keyInteract",
    keyInteractHold = "chat.help.keyInteractHold",
    keyPutaway = "chat.help.keyPutaway",
    keyDropitem = "chat.help.keyDropitem",
    keyInventory = "chat.help.keyInventory",
    keyReload = "chat.help.keyReload",
    keyChat = "chat.help.keyChat",
    keyCarEngine = "chat.help.keyCarEngine",
    keyCarLights = "chat.help.keyCarLights",
    keyCarRadio = "chat.help.keyCarRadio",
    keyEngine = "chat.help.keyEngine",
    keysTip = "chat.help.keysTip",

    aliveTitle = "chat.help.aliveTitle",
    aliveSteps = {
        "chat.help.aliveEat",
        "chat.help.aliveDrink",
        "chat.help.aliveLowBars",
        "chat.help.aliveRaw",
        "chat.help.aliveBleed",
        "chat.help.aliveBandage",
        "chat.help.aliveInventory",
    },
    aliveWarn = "chat.help.aliveWarn",

    itemsTitle = "chat.help.itemsTitle",
    itemsSteps = {
        "chat.help.itemsHands",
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
    },
    weaponsWarn = "chat.help.weaponsWarn",

    carsTitle = "chat.help.carsTitle",
    carsSteps = {
        "chat.help.carsCondition",
        "chat.help.carsEnter",
        "chat.help.carsEngine",
        "chat.help.carsFuel",
        "chat.help.carsBonnet",
        "chat.help.carsRepair",
        "chat.help.carsTrunk",
        "chat.help.carsLock",
    },
    carsWarn = "chat.help.carsWarn",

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
    },
    deathTip = "chat.help.deathTip",

    talkTitle = "chat.help.talkTitle",
    talkSteps = {
        "chat.help.talkPress",
        "chat.help.talkChannels",
        "chat.help.talkAdmins",
        "chat.help.talkReport",
        "chat.help.talkBug",
        "chat.help.talkRules",
    },
    talkTip = "chat.help.talkTip",

    commandsTitle = "chat.help.commandsTitle",
    cmdRecipes = "chat.commands.recipes",
    cmdChatModes = "chat.help.cmdChatModes",
    cmdReport = "chat.help.cmdReport",
    cmdBug = "chat.help.cmdBug",
    cmdLang = "chat.commands.lang",
    cmdLock = "chat.commands.lock",
    cmdRadio = "chat.commands.radio",
}
-- lang:end

help.T = T

-- the topics in reading order; kind "steps" is a numbered list, "keys" and "commands" are tables
help.TOPICS = {
    { id = "start", title = T.startTitle, steps = T.startSteps, tip = T.startTip },
    { id = "keys", title = T.keysTitle, kind = "keys", tip = T.keysTip },
    { id = "alive", title = T.aliveTitle, steps = T.aliveSteps, warn = T.aliveWarn },
    { id = "items", title = T.itemsTitle, steps = T.itemsSteps, tip = T.itemsTip },
    { id = "weapons", title = T.weaponsTitle, steps = T.weaponsSteps, warn = T.weaponsWarn },
    { id = "cars", title = T.carsTitle, steps = T.carsSteps, warn = T.carsWarn },
    { id = "craft", title = T.craftTitle, steps = T.craftSteps, tip = T.craftTip },
    { id = "death", title = T.deathTitle, steps = T.deathSteps, tip = T.deathTip },
    { id = "talk", title = T.talkTitle, steps = T.talkSteps, tip = T.talkTip },
    { id = "commands", title = T.commandsTitle, kind = "commands" },
}

-- { command, text, hold } rows of the Keys table; hold = the row is "Hold <key>"
help.KEY_ROWS = {
    { "interact", T.keyInteract },
    { "interact", T.keyInteractHold, hold = true },
    { "putaway", T.keyPutaway },
    { "dropitem", T.keyDropitem },
    { "inventory", T.keyInventory },
    { "reloadweapon", T.keyReload },
    { "chat", T.keyChat },
    { "putaway", T.keyCarEngine, hold = true },
    { "dropitem", T.keyCarLights },
    { "radio", T.keyCarRadio },
    { "enginebay", T.keyEngine },
}

-- the port's commands upstream's GENCOMDHELP list does not name
help.EXTRA_COMMANDS = {
    { "/recipes", T.cmdRecipes },
    { "/l  /g  /r", T.cmdChatModes },
    { "/report <name>", T.cmdReport },
    { "/bug", T.cmdBug },
    { "/lang", T.cmdLang },
    { "/lock", T.cmdLock },
    { "/radio", T.cmdRadio },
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
    return (tostring(text):gsub("{(%w+)}", function(command)
        return keyLabel(command, keyOf)
    end))
end

-- the Keys table: { { "[F]", "Pick up, use, eat, open" }, ... } with texts through tr
function help.keyRows(keyOf, tr)
    tr = tr or identity
    local rows = {}
    for _, row in ipairs(help.KEY_ROWS) do
        local key = keyLabel(row[1], keyOf)
        if row.hold then
            key = string.format(tr(T.hold), key)
        end
        rows[#rows + 1] = { key, help.fill(tr(row[2]), keyOf) }
    end
    return rows
end

-- the Commands table: upstream's GENCOMDHELP rows (chat.helpWindow) and then the port's own, all in one colour
-- per row; rows = { { "/cmd", "description", colour = "#RRGGBB" } }
function help.commandRows(upstreamRows, tr)
    tr = tr or identity
    local rows = {}
    for _, row in ipairs(upstreamRows or {}) do
        rows[#rows + 1] = row
    end
    for _, row in ipairs(help.EXTRA_COMMANDS) do
        rows[#rows + 1] = { row[1], tr(row[2]), colour = "#FFFFFF" }
    end
    return rows
end

return help
