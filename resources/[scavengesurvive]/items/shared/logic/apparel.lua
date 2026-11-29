-- Pure logic for wearable apparel items (hats, masks, armour, holsters, bags).
-- Provides slot resolution, wearable checks, and default bone attach matrices.
local M = {}

local HATS = {
    HelmArmy = true,
    PoliceHelm = true,
    PoliceCap = true,
    CaptainsCap = true,
    SwatHelmet = true,
    TopHat = true,
    CowboyHat = true,
    TruckCap = true,
    BoaterHat = true,
    BowlerHat = true,
    XmasHat = true,
    Beanie = true,
    StrawHat = true,
    WitchesHat = true,
    PizzaHat = true,
    FlameHelm = true,
    MotocrossHelm = true,
    RedMotoHelm = true,
    WhiteMotoHelm = true,
    PurpleMotoHelm = true,
}

-- Hats cut off the skins that model their own headgear (tools/port_hats.py, #77). The mesh keeps the ped's head
-- space with the Head bone at the origin, so every skin wears it at zero offset on the head bone; a skin that
-- still needs a nudge gets an OVERRIDES row from the studio.
local CUT_HATS = {
    SheriffHat = true,
    FireHelmet = true,
    GardenerHat = true,
    PilotCap = true,
    MotoHelmet = true,
    RanchHat = true,
    GolfCap = true,
    BurgerHat = true,
    BucketHat = true,
}

local MASKS = {
    GasMask = true,
    HalfRespirator = true,
    DustMask = true,
    HockeyMask = true,
    ZorroMask = true,
    PussyMask = true,
    DevilMask = true,
    BandanaBl = true,
    BandanaGr = true,
    BandanaWh = true,
    BandanaPat = true,
}

-- Goggles (shared/logic/goggles.lua): GTA's own goggle models, worn over the eyes whatever the hat and the mask
local EYES = {
    NightVision = true,
    ThermalVision = true,
}

local ARMOUR = {
    Armour = true,
    SpecialArmour = true,
    Torso = true,
}

local BAGS = {
    Satchel = true,
    Backpack = true,
    LargeBackpack = true,
    Daypack = true,
    MediumBag = true,
    Rucksack = true,
    ParaBag = true,
    HeartShapedBox = true,
}

-- Holstered weapons: map uname to { bone = 1 (spine) or 8 (thigh), offsets = {x,y,z,rx,ry,rz} }
local HOLSTER_THIGH = { 0.061868, 0.008748, 0.136682, 254.87, 0.32, 0.18 }
local HOLSTER_SPINE = { 0.214089, -0.126031, 0.114131, 0.0, 159.52, 0.0 }

local HOLSTERS = {
    -- Thigh / Handguns & Small
    M9Pistol = { bone = 8, offsets = HOLSTER_THIGH },
    M9PistolSD = { bone = 8, offsets = HOLSTER_THIGH },
    DesertEagle = { bone = 8, offsets = HOLSTER_THIGH },
    Sawnoff = { bone = 8, offsets = HOLSTER_THIGH },
    Mac10 = { bone = 8, offsets = HOLSTER_THIGH },
    Tec9 = { bone = 8, offsets = HOLSTER_THIGH },
    StunGun = { bone = 8, offsets = HOLSTER_THIGH },
    Baton = { bone = 8, offsets = HOLSTER_THIGH },
    DogsBreath = { bone = 8, offsets = { 0.176, -0.005, 0.063, -14.5, -0.9, 1.1 } },

    -- Spine / Long weapons
    PumpShotgun = { bone = 1, offsets = HOLSTER_SPINE },
    Spas12 = { bone = 1, offsets = HOLSTER_SPINE },
    MP5 = { bone = 1, offsets = HOLSTER_SPINE },
    WASR3Rifle = { bone = 1, offsets = HOLSTER_SPINE },
    M16Rifle = { bone = 1, offsets = HOLSTER_SPINE },
    SemiAutoRifle = { bone = 1, offsets = HOLSTER_SPINE },
    SniperRifle = { bone = 1, offsets = HOLSTER_SPINE },
    AK47Rifle = { bone = 1, offsets = HOLSTER_SPINE },
    M77RMRifle = { bone = 1, offsets = HOLSTER_SPINE },
    Model70Rifle = { bone = 1, offsets = HOLSTER_SPINE },
    LenKnocksRifle = { bone = 1, offsets = HOLSTER_SPINE },
    RocketLauncher = { bone = 1, offsets = { 0.182, -0.238, -0.095, 252.8, 353.9, 357.5 } },
    Heatseeker = { bone = 1, offsets = { 0.182, -0.238, -0.095, 252.8, 353.9, 357.5 } },
    Spade = { bone = 1, offsets = { 0.179, -0.032, 0.0, 0.0, -112.2, -78.4 } },
    Sword = { bone = 1, offsets = { 0.123, -0.129, -0.139, 0.0, 301.5, 0.0 } },
    Shield = { bone = 1, offsets = { 0.027, -0.040, 0.170, 270.0, -171.0, 90.0 } },
}

--- Resolves the apparel slot name for an item unique name.
---@param uname string
---@return string|nil "hat"|"mask"|"eyes"|"armour"|"bag"|"holster"|nil
function M.slotFor(uname)
    if not uname then
        return nil
    end
    if HATS[uname] or CUT_HATS[uname] then
        return "hat"
    end
    if MASKS[uname] then
        return "mask"
    end
    if EYES[uname] then
        return "eyes"
    end
    if ARMOUR[uname] then
        return "armour"
    end
    if BAGS[uname] then
        return "bag"
    end
    if HOLSTERS[uname] then
        return "holster"
    end
    return nil
end

--- Upstream holster animation (core/itemtype/holster.pwn): thigh items 300 ms (PED PHONE_IN),
--- Spade/Sword 600 ms (GOGGLES GOGGLES_PUT_ON), long weapons on spine 800 ms (GOGGLES GOGGLES_PUT_ON).
---@param uname string
---@return { block: string, anim: string, time: number }|nil
function M.holsterAnim(uname)
    local cfg = HOLSTERS[uname]
    if not cfg then
        return nil
    end
    if cfg.bone == 8 then
        return { block = "PED", anim = "PHONE_IN", time = 300 }
    elseif uname == "Spade" or uname == "Sword" then
        return { block = "GOGGLES", anim = "GOGGLES_PUT_ON", time = 600 }
    else
        return { block = "GOGGLES", anim = "GOGGLES_PUT_ON", time = 800 }
    end
end

--- Whether a hat item was cut off a skin (worn at zero offset, tools/port_hats.py).
---@param uname string
---@return boolean
function M.isCutHat(uname)
    return CUT_HATS[uname] == true
end

--- Returns whether an item can be worn as apparel or holstered.
---@param uname string
---@return boolean
function M.isWearable(uname)
    return M.slotFor(uname) ~= nil
end

-- Hats, masks and armour carry upstream's per-skin offsets (item type wearOffsets, keyed by ped model:
-- { x, y, z, rx, ry, rz, sx, sy, sz }). Everything below was tuned in the dev studio (docs/dev-studio.md)
-- where upstream has no row. On the head bone rx turns the item about the up axis (yaw), ry about the
-- forward axis (roll) and rz about the side axis (pitch).

