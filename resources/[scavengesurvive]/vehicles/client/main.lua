-- Client-side vehicles: hold-action progress bars, cancel checks, the trailer hitch, walk-in doors and the /lock
-- command.
-- luacheck: globals getVehicleFuelCapPosition nearbyFuelCap nearFuelCap tryRefuel
-- luacheck: globals hasJetNozzle jetNozzleCap tryJetRefuel
-- luacheck: read_globals getVehicleModelDummyPosition getVehicleEngineState
-- luacheck: read_globals engineCoverFixed engineReachable engineCoverKind
local vlogic
do
    local f = fileOpen("shared/logic/vehicle.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    vlogic = assert(loadstring(src, "=vehicles/vehicle.lua"))()
end
local bodyparts
do
    local f = fileOpen("shared/logic/bodyparts.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    bodyparts = assert(loadstring(src, "=vehicles/bodyparts.lua"))()
end
local bay
do
    local f = fileOpen("shared/logic/bay.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    bay = assert(loadstring(src, "=vehicles/bay.lua"))()
end
local activeAction = nil
local lastPos = nil
local releaseTimer = nil
local refuelVehicle = nil -- the vehicle being poured into from a Petrol Can, while that hold lasts
local refuelAsked = nil -- { vehicle, tick } of the last refuel request (tryRefuel), until its hold starts
local REFUEL_ASK_WINDOW_MS = 1500

-- A hold-action that one press of the interact key started goes on only while that key stays down: letting go cancels
-- it, so a long job (taking a defence down, pouring petrol) can be stopped half done. An action that did not come
-- from a fresh press (a menu pick, the body-part hold that waited out its own 500 ms) keeps its old rules. The key's
-- last press is noted from the key event. A start arriving after HOLD_PRESS_WINDOW_MS did not come from that press.
local HOLD_PRESS_WINDOW_MS = 450
local lastInteractPress = -math.huge

local function interactKey()
    return string.lower(getKeyBoundToCommand("interact") or "f")
end

local function isKeyHeld(key, cmd)
    if getKeyState(key) then
        return true
    end
    local dev = getResourceFromName("dev")
    return dev and getResourceState(dev) == "running" and exports.dev:isHeld(cmd or key) == true
end

addEventHandler("onClientKey", root, function(button, press)
    if press and button == interactKey() then
        lastInteractPress = getTickCount()
    end
end)

local function stopReleaseWatch()
    if isTimer(releaseTimer) then
        killTimer(releaseTimer)
    end
    releaseTimer = nil
end

local function cancelAction()
    stopReleaseWatch()
    if not activeAction then
        return
    end
    activeAction = nil
    lastPos = nil
    refuelVehicle = nil
    exports.ui:progressCancel()
    triggerServerEvent("holdActionCancelRequested", localPlayer)
end

addEventHandler("vehicleHoldStarted", root, function(actionType, durationMs)
    activeAction = actionType
    -- the hold a refuel request just started pours only while the player stays at the cap (onClientRender below)
    refuelVehicle = refuelAsked
            and getTickCount() - refuelAsked.tick <= REFUEL_ASK_WINDOW_MS
            and isElement(refuelAsked.vehicle)
            and refuelAsked.vehicle
        or nil
    refuelAsked = nil
    local x, y, z = getElementPosition(localPlayer)
    lastPos = { x = x, y = y, z = z }
    exports.ui:progressStart(actionType, durationMs)
    stopReleaseWatch()
    local key = interactKey()
    local held = isKeyHeld(key, "interact")
    if not held and getTickCount() - lastInteractPress > HOLD_PRESS_WINDOW_MS then
        return
    end
    if not held then
        return cancelAction()
    end
    releaseTimer = setTimer(function()
        if not isKeyHeld(key, "interact") then
            cancelAction()
        end
    end, 100, 0)
end)

addEventHandler("vehicleHoldStopped", root, function()
    stopReleaseWatch()
    activeAction = nil
    lastPos = nil
    refuelVehicle = nil
    exports.ui:progressCancel()
end)

-- MTA's wheel state RPC marks a repaired wheel intact, but SetWheelStatus preserves a wheel component's
-- explicit visibility flag. Re-enable the matching dummy after fitting so a previously hidden wheel renders.
local WHEEL_COMPONENTS = { "wheel_lf_dummy", "wheel_lb_dummy", "wheel_rf_dummy", "wheel_rb_dummy" }
addEventHandler("vehicleWheelInstalled", root, function(wheel)
    if not isElement(source) or getElementType(source) ~= "vehicle" then
        return
    end
    local component = WHEEL_COMPONENTS[tonumber(wheel)]
    if component then
        setVehicleComponentVisible(source, component, true)
    end
end)

-- The fuel cap: refuelling happens only standing at it, facing it and looking at it (vlogic.atFuelCap/lookingAt).
-- Use a fixed offset where configured, then the model's gas_cap dummy or a spot on the left flank.
local capOffsets = {} -- model -> { x, y, z } in the vehicle's frame

local function fuelCapOffset(vehicle)
    local model = getElementModel(vehicle)
    local off = capOffsets[model]
    if not off then
        local x, y, z = vlogic.fixedFuelCapOffset(baseModel(vehicle))
        if not x then
            x, y, z = getVehicleModelDummyPosition(model, "gas_cap")
        end
        if x and (x ~= 0 or y ~= 0 or z ~= 0) then
            off = { x, y, z }
        else
            local minX, minY = getElementBoundingBox(vehicle)
            off = { minX or -1.0, (minY or -2.0) * 0.5, 0.0 }
        end
        capOffsets[model] = off
    end
    return off
end

-- The cap of vehicle in world coordinates, and its offset in the vehicle's frame.
local function fuelCapWorld(vehicle)
    local off = fuelCapOffset(vehicle)
    local cx, cy, cz = vlogic.toWorld(getElementMatrix(vehicle), off[1], off[2], off[3])
    return cx, cy, cz, off
end

function getVehicleFuelCapPosition(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    local x, y, z = fuelCapWorld(vehicle)
    return x, y, z
end

-- The local player stands at vehicle's fuel cap, faces it and looks at it (hold: the looser limits while pouring).
local function aimsAtFuelCap(vehicle, hold)
    if not isElement(vehicle) or getPedOccupiedVehicle(localPlayer) or isPedDead(localPlayer) then
        return false
    end
    local cx, cy, cz, off = fuelCapWorld(vehicle)
    local px, py, pz = getElementPosition(localPlayer)
    local _, _, prz = getElementRotation(localPlayer)
    local reach = hold and vlogic.FUEL_CAP_HOLD_REACH or vlogic.FUEL_CAP_REACH
    local face = hold and vlogic.FUEL_CAP_HOLD_FACE_DEG or vlogic.FUEL_CAP_FACE_DEG
    if not vlogic.atFuelCap(px, py, pz, prz, cx, cy, cz, reach, face) then
        return false
    end
    local camX, camY, camZ, lookX, lookY, lookZ = getCameraMatrix()
    local look = hold and vlogic.FUEL_CAP_HOLD_LOOK_DEG or vlogic.FUEL_CAP_LOOK_DEG
    if not vlogic.lookingAt(camX, camY, camZ, lookX, lookY, lookZ, cx, cy, cz, look) then
        return false
    end
    return off
end

-- export: the vehicle whose fuel cap the local player stands at, faces and looks at, or false (the HUD's F line and
-- the interact key with a Petrol Can in hand); petrolOnly skips a turbine aircraft (jet fuel, vlogic.fuelKind): the
-- HUD does not offer its cap to a Petrol Can, while the interact key still asks so the server says why it refuses
function nearbyFuelCap(petrolOnly)
    if getPedOccupiedVehicle(localPlayer) then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        local vx, vy, vz = getElementPosition(v)
        if
            not isElementLocal(v)
            and getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) < 9
            and getElementDimension(v) == getElementDimension(localPlayer)
            and not (petrolOnly and vlogic.fuelKind(baseModel(v)) == "jet")
            and aimsAtFuelCap(v, false)
        then
            return v
        end
    end
    return false
end

-- export: true while the local player stands on foot within NEAR_CAP of a vehicle's fuel cap, facing it or not:
-- a press with a Petrol Can there is a pour that missed its aim, never a wish to get in (the HUD keeps GTA's
-- enter task from walking the player round the vehicle)
local NEAR_CAP = 2.5
function nearFuelCap()
    if getPedOccupiedVehicle(localPlayer) or isPedDead(localPlayer) then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        local vx, vy, vz = getElementPosition(v)
        if
            not isElementLocal(v)
            and getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) < 9
            and getElementDimension(v) == getElementDimension(localPlayer)
        then
            local cx, cy, cz = fuelCapWorld(v)
            if getDistanceBetweenPoints3D(px, py, pz, cx, cy, cz) <= NEAR_CAP then
                return true
            end
        end
    end
    return false
end

-- export: the interact key with a Petrol Can in hand: at a fuel cap it asks to pour; true when it asked
function tryRefuel()
    local v = nearbyFuelCap()
    if not v then
        return false
    end
    local off = fuelCapOffset(v)
    refuelAsked = { vehicle = v, tick = getTickCount() }
    triggerServerEvent("vehicleInteractRequested", localPlayer, v, off[1], off[2], off[3])
    return true
end

-- export: whether the local player holds an airfield pump's jet fuel nozzle (client/jetpumps.lua)
function hasJetNozzle()
    return getElementData(localPlayer, "vehicles.jetNozzle") and true or false
end

-- export: the vehicle whose fuel cap the local player stands at with the jet fuel nozzle in hand, or false (the HUD's
-- F line)
function jetNozzleCap()
    return hasJetNozzle() and nearbyFuelCap() or false
end

-- export: the interact key with the jet fuel nozzle in hand: at a fuel cap it asks to pump (server Case J); true when
-- it asked
function tryJetRefuel()
    if not hasJetNozzle() then
        return false
    end
    local v = nearbyFuelCap()
    if not v then
        return false
    end
    local off = fuelCapOffset(v)
    refuelAsked = { vehicle = v, tick = getTickCount() }
    triggerServerEvent("vehicleInteractRequested", localPlayer, v, off[1], off[2], off[3])
    return true
end

-- Cancel if the player moves or dies while performing a hold-action, or turns or looks away from the fuel cap
addEventHandler("onClientRender", root, function()
    if not activeAction or not lastPos then
        return
    end
    if isPedDead(localPlayer) then
        return cancelAction()
    end
    if refuelVehicle and not aimsAtFuelCap(refuelVehicle, true) then
        return cancelAction()
    end
    local x, y, z = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(x, y, z, lastPos.x, lastPos.y, lastPos.z)
    if dist > 0.8 then
        cancelAction()
    end
end)

-- The hitch key's outcome, carried out by the driver's own client (trailer false: drop the one towed), so the driver's
-- sync reports the change instead of overwriting one made on the server.
addEventHandler("trailerHitchOrdered", localPlayer, function(truck, trailer)
    if not isElement(truck) or getVehicleController(truck) ~= localPlayer then
        return
    end
    if trailer == false then
        detachTrailerFromVehicle(truck)
    elseif isElement(trailer) then
        attachTrailerToVehicle(truck, trailer)
    end
end)

-- Walk-in doors (vehicle types with door = true, vehicle.lua WALK_INS): the one within reach of its hinge, on foot.
local doorTypes = {} -- vehicle type uname -> its walk-in door, or false (the data resource, asked once)

-- the vehicle's walk-in door (WALK_INS), true for a cabin door (CABIN_DOOR_MODELS), else false
local function walkInDoor(vehicle)
    if vlogic.CABIN_DOOR_MODELS[baseModel(vehicle)] then
        return true
    end
    local uname = getElementData(vehicle, "vehicles.type")
    if not uname then
        return false
    end
    if doorTypes[uname] == nil then
        local vt = exports.data:vehicleType(uname)
        doorTypes[uname] = vt and vt.door == true and vlogic.walkIn(uname) or false
    end
    return doorTypes[uname]
end

-- export: whether a Crowbar has anything to do at this vehicle (server vehicleInteractRequested): an armour panel
-- within reach to pry off. It no longer forces a lock (a Screwdriver does), so the hud's F leaves any other vehicle
-- for a built defence in reach.
function crowbarWork(vehicle)
    if not isElement(vehicle) then
        return false
    end
    return carmourPanelInReach(vehicle) == true
end

-- export: the walk-in door in reach and whether it is open and locked, then its hinge (vehicle, open, locked, x, y, z),
-- or false. A world item lying nearer than the door wins unless anyItem (the engine-bay key, E, which only opens
-- doors): F picks that item up instead.
function nearbyTrailerDoor(anyItem)
    if getPedOccupiedVehicle(localPlayer) then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        local spec = not isElementLocal(v) and walkInDoor(v)
        if spec then
            local hx, hy, hz
            if spec ~= true and spec.reach then
                local m, r = getElementMatrix(v), spec.reach
                hx = r.x * m[1][1] + r.y * m[2][1] + r.z * m[3][1] + m[4][1]
                hy = r.x * m[1][2] + r.y * m[2][2] + r.z * m[3][2] + m[4][2]
                hz = r.x * m[1][3] + r.y * m[2][3] + r.z * m[3][3] + m[4][3]
            else
                local component = spec == true and vlogic.CABIN_DOOR_COMPONENT or spec.component
                hx, hy, hz = getVehicleComponentPosition(v, component, "world")
            end
            local d = hx and getDistanceBetweenPoints3D(px, py, pz, hx, hy, hz)
            if d and d < vlogic.DOOR_REACH then
                local itemD = not anyItem and exports.items:nearestItemDistance()
                if itemD and itemD < d then
                    return false
                end
                -- a cabin door has no lock (the server opens it whatever the boat's lock)
                local locked = spec ~= true and (tonumber(getElementData(v, "vehicles.locked")) or 0) > 0
                if locked then
                    local m = getElementMatrix(v)
                    local dx, dy, dz = px - m[4][1], py - m[4][2], pz - m[4][3]
                    local lx = dx * m[1][1] + dy * m[1][2] + dz * m[1][3]
                    local ly = dx * m[2][1] + dy * m[2][2] + dz * m[2][3]
                    local lz = dx * m[3][1] + dy * m[3][2] + dz * m[3][3]
                    locked = not vlogic.inCargoBox(spec, lx, ly, lz)
                end
                local open
                if spec == true then
                    open = getElementData(v, vlogic.CABIN_DOOR_DATA) == 1
                else
                    open = getVehicleDoorOpenRatio(v, spec.door) > 0.5
                end
                return v, open, locked, hx, hy, hz
            end
        end
    end
    return false
end

-- export: the interact key at a trailer's A-frame mounts (vehicles/server/gasbottles.lua): with a Gas Bottle in hand
-- (heldUname "GasBottle") it asks to mount it on a free mount, with empty hands (heldUname false) to take the bottle
-- off a filled one; true when it asked (hud keys.lua stops there). A world item lying nearer takes the key instead.
function tryGasMount(heldUname)
    if getPedOccupiedVehicle(localPlayer) or (heldUname and heldUname ~= "GasBottle") then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        local filled = getElementData(v, "vehicles.gasBottles")
        if type(filled) == "string" then
            local m = getElementMatrix(v)
            local dx, dy, dz = px - m[4][1], py - m[4][2], pz - m[4][3]
            local lx = dx * m[1][1] + dy * m[1][2] + dz * m[1][3]
            local ly = dx * m[2][1] + dy * m[2][2] + dz * m[2][3]
            local slot = vlogic.nearGasMount(lx, ly)
            local wanted = heldUname == false
            if slot and (filled:find(slot, 1, true) ~= nil) == wanted then
                local mount = vlogic.GAS_MOUNTS[slot]
                local d = math.sqrt((lx - mount.x) ^ 2 + (ly - mount.y) ^ 2)
                local itemD = exports.items:nearestItemDistance()
                if itemD == false or itemD >= d then
                    triggerServerEvent("vehicleInteractRequested", localPlayer, v)
                    return true
                end
            end
        end
    end
    return false
end

-- export: the vehicle has an engine under a bonnet (a battery to take or fit); the server publishes it
function hasBatteryBay(vehicle)
    return isElement(vehicle) and getElementData(vehicle, "vehicles.bay") == true
end

-- export: the engine bay's part states (0 missing, 1 loose, 2 tight) as battery, starter; nil without a bay.
-- The server publishes them as battery * 10 + starter (vehicles.bayState).
function bayStates(vehicle)
    if not hasBatteryBay(vehicle) then
        return nil
    end
    local packed = getElementData(vehicle, "vehicles.bayState")
    if type(packed) ~= "number" then
        return nil
    end
    return math.floor(packed / 10), packed % 10
end

-- export: the label keys (lang) of what the Ratchet menu at this vehicle's open bonnet would list right now (the same
-- entries the server builds: bay.menuEntries), in menu order; nil without a bay.
function bayMenuLabels(vehicle, emptyHands)
    local battery, starter = bayStates(vehicle)
    if not battery then
        return nil
    end
    local labels = {}
    local entries = bay.menuEntries(vlogic.repairToolForHealth(getElementHealth(vehicle)), battery, starter, emptyHands)
    for i, entry in ipairs(entries) do
        labels[i] = entry.label
    end
    return labels
end

-- export: the vehicle has a glovebox in its dash (the interact key opens it from a front seat); the server publishes it
function hasGlovebox(vehicle)
    return isElement(vehicle) and getElementData(vehicle, "vehicles.glovebox") == true
end

-- export: the part item `uname` is a removable vehicle body part (fits a slot of some model)
function isBodyPart(uname)
    return bodyparts.isPart(uname)
end

-- the body-part slots table of a vehicle: its type's when that has its own (bodyparts.key), else its model's
local function partsKey(vehicle)
    return bodyparts.key(baseModel(vehicle), getElementData(vehicle, "vehicles.type"))
end

-- A held part can be fitted only at its own empty slot, within the same reach as the server action.
function canInstallBodyPart(vehicle, uname)
    if not isElement(vehicle) then
        return false
    end
    local slot = bodyparts.slotFor(uname, partsKey(vehicle))
    if not slot then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    local m = getElementMatrix(vehicle)
    local dx, dy, dz = px - m[4][1], py - m[4][2], pz - m[4][3]
    local lx = dx * m[1][1] + dy * m[1][2] + dz * m[1][3]
    local ly = dx * m[2][1] + dy * m[2][2] + dz * m[2][3]
    local lz = dx * m[3][1] + dy * m[3][2] + dz * m[3][3]
    if math.abs(lz) >= 2 or (lx - slot.x) ^ 2 + (ly - slot.y) ^ 2 > bodyparts.REACH ^ 2 then
        return false
    end
    local value = slot.door and getVehicleDoorState(vehicle, slot.door) or getVehiclePanelState(vehicle, slot.panel)
    return bodyparts.condition(slot, value) == "missing"
end

-- export: the body-part slot of `vehicle` nearest the local player within reach, its condition
-- ("good" | "bad" | "missing") and whether it is only fitted loose; nil when the model has no slots or none is in reach
function bodyPartSlot(vehicle)
    if not isElement(vehicle) or not bodyparts.MODELS[partsKey(vehicle)] then
        return nil
    end
    local px, py, pz = getElementPosition(localPlayer)
    local m = getElementMatrix(vehicle)
    local dx, dy, dz = px - m[4][1], py - m[4][2], pz - m[4][3]
    local lx = dx * m[1][1] + dy * m[1][2] + dz * m[1][3]
    local ly = dx * m[2][1] + dy * m[2][2] + dz * m[2][3]
    local slot = bodyparts.nearestSlot(partsKey(vehicle), lx, ly)
    if not slot then
        return nil
    end
    local value = slot.door and getVehicleDoorState(vehicle, slot.door) or getVehiclePanelState(vehicle, slot.panel)
    local loose = getElementData(vehicle, "vehicles.loose")
    local isLoose = type(loose) == "string" and ("," .. loose .. ","):find("," .. slot.name .. ",", 1, true) ~= nil
    return slot.name, bodyparts.condition(slot, value), isLoose
end

-- upstream's KEY_SUBMISSION ("2" / Num+) toggles the lock from inside a vehicle; /lock does the same
local function requestLockToggle()
    if getPedOccupiedVehicle(localPlayer) then
        triggerServerEvent("lockToggleRequested", localPlayer)
    end
end

addCommandHandler("lock", requestLockToggle)
bindKey("sub_mission", "down", requestLockToggle)

-- The driver's handbrake: a tap of the handbrake key (Space) at a standstill sets or releases it for good (the state
-- is the vehicle's, server/main.lua); held, or at speed, it is GTA's own handbrake as ever. While one is set the
-- driver's wheels stay locked, so driving off with it on drags.
local HANDBRAKE_TAP_MS = 300
local HANDBRAKE_STILL = 2.5 / 50
local handbrakeDownAt = nil
local function drivenVehicle()
    local v = getPedOccupiedVehicle(localPlayer)
    return v and getVehicleController(v) == localPlayer and v or nil
end
bindKey("handbrake", "down", function()
    handbrakeDownAt = getTickCount()
end)
bindKey("handbrake", "up", function()
    local at = handbrakeDownAt
    handbrakeDownAt = nil
    local v = drivenVehicle()
    if not v or not at or getTickCount() - at > HANDBRAKE_TAP_MS or not getElementData(v, "vehicles.id") then
        return
    end
    local vx, vy = getElementVelocity(v)
    if vx * vx + vy * vy <= HANDBRAKE_STILL * HANDBRAKE_STILL then
        triggerServerEvent("handbrakeToggleRequested", localPlayer)
    end
end)
local brakeForced = false
addEventHandler("onClientPreRender", root, function()
    local v = drivenVehicle()
    local want = v ~= nil and getElementData(v, "vehicles.handbrake") == 1
    if want then
        setPedControlState(localPlayer, "handbrake", true) -- every frame: a release of the key would clear it
    elseif brakeForced then
        setPedControlState(localPlayer, "handbrake", false)
    end
    brakeForced = want
end)

-- GTA's boat handling applies reverse thrust from brake_reverse whatever the engine state, so a boat switched off
-- could still be driven backwards. The driver's reverse control is disabled while their boat's engine is off, and
-- only that disable is undone afterwards (other resources toggle controls too).
local reverseBlocked = false
local function releaseReverse()
    if reverseBlocked then
        reverseBlocked = false
        toggleControl("brake_reverse", true)
    end
end
addEventHandler("onClientPreRender", root, function()
    local v = drivenVehicle()
    local want = v ~= nil and getVehicleType(v) == "Boat" and not getVehicleEngineState(v)
    if want then
        if not reverseBlocked and isControlEnabled("brake_reverse") then
            reverseBlocked = true
            toggleControl("brake_reverse", false)
        end
    else
        releaseReverse()
    end
end)
addEventHandler("onClientResourceStop", resourceRoot, releaseReverse)

-- Duty vehicle-spawn overlay: the spawn points the server pushes to developer-level staff on duty
-- (server/overlay.lua). A beam per point in 250 m coloured by state, a label within 60 m. /vehiclespots toggles it.
local vSpots, vShown, vHinted = {}, true, false
local vAlive, vCap = nil, nil
local V_COLOURS = {
    ready = { 80, 255, 80 },
    cooldown = { 255, 170, 40 },
    occupied = { 80, 220, 255 },
    disabled = { 255, 70, 70 },
}

addEventHandler("vehicleSpotsChanged", root, function(list, alive, cap)
    vSpots = type(list) == "table" and list or {}
    vAlive, vCap = alive, cap
    if #vSpots > 0 and not vHinted then
        vHinted = true
        outputChatBox(" >  Vehicle spawn points shown while on duty. /vehiclespots hides them.", 255, 255, 0)
    end
end)

addCommandHandler("vehiclespots", function()
    vShown = not vShown
    outputChatBox(" >  Vehicle spawn points " .. (vShown and "shown" or "hidden"), 255, 255, 0)
end)

local function vStateText(s)
    if s.state == "ready" then
        return "Free: next refill may use it"
    elseif s.state == "cooldown" then
        local m = math.ceil(s.dueIn / 60)
        return string.format("Cooldown %dh%02dm", math.floor(m / 60), m % 60)
    elseif s.state == "occupied" then
        return string.format("Occupied: %s (vehicle #%d)", s.occType or "?", s.occId)
    end
    return "Disabled"
end

local function vOutlined(text, x, y, c, scale)
    dxDrawText(text, x + 1, y + 1, x + 1, y + 1, tocolor(0, 0, 0, 210), scale, "default-bold", "center", "center")
    dxDrawText(text, x, y, x, y, tocolor(c[1], c[2], c[3], 255), scale, "default-bold", "center", "center")
end

addEventHandler("onClientRender", root, function()
    if #vSpots == 0 or not vShown then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    for _, s in ipairs(vSpots) do
        local dx, dy, dz = s.x - px, s.y - py, s.z - pz
        local d2 = dx * dx + dy * dy + dz * dz
        if d2 < 250 * 250 then
            local c = V_COLOURS[s.state] or V_COLOURS.ready
            dxDrawLine3D(s.x, s.y, s.z, s.x, s.y, s.z + 3, tocolor(c[1], c[2], c[3], 220), 4)
            if d2 < 60 * 60 then
                local sx, sy = getScreenFromWorldPosition(s.x, s.y, s.z + 3.3, 0.06)
                if sx then
                    local head = string.format(
                        "#%d  %s  [%s%s]  fleet %s/%s",
                        s.id,
                        s.what,
                        s.cats or "",
                        (s.sizes or "") ~= "" and (" " .. s.sizes) or "",
                        tostring(vAlive or "?"),
                        tostring(vCap or "?")
                    )
                    vOutlined(head, sx, sy, { 255, 255, 255 }, 0.9)
                    local line = vStateText(s)
                    if (s.driven or 0) > 0 then
                        line = line .. string.format("  (%d driven off)", s.driven)
                    end
                    vOutlined(line, sx, sy + 14, c, 0.9)
                end
            end
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    vSpots = {}
end)

local interactionLang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()

-- The shared chooser combines these target-specific actions with nearby world items.
function interactionActions(heldUname)
    local actions = towingActions(heldUname) -- client/towing.lua: tow bar and rope entries
    local seen = {}
    for _, entry in ipairs(actions) do
        seen[entry.id] = true
    end
    for _, entry in ipairs(pushActions(heldUname)) do -- client/push.lua: "Push" / "Stop pushing"
        if not seen[entry.id] then -- both add the trunk at a rear
            actions[#actions + 1] = entry
        end
    end
    for _, entry in ipairs(jetPumpActions(heldUname)) do -- client/jetpumps.lua: take or hang up a jet fuel nozzle
        actions[#actions + 1] = entry
    end
    -- a walk-in door (a trailer's, the Marquis's cabin): the engine-bay key's (E), as every door is, whatever is in
    -- hand (a lock tool at a locked one is the interact key's lock work)
    local doorVeh, doorOpen, doorLocked, hx, hy, hz = nearbyTrailerDoor(true)
    if doorVeh then
        local vt = exports.data:vehicleType(getElementData(doorVeh, "vehicles.type"))
        local name = vt and vt.name or getVehicleName(doorVeh)
        local verb = doorOpen and "hud.action.closeDoor"
            or (doorLocked and "hud.action.doorLocked" or "hud.action.openDoor")
        actions[#actions + 1] = {
            id = "vdoor:" .. tostring(getElementData(doorVeh, "vehicles.id")),
            label = interactionLang.text(verb) .. " · " .. name,
            event = "trailerDoorToggleRequested",
            target = doorVeh,
            pos = { hx, hy, hz }, -- hud aims the engine-bay key at the hinge
            door = true,
        }
    end
    if
        getPedOccupiedVehicle(localPlayer)
        or (heldUname and heldUname ~= "Ratchet" and heldUname ~= "Battery" and heldUname ~= "StarterMotor")
    then
        return actions
    end
    local lang = interactionLang
    local px, py, pz = getElementPosition(localPlayer)
    for _, vehicle in ipairs(getElementsByType("vehicle", root, true)) do
        local vx, vy, vz = getElementPosition(vehicle)
        local _, _, rz = getElementRotation(vehicle)
        if
            hasBatteryBay(vehicle)
            and getElementDimension(vehicle) == getElementDimension(localPlayer)
            and getElementInterior(vehicle) == getElementInterior(localPlayer)
            and getPedContactElement(localPlayer) ~= vehicle
            and getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= 5.5
            and vlogic.atEngine(baseModel(vehicle), px, py, vx, vy, rz)
            and (tonumber(getElementData(vehicle, "vehicles.locked")) or 0) == 0
        then
            local gone = engineCoverFixed(vehicle) -- no cover, or the bonnet taken off
            local open = engineReachable(vehicle)
            local cowl = engineCoverKind(vehicle) == "cowl"
            local battery, starter = bayStates(vehicle)
            local vehicleType = exports.data:vehicleType(getElementData(vehicle, "vehicles.type"))
            local name = vehicleType and vehicleType.name or getVehicleName(vehicle)
            local function add(id, label)
                actions[#actions + 1] = {
                    id = "vehicle:" .. tostring(getElementData(vehicle, "vehicles.id")) .. ":" .. id,
                    label = lang.text(label) .. " · " .. name,
                    event = "vehicleBayActionRequested",
                    target = vehicle,
                    action = id,
                    engine = true, -- the engine key's list (hud: enginebay, E), not the interact key's
                }
            end
            if not gone then
                if cowl then
                    add(
                        open and "close_bonnet" or "open_bonnet",
                        open and "hud.bay.closeEngineCover" or "hud.bay.openEngineCover"
                    )
                else
                    add(
                        open and "close_bonnet" or "open_bonnet",
                        open and "hud.bay.closeBonnet" or "hud.bay.openBonnet"
                    )
                end
            end
            if open and battery and heldUname == "Battery" and battery == bay.MISSING then
                add("fit_battery", "hud.bay.fitBattery")
            elseif open and starter and heldUname == "StarterMotor" and starter == bay.MISSING then
                add("fit_starter", "hud.bay.fitStarter")
            end
            if open and battery and (not heldUname or heldUname == "Ratchet") then
                for _, entry in
                    ipairs(
                        bay.menuEntries(
                            vlogic.repairToolForHealth(getElementHealth(vehicle)),
                            battery,
                            starter,
                            not heldUname
                        )
                    )
                do
                    -- Advertise the full set of applicable jobs, including the tool needed to perform them.
                    local label = entry.label
                    if not heldUname and entry.id ~= "pickup_battery" and entry.id ~= "pickup_starter" then
                        label = lang.text(label) .. " (" .. lang.text("vehicles.wheel.ratchet") .. ")"
                    end
                    add(entry.id, label)
                end
            end
        end
    end
    table.sort(actions, function(a, b)
        return a.id < b.id
    end)
    return actions
end

-- The restart handoff puts a helicopter back in the air: its rebuilt rotor stands still until this.
addEventHandler("rotorSpeedRestored", root, function(speed)
    if isElement(source) and getVehicleType(source) == "Helicopter" then
        setVehicleRotorSpeed(source, tonumber(speed) or 0)
    end
end)

-- A helicopter left with its engine off kept its rotor turning over, and with it the engine's noise, heard by
-- everyone near it however long it had stood locked. GTA only winds a rotor down while someone sits in the
-- helicopter, so an empty one that is switched off is wound down here, a step every quarter second. The engine
-- noise outlasts even a stopped rotor: once it has stopped, the helicopter is streamed out and back in (a
-- moment in another dimension, on this client only), which starts its sound over, silent.
local ROTOR_STEP = 0.02
local RESTREAM_MS = 300
local noisy = {} -- helicopter -> true once it was seen running here, until it has been silenced
setTimer(function()
    for _, v in ipairs(getElementsByType("vehicle", root, true)) do
        if getVehicleType(v) == "Helicopter" then
            local speed = getVehicleRotorSpeed(v) or 0
            if getVehicleEngineState(v) or getVehicleController(v) then
                noisy[v] = true
            elseif speed > 0 then
                noisy[v] = true
                setVehicleRotorSpeed(v, math.max(0, speed - ROTOR_STEP))
            elseif noisy[v] and not next(getVehicleOccupants(v)) then
                noisy[v] = nil
                local dim = getElementDimension(v)
                setElementDimension(v, dim + 1)
                setTimer(function()
                    if isElement(v) then
                        setElementDimension(v, dim)
                    end
                end, RESTREAM_MS, 1)
            end
        end
    end
end, 250, 0)
addEventHandler("onClientElementDestroy", root, function()
    noisy[source] = nil
end)
