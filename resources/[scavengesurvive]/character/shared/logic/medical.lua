-- Treatment, infection and drugs (#94; upstream itemtype/medical.pwn, item/pills.pwn, item/injector.pwn,
-- char/infection.pwn, char/drugs.pwn, char/drugfx.pwn). Pure: the character resource owns the state, items runs the
-- hold actions and calls treat() at the end of one.
local M = {}

-- M.tr(key): a label word in the reader's language; the client sets it to lib lang.text, identity elsewhere (treat()'s
-- messages hold keys that the server translates for each reader)
M.tr = function(s)
    return s
end
local function tr(s)
    return M.tr(s)
end

M.HEAL_MS = 4000 -- HEAL_PROGRESS_MAX
M.REVIVE_MS = 6000 -- REVIVE_PROGRESS_MAX, on a knocked-out patient
M.PILL_MS = 1000
M.INJECT_MS = 1000
M.DRUG_MS = 300000 -- every DefineDrugType in init.pwn
M.DRUGS = { "Antibiotic", "Painkill", "Lsd", "Air", "Morphine", "Adrenaline", "Heroin" }
M.BAG_DRUGS = { "Antibiotic", "Painkill", "Morphine", "Adrenaline" } -- a looted Doctor's Bag's drug
M.PILLS = { "Antibiotics", "Painkiller", "LSD" } -- PILL_TYPE_* 0..2
M.INJECTIONS = { "Morphine", "Adrenaline", "Heroin" } -- INJECT_TYPE_* 1..3, "Empty" is 0
M.INJECTION_DRUG = { Empty = "Air", Morphine = "Morphine", Adrenaline = "Adrenaline", Heroin = "Heroin" }
-- The drug, pill and injector ids above are data (item data JSON, characters.drugs, comparisons); the player reads
-- these texts instead, through drugText.
-- lang:begin
M.NAMES = {
    Antibiotic = "common.drugs.antibiotic",
    Painkill = "common.drugs.painkill",
    Lsd = "items.drug.lsd",
    Air = "common.drugs.air",
    Morphine = "character.drugs.morphine",
    Adrenaline = "character.drugs.adrenaline",
    Heroin = "common.drugs.heroin",
    Antibiotics = "character.pills.antibiotics",
    Painkiller = "character.pills.painkiller",
    LSD = "character.pills.lsd",
    Empty = "items.inventory.empty",
}
-- lang:end

-- the text key of a drug, pill or injection id (the id itself when it has none)
function M.drugText(id)
    return M.NAMES[id] or tostring(id)
end
M.HEALING = { Bandage = true, Medkit = true, DoctorBag = true, AntiSepBandage = true }

-- The hold an item starts (nil: not a treatment) and the skill that shortens it.
function M.holdFor(uname, patientKnockedOut)
    if M.HEALING[uname] then
        return patientKnockedOut and M.REVIVE_MS or M.HEAL_MS, "Medical"
    end
    if uname == "Pills" then
        return M.PILL_MS
    end
    if uname == "AutoInjec" then
        return M.INJECT_MS
    end
end

-- Pills only treat yourself; the others reach a player next to you.
function M.canTreatOthers(uname)
    return uname ~= "Pills"
end

-- Every bandage and the medkit: b -= b x (1.0091 - b)^2.1, nothing under 0.005 (the two decimals the
-- inventory shows: a bleed that reads 0.00 has stopped).
function M.reduceBleed(b)
    b = tonumber(b) or 0
    if b <= 0 then
        return 0
    end
    b = b - b * (1.0091 - b) ^ 2.1
    return b < 0.005 and 0 or b
end

