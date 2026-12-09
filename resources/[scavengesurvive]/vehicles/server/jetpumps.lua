-- The airfields' jet fuel pumps on the server (shared/logic/jet-pumps.lua; the pumps are the power resource's sites
-- of kind "pump"): each pump's stock of jet fuel (random at a start, not saved, as the petrol pumps), and who holds
-- which pump's nozzle. A player with empty hands takes the nozzle off a pump (jetNozzleTakeRequested, the
-- interaction chooser) and every client draws it in their hand on the hose (element data "vehicles.jetNozzle" = the
-- site id); it goes back on the pump when hung up there, when the hose would run out past HOSE_LENGTH, and when the
-- player gets in a vehicle, takes something in hand, dies or leaves. The pumping itself is server/main.lua's
-- vehicleInteractRequested (Case J), which asks the globals at the bottom. A pump pumps only while its site is
-- powered (power:isPowered: the lever on and a running Generator wired to its inlet).
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()

local jet
do
    local f = fileOpen("shared/logic/jet-pumps.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    jet = assert(loadstring(src, "=vehicles/jet-pumps.lua"))()
end

local NOZZLE_KEY = "vehicles.jetNozzle"
local CHECK_MS = 500

local pumps -- the pump sites (power), looked up once power runs
local byId = {} -- site id -> site
local stock = {} -- site id -> litres left
local holder = {} -- site id -> the player holding its nozzle
local nozzle = {} -- player -> the site id of the nozzle in their hand

local function powerRunning()
    local res = getResourceFromName("power")
    return res and getResourceState(res) == "running"
end

local function loadPumps()
    if pumps or not powerRunning() then
        return pumps
    end
    local ok, sites = pcall(function()
        return exports.power:getSites()
    end)
    if not ok or type(sites) ~= "table" then
        return nil
    end
    pumps = jet.pumpsOf(sites)
    for _, s in ipairs(pumps) do
        byId[s.id] = s
        if not stock[s.id] then
            stock[s.id] = jet.STOCK_MIN + math.random() * (jet.STOCK_MAX - jet.STOCK_MIN)
        end
    end
    return pumps
end

-- the nozzle goes back on its pump; why: "hung_up", "too_far", "vehicle", "held", "dead", "quit"
local function hangUp(player, why)
    local id = nozzle[player]
    if not id then
        return
    end
    nozzle[player] = nil
    if holder[id] == player then
        holder[id] = nil
    end
    if isElement(player) then
        removeElementData(player, NOZZLE_KEY)
        if why == "too_far" then
            local text = lang.textFor(player, "The hose does not reach any further: the nozzle went back on the pump")
            triggerClientEvent(player, "toastShown", player, text)
        end
    end
    log.event("vehicle.jetNozzleHungUp", {
        player = isElement(player) and player or nil,
        site_id = id,
        reason = why,
        stock = math.floor(stock[id] or 0),
    })
end

net.handler("jetNozzleTakeRequested", function(player, siteId)
    local s = loadPumps() and byId[tostring(siteId)]
    if not s or nozzle[player] or isPedDead(player) or getPedOccupiedVehicle(player) then
        return
    end
    if not exports.character:getCharacterId(player) or exports.items:getHeld(player) then
        return
    end
    local x, y, z = getElementPosition(player)
    local near = jet.pumpAt({ s }, x, y, z, getElementInterior(player), getElementDimension(player), jet.REACH + 1.0)
    if not near then
        return
    end
    if isElement(holder[s.id]) then -- someone else has it (the chooser does not offer it then)
        return
    end
    holder[s.id], nozzle[player] = player, s.id
    setElementData(player, NOZZLE_KEY, s.id, "broadcast", "deny")
    log.event("vehicle.jetNozzleTaken", {
        player = player,
        site_id = s.id,
        powered = exports.power:isPowered(s.id) == true,
        stock = math.floor(stock[s.id] or 0),
    })
end, { rate = 3 })

net.handler("jetNozzleHangUpRequested", function(player)
    hangUp(player, "hung_up")
end, { rate = 3 })

-- the hose's reach and what the player is doing, every CHECK_MS
setTimer(function()
    for player, id in pairs(nozzle) do
        local s = byId[id]
        if not isElement(player) then
            hangUp(player, "quit")
        elseif isPedDead(player) then
            hangUp(player, "dead")
        elseif getPedOccupiedVehicle(player) then
            hangUp(player, "vehicle")
        elseif exports.items:getHeld(player) then
            hangUp(player, "held")
        elseif s then
            local x, y, z = getElementPosition(player)
            if
                getElementDimension(player) ~= (s.dimension or 0)
                or getElementInterior(player) ~= (s.interior or 0)
                or jet.hoseRun(s, x, y, z) > jet.HOSE_LENGTH + 1.0
            then
                hangUp(player, "too_far")
            end
        end
    end
end, CHECK_MS, 0)

addEventHandler("onPlayerQuit", root, function()
    hangUp(source, "quit")
end)

addEventHandler("onPlayerWasted", root, function()
    hangUp(source, "dead")
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, p in ipairs(getElementsByType("player")) do
        removeElementData(p, NOZZLE_KEY) -- a restart forgets who held a nozzle: it is back on its pump
    end
    loadPumps()
end)

-- power (re)started: its sites are read again (the stocks stay)
addEventHandler("onResourceStart", root, function(res)
    if getResourceName(res) == "power" then
        pumps = nil
        loadPumps()
    end
end)

-- For server/main.lua (Case J) --------------------------------------------------------------------------------------

-- the pump site id whose nozzle the player holds, or nil
function jetNozzleOf(player)
    return nozzle[player]
end

-- litres left in the pump's tank
function jetPumpStock(siteId)
    return stock[siteId] or 0
end

-- whether the pump's site is powered now
function jetPumpPowered(siteId)
    if not powerRunning() then
        return false
    end
    local ok, on = pcall(function()
        return exports.power:isPowered(siteId)
    end)
    return ok and on == true
end

-- takes up to `litres` out of the pump's tank; the litres taken
function jetPumpDraw(siteId, litres)
    local left = stock[siteId] or 0
    local taken = math.max(0, math.min(left, litres or 0))
    stock[siteId] = left - taken
    return taken
end

-- export (staff): every pump's { stock, holder name }
function getJetPumps()
    local out = {}
    for _, s in ipairs(loadPumps() or {}) do
        out[s.id] = {
            stock = stock[s.id] or 0,
            holder = isElement(holder[s.id]) and getPlayerName(holder[s.id]) or false,
        }
    end
    return out
end
