-- Picking a lock. A resource that owns a lock (vehicles, items) calls startSession with what the lock is; the lock
-- itself is made here from its tier and a seed and never leaves the server: the client sends what the player's hands
-- do (tension, lift a pin one notch, let go) and hears back how the pin felt. The owner is told how it ended through
-- the local event lockpickSessionEnded (source: the player; lockKey, result, info), result being "opened", "snapped",
-- "cancelled" or "invalid" (the player moved off, lost the tool, a wall came between them).
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
db.connect("lockpick")
local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
local geom = loadstring(exports.lib:getModule("geom"), "=lib/geom.lua")()

local tumbler
do
    local f = fileOpen("shared/logic/tumbler.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    tumbler = assert(loadstring(src, "=lockpick/tumbler.lua"))()
end

local force
do
    local f = fileOpen("shared/logic/force.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    force = assert(loadstring(src, "=lockpick/force.lua"))()
end

local wires
do
    local f = fileOpen("shared/logic/wires.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    wires = assert(loadstring(src, "=lockpick/wires.lua"))()
end

local TOOLS = { LockpickKit = "manual", LockBreaker = "electronic" }
local FUSE_COOL_MS = 5 * 60 * 1000 -- a loom whose fuse blew is dead this long
local fusedUntil = {} -- lock key -> tick
local CHARGES = 5 -- what a new Electronic Lock Pick Kit holds; a lock tried costs one
local REACH = 0.8 -- the player stays this close to where they began
local TARGET_SLACK = 0.5 -- and the lock this close to where it was
local TICK_MS = 100
local GAIN_EVERY_MS = 30 * 60 * 1000 -- one lock teaches the same character once in this long
local WALL_THICK = 0.08
-- how far each sound of the work carries
local NOISE =
    { click = 8, set = 8, drop = 8, overset = 12, creak = 12, snap = 20, blow = 60, slip = 40, give = 60, spark = 15 }
local NOISE_GAP_MS = 330

local sessions = {} -- player -> session
local wearBlade
local salt = nil
local gained = {} -- character id .. "|" .. lock key -> tick of the last gain

addEvent("lockpickSessionEnded", false)

local function loadSalt()
    db.one("SELECT svalue FROM settings WHERE skey = 'lockpick.salt'", {}, function(row)
        if row and row.svalue and row.svalue ~= "" then
            salt = row.svalue
            return
        end
        local fresh = md5(tostring(getTickCount()) .. tostring(math.random()) .. tostring(getRealTime().timestamp))
        db.exec("INSERT IGNORE INTO settings (skey, svalue) VALUES ('lockpick.salt', ?)", { fresh }, function()
            db.one("SELECT svalue FROM settings WHERE skey = 'lockpick.salt'", {}, function(again)
                salt = again and again.svalue or fresh
            end)
        end)
    end)
end

local function seedOf(value)
    return tonumber(md5(salt .. ":" .. tostring(value)):sub(1, 7), 16) + 1
end

-- A wall as building's defences know one: a surface seen from both ends of the line, WALL_THICK or more apart.
-- Main world only, and never when the server's world is not loaded.
local function wallBetween(player, x, y, z)
    if getElementInterior(player) ~= 0 or getElementDimension(player) ~= 0 or not geom.ready() then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local sz = pz + 0.5
    local ax, ay, az = geom.ray(px, py, sz, x, y, z)
    if not ax then
        return false
    end
    local bx, by, bz = geom.ray(x, y, z, px, py, sz)
    return bx ~= nil and getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz) >= WALL_THICK
end

local function toast(player, text)
    if isElement(player) then
        triggerClientEvent(player, "toastShown", player, text)
    end
end

local function stillThere(player, session, checkWall)
    if not isElement(player) or isPedDead(player) then
        return false
    end
    local spec = session.spec
    local held = exports.items:getHeld(player)
    if (held and held.id or false) ~= session.toolId or getPedOccupiedVehicle(player) ~= session.inVehicle then
        return false
    end
    local x, y, z = getElementPosition(player)
    if not session.inVehicle and getDistanceBetweenPoints3D(x, y, z, session.x, session.y, session.z) > REACH then
        return false
    end
    if spec.element then
        if not isElement(spec.element) then
            return false
        end
        if
            getElementInterior(spec.element) ~= getElementInterior(player)
            or getElementDimension(spec.element) ~= getElementDimension(player)
        then
            return false
        end
        local ex, ey, ez = getElementPosition(spec.element)
        if getDistanceBetweenPoints3D(ex, ey, ez, session.ex, session.ey, session.ez) > TARGET_SLACK then
            return false
        end
    end
    if checkWall and not session.inVehicle and wallBetween(player, session.tx, session.ty, session.tz) then
        return false
    end
    return true
end

local function noise(session, sound)
    local now = getTickCount()
    local reach = NOISE[sound]
    if not reach or now - (session.noiseAt or 0) < NOISE_GAP_MS then
        return
    end
    session.noiseAt = now
    local player = session.player
    local interior, dimension = getElementInterior(player), getElementDimension(player)
    local listeners = {}
    for _, other in ipairs(getElementsWithinRange(session.x, session.y, session.z, reach, "player")) do
        if other ~= player and getElementInterior(other) == interior and getElementDimension(other) == dimension then
            listeners[#listeners + 1] = other
        end
    end
    if #listeners > 0 then
        triggerClientEvent(listeners, "lockpickNoiseMade", player, session.x, session.y, session.z, sound, reach)
    end
end

-- the kit's wear after this session; the kit goes when its last pick does
local function wearTool(session, result)
    local player = session.player
    if session.tool ~= "manual" or not isElement(player) then
        return
    end
    local held = exports.items:getHeld(player)
    if not held or held.id ~= session.toolId then
        return
    end
    local wear = session.state.stress
    if result == "snapped" then
        wear = wear + tumbler.WEAR.snap
    elseif result ~= "opened" then
        wear = wear + tumbler.WEAR.abandoned
    end
    local data = type(held.data) == "table" and held.data or {}
    local total = math.floor((tonumber(data.wear) or 0) + wear + 0.5)
    if total >= tumbler.WEAR_MAX then
        exports.items:destroyItem(held.id, player, nil, "lockpick.wornOut")
        toast(player, lang.textFor(player, "The last pick in the kit is done for"))
        return
    end
    local nextData = {}
    for key, value in pairs(data) do
        nextData[key] = value
    end
    nextData.wear = total
    exports.items:updateHeldData(player, nextData)
end

-- a Screwdriver's tip after forcing: a lock forced costs it 1, every slip half; it is done at force.WEAR_MAX
wearBlade = function(session, result)
    local player = session.player
    local held = exports.items:getHeld(player)
    if not held or held.id ~= session.toolId then
        return
    end
    local cost = session.slips * 0.5 + (result == "forced" and 1 or 0)
    if cost <= 0 then
        return
    end
    local data = type(held.data) == "table" and held.data or {}
    local total = (tonumber(data.busts) or 0) + cost
    if total >= force.WEAR_MAX then
        exports.items:destroyItem(held.id, player, nil, "lock.bladeSpent")
        -- after the owner's own line ("Ignition forced", "Lock forced"), which would replace it at once
        setTimer(toast, 3000, 1, player, "SCREWDRIVERSPENT")
        return
    end
    local nextData = {}
    for key, value in pairs(data) do
        nextData[key] = value
    end
    nextData.busts = total
    exports.items:updateHeldData(player, nextData)
end

local function learn(session, result)
    local player = session.player
    local setCount = #session.state.setOrder
    if result ~= "opened" and setCount == 0 then
        return
    end
    local key = tostring(exports.character:getCharacterId(player) or "") .. "|" .. session.spec.lockKey
    local now = getTickCount()
    if gained[key] and now - gained[key] < GAIN_EVERY_MS then
        return
    end
    gained[key] = now
    exports.character:gainSkill(player, "Lockpicking", result == "opened" and session.spec.tier * 0.5 or 0.15)
end

local function finish(player, result, code)
    local session = sessions[player]
    if not session then
        return
    end
    sessions[player] = nil
    if isTimer(session.timer) then
        killTimer(session.timer)
    end
    local state = session.state
    if session.kind == "wires" then
        if result == "fused" then
            fusedUntil[session.spec.lockKey] = getTickCount() + FUSE_COOL_MS
        end
        if isElement(player) then
            setPedAnimation(player, nil)
            triggerClientEvent(player, "lockpickEnded", player, result, code)
            triggerEvent("lockpickSessionEnded", player, session.spec.lockKey, result, {
                tool = "wires",
                sparks = state.sparks,
                alarm = state.alarm,
                element = session.spec.element,
            })
        end
        -- a loom joined or put back teaches Hotwiring, the same loom once in GAIN_EVERY_MS
        if isElement(player) and (result == "hotwired" or result == "restored") then
            local key = tostring(exports.character:getCharacterId(player) or "") .. "|wires|" .. session.spec.lockKey
            local now = getTickCount()
            if not gained[key] or now - gained[key] >= GAIN_EVERY_MS then
                gained[key] = now
                exports.character:gainSkill(player, "Hotwiring", 0.5 + session.loom.count * 0.15)
            end
        end
        log.event("lock.wired", {
            player = isElement(player) and player or nil,
            lock = session.spec.lockKey,
            mode = session.spec.mode,
            ms = getTickCount() - session.startedAt,
            touches = state.touches,
            sparks = state.sparks,
            alarm = state.alarm,
            ok = result == "hotwired" or result == "restored",
            code = code or result,
        })
        return
    end
    if session.kind == "force" then
        if isElement(player) then
            if not session.spec.keepBlade then
                wearBlade(session, result)
            end
            setPedAnimation(player, nil)
            triggerClientEvent(player, "lockpickEnded", player, result, code)
            triggerEvent("lockpickSessionEnded", player, session.spec.lockKey, result, {
                tool = "screwdriver",
                toolId = session.toolId,
                element = session.spec.element,
            })
        end
        log.event("lock.forced", {
            player = isElement(player) and player or nil,
            lock = session.spec.lockKey,
            level = session.spec.level,
            item_id = session.toolId,
            ms = getTickCount() - session.startedAt,
            blows = session.blows,
            slips = session.slips,
            ok = result == "forced",
            code = code or result,
        })
        return
    end
    if isElement(player) then
        wearTool(session, result)
        learn(session, result)
        setPedAnimation(player, nil)
        triggerClientEvent(player, "lockpickEnded", player, result, code)
    end
    log.event("lock.picked", {
        player = isElement(player) and player or nil,
        lock = session.spec.lockKey,
        tier = session.spec.tier,
        tool = session.tool,
        item_id = session.toolId,
        ms = getTickCount() - session.startedAt,
        moves = state.moves,
        pins_set = #state.setOrder,
        oversets = state.oversets,
        drops = state.drops,
        ok = result == "opened",
        code = code or result,
    })
    if isElement(player) then
        triggerEvent("lockpickSessionEnded", player, session.spec.lockKey, result, {
            tool = session.tool,
            toolId = session.toolId,
            element = session.spec.element,
        })
    end
end

local function publicState(session)
    local mods = session.mods
    return {
        pins = session.lock.pins,
        tension = session.state.tension,
        assisted = mods.assisted or false,
        tint = mods.tint or false,
        hint = mods.assisted and tumbler.bindingPin(session.lock, session.state, mods) or false,
        wear = session.wear,
        grip = tumbler.grip(session.lock, session.state, mods) or false,
        maxTension = tumbler.MAX_TENSION,
        maxNotch = tumbler.MAX_NOTCH,
    }
end

local function tick(player)
    local session = sessions[player]
    if not session then
        return
    end
    local now = getTickCount()
    session.ticks = session.ticks + 1
    if session.ticks % 2 == 0 and not stillThere(player, session, session.ticks % 10 == 0) then
        return finish(player, "invalid", "MOVED")
    end
    if session.kind ~= "pick" then
        return
    end
    if now - session.dropAt >= session.mods.dropMs then
        session.dropAt = now
        local pin = tumbler.drop(session.lock, session.state, session.mods)
        if pin then
            noise(session, "drop")
            triggerClientEvent(player, "lockpickFelt", player, 0, "drop", pin, 0, 0, 0, false)
        end
    end
end

-- spec: { lockKey (string, one per lock), tier, seed (what makes this lock itself: its id and key code), title,
--         element (what carries the lock, optional), x, y, z (where the lock is, for the wall check) }
-- Returns true, or false and a code: BUSY, NO_TOOL, FLAT, WALL, NOT_READY.
function startSession(player, spec)
    if not isElement(player) or type(spec) ~= "table" or type(spec.lockKey) ~= "string" then
        return false, "INVALID_ARGS"
    end
    if not salt then
        return false, "NOT_READY"
    end
    if sessions[player] then
        return false, "BUSY"
    end
    for _, other in pairs(sessions) do
        if other.spec.lockKey == spec.lockKey then
            return false, "BUSY"
        end
    end
    local held = exports.items:getHeld(player)
    local tool = held and TOOLS[held.uname]
    if not tool or isPedDead(player) then
        return false, "NO_TOOL"
    end
    local x, y, z = getElementPosition(player)
    local tx, ty, tz = tonumber(spec.x) or x, tonumber(spec.y) or y, tonumber(spec.z) or z
    local inVehicle = getPedOccupiedVehicle(player)
    if not inVehicle and wallBetween(player, tx, ty, tz) then
        return false, "WALL"
    end
    local data = type(held.data) == "table" and held.data or {}
    if tool == "electronic" then
        local charges = tonumber(data.charges) or CHARGES
        if charges <= 0 then
            return false, "FLAT"
        end
        local nextData = {}
        for key, value in pairs(data) do
            nextData[key] = value
        end
        nextData.charges = charges - 1
        exports.items:updateHeldData(player, nextData)
    end
    spec.tier = math.max(1, math.min(#tumbler.TIERS, math.floor(tonumber(spec.tier) or 1)))
    local lock = tumbler.generate(spec.tier, seedOf(spec.lockKey .. ":" .. tostring(spec.seed or "")))
    local mods = tumbler.modsFor(exports.character:getSkill(player, "Lockpicking"), tool)
    local state = tumbler.newState()
    if mods.assisted then
        tumbler.setTension(lock, state, tumbler.heldTension(lock), mods)
    end
    local session = {
        kind = "pick",
        player = player,
        spec = spec,
        lock = lock,
        mods = mods,
        state = state,
        tool = tool,
        toolId = held.id,
        wear = tool == "manual" and (tonumber(data.wear) or 0) / tumbler.WEAR_MAX or 0,
        inVehicle = inVehicle,
        x = x,
        y = y,
        z = z,
        tx = tx,
        ty = ty,
        tz = tz,
        seq = 0,
        ticks = 0,
        liftAt = 0,
        stepMs = 0,
        dropAt = getTickCount(),
        startedAt = getTickCount(),
    }
    if spec.element and isElement(spec.element) then
        session.ex, session.ey, session.ez = getElementPosition(spec.element)
    else
        spec.element = nil
    end
    sessions[player] = session
    if not inVehicle then
        setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true, false, false, false)
    end
    triggerClientEvent(player, "lockpickStarted", player, tostring(spec.title or ""), tool, publicState(session))
    session.timer = setTimer(tick, TICK_MS, 0, player)
    return true
end

-- Forcing a lock with a Screwdriver (shared/logic/force.lua).
-- spec: { lockKey, level (1..4), title, element, x, y, z, tool (uname, "Screwdriver" unless given), keepBlade }.
-- Ends through lockpickSessionEnded like a pick, the result "forced", "spent" (the tip gave out first), "cancelled"
-- or "invalid". Returns true, or false and BUSY, NO_TOOL, WALL.
function startForce(player, spec)
    if not isElement(player) or type(spec) ~= "table" or type(spec.lockKey) ~= "string" then
        return false, "INVALID_ARGS"
    end
    if sessions[player] then
        return false, "BUSY"
    end
    for _, other in pairs(sessions) do
        if other.spec.lockKey == spec.lockKey then
            return false, "BUSY"
        end
    end
    local held = exports.items:getHeld(player)
    -- spec.tool: what forces this lock (a Crowbar on a crate's hasp); a Screwdriver unless said
    if not held or held.uname ~= (spec.tool or "Screwdriver") or isPedDead(player) then
        return false, "NO_TOOL"
    end
    local x, y, z = getElementPosition(player)
    local tx, ty, tz = tonumber(spec.x) or x, tonumber(spec.y) or y, tonumber(spec.z) or z
    local inVehicle = getPedOccupiedVehicle(player)
    if not inVehicle and wallBetween(player, tx, ty, tz) then
        return false, "WALL"
    end
    spec.level = math.max(1, math.min(4, math.floor(tonumber(spec.level) or 1)))
    local params = force.params(spec.level, exports.character:getSkill(player, "Lockpicking"))
    local data = type(held.data) == "table" and held.data or {}
    local session = {
        kind = "force",
        player = player,
        spec = spec,
        params = params,
        phase = math.random(),
        toolId = held.id,
        inVehicle = inVehicle,
        x = x,
        y = y,
        z = z,
        tx = tx,
        ty = ty,
        tz = tz,
        seq = 0,
        ticks = 0,
        depth = 0,
        twisted = 0,
        blows = 0,
        slips = 0,
        blowAt = 0,
        startedAt = getTickCount(),
    }
    if spec.element and isElement(spec.element) then
        session.ex, session.ey, session.ez = getElementPosition(spec.element)
    else
        spec.element = nil
    end
    sessions[player] = session
    if not inVehicle then
        setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true, false, false, false)
    end
    triggerClientEvent(player, "lockforceStarted", player, tostring(spec.title or ""), params, session.phase, {
        wear = (tonumber(data.busts) or 0) / force.WEAR_MAX,
        rise = force.RISE,
        fall = force.FALL,
        camOut = force.CAM_OUT,
        reportMs = force.REPORT_MS,
    })
    session.timer = setTimer(tick, TICK_MS, 0, player)
    return true
end

-- the tip gives out in the lock once this try's slips use up what is left of it
local function bladeSpent(session)
    local held = exports.items:getHeld(session.player)
    local data = held and type(held.data) == "table" and held.data or {}
    return (tonumber(data.busts) or 0) + session.slips * 0.5 >= force.WEAR_MAX
end

net.handler("lockforceActed", function(player, seq, kind, value)
    local session = sessions[player]
    if not session or session.kind ~= "force" then
        return
    end
    seq, value = tonumber(seq), tonumber(value)
    if not seq or seq ~= seq or seq <= session.seq or not value or value ~= value then
        return
    end
    session.seq = seq
    if not stillThere(player, session, false) then
        return finish(player, "invalid", "MOVED")
    end
    local now = getTickCount()
    local p = session.params
    if kind == "blow" and session.depth < 1 then
        -- value: ms into the driving on the client's clock, kept near the server's own count
        if now - session.blowAt < 250 then
            return
        end
        session.blowAt = now
        local elapsed = now - session.startedAt
        local slack = 150 + (getPlayerPing(player) or 0)
        local t = math.max(elapsed - slack, math.min(elapsed + slack, value))
        local quality = force.strike(force.marker(t, p), p)
        session.blows = session.blows + 1
        if quality == "slip" then
            session.slips = session.slips + 1
            noise(session, "slip")
        else
            noise(session, "blow")
        end
        session.depth = math.min(1, session.depth + force.DEPTH[quality])
        if session.depth >= 1 then
            session.twistAt = now
            session.reportAt = now
        end
        triggerClientEvent(player, "lockforceFelt", player, quality, session.depth, 0, session.slips)
        if bladeSpent(session) then
            finish(player, "spent", "SPENT")
        end
    elseif kind == "twist" and session.depth >= 1 then
        local step = math.min(force.MAX_STEP_MS, now - session.reportAt)
        session.reportAt = now
        local torque = math.max(0, math.min(1.2, value))
        local feel = force.twist(torque, now - session.twistAt, p, session.phase)
        if feel == "in" then
            session.twisted = session.twisted + step
        elseif feel == "cam" then
            session.twisted = math.max(0, session.twisted - force.CAM_LOSS_MS)
            session.slips = session.slips + 1
            noise(session, "slip")
        end
        if feel ~= "in" or session.twisted >= p.twistMs or seq % 3 == 0 then
            triggerClientEvent(player, "lockforceFelt", player, feel, 1, session.twisted / p.twistMs, session.slips)
        end
        if session.twisted >= p.twistMs then
            noise(session, "give")
            return finish(player, "forced")
        end
        if feel == "cam" and bladeSpent(session) then
            finish(player, "spent", "SPENT")
        end
    end
end, { rate = 20 })

-- Hotwiring a loom, or putting one back (shared/logic/wires.lua).
-- spec: { lockKey, wires, decoys, alarm (the loom has an immobiliser wire), seed, title, mode = "hotwire" | "restore",
--         needTool (uname that has to stay in hand, or nil for bare hands), element }
-- Ends through lockpickSessionEnded: "hotwired", "restored", "fused", "cancelled" or "invalid", with
-- info.sparks and info.alarm. Returns true, or false and BUSY, NO_TOOL, FUSED, NOT_READY.
function startWires(player, spec)
    if not isElement(player) or type(spec) ~= "table" or type(spec.lockKey) ~= "string" then
        return false, "INVALID_ARGS"
    end
    if not salt then
        return false, "NOT_READY"
    end
    if sessions[player] then
        return false, "BUSY"
    end
    for _, other in pairs(sessions) do
        if other.spec.lockKey == spec.lockKey then
            return false, "BUSY"
        end
    end
    if (fusedUntil[spec.lockKey] or 0) > getTickCount() then
        return false, "FUSED"
    end
    local held = exports.items:getHeld(player)
    if isPedDead(player) or (spec.needTool and (not held or held.uname ~= spec.needTool)) then
        return false, "NO_TOOL"
    end
    local loom = wires.generate(
        math.max(3, math.min(4, math.floor(tonumber(spec.wires) or 3))),
        math.max(0, math.min(6, math.floor(tonumber(spec.decoys) or 0))),
        spec.alarm == true,
        seedOf(spec.lockKey .. ":wires:" .. tostring(spec.seed or ""))
    )
    spec.mode = spec.mode == "restore" and "restore" or "hotwire"
    local state = spec.mode == "restore" and wires.hotwiredState(loom) or wires.newState()
    local x, y, z = getElementPosition(player)
    local session = {
        kind = "wires",
        player = player,
        spec = spec,
        loom = loom,
        state = state,
        toolId = held and held.id or false,
        inVehicle = getPedOccupiedVehicle(player),
        x = x,
        y = y,
        z = z,
        tx = x,
        ty = y,
        tz = z,
        seq = 0,
        ticks = 0,
        touchAt = 0,
        startedAt = getTickCount(),
    }
    if spec.element and isElement(spec.element) then
        session.ex, session.ey, session.ez = getElementPosition(spec.element)
    else
        spec.element = nil
    end
    sessions[player] = session
    local joined = {}
    for wire in pairs(state.joined) do
        joined[#joined + 1] = wire
    end
    triggerClientEvent(
        player,
        "lockwiresStarted",
        player,
        tostring(spec.title or ""),
        spec.mode,
        wires.shown(loom, exports.character:getSkill(player, "Hotwiring"), spec.mode == "restore"),
        joined,
        wires.FUSES
    )
    session.timer = setTimer(tick, TICK_MS, 0, player)
    return true
end

net.handler("lockwiresActed", function(player, seq, a, b)
    local session = sessions[player]
    if not session or session.kind ~= "wires" then
        return
    end
    seq, a, b = tonumber(seq), tonumber(a), tonumber(b)
    if not seq or seq ~= seq or seq <= session.seq or not a or a ~= a then
        return
    end
    session.seq = seq
    local now = getTickCount()
    if now - session.touchAt < 350 then
        return -- two ends take a moment to bring together
    end
    session.touchAt = now
    if not stillThere(player, session, false) then
        return finish(player, "invalid", "MOVED")
    end
    local loom, state = session.loom, session.state
    a = math.floor(a)
    local feel
    if session.spec.mode == "restore" then
        feel = wires.pull(loom, state, a)
    else
        if not b or b ~= b then
            return
        end
        b = math.floor(b)
        feel = wires.touch(loom, state, a, b)
    end
    if feel == "spark" or feel == "fused" then
        noise(session, "spark")
    end
    local joined = {}
    for wire in pairs(state.joined) do
        joined[#joined + 1] = wire
    end
    triggerClientEvent(player, "lockwiresFelt", player, feel, a, b or 0, state.sparks, joined, state.dash)
    if feel == "crank" then
        finish(player, "hotwired")
    elseif feel == "restored" then
        finish(player, "restored")
    elseif feel == "fused" then
        finish(player, "fused", "FUSED")
    end
end, { rate = 6 })

function cancelSession(player)
    if sessions[player] then
        finish(player, "cancelled")
        return true
    end
    return false
end

-- whether a wall stands between the player and a lock at (x, y, z): for the owners' own holds at a lock
function isWalled(player, x, y, z)
    return isElement(player) and wallBetween(player, x, y, z) or false
end

function isPicking(player)
    return sessions[player] ~= nil
end

-- Staff and live checks only: the lock a spec makes, solution and all. Never sent to a client.
function describeLock(spec)
    if not salt or type(spec) ~= "table" then
        return false
    end
    return tumbler.generate(spec.tier, seedOf(tostring(spec.lockKey) .. ":" .. tostring(spec.seed or "")))
end

-- a click reaches the hand late by the connection's delay: the notch after it lasts that much longer
local function graceFor(player)
    return math.min(250, getPlayerPing(player) or 0)
end

net.handler("lockpickActed", function(player, seq, kind, value)
    local session = sessions[player]
    if not session or session.kind ~= "pick" then
        return
    end
    seq = tonumber(seq)
    if not seq or seq ~= seq or seq <= session.seq or type(kind) ~= "string" then
        return
    end
    session.seq = seq
    if not stillThere(player, session, false) then
        return finish(player, "invalid", "MOVED")
    end
    local lock, state, mods = session.lock, session.state, session.mods
    local now = getTickCount()
    local function felt(feel, pin, notch, stepMs)
        local creak = math.max(0, state.tension - select(2, tumbler.band(lock, mods)))
        local hint = mods.assisted and tumbler.bindingPin(lock, state, mods) or false
        local grip = tumbler.grip(lock, state, mods) or false
        triggerClientEvent(
            player,
            "lockpickFelt",
            player,
            seq,
            feel,
            pin or 0,
            notch or 0,
            stepMs or 0,
            creak,
            hint,
            grip
        )
    end

    if kind == "tension" then
        if mods.assisted then
            return
        end
        value = tonumber(value)
        if not value or value ~= value then
            return
        end
        value = math.max(state.tension - 2, math.min(state.tension + 2, math.floor(value)))
        local freed = tumbler.setTension(lock, state, value, mods)
        if state.tension < lock.lo then
            session.dropAt = math.max(session.dropAt, now - mods.dropMs / 2)
        end
        local _, hi = tumbler.band(lock, mods)
        if state.tension > hi then
            noise(session, "creak")
        end
        return felt(freed and "freed" or "tension", 0, state.tension)
    elseif kind == "lift" then
        local pin = tonumber(value)
        if not pin or pin ~= pin then
            return
        end
        pin = math.floor(pin)
        if pin < 1 or pin > lock.pins then
            return
        end
        local lifting = state.lift
        if lifting and lifting.pin == pin and now - session.liftAt < session.stepMs * 0.6 then
            return -- a hand cannot lift faster than the pin moves
        end
        if lifting and lifting.pin ~= pin then
            tumbler.release(lock, state, mods)
        end
        local feel, notch = tumbler.lift(lock, state, pin, mods)
        session.liftAt = now
        if feel == "snap" then
            noise(session, "snap")
            felt("snap", pin, notch)
            return finish(player, "snapped", "SNAPPED")
        end
        local stepMs = tumbler.stepMs(feel == "spring" and "spring" or "bind")
        if feel == "click" or feel == "false" then
            stepMs = stepMs + graceFor(player)
            noise(session, "click")
        elseif feel == "overset" then
            noise(session, "overset")
        end
        session.stepMs = stepMs
        return felt(feel, pin, notch, stepMs)
    elseif kind == "release" then
        local result, pin = tumbler.release(lock, state, mods)
        if result == "set" then
            noise(session, "set")
        end
        felt(result, pin, 0)
        if tumbler.opened(lock, state) then
            finish(player, "opened")
        end
    end
end, { rate = 20 })

net.handler("lockpickLeft", function(player)
    if sessions[player] then
        finish(player, "cancelled")
    end
end, { rate = 3 })

addEventHandler("onPlayerQuit", root, function()
    if sessions[source] then
        finish(source, "cancelled", "QUIT")
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if sessions[source] then
        finish(source, "invalid", "DIED")
    end
end)

addEventHandler("onResourceStart", resourceRoot, loadSalt)

addEventHandler("onResourceStop", resourceRoot, function()
    local players = {}
    for player in pairs(sessions) do
        players[#players + 1] = player
    end
    for _, player in ipairs(players) do
        finish(player, "cancelled", "RESTART")
    end
end)
