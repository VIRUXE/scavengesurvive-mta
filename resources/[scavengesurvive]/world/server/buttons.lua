-- Buttons, doors, the puzzles and Area 69 on the server (shared/logic/buttons.lua, doors.lua, puzzles.lua,
-- area69.lua). The client finds the button in reach and sends buttonPressed; the server checks the player is there,
-- applies what the press does and sends every client the door and puzzle state (buttonsStateChanged), which their
-- copies of the objects follow. Codes never leave the server.
-- ctx = { db, net, util, log, logAt, buttons, doors, puzzles, area69 }
return function(ctx)
    local db, net, util = ctx.db, ctx.net, ctx.util
    local log, logAt = ctx.log, ctx.logAt
    local buttons, doors, puzzles, area69 = ctx.buttons, ctx.doors, ctx.puzzles, ctx.area69
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local M = {}

    local function rand(n)
        return math.random(0, n - 1)
    end

    local reg = buttons.new()
    doors.register(reg, buttons)
    puzzles.register(reg, buttons)
    area69.register(reg, buttons)
    local state = puzzles.newState()
    local a69 = area69.newState(rand)
    local code = 0
    local keypadAt = {} -- player -> { id = keypad id, button = button } while a keypad is open for them
    local lastCode = {} -- player -> tick of the last code entered (building's keypad throttle: one per 2 s)
    local hacks = {} -- player -> the hack timer running on their keypad
    local closeTimers = {}
    -- player -> true once client/buttons.lua has asked for the state (buttonsStateRequested, doorHaulStateRequested):
    -- a client still downloading world, or whose world is restarting, has no handlers for these events yet
    local ready = {}

    -- the players to send a world-wide event to: target, or every client whose buttons script runs (nil if none)
    local function audience(target)
        if target then
            return target
        end
        local to = {}
        for p in pairs(ready) do
            to[#to + 1] = p
        end
        return #to > 0 and to or nil
    end

    local function broadcast(target)
        local to = audience(target)
        if to then
            triggerClientEvent(to, "buttonsStateChanged", resourceRoot, reg.states, state)
        end
    end

    local function message(player, title, body)
        triggerClientEvent(player, "buttonMessageShown", player, title, body)
    end

    local function teleport(player, x, y, z, world)
        setElementDimension(player, world)
        setElementPosition(player, x, y, z)
        setElementFrozen(player, true)
        setTimer(function(p)
            if isElement(p) then
                setElementFrozen(p, false)
            end
        end, buttons.FREEZE_MS, 1, player)
        exports.items:refreshPlayer(player)
    end

    local function autoClose(id, ms)
        if isTimer(closeTimers[id]) then
            killTimer(closeTimers[id])
        end
        closeTimers[id] = setTimer(function()
            closeTimers[id] = nil
            if buttons.autoClose(reg, id) then
                broadcast()
            end
        end, ms, 1)
    end

    local function within(player, b)
        if not isElement(player) or getElementDimension(player) ~= b[4] then
            return false
        end
        local x, y, z = getElementPosition(player)
        return getDistanceBetweenPoints3D(x, y, z, b[1], b[2], b[3]) <= buttons.REACH + 1.0
    end

    local function stopHack(player)
        if isTimer(hacks[player]) then
            killTimer(hacks[player])
        end
        hacks[player] = nil
    end

    -- the ranch PC (AttachRanchHdd): the hard drive goes in after 2.5 s if it is still the one in hand
    local function installHdd(player, itemId)
        setPedAnimation(player, "BOMBER", "BOM_Plant_In", -1, false, false, false, false)
        setTimer(function()
            if not isElement(player) then
                return
            end
            setPedAnimation(player, "BOMBER", "BOM_Plant_2Idle", -1, false, false, false, false)
            local held = exports.items:getHeld(player)
            if state.pcOn or not held or held.id ~= itemId then
                return
            end
            exports.items:destroyItem(itemId, player)
            puzzles.installHdd(state)
            local say = puzzles.SAY.hddDone
            message(player, say[1], say[2])
            broadcast()
        end, puzzles.HDD_MS, 1)
    end

    local apply

    -- an Area 69 code goes in (OnPlayerKeypadEnter): typed, or put in by a hack
    local function enterA69(player, id, entered)
        local held = exports.items:getHeld(player)
        local holding = held and held.uname == area69.HACK_DEVICE
        local effects, ok = area69.enterCode(a69, reg, id, entered, holding)
        if ok then
            keypadAt[player] = nil
            stopHack(player)
        elseif not holding then
            triggerClientEvent(player, "toastShown", player, "WRONG_PASSCODE")
        end
        apply(player, effects, held or nil)
    end

    -- HackKeypad: 10 s of random digits, then 40% the code goes in, else a spark, -5 HP and a 3 s knockout; 1 s later
    -- what the display shows is entered either way. Walking off or closing the keypad's spot cancels it.
    local function startHack(player, id, b)
        if hacks[player] then
            return
        end
        setPedAnimation(player, "COP_AMBIENT", "COPBROWSE_LOOP", -1, true, false, false, false)
        triggerClientEvent(player, "keypadHackStarted", player, area69.HACK_MS, area69.HACK_TICK_MS)
        hacks[player] = setTimer(function()
            hacks[player] = nil
            if not within(player, b) or (keypadAt[player] or {}).id ~= id then
                return
            end
            setPedAnimation(player, nil)
            local value = area69.codeFor(a69, id)
            local won = area69.hackSucceeds(rand)
            log.event("world.keypadHacked", logAt({ player = player, keypad_id = id, won = won }, player))
            if not won then
                value = 1000 + rand(8999)
                local x, y, z = getElementPosition(player)
                local to = audience()
                if to then
                    triggerClientEvent(to, "puzzleSparkShown", resourceRoot, x, y, z - 1.5)
                end
                exports.character:modifyStat(player, "hp", -area69.HACK_HP)
                exports.character:knockOutPlayer(player, area69.HACK_KO_MS)
            end
            triggerClientEvent(player, "keypadHackEnded", player, value)
            setTimer(function()
                if isElement(player) and (keypadAt[player] or {}).id == id then
                    enterA69(player, id, value)
                end
            end, area69.HACK_ENTER_MS, 1)
        end, area69.HACK_MS, 1)
    end

    apply = function(player, effects, held, b)
        local changed = false
        for _, e in ipairs(effects) do
            local kind = e[1]
            if kind == "changed" then
                changed = true
            elseif kind == "autoclose" then
                autoClose(e[2], e[3])
            elseif kind == "teleport" then
                teleport(player, e[2], e[3], e[4], e[5])
            elseif kind == "message" and e.codes then
                -- an Area 69 code list, built again in the player's language
                message(
                    player,
                    area69.codeList(a69, e.codes, function(text)
                        return lang.textFor(player, text)
                    end)
                )
            elseif kind == "message" then
                message(player, e[2], e[3])
            elseif kind == "toast" then
                triggerClientEvent(player, "toastShown", player, lang.textFor(player, e[2]))
            elseif kind == "keypad" then
                keypadAt[player] = { id = e[2], button = b }
                triggerClientEvent(player, "keypadOpened", player, e[2], false)
                if e[3] then
                    startHack(player, e[2], b)
                end
            elseif kind == "close" then
                triggerClientEvent(player, "keypadClosed", player)
            elseif kind == "consume" and held then
                exports.items:destroyItem(held.id, player)
            elseif kind == "hdd" and held then
                installHdd(player, held.id)
            elseif kind == "view" then
                triggerClientEvent(player, "buttonViewToggled", player)
            elseif kind == "spark" then
                local to = audience()
                if to then
                    triggerClientEvent(to, "puzzleKeypadSparked", resourceRoot)
                end
            end
        end
        if changed then
            broadcast()
        end
    end

    net.handler("buttonPressed", function(player, id)
        local b = reg.byId[tostring(id)]
        if not b or not exports.character:getCharacterId(player) or not within(player, b) then
            return
        end
        if b.owner == "puzzles" and puzzles.hidden(state, b) then
            return
        end
        local held = exports.items:getHeld(player)
        local line = { player = player, button_id = b.id, owner = b.owner or "buttons", state = reg.states[b.id] }
        log.event("world.buttonPressed", logAt(line, player))
        local effects
        if b.owner == "puzzles" then
            effects = puzzles.press(state, reg, buttons, b.id, held and puzzles.tagOf(held.data), held ~= false)
        elseif b.owner == "area69" then
            effects = area69.press(a69, b, held and held.uname, reg)
        else
            effects = buttons.press(reg, b.id)
        end
        apply(player, effects, held or nil, b)
    end, { rate = 3 })

    net.handler("buttonsStateRequested", function(player)
        ready[player] = true
        broadcast(player)
    end, { rate = 2 })

    -- the code hunt's lockup and Area 69's keypads share building's keypad UI: building drops ids that are not
    -- numbers, this takes the ones it opened ("lockup", "a69:<keypad>")
    net.handler("keypadSubmitted", function(player, id, entered)
        local open = keypadAt[player]
        if type(id) ~= "string" or not open or open.id ~= id or not within(player, open.button) then
            return
        end
        local now = getTickCount()
        if hacks[player] or now - (lastCode[player] or -10000) < 2000 then
            return
        end
        lastCode[player] = now
        if id == "lockup" then
            if puzzles.enterCode(state, code, entered) then
                keypadAt[player] = nil
                triggerClientEvent(player, "keypadClosed", player)
                -- nothing moves at the door: say where the way in is
                triggerClientEvent(player, "toastShown", player, "LOCKUP_OPEN")
                log.event("world.lockupUnlocked", logAt({ player = player }, player))
                broadcast()
            else
                triggerClientEvent(player, "toastShown", player, "WRONG_PASSCODE")
            end
        else
            enterA69(player, id, entered)
        end
    end, { rate = 3 })

    addEventHandler("onPlayerQuit", root, function()
        stopHack(source)
        keypadAt[source], lastCode[source], ready[source] = nil, nil, nil
    end)

    -- Doors hauled on a chain (doors.lua M.HAULED): the door moves while its hauler holds the key, stays where it is
    -- when they let go, and falls shut when they walk off, die or leave mid-haul. Every client follows
    -- doorHaulMoved (door id, t from, t to, ms, kind "haul" / "stop" / "fall").
    local hauled = {} -- door id -> { d = def, t = at rest, dir = last haul's direction, move = the motion under way }
    local haulerOf = {} -- player -> the door id they are hauling
    for _, d in ipairs(doors.HAULED) do
        hauled[d.id] = { d = d, t = 0, dir = -1 }
    end

    local function tNow(h)
        local m = h.move
        if not m then
            return h.t
        end
        local f = m.ms > 0 and math.min(1, (getTickCount() - m.start) / m.ms) or 1
        return m.t0 + (m.t1 - m.t0) * f
    end

    -- East Beach's rollers are client objects. Mirror each one as a live
    -- collision object after the world overlay supplies its COL, including
    -- partially raised stops. Only a moving door needs a polling timer.
    local function moveCollision(h)
        if h.handle then
            sageomMoveObject(h.handle, unpack(doors.hauledPose(h.d, tNow(h))))
        end
    end

    local function registerShutters(tries)
        if type(sageomAddObject) ~= "function" or type(sageomMoveObject) ~= "function" then
            return
        end
        if not getElementData(root, "geom.overlay") or getElementData(root, "geom.stale") then
            if tries > 0 then
                setTimer(registerShutters, 500, 1, tries - 1)
            end
            return
        end
        for _, h in pairs(hauled) do
            if h.d.asset and not h.handle then
                h.handle = sageomAddObject(h.d.model, unpack(doors.hauledPose(h.d, tNow(h))))
                if not h.handle then
                    outputDebugString("world: missing shutter collision for " .. h.d.id, 1)
                end
            end
        end
    end

    addEventHandler("onResourceStop", resourceRoot, function()
        for _, h in pairs(hauled) do
            if h.handle and type(sageomRemoveObject) == "function" then
                sageomRemoveObject(h.handle)
            end
        end
    end)

    local function sendHaul(h, target)
        if not target then
            moveCollision(h)
        end
        local to = audience(target)
        if not to then
            return
        end
        local m = h.move
        if m then
            local left = math.max(0, m.ms - (getTickCount() - m.start))
            triggerClientEvent(to, "doorHaulMoved", resourceRoot, h.d.id, tNow(h), m.t1, left, m.kind)
        else
            triggerClientEvent(to, "doorHaulMoved", resourceRoot, h.d.id, h.t, h.t, 0, "stop")
        end
    end

    local function endMove(h)
        local m = h.move
        if not m then
            return
        end
        h.t, h.move = tNow(h), nil
        for _, tm in pairs({ m.timer, m.watch, m.collision }) do
            if isTimer(tm) then
                killTimer(tm)
            end
        end
        if m.player then
            haulerOf[m.player] = nil
            if isElement(m.player) then
                setPedAnimation(m.player, nil)
            end
        end
    end

    local function startMove(h, t1, ms, kind, player)
        local t0 = tNow(h)
        endMove(h)
        local m = { t0 = t0, t1 = t1, ms = ms, start = getTickCount(), kind = kind, player = player }
        h.move = m
        m.timer = setTimer(function()
            if h.move == m then
                endMove(h)
                h.t = t1
                sendHaul(h)
            end
        end, math.max(50, ms), 1)
        if h.d.asset then
            m.collision = setTimer(function()
                moveCollision(h)
            end, 50, 0)
        end
        sendHaul(h)
        return m
    end

    -- the door drops from wherever it is (fallMs from fully open, less from lower)
    local function fall(h, why, player)
        local t = tNow(h)
        endMove(h)
        log.event("world.doorDropped", logAt({ player = player, door_id = h.d.id, t = t, why = why }, player))
        if t > 0.001 then
            startMove(h, 0, math.floor(h.d.fallMs * t + 0.5), "fall")
        else
            h.t = 0
            sendHaul(h)
        end
    end

    local function reachOf(player, d, slack)
        if not isElement(player) or getElementDimension(player) ~= d.world or isPedDead(player) then
            return false
        end
        local x, y, z = getElementPosition(player)
        local r = d.reach
        return getDistanceBetweenPoints3D(x, y, z, r[1], r[2], r[3]) <= doors.HAUL_REACH + slack
    end

    net.handler("doorHaulStarted", function(player, id)
        local h = hauled[tostring(id)]
        if
            not h
            or haulerOf[player]
            or not exports.character:getCharacterId(player)
            or not reachOf(player, h.d, 0.5)
        then
            return
        end
        if h.move then -- someone else hauls it, or it is falling
            return
        end
        local t = h.t
        local dir = t <= 0.001 and 1 or t >= 0.999 and -1 or -h.dir
        h.dir = dir
        local target = dir > 0 and 1 or 0
        local ms = math.floor(math.abs(target - t) * (dir > 0 and h.d.upMs or h.d.downMs) + 0.5)
        haulerOf[player] = h.d.id
        local c = h.d.chain
        local x, y = getElementPosition(player)
        setElementRotation(player, 0, 0, (360 - math.deg(math.atan2(c[1] - x, c[2] - y))) % 360, "default", true)
        setPedAnimation(player, "CASINO", "slot_plyr", -1, true, false, false, false)
        local m = startMove(h, target, ms, "haul", player)
        m.from = t
        -- walking off with the chain in hand lets the door go
        m.watch = setTimer(function()
            if h.move == m and not reachOf(player, h.d, 1.0) then
                fall(h, "left", player)
            end
        end, 250, 0)
    end, { rate = 4 })

    net.handler("doorHaulStopped", function(player)
        local h = hauled[haulerOf[player] or ""]
        if not h or not h.move or h.move.player ~= player then
            return
        end
        local from = h.move.from
        endMove(h)
        sendHaul(h)
        log.event("world.doorHauled", logAt({ player = player, door_id = h.d.id, from = from, to = h.t }, player))
    end, { rate = 8 })

    net.handler("doorHaulStateRequested", function(player)
        ready[player] = true
        for _, h in pairs(hauled) do
            sendHaul(h, player)
        end
    end, { rate = 2 })

    local function letGo(player, why)
        local h = hauled[haulerOf[player] or ""]
        if h and h.move and h.move.player == player then
            fall(h, why, player)
        end
        haulerOf[player] = nil
    end
    addEventHandler("onPlayerQuit", root, function()
        letGo(source, "quit")
    end)
    addEventHandler("onPlayerWasted", root, function()
        letGo(source, "died")
    end)

    -- codehunt.pwn: a new code and its four parts on every start; the parts of the last one still lying in the world
    -- go first (one carried off keeps its old digit, as upstream's saved inventories did)
    local function placeCodeParts()
        local parts
        code, parts = puzzles.newCode(rand)
        db.query("SELECT id, data FROM items WHERE type_uname = 'CodePart' AND x IS NOT NULL", {}, function(rows)
            for _, r in ipairs(rows or {}) do
                if puzzles.tagOf(type(r.data) == "string" and fromJSON(r.data)) == puzzles.CODE_TAG then
                    exports.items:destroyWorldItem(r.id)
                end
            end
            for _, p in ipairs(parts) do
                local data = string.format('{"puzzle":"%s","digit":%d}', puzzles.CODE_TAG, p.digit)
                local args = { "CodePart", nil, data, p.spot[1], p.spot[2], p.spot[3], 0, 0, 0, nil, nil, n = 11 }
                db.call("item_create", args, function(res)
                    if not (res and res.ok) then
                        util.log("world", "warn", "code hunt: a code part: %s", res and res.code or "DB_ERROR")
                    end
                end)
            end
            util.log("world", "info", "code hunt: lockup code set, %d parts placed", #parts)
        end)
        -- a new code, a new haul in the lockup's stash (loot's shared/logic/lockup.lua)
        local lootRes = getResourceFromName("loot")
        if lootRes and getResourceState(lootRes) == "running" then
            exports.loot:stockLockup()
        else
            util.log("world", "warn", "code hunt: loot is not running, the lockup stash keeps its last haul")
        end
    end

    function M.start()
        registerShutters(240)
        placeCodeParts()
        broadcast()
    end

    -- the item data a tagged fixture is created with
    function M.fixtureData(tag)
        return tag and string.format('{"puzzle":"%s"}', tag) or nil
    end

    return M
end
