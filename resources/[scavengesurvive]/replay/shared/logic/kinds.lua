-- Event kinds replay keeps and shows (docs/superpowers/specs/2026-11-23-replay-design.md). One entry per line,
-- `["domain.kind"] = { label = L(<English>), color = "#rrggbb", group = "..." }`: tools/replay_import_log.py reads the
-- keys of this file with a regular expression, so keep that shape. `label` is a template, {field} is replaced by the
-- event's own field (uname, direction, ...); fields an event lacks print as "?". The labels are written in English
-- inside L(...) so tools/lang_qa.py collects them; server/session.lua translates the template into the viewer's
-- language (lib lang, data/generated/strings_<code>.lua) before filling it, so a translation keeps every {field}.
-- Pure data, safe to load on both sides.
local function L(text)
    return text
end

return {
    -- items
    ["item.taken"] = { label = L("Took {uname} from a container"), color = "#f0a030", group = "item" },
    ["item.dropped"] = { label = L("Dropped {uname}"), color = "#f0a030", group = "item" },
    ["item.pickedUp"] = { label = L("Picked up {uname}"), color = "#f0a030", group = "item" },
    ["item.putAway"] = { label = L("Put away {uname}"), color = "#c89040", group = "item" },
    ["item.containerMoved"] = { label = L("Moved {uname} ({direction})"), color = "#c89040", group = "item" },
    ["item.destroyed"] = { label = L("{uname} destroyed ({reason})"), color = "#d05050", group = "item" },
    ["item.created"] = { label = L("{uname} created ({source})"), color = "#80b060", group = "item" },
    ["item.transferred"] = { label = L("Loaded {uname} from {world_uname}"), color = "#c89040", group = "item" },
    ["item.given"] = { label = L("Gave {uname} to {to}"), color = "#f0a030", group = "item" },
    ["item.worn"] = { label = L("Wore {uname} ({slot})"), color = "#a08850", group = "item" },
    ["item.unworn"] = { label = L("Took off {slot} item"), color = "#a08850", group = "item" },
    ["item.clothesSwapped"] = { label = L("Changed clothes"), color = "#a08850", group = "item" },
    ["item.vendingGlassBroken"] = { label = L("Broke a vending machine"), color = "#d05050", group = "item" },
    ["crafting.finished"] = { label = L("Crafted {uname}"), color = "#80b060", group = "item" },
    ["machine.finished"] = { label = L("Machine finished {uname}"), color = "#80b060", group = "item" },
    ["cooker.foodPlaced"] = { label = L("Put food on a cooker"), color = "#80b060", group = "item" },
    ["cooker.cooked"] = { label = L("Food cooked"), color = "#80b060", group = "item" },
    -- defences and structures
    ["building.placed"] = { label = L("Placed {uname}"), color = "#40a0e0", group = "building" },
    ["building.removed"] = { label = L("Took down {uname}"), color = "#e04040", group = "building" },
    ["building.moved"] = { label = L("Moved {uname} ({pose})"), color = "#40a0e0", group = "building" },
    ["building.keypadOpened"] = { label = L("Opened the keypad of {uname}"), color = "#40e0a0", group = "building" },
    ["building.keypadFailed"] = {
        label = L("Wrong keypad code on {uname} (#{attempts})"),
        color = "#e04040",
        group = "building",
    },
    ["building.keypadBypassed"] = { label = L("Bypassed keypad of {uname}"), color = "#e04040", group = "building" },
    ["building.keypadInstalled"] = { label = L("Fitted a keypad to {uname}"), color = "#40a0e0", group = "building" },
    ["building.covered"] = { label = L("Roofed {uname}"), color = "#40a0e0", group = "building" },
    ["building.coverDenied"] = { label = L("Roof refused on {uname}"), color = "#8080a0", group = "building" },
    ["explosive.armed"] = { label = L("Armed {uname}"), color = "#ff8000", group = "explosive" },
    ["explosive.detonated"] = { label = L("{uname} detonated"), color = "#ff4000", group = "explosive" },
    -- vehicles
    ["vehicle.entered"] = {
        label = L("Got in vehicle {vehicle_id} (model {model}, seat {seat})"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.exited"] = { label = L("Got out of vehicle {vehicle_id}"), color = "#a060e0", group = "vehicle" },
    ["vehicle.lockToggled"] = {
        label = L("Locked/unlocked vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.accToggled"] = { label = L("Engine of vehicle {vehicle_id}"), color = "#a060e0", group = "vehicle" },
    ["vehicle.engineStalled"] = {
        label = L("Engine of vehicle {vehicle_id} stalled ({code})"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.overheated"] = {
        label = L("Gun of vehicle {vehicle_id} overheated"),
        color = "#ff4000",
        group = "vehicle",
    },
    ["vehicle.pushed"] = { label = L("Pushed vehicle {vehicle_id}"), color = "#a060e0", group = "vehicle" },
    ["vehicle.exploded"] = { label = L("Vehicle {vehicle_id} exploded"), color = "#ff4000", group = "vehicle" },
    ["vehicle.removed"] = {
        label = L("Vehicle {vehicle_id} removed ({reason})"),
        color = "#d05050",
        group = "vehicle",
    },
    ["vehicle.gloveboxOpened"] = {
        label = L("Opened the glovebox of vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.refuelled"] = { label = L("Refuelled vehicle {vehicle_id}"), color = "#a060e0", group = "vehicle" },
    ["vehicle.wheelRemoved"] = {
        label = L("Removed wheel of vehicle {vehicle_id}"),
        color = "#e04040",
        group = "vehicle",
    },
    ["vehicle.wheelFitted"] = {
        label = L("Fitted wheel to vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.partRemoved"] = {
        label = L("Removed part of vehicle {vehicle_id}"),
        color = "#e04040",
        group = "vehicle",
    },
    ["vehicle.partInstalled"] = {
        label = L("Fitted a part to vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.towbarFitted"] = {
        label = L("Fitted a towbar to vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.towbarRemoved"] = {
        label = L("Removed a towbar from vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.ropeTied"] = { label = L("Tied a rope to vehicle {vehicle_id}"), color = "#a060e0", group = "vehicle" },
    ["vehicle.ropeUntied"] = { label = L("Untied rope of vehicle {vehicle_id}"), color = "#a060e0", group = "vehicle" },
    ["vehicle.trailerAttached"] = {
        label = L("Attached a trailer to vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.trailerDetached"] = {
        label = L("Detached trailer of vehicle {vehicle_id}"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.sunk"] = { label = L("Vehicle {vehicle_id} sank"), color = "#d05050", group = "vehicle" },
    ["vehicle.rescued"] = { label = L("Vehicle {vehicle_id} rescued"), color = "#8080a0", group = "vehicle" },
    -- the character
    ["character.spawned"] = { label = L("Spawned"), color = "#40c040", group = "character" },
    ["character.died"] = { label = L("Died ({cause})"), color = "#ff2020", group = "character" },
    ["character.knockedOut"] = { label = L("Knocked out"), color = "#e0a0a0", group = "character" },
    ["character.wokeUp"] = { label = L("Woke up"), color = "#e0a0a0", group = "character" },
    ["character.rescued"] = { label = L("Rescued from under the map"), color = "#8080a0", group = "character" },
    ["session.joined"] = { label = L("Joined the server"), color = "#60c060", group = "session" },
    ["session.authenticated"] = { label = L("Logged in"), color = "#60c060", group = "session" },
    ["session.left"] = { label = L("Left the server ({quit_reason})"), color = "#c06060", group = "session" },
    -- the world
    ["world.crateOpened"] = { label = L("Opened a crate"), color = "#e0c040", group = "world" },
    ["world.dumpsterOpened"] = { label = L("Opened a dumpster"), color = "#e0c040", group = "world" },
    ["world.doorHauled"] = { label = L("Hauled a door"), color = "#e0c040", group = "world" },
    ["world.doorDropped"] = { label = L("Dropped a door"), color = "#e0c040", group = "world" },
    ["world.buttonPressed"] = { label = L("Pressed a button"), color = "#e0c040", group = "world" },
    ["world.lockupUnlocked"] = { label = L("Unlocked a lockup"), color = "#e0c040", group = "world" },
    ["floodlight.toggled"] = { label = L("Switched a floodlight"), color = "#e0c040", group = "world" },
    ["generator.started"] = { label = L("Started a generator"), color = "#e0c040", group = "world" },
    ["generator.stopped"] = { label = L("Stopped a generator"), color = "#e0c040", group = "world" },
    ["power.leverPulled"] = { label = L("Pulled a power lever"), color = "#e0c040", group = "world" },
    -- radios
    ["radio.powerToggled"] = { label = L("Switched a {device} radio"), color = "#e0c040", group = "world" },
    ["radio.tuned"] = { label = L("Tuned a radio to {freq}"), color = "#e0c040", group = "world" },
    ["radio.settingChanged"] = { label = L("Set a radio's {key}"), color = "#e0c040", group = "world" },
    ["radio.batteryMoved"] = { label = L("Radio battery: {action}"), color = "#e0c040", group = "world" },
    ["radio.broadcastStarted"] = { label = L("Started broadcasting on {freq}"), color = "#e0c040", group = "world" },
    ["radio.broadcastStopped"] = { label = L("Stopped broadcasting"), color = "#e0c040", group = "world" },
    ["radio.transmitRefused"] = { label = L("Radio refused: {code}"), color = "#d0d0d0", group = "chat" },
    -- talk and staff
    ["chat.messageSent"] = { label = "[{mode}] {text}", color = "#d0d0d0", group = "chat" },
    ["staff.actionTaken"] = { label = L("Staff {action} by {actor}"), color = "#ff80c0", group = "staff" },
    ["staff.dutyChanged"] = { label = L("Duty changed"), color = "#ff80c0", group = "staff" },
    -- recorded by replay itself (server/recorder.lua), not read from the log
    ["replay.hit"] = { label = L("Hit by weapon {weapon} for {loss}"), color = "#ff2020", group = "combat" },
}