-- Wearables upstream never defined take the per-skin rows of `from` (which carry each skin's head height
-- and size). `rot` replaces the row's rotation (each model has its own pivot: the 186xx/189xx hats lie on
-- their side and need 0/90/90, the 19xxx ones stand upright at 0/0/0), `shift` is added to the position and
-- `scale` (one number or { sx, sy, sz }) multiplies.
-- Motorcycle shells share one fit, measured on male01 so the crown is up and the visor faces forward.
-- The motocross helmet's peak sits a little further forward.
local MOTO_SHELL = { from = "HelmArmy", rot = { 0, 90, 90 }, shift = { -0.070, 0.028, 0.003 } }
local MOTOCROSS = { from = "HelmArmy", rot = { 0, 90, 90 }, shift = { -0.057, 0.033, 0.004 } }
local BORROW = {
    SpecialArmour = { from = "Armour" },
    Beanie = { from = "HelmArmy" },
    StrawHat = { from = "HelmArmy", rot = { 90, 0, 0 } },
    CaptainsCap = { from = "HelmArmy", shift = { -0.015, 0, 0 } },
    SwatHelmet = { from = "PoliceHelm" },
    PizzaHat = { from = "HelmArmy", rot = { 0, 0, -20 } },
    FlameHelm = MOTO_SHELL,
    RedMotoHelm = MOTO_SHELL,
    WhiteMotoHelm = MOTO_SHELL,
    PurpleMotoHelm = MOTO_SHELL,
    MotocrossHelm = MOTOCROSS,
    PussyMask = { from = "HockeyMask", rot = { 0, -20, 0 }, shift = { 0.02, 0.015, 0 }, scale = 0.85 },
    DevilMask = { from = "HockeyMask", rot = { 180, 90, 0 }, shift = { -0.06, 0.065, 0 }, scale = 0.45 },
    Torso = { from = "Armour" },
}

