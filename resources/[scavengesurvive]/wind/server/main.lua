-- The wind (server half): a heading that veers slowly and a strength that follows the weather, stepped every 10 s
-- and sent to every client, which turns it into GTA's wind vector (client/main.lua). Staff can pin it for a while.
-- The state lives in unsynced root element data, so a restart of this resource carries on from where it was.
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local function loadFile(path)
    local f = assert(fileOpen(path, true), "wind: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=wind/" .. path))()
end
local logic = loadFile("shared/logic/wind.lua")

local STEP_S = 10
local DEFAULT_PIN_MIN = 30
local settings = {}
local state = nil -- { heading, rate, strength }
local pinnedUntil = nil -- tick the staff override ends at
local lastTarget = 0

local function setting(key, default)
    return tonumber(settings[key]) or default
end

local function pinned()
    return pinnedUntil ~= nil
end

local function save()
    setElementData(root, "wind.state", state, false)
end

-- player -> true once client/main.lua has asked: a client still downloading has no handler for the event yet
local ready = {}

local function broadcast(player)
    local to = player
    if not to then
        to = {}
        for p in pairs(ready) do
            to[#to + 1] = p
        end
        if #to == 0 then
            return
        end
    end
    triggerClientEvent(to, "windChanged", resourceRoot, state.heading, state.strength, state.rate)
end

-- the target strength of the weather now; world may be down, then the last one holds
local function currentTarget()
    local world = getResourceFromName("world")
    if world and getResourceState(world) == "running" then
        local id = exports.world:getWeather()
        if id then
            lastTarget = logic.target(id, setting("wind.floor", 0.15))
        end
    end
    return lastTarget
end

local function tick()
    if pinned() then
        if getTickCount() < pinnedUntil then
            return
        end
        pinnedUntil = nil
        log.event("wind.cleared", { why = "expired" })
    end
    state = logic.step(state, STEP_S, currentTarget(), math.random, setting("wind.veer", 1))
    save()
    broadcast()
end

-- export: heading (degrees it blows towards), strength, whether staff pinned it
function getWind()
    if not state then
        return false
    end
    return state.heading, state.strength, pinned()
end

-- export: pin the wind (rate 0) for minutes (default 30) or until clearWind
function setWind(heading, strength, minutes)
    heading, strength = tonumber(heading), tonumber(strength)
    if not state or not heading or not strength then
        return false, "bad arguments"
    end
    -- tonumber("nan") is a number: one would stay in the heading for good
    if heading ~= heading or strength ~= strength or math.abs(heading) == math.huge then
        return false, "bad arguments"
    end
    local mins = math.max(1, math.min(1440, tonumber(minutes) or DEFAULT_PIN_MIN))
    state = { heading = heading % 360, rate = 0, strength = math.max(0, math.min(1.5, strength)) }
    pinnedUntil = getTickCount() + mins * 60 * 1000
    save()
    broadcast()
    log.event("wind.overridden", { heading = math.floor(state.heading), strength = state.strength, minutes = mins })
    return true
end

-- export: let the wind drift again from where it is
function clearWind()
    if not pinned() then
        return false
    end
    pinnedUntil = nil
    log.event("wind.cleared", { why = "staff" })
    return true
end

net.handler("windRequested", function(player)
    ready[player] = true
    if state then
        broadcast(player)
    end
end, { rate = 2 })

addEventHandler("onPlayerQuit", root, function()
    ready[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
    if not db.connect("wind") then
        return
    end
    db.settings(function(map)
        settings = map or {}
        local saved = getElementData(root, "wind.state")
        local sound = type(saved) == "table"
            and tonumber(saved.heading)
            and tonumber(saved.rate)
            and tonumber(saved.strength)
            and saved.heading == saved.heading
            and saved.rate == saved.rate
            and saved.strength == saved.strength
        if sound then
            state = saved
        else
            local target = currentTarget()
            state = { heading = math.random() * 360, rate = 0, strength = target }
            save()
        end
        broadcast()
        setTimer(tick, STEP_S * 1000, 0)
    end)
end)
