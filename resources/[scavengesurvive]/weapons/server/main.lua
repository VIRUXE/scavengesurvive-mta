local net = loadstring(exports.lib:getModule("net"), "=lib/net.lua")()
local log = loadstring(exports.lib:getModule("log"), "=lib/log.lua")()
local db = loadstring(exports.lib:getModule("db"), "=lib/db.lua")()
local wound
do
    local f = fileOpen("shared/logic/wound.lua", true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    wound = assert(loadstring(src, "=weapons/shared/logic/wound.lua"))()
end

local MAX_LOSS = 200
local typeCache = {}
local lastHit = {} -- lastHit[attacker][victim] = tick of the last accepted hit
local settings = {} -- gamemode settings map (db.settings): vehicles.damage_bleed_mult, vehicles.damage_knock_mult

addEventHandler("onResourceStart", resourceRoot, function()
    if db.connect("weapons") then
        db.settings(function(map)
            settings = map
        end)
    end
end)

local function itemType(uname)
    if typeCache[uname] == nil then
        typeCache[uname] = exports.data:itemType(uname) or false
    end
    return typeCache[uname] or nil
end

local function isPlayer(e)
    return isElement(e) and getElementType(e) == "player"
end

-- a report the server refused (combat.hitRejected). Level warn for what only a modified client sends, debug for what
-- lag explains; the debug ones allocate nothing while the level is off.
local function reject(level, reason, attacker, victim, weapon, distance, loss)
    if level == "debug" and not log.enabled("debug") then
        return
    end
    log.event("combat.hitRejected", {
        reason = reason,
        attacker = attacker,
        victim = victim,
        weapon = weapon,
        distance = distance,
        loss = loss,
    }, level)
end

local function report(victim, bleed, hp, bodypart)
    triggerClientEvent(victim, "woundInflicted", victim, bleed, hp, bodypart)
end

-- the wound's knockout roll (upstream damage.pwn:130-153) from the stats after the wound: the body part scales
-- knockMult, a hat softens a headshot's chance, duration and chance grow with the wound count and the total bleed
local function rollKnockout(victim, knockMult, bodypart, by)
    knockMult = tonumber(knockMult) or 0
    if knockMult <= 0 then
        return
    end
    local st = exports.character:getStats(victim)
    if not st or st.hp <= 0 then
        return
    end
    local km = knockMult
    if bodypart == 9 and getElementData(victim, "items.hat") then
        km = km * 0.4
    end
    local chance = wound.knockoutChance(km, bodypart, st.wounds, st.bleed)
    if exports.character:hasDrug(victim, "Heroin") then
        chance = chance * 0.5 -- the nod: a hit is half as likely to drop you
    end
    if math.random() * 100 < chance then
        local koMs = wound.knockoutDuration(knockMult, bodypart, st.wounds, st.bleed, st.hp)
        if koMs > 0 then
            exports.character:knockOutPlayer(victim, koMs, by)
        end
    end
end

-- the vehicle behind a ram or run-over report: MTA names the vehicle as the attacker, a player when it is the driver
local function rammingVehicle(attacker)
    if not isElement(attacker) then
        return nil
    end
    local kind = getElementType(attacker)
    if kind == "vehicle" then
        return attacker
    elseif kind == "player" then
        return getPedOccupiedVehicle(attacker)
    end
    return nil
end

-- a player the wound is credited to (kill, combat window): alive, in the game, not the victim, not staff on duty,
-- not knocked out (upstream PlayerInflictWound drops a knocked-out issuer)
local function creditable(victim, player)
    if not isPlayer(player) or player == victim then
        return nil
    end
    if not exports.character:getCharacterId(player) or isPedDead(player) then
        return nil
    end
    if getElementData(player, "staff.duty") == true or exports.character:isKnockedOut(player) then
        return nil
    end
    return player
end

-- Damage no held item is behind (upstream damage-world.pwn, damage-vehicle.pwn, damage-explosive.pwn): a fall,
-- drowning, fire, a vehicle ram and an explosion. The ram is the driver's wound (its speed, their kill), an
-- explosion its creator's when MTA names a player; everything else only hurts the reporter.
local function nonFirearm(victim, attacker, weapon, loss)
    -- staff on duty are out of the game (upstream IsPlayerOnAdminDuty returns before any of these)
    if getElementData(victim, "staff.duty") == true then
        return
    end
    -- just moved by a staff teleport or seat warp (staff ctx.teleportGrace): a ram or fall then is the warp not
    -- having synced yet (a moving vehicle running into the ped), not something that happened to the character
    local grace = getElementData(victim, "staff.teleportGrace")
    if (weapon == 49 or weapon == 50 or weapon == 54) and grace and getTickCount() < grace then
        return
    end
    local ctx = {}
    local credit
    if weapon == 49 or weapon == 50 then
        local veh = rammingVehicle(attacker)
        ctx.velocity = wound.velocity(getElementVelocity(veh or victim))
        ctx.bleedMult = tonumber(settings["vehicles.damage_bleed_mult"])
        ctx.knockMult = tonumber(settings["vehicles.damage_knock_mult"])
        credit = veh and creditable(victim, getVehicleController(veh)) or nil
    elseif wound.isExplosion(weapon) then
        credit = creditable(victim, attacker)
    end
    local w = wound.nonFirearm(weapon, loss, ctx)
    if not w then
        return
    end
    if w.knockoutMs and w.knockoutMs > 0 then
        exports.character:knockOutPlayer(victim, w.knockoutMs, credit)
    end
    if w.hp <= 0 and w.bleed <= 0 then
        return
    end
    exports.character:applyWound(victim, w.bleed, w.hp, credit or false, w.cause, w.wound and w.bodypart or nil)
    rollKnockout(victim, w.knockMult, w.bodypart, credit)
    report(victim, w.bleed, w.hp, w.bodypart)
    if credit and log.enabled("debug") then
        local vx, vy, vz = getElementPosition(victim)
        log.event("combat.hit", {
            attacker = credit,
            victim = victim,
            weapon = weapon,
            loss = loss,
            cause = w.cause,
            velocity_kmh = ctx.velocity,
            bleed = w.bleed,
            hp = w.hp,
            x = vx,
            y = vy,
            z = vz,
        }, "debug")
    end
end

-- bleed for a player hit, or nil when the attacker's held item does not justify the reported weapon.
-- Three melee shapes exist in the converted item types:
--   * custom melee (Wrench, Crowbar, ...): melee = true, baseWeapon = 0, bleed in categoryData.bleed;
--     GTA reports weapon 0 (fist), so any fist hit while holding one uses its bleed;
--   * vanilla GTA melee (Knife, Bat, Katana, ... baseWeapon 1..15): upstream stores the bleed rate in
--     muzzleVelocity (knockout in magSize) with melee = false and calibre = nil; GTA reports the
--     baseWeapon id, so they are matched like a firearm (getPedWeapon == baseWeapon == weapon) but take
--     the melee bleed path (no distance falloff);
--   * firearms: calibre bleed x muzzle-velocity falloff over distance.
local function hitBleed(attacker, weapon, dist)
    local held = exports.items:getHeld(attacker)
    local t = held and itemType(held.uname)
    local cd = t and t.category == "weapon" and t.categoryData or nil
    if weapon == 0 then
        if cd and cd.melee then
            return cd.bleed, tonumber(cd.knockout) or 1.0
        end
        return wound.FIST_BLEED, wound.FIST_KNOCK
    end
    if not cd or cd.melee or cd.baseWeapon ~= weapon then
        return nil
    end
    if wound.isMeleeWeapon(weapon) then
        return cd.muzzleVelocity, (tonumber(cd.magSize) or 0) / 10.0
    end
    local mag = held.data and held.data.mag
    if mag ~= nil and (tonumber(mag) or 0) <= 0 then
        return nil
    end
    local calibreBleed = exports.data:calibreBleed(cd.calibre) or 0.25
    local ammoUname = held.data and held.data.ammoItem
    local ammoDef = ammoUname and itemType(ammoUname) or nil
    local ammoBleedMult = (ammoDef and ammoDef.categoryData and tonumber(ammoDef.categoryData.bleedMult)) or 1.0
    local ammoKoMult = (ammoDef and ammoDef.categoryData and tonumber(ammoDef.categoryData.koMult)) or 1.0
    return wound.firearm(cd.muzzleVelocity, dist, calibreBleed, ammoBleedMult),
        wound.firearmKnock(cd.muzzleVelocity, dist, ammoKoMult)
end

-- the penetration of the ammo loaded in the attacker's weapon (upstream GetAmmoTypePenetration), nil without one
local function ammoPenetration(attacker)
    local held = exports.items:getHeld(attacker)
    local uname = held and held.data and held.data.ammoItem
    local def = uname and itemType(uname) or nil
    return def and def.categoryData and tonumber(def.categoryData.penetration) or nil
end

net.handler("weaponHitReported", function(victim, attacker, weapon, bodypart, loss)
    local issuer = isPlayer(attacker) and attacker
        or (isElement(attacker) and getElementType(attacker) == "vehicle" and getVehicleController(attacker))
    if
        getElementData(victim, "auth.reauthProtection")
        or (issuer and getElementData(issuer, "auth.reauthProtection"))
    then
        return
    end
    weapon, bodypart, loss = tonumber(weapon), tonumber(bodypart) or 3, tonumber(loss) or 0
    if not weapon or loss < 0 or loss > MAX_LOSS then
        return reject("warn", loss > MAX_LOSS and "maxLoss" or "invalid", attacker, victim, weapon, nil, loss)
    end
    if not exports.character:getCharacterId(victim) or isPedDead(victim) then
        return reject("debug", "victimDead", attacker, victim, weapon)
    end
    -- a fall, drowning, fire, a ram or an explosion: no held item justifies them, so they take their own path
    -- (nonFirearm), where only a ram's driver or an explosion's creator gets the kill
    if not isPlayer(attacker) or attacker == victim or wound.isEnvironmental(weapon) then
        return nonFirearm(victim, attacker, weapon, loss)
    end
    if not exports.character:getCharacterId(attacker) or isPedDead(attacker) then
        return reject("debug", "attackerDead", attacker, victim, weapon)
    end
    if exports.character:isKnockedOut(attacker) then
        return reject("warn", "knockedOut", attacker, victim, weapon)
    end
    -- staff on duty may shoot but not punch (staff client swallows the fire key with nothing in hand)
    if weapon == 0 and getElementData(attacker, "staff.duty") == true then
        return reject("debug", "staffDutyFist", attacker, victim, weapon)
    end
    if exports.character:isPlayerCuffed(attacker) then
        return reject("warn", "cuffed", attacker, victim, weapon)
    end
    if getElementDimension(attacker) ~= getElementDimension(victim) then
        return reject("warn", "dimension", attacker, victim, weapon)
    end
    -- staff on duty (staff resource, upstream TogglePlayerAdminDuty) are out of the game: no wounds from players
    if getElementData(victim, "staff.duty") == true then
        return reject("debug", "staffDuty", attacker, victim, weapon)
    end

    local now = getTickCount()
    local pairs_ = lastHit[attacker]
    if not pairs_ then
        pairs_ = {}
        lastHit[attacker] = pairs_
    end
    if pairs_[victim] and now - pairs_[victim] < wound.cooldown(weapon) then
        return
    end

    local ax, ay, az = getElementPosition(attacker)
    local vx, vy, vz = getElementPosition(victim)
    local dist = getDistanceBetweenPoints3D(ax, ay, az, vx, vy, vz)
    if not wound.inRange(weapon, dist) then
        return reject("warn", "range", attacker, victim, weapon, dist)
    end
    if weapon > 0 and getPedWeapon(attacker) ~= weapon then
        return reject("debug", "weaponMismatch", attacker, victim, weapon, dist)
    end
    -- a charged Stun Gun in hand knocks out instead of wounding (items/server/smallitems.lua, #136)
    if weapon == 0 and exports.items:meleeHit(attacker, victim) == true then
        pairs_[victim] = now
        return
    end

    local bleed, knockMult = hitBleed(attacker, weapon, dist)
    if not bleed or bleed <= 0 then
        return reject("debug", "noBleed", attacker, victim, weapon, dist)
    end
    -- a Shield in the victim's hand or on their back stops the shot (item/shield.pwn, #137)
    local where = getElementData(victim, "items.held") == "Shield" and "held"
        or getElementData(victim, "items.holster") == "Shield" and "holster"
    if where then
        local _, _, facing = getElementRotation(victim)
        if wound.shieldBlocks(where, bodypart, isPedDucked(attacker), facing, vx, vy, ax, ay) then
            pairs_[victim] = now
            return
        end
    end
    pairs_[victim] = now
    bleed = wound.bodypartBleed(bleed, bodypart)
    -- worn Armour takes a chest shot: the ammo's penetration cuts the bleed and the armour's points drain (#155)
    if bodypart == 3 and weapon > 0 and getElementData(victim, "items.armour") then
        local penetration = ammoPenetration(attacker)
        if penetration then
            bleed = exports.items:armourHit(victim, bleed, penetration)
        end
    end
    local hp = wound.hpLoss(bleed)
    -- the body's reason (#139)
    exports.character:applyWound(victim, bleed, hp, attacker, wound.killCause(weapon), bodypart)
    rollKnockout(victim, knockMult, bodypart, attacker)
    report(victim, bleed, hp, bodypart)
    if bodypart == 9 then
        exports.items:popHeadgear(victim) -- the hat and mask fall off (char/headgear-pop.pwn, #137)
    end
    if log.enabled("debug") then
        log.event("combat.hit", {
            attacker = attacker,
            victim = victim,
            weapon = weapon,
            bodypart = bodypart,
            loss = loss,
            distance = dist,
            bleed = bleed,
            hp = hp,
            x = vx,
            y = vy,
            z = vz,
        }, "debug")
    end
end, { rate = 15 })

addEventHandler("onPlayerQuit", root, function()
    lastHit[source] = nil
    for _, victims in pairs(lastHit) do
        victims[source] = nil
    end
end)
