-- Command binds for the HUD keys (players rebind them in MTA's settings). ctx.getHeld() is the held item
-- summary from client/main.lua; the interact key eats held food or starts a held treatment, R reloads, and holding
-- N for 300 ms on a calibre weapon unloads it (tapping N drops the item).
return function(ctx)
    local typing = loadstring(exports.lib:getModule("typing"), "=lib/typing.lua")()
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local outline = loadstring(exports.lib:getModule("outline"), "=lib/outline.lua")()
    local holdTimer = nil
    local interactHoldTimer = nil
    local bayMenu = nil -- { vehicle, entries = { { id, label } }, index }
    local bayKey = nil
    -- lang:begin
    local BAY_FOOTER = "hud.bay.footerHelp"
    -- lang:end

    local function closeBayMenu()
        bayMenu = nil
    end

    local function guard()
        return not (
            typing.active()
            or isConsoleActive()
            or isMainMenuActive()
            or isMTAWindowActive()
            or isPedDead(localPlayer)
        )
    end
    -- a ui list, or the web inventory (ui's listIsOpen answers for it)
    local function listIsOpen()
        local ui = getResourceFromName("ui")
        if not ui or getResourceState(ui) ~= "running" then
            return false
        end
        return exports.ui:listIsOpen() == true
    end
    local function request(eventName)
        return function()
            if not guard() or listIsOpen() then
                return
            end
            triggerServerEvent(eventName, localPlayer)
        end
    end
    local VEHICLE_TOOLS = {
        Welder = true,
        Wrench = true,
        Spanner = true,
        Ratchet = true,
        Screwdriver = true,
        Hammer = true,
        Key = true,
        LocksmithKit = true,
        WheelLock = true,
        ComboLockChain = true,
        Crowbar = true,
        LockBreaker = true,
        LockpickKit = true,
        Headlight = true,
        Battery = true,
        StarterMotor = true,
        Wheel = true,
        TowBar = true,
        Rope = true,
    }

    local LOCK_TOOLS = { Key = true, LocksmithKit = true, WheelLock = true, LockBreaker = true, LockpickKit = true }
    LOCK_TOOLS.Screwdriver = true
    local PICK_KITS = { LockpickKit = true, LockBreaker = true }
    LOCK_TOOLS.ComboLockChain = true
    LOCK_TOOLS.Keypad, LOCK_TOOLS.AdvancedKeypad = true, true

    local TREATMENTS = { Bandage = true, AntiSepBandage = true, Medkit = true, DoctorBag = true, Pills = true }
    TREATMENTS.AutoInjec = true
    local isKeyHeld
    -- fishing (items, #141): the server says when the line is out; F then cancels instead of casting again
    local fishing = false
    local MAX_CAST_MS = 10000
    addEventHandler("fishingStarted", localPlayer, function()
        fishing = true
    end)
    addEventHandler("fishingStopped", localPlayer, function()
        fishing = false
    end)

    local function getNearbyVehicle()
        local px, py, pz = getElementPosition(localPlayer)
        local nearVeh, nearDist = nil, 6.0
        for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if dist < nearDist and not isElementLocal(veh) then
                nearVeh, nearDist = veh, dist
            end
        end
        return nearVeh, nearDist
    end

    ctx.getNearbyVehicle = getNearbyVehicle

    -- where the player stands around a vehicle: the angle from its nose (0 ahead, 180 behind) and the distance
    local function bearingFrom(veh)
        local px, py, pz = getElementPosition(localPlayer)
        local vx, vy, vz = getElementPosition(veh)
        local _, _, vrz = getElementRotation(veh)
        local rad = math.rad(vrz or 0)
        local dx, dy = px - vx, py - vy
        local localX = dx * math.cos(rad) + dy * math.sin(rad)
        local localY = -dx * math.sin(rad) + dy * math.cos(rad)
        return (math.deg(math.atan2(localX, localY)) + 360) % 360, getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
    end

    -- the tweak pad (building): while an item is being nudged into place the interact key does nothing, and
    -- dropping, putting away or opening the inventory finishes the tweak first (upstream item-tweak.pwn's hooks)
    local function tweaking()
        local building = getResourceFromName("building")
        return building and getResourceState(building) == "running" and exports.building:tweakIsOpen() == true
    end
    local function finishTweak()
        if tweaking() then
            exports.building:tweakFinish()
        end
    end

    -- ladders and ziplines (world) take the key before anything else
    local function worldInteract()
        return exports.world:tryInteract() == true
    end

    -- F is both interact and GTA's enter_exit: a press the interact handler consumes (a trunk, a held item's use,
    -- a bag) or one made while the trunk/inventory list is open must not also start the enter task (#113). The
    -- server's onVehicleStartEnter only sees it too late.
    local TRUNK_ENTER_BLOCK_MS = 1000
    local PICKUP_REACH = 2.0
    local ENTER_REACH = 2.5
    local los = isLineOfSightClear
    local blockEnterUntil = 0
    -- GTA's enter task walks to the nearest car however far it is, through walls: refuse a car out of reach or
    -- with a building or object between it and the player. Standing on it (a boat's deck) is in reach: the line to
    -- its middle would cross what it carries (the Marquis's cabin door leaf) and refuse the helm.
    local function enterOutOfReach(veh)
        if getPedContactElement(localPlayer) == veh then
            return false
        end
        local px, py, pz = getElementPosition(localPlayer)
        local vx, vy, vz = getElementPosition(veh)
        local minX, minY, _, maxX, maxY = getElementBoundingBox(veh)
        local reach = math.max(maxX - minX, maxY - minY) / 2 + ENTER_REACH
        if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) > reach then
            return true
        end
        local z1, z2 = pz + 0.5, vz + 0.5
        return not los(px, py, z1, vx, vy, z2, true, false, false, true, false, false, false, localPlayer)
    end
    addEventHandler("onClientVehicleStartEnter", root, function(player)
        if player == localPlayer and (getTickCount() < blockEnterUntil or listIsOpen() or enterOutOfReach(source)) then
            cancelEvent()
        end
    end)

    -- deconstruct: a Crowbar's target the HUD named to take apart (crowbarFocus), not a box it opens; door: the
    -- engine-bay key at a built defence's door, which only works that door
    local function requestWorldInteraction(targetId, deconstruct, door)
        local candidates, blocked = exports.items:pickupCandidates(targetId)
        local selection = { candidates = candidates, blocked = blocked, deconstruct = deconstruct == true }
        selection.door = door == true
        triggerServerEvent("itemPickupRequested", localPlayer, selection, targetId)
    end

    local function requestWorldCarry(itemId)
        if exports.items:canCarryWorldItem(itemId) then
            triggerServerEvent("itemLongPickupRequested", localPlayer, itemId)
        end
    end

    -- the nearest phone bomb (an explosive with the RADIO trigger) lying within reach and not behind a wall, or false:
    -- F with a Mobile Phone in hand syncs the two there (upstream use-item-with-item) instead of calling the phone
    local phoneBombTypes = nil
    local function nearbyPhoneBomb()
        if not phoneBombTypes or #phoneBombTypes == 0 then
            phoneBombTypes = {}
            for _, uname in ipairs(exports.data:itemTypes() or {}) do
                local t = exports.data:itemType(uname)
                if t and t.explosive and t.explosive.trigger == "RADIO" then
                    phoneBombTypes[#phoneBombTypes + 1] = uname
                end
            end
        end
        local px, py, pz = getElementPosition(localPlayer)
        local dim, int = getElementDimension(localPlayer), getElementInterior(localPlayer)
        local reachable = {}
        for _, id in ipairs(exports.items:pickupCandidates() or {}) do
            reachable[id] = true
        end
        local nearest, nearestDist = false, PICKUP_REACH
        for _, uname in ipairs(phoneBombTypes) do
            for id, obj in pairs(exports.items:worldObjectsOfType(uname) or {}) do
                local x, y, z = getElementPosition(obj)
                local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
                local here = getElementDimension(obj) == dim and getElementInterior(obj) == int
                if here and reachable[id] and dist <= nearestDist then
                    nearest, nearestDist = id, dist
                end
            end
        end
        return nearest
    end

    -- A Crowbar in hand with its target (items nearbyCrowbarTarget: a built defence or something it takes apart) in
    -- reach and a vehicle beside: true when the target should take F. A vehicle the Crowbar has nothing to do at (no
    -- lock to force, no armour panel near) gives way; when both have work, the one straight ahead of the player wins,
    -- else the one the player is turned more towards.
    local CROWBAR_LOOK = 3.0
    local function crowbarPrefersTarget(veh, obj)
        if exports.vehicles:crowbarWork(veh) ~= true then
            return true
        end
        if not isElement(obj) then
            return false
        end
        local px, py, pz = getElementPosition(localPlayer)
        local _, _, rz = getElementRotation(localPlayer)
        local fx, fy = -math.sin(math.rad(rz)), math.cos(math.rad(rz))
        for _, h in ipairs({ 0.2, -0.3 }) do
            local sz = pz + h
            local tx, ty = px + fx * CROWBAR_LOOK, py + fy * CROWBAR_LOOK
            local T, F = true, false -- buildings, vehicles and objects block the look; players do not
            local hit, _, _, _, el = processLineOfSight(px, py, sz, tx, ty, sz, T, T, F, T, F, F, F, F, localPlayer)
            if hit and el == veh then
                return false
            elseif hit and el == obj then
                return true
            end
        end
        local function facing(tx, ty)
            local vx, vy = tx - px, ty - py
            local len = math.sqrt(vx * vx + vy * vy)
            return len > 0.001 and (vx * fx + vy * fy) / len or 1
        end
        local dx, dy = getElementPosition(obj)
        local vx, vy = getElementPosition(veh)
        return facing(dx, dy) >= facing(vx, vy)
    end

    -- What F with a Crowbar in hand works on: id, object, uname of the item, opens (a box it opens, #15), or false
    -- (nothing in reach, or a vehicle beside takes the key). The HUD outlines and names it; the press sends its id so
    -- the server works on that one.
    local function crowbarFocus()
        local held = ctx.getHeld()
        if not held or held.uname ~= "Crowbar" then
            return false
        end
        local id, obj, uname, opens = exports.items:nearbyCrowbarTarget()
        if not id then
            return false
        end
        local veh = exports.vehicles:nearbyTrailerDoor()
        if not veh then
            local nearVeh, nearDist = getNearbyVehicle()
            veh = nearVeh and nearDist <= 5.5 and nearVeh or nil
        end
        if veh and not crowbarPrefersTarget(veh, obj) then
            return false
        end
        return id, obj, uname, opens == true
    end
    ctx.crowbarFocus = crowbarFocus

    -- From a front seat only the dedicated glovebox key (G) opens the glovebox in the dash.
    local function openGlovebox(seatedIn)
        if getPedOccupiedVehicleSeat(localPlayer) <= 1 and exports.vehicles:hasGlovebox(seatedIn) then
            triggerServerEvent("gloveboxOpenRequested", localPlayer)
        end
    end
    addCommandHandler("glovebox", function()
        local seatedIn = getPedOccupiedVehicle(localPlayer)
        if seatedIn and guard() and not listIsOpen() then
            openGlovebox(seatedIn)
        end
    end)

    local confirmBayMenu

    -- The chooser's entries from items, loot and dumpsters carry `element`, the world object they act on. The entry
    -- for the object the camera looks at opens selected (the crosshair ray, else the one nearest the view centre
    -- within AIM_COS), and the selected entry's object is outlined in the world while the list is up.
    local AIM_COS = 0.94 -- about 20 degrees off the view centre
    local function aimedIndex(entries)
        local cx, cy, cz, lx, ly, lz = getCameraMatrix()
        local fx, fy, fz = lx - cx, ly - cy, lz - cz
        local flen = math.sqrt(fx * fx + fy * fy + fz * fz)
        if flen < 0.001 then
            return nil
        end
        fx, fy, fz = fx / flen, fy / flen, fz / flen
        local T, F = true, false
        local hit, _, _, _, el = processLineOfSight(
            cx,
            cy,
            cz,
            cx + fx * 20,
            cy + fy * 20,
            cz + fz * 20,
            T,
            F,
            F,
            T,
            F,
            F,
            F,
            F,
            localPlayer
        )
        local best, bestCos = nil, AIM_COS
        for i, entry in ipairs(entries) do
            local obj = entry.element
            if isElement(obj) then
                if hit and el == obj then
                    return i
                end
                local x, y, z = getElementPosition(obj)
                local vx, vy, vz = x - cx, y - cy, z - cz
                local len = math.sqrt(vx * vx + vy * vy + vz * vz)
                local cos = len > 0.001 and (vx * fx + vy * fy + vz * fz) / len or -1
                if cos > bestCos then
                    best, bestCos = i, cos
                end
            end
        end
        return best
    end

    -- The engine (bonnet, cowl, battery, starter motor, engine repair) and every door have a key of their own, E:
    -- beside a helicopter the interact key boards it. The interaction list marks the engine's entries `engine`
    -- (vehicles) and the doors' `door` (vehicles' walk-in doors, world's door and gate buttons, items' built defences
    -- with a motor). pickActions(true) is E's list, (true, true) only the engine's, (false) F's.
    local function pickActions(eKey, engineOnly)
        local out = {}
        for _, action in ipairs(ctx.interactionActions(ctx.getHeld(), true)) do
            local onE = action.engine == true or action.door == true
            if onE == eKey and not (engineOnly and action.engine ~= true) then
                out[#out + 1] = action
            end
        end
        return out
    end

    -- Where an entry of E's list is: its pos, its object, or the vehicle it acts on.
    local function entryPoint(entry)
        if type(entry.pos) == "table" and entry.pos[1] then
            return entry.pos[1], entry.pos[2], entry.pos[3]
        end
        local el = isElement(entry.element) and entry.element or (isElement(entry.target) and entry.target)
        if not el then
            return nil
        end
        return getElementPosition(el)
    end

    -- What E acts on (the user's rule): of the doors and the engine in its list, the ones the camera looks at (the
    -- crosshair ray, or within AIM_COS of the view centre), the nearest of them; when it looks at none, the nearest.
    -- Returns the door entry, or nil when the engine wins (E then opens the engine's list).
    local function ePick(entries)
        local cx, cy, cz, lx, ly, lz = getCameraMatrix()
        local fx, fy, fz = lx - cx, ly - cy, lz - cz
        local flen = math.sqrt(fx * fx + fy * fy + fz * fz)
        if flen > 0.001 then
            fx, fy, fz = fx / flen, fy / flen, fz / flen
        end
        local T, F = true, false
        local hit, _, _, _, el = processLineOfSight(
            cx,
            cy,
            cz,
            cx + fx * 20,
            cy + fy * 20,
            cz + fz * 20,
            T,
            T,
            F,
            T,
            F,
            F,
            F,
            F,
            localPlayer
        )
        local px, py, pz = getElementPosition(localPlayer)
        local best, bestLooked, bestD = nil, false, math.huge
        local engineSeen = false
        for _, entry in ipairs(entries) do
            -- the engine counts once, at its vehicle
            if entry.door or not engineSeen then
                engineSeen = engineSeen or not entry.door
                local x, y, z = entryPoint(entry)
                if x then
                    local vx, vy, vz = x - cx, y - cy, z - cz
                    local len = math.sqrt(vx * vx + vy * vy + vz * vz)
                    local looked = (hit and el ~= nil and (el == entry.element or el == entry.target))
                        or (len > 0.001 and (vx * fx + vy * fy + vz * fz) / len >= AIM_COS)
                    looked = looked == true
                    local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
                    if (looked and not bestLooked) or (looked == bestLooked and d < bestD) then
                        best, bestLooked, bestD = entry, looked, d
                    end
                end
            end
        end
        return best and best.door and best or nil
    end
    ctx.ePick = ePick
    -- a tool whose tap at the engine is the repair (the server picks the one the damage needs)
    local ENGINE_TOOLS = { Spanner = true, Screwdriver = true, Hammer = true, Ratchet = true }

    addCommandHandler("enginebay", function()
        if not guard() or listIsOpen() or getPedOccupiedVehicle(localPlayer) or tweaking() then
            return
        end
        if bayMenu and bayMenu.generic then
            closeBayMenu()
            return
        end
        local choices = pickActions(true)
        if #choices > 0 then
            -- a door acts at once; the engine opens its own list
            local door = ePick(choices)
            if door then
                bayMenu = { entries = { door }, index = 1, generic = true, engine = true }
                confirmBayMenu()
                return
            end
            local engine = pickActions(true, true)
            if #engine == 0 then
                return
            end
            bayMenu = { entries = engine, index = 1, generic = true, engine = true }
            if #engine == 1 then
                confirmBayMenu()
            end
            return
        end
        local held = ctx.getHeld()
        local nearVeh, nearDist = getNearbyVehicle()
        if not (held and ENGINE_TOOLS[held.uname] and nearVeh and nearDist <= 5.5) then
            return
        end
        local px, py = getElementPosition(localPlayer)
        if getPedContactElement(localPlayer) ~= nearVeh and exports.vehicles:atEngine(nearVeh, px, py) == true then
            triggerServerEvent("vehicleInteractRequested", localPlayer, nearVeh)
        end
    end)

    addCommandHandler("interact", function()
        if not guard() or listIsOpen() then
            return
        end
        local seatedIn = getPedOccupiedVehicle(localPlayer)
        if seatedIn then
            return
        end
        if tweaking() then
            return
        end
        if bayMenu and bayMenu.generic then
            closeBayMenu()
            return
        end
        local choices = pickActions(false)
        if #choices > 1 or (#choices == 1 and not choices[1].item) then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            bayMenu = { entries = choices, index = aimedIndex(choices) or 1, generic = true }
            if #choices == 1 then
                confirmBayMenu()
            end
            return
        end
        -- Reachable world items take the interact key before world features, crates and vehicle actions.
        -- Keep the existing item-specific handlers below for Welders, bags, machines and inspectables.
        local heldNow = ctx.getHeld()
        local itemDist = not heldNow and exports.items:nearestItemDistance() or false
        local groundItemFirst = itemDist and itemDist <= PICKUP_REACH
        -- an airfield pump's jet fuel nozzle in hand (vehicles client/jetpumps.lua): at a fuel cap the key pumps, and
        -- nothing else is picked up or opened while the hand holds it (it is hung up at its pump, from the chooser)
        if not heldNow and exports.vehicles:hasJetNozzle() then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            exports.vehicles:tryJetRefuel()
            return
        end
        -- attaching a defence to a trailer (vehicles carmour): F puts it where the ghost lies
        if not groundItemFirst and exports.vehicles:attachModeActive() then
            return exports.vehicles:confirmAttach()
        end
        if not groundItemFirst and worldInteract() then
            return
        end
        -- a Gas Bottle in hand goes onto a trailer's A-frame mount, empty hands take one off (vehicles tryGasMount)
        if not groundItemFirst and exports.vehicles:tryGasMount(heldNow and heldNow.uname or false) == true then
            return
        end
        if not groundItemFirst and exports.loot:tryOpenCrate() == true then
            return
        end
        if not groundItemFirst and exports.dumpsters:tryOpenDumpster() == true then
            return
        end
        -- carmour (vehicles/server/carmour.lua), ahead of the Generator powering the Welder (a machine): the torch
        -- in hand welds at a vehicle that takes armour and goes back on its Welder anywhere else; a Welder in hand is
        -- told to be laid down; an Angle Grinder in hand grinds a welded panel; a defence in hand at such a vehicle
        -- starts attaching it where the camera aims
        local armourVeh = not groundItemFirst and exports.vehicles:nearbyWeldTarget() or false
        if not groundItemFirst and exports.vehicles:hasTorch() then
            if armourVeh then
                blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                return triggerServerEvent("vehicleInteractRequested", localPlayer, armourVeh)
            end
            return triggerServerEvent("weldTorchStowRequested", localPlayer)
        end
        if armourVeh and heldNow and (heldNow.uname == "Welder" or heldNow.uname == "Grinder") then
            return triggerServerEvent("vehicleInteractRequested", localPlayer, armourVeh)
        end
        if armourVeh and heldNow and exports.vehicles:isAttachable(heldNow.uname) then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            return exports.vehicles:beginAttach(armourVeh)
        end
        -- empty hands at a Welder lying near: a tap takes its torch, a hold picks the Welder up; at a Gas Cylinder or
        -- Gas Bottle lying near a Welder (whichever of the two is nearer) a tap hooks it up to the Welder or unhooks it
        local welderId, welderDist = false, nil
        local gasId, gasDist = false, nil
        if not heldNow then
            welderId, welderDist = exports.vehicles:nearbyWelder()
            gasId, gasDist = exports.vehicles:nearbyGas()
        end
        if gasId and welderId and gasDist < welderDist then
            welderId = false
        elseif welderId then
            gasId = false
        end
        if welderId or gasId then
            if isTimer(interactHoldTimer) then
                return
            end
            local key = string.lower(getKeyBoundToCommand("interact") or "f")
            local startTick = getTickCount()
            interactHoldTimer = setTimer(function()
                local heldMs = getTickCount() - startTick
                if not isKeyHeld(key, "interact") or heldMs >= 500 then
                    killTimer(interactHoldTimer)
                    interactHoldTimer = nil
                    if heldMs >= 500 then
                        requestWorldInteraction()
                    elseif gasId then
                        triggerServerEvent("weldCylinderHookRequested", localPlayer, gasId)
                    else
                        triggerServerEvent("weldTorchGrabRequested", localPlayer, welderId)
                    end
                end
            end, 50, 0)
            return
        end
        -- a Crowbar works on the item the HUD outlines (crowbarFocus), named by id so the server takes that one
        if heldNow and heldNow.uname == "Crowbar" then
            local targetId, _, _, opens = crowbarFocus()
            if targetId then
                blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                return requestWorldInteraction(targetId, not opens)
            end
        end
        -- a Motor or a Keypad is fitted to the built defence whose panel it reaches (items nearbyPanelTarget), named
        -- by id: a wide sheet's middle may lie beyond the 2 m pickup reach; with none near it opens a box as before
        if heldNow and (heldNow.uname == "Motor" or heldNow.uname == "Keypad" or heldNow.uname == "AdvancedKeypad") then
            local targetId = exports.items:nearbyPanelTarget()
            if targetId then
                blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                return requestWorldInteraction(targetId)
            end
        end
        -- a ground bag opens on a tap and is picked up on a 500 ms hold; a sign or a body lying there (empty hands)
        -- edits or investigates on a tap and is picked up on the hold (upstream "Press F to edit / investigate,
        -- Hold F to pick up", #136, #139)
        -- a machine (#145, upstream "Press F to access machine / Hold F to open menu"): the tap opens its
        -- container, the hold its menu, or a refuel that lasts as long as the key stays down
        local bagId, bagCategory, bagStuck = exports.items:nearbyContainerItem()
        local inspectId, inspectUname = false, false
        if not bagId and not ctx.getHeld() then
            inspectId, inspectUname = exports.items:nearbyInspectable()
        end
        -- a Crowbar in hand skips the machine: the plain pickup below deconstructs it (server/hands.lua)
        local crowbar = (ctx.getHeld() or {}).uname == "Crowbar"
        local machineId = not bagId and not inspectId and not crowbar and exports.items:nearbyMachine() or false
        -- with something in hand a box or a Workbench cannot be lifted, so the key is not timed: the press goes
        -- straight to it and stays held for the server's own hold (a tool building at a Workbench was cancelled by
        -- the tap's release, or met "hands full" from the 500 ms lift)
        if bagId and bagCategory ~= "bag" and ctx.getHeld() then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            return requestWorldInteraction(bagId)
        end
        if bagId or inspectId or machineId then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            if isTimer(interactHoldTimer) then
                return
            end
            local key = string.lower(getKeyBoundToCommand("interact") or "f")
            local startTick = getTickCount()
            local menuSent = false
            interactHoldTimer = setTimer(function()
                if not isKeyHeld(key, "interact") then
                    killTimer(interactHoldTimer)
                    interactHoldTimer = nil
                    if menuSent then
                        triggerServerEvent("machineHoldReleased", localPlayer)
                    elseif getTickCount() - startTick < 500 then
                        if bagId and bagCategory == "bag" then
                            triggerServerEvent("itemBagOpenRequested", localPlayer, bagId)
                        elseif bagId or machineId then
                            requestWorldInteraction(bagId or machineId)
                        elseif inspectUname == "Sign" then
                            triggerServerEvent("signEditRequested", localPlayer, inspectId)
                        elseif inspectUname == "PlantPot" then
                            triggerServerEvent("potInspectRequested", localPlayer, inspectId)
                        else
                            triggerServerEvent("bodyInspectRequested", localPlayer, inspectId)
                        end
                    end
                elseif getTickCount() - startTick >= 500 and not menuSent then
                    if machineId then
                        menuSent = true
                        triggerServerEvent("machineMenuRequested", localPlayer, machineId)
                    else
                        killTimer(interactHoldTimer)
                        interactHoldTimer = nil
                        if bagId and bagStuck then -- seen through a window or a gap it does not fit through
                            triggerEvent("toastShown", localPlayer, "ITEM_WALL_BLOCKED")
                        elseif bagId and bagCategory ~= "fixed" then -- a snack machine opens on a hold too
                            requestWorldCarry(bagId)
                        else
                            requestWorldInteraction()
                        end
                    end
                end
            end, 50, 0)
            return
        end
        if groundItemFirst then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            return requestWorldInteraction()
        end
        local nearVeh, nearDist = getNearbyVehicle()
        -- between a vehicle and the trailer it tows the trailer's middle can be the nearer one: standing at the
        -- towing vehicle's rear and not at the trailer's own, the press is for that vehicle's trunk
        local tower = nearVeh and getVehicleTowingVehicle(nearVeh)
        if tower and isElement(tower) then
            local towerAngle, towerDist = bearingFrom(tower)
            local trailerAngle = bearingFrom(nearVeh)
            local atTrailerRear = trailerAngle > 155 and trailerAngle < 205
            if towerDist <= 5.5 and towerAngle > 155 and towerAngle < 205 and not atTrailerRear then
                nearVeh, nearDist = tower, towerDist
            end
        end
        local held = ctx.getHeld()
        local uname = held and held.uname
        -- a lock tool or key at a walk-in door (the towable Airstream's) is for that trailer, not a truck beside it
        if uname and LOCK_TOOLS[uname] then
            local doorVeh = exports.vehicles:nearbyTrailerDoor()
            if doorVeh then
                blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                return triggerServerEvent("vehicleInteractRequested", localPlayer, doorVeh)
            end
        end
        -- a Petrol Can pours into a vehicle only at its fuel cap, the player facing it and looking at it
        if uname == "GasCan" and exports.vehicles:tryRefuel() then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            return
        end
        -- a pour that missed its aim (not facing the cap, or looking past it) must not board the vehicle instead:
        -- the server then says where to stand
        if uname == "GasCan" and exports.vehicles:nearFuelCap() then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
        end
        if nearVeh and nearDist <= 5.5 then
            local px, py = getElementPosition(localPlayer)
            local vx, vy = getElementPosition(nearVeh)
            local _, _, vrz = getElementRotation(nearVeh)
            local rad = math.rad(vrz or 0)
            local dx, dy = px - vx, py - vy
            local localX = dx * math.cos(rad) + dy * math.sin(rad)
            local localY = -dx * math.sin(rad) + dy * math.cos(rad)
            local angle = (math.deg(math.atan2(localX, localY)) + 360) % 360
            -- standing on the vehicle (a boat's deck, the Marquis helm at its stern) is not standing at its bonnet or
            -- trunk: F there takes the wheel
            local onBoard = getPedContactElement(localPlayer) == nearVeh
            local isFront = not onBoard and exports.vehicles:atEngine(nearVeh, px, py) == true
            -- At the open bonnet, empty hands or a Ratchet can hold to choose an engine-bay action.
            -- at a body part on the side, or at the front while the bonnet is still shut: a tap is the
            -- repair, a hold tightens or takes the part off.
            if not uname or uname == "Ratchet" then
                local partName, condition = exports.vehicles:bodyPartSlot(nearVeh)
                local partOn = uname == "Ratchet" and partName ~= nil and condition ~= "missing"
                -- the engine is the engine key's (enginebay): the interact key leaves the bonnet and the bay alone
                local atBay, atBonnet = false, false
                if atBay or partOn or atBonnet then
                    blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                    if isTimer(interactHoldTimer) then
                        return
                    end
                    local key = string.lower(getKeyBoundToCommand("interact") or "f")
                    local startTick = getTickCount()
                    local partVeh = nearVeh
                    local bayAsked = false
                    bayKey = key
                    closeBayMenu()
                    interactHoldTimer = setTimer(function()
                        local heldMs = getTickCount() - startTick
                        local released = not isKeyHeld(key, "interact")
                        if released then
                            killTimer(interactHoldTimer)
                            interactHoldTimer = nil
                            closeBayMenu()
                            if not bayAsked and heldMs < 500 and isElement(partVeh) then
                                triggerServerEvent("vehicleInteractRequested", localPlayer, partVeh)
                            end
                            return
                        end
                        if heldMs < 500 then
                            return
                        end
                        if not atBay then
                            killTimer(interactHoldTimer)
                            interactHoldTimer = nil
                            if isElement(partVeh) then
                                triggerServerEvent(
                                    uname and "vehiclePartRemoveRequested" or "vehicleInteractRequested",
                                    localPlayer,
                                    partVeh
                                )
                            end
                            return
                        end
                        if not bayAsked and isElement(partVeh) then
                            -- ask once; the answer opens the list for an explicit selection
                            bayAsked = true
                            bayMenu = { vehicle = partVeh, entries = {}, index = 1, pending = true }
                            triggerServerEvent("vehicleBayMenuRequested", localPlayer, partVeh)
                        end
                    end, 50, 0)
                    return
                end
            end
            local isRear = not onBoard and angle > 155 and angle < 205
            local isPart = uname and exports.vehicles:isBodyPart(uname)
            -- a repair tool at the engine repairs on the engine key, not this one
            if isFront and ENGINE_TOOLS[uname] and exports.vehicles:hasBatteryBay(nearVeh) then
                return
            end
            -- a Lock Pick Kit has nothing to do at an open door: the key gets in as with empty hands
            -- nor has a Screwdriver at the side of an unlocked vehicle (its repair is at the engine): the driver gets
            -- in with it, for the ignition
            local idleKit = (PICK_KITS[uname] or (uname == "Screwdriver" and not isFront))
                and not isRear
                and (tonumber(getElementData(nearVeh, "vehicles.locked")) or 0) == 0
            if ((uname and VEHICLE_TOOLS[uname]) and not idleKit) or isPart or isRear then
                blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                return triggerServerEvent("vehicleInteractRequested", localPlayer, nearVeh)
            end
        end
        -- a Petrol Can fills at a pump and pours into an Empty Molotov lying within reach (#136): the server's pickup
        -- with a can in hand only reaches for that bottle, so both requests go and the one with a target acts
        -- (a Petrol Can at a vehicle's rear opened the trunk above; anywhere else by it but the fuel cap the server
        -- says where to stand, unless a pump is in reach)
        if uname == "GasCan" then
            if nearVeh and nearDist <= 5.5 then
                triggerServerEvent("vehicleInteractRequested", localPlayer, nearVeh)
            end
            triggerServerEvent("fuelPumpInteractRequested", localPlayer)
            return requestWorldInteraction()
        end
        -- a Chainsaw fells the tree in reach, fills at a pump in reach, or takes petrol from a can lying there
        if uname == "Chainsaw" or uname == "Flamer" then
            if uname == "Chainsaw" then
                triggerServerEvent("itemUseRequested", localPlayer, held.id)
            end
            triggerServerEvent("fuelPumpInteractRequested", localPlayer)
            return requestWorldInteraction()
        end
        -- a Fishing Rod casts as far as the key was held (a bar fills over 10 s); with the line out F reels it in
        if uname == "FishRod" then
            if fishing then
                return triggerServerEvent("fishCancelRequested", localPlayer)
            end
            if isTimer(interactHoldTimer) then
                return
            end
            local key = string.lower(getKeyBoundToCommand("interact") or "f")
            local startTick = getTickCount()
            exports.ui:progressStart(lang.text("hud.progress.casting"), MAX_CAST_MS)
            interactHoldTimer = setTimer(function()
                local heldMs = getTickCount() - startTick
                if not isKeyHeld(key, "interact") or heldMs >= MAX_CAST_MS then
                    killTimer(interactHoldTimer)
                    interactHoldTimer = nil
                    exports.ui:progressCancel()
                    -- getWaterLevel is client-only: the water under the spot the line lands on (items fishing.lua
                    -- castPoint, heldMs / 100 m ahead) goes with the cast, false where there is none
                    local px, py, pz = getElementPosition(localPlayer)
                    local _, _, rz = getElementRotation(localPlayer)
                    local dist, rad = math.min(heldMs, MAX_CAST_MS) / 100, math.rad(rz)
                    local water = getWaterLevel(px - dist * math.sin(rad), py + dist * math.cos(rad), pz)
                    triggerServerEvent("fishCastRequested", localPlayer, heldMs, water)
                end
            end, 50, 0)
            return
        end
        -- a Mobile Phone at a phone bomb lying within reach syncs the two (items hands.lua -> explosives
        -- linkPhoneBomb, upstream use-item-with-item); anywhere else F with the phone detonates its synced bomb
        if uname == "MobilePhone" then
            local bombId = nearbyPhoneBomb()
            if bombId then
                blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
                return requestWorldInteraction(bombId)
            end
        end
        -- food is eaten; a held treatment starts its hold, and letting go of the key cancels it (items, #94);
        -- held Clothes start the clothes change (#110); a liquid container is drunk from, sip per hold (#122);
        -- a Note is read or written and a Locator traces its phone (#136); a Parachute is put on
        local drinkable = held and held.category == "liquid"
        local heldType = held and held.uname and exports.data:itemType(held.uname)
        local isExplosive = heldType and heldType.explosive
        if
            held
            and (
                held.category == "food"
                or drinkable
                or TREATMENTS[held.uname]
                or held.uname == "Clothes"
                or isExplosive
                or held.uname == "MobilePhone"
                or held.uname == "Note"
                or held.uname == "ComboPadlock"
                or held.uname == "Locator"
                or held.uname == "Shield"
                or held.uname == "HerpDerp"
                or held.uname == "Parachute"
                -- a Filter goes into the worn respirator or gas mask (the server says when none is worn)
                or held.uname == "Filter"
                or exports.items:isHandWearable(held.uname)
                -- a Tool Battery changes the battery of worn goggles, unless something it fits lies in reach
                or (
                    held.uname == "ToolBattery"
                    and getElementData(localPlayer, "items.eyes")
                    and (exports.items:nearestItemDistance() or 1000) > PICKUP_REACH
                )
            )
        then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            return triggerServerEvent("itemUseRequested", localPlayer, held.id)
        end
        if held and (held.category == "bag" or held.category == "safebox") then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
            return triggerServerEvent("itemBagOpenRequested", localPlayer)
        end
        -- a world item within reach takes the press (pickup), so it must not also board a vehicle beside it
        local itemDist = exports.items:nearestItemDistance()
        if itemDist and itemDist <= PICKUP_REACH then
            blockEnterUntil = getTickCount() + TRUNK_ENTER_BLOCK_MS
        end
        requestWorldInteraction()
    end)

    isKeyHeld = function(key, cmd)
        if getKeyState(key) then
            return true
        end
        local dev = getResourceFromName("dev")
        return dev and getResourceState(dev) == "running" and exports.dev:isHeld(cmd or key) == true
    end

    addCommandHandler("dropitem", function()
        if not guard() or listIsOpen() then
            return
        end
        if getPedOccupiedVehicle(localPlayer) then
            return triggerServerEvent("lightsToggleRequested", localPlayer)
        end
        -- N cancels attaching a defence and puts the Welder's torch back (vehicles carmour)
        if exports.vehicles:attachModeActive() then
            return exports.vehicles:cancelAttach()
        end
        if exports.vehicles:hasTorch() then
            return triggerServerEvent("weldTorchStowRequested", localPlayer)
        end
        if isTimer(holdTimer) then
            return
        end
        finishTweak()
        local held = ctx.getHeld()
        -- empty hands take a worn parachute off first (upstream parachute.pwn: N with weapon 46 and nothing held)
        if not held and getPedWeapon(localPlayer, 11) == 46 and getPedTotalAmmo(localPlayer, 11) > 0 then
            return triggerServerEvent("itemUnwearRequested", localPlayer, "parachute")
        end
        if not held and getElementData(localPlayer, "items.bag") then
            return triggerServerEvent("itemUnwearRequested", localPlayer, "bag")
        end
        local isCalibreWep = held and held.category == "weapon" and held.calibre ~= nil and not held.liquid
        local key = string.lower(getKeyBoundToCommand("dropitem") or "n")
        local dropEvent = held and ctx.hasPlayerNearby() and "itemGiveRequested" or "itemDropRequested"
        if not isCalibreWep or not isKeyHeld(key, "dropitem") then
            return triggerServerEvent(dropEvent, localPlayer)
        end
        local startTick = getTickCount()
        holdTimer = setTimer(function()
            if not isKeyHeld(key, "dropitem") then
                killTimer(holdTimer)
                holdTimer = nil
                triggerServerEvent(dropEvent, localPlayer)
            elseif getTickCount() - startTick >= 300 then
                killTimer(holdTimer)
                holdTimer = nil
                triggerServerEvent("itemUnloadRequested", localPlayer)
            end
        end, 50, 0)
    end)

    addCommandHandler("putaway", function()
        if not guard() or listIsOpen() then
            return
        end
        local vehicle = getPedOccupiedVehicle(localPlayer)
        if vehicle then
            -- running: Y stops the engine at once. Engine off: a tap turns ACC on or off, a hold cranks through it
            if isTimer(holdTimer) then
                return
            end
            if getVehicleEngineState(vehicle) then
                return triggerServerEvent("engineToggleRequested", localPlayer)
            end
            local key = string.lower(getKeyBoundToCommand("putaway") or "y")
            if not isKeyHeld(key, "putaway") then
                return triggerServerEvent("accessoryToggleRequested", localPlayer)
            end
            local startTick = getTickCount()
            holdTimer = setTimer(function()
                if not isKeyHeld(key, "putaway") then
                    killTimer(holdTimer)
                    holdTimer = nil
                    triggerServerEvent("accessoryToggleRequested", localPlayer)
                elseif getTickCount() - startTick >= 300 then
                    killTimer(holdTimer)
                    holdTimer = nil
                    triggerServerEvent("engineToggleRequested", localPlayer)
                end
            end, 50, 0)
            return
        end
        finishTweak()
        triggerServerEvent("itemPutAwayRequested", localPlayer)
    end)
    addCommandHandler("reloadweapon", request("itemReloadRequested"))
    addCommandHandler("unloadweapon", request("itemUnloadRequested"))
    addCommandHandler("inventory", function()
        if not guard() then
            return
        end
        if listIsOpen() then
            return exports.ui:listClose()
        end
        finishTweak()
        triggerServerEvent("inventoryOpenRequested", localPlayer)
    end)

    local DEFAULTS =
        { interact = "f", dropitem = "n", inventory = "tab", reloadweapon = "r", glovebox = "g", enginebay = "e" }
    -- MTA binds Y to team chat in the core, which unbindKey cannot remove (it only touches this resource's binds);
    -- the gamemode has no teams, so an unbound putaway answers Y itself and swallows the key before the chat sees it
    addEventHandler("onClientKey", root, function(key, press)
        if key ~= "y" or not press or getKeyBoundToCommand("putaway") then
            return
        end
        if not guard() then
            return
        end
        cancelEvent()
        executeCommandHandler("putaway")
    end)
    addEventHandler("onClientResourceStart", resourceRoot, function()
        -- MTA uses the original default key to reactivate a saved remap for this resource.
        for cmd, key in pairs(DEFAULTS) do
            bindKey(key, "down", cmd)
        end
    end)

    addEventHandler("onClientResourceStop", resourceRoot, function()
        if isTimer(holdTimer) then
            killTimer(holdTimer)
            holdTimer = nil
        end
        if isTimer(interactHoldTimer) then
            killTimer(interactHoldTimer)
            interactHoldTimer = nil
        end
        closeBayMenu()
    end)

    addEventHandler("vehicleBayMenuShown", localPlayer, function(vehicle, entries)
        if not bayMenu or not bayMenu.pending or not bayKey or not isKeyHeld(bayKey, "interact") then
            closeBayMenu()
            return
        end
        local list = {}
        if type(entries) == "table" then
            for _, entry in ipairs(entries) do
                if type(entry) == "table" and entry.id then
                    list[#list + 1] = { id = entry.id, label = tostring(entry.label or entry.id) }
                end
            end
        end
        if #list < 1 or not isElement(vehicle) then
            closeBayMenu()
            return
        end
        bayMenu = { vehicle = vehicle, entries = list, index = 1 }
    end)

    confirmBayMenu = function()
        local menu = bayMenu
        if not menu or not menu.entries or not menu.entries[1] then
            return
        end
        local entry = menu.entries[menu.index] or menu.entries[1]
        local veh = menu.vehicle
        if menu.generic then
            closeBayMenu()
            -- Recollect before dispatch: moved or removed targets must never resolve to a different action.
            for _, current in ipairs(ctx.interactionActions(ctx.getHeld(), true)) do
                if current.id == entry.id then
                    if current.clientResource then
                        call(getResourceFromName(current.clientResource), current.clientFunction, current.target)
                    elseif current.event == "itemPickupRequested" then
                        requestWorldInteraction(current.target, false, current.door == true)
                    elseif current.event == "itemLongPickupRequested" then
                        requestWorldCarry(current.target)
                    elseif current.action then
                        triggerServerEvent(current.event, localPlayer, current.target, current.action)
                    else
                        triggerServerEvent(current.event, localPlayer, current.target)
                    end
                    break
                end
            end
            return
        end
        closeBayMenu()
        if entry and entry.id and isElement(veh) then
            triggerServerEvent("vehicleBayActionRequested", localPlayer, veh, entry.id)
        end
    end

    -- While the list is up, the wheel moves the line and the click confirms it. Both are swallowed so the
    -- camera does not zoom and the player does not punch.
    addEventHandler("onClientKey", root, function(button, press)
        local menu = bayMenu
        if not menu or not menu.entries or not menu.entries[1] then
            return
        end
        if menu.generic and button == "escape" then
            cancelEvent()
            if press then
                closeBayMenu()
            end
            return
        end
        local n = #menu.entries
        if button == "mouse_wheel_up" or button == "mouse_wheel_down" then
            cancelEvent()
            if press then
                if button == "mouse_wheel_up" then
                    menu.index = menu.index - 1
                    if menu.index < 1 then
                        menu.index = n
                    end
                else
                    menu.index = menu.index % n + 1
                end
            end
        elseif button == "mouse1" then
            cancelEvent()
            if press then
                confirmBayMenu()
            end
        end
    end)

    addEventHandler("onClientRender", root, function()
        local menu = bayMenu
        if not menu or not menu.entries or not menu.entries[1] or not ctx.draw or not ctx.canvas then
            return
        end
        if not guard() or listIsOpen() or getPedOccupiedVehicle(localPlayer) then
            closeBayMenu()
            return
        end
        if menu.generic and (not menu.refreshedAt or getTickCount() - menu.refreshedAt >= 200) then
            local selected = menu.entries[menu.index] and menu.entries[menu.index].id
            menu.entries = pickActions(menu.engine == true, menu.engine == true)
            menu.refreshedAt = getTickCount()
            menu.index = 1
            for i, entry in ipairs(menu.entries) do
                if entry.id == selected then
                    menu.index = i
                    break
                end
            end
            if #menu.entries == 0 then
                closeBayMenu()
                return
            end
        end
        local current = menu.generic and menu.entries[menu.index]
        if current and isElement(current.element) then
            outline.draw(current.element)
        end
        local canvas, c = ctx.canvas, ctx.c
        local n = #menu.entries
        local rowH, width = 13, 280
        local visible = math.min(n, 10)
        local first = math.max(1, math.min(menu.index - visible + 1, n - visible + 1))
        local y = 268
        local height = 8 + visible * rowH + 14
        local left = canvas.x(c, 320 - width / 2, "center")
        local top = canvas.y(c, y)
        dxDrawRectangle(left, top, canvas.len(c, width), canvas.len(c, height), tocolor(0, 0, 0, 170))
        for i = first, first + visible - 1 do
            local entry = menu.entries[i]
            local row = i - first
            local selected = i == menu.index
            if selected then
                dxDrawRectangle(
                    left + canvas.len(c, 2),
                    top + canvas.len(c, 4 + row * rowH),
                    canvas.len(c, width - 4),
                    canvas.len(c, rowH),
                    tocolor(232, 232, 144, 45)
                )
            end
            ctx.draw.text({
                text = entry.label,
                x = 320,
                y = y + 4 + row * rowH,
                lx = 0.24,
                ly = 1.15,
                colour = selected and tocolor(232, 232, 144, 255) or tocolor(255, 255, 255, 255),
                align = "center",
                anchor = "center",
                outline = 1,
            })
        end
        ctx.draw.text({
            text = lang.text(BAY_FOOTER),
            x = 320,
            y = y + 6 + visible * rowH,
            lx = 0.18,
            ly = 0.95,
            colour = tocolor(232, 232, 144, 255),
            align = "center",
            anchor = "center",
            outline = 1,
        })
    end)
end
