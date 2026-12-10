-- Player view (/replay show, server/session.lua): while a player watches a replay of their own character, they and the
-- vehicle they sit in (driving or as a passenger) are out of the game, and for a grace after it they can get away
-- from anyone waiting for them. Everything comes back when it ends (stop, death, quit, resource stop).
--
-- Held (while watching):
-- - character: frozen, and auth's "auth.reauthProtection" element data set to true. That flag is what the game
--   already honours for a player who must not be harmed or do harm: weapons applies no hit report to or from them
--   (shots, falls, fire, drowning, explosions all go through it), character gives no wound, death, knockout, toxic or
--   stat change and skips their survival tick (no hunger, thirst or bleeding), and a quit is no combat-log death. auth
--   only clears the table its older version left behind, so the `true` set here is ours to clear.
-- - vehicle: the vehicles resource holds it (vehicles/server/replayhold.lua: stopped, frozen, damage-proof, no fuel
--   burnt; a ground vehicle's engine off, an aircraft in the air held where it is with its engine on).
-- - both carry "replay.shield" (broadcast, deny): "held" on the player, the player on their vehicle. client/shield.lua
--   ghosts them on every client (see-through, no collision with other players, peds and vehicles), the vehicles
--   resource drops every request on a shielded vehicle by anyone but its viewer and every request of a held player,
--   items reaches no shielded player (give, cuffs, disarm, treatment) and lets a held one touch nothing; nobody gets
--   into the vehicle and the viewer neither gets out nor in anywhere (onVehicleStartEnter / StartExit here).
-- Grace (*grace_s seconds once the replay ends, counted from when the vehicle can move: an aircraft first gets the
-- handoff's spin-up hold): unfrozen, still damage-proof, still ghosted, "replay.shield" = "grace", nobody can act on
-- them; the viewer can drive, run or fly off. It ends early when the viewer fires a weapon or hits anyone (their shots
-- did no harm anyway, the protection flag stops them), gets into a vehicle (any: the grace covers the getaway in what
-- they sat in, not a new one), or dies. Getting out of the held vehicle ends the vehicle's part at once: an empty
-- ghost would be an obstacle no one can move. A quit or a resource stop ends everything at once.
return function(ctx)
    local log, lang = ctx.log, ctx.lang
    local M = {}

    local PROTECT = "auth.reauthProtection"
    local SHIELD = "replay.shield"
    local GUARD_MS = 1000
    local players = {} -- player -> { state = "held"|"grace", frozen, protection, vehicle, timer }
    local vehicles = {} -- vehicle -> { viewers = { [player] = true }, held = bool }
    local guard = false

    local function running(name)
        local res = getResourceFromName(name)
        return res and getResourceState(res) == "running"
    end

    local function staffFrozen(player)
        return running("staff") and exports.staff:isFrozen(player) == true
    end

    local function vehicleId(v)
        return isElement(v) and running("vehicles") and tonumber(exports.vehicles:getVehicleDbId(v)) or nil
    end

    local function graceMs()
        return math.max(0, tonumber(ctx.setting("grace_s", 15)) or 15) * 1000
    end

    local function tell(player, text)
        if isElement(player) then
            outputChatBox(text, player, 255, 255, 0, true)
        end
    end

    -- ---------------------------------------------------------------------------------------------------- vehicle
    local function holdVehicle(v, player)
        local hv = vehicles[v]
        if not hv then
            hv = { viewers = {}, held = true }
            vehicles[v] = hv
            if running("vehicles") then
                exports.vehicles:holdVehicleForReplay(v)
            end
            setElementData(v, SHIELD, player, "broadcast", "deny")
        end
        hv.viewers[player] = true
    end

    -- the vehicle moves again; returns the ms it stays frozen (an aircraft's spin-up), nil while another viewer
    -- still watches from it
    local function releaseVehicle(v, player, quitter)
        local hv = vehicles[v]
        if not hv or not hv.held then
            return 0
        end
        for other in pairs(hv.viewers) do
            if other ~= player and players[other] and players[other].state == "held" then
                return nil
            end
        end
        hv.held = false
        local delay = isElement(v) and running("vehicles") and exports.vehicles:releaseVehicleFromReplay(v, quitter)
        return tonumber(delay) or 0
    end

    -- the vehicle's shield and damage-proofing end (its last viewer's grace is over, or they left it)
    local function unshieldVehicle(v, player)
        local hv = vehicles[v]
        if not hv then
            return
        end
        hv.viewers[player] = nil
        if next(hv.viewers) then
            setElementData(v, SHIELD, next(hv.viewers), "broadcast", "deny")
            return
        end
        vehicles[v] = nil
        if isElement(v) then
            if running("vehicles") then
                exports.vehicles:endVehicleReplayProof(v)
            end
            removeElementData(v, SHIELD)
        end
    end

    -- ---------------------------------------------------------------------------------------------------- player
    local function guardTick()
        if not next(players) then
            if isTimer(guard) then
                killTimer(guard)
            end
            guard = false
            return
        end
        for player, h in pairs(players) do
            if h.state == "held" and isElement(player) and not isElementFrozen(player) then
                setElementFrozen(player, true)
            end
        end
        -- something else let a held vehicle go (the wheel freeze, staff /veh freeze, a carmour weld): back again
        for v, hv in pairs(vehicles) do
            if hv.held and isElement(v) then
                if not isElementFrozen(v) then
                    setElementVelocity(v, 0, 0, 0)
                    setElementFrozen(v, true)
                end
                if not isVehicleDamageProof(v) then
                    setVehicleDamageProof(v, true)
                end
            end
        end
    end

    -- the end of everything for this player (grace over, quit, resource stop); reason for the log and the message
    local function finish(player, reason, silent)
        local h = players[player]
        if not h then
            return
        end
        players[player] = nil
        if isTimer(h.timer) then
            killTimer(h.timer)
        end
        local v = h.vehicle
        if v then
            if h.state == "held" then
                releaseVehicle(v, player, reason == "quit" and player or nil)
            end
            unshieldVehicle(v, player)
        end
        if isElement(player) then
            setElementData(player, PROTECT, h.protection or false, "broadcast", "deny")
            removeElementData(player, SHIELD)
            if h.state == "held" then
                setElementFrozen(player, h.frozen or staffFrozen(player))
            end
            if not silent then
                if reason == "expired" then
                    tell(player, lang.textFor(player, " >  Your replay protection has ended."))
                elseif reason == "attacked" then
                    tell(player, lang.textFor(player, " >  Your replay protection ended: you attacked."))
                elseif reason == "vehicle" then
                    tell(player, lang.textFor(player, " >  Your replay protection ended: you got into a vehicle."))
                end
            end
        end
        log.event("replay.protectionEnded", {
            player = isElement(player) and player or nil,
            vehicle_id = vehicleId(v),
            stage = h.state,
            reason = reason,
        })
    end

    function M.isHeld(player)
        return players[player] ~= nil and players[player].state == "held"
    end

    function M.hold(player)
        if players[player] or not isElement(player) then
            return
        end
        local h = { state = "held", frozen = isElementFrozen(player), protection = getElementData(player, PROTECT) }
        players[player] = h
        setElementData(player, PROTECT, true, "broadcast", "deny")
        setElementData(player, SHIELD, "held", "broadcast", "deny")
        local v = getPedOccupiedVehicle(player)
        if v then
            h.vehicle = v
            holdVehicle(v, player)
        else
            setElementVelocity(player, 0, 0, 0)
        end
        setElementFrozen(player, true)
        if not guard then
            guard = setTimer(guardTick, GUARD_MS, 0)
        end
        log.event("replay.viewerHeld", { player = player, vehicle_id = vehicleId(v) })
    end

    -- the replay is over: quit ends everything now, anything else starts the grace
    function M.release(player, quit)
        local h = players[player]
        if not h or h.state ~= "held" then
            return
        end
        if quit then
            return finish(player, "quit", true)
        end
        if isElement(player) and isPedDead(player) then
            return finish(player, "died", true)
        end
        h.state = "grace"
        local delay = 0
        if h.vehicle then
            delay = releaseVehicle(h.vehicle, player, nil) or 0
        end
        if isElement(player) then
            setElementFrozen(player, h.frozen or staffFrozen(player))
            setElementData(player, SHIELD, "grace", "broadcast", "deny")
        end
        local ms = graceMs() + delay
        if ms <= 0 then
            return finish(player, "expired", true)
        end
        h.timer = setTimer(finish, ms, 1, player, "expired")
        local seconds = math.ceil(ms / 1000)
        triggerClientEvent(player, "replayGraceStarted", player, seconds)
        tell(
            player,
            lang.formatFor(
                player,
                " >  You are protected for %d seconds: nobody can hurt you or touch you or your vehicle. Attacking"
                    .. " anyone or getting into a vehicle ends it.",
                seconds
            )
        )
        log.event("replay.graceStarted", {
            player = player,
            vehicle_id = vehicleId(h.vehicle),
            seconds = seconds,
            spin_up_ms = delay > 0 and delay or nil,
        })
    end

    -- no grace: the replay never played (it failed to load) or the character went away; everything ends now
    function M.drop(player, reason)
        finish(player, reason or "dropped", true)
    end

    -- resource stop: no timers will run, so everything ends now
    function M.releaseAll()
        for player in pairs(players) do
            finish(player, "resource stopped", true)
        end
    end

    -- a grace ends early on an attack
    local function attacked(player)
        local h = players[player]
        if h and h.state == "grace" then
            finish(player, "attacked")
        end
    end

    addEventHandler("onPlayerWeaponFire", root, function()
        attacked(source)
    end)

    -- weapons' hit report (from the victim's client): attacker is a player or a vehicle
    addEventHandler("weaponHitReported", root, function(attacker)
        if not isElement(attacker) then
            return
        end
        if getElementType(attacker) == "vehicle" then
            attacker = getVehicleController(attacker)
        end
        if attacker and attacker ~= source then
            attacked(attacker)
        end
    end)

    addEventHandler("onPlayerWasted", root, function()
        if players[source] and players[source].state == "grace" then
            finish(source, "died", true)
        end
    end)

    addEventHandler("onPlayerQuit", root, function()
        if players[source] then
            finish(source, "quit", true)
        end
    end)

    -- nobody gets into a shielded vehicle (no jacking either); a held viewer gets into nothing; a viewer in their
    -- grace may, and that ends the grace
    addEventHandler("onVehicleStartEnter", root, function(player)
        if vehicles[source] then
            return cancelEvent()
        end
        local h = players[player]
        if h and h.state == "held" then
            return cancelEvent()
        end
        if h then
            finish(player, "vehicle")
        end
    end)

    addEventHandler("onVehicleStartExit", root, function(player)
        if players[player] and players[player].state == "held" then
            cancelEvent()
        end
    end)

    -- out of the vehicle during the grace: the vehicle's part ends (an empty ghost would block the road)
    addEventHandler("onVehicleExit", root, function(player)
        local h = players[player]
        if h and h.vehicle == source and h.state == "grace" then
            h.vehicle = nil
            unshieldVehicle(source, player)
        end
    end)

    return M
end
