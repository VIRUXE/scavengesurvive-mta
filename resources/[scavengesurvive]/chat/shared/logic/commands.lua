-- The slash commands a player may type, for the web chat's input: it completes a command's name and lays its
-- parameters out as labelled boxes (the box being filled shows its description and offers choices). The staff
-- commands come from the staff resource's own registry, so they are not here; neither are the developer tools
-- (dev, sfx, attachedit, /vehiclespots, /lootspots). Every entry was written from the command's handler:
--   chat      server/main.lua       (modeCommand, playerCommand, addCommandHandler)
--   auth      server/main.lua       lang, tooltips, welcome, changepass
--   character server/death.lua, poses.lua, travel.lua
--   crafting  server/main.lua (craft), client/recipes.lua (recipes)
--   radio     server/main.lua       radio, freq
--   tutorial  server/main.lua       tutorial
--   vehicles  client/main.lua       lock
--
-- A parameter is { name, about, kind, choices, optional, rest, secret }:
--   name     the box's label, one or two lowercase words
--   about    one short phrase shown while the box is being filled
--   kind     "player" offers the names of the players online, "choice" offers `choices`, nil is free text
--   choices  fixed words, exactly what the command parses (never translated)
--   optional the box may be left empty
--   rest     the last parameter when it is a sentence: spaces stay in it
--   secret   a password: the page neither echoes nor remembers it
-- Texts the player reads sit between the lang markers and are translated by that text (lib's lang module); the
-- command names, kinds and choices below stay outside, they are what the server parses.

-- lang:begin
local T = {
    -- what the commands do (a few plain words, as a player would say it)
    chatGlobal = "chat.commands.chatGlobal",
    chatLocal = "chat.commands.chatLocal",
    chatRadio = "chat.commands.chatRadio",
    me = "chat.commands.me",
    quiet = "chat.commands.quiet",
    lang = "chat.commands.lang",
    help = "chat.commands.help",
    recipes = "chat.commands.recipes",
    craft = "chat.commands.craft",
    radio = "chat.commands.radio",
    freq = "chat.commands.freq",
    lock = "chat.commands.lock",
    dropall = "chat.commands.dropall",
    lay = "chat.commands.lay",
    flipkick = "chat.commands.flipkick",
    aimshout = "chat.commands.aimshout",
    mstats = "chat.commands.mstats",
    tooltips = "chat.commands.tooltips",
    welcome = "chat.commands.welcome",
    tutorial = "chat.commands.tutorial",
    rules = "chat.commands.rules",
    admins = "chat.commands.admins",
    chatinfo = "chat.commands.chatinfo",
    credits = "chat.commands.credits",
    motd = "chat.commands.motd",
    pos = "chat.commands.pos",
    changepass = "chat.commands.changepass",

    -- the parameters: the label of a box, then what to put in it
    message = "chat.args.message",
    globalAbout = "chat.args.globalAbout",
    localAbout = "chat.args.localAbout",
    radioAbout = "chat.args.radioAbout",
    action = "chat.args.action",
    actionAbout = "chat.args.actionAbout",
    state = "chat.args.state",
    stateAbout = "chat.args.stateAbout",
    frequency = "chat.args.frequency",
    frequencyAbout = "chat.args.frequencyAbout",
    shout = "chat.args.shout",
    shoutAbout = "chat.args.shoutAbout",
    oldPassword = "chat.args.oldPassword",
    oldPasswordAbout = "chat.args.oldPasswordAbout",
    newPassword = "chat.args.newPassword",
    newPasswordAbout = "chat.args.newPasswordAbout",
}
-- lang:end

-- in the order they are offered
local COMMANDS = {
    {
        name = "g",
        about = T.chatGlobal,
        params = { { name = T.message, about = T.globalAbout, optional = true, rest = true } },
    },
    {
        name = "l",
        about = T.chatLocal,
        params = { { name = T.message, about = T.localAbout, optional = true, rest = true } },
    },
    {
        name = "r",
        about = T.chatRadio,
        params = { { name = T.message, about = T.radioAbout, optional = true, rest = true } },
    },
    { name = "me", about = T.me, params = { { name = T.action, about = T.actionAbout, rest = true } } },
    { name = "quiet", about = T.quiet },
    { name = "lang", about = T.lang },
    { name = "help", about = T.help },
    { name = "recipes", about = T.recipes },
    { name = "craft", about = T.craft },
    {
        name = "radio",
        about = T.radio,
        params = {
            { name = T.state, about = T.stateAbout, kind = "choice", choices = { "on", "off" }, optional = true },
        },
    },
    { name = "freq", about = T.freq, params = { { name = T.frequency, about = T.frequencyAbout } } },
    { name = "lock", about = T.lock },
    { name = "dropall", about = T.dropall },
    { name = "lay", about = T.lay },
    { name = "flipkick", about = T.flipkick },
    { name = "aimshout", about = T.aimshout, params = { { name = T.shout, about = T.shoutAbout, rest = true } } },
    { name = "mstats", about = T.mstats },
    { name = "tooltips", about = T.tooltips },
    { name = "welcome", about = T.welcome },
    { name = "tutorial", about = T.tutorial },
    { name = "rules", about = T.rules },
    { name = "admins", about = T.admins },
    { name = "chatinfo", about = T.chatinfo },
    { name = "credits", about = T.credits },
    { name = "motd", about = T.motd },
    { name = "pos", about = T.pos },
    {
        name = "changepass",
        about = T.changepass,
        params = {
            { name = T.oldPassword, about = T.oldPasswordAbout, secret = true },
            { name = T.newPassword, about = T.newPasswordAbout, secret = true },
        },
    },
}

-- commands that exist but are never offered: aliases of one above, and the ones the keys run
local HIDDEN = {
    global = true,
    ["local"] = true,
    recipe = true,
    interact = true,
    dropitem = true,
    putaway = true,
    inventory = true,
    reloadweapon = true,
    unloadweapon = true,
    glovebox = true,
    enginebay = true,
    goggles = true,
    staffpanel = true,
}

-- A command as the page is told it (web/src/chat/types.ts Command), its texts through text() (the reader's language).
local function view(command, text)
    local params = {}
    for i, p in ipairs(command.params or {}) do
        params[i] = {
            name = text(p.name),
            about = text(p.about),
            kind = p.kind,
            choices = p.choices,
            optional = p.optional,
            rest = p.rest,
            secret = p.secret,
        }
    end
    return { name = command.name, about = text(command.about), params = params }
end

-- A staff field's name is its usage text ("player|name", "name|model", "get|goto|enter"): the box gets a label
-- instead, since its choices are offered as buttons and never need spelling out.
local function staffLabel(f, options)
    if f.kind == "player" then
        return "player"
    elseif options then
        return "option"
    end
    return (f.name:gsub("|", " or "))
end

-- A staff command (staff's getChatCommands: name, usage, help and the fields its usage parses into: { name, kind =
-- "player" | "choice" | "text", optional, options }) the same way. Staff texts are English, as registered; a box
-- shows what the command does while it is filled, and the last free-text box takes the rest of the line.
local function staffView(command)
    local params = {}
    local fields = command.fields or {}
    for i, f in ipairs(fields) do
        local options = f.options and #f.options > 0 and f.options or nil
        params[i] = {
            name = staffLabel(f, options),
            about = command.help or command.usage,
            kind = f.kind == "player" and "player" or (options and "choice" or nil),
            choices = options,
            optional = f.optional or nil,
            rest = (i == #fields and f.kind == "text") or nil,
        }
    end
    return { name = command.name, about = command.help, params = params, staff = true }
end

return { COMMANDS = COMMANDS, HIDDEN = HIDDEN, view = view, staffView = staffView }
