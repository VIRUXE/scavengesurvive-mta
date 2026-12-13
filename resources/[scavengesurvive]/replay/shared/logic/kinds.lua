-- Event kinds replay keeps and shows (docs/superpowers/specs/2026-11-23-replay-design.md). One entry per line,
-- `["domain.kind"] = { label = L(<key>), color = "#rrggbb", group = "..." }`: tools/replay_import_log.py reads the
-- keys of this file with a regular expression, so keep that shape. `label` is the key of a template (replay.event.*
-- in data/lang), {field} is replaced by the event's own field (uname, direction, ...); fields an event lacks print
-- as "?". server/session.lua translates the template into the viewer's language (lib lang) before filling it, so
-- a translation keeps every {field}.
-- Pure data, safe to load on both sides.
local function L(key)
    return key
end

return {
    -- items
    ["item.taken"] = { label = L("replay.event.itemTaken"), color = "#f0a030", group = "item" },
    ["item.dropped"] = { label = L("replay.event.itemDropped"), color = "#f0a030", group = "item" },
    ["item.pickedUp"] = { label = L("replay.event.itemPickedUp"), color = "#f0a030", group = "item" },
    ["item.putAway"] = { label = L("replay.event.itemPutAway"), color = "#c89040", group = "item" },
    ["item.containerMoved"] = { label = L("replay.event.itemMoved"), color = "#c89040", group = "item" },
    ["item.destroyed"] = { label = L("replay.event.itemDestroyed"), color = "#d05050", group = "item" },
    ["item.created"] = { label = L("replay.event.itemCreated"), color = "#80b060", group = "item" },
    ["item.transferred"] = { label = L("replay.event.itemLoaded"), color = "#c89040", group = "item" },
    ["item.given"] = { label = L("replay.event.itemGiven"), color = "#f0a030", group = "item" },
    ["item.worn"] = { label = L("replay.event.itemWorn"), color = "#a08850", group = "item" },
    ["item.unworn"] = { label = L("replay.event.itemUnworn"), color = "#a08850", group = "item" },
    ["item.clothesSwapped"] = { label = L("replay.event.clothesChanged"), color = "#a08850", group = "item" },
    ["item.vendingGlassBroken"] = { label = L("replay.event.vendingBroken"), color = "#d05050", group = "item" },
    ["crafting.finished"] = { label = L("replay.event.crafted"), color = "#80b060", group = "item" },
    ["machine.finished"] = { label = L("replay.event.machineFinished"), color = "#80b060", group = "item" },
    ["cooker.foodPlaced"] = { label = L("replay.event.cookerFoodPlaced"), color = "#80b060", group = "item" },
    ["cooker.cooked"] = { label = L("replay.event.foodCooked"), color = "#80b060", group = "item" },
    -- defences and structures
    ["building.placed"] = { label = L("replay.event.buildingPlaced"), color = "#40a0e0", group = "building" },
    ["building.removed"] = { label = L("replay.event.buildingRemoved"), color = "#e04040", group = "building" },
    ["building.moved"] = { label = L("replay.event.buildingMoved"), color = "#40a0e0", group = "building" },
    ["building.keypadOpened"] = { label = L("replay.event.keypadOpened"), color = "#40e0a0", group = "building" },
    ["building.keypadFailed"] = {
        label = L("replay.event.keypadWrongCode"),
        color = "#e04040",
        group = "building",
    },
    ["building.keypadBypassed"] = { label = L("replay.event.keypadBypassed"), color = "#e04040", group = "building" },
    ["building.keypadInstalled"] = { label = L("replay.event.keypadFitted"), color = "#40a0e0", group = "building" },
    ["building.covered"] = { label = L("replay.event.buildingRoofed"), color = "#40a0e0", group = "building" },
    ["building.coverDenied"] = { label = L("replay.event.roofRefused"), color = "#8080a0", group = "building" },
    ["explosive.armed"] = { label = L("replay.event.explosiveArmed"), color = "#ff8000", group = "explosive" },
    ["explosive.detonated"] = { label = L("replay.event.explosiveDetonated"), color = "#ff4000", group = "explosive" },
    -- vehicles
    ["vehicle.entered"] = {
        label = L("replay.event.vehicleEntered"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.exited"] = { label = L("replay.event.vehicleExited"), color = "#a060e0", group = "vehicle" },
    ["vehicle.lockToggled"] = {
        label = L("replay.event.vehicleLocked"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.accToggled"] = { label = L("replay.event.vehicleEngine"), color = "#a060e0", group = "vehicle" },
    ["vehicle.engineStalled"] = {
        label = L("replay.event.vehicleStalled"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.overheated"] = {
        label = L("replay.event.vehicleGunOverheated"),
        color = "#ff4000",
        group = "vehicle",
    },
    ["vehicle.pushed"] = { label = L("replay.event.vehiclePushed"), color = "#a060e0", group = "vehicle" },
    ["vehicle.exploded"] = { label = L("replay.event.vehicleExploded"), color = "#ff4000", group = "vehicle" },
    ["vehicle.removed"] = {
        label = L("replay.event.vehicleRemoved"),
        color = "#d05050",
        group = "vehicle",
    },
    ["vehicle.gloveboxOpened"] = {
        label = L("replay.event.vehicleGloveboxOpened"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.refuelled"] = { label = L("replay.event.vehicleRefuelled"), color = "#a060e0", group = "vehicle" },
    ["vehicle.wheelRemoved"] = {
        label = L("replay.event.vehicleWheelRemoved"),
        color = "#e04040",
        group = "vehicle",
    },
    ["vehicle.wheelFitted"] = {
        label = L("replay.event.vehicleWheelFitted"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.partRemoved"] = {
        label = L("replay.event.vehiclePartRemoved"),
        color = "#e04040",
        group = "vehicle",
    },
    ["vehicle.partInstalled"] = {
        label = L("replay.event.vehiclePartFitted"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.towbarFitted"] = {
        label = L("replay.event.vehicleTowbarFitted"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.towbarRemoved"] = {
        label = L("replay.event.vehicleTowbarRemoved"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.ropeTied"] = { label = L("replay.event.vehicleRopeTied"), color = "#a060e0", group = "vehicle" },
    ["vehicle.ropeUntied"] = { label = L("replay.event.vehicleRopeUntied"), color = "#a060e0", group = "vehicle" },
    ["vehicle.trailerAttached"] = {
        label = L("replay.event.vehicleTrailerAttached"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.trailerDetached"] = {
        label = L("replay.event.vehicleTrailerDetached"),
        color = "#a060e0",
        group = "vehicle",
    },
    ["vehicle.sunk"] = { label = L("replay.event.vehicleSank"), color = "#d05050", group = "vehicle" },
    ["vehicle.rescued"] = { label = L("replay.event.vehicleRescued"), color = "#8080a0", group = "vehicle" },
    -- the character
    ["character.spawned"] = { label = L("replay.event.spawned"), color = "#40c040", group = "character" },
    ["character.died"] = { label = L("replay.event.died"), color = "#ff2020", group = "character" },
    ["character.knockedOut"] = { label = L("common.state.knockedOut"), color = "#e0a0a0", group = "character" },
    ["character.wokeUp"] = { label = L("replay.event.wokeUp"), color = "#e0a0a0", group = "character" },
    ["character.rescued"] = { label = L("replay.event.rescuedFromMap"), color = "#8080a0", group = "character" },
    ["session.joined"] = { label = L("replay.event.joined"), color = "#60c060", group = "session" },
    ["session.authenticated"] = { label = L("replay.event.loggedIn"), color = "#60c060", group = "session" },
    ["session.left"] = { label = L("replay.event.left"), color = "#c06060", group = "session" },
    -- the world
    ["world.crateOpened"] = { label = L("replay.event.crateOpened"), color = "#e0c040", group = "world" },
    ["world.dumpsterOpened"] = { label = L("replay.event.dumpsterOpened"), color = "#e0c040", group = "world" },
    ["world.doorHauled"] = { label = L("replay.event.doorHauled"), color = "#e0c040", group = "world" },
    ["world.doorDropped"] = { label = L("replay.event.doorDropped"), color = "#e0c040", group = "world" },
    ["world.buttonPressed"] = { label = L("replay.event.buttonPressed"), color = "#e0c040", group = "world" },
    ["world.lockupUnlocked"] = { label = L("replay.event.lockupUnlocked"), color = "#e0c040", group = "world" },
    ["floodlight.toggled"] = { label = L("replay.event.floodlightSwitched"), color = "#e0c040", group = "world" },
    ["generator.started"] = { label = L("replay.event.generatorStarted"), color = "#e0c040", group = "world" },
    ["generator.stopped"] = { label = L("replay.event.generatorStopped"), color = "#e0c040", group = "world" },
    ["power.leverPulled"] = { label = L("replay.event.leverPulled"), color = "#e0c040", group = "world" },
    -- radios
    ["radio.powerToggled"] = { label = L("replay.event.radioSwitched"), color = "#e0c040", group = "world" },
    ["radio.tuned"] = { label = L("replay.event.radioTuned"), color = "#e0c040", group = "world" },
    ["radio.settingChanged"] = { label = L("replay.event.radioSetting"), color = "#e0c040", group = "world" },
    ["radio.batteryMoved"] = { label = L("replay.event.radioBattery"), color = "#e0c040", group = "world" },
    ["radio.broadcastStarted"] = { label = L("replay.event.broadcastStarted"), color = "#e0c040", group = "world" },
    ["radio.broadcastStopped"] = { label = L("replay.event.broadcastStopped"), color = "#e0c040", group = "world" },
    ["radio.transmitRefused"] = { label = L("replay.event.radioRefused"), color = "#d0d0d0", group = "chat" },
    -- talk and staff
    ["chat.messageSent"] = { label = "[{mode}] {text}", color = "#d0d0d0", group = "chat" },
    ["staff.actionTaken"] = { label = L("replay.event.staffAction"), color = "#ff80c0", group = "staff" },
    ["staff.dutyChanged"] = { label = L("replay.event.dutyChanged"), color = "#ff80c0", group = "staff" },
    -- recorded by replay itself (server/recorder.lua), not read from the log
    ["replay.hit"] = { label = L("replay.event.hitByWeapon"), color = "#ff2020", group = "combat" },
}
