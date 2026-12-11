-- luacheck: globals dashboardDesign
-- The HUD draws nothing until it knows the character's stats and hand, and the server pushes both only on change:
-- a (re)started hud client asks for them here and gets the current values back.
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()

-- lang:begin
local HOTWIRE_TIP = "Hotwired: hold Y to twist the wires"
local TIP_FOOTER = "Type /tooltips to toggle these messages"
-- lang:end
local HOTWIRE_TIP_MS = 12000

-- hud's own dashboard logic (pure), for dashboardDesign
local dash
do
    local f = fileOpen("shared/logic/dashboard.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    dash = assert(loadstring(src, "=hud/dashboardlogic.lua"))()
end

-- export: the dashboard design a vehicle type's driver sees (shared/logic/dashboard.lua design), nil for none.
-- vt: data's vehicle type uname, or a table of the fields design reads { uname, category, dash, noEngine, maxFuel }
-- (vehicles: which radio set a vehicle carries follows it).
function dashboardDesign(vt)
    if type(vt) == "string" then
        vt = exports.data:vehicleType(vt)
    end
    if type(vt) ~= "table" then
        return nil
    end
    return dash.design({
        uname = vt.uname,
        category = vt.category,
        dash = vt.dash,
        noEngine = vt.noEngine,
        maxFuel = tonumber(vt.maxFuel),
    })
end

net.handler("hudStateRequested", function(player)
    local stats = exports.character:getStats(player)
    if stats then
        local snapshot = { hp = stats.hp, food = stats.food, thirst = stats.thirst, bleed = stats.bleed }
        snapshot.wounds, snapshot.woundParts = stats.wounds, stats.woundParts
        triggerClientEvent(player, "characterStatsSynced", player, snapshot)
    end
    triggerClientEvent(player, "heldItemChanged", player, exports.items:getHeld(player, true) or false)
end)

-- The dashboard (client/dashboard.lua) asks once, the first time its player drives a hotwired vehicle: the wires
-- hanging under the barrel are new to them. ui's showTip leaves out players with /tooltips off.
net.handler("hotwireTipRequested", function(player)
    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle or getVehicleOccupant(vehicle, 0) ~= player then
        return
    end
    if getElementData(vehicle, "vehicles.ignition") == 1 then
        exports.ui:showTip(player, lang.textFor(player, HOTWIRE_TIP), lang.textFor(player, TIP_FOOTER), HOTWIRE_TIP_MS)
    end
end, { rate = 3 })

-- MTA's own name tag (name + health/armour bar) is never shown; staff on duty draw their own (staff/client/main.lua)
addEventHandler("onPlayerJoin", root, function()
    setPlayerNametagShowing(source, false)
end)
addEventHandler("onResourceStart", resourceRoot, function()
    for _, p in ipairs(getElementsByType("player")) do
        setPlayerNametagShowing(p, false)
    end
end)

-- TEMP (2026-11-27): client script errors relayed by client/main.lua, to find why the HUD dies at join for some
addEventHandler("hudClientErrorReported", root, function(message, file, line)
    if client and type(message) == "string" then
        outputServerLog(
            ("[hud] clientError %s: %s (%s:%s)"):format(
                getPlayerName(client),
                message:sub(1, 400),
                tostring(file):sub(1, 120),
                tostring(line)
            )
        )
    end
end)
