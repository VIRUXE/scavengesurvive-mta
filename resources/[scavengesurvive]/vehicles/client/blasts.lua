-- Explosion damage to vehicles: the defences in the way, and who wrecked it.
--
-- Shield: GTA's blast damage ignores walls, so a weapon-51 hit is scaled by exports.items:blastShare, the share of the
-- blast that gets past the built defences between it and the vehicle (the nearest of its middle and its two ends
-- counts). A blast no defence stops is left alone; one a defence stops is cancelled, so no bomb timer or fire starts
-- and nothing chains from it; a charge that breaks the wall comes through with what it has left, applied by the
-- vehicle's syncer (whose health is the one that counts) as a health loss, never a blow-up of its own: a vehicle
-- brought to its last point burns and goes up in GTA's usual few seconds.
--
-- Attribution for server/blasts.lua: GTA hands the player who wrecked a vehicle on to the explosion it makes.
-- Remembers the last player to hurt each vehicle and, when it blows up, reports it from the vehicle's syncer (the
-- client whose GTA ran it) or from the attacker's own client.
-- luacheck: read_globals isElementSyncer getVehicleController

local KEEP_MS = 60000 -- a hit older than this did not wreck it (a burning vehicle blows up within seconds)
local HIT_EXPLOSION = 51

local hits = {} -- vehicle -> { attacker, weapon, at }

-- the share of the latest nearby blast that reaches v: the best of its middle and its two ends
local function blastShare(v)
    local ok, share = pcall(function()
        local m = getElementMatrix(v)
        local x, y, z = getElementPosition(v)
        local _, minY, _, _, maxY = getElementBoundingBox(v)
        local best = exports.items:blastShare(x, y, z)
        for _, off in ipairs({ (minY or -2) * 0.8, (maxY or 2) * 0.8 }) do
            if best >= 1 then
                break
            end
            local s = exports.items:blastShare(x + m[2][1] * off, y + m[2][2] * off, z + m[2][3] * off)
            best = math.max(best, s)
        end
        return best
    end)
    return ok and tonumber(share) or 1
end

addEventHandler("onClientVehicleDamage", root, function(attacker, weapon, loss)
    if isElementLocal(source) then
        return -- a ghost (client/ghosts.lua)
    end
    if weapon == HIT_EXPLOSION and not wasEventCancelled() then
        local share = blastShare(source)
        if share < 1 then
            cancelEvent()
            if share <= 0 then
                return
            end
            if isElementSyncer(source) then
                setElementHealth(source, math.max(1, getElementHealth(source) - (tonumber(loss) or 0) * share))
            end
        end
    end
    if isElement(attacker) and getElementType(attacker) == "vehicle" then
        attacker = getVehicleController(attacker)
    end
    if isElement(attacker) and getElementType(attacker) == "player" then
        hits[source] = { attacker = attacker, weapon = weapon, at = getTickCount() }
    end
end)

addEventHandler("onClientVehicleExplode", root, function()
    local h = hits[source]
    hits[source] = nil
    if not h or getTickCount() - h.at > KEEP_MS or not isElement(h.attacker) then
        return
    end
    if isElementSyncer(source) or h.attacker == localPlayer then
        triggerServerEvent("vehicleBlastReported", localPlayer, source, h.attacker, h.weapon)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    hits[source] = nil
end)