-- Rows that replace upstream's for one skin: OVERRIDES[uname][skin]. SpecialArmour rows are stored before its own
-- model correction in attachConfig (ry + 90, scale { sz * 1.54, sy * 1.93, sx * 1.61 }).
local OVERRIDES = {
    SpecialArmour = {
        -- sbmyri's torso measures wide (arms out), so the fitted vest ballooned past his sides (studio, 2026-11-29)
        [185] = { 0.079, 0.014, 0.007, 0.0, 0.0, 4.4, 1.042, 0.992, 1.156 },
    },
}

-- A cut hat sits where it was cut from: the head bone's origin, unrotated, unscaled. Heads differ in size and
-- height per skin, so CUT_HAT_FIT holds one row per tuned skin, { x, y, z, rx, ry, rz, sx, sy, sz }, shared by every
-- cut hat and borrowed along the skins.lua chain by the untuned ones (like upstream's per-skin rows). Studio-tuned
-- on 2026-10-25 from six angles: skin 93's hair fills a hat cut from a flat male head, so she takes it a tenth
-- larger at the same height (lowering or shrinking it pushed the hair through the crown).
local CUT_HAT_ROW = { 0, 0, 0, 0, 0, 0, 1, 1, 1 }
local CUT_HAT_FIT = {
    [283] = CUT_HAT_ROW, -- the sheriff, a source skin
    [5] = { 0.015, 0, 0, 0, 0, 0, 1.2, 1.2, 1.2 }, -- Big Bear: broader, taller head than the source skin
    [93] = { 0, 0, 0, 0, 0, 0, 1.1, 1.1, 1.1 },
    [131] = { 0, 0, 0, 0, 0, 0, 1.05, 1.05, 1.05 }, -- heavy female build
}

-- Position nudges added on top of whatever row is chosen (upstream, borrowed or overridden):
-- NUDGE[uname][skin] = { dx, dy, dz }. Studio-checked: the nose of skins 250 and 188 poked through the bandanas,
-- which sat below the nose on the female civilians; Zorro sat on the nose of 192.
local UP = 0.015
local BANDANA_NUDGE = {
    [250] = { 0, 0.012, 0 },
    [188] = { 0, 0.012, 0 },
    [93] = { UP, 0, 0 },
    [233] = { UP, 0, 0 },
    [193] = { UP, 0, 0 },
    [90] = { UP, 0, 0 },
    [191] = { UP, 0, 0 },
    [131] = { UP, 0, 0 },
}
local NUDGE = {
    BandanaBl = BANDANA_NUDGE,
    BandanaGr = BANDANA_NUDGE,
    BandanaWh = BANDANA_NUDGE,
    BandanaPat = BANDANA_NUDGE,
    DustMask = BANDANA_NUDGE, -- its model (prop_models dust_mask) is built in the bandana's frame and wears its rows
    ZorroMask = { [192] = { 0.04, 0, 0 } },
}

-- Skins upstream never tuned an item for take the rows of a similar skin: M.skins is the shared/logic/skins.lua
-- module (gender and build per ped model), set by the loader. Without it only the wearer's own row is used.
M.skins = nil

-- The row for a skin and the skin it was tuned on (the wearer's own, or the donor it borrows from).
local function rowFor(bySkin, skin)
    if not skin then
        return nil
    end
    local function has(s)
        return bySkin[tostring(s)] ~= nil or bySkin[s] ~= nil
    end
    local donor = M.skins and M.skins.fallback(skin, has) or (has(skin) and skin)
    return donor and (bySkin[tostring(donor)] or bySkin[donor]) or nil, donor
end

-- Body fit: M.bodies is shared/logic/bodies.lua (set by the loader), every ped's torso and head measured in the
-- bone frames gear hangs on (tools/ped_measure.py). A row tuned on one skin moves to another by the ratio of the
-- two bodies: front-back and side-to-side scale with their depth and width (a head's height with their mean), and
-- the row keeps its place relative to the top of the shoulders (or crown) and the body's centre line.
M.bodies = nil
local FIT_REGION = { hat = "head", mask = "head", eyes = "head", armour = "torso", bag = "torso" }
-- Armour: upstream's per-skin vests disagree (its women wore larger vests than its men), so every skin wears the
-- vest of skin 60, fitted to its own body (2026-11-29, dev studio sheets of all spawn skins).
local ARMOUR_REF = 60

local function clampRatio(r)
    return math.max(0.6, math.min(1.6, r))
end

local function bodyFit(region, from, to)
    local bodies = M.bodies
    local a = bodies and region and from and bodies[from] and bodies[from][region]
    local b = bodies and region and to and bodies[to] and bodies[to][region]
    if not a or not b or from == to then
        return nil
    end
    local ky = clampRatio((b[3] - b[2]) / (a[3] - a[2]))
    local kz = clampRatio((b[5] - b[4]) / (a[5] - a[4]))
    -- a stouter torso is not a longer one: a vest or bag keeps its height and its distance below the shoulders
    local kx = region == "head" and (ky + kz) / 2 or 1
    return { a = a, b = b, k = { kx, ky, kz } }
end

-- Rows of the object's rotation (SA-MP order, as client/attach.lua builds it): row i is the object's axis i in the
-- bone frame.
local function rotationRows(rx, ry, rz)
    local cx, sx = math.cos(math.rad(rx)), math.sin(math.rad(rx))
    local cy, sy = math.cos(math.rad(ry)), math.sin(math.rad(ry))
    local cz, sz = math.cos(math.rad(rz)), math.sin(math.rad(rz))
    local X = { { 1, 0, 0 }, { 0, cx, sx }, { 0, -sx, cx } }
    local Y = { { cy, 0, -sy }, { 0, 1, 0 }, { sy, 0, cy } }
    local Z = { { cz, sz, 0 }, { -sz, cz, 0 }, { 0, 0, 1 } }
    local function mul(p, q)
        local m = {}
        for i = 1, 3 do
            m[i] = {}
            for j = 1, 3 do
                m[i][j] = p[i][1] * q[1][j] + p[i][2] * q[2][j] + p[i][3] * q[3][j]
            end
        end
        return m
    end
    return mul(mul(Z, Y), X)
end

-- A row { x, y, z, rx, ry, rz, sx, sy, sz } tuned on one body, refitted by bodyFit; rot is the rotation the object
-- is finally drawn with (a borrowed item may replace the row's own).
local function fitRow(o, f, rot)
    local a, b, k = f.a, f.b, f.k
    local out = {
        b[1] + k[1] * (o[1] - a[1]),
        (b[2] + b[3]) / 2 + k[2] * (o[2] - (a[2] + a[3]) / 2),
        (b[4] + b[5]) / 2 + k[3] * (o[3] - (a[4] + a[5]) / 2),
        o[4],
        o[5],
        o[6],
    }
    local r = rotationRows(rot[1], rot[2], rot[3])
    for i = 1, 3 do
        local m = r[i][1] ^ 2 * k[1] + r[i][2] ^ 2 * k[2] + r[i][3] ^ 2 * k[3]
        out[6 + i] = (o[6 + i] or 1) * m
    end
    return out
end

-- Used for a skin with no row of its own and no donor (M.skins unset, or an item with no rows at all).
local DEFAULTS = {
    hat = { bone = 2, offsets = { 0.152, 0.0, -0.006, 0.0, 0.0, 0.0 }, scale = { 1.0, 1.0, 1.0 } },
    mask = { bone = 2, offsets = { 0.08, 0.03, 0.0, -85.5, 8.6, -92.8 }, scale = { 1.0, 1.0, 1.0 } },
    -- GTA's goggle models are built in the head bone's own space and drawn 0.084 along its Y (CPed::Render)
    eyes = { bone = 2, offsets = { 0.0, 0.084, 0.0, 0.0, 0.0, 0.0 }, scale = { 1.0, 1.0, 1.0 } },
    armour = { bone = 1, offsets = { 0.064, 0.048, 0.006, -1.2, -1.3, -0.9 }, scale = { 1.138, 1.294, 1.108 } },
}

--- Returns the attachment configuration { bone, offsets, scale } for an item in a gear slot.
---@param slot string
---@param uname string
---@param skin number|nil ped model of the wearer
---@param wearOffsetsOf function|nil uname -> the item type's wearOffsets table (or nil)
---@return table|nil
function M.attachConfig(slot, uname, skin, wearOffsetsOf)
    local default = DEFAULTS[slot]
    if default then
        local borrow = BORROW[uname]
        local o = OVERRIDES[uname] and skin and OVERRIDES[uname][skin]
        local donor = skin
        if not o and CUT_HATS[uname] then
            o = (skin and rowFor(CUT_HAT_FIT, skin)) or CUT_HAT_ROW
        elseif not o then
            local bySkin = wearOffsetsOf and skin and wearOffsetsOf(borrow and borrow.from or uname)
            if bySkin and slot == "armour" and M.bodies and M.bodies[skin] then
                o, donor = bySkin[tostring(ARMOUR_REF)] or bySkin[ARMOUR_REF], ARMOUR_REF
            end
            if bySkin and not o then
                o, donor = rowFor(bySkin, skin)
            end
        elseif borrow then
            borrow = nil -- an override is the final row
        end
        if not o and uname == "SpecialArmour" then
            o = { unpack(default.offsets) }
            o[7], o[8], o[9] = unpack(default.scale)
        elseif not o then
            return default
        end
        local shift = borrow and borrow.shift or { 0, 0, 0 }
        local rot = borrow and borrow.rot or { o[4], o[5], o[6] }
        local fit = not CUT_HATS[uname] and bodyFit(FIT_REGION[slot], donor, skin)
        if fit then
            local moved = { o[1] + shift[1], o[2] + shift[2], o[3] + shift[3], o[4], o[5], o[6], o[7], o[8], o[9] }
            o = fitRow(moved, fit, rot)
            shift = { 0, 0, 0 }
        end
        local nudge = NUDGE[uname] and NUDGE[uname][skin]
        if nudge then
            shift = { shift[1] + nudge[1], shift[2] + nudge[2], shift[3] + nudge[3] }
        end
        local mul = borrow and borrow.scale or { 1, 1, 1 }
        if type(mul) == "number" then
            mul = { mul, mul, mul }
        end
        if uname == "SpecialArmour" then
            -- Model 1242 is upright along Z and smaller than the SA-MP vest.
            rot = { rot[1], rot[2] + 90, rot[3] }
            return {
                bone = default.bone,
                offsets = { o[1] + shift[1], o[2] + shift[2], o[3] + shift[3], rot[1], rot[2], rot[3] },
                scale = { (o[9] or 1) * 1.54, (o[8] or 1) * 1.93, (o[7] or 1) * 1.61 },
            }
        end
        return {
            bone = default.bone,
            offsets = { o[1] + shift[1], o[2] + shift[2], o[3] + shift[3], rot[1], rot[2], rot[3] },
            scale = { (o[7] or 1) * mul[1], (o[8] or 1) * mul[2], (o[9] or 1) * mul[3] },
        }
    elseif slot == "holster" then
        local cfg = HOLSTERS[uname]
        if cfg then
            return {
                bone = cfg.bone,
                offsets = cfg.offsets,
                scale = { 1.0, 1.0, 1.0 },
            }
        end
    end
    return nil
end

--- Attachment configuration { bone, offsets, scale } for a worn bag, or nil when the bag type has no rows.
--- Bags use upstream's per-skin spine rows (categoryData.bag_offsets = { x, y, z, rx, ry, rz, sx, sy, sz }).
--- Upstream left an untuned skin with no bag at all; the port borrows the nearest tuned skin's row (M.skins).
---@param uname string
---@param skin number|nil ped model of the wearer
---@param bagOffsetsOf function|nil uname -> the bag type's bag_offsets table (or nil)
---@return table|nil
function M.bagConfig(uname, skin, bagOffsetsOf)
    local bySkin = bagOffsetsOf and bagOffsetsOf(uname)
    local o, donor
    if bySkin then
        o, donor = rowFor(bySkin, skin)
    end
    if not o then
        return nil
    end
    local fit = bodyFit("torso", donor, skin)
    if fit then
        o = fitRow(o, fit, { o[4], o[5], o[6] })
    end
    return {
        bone = 1,
        offsets = { o[1], o[2], o[3], o[4], o[5], o[6] },
        scale = { o[7] or 1, o[8] or 1, o[9] or 1 },
    }
end

return M
