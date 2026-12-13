-- Duty, teleports, spectate, name tags and the account-level commands (profile, players, adminlist, setadmin,
-- setmotd, acmds, restart). Upstream: admin/admin.pwn (duty, acmds, adminlist), level2.pwn (goto/get/gotopos,
-- setmotd), level3.pwn (spec/free), level4.pwn (setadmin, players), spectate.pwn, name-tags.pwn.
-- Deviation: upstream duty logs the character out of the world; here the character stays loaded and the duty
-- flag freezes its stats and makes it immune to all damage (character and weapons check staff.duty) until
-- character exposes a suspend/resume export.
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local geom = assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))()
return function(ctx)
    local db, logic, state = ctx.db, ctx.logic, ctx.state
    local M = {}

    local function needsDuty(p, lvl)
        if state.duty[p] or lvl >= logic.MAX_LEVEL then
            return false
        end
        ctx.say(p, " >  You must be on duty (/duty) to do that.")
        return true
    end

    local function setNametags(p, flag)
        state.nametags[p] = flag or nil
        if isElement(p) then
            triggerClientEvent(p, "nametagsChanged", p, flag == true)
        end
    end

    -- luacheck: read globals getTime
    local function setDutyWeather(p, onDuty)
        -- a weather the player was given in the /weather window outranks the duty sky
        local own = exports.world:getPlayerWeather(p)
        local hour, minute = getTime()
        triggerClientEvent(
            p,
            "dutyWeatherChanged",
            resourceRoot,
            own or (onDuty and 0 or exports.world:getWeather()),
            onDuty == true,
            hour,
            minute
        )
    end

    -- Duty staff get clear Los Santos weather locally. Keep it in place when the shared world weather rolls.
    addEventHandler("weatherChanged", root, function()
        -- Global weather also reaches spectators. Reapply the target's next report.
        for _, s in pairs(state.spectating) do
            s.viewWeather = nil
        end
        for p in pairs(state.duty) do
            if isElement(p) then
                setDutyWeather(p, true)
            end
        end
    end)

    -- the server side of going on duty; what the client shows for it is sent by sendDutyView
    local function dutyState(p)
        local skin = getElementModel(p)
        state.duty[p] = { skin = skin }
        setElementData(p, "staff.duty", true, "broadcast", "deny")
        setElementModel(p, logic.dutySkin(exports.items:isFemaleSkin(skin)))
        state.nametags[p] = true
        triggerEvent("staffAccessChanged", p)
    end

    local function sendDutyView(p)
        setDutyWeather(p, true)
        setNametags(p, true)
        ctx.ghosts.sendTo(p)
        ctx.esp.sendTo(p)
    end

    local function dutyOn(p)
        dutyState(p)
        sendDutyView(p)
        ctx.say(
            p,
            " >  You are now on duty: full health, immune to all damage, stats frozen, name tags, city lights on,"
                .. " clear sky at noon."
        )
        ctx.msgStaff(1, " >  %s went on duty", getPlayerName(p))
        log.event("staff.dutyChanged", { player = p, on = true })
        ctx.log(p, "duty_on")
    end

    local function dutyOff(p, silent)
        local d = state.duty[p]
        state.duty[p] = nil
        if not d or not isElement(p) then
            return
        end
        setElementData(p, "staff.duty", false, "broadcast", "deny")
        setDutyWeather(p, false)
        if getElementModel(p) == logic.DUTY_SKIN_MALE or getElementModel(p) == logic.DUTY_SKIN_FEMALE then
            setElementModel(p, d.skin)
        end
        setNametags(p, false)
        ctx.ghosts.hideFor(p)
        ctx.esp.sendTo(p)
        log.event("staff.dutyChanged", { player = p, on = false, silent = silent == true })
        if not silent then
            -- silent is the player leaving or this resource stopping: nobody to tell what changed
            triggerEvent("staffAccessChanged", p)
            ctx.say(p, " >  You are off duty.")
            ctx.msgStaff(1, " >  %s went off duty", getPlayerName(p))
            ctx.log(p, "duty_off")
        end
    end

    ctx.command({
        name = "duty",
        level = 2,
        playerOnly = true,
        usage = "/duty",
        help = "Toggle staff duty (immune to all damage, stats frozen, name tags, city lights, duty skin)",
        needsDb = false,
        fn = function(p)
            if state.spectating[p] then
                return ctx.say(p, " >  You cannot do that while spectating.")
            end
            if state.duty[p] then
                dutyOff(p)
            else
                dutyOn(p)
            end
        end,
    })

    -- Takes `who` out of their vehicle. A pilot's aircraft in flight stays frozen where it is rather than falling:
    -- /takeback seats them again and the vehicles resource lets it go once the engine is up.
    local function vacate(who, veh)
        if getVehicleOccupant(veh) == who then
            exports.vehicles:holdAirborneVehicle(veh)
        end
        removePedFromVehicle(who)
    end

    local function teleport(who, toX, toY, toZ, interior, dimension, onFoot)
        local veh = getPedOccupiedVehicle(who)
        ctx.teleportGrace(who)
        setElementInterior(who, interior or 0)
        setElementDimension(who, dimension or 0)
        if veh and getVehicleOccupant(veh) == who and not onFoot then
            setElementInterior(veh, interior or 0)
            setElementDimension(veh, dimension or 0)
            setElementPosition(veh, toX, toY, toZ)
        else
            if veh then
                vacate(who, veh)
            end
            setElementPosition(who, toX, toY, toZ)
        end
    end

    local function seatInto(who, veh, seat)
        ctx.teleportGrace(who)
        local own = getPedOccupiedVehicle(who)
        if own then
            vacate(who, own)
        end
        setElementInterior(who, getElementInterior(veh))
        setElementDimension(who, getElementDimension(veh))
        warpPedIntoVehicle(who, veh, seat)
    end

    -- Where each teleport (/goto, /get, /gotopos) took someone from, newest last, per staff member.
    local history = {}
    local HISTORY_MAX = 20

    local function remember(staff, who)
        local veh = getPedOccupiedVehicle(who)
        local at = (veh and getVehicleOccupant(veh) == who) and veh or who
        local x, y, z = getElementPosition(at)
        local list = history[staff] or {}
        history[staff] = list
        local interior, dimension = getElementInterior(who), getElementDimension(who)
        local seat = veh and getPedOccupiedVehicleSeat(who)
        list[#list + 1] =
            { who = who, x = x, y = y, z = z, interior = interior, dimension = dimension, veh = veh, seat = seat }
        if #list > HISTORY_MAX then
            table.remove(list, 1)
        end
    end

    -- Asks `p` whether the vehicle goes along when `who` is driving; fn(withVehicle) runs at once with false for
    -- anyone else (nothing to take along, so a free seat in the destination vehicle may be used).
    local function askVehicle(p, who, fn)
        local veh = getPedOccupiedVehicle(who)
        if not (veh and getVehicleOccupant(veh) == who) then
            return fn(false)
        end
        local body = "You are driving. Take your vehicle along?"
        if who ~= p then
            body = string.format("%s is driving. Teleport the vehicle along?", getPlayerName(who))
        end
        ctx.openDialog(p, "tp_vehicle", "msgbox", "Teleport", body, { "Vehicle", "On foot" }, function(ok)
            fn(ok)
        end)
    end

    -- Where someone brought next to a staff member in the air (flying on duty, a helicopter) lands instead of falling
    -- from there: the first surface (or water) under the spot, LIFT over it. The spot itself when it already has
    -- ground within NEAR metres under it, or when the server's world cannot tell (lib geom.lua: main world only).
    local GROUND_NEAR, GROUND_LIFT = 3, 1.0
    local function landingZ(x, y, z, interior, dimension)
        if interior ~= 0 or dimension ~= 0 or not geom.ready() or geom.below(x, y, z, 0.5, GROUND_NEAR) then
            return z
        end
        local hz = geom.below(x, y, z, 0.5, z + 100)
        local wz = geom.water(x, y)
        -- the surface even when it is a little above the spot: a swimming staff member is just under it, and the sea
        -- bed below would put the player 40 m down (Kaija, 2026-11-29)
        if wz and (not hz or wz > hz) then
            hz = wz
        end
        return hz and hz + GROUND_LIFT or z
    end

    local function teleportToPlayer(who, target, withVehicle, land)
        local x, y, z = getElementPosition(target)
        local _, _, rz = getElementRotation(target)
        local rad = math.rad(rz)
        local tx, ty = x - math.sin(rad) * 1.5, y + math.cos(rad) * 1.5
        local interior, dimension = getElementInterior(target), getElementDimension(target)
        local tz = z + 0.5
        if land then
            tz = landingZ(tx, ty, tz, interior, dimension)
        end
        teleport(who, tx, ty, tz, interior, dimension, not withVehicle)
        local veh = getPedOccupiedVehicle(who)
        local moved = (withVehicle and veh and getVehicleOccupant(veh) == who) and veh or who
        setElementVelocity(moved, 0, 0, 0)
    end

    -- First empty seat of a vehicle (the driver's seat counts only when nobody is in it), or nil.
    local function freeSeat(veh)
        if not veh then
            return nil
        end
        for seat = 0, getVehicleMaxPassengers(veh) do
            if not getVehicleOccupant(veh, seat) then
                return seat
            end
        end
        return nil
    end

    ctx.command({
        name = "goto",
        level = 2,
        playerOnly = true,
        usage = "/goto <player>",
        help = "Teleport to a player (on duty)",
        needsDb = false,
        duty = { exemptFrom = logic.MAX_LEVEL },
        fn = function(p, args, lvl)
            if needsDuty(p, lvl) then
                return
            end
            local target = args[1] and ctx.findPlayer(p, args[1])
            if not target then
                return args[1] == nil and ctx.say(p, " >  Usage: /goto <player>")
            end
            askVehicle(p, p, function(withVehicle)
                if not isElement(p) or not isElement(target) then
                    return
                end
                remember(p, p)
                local veh = getPedOccupiedVehicle(target)
                local seat = freeSeat(veh)
                if seat and not withVehicle then
                    seatInto(p, veh, seat)
                else
                    teleportToPlayer(p, target, withVehicle)
                end
                ctx.say(p, " >  You have teleported to %s", getPlayerName(target))
                ctx.sayLang(target, "staff.duty.teleportedToYou", getPlayerName(p))
                ctx.log(p, "goto", getPlayerName(target), ctx.accountId(target))
            end)
        end,
    })

    ctx.command({
        name = "get",
        aliases = { "bring" },
        level = 2,
        playerOnly = true,
        usage = "/get (or /bring) <player>",
        help = "Teleport a player to you (on duty)",
        needsDb = false,
        duty = { exemptFrom = logic.MAX_LEVEL },
        fn = function(p, args, lvl)
            if needsDuty(p, lvl) then
                return
            end
            local target = args[1] and ctx.target(p, args[1], false)
            if not target then
                return args[1] == nil and ctx.say(p, " >  Usage: /get <player>")
            end
            askVehicle(p, target, function(withVehicle)
                if not isElement(p) or not isElement(target) then
                    return
                end
                remember(p, target)
                local veh = getPedOccupiedVehicle(p)
                local seat = freeSeat(veh)
                if seat and not withVehicle then
                    seatInto(target, veh, seat)
                else
                    teleportToPlayer(target, p, withVehicle, true)
                end
                ctx.say(p, " >  You have teleported %s", getPlayerName(target))
                ctx.sayLang(target, "staff.duty.teleportedYou", getPlayerName(p))
                ctx.log(p, "get", getPlayerName(target), ctx.accountId(target))
            end)
        end,
    })

    ctx.command({
        name = "takeback",
        level = 2,
        playerOnly = true,
        usage = "/takeback [player]",
        help = "Undo your last /goto, /get or /gotopos (or the last one for that player): back to where they were",
        needsDb = false,
        duty = { exemptFrom = logic.MAX_LEVEL },
        fn = function(p, args, lvl)
            if needsDuty(p, lvl) then
                return
            end
            local list = history[p] or {}
            local want = args[1] and ctx.findPlayer(p, args[1])
            if args[1] and not want then
                return
            end
            local idx
            for i = #list, 1, -1 do
                if isElement(list[i].who) and (not want or list[i].who == want) then
                    idx = i
                    break
                end
            end
            if not idx then
                return ctx.say(p, " >  Nothing to take back.")
            end
            local e = table.remove(list, idx)
            if e.veh and e.seat and isElement(e.veh) and not getVehicleOccupant(e.veh, e.seat) then
                seatInto(e.who, e.veh, e.seat)
            else
                teleport(e.who, e.x, e.y, e.z, e.interior, e.dimension)
            end
            local fmt = e.who == p and " >  You are back where you were." or " >  %s is back where they were."
            ctx.say(p, fmt, getPlayerName(e.who))
            if e.who ~= p then
                ctx.say(e.who, " >  %s took you back.", ctx.name(p))
            end
            ctx.log(p, "takeback", getPlayerName(e.who), ctx.accountId(e.who))
        end,
    })

    ctx.command({
        name = "gotopos",
        level = 2,
        playerOnly = true,
        usage = "/gotopos <x> <y> <z>",
        help = "Teleport to coordinates (with or without commas)",
        needsDb = false,
        duty = { exemptFrom = logic.MAX_LEVEL },
        fn = function(p, args, lvl)
            if needsDuty(p, lvl) then
                return
            end
            local nums = {}
            for _, w in ipairs(args) do
                for n in w:gmatch("[-+]?%d+%.?%d*") do
                    nums[#nums + 1] = tonumber(n)
                end
            end
            if #nums < 3 then
                return ctx.say(p, " >  Usage: /gotopos <x> <y> <z>")
            end
            askVehicle(p, p, function(withVehicle)
                if not isElement(p) then
                    return
                end
                remember(p, p)
                teleport(p, nums[1], nums[2], nums[3], getElementInterior(p), getElementDimension(p), not withVehicle)
                ctx.say(p, " >  Teleported to %.1f, %.1f, %.1f", nums[1], nums[2], nums[3])
                ctx.log(p, "gotopos", nil, nil, string.format("%.1f, %.1f, %.1f", nums[1], nums[2], nums[3]))
            end)
        end,
    })

    -- /tp: named places (landmarks, game spots, places staff saved; server/places.lua) or coordinates
    local function coords(place)
        return string.format("%.1f, %.1f, %.1f", place.x, place.y, place.z)
    end

    local function goToPlace(p, place)
        askVehicle(p, p, function(withVehicle)
            if not isElement(p) then
                return
            end
            remember(p, p)
            teleport(p, place.x, place.y, place.z, place.interior, place.dimension, not withVehicle)
            ctx.say(p, " >  Teleported to %s", place.name)
            ctx.log(p, "tp", nil, nil, place.name .. " (" .. coords(place) .. ")")
        end)
    end

    local openPlaces

    -- a saved place goes by its creator or a level 4+ staff member
    local function deletePlace(p, place, lvl)
        if place.source ~= "saved" then
            return ctx.say(p, " >  %s is not a saved place.", place.name)
        end
        if place.created_by ~= ctx.accountId(p) and lvl < 4 then
            return ctx.say(p, " >  Only its creator or level 4 and above can delete %s.", place.name)
        end
        ctx.places.delete(place, function(ok)
            if not ok then
                return ctx.say(p, " >  Could not delete %s.", place.name)
            end
            ctx.say(p, " >  Deleted the saved place %s.", place.name)
            ctx.log(p, "tpdel", nil, nil, place.name .. " (" .. coords(place) .. ")")
            if isElement(p) then
                openPlaces(p, "")
            end
        end)
    end

    function openPlaces(p, query)
        ctx.openList(p, "tp", "Teleport", ctx.places.rows(), { "Go", "Close" }, function(rowId, actionId)
            local lvl = ctx.level(p)
            local place = ctx.places.byKey(rowId)
            if not place or needsDuty(p, lvl) then
                return
            end
            if actionId == "del" then
                return deletePlace(p, place, lvl)
            end
            ctx.closeList(p)
            goToPlace(p, place)
        end, nil, { filter = query or "" })
    end

    ctx.command({
        name = "tp",
        level = 2,
        playerOnly = true,
        usage = "/tp [place | x y z | save <name> | del <name>]",
        help = "Teleport to a named place (a list without arguments) or coordinates; save and delete places (on duty)",
        needsDb = false,
        duty = { exemptFrom = logic.MAX_LEVEL },
        fn = function(p, args, lvl)
            if needsDuty(p, lvl) then
                return
            end
            if #args == 0 then
                return openPlaces(p, "")
            end
            local rest = table.concat(args, " ", 2)
            if args[1]:lower() == "save" then
                if not state.ready then
                    return ctx.say(p, " >  The database is unavailable; try again shortly.")
                end
                return ctx.places.save(p, rest, function(ok, result)
                    if not isElement(p) then
                        return
                    end
                    if not ok then
                        local why = {
                            BAD_NAME = "Give a name of up to 32 characters that is not a number.",
                            TAKEN = "A place with that name exists already.",
                        }
                        return ctx.say(p, " >  Could not save: %s", why[result] or "database error.")
                    end
                    ctx.say(p, " >  Saved %s at %s.", result.name, coords(result))
                    ctx.log(p, "tpsave", nil, nil, result.name .. " (" .. coords(result) .. ")")
                end)
            end
            if args[1]:lower() == "del" then
                local place, code = ctx.places.find(rest)
                if not place then
                    return ctx.say(p, " >  %s saved place '%s'.", code == "AMBIGUOUS" and "More than one" or "No", rest)
                end
                return deletePlace(p, place, lvl)
            end
            local query = table.concat(args, " ")
            if not query:find("[^%d%s,%.%-%+]") then
                local nums = {}
                for n in query:gmatch("[-+]?%d+%.?%d*") do
                    nums[#nums + 1] = tonumber(n)
                end
                if #nums < 3 then
                    return ctx.say(p, " >  Usage: /tp <x> <y> <z>")
                end
                return goToPlace(p, {
                    name = string.format("%.1f, %.1f, %.1f", nums[1], nums[2], nums[3]),
                    x = nums[1],
                    y = nums[2],
                    z = nums[3],
                    interior = getElementInterior(p),
                    dimension = getElementDimension(p),
                })
            end
            local place, code = ctx.places.find(query)
            if place then
                return goToPlace(p, place)
            end
            ctx.say(p, " >  %s place matches '%s'.", code == "AMBIGUOUS" and "More than one" or "No", query)
            openPlaces(p, query)
        end,
    })

    -- Players whose staff client script runs: filled by its start request (staffStateRequested), emptied on quit.
    -- A player still downloading (just joined, or every client during a staff restart) and a client whose script
    -- stops with this resource get no spectate events: MTA would log "event is not added clientside".
    local clientReady = setmetatable({}, { __mode = "k" })
    local function toClient(p, name, ...)
        if clientReady[p] and getResourceState(getThisResource()) == "running" then
            triggerClientEvent(p, name, ...)
        end
    end

    -- the staff member parked frozen and invisible where they stood, in the target's world, camera on the target
    local function park(p, target)
        setElementFrozen(p, true)
        setElementAlpha(p, 0)
        setElementCollisionsEnabled(p, false)
        setElementDimension(p, getElementDimension(target))
        setElementInterior(p, getElementInterior(target))
        setCameraTarget(p, target)
    end

    -- Spectate: camera on the target, the staff member parked frozen and invisible where they stood. `quiet` leaves
    -- out the client's banner (a restart handoff: the client asks for it once its staff script runs).
    local function spectate(p, target, quiet)
        local s = state.spectating[p]
        if not s then
            local x, y, z = getElementPosition(p)
            s = { x = x, y = y, z = z, interior = getElementInterior(p), dimension = getElementDimension(p) }
            state.spectating[p] = s
            state.nametags[p] = true
            if not quiet then
                setNametags(p, true)
            end
        end
        s.viewFocus = nil
        s.target = target
        s.viewKeys, s.viewInventory, s.viewWeather, s.viewStats = nil, nil, nil, nil
        park(p, target)
        if not quiet then
            toClient(p, "spectateChanged", p, target)
        end
        toClient(target, "spectateViewRequested", resourceRoot)
        ctx.util.log("staff", "info", "%s watches %s", getPlayerName(p), getPlayerName(target))
    end

    local function stopSpectating(p, silent)
        local s = state.spectating[p]
        state.spectating[p] = nil
        if not s or not isElement(p) then
            return
        end
        setCameraTarget(p, p)
        setElementInterior(p, s.interior)
        setElementDimension(p, s.dimension)
        setElementPosition(p, s.x, s.y, s.z)
        setElementFrozen(p, false)
        setElementAlpha(p, 255)
        setElementCollisionsEnabled(p, true)
        toClient(p, "spectateChanged", p, false)
        setDutyWeather(p, state.duty[p])
        if not state.duty[p] then
            setNametags(p, false)
        end
        if not silent then
            ctx.say(p, " >  Spectate ended.")
        end
    end
    M.stopSpectating = stopSpectating

    local function cycle(p, dir)
        local s = state.spectating[p]
        if not s then
            return
        end
        local list = {}
        for _, o in ipairs(getElementsByType("player")) do
            if o ~= p and not state.spectating[o] then
                list[#list + 1] = o
            end
        end
        if #list == 0 then
            return ctx.say(p, " >  Nobody else to watch.")
        end
        local idx = 1
        for i, o in ipairs(list) do
            if o == s.target then
                idx = i
            end
        end
        idx = ((idx - 1 + dir) % #list) + 1
        spectate(p, list[idx])
        ctx.say(p, " >  Now watching %s", getPlayerName(list[idx]))
    end

    ctx.command({
        name = "spec",
        level = 2,
        playerOnly = true,
        usage = "/spec <player|next|prev|off>",
        help = "Spectate a player (left/right arrows cycle, /free or /spec off to stop)",
        needsDb = false,
        fn = function(p, args, lvl)
            local word = (args[1] or ""):lower()
            if word == "off" then
                return stopSpectating(p)
            end
            if word == "next" or word == "prev" then
                return cycle(p, word == "next" and 1 or -1)
            end
            if needsDuty(p, lvl) then
                return
            end
            local target = args[1] and ctx.findPlayer(p, args[1])
            if not target then
                return args[1] == nil and ctx.say(p, " >  Usage: /spec <player|next|prev|off>")
            end
            if target == p then
                return ctx.say(p, " >  You cannot spectate yourself.")
            end
            spectate(p, target)
            ctx.say(p, " >  Spectating %s. Arrow keys switch player, /free returns you.", getPlayerName(target))
            ctx.log(p, "spec", getPlayerName(target), ctx.accountId(target))
        end,
    })

    ctx.command({
        name = "free",
        level = 2,
        playerOnly = true,
        usage = "/free",
        help = "Stop spectating",
        needsDb = false,
        fn = function(p)
            if not state.spectating[p] then
                return ctx.say(p, " >  You are not spectating.")
            end
            stopSpectating(p)
        end,
    })

    ctx.net.handler("spectateRequested", function(player, dir)
        if state.spectating[player] then
            cycle(player, dir == "prev" and -1 or 1)
        end
    end, { rate = 5 })

    local focusByPlayer = setmetatable({}, { __mode = "k" })
    local function rememberFocus(player, focused)
        if type(focused) == "boolean" then
            focusByPlayer[player] = focused
        end
    end
    ctx.net.handler("spectateFocusReported", rememberFocus)

    -- another resource's export, or nil when it is not running or fails (a restart)
    local function exportOf(resource, fn, ...)
        local res = getResourceFromName(resource)
        if not res or getResourceState(res) ~= "running" then
            return nil
        end
        local ok, a, b = pcall(call, res, fn, ...)
        if ok then
            return a, b
        end
        return nil
    end

    local function whole(n)
        return math.floor((tonumber(n) or 0) + 0.5)
    end

    local function hundredths(n)
        return math.floor((tonumber(n) or 0) * 100 + 0.5) / 100
    end

    -- The watched player's own HUD values, for the watcher's HUD strip (hud setSpectateStats), as the server holds
    -- them: hp, food, thirst, toxic (0..100, whole), bleeding and combat (the combat-log window is open), the held
    -- item's uname with its rounds (mag, reserve), and while a mask is worn or gas is about the protection (0..1:
    -- the mask, the openness of the place as toxic's exposure measures it and the Poison Resistance skill, as the
    -- toxic client reckons it) and gas (0..1, the gas inside where they breathe). Breath is the target's client's
    -- alone and is left out. false without a character.
    local function spectateStats(target)
        local st = exportOf("character", "getStats", target)
        if type(st) ~= "table" then
            return false
        end
        local out = {
            hp = whole(st.hp),
            food = whole(st.food),
            thirst = whole(st.thirst),
            toxic = whole(exportOf("character", "getToxic", target)),
            bleeding = (tonumber(st.bleed) or 0) > 0,
            combat = (tonumber(exportOf("character", "getCombatWindow", target)) or 0) > 0,
        }
        local held = exportOf("items", "getHeld", target, true)
        if type(held) == "table" and type(held.uname) == "string" then
            local data = type(held.data) == "table" and held.data or {}
            out.held, out.mag, out.reserve = held.uname, tonumber(data.mag), tonumber(data.reserve)
        end
        local mask = tonumber(exportOf("items", "maskProtectionOf", target))
        local inside, openness = exportOf("toxic", "exposureOf", target)
        if mask or inside or exportOf("toxic", "cloudStatus") then
            local resistance = tonumber(exportOf("character", "getSkill", target, "PoisonResistance")) or 0
            local taken = (1 - (mask or 0)) * math.min(1, tonumber(openness) or 1) * (1 - 0.25 * resistance)
            out.protection, out.gas = hundredths(1 - taken), hundredths(inside)
        end
        return out
    end

    -- Poll once per watched player, even when several staff share a target. Each watcher also gets the target's
    -- HUD values (spectateStatsChanged), read once per target and sent only when they changed.
    setTimer(function()
        local requested, stats = {}, {}
        for watcher, s in pairs(state.spectating) do
            local focused = focusByPlayer[s.target]
            if focused ~= nil and focused ~= s.viewFocus then
                s.viewFocus = focused
                toClient(watcher, "spectateFocusChanged", resourceRoot, s.target, focused)
            end
            if isElement(s.target) and not requested[s.target] then
                requested[s.target] = true
                toClient(s.target, "spectateViewRequested", resourceRoot)
            end
            if isElement(s.target) then
                if stats[s.target] == nil then
                    local values = spectateStats(s.target)
                    stats[s.target] = { values = values, json = toJSON(values, true) }
                end
                local current = stats[s.target]
                if current.json ~= s.viewStats then
                    s.viewStats = current.json
                    toClient(watcher, "spectateStatsChanged", resourceRoot, s.target, current.values)
                end
            end
        end
    end, 400, 0)

    ctx.net.handler("spectateViewReported", function(player, keys, inventory, focused, weather)
        rememberFocus(player, focused)
        if type(keys) ~= "string" or #keys > 4096 or type(inventory) ~= "string" or #inventory > 8192 then
            return
        end
        if type(weather) ~= "number" or weather < 0 or weather > 255 or weather ~= math.floor(weather) then
            return
        end
        for watcher, s in pairs(state.spectating) do
            if
                s.target == player and (keys ~= s.viewKeys or inventory ~= s.viewInventory or weather ~= s.viewWeather)
            then
                s.viewKeys, s.viewInventory, s.viewWeather = keys, inventory, weather
                toClient(watcher, "spectateViewChanged", resourceRoot, player, keys, inventory, weather)
            end
        end
    end, { rate = 5 })

    -- when a watched player leaves, the watcher returns to where they stood
    addEventHandler("onPlayerQuit", root, function()
        clientReady[source] = nil
        for watcher, s in pairs(state.spectating) do
            if s.target == source then
                stopSpectating(watcher)
            end
        end
    end)

    -- A character restart respawns everyone (spawnPlayer, camera back on the player): a watcher is parked again.
    addEventHandler("characterSpawned", root, function()
        local s = state.spectating[source]
        if s and isElement(s.target) then
            park(source, s.target)
        end
    end)

    -- Restart handoff (this resource restarts with character, which every gameplay resource includes): the stop
    -- still takes everyone off duty and back from spectating, so a staff resource stopped for good leaves nobody
    -- immune or parked invisible, but first leaves both in the player's own element data, which outlives the
    -- resource; the start puts them back without a word and the client asks for its side (staffStateRequested).
    local HANDOFF_KEY, HANDOFF_TTL_S = "staff.handoff", 120

    function M.saveHandoff(p)
        local s = state.spectating[p]
        if state.duty[p] or s then
            local h = { at = getRealTime().timestamp, duty = state.duty[p] ~= nil, target = s and s.target or false }
            setElementData(p, HANDOFF_KEY, h, false)
        end
    end

    function M.takeHandoff(p)
        local h = getElementData(p, HANDOFF_KEY)
        if not h then
            return
        end
        removeElementData(p, HANDOFF_KEY)
        if type(h) ~= "table" or getRealTime().timestamp - (tonumber(h.at) or 0) > HANDOFF_TTL_S then
            return
        end
        if h.duty and not state.duty[p] then
            dutyState(p)
            log.event("staff.dutyChanged", { player = p, on = true, restored = true })
        end
        if isElement(h.target) and h.target ~= p then
            spectate(p, h.target, true)
        end
    end

    ctx.net.handler("staffStateRequested", function(player)
        clientReady[player] = true
        if state.duty[player] then
            sendDutyView(player)
        elseif state.nametags[player] then
            setNametags(player, true)
        end
        local s = state.spectating[player]
        if s and isElement(s.target) then
            s.viewKeys, s.viewInventory, s.viewWeather, s.viewStats = nil, nil, nil, nil
            toClient(player, "spectateChanged", player, s.target)
        end
    end, { rate = 1 })

    ctx.command({
        name = "nametags",
        level = 2,
        playerOnly = true,
        usage = "/nametags",
        help = "Toggle name tags over every player",
        needsDb = false,
        fn = function(p)
            setNametags(p, not state.nametags[p])
            ctx.say(p, " >  Name tags %s", state.nametags[p] and "on" or "off")
        end,
    })

    ctx.command({
        name = "profile",
        level = 2,
        usage = "/profile <name>",
        help = "Account details: level, registered, last login, warnings, active",
        fn = function(p, args)
            if not args[1] then
                return ctx.say(p, " >  Usage: /profile <name>")
            end
            local sql = "SELECT a.id, a.name, a.admin_level, a.active, a.warnings, a.muted,"
                .. " DATE_FORMAT(a.registered_at, '%Y-%m-%d') AS reg,"
                .. " DATE_FORMAT(a.last_login_at, '%Y-%m-%d %H:%i') AS last,"
                .. " (SELECT COUNT(*) FROM characters c WHERE c.account_id = a.id) AS lives,"
                .. " (SELECT COUNT(*) FROM characters c WHERE c.account_id = a.id AND c.alive = 1) AS alive,"
                .. " (SELECT COUNT(*) FROM reports r WHERE r.name = a.name AND r.active = 1) AS reports"
                .. " FROM accounts a WHERE a.name = ?"
            db.one(sql, { args[1] }, function(r, actor)
                if not r then
                    return ctx.say(actor, " >  The account '%s' does not exist.", args[1])
                end
                local lvl = tonumber(r.admin_level) or 0
                local head =
                    string.format(" >  #33CCFF%s#FFFF00 #%d, %s (level %d)", r.name, r.id, logic.levelName(lvl), lvl)
                ctx.say(actor, "%s, registered %s, last login %s", head, tostring(r.reg), tostring(r.last or "never"))
                local active = tonumber(r.active) == 1 and "active" or "#FF8080inactive#FFFF00"
                local muted = tonumber(r.muted) == 1 and "#FF8080muted#FFFF00" or "not muted"
                local lives, alive, reports = tonumber(r.lives) or 0, tonumber(r.alive) or 0, tonumber(r.reports) or 0
                local fmt = " >  %s, warnings %d, %s, characters %d (%d alive), open reports %d"
                ctx.say(actor, fmt, active, tonumber(r.warnings) or 0, muted, lives, alive, reports)
            end, p)
        end,
    })

    ctx.command({
        name = "players",
        level = 4,
        usage = "/players",
        help = "Everyone online with level, character id, zone and ping",
        needsDb = false,
        fn = function(p)
            local rows = {}
            for _, o in ipairs(getElementsByType("player")) do
                local lvl = ctx.level(o)
                local charId = exports.character:getCharacterId(o)
                local zone = exports.maps:getPlayerZone(o)
                local prefix = (lvl > 0 and ("[" .. lvl .. "] ") or "") .. getPlayerName(o)
                local flags = (state.duty[o] and "  duty" or "") .. (state.spectating[o] and "  spec" or "")
                local where = tostring(charId or "-") .. "  " .. tostring(zone or "-")
                local label = string.format("%s  char %s  %d ms%s", prefix, where, getPlayerPing(o), flags)
                rows[#rows + 1] = { id = getPlayerName(o), label = label }
            end
            ctx.openList(p, "players", "Players (" .. #rows .. ")", rows, { "Close", "Close" }, function()
                ctx.closeList(p)
            end)
        end,
    })

    ctx.command({
        name = "adminlist",
        level = 3,
        usage = "/adminlist",
        help = "Staff accounts by level (online ones marked)",
        fn = function(p)
            local sql = "SELECT name, admin_level FROM accounts WHERE admin_level > 0 ORDER BY admin_level DESC, name"
            db.query(sql, {}, function(rows, actor)
                local out = {}
                for _, r in ipairs(rows or {}) do
                    local lvl = tonumber(r.admin_level) or 0
                    local online = getPlayerFromName(r.name) and " >  " or "    "
                    local label = string.format("%s%s (%d-%s)", online, r.name, lvl, logic.levelName(lvl))
                    out[#out + 1] = { id = r.name, label = label }
                end
                if #out == 0 then
                    out[1] = { id = "none", label = "No staff accounts", empty = true }
                end
                local title = "Staff (" .. #(rows or {}) .. ")"
                ctx.openList(actor, "adminlist", title, out, { "Close", "Close" }, function()
                    ctx.closeList(actor)
                end)
            end, p)
        end,
    })

    ctx.command({
        name = "setadmin",
        level = 4,
        usage = "/setadmin <player|name> <level 0-5>",
        help = "Set an account's staff level (below your own)",
        fn = function(p, args, lvl)
            local newLevel = tonumber(args[2])
            if not args[1] or not newLevel then
                return ctx.say(p, " >  Usage: /setadmin <player|name> <level 0-5>")
            end
            local entry = ctx.findEntry(p, args[1])
            local function apply(name, accountId, targetLevel, online)
                local ok, code =
                    logic.canSetLevel(lvl, newLevel, targetLevel, online == p or name:lower() == ctx.name(p):lower())
                if not ok then
                    local msg = ({
                        SELF = "You cannot set your own level",
                        BAD_LEVEL = "Level must be a whole number 0-5",
                        TOO_HIGH = "That level is not below your own",
                    })[code]
                    return ctx.say(p, " >  %s.", msg)
                end
                local sql = "UPDATE accounts SET admin_level = ? WHERE id = ?"
                db.exec(sql, { newLevel, accountId }, function(ok2, actor)
                    if not ok2 then
                        return ctx.say(actor, " >  An error occurred.")
                    end
                    local levelName = logic.levelName(newLevel)
                    if isElement(online) then
                        exports.auth:setSessionAdminLevel(online, newLevel)
                        ctx.say(online, " >  %s made you a level %d %s", ctx.name(actor), newLevel, levelName)
                        if newLevel < 2 and state.duty[online] then
                            dutyOff(online) -- says staffAccessChanged itself
                        else
                            triggerEvent("staffAccessChanged", online)
                        end
                    end
                    ctx.say(actor, " >  You set %s to level %d (%s).", name, newLevel, levelName)
                    ctx.log(actor, "setadmin", name, accountId, tostring(newLevel))
                end, p)
            end
            if entry and ctx.accountId(entry.player) then
                return apply(entry.name, ctx.accountId(entry.player), ctx.level(entry.player), entry.player)
            end
            ctx.lookupAccount(args[1], function(row)
                if not row then
                    return ctx.say(p, " >  The account '%s' does not exist.", args[1])
                end
                apply(row.name, row.id, tonumber(row.admin_level) or 0, nil)
            end)
        end,
    })

    ctx.command({
        name = "setmotd",
        level = 2,
        usage = "/setmotd <message|off>",
        help = "Set the message shown to players on login",
        fn = function(p, args)
            local text = logic.tail(args, 1)
            if not text then
                local current = state.settings["server.motd"] ~= "" and state.settings["server.motd"] or "none"
                return ctx.say(p, " >  Usage: /setmotd <message|off> (currently: %s)", current)
            end
            if text:lower() == "off" then
                text = ""
            end
            state.settings["server.motd"] = text
            local sql = "INSERT INTO settings (skey, svalue) VALUES ('server.motd', ?)"
                .. " ON DUPLICATE KEY UPDATE svalue = VALUES(svalue)"
            db.exec(sql, { text:sub(1, 255) })
            ctx.msgAll(text == "" and " >  MOTD cleared" or " >  MOTD updated: #33CCFF%s", text)
            ctx.log(p, "setmotd", nil, nil, text:sub(1, 255))
        end,
    })

    ctx.command({
        name = "acmds",
        level = 1,
        playerOnly = true,
        usage = "/acmds",
        help = "This list",
        needsDb = false,
        fn = function(p, _, lvl)
            -- the client draws the reference window (client/commands.lua) from the panel's command list
            triggerClientEvent(p, "staffCommandsShown", p, logic.panelCommands(ctx.reg, lvl))
        end,
    })

    -- Port-only: clears the loose world items around the caller; items owns the query and the batched delete.
    ctx.command({
        name = "di",
        level = 3,
        playerOnly = true,
        usage = "/di <radius>",
        help = "Delete every loose world item within <radius> metres (1-200) of you",
        duty = { exemptFrom = logic.MAX_LEVEL },
        fn = function(p, args, lvl)
            if needsDuty(p, lvl) then
                return
            end
            local radius = tonumber(args[1])
            if not radius or radius < 1 or radius > 200 then
                return ctx.say(p, " >  Usage: /di <radius 1-200>")
            end
            local x, y, z = getElementPosition(p)
            local interior, dimension = getElementInterior(p), getElementDimension(p)
            -- items answers through itemStaffOpFinished (ctx.items.call): a callback does not cross resources
            ctx.items.call("destroyWorldItemsNear", function(ok, code, payload)
                if not ok then
                    ctx.event(p, "delete_items", nil, nil, nil, { ok = false, code = tostring(code) })
                    return ctx.say(p, " >  Nothing deleted: %s.", ctx.items.refuseText(code))
                end
                local count = type(payload) == "table" and tonumber(payload.count) or 0
                ctx.say(p, " >  Deleted %d world item(s) within %.0f m.", count, radius)
                ctx.log(p, "delete_items", nil, nil, string.format("%d items, radius %.0f", count, radius))
            end, x, y, z, radius, interior, dimension)
        end,
    })

    -- Supply crate / weapons cache on demand (upstream supply-crate.pwn ACMD:sc[4]); loot owns the mechanics.
    ctx.command({
        name = "sc",
        level = 4,
        playerOnly = true,
        usage = "/sc [type 1-5]",
        help = "Drop a supply crate of that type where you stand (no type lists them)",
        needsDb = false,
        fn = function(p, args)
            local types = exports.loot:supplyDropTypes()
            local idx = tonumber(args[1])
            if not idx or not types[idx] then
                ctx.say(p, " >  Usage: /sc [type] - types:")
                for i, t in ipairs(types) do
                    ctx.say(p, " >  %d: %s (%s, %d+ players)", i, t.name, t.table, t.required)
                end
                return
            end
            local x, y, z = getElementPosition(p)
            local done, why = exports.loot:dropSupply(idx, x, y, z - 0.8, "staff request")
            local fmt = done and " >  Supply crate %s on its way." or " >  Refused: %s"
            ctx.say(p, fmt, done and types[idx].name or tostring(why))
            if done then
                ctx.log(p, "supplydrop", nil, nil, types[idx].name)
            end
        end,
    })

    ctx.command({
        name = "wc",
        level = 4,
        playerOnly = true,
        usage = "/wc",
        help = "Place a weapons cache where you stand and start its signals",
        needsDb = false,
        fn = function(p)
            local x, y, z = getElementPosition(p)
            local done, why = exports.loot:dropWeaponCache(x, y, z - 0.8)
            ctx.say(p, done and " >  Weapons cache placed." or " >  Refused: %s", tostring(why))
            if done then
                ctx.log(p, "weaponcache", nil, nil, string.format("%.1f, %.1f, %.1f", x, y, z))
            end
        end,
    })

    -- The toxic cloud on demand; the toxic resource owns the mechanics.
    ctx.command({
        name = "toxic",
        level = 4,
        usage = "/toxic [here|cross [site]|sites|stop]",
        help = "The toxic cloud: where it is; form one over you, send one over the map or a named offshore site, "
            .. "list the sites, or end it",
        needsDb = false,
        fn = function(p, args)
            local word = (args[1] or ""):lower()
            local compass = { "east", "north-east", "north", "north-west", "west", "south-west", "south", "south-east" }
            if word == "here" or word == "cross" then
                local x, y, site
                if word == "here" then
                    x, y = getElementPosition(p)
                else
                    site = args[2] and table.concat(args, " ", 2) or nil
                end
                local done, why = exports.toxic:startCloud(x, y, "staff request", site)
                ctx.say(p, done and " >  A toxic cloud is forming." or " >  Refused: %s", tostring(why))
                if done then
                    ctx.log(p, "toxiccloud", nil, nil, site and (word .. " " .. site) or word)
                end
            elseif word == "sites" then
                local maps = getResourceFromName("maps")
                local ok, sites = false, nil
                if maps and getResourceState(maps) == "running" then
                    ok, sites = pcall(function()
                        return exports.maps:offshoreSites()
                    end)
                end
                if not ok or type(sites) ~= "table" or #sites == 0 then
                    return ctx.say(p, " >  No offshore sites (maps is not running or has no offshoreSites yet).")
                end
                local names = {}
                for i, s in ipairs(sites) do
                    names[i] = tostring(s.name)
                end
                table.sort(names)
                -- chat drops long lines: a few names a line
                for i = 1, #names, 8 do
                    ctx.say(p, " >  %s", table.concat(names, ", ", i, math.min(i + 7, #names)))
                end
            elseif word == "stop" then
                local done = exports.toxic:stopCloud("staff request")
                ctx.say(p, done and " >  The toxic cloud is gone." or " >  No toxic cloud is in the air.")
                if done then
                    ctx.log(p, "toxiccloud", nil, nil, word)
                end
            else
                local cloud, wait = exports.toxic:cloudStatus()
                if cloud then
                    local heading = tonumber(cloud.heading) or 0
                    local where = compass[math.floor(((heading % 360) + 22.5) / 45) % 8 + 1]
                    ctx.say(
                        p,
                        " >  Toxic cloud head at %.0f, %.0f (radius %d m), moving %s (%.0f deg) at %.1f m/s.",
                        cloud.x,
                        cloud.y,
                        cloud.radius,
                        where,
                        heading,
                        tonumber(cloud.speed) or 0
                    )
                    ctx.say(
                        p,
                        " >  Target %s, over %s, about %d min left%s. /toxic stop ends it.",
                        tostring(cloud.target or "-"),
                        (tonumber(cloud.over) or 1) >= 0.5 and "land" or "sea",
                        math.ceil((cloud.left_s or 0) / 60),
                        cloud.ending and " (fading)" or ""
                    )
                else
                    ctx.say(
                        p,
                        " >  No toxic cloud; the next may form in %d min. /toxic here|cross [site]|sites",
                        (wait or 0) / 60
                    )
                end
            end
        end,
    })

    -- The wind: where it blows and how hard; pin it for a while or let it drift again. The wind resource owns it.
    ctx.command({
        name = "wind",
        level = 4,
        usage = "/wind [<heading 0-360> <strength 0-1.5> [minutes] | auto]",
        help = "The wind: show it; pin it (heading it blows towards, strength, minutes) or let it drift again",
        needsDb = false,
        fn = function(p, args)
            local word = (args[1] or ""):lower()
            if word == "auto" then
                local done = exports.wind:clearWind()
                ctx.say(p, done and " >  The wind drifts on its own again." or " >  The wind was not pinned.")
                if done then
                    ctx.log(p, "wind", nil, nil, "auto")
                end
            elseif word ~= "" then
                local heading, strength = tonumber(args[1]), tonumber(args[2])
                if not heading or not strength or heading < 0 or heading > 360 or strength < 0 or strength > 1.5 then
                    return ctx.say(p, " >  Usage: /wind [<heading 0-360> <strength 0-1.5> [minutes] | auto]")
                end
                local done, why = exports.wind:setWind(heading, strength, tonumber(args[3]))
                ctx.say(p, done and " >  The wind is pinned." or " >  Refused: %s", tostring(why))
                if done then
                    ctx.log(p, "wind", nil, nil, string.format("%.0f %.2f %s", heading, strength, args[3] or ""))
                end
            else
                local heading, strength, pinned = exports.wind:getWind()
                if not heading then
                    return ctx.say(p, " >  The wind is not running.")
                end
                local names =
                    { "east", "north-east", "north", "north-west", "west", "south-west", "south", "south-east" }
                local where = names[math.floor(((heading % 360) + 22.5) / 45) % 8 + 1]
                ctx.say(
                    p,
                    " >  The wind blows towards %s (%.0f deg) at strength %.2f%s. /wind <heading> <strength> | auto",
                    where,
                    heading,
                    strength,
                    pinned and ", pinned" or ""
                )
            end
        end,
    })

    ctx.command({
        name = "restart",
        level = 4,
        usage = "/restart <resource>",
        help = "Restart one gamemode resource",
        needsDb = false,
        fn = function(p, args)
            local res = args[1] and getResourceFromName(args[1])
            if not res then
                return ctx.say(p, " >  Usage: /restart <resource>")
            end
            ctx.msgStaff(1, " >  %s restarts resource %s", ctx.name(p), args[1])
            ctx.log(p, "restart", nil, nil, args[1])
            setTimer(function(r)
                restartResource(r)
            end, 200, 1, res)
        end,
    })

    -- Swaps a character's gender: a fresh random skin of the other (or same) gender, stored on the character row.
    ctx.command({
        name = "gender",
        level = 2,
        usage = "/gender <m|f> [player]",
        help = "Change a player's gender (yourself without a name) to a random skin of it",
        fn = function(p, args)
            local word = (args[1] or ""):lower()
            local female = word == "f" or word == "female"
            if not (female or word == "m" or word == "male") then
                return ctx.say(p, " >  Usage: /gender <m|f> [player]")
            end
            local target = args[2] and ctx.target(p, args[2], true) or (not args[2] and p)
            if not target then
                return
            end
            local charId = exports.character:getCharacterId(target)
            if not charId then
                return ctx.say(p, " >  %s has no character in the world.", getPlayerName(target))
            end
            local skin = exports.items:rollSpawnSkin(female)
            db.exec("UPDATE characters SET skin = ? WHERE id = ?", { skin, charId }, function(ok, actor)
                if not ok then
                    return ctx.say(actor, " >  An error occurred.")
                end
                if state.duty[target] then
                    state.duty[target].skin = skin
                else
                    setElementModel(target, skin)
                end
                local label = female and "female" or "male"
                ctx.say(actor, " >  %s is now %s (skin %d).", getPlayerName(target), label, skin)
                if target ~= actor then
                    ctx.say(target, " >  %s changed your gender to %s.", ctx.name(actor), label)
                end
                ctx.log(actor, "gender", getPlayerName(target), ctx.accountId(target), label .. " " .. skin)
            end, p)
        end,
    })

    function M.forget(p)
        history[p] = nil
        if state.spectating[p] then
            stopSpectating(p, true)
        end
        if state.duty[p] then
            dutyOff(p, true)
        end
        if state.nametags[p] then
            setNametags(p, false)
        end
    end

    return M
end
