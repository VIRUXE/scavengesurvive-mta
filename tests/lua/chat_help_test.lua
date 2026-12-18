local dir = "resources/[scavengesurvive]/chat/shared/logic/"
local help = dofile(dir .. "help.lua")
local commands = dofile(dir .. "commands.lua").COMMANDS

local function tr(key)
    if key == "chat.help.hold" then
        return "Hold %s"
    end
    return key
end

local rows = {}
for _, row in ipairs(help.commandRows(commands, tr)) do
    local name = assert(row[1]:match("^/(%w+)"))
    assert(not rows[name], "Duplicate command " .. name)
    rows[name] = row
end
for _, command in ipairs(commands) do
    assert(rows[command.name][2] == command.about, command.name)
end
assert(rows.report and rows.bug and not rows.restartinfo)
assert(rows.radio[1] == "/radio [on|off]")
assert(rows.changepass[1] == "/changepass <chat.args.oldPassword> <chat.args.newPassword>")

local bindings = { ranking = ".", sprint = "lshift", crouch = "c", enter_exit = "k", glovebox = "v" }
local function keyOf(name)
    return bindings[name] or name
end
local actions = {}
for _, row in ipairs(help.keyRows(keyOf, tr)) do
    actions[row[2]] = row[1]
end
assert(actions["ranking.window.title"] == "Hold [.]")
assert(actions["chat.help.glovebox"] == "[V]")
assert(actions["chat.help.surrender"] == "[LSHIFT] + [C]")
assert(help.fill("{enter_exit} {glovebox}", keyOf) == "[K] [V]")
local view = help.view("pt", commands, keyOf, function(key)
    if key == "chat.help.startPickup" then
        return "Take it with {interact}"
    end
    return tr(key)
end)
assert(view.code == "pt" and view.labels.search == "chat.help.search")
assert(#view.topics == #help.TOPICS and view.topics[1].steps[2] == "Take it with [INTERACT]")
local pages = {}
for _, page in ipairs(view.topics) do
    assert(not pages[page.id] and (page.steps or (page.rows and page.columns)))
    pages[page.id] = page
end
assert(pages.start.warn and pages.alive.warn and pages.keys.tip)
assert(#pages.keys.rows == #help.KEY_ROWS and #pages.commands.rows == #commands + 2)
print("Chat help checks passed")
