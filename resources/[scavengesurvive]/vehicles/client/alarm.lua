-- A car alarm going off (server/alarm.lua sets the element data "vehicles.alarm"): the siren, heard to SIREN_REACH,
-- and the lights flashing, on every client that has the vehicle streamed in.
local SIREN_REACH = 150
local FLASH_MS = 380
local sounding = {} -- vehicle -> { sound, lights (the override state before the flashing) }

local function stop(vehicle)
    local state = sounding[vehicle]
    if not state then
        return
    end
    sounding[vehicle] = nil
    if isElement(state.sound) then
        destroyElement(state.sound)
    end
    if isElement(vehicle) then
        setVehicleOverrideLights(vehicle, state.lights)
    end
end

local function start(vehicle)
    if sounding[vehicle] or not isElementStreamedIn(vehicle) then
        return
    end
    local x, y, z = getElementPosition(vehicle)
    local sound = playSound3D("files/car_alarm.wav", x, y, z, true)
    if sound then
        setElementInterior(sound, getElementInterior(vehicle))
        setElementDimension(sound, getElementDimension(vehicle))
        setSoundMaxDistance(sound, SIREN_REACH)
        setSoundMinDistance(sound, 12)
        attachElements(sound, vehicle)
    end
    sounding[vehicle] = { sound = sound, lights = getVehicleOverrideLights(vehicle) or 0 }
end

setTimer(function()
    local on = (getTickCount() % (FLASH_MS * 2)) < FLASH_MS
    for vehicle in pairs(sounding) do
        if not isElement(vehicle) or getElementData(vehicle, "vehicles.alarm") ~= true then
            stop(vehicle)
        else
            setVehicleOverrideLights(vehicle, on and 2 or 1)
        end
    end
end, FLASH_MS / 2, 0)

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= "vehicles.alarm" or getElementType(source) ~= "vehicle" then
        return
    end
    if getElementData(source, key) == true then
        start(source)
    else
        stop(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "vehicle" and getElementData(source, "vehicles.alarm") == true then
        start(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    stop(source)
end)

addEventHandler("onClientElementDestroy", root, function()
    stop(source)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for vehicle in pairs(sounding) do
        stop(vehicle)
    end
end)
