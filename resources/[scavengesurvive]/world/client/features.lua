-- Ladders and ziplines on the client (upstream samp-ladders / samp-zipline, see shared/logic/features.lua).
-- The local player's movement is client-owned in MTA, so the climb and the ride run here: hud's interact key
-- calls tryInteract() first, and nearbyFeature() feeds the "F Climb ladder" / "F Grab zipline" lines; a button in
-- reach (client/buttons.lua) comes after them.
local function loadFile(path, chunkName)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, chunkName))()
end
local F = loadFile("shared/logic/features.lua", "=world/features.lua")
local data = loadFile("data/features.lua", "=world/features_data.lua")
local ladders, ziplines = data.ladders, data.ziplines
local fixtureLogic = loadFile("shared/logic/fixtures.lua", "=world/fixtures.lua")

-- export: an item of this type at x, y stands on a static spawn; items offers no pick-up for those
function isFixtureSpot(uname, x, y)
    return fixtureLogic.isSpot(data.fixtures, uname, x, y)
end

local onLadder = nil -- { idx, since, animUp }
local onZip = nil -- { idx, t, mult, since }
local CLIMB_CONTROLS =
    { "forwards", "backwards", "left", "right", "sprint", "jump", "fire", "aim_weapon", "enter_exit" }

local function setClimbControls(enabled)
    for _, ctrl in ipairs(CLIMB_CONTROLS) do
        toggleControl(ctrl, enabled)
    end
end

local exitZipline -- defined with the zipline code below; a ladder grab while riding lets go first

local function keyHeld(control)
    local keys = getBoundKeys(control)
    if keys then
        for key in pairs(keys) do
            if getKeyState(key) then
                return true
            end
        end
    end
    local dev = getResourceFromName("dev")
    return dev and getResourceState(dev) == "running" and exports.dev:isHeld(control) == true
end

local function busy()
    return isPedDead(localPlayer)
        or getPedOccupiedVehicle(localPlayer) ~= false
        or getElementData(localPlayer, "character.knockedOut") == true
        or getElementData(localPlayer, "character.cuffed") == true
end

-- Ladders -----------------------------------------------------------------------------------------------------

local function climbAnim(hang)
    if hang then
        setPedAnimation(localPlayer, "FINALE", "FIN_HANG_LOOP", -1, true, false, false, false)
    else
        setPedAnimation(localPlayer, "PED", "CLIMB_IDLE", -1, false, false, false, true)
    end
end