-- Loot data for the three items that carry one (upstream OnItemCreate when GetItemLootIndex != -1); rng(a, b) is
-- math.random. Returns the JSON text or nil.
function M.lootData(uname, rng)
    if uname == "DoctorBag" then
        return string.format('{"charges":%d,"drug":"%s"}', rng(1, 3), M.BAG_DRUGS[rng(1, #M.BAG_DRUGS)])
    end
    if uname == "Pills" then
        return string.format('{"pill":"%s"}', M.PILLS[rng(1, #M.PILLS)])
    end
    if uname == "AutoInjec" then
        return string.format('{"inject":"%s"}', M.INJECTIONS[rng(1, #M.INJECTIONS)])
    end
end

-- What an item without loot data holds (crafted, staff-given): upstream's zeroed array data.
function M.pill(data)
    local p = type(data) == "table" and data.pill
    return (p == "Painkiller" or p == "LSD") and p or "Antibiotics"
end

function M.injection(data)
    local i = type(data) == "table" and data.inject
    return M.INJECTION_DRUG[i] and i or "Empty"
end

-- The name extra upstream's OnItemNameRender shows: "Pills (LSD)", "Doctor's Bag (2/3, Morphine)".
function M.label(uname, name, data)
    if uname == "Pills" then
        return string.format("%s (%s)", name, tr(M.drugText(M.pill(data))))
    end
    if uname == "AutoInjec" then
        return string.format("%s (%s)", name, tr(M.drugText(M.injection(data))))
    end
    if uname == "DoctorBag" and type(data) == "table" and (tonumber(data.charges) or 0) > 0 then
        return string.format("%s (%d/3, %s)", name, tonumber(data.charges), tr(M.drugText(data.drug or "?")))
    end
    return name
end

function M.needsTreatment(uname, data, patient)
    local bleed = tonumber(patient.bleed) or 0
    local wounds = (tonumber(patient.wounds) or 0) > 0
    local infection = patient.infection or {}
    local reducesBleed = bleed > 0 and M.reduceBleed(bleed) < bleed

    if uname == "Bandage" then
        return reducesBleed
    elseif uname == "AntiSepBandage" then
        return reducesBleed or infection.wound == true
    elseif uname == "Medkit" then
        return reducesBleed or wounds
    elseif uname == "DoctorBag" then
        return bleed > 0
            or wounds
            or infection.wound == true
            or (type(data) == "table" and data.drug == "Antibiotic" and infection.food == true)
    elseif uname == "Pills" then
        local pill = M.pill(data)
        if pill == "Antibiotics" then
            return infection.food == true or infection.wound == true
        end
        return pill == "LSD" or (tonumber(patient.hp) or 100) < 100
    elseif uname == "AutoInjec" then
        return M.injection(data) ~= "Empty"
    end
    return false
end

-- The end of a treatment hold. patient = { bleed, wounds, infection = { food, wound }, knockedOut };
-- self = the healer treats themselves; rng() in [0,1) and rngInt(a, b) like math.random.
-- Returns { used, consume, data, bleed, removeWounds, infect = { food, wound } (booleans to set), drug, hp, wake,
-- messages } where used = false means nothing happened (the item stays as it is); each message is
-- { kind = "bleed" | "healed" | "infected", English format template, arguments... }.
function M.treat(uname, data, patient, self, rng, rngInt)
    local r = { used = false, consume = false, infect = {}, messages = {} }
    if not M.needsTreatment(uname, data, patient) then
        return r
    end
    local bleed = tonumber(patient.bleed) or 0

    local function cutBleed()
        local reduced = M.reduceBleed(bleed)
        if reduced < bleed then
            r.bleed = reduced
            r.messages[#r.messages + 1] = { "bleed", tr("character.medical.bleedReduced"), bleed, r.bleed }
            return true
        end
        return false
    end

    local function healWounds(n)
        r.removeWounds = n
        r.messages[#r.messages + 1] = { "healed", tr("character.medical.woundsHealed"), n }
    end

    if uname == "Bandage" then
        if cutBleed() then
            r.used, r.consume = true, true
            -- upstream infected the healer (SetPlayerInfectionIntensity(playerid, ...)): the port infects the patient
            if rng() < 0.33 then
                r.infect.wound = true
                r.messages[#r.messages + 1] = { "infected", tr("character.medical.infected") }
            end
        end
    elseif uname == "AntiSepBandage" then
        local cut = cutBleed()
        local cured = patient.infection and patient.infection.wound
        -- upstream cured the healer's wound infection and kept the bandage when nobody bled: the port cures the
        -- patient and spends the bandage on either effect
        if cured then
            r.infect.wound = false
        end
        r.used = cut or cured or false
        r.consume = r.used
    elseif uname == "Medkit" then
        cutBleed()
        if patient.wounds and patient.wounds > 0 then
            healWounds(self and rngInt(1, 2) or rngInt(2, 3))
        end
        r.used, r.consume = true, true
    elseif uname == "DoctorBag" then
        if patient.wounds and patient.wounds > 0 then
            healWounds(self and rngInt(1, 2) or rngInt(3, 5))
        end
        r.bleed = 0
        r.infect.wound = false
        local charges = type(data) == "table" and tonumber(data.charges) or 0
        local drug = type(data) == "table" and data.drug or nil
        r.drug = M.isDrug(drug) and drug or nil
        -- the bag's own cure is the wound; an Antibiotic charge also ends a food infection, as the pills do
        if r.drug == "Antibiotic" then
            r.infect.food = false
        end
        r.used = true
        if charges > 1 then
            r.data = { charges = charges - 1, drug = drug }
        else
            r.consume = true
        end
    elseif uname == "Pills" then
        local pill = M.pill(data)
        r.used, r.consume = true, true
        if pill == "Antibiotics" then
            r.infect.food = false
            if rng() < 0.5 then
                r.infect.wound = false
            end
            r.drug = "Antibiotic"
        elseif pill == "Painkiller" then
            r.hp = 10
            r.drug = "Painkill"
        else
            r.drug = "Lsd"
        end
    elseif uname == "AutoInjec" then
        local kind = M.injection(data)
        r.used = true
        r.drug = M.INJECTION_DRUG[kind]
        r.data = { inject = "Empty" }
        -- injector.pwn: adrenaline wakes a knocked-out player, but not yourself
        r.wake = kind == "Adrenaline" and not self and patient.knockedOut == true
    end
    return r
end

-- Drugs: { [name] = ms left }. Taking a drug again adds its duration (upstream wore it off after the base duration
-- from the first dose, ADR 0007); a loaded character keeps what was left.
function M.isDrug(name)
    for _, d in ipairs(M.DRUGS) do
        if d == name then
            return true
        end
    end
    return false
end

function M.applyDrug(drugs, name, ms)
    if not M.isDrug(name) then
        return false
    end
    drugs[name] = (drugs[name] or 0) + (tonumber(ms) or M.DRUG_MS)
    return true
end

-- Counts every active drug down by dtMs; returns the names that wore off, in M.DRUGS order.
function M.tickDrugs(drugs, dtMs)
    local off = {}
    for _, name in ipairs(M.DRUGS) do
        local left = drugs[name]
        if left then
            left = left - dtMs
            if left <= 0 then
                drugs[name] = nil
                off[#off + 1] = name
            else
                drugs[name] = left
            end
        end
    end
    return off
end

-- characters.drugs: [["Morphine",245000],...]; names are [%a] only.
function M.encodeDrugs(drugs)
    local parts = {}
    for _, name in ipairs(M.DRUGS) do
        if drugs[name] then
            parts[#parts + 1] = string.format('["%s",%d]', name, math.floor(drugs[name]))
        end
    end
    return "[" .. table.concat(parts, ",") .. "]"
end

function M.decodeDrugs(list)
    local drugs = {}
    if type(list) ~= "table" then
        return drugs
    end
    for _, pair in ipairs(list) do
        local name, ms = type(pair) == "table" and pair[1], type(pair) == "table" and tonumber(pair[2])
        if M.isDrug(name) and ms and ms > 0 then
            drugs[name] = math.min(ms, M.DRUG_MS * 12)
        end
    end
    return drugs
end

-- characters.infection: bit 0 food, bit 1 wound.
function M.encodeInfection(inf)
    return (inf.food and 1 or 0) + (inf.wound and 2 or 0)
end

function M.decodeInfection(v)
    v = math.floor(tonumber(v) or 0)
    return { food = v % 2 == 1, wound = math.floor(v / 2) % 2 == 1 }
end

-- The camera shake infection.pwn drives through the drunk level: 5000 for a while, then off; it shakes again
-- after 500 x hp ms and settles after 100 x (120 - hp) ms. Morphine, Adrenaline, Air, Painkill and Antibiotic
-- hold it off, and so does LSD. Returns the drunk level to set, or nil to leave it, given the current one and
-- the ms since the last change.
function M.infectionShake(infection, drugs, hp, drunk, sinceMs)
    if not (infection.food or infection.wound) then
        return nil
    end
    if drugs.Morphine or drugs.Adrenaline or drugs.Air or drugs.Painkill or drugs.Antibiotic or drugs.Lsd then
        return nil
    end
    if drunk == 0 then
        return sinceMs > 500 * hp and 5000 or nil
    end
    return sinceMs > 100 * (120 - hp) and 0 or nil
end

-- The drunk level drugs hold (drugfx.pwn, bleed.pwn), in the client's upstream units (it divides by 200, capped
-- at 255). Air, then Morphine, then Heroin. Nil when none does.
function M.drugDrunk(drugs)
    if drugs.Air then
        return 100000
    end
    if drugs.Morphine then
        return 8000
    end
    if drugs.Heroin then
        return 4500
    end
end

-- The sky LSD and Heroin force. 21 and 22 are the game's extra-colour weathers (eWeatherType, the slots missions
-- use for an unnatural grade). { hour, minute, weather } or nil. LSD wins when both are up.
function M.drugSky(drugs)
    if drugs.Lsd then
        return { 22, 3, 21 }
    end
    if drugs.Heroin then
        return { 1, 0, 22 }
    end
end

-- While Antibiotic is up, every 30 s it tries the infections again. True when this tick crossed a boundary and
-- the drug is still up (wearing off is not a dose).
M.ANTIBIOTIC_ROLL_MS = 30000

function M.antibioticCrossed(before, after)
    before, after = tonumber(before), tonumber(after)
    if not before or not after or after <= 0 then
        return false
    end
    -- A dose starts on an exact multiple of the step, so compare the ms just under each end. The first
    -- second of a dose is not a roll; the one that lands on the next multiple is.
    local step = M.ANTIBIOTIC_ROLL_MS
    return math.floor((before - 1) / step) ~= math.floor((after - 1) / step)
end

-- infect = { food, wound } booleans to set. Food clears on half of the rolls, a wound on a quarter. rng() in [0,1).
function M.antibioticRoll(infection, rng)
    local infect = {}
    infection = infection or {}
    if infection.food and rng() < 0.5 then
        infect.food = false
    end
    if infection.wound and rng() < 0.25 then
        infect.wound = false
    end
    return infect
end

-- Adrenaline's come-down, in memory only (a relog drops it). The client counts this down from the stats sync.
M.CRASH_MS = 20000
M.CRASH_SWAY = 2400 -- upstream units: the client divides by 200, so the camera sway is 12

-- What the client draws, from CPostEffects (colour filter, heat haze, grain) and the timecycle grade.
-- drugs = { [name] = ms }, crashMs left on the come-down, nowMs the client's clock (the LSD pulse).
-- A false channel means "put the game's own value back". haze is the setHeatHaze argument list.
-- grain and blur are 0..255 (0 puts them back). drunk is the sway in upstream units, or nil.
function M.picture(drugs, crashMs, nowMs)
    drugs = drugs or {}
    local crash = (tonumber(crashMs) or 0) > 0 and not drugs.Adrenaline
    local p = {
        weather = M.drugSky(drugs),
        gradient = false,
        filter = false,
        haze = false,
        grain = 0,
        blur = 0,
        sun = false,
        illumination = false,
        sprites = false,
        fog = false,
        farClip = false,
        drunk = M.drugDrunk(drugs),
    }
    if drugs.Air then
        p.grain = math.max(p.grain, 180)
        p.blur = math.max(p.blur, 80)
    end
    if drugs.Heroin then
        p.grain = math.max(p.grain, 80)
        p.blur = math.max(p.blur, 40)
        p.fog = 50
        p.farClip = 180
    end
    if drugs.Morphine then
        p.blur = math.max(p.blur, 50)
    end
    if crash then
        p.grain = math.max(p.grain, 60)
        p.blur = math.max(p.blur, 30)
        p.farClip = p.farClip and math.min(p.farClip, 250) or 250
        if not p.drunk then
            p.drunk = M.CRASH_SWAY
        end
    end
    -- HeatHazeFXInit's presets: Air is type 0 (chunky blocks), LSD type 4 (a jumping horizontal tear),
    -- Heroin type 1 (wide slow bands). Air wins, then LSD, then Heroin.
    if drugs.Air then
        p.haze = { 80, 0, 12, 18, 47, 47, 50, 50 }
    elseif drugs.Lsd then
        p.haze = { 150, 1, 5, 8, 60, 24, 62, 24 }
    elseif drugs.Heroin then
        p.haze = { 32, 0, 6, 10, 100, 52, 100, 60 }
    end
    if drugs.Lsd then
        p.sun = 2
    elseif drugs.Adrenaline and not crash then
        p.sun = 1.5
    end
    if drugs.Adrenaline and not crash then
        p.illumination = 1.2
        p.sprites = 1.5
    end
    -- Colour filter, strongest first. Two additive passes (CPostEffects::ColourFilter). LSD pulses over 8 s.
    local wave = 0.5 + 0.5 * math.sin(((tonumber(nowMs) or 0) % 8000) / 8000 * math.pi * 2)
    if drugs.Air then
        p.filter = { 140, 160, 180, 50, 80, 90, 110, 30 }
    elseif drugs.Lsd then
        local a = math.floor(25 + 55 * wave)
        p.filter = {
            math.floor(40 + 140 * wave),
            math.floor(30 + 50 * (1 - wave)),
            math.floor(180 - 120 * wave),
            a,
            math.floor(160 - 100 * wave),
            math.floor(40 + 140 * wave),
            math.floor(60 + 80 * (1 - wave)),
            math.floor(a * 0.65),
        }
        p.gradient = {
            math.floor(40 + 140 * wave),
            20,
            math.floor(150 - 90 * wave),
            math.floor(20 + 40 * (1 - wave)),
            10,
            math.floor(70 + 50 * wave),
        }
    elseif drugs.Morphine then
        p.filter = { 180, 140, 80, 35, 120, 80, 40, 20 }
    elseif drugs.Heroin then
        p.filter = { 90, 60, 70, 40, 40, 20, 30, 25 }
    elseif drugs.Adrenaline and not crash then
        p.filter = { 200, 200, 180, 25, 160, 160, 140, 15 }
    elseif drugs.Antibiotic then
        p.filter = { 160, 190, 210, 20, 120, 150, 180, 12 }
    end
    return p
end

-- brightness.pwn: Painkill and Adrenaline hide the low-HP darkness.
function M.hidesDarkness(drugs)
    return drugs.Painkill ~= nil or drugs.Adrenaline ~= nil
end

return M
