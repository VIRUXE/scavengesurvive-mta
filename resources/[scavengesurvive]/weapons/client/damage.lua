local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local REPORT_MS = 50
local lastReport = 0
-- an explosion's damage (GTA's weapon types): what reaches us past the built defences in between is items' blastShare
local BLASTS = { [16] = true, [19] = true, [35] = true, [36] = true, [39] = true, [51] = true }
-- lang:begin
local PARTS = {
    [3] = "weapons.part.torso",
    [4] = "weapons.part.groin",
    [5] = "weapons.part.leftArm",
    [6] = "weapons.part.rightArm",
    [7] = "weapons.part.leftLeg",
    [8] = "weapons.part.rightLeg",
    [9] = "weapons.part.head",
}
-- lang:end

-- GTA weapon damage stays > 0 (Appendix B) so this fires; the server decides the wound and sets health.
addEventHandler("onClientPlayerDamage", root, function(attacker, weapon, bodypart, loss)
    if source ~= localPlayer then
        return
    end
    cancelEvent()
    if getElementData(localPlayer, "auth.reauthProtection") then
        return
    end
    local now = getTickCount()
    if now - lastReport < REPORT_MS then
        return
    end
    if BLASTS[weapon] then
        local x, y, z = getElementPosition(localPlayer)
        local ok, share = pcall(function()
            return exports.items:blastShare(x, y, z + 0.5)
        end)
        share = ok and tonumber(share) or 1
        if share <= 0 then
            return -- a wall took it
        end
        loss = (loss or 0) * share
    end
    lastReport = now
    triggerServerEvent(
        "weaponHitReported",
        localPlayer,
        isElement(attacker) and attacker or false,
        weapon or 0,
        bodypart or 3,
        loss or 0
    )
end)

addEventHandler("woundInflicted", root, function(bleedAdd, hpLoss, bodypart)
    local part = PARTS[bodypart] and lang.text(PARTS[bodypart]) or lang.text("weapons.part.body")
    local text = lang.format("weapons.damage.wounded", part, math.floor(hpLoss + 0.5))
    if bleedAdd > 0 then
        text = text .. "  " .. lang.text("weapons.damage.bleeding")
    end
    exports.ui:toast(text, 220, 60, 60)
end)