-- the metres climbed up this ladder go to the server (character's travel stats train Strength with them)
local function reportClimb(ladder)
    if ladder.climbed >= 2 then
        triggerServerEvent("playerClimbed", localPlayer, "ladder", ladder.climbed)
    end
end

-- The climb key is usually still held at the top of a ladder, and it walks where the camera points: in a lift
-- shaft that is back into the drop. The controls come back once both climb keys are let go.
local controlsTimer

local function returnClimbControls(now)
    if isTimer(controlsTimer) then
        killTimer(controlsTimer)
    end
    if now or not (keyHeld("forwards") or keyHeld("backwards")) then
        return setClimbControls(true)
    end
    controlsTimer = setTimer(function()
        if onLadder or onZip then
            killTimer(controlsTimer)
        elseif not (keyHeld("forwards") or keyHeld("backwards")) then
            killTimer(controlsTimer)
            setClimbControls(true)
        end
    end, 50, 0)
end

local function exitLadder(now)
    if not onLadder then
        return
    end
    local l = ladders[onLadder.idx]
    reportClimb(onLadder)
    onLadder = nil
    setPedAnimation(localPlayer)
    returnClimbControls(now)
    setElementRotation(localPlayer, 0, 0, l[5], "default", true)
    local _, _, z = getElementPosition(localPlayer)
    -- a landing the hop cannot reach (a gap to cross, or no headroom to jump): stand the climber on it
    local spot = l.topExit and z >= l[4] - 0.6 and l.topExit
    for _, landing in ipairs(l.landings or {}) do
        -- a floor the ladder passes: letting go beside it steps onto it
        spot = spot or (math.abs(z - landing[3]) <= 1.0 and landing)
    end
    if spot then
        setElementVelocity(localPlayer, 0, 0, 0)
        setElementPosition(localPlayer, spot[1], spot[2], spot[3], false)
        return
    end
    setElementVelocity(localPlayer, F.ladderExitVelocity(l[5]))
end

local function enterLadder(idx)
    local l = ladders[idx]
    local _, _, z = getElementPosition(localPlayer)
    if onZip then
        exitZipline(false)
    end
    setPedAnimation(localPlayer)
    setElementRotation(localPlayer, 0, 0, l[5], "default", true)
    setElementPosition(localPlayer, l[1], l[2], F.ladderEnterZ(l, z))
    setClimbControls(false)
    onLadder = { idx = idx, since = getTickCount(), animUp = false, climbed = 0, lastZ = F.ladderEnterZ(l, z) }
    climbAnim(false)
end

local function ladderFrame()
    local l = ladders[onLadder.idx]
    local _, _, z = getElementPosition(localPlayer)
    if z > onLadder.lastZ then
        onLadder.climbed = onLadder.climbed + (z - onLadder.lastZ)
    end
    onLadder.lastZ = z
    if F.ladderShouldExit(l, z, getTickCount() - onLadder.since) then
        return exitLadder()
    end
    local direction = keyHeld("forwards") and "up" or (keyHeld("backwards") and "down" or nil)
    if direction then
        -- upstream alternates the two climbing animations while a key is held
        if getTickCount() % 600 < 300 ~= onLadder.animUp then
            onLadder.animUp = not onLadder.animUp
            climbAnim(onLadder.animUp)
        end
    elseif onLadder.animUp then
        onLadder.animUp = false
        climbAnim(false)
    end
    setElementVelocity(localPlayer, 0, 0, F.ladderVelocity(direction))
end

-- Ziplines ----------------------------------------------------------------------------------------------------

exitZipline = function(boost)
    if not onZip then
        return
    end
    local zl = ziplines[onZip.idx]
    local mult = onZip.mult
    onZip = nil
    setPedAnimation(localPlayer)
    setClimbControls(true)
    if boost then
        local ux, uy, uz = F.ziplineVector(zl)
        local m = mult + F.ZIP_EXIT_BOOST
        setElementVelocity(localPlayer, ux * m, uy * m, uz * m)
    else
        setElementVelocity(localPlayer, 0, 0, 0)
    end
end

-- carried along the rope every frame: a velocity push leaves a ped standing on the roof
local function zipFrame(dt)
    local zl = ziplines[onZip.idx]
    onZip.mult = F.ziplineMult(getTickCount() - onZip.since)
    local t, atEnd = F.ziplineAdvance(zl, onZip.t, onZip.mult, math.min(dt, 100))
    onZip.t = t
    local px, py, pz = F.ziplineRiderPos(zl, t)
    setElementPosition(localPlayer, px, py, pz, false)
    setElementVelocity(localPlayer, 0, 0, 0)
    if atEnd then
        exitZipline(true)
    end
end

local function enterZipline(idx)
    local zl = ziplines[idx]
    local x, y, z = getElementPosition(localPlayer)
    local t = F.ziplineProject(zl, x, y, z + F.ZIP_HANG_BELOW)
    local px, py, pz, angle = F.ziplineRiderPos(zl, t)
    setPedAnimation(localPlayer)
    setElementPosition(localPlayer, px, py, pz)
    setElementRotation(localPlayer, 0, 0, angle, "default", true)
    setPedAnimation(localPlayer, "PED", "CLIMB_IDLE", -1, true, false, false, true)
    setClimbControls(false)
    onZip = { idx = idx, t = t, mult = F.ZIP_SPEED_START, since = getTickCount() }
end

-- Shared ------------------------------------------------------------------------------------------------------

addEventHandler("onClientRender", root, function()
    if onLadder then
        ladderFrame()
    end
end)

addEventHandler("onClientPreRender", root, function(dt)
    if onZip then
        zipFrame(dt)
    end
end)

-- hud shows this next to F; "ladder" / "zipline" to grab, "ladder_on" / "zipline_on" to let go, or nil
function nearbyFeature()
    if onLadder then
        return "ladder_on"
    end
    if onZip then
        return "zipline_on"
    end
    if busy() then
        return nil
    end
    local x, y, z = getElementPosition(localPlayer)
    if F.ladderAt(ladders, x, y, z) then
        return "ladder"
    end
    if F.ziplineAt(ziplines, x, y, z) then
        return "zipline"
    end
    return buttonNear() -- client/buttons.lua
end

-- hud's interact key: true when the press was used by a ladder or a zipline
function tryInteract()
    if onLadder then
        exitLadder()
        return true
    end
    if onZip then
        exitZipline(true)
        return true
    end
    if busy() then
        return false
    end
    local x, y, z = getElementPosition(localPlayer)
    local li = F.ladderAt(ladders, x, y, z)
    if li then
        enterLadder(li)
        return true
    end
    local zi = F.ziplineAt(ziplines, x, y, z)
    if zi then
        enterZipline(zi)
        return true
    end
    return buttonInteract() -- client/buttons.lua
end

-- The rope: a line between the anchors, drawn when either end is within 300 m (upstream used 2.46 m objects of
-- model 19087, which is SA-MP-only and not in the model pack).
local ROPE = tocolor(40, 40, 40, 255)
addEventHandler("onClientRender", root, function()
    local cx, cy, cz = getCameraMatrix()
    for _, zl in ipairs(ziplines) do
        if
            getDistanceBetweenPoints3D(cx, cy, cz, zl[1], zl[2], zl[3]) < 300
            or getDistanceBetweenPoints3D(cx, cy, cz, zl[4], zl[5], zl[6]) < 300
        then
            dxDrawLine3D(zl[1], zl[2], zl[3], zl[4], zl[5], zl[6], ROPE, 3)
        end
    end
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    if onLadder then
        reportClimb(onLadder)
        onLadder = nil
        setClimbControls(true)
    end
    if onZip then
        exitZipline(false)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if onLadder then
        exitLadder(true) -- the timer dies with the resource
    end
    if onZip then
        exitZipline(false)
    end
end)

local interactionLang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
function interactionActions()
    if busy() or onLadder or onZip then
        return {}
    end
    local actions = buttonInteractionActions()
    local x, y, z = getElementPosition(localPlayer)
    local li, zi = F.ladderAt(ladders, x, y, z), F.ziplineAt(ziplines, x, y, z)
    local function add(kind, index, label)
        actions[#actions + 1] = {
            id = kind .. ":" .. index,
            label = interactionLang.text(label),
            clientResource = "world",
            clientFunction = "chooseInteraction",
            target = kind .. ":" .. index,
        }
    end
    if li then
        add("ladder", li, "hud.action.climbLadder")
    end
    if zi then
        add("zipline", zi, "hud.action.grabZipline")
    end
    return actions
end
function chooseInteraction(id)
    if busy() or onLadder or onZip then
        return
    end
    local x, y, z = getElementPosition(localPlayer)
    local li, zi = F.ladderAt(ladders, x, y, z), F.ziplineAt(ziplines, x, y, z)
    if li and id == "ladder:" .. li then
        enterLadder(li)
    elseif zi and id == "zipline:" .. zi then
        enterZipline(zi)
    end
end
