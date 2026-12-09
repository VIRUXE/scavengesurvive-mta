-- GTA's own car radio stays off: the radio stations and the R key belong to the radio resource now (its panel,
-- moved out of here, is radio/client/main.lua). Upstream's radio panel (core/ui/radio.pwn) lived in this file.
local RADIO_CONTROLS = { "radio_next", "radio_previous" }
local radioControlsWereEnabled = {}

local function disableGameRadio()
    setRadioChannel(0)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, control in ipairs(RADIO_CONTROLS) do
        radioControlsWereEnabled[control] = isControlEnabled(control)
        toggleControl(control, false)
    end
    disableGameRadio()
end)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player ~= localPlayer then
        return
    end
    disableGameRadio()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for _, control in ipairs(RADIO_CONTROLS) do
        toggleControl(control, radioControlsWereEnabled[control] ~= false)
    end
end)
