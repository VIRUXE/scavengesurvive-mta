-- Who blew a vehicle up, and whether another vehicle's explosion set it off.
--
-- The server never learns it by itself: for a vehicle's explosion MTA's packet names the vehicle as the origin, and
-- onVehicleExplode's player is only the client that reported it. GTA does know. CVehicle::InflictDamage keeps the
-- damager of the hit that wrecks a vehicle (m_pWhoDetonatedMe, or m_pExplosionVictim for one left burning under 250
-- health). The client sees it as onClientVehicleDamage's attacker: client/blasts.lua remembers the last one per
-- vehicle and, when the vehicle blows up, the vehicle's syncer (or the attacker's own client) reports it here.
-- That holds for the first vehicle only: MTA drops GTA's own explosion and every client replays the synced one with
-- the reporting player as its creator (CClientExplosionManager, CExplosionSyncPacket), so the vehicles a blast wrecks
-- in turn report whoever synced the one before, not who started it.
--
-- A vehicle is in a chain when another vehicle exploded within CHAIN_M of it in the CHAIN_MS before, and nothing
-- but an explosion (or nothing known) wrecked it. A chained vehicle takes its parent's culprit; its own report only
-- fills in when the parent has none.
-- ctx = { net, log } built by server/main.lua.
return function(ctx)
    local WAIT_MS = 1500 -- the report and the explosion arrive by different packets: wait for it before deciding
    local CHAIN_M = 15
    local CHAIN_MS = 10000
    local HIT_EXPLOSION, HIT_FIRE = 51, 37 -- GTA weapon types of an explosion's and a fire's damage
    local REPORT_M = 300 -- the reporter must have had the vehicle streamed in

    local reports = {} -- vehicle -> { player, name, weapon, syncer }
    local recent = {} -- { v, vid, uname, x, y, z, dim, at, cause }: the last CHAIN_MS * 3 of vehicle explosions

    local function nameOf(p)
        return isElement(p) and getPlayerName(p):gsub("#%x%x%x%x%x%x", "") or nil
    end

    ctx.net.handler("vehicleBlastReported", function(p, v, attacker, weapon)
        if not isElement(v) or getElementType(v) ~= "vehicle" then
            return
        end
        if attacker ~= nil and (not isElement(attacker) or getElementType(attacker) ~= "player") then
            return
        end
        local x, y, z = getElementPosition(v)
        local px, py, pz = getElementPosition(p)
        if getDistanceBetweenPoints3D(x, y, z, px, py, pz) > REPORT_M then
            return
        end
        local syncer = getElementSyncer(v) == p
        local had = reports[v]
        -- the syncer's word is what GTA ran; another client only fills a gap, or owns up to it itself
        if had and (had.syncer or not (syncer or attacker == p)) then
            return
        end
        reports[v] = {
            player = attacker,
            name = nameOf(attacker),
            weapon = tonumber(weapon) and math.floor(tonumber(weapon)) or nil,
            syncer = syncer,
        }
    end, { rate = 20 })

    local function parentOf(e)
        local best
        for _, o in ipairs(recent) do
            if o ~= e and o.dim == e.dim and o.at <= e.at and e.at - o.at <= CHAIN_MS then
                local d = getDistanceBetweenPoints3D(e.x, e.y, e.z, o.x, o.y, o.z)
                if d <= CHAIN_M and (not best or o.at > best.at) then
                    best = o
                end
            end
        end
        return best
    end

    -- v just exploded (onVehicleExplode). cb(cause, fields) after WAIT_MS: cause for server/ghosts.lua
    -- ({ by, weapon, chainId, chainUname }) and fields for the vehicle.exploded log line.
    local function exploded(v, vid, uname, cb)
        local now = getTickCount()
        for n = #recent, 1, -1 do
            if now - recent[n].at > CHAIN_MS * 3 then
                table.remove(recent, n)
            end
        end
        local x, y, z = getElementPosition(v)
        local e = { v = v, vid = vid, uname = uname, x = x, y = y, z = z, dim = getElementDimension(v), at = now }
        recent[#recent + 1] = e
        setTimer(function()
            local r = reports[v]
            reports[v] = nil
            local parent = parentOf(e)
            local byBlast = not r or not r.weapon or r.weapon == HIT_EXPLOSION or r.weapon == HIT_FIRE
            local chain = parent and byBlast and parent or nil
            local inherited = chain and chain.cause or {}
            local own = not (chain and inherited.by) and r or nil -- a chain's report names a syncer, not the culprit
            local cause = {
                by = own and own.name or inherited.by,
                player = own and own.player or inherited.player,
                weapon = own and own.weapon or inherited.weapon,
                chainId = chain and chain.vid or nil,
                chainUname = chain and chain.uname or nil,
            }
            e.cause = cause
            local fields = {
                weapon = cause.weapon,
                chain_vehicle_id = cause.chainId,
                chain_uname = cause.chainUname,
                reported = r and (r.syncer and "syncer" or "other") or "none",
            }
            if isElement(cause.player) then
                fields.attacker = cause.player
            else
                fields.attacker_name = cause.by
            end
            cb(cause, fields)
        end, WAIT_MS, 1)
    end

    addEventHandler("onElementDestroy", root, function()
        reports[source] = nil
    end)

    return { exploded = exploded }
end
