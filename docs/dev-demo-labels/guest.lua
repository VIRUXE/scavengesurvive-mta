-- Demo labels, a guest (docs/dev-demo-labels.md): run with `lua <this file>` after server.lua. Brings a player to the
-- demo and sends them home when they say "back", or when the host leaves or dev stops.
local GUEST, HOST, CHARACTER = "GuestName", "HostName", 0 -- CHARACTER: the guest's character id (`players` lists it)
local SPOT = { x = 0, y = 0, z = 0, r = 0 } -- where the guest stands and faces
if potGuest then return "guest already here" end
local g, host = getPlayerFromName(GUEST), getPlayerFromName(HOST)
if not g or not host or not potDemo then return "missing player or demo" end
if isPedDead(g) or getPedOccupiedVehicle(g) or not isPedOnGround(g) or getElementData(g, "character.knockedOut") or getElementData(g, "character.cuffed") or isElementFrozen(g) or getElementInterior(g) ~= 0 or getElementDimension(g) ~= 0 then return "not a safe moment" end
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local x, y, z = getElementPosition(g)
local _, _, r = getElementRotation(g)
local st = { x = x, y = y, z = z, r = r, mode = false }
potGuest = st
local function say(text) outputChatBox("[System] " .. text, g, 192, 128, 255) end
local function move(tx, ty, tz, tr, hold)
    setElementData(g, "staff.teleportGrace", getTickCount() + 10000, false)
    setElementVelocity(g, 0, 0, 0)
    setElementPosition(g, tx, ty, tz)
    setElementRotation(g, 0, 0, tr, "default", true)
    if hold then
        setElementFrozen(g, true)
        setCameraTarget(g, g)
        setTimer(function() if isElement(g) then setElementFrozen(g, false) end end, 2500, 1)
    end
end
local db = potDemo.db
local onChat, onQuit, onDead, onStop, onHostQuit
local function finish(why, back)
    if potGuest ~= st then return end
    potGuest = nil
    removeEventHandler("onPlayerChat", g, onChat)
    removeEventHandler("onPlayerQuit", g, onQuit)
    removeEventHandler("onPlayerWasted", g, onDead)
    removeEventHandler("onResourceStop", resourceRoot, onStop)
    if potDemoViewers then potDemoViewers[g] = nil end
    if back then move(st.x, st.y, st.z + 0.1, st.r, why == "chat" or why == "hostQuit") end
    if isElement(host) then removeEventHandler("onPlayerQuit", host, onHostQuit) end
    if why == "quit" then
        if st.mode then db.exec("UPDATE characters SET chat_mode = ? WHERE id = ?", { st.mode, CHARACTER }) end
    else
        if st.mode then exports.chat:setChatMode(g, st.mode) end
        triggerClientEvent(g, "devClientLuaRequested", g, "if potDemoStop then potDemoStop() end")
    end
    log.event("dev.demoGuestReturned", { player = g, why = why, returned = back, x = math.floor(st.x), y = math.floor(st.y), z = math.floor(st.z) })
end
function onChat(text, kind)
    -- the word anywhere in what they say: "May I get back please?" counts
    if kind ~= 0 or not tostring(text):lower():find("%f[%a]back%f[%A]") then return end
    setTimer(function()
        if potGuest == st and isElement(g) then
            finish("chat", true)
            say("Thanks for looking! You are back where you were.")
        end
    end, 500, 1)
end
function onQuit() finish("quit", true) end
function onDead() finish("died", false) end
function onHostQuit() finish("hostQuit", true) end
function onStop() finish("stop", true) end
addEventHandler("onPlayerChat", g, onChat)
addEventHandler("onPlayerQuit", g, onQuit, true, "high+10")
addEventHandler("onPlayerWasted", g, onDead)
addEventHandler("onPlayerQuit", host, onHostQuit)
addEventHandler("onResourceStop", resourceRoot, onStop)
log.event("dev.demoGuestBrought", { player = g, x = math.floor(x), y = math.floor(y), z = math.floor(z) })
local tx, ty = SPOT.x, SPOT.y
local hx, hy = getElementPosition(host)
if getDistanceBetweenPoints2D(tx, ty, hx, hy) < 1.5 then tx, ty = tx - 1.9, ty + 0.6 end
move(tx, ty, SPOT.z, SPOT.r, true)
potDemoViewers[g] = true
db.query("SELECT chat_mode FROM characters WHERE id = ?", { CHARACTER }, function(rows)
    if potGuest ~= st or not isElement(g) then return end
    st.mode = rows and rows[1] and tonumber(rows[1].chat_mode) or 1
    exports.chat:setChatMode(g, 0)
    say("Hi! We brought you here for a quick look at how plant pots work.")
    say("Each pot shows a different stage. Look at one to read about it; the card follows the live plant.")
    say("You can chat with the others in Local as you like. Say  back  when you want to go home to where you were.")
end)
return "guest brought from " .. x .. " " .. y .. " " .. z
