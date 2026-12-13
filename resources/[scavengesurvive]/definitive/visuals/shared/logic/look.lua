-- The look of Definitive Edition, as numbers: DE's own time-of-day curves (shared/logic/curves.lua, read from its
-- cooked assets) turned into the values MTA's world functions take, and DE's post-process volumes turned into the
-- constants of client/post.fx. Pure: no MTA call at file scope, the client passes the curves in.
local M = {}

local function clamp(v, lo, hi)
    return v < lo and lo or v > hi and hi or v
end
M.clamp = clamp

-- One channel of a curve at an hour (0..24). Keys are { hour, value }, linear between them, wrapping at midnight.
function M.sample(keys, hour)
    local n = #keys
    if n == 0 then
        return 0
    end
    hour = hour % 24
    if n == 1 or hour <= keys[1][1] then
        return keys[1][2]
    end
    for i = 2, n do
        local b = keys[i]
        if hour <= b[1] then
            local a = keys[i - 1]
            local span = b[1] - a[1]
            if span <= 0 then
                return b[2]
            end
            return a[2] + (b[2] - a[2]) * (hour - a[1]) / span
        end
    end
    return keys[n][2]
end

-- The first three channels of a colour curve at an hour: linear RGB, as DE's engine holds it (HDR, above 1 allowed).
function M.linear(curve, hour)
    return M.sample(curve[1], hour), M.sample(curve[2], hour), M.sample(curve[3], hour)
end

function M.lerp(a, b, t)
    return a + (b - a) * t
end

-- Linear light to the 0..1 a shader writes to the screen.
function M.encode(linear)
    local v = clamp(linear, 0, 1)
    if v <= 0.0031308 then
        return v * 12.92
    end
    return 1.055 * v ^ (1 / 2.4) - 0.055
end

-- HDR to something a sky can be: DE's sky colours go above 1 (1.42, 1.17, 0.42 at 9:00) and clip to white on a screen,
-- fog colour and all. A soft shoulder (1 - e^-1.25x) keeps them below it and leaves the dim ones where they were.
function M.hdr(v)
    return 1 - math.exp(-1.25 * math.max(v, 0))
end

-- Linear light to the 0..255 an MTA world colour wants (sRGB encode, clipped: the screen is not HDR).
function M.byte(linear)
    return math.floor(M.encode(linear) * 255 + 0.5)
end

local function bytes(r, g, b)
    return M.byte(r), M.byte(g), M.byte(b)
end
M.bytes = bytes

function M.luma(r, g, b)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b
end

-- Weather: what GTA's weather id (eWeatherType) does to DE's clear-sky curves. DE drives its sky from curves plus a
-- weather preset; MTA has the one gradient, so a cloudy, wet or foggy sky is the clear one greyed and darkened.
-- kind "sky" uses the sky curves, "fog" the fog curve (a foggy day is its colour from top to bottom), "sand" the
-- sandstorm fog curve, false leaves the sky to the game (underwater and the extra-colour ids GTA uses indoors).
-- grey 0..1 how far the colour goes to its own grey, dark 0..1 how much of its light goes.
local WEATHER = {
    [0] = { "sky", 0, 0 },
    [1] = { "sky", 0.05, 0 },
    [2] = { "sky", 0.3, 0.05 }, -- smog
    [3] = { "sky", 0.4, 0.1 },
    [4] = { "sky", 0.5, 0.15 }, -- cloudy
    [5] = { "sky", 0.05, 0 },
    [6] = { "sky", 0, 0 },
    [7] = { "sky", 0.5, 0.15 },
    [8] = { "sky", 0.8, 0.4 }, -- rainy
    [9] = { "fog", 0, 0 },
    [10] = { "sky", 0.05, 0 },
    [11] = { "sky", 0, 0 },
    [12] = { "sky", 0.5, 0.15 },
    [13] = { "sky", 0, 0 },
    [14] = { "sky", 0.05, 0 },
    [15] = { "sky", 0.5, 0.15 },
    [16] = { "sky", 0.8, 0.4 },
    [17] = { "sky", 0, 0 },
    [18] = { "sky", 0.05, 0 },
    [19] = { "sand", 0, 0 },
}

function M.weatherClass(id)
    local w = WEATHER[id]
    if not w then
        return false
    end
    return { kind = w[1], grey = w[2], dark = w[3] }
end

function M.grade(r, g, b, grey, dark)
    local l = M.luma(r, g, b)
    r, g, b = M.lerp(r, l, grey), M.lerp(g, l, grey), M.lerp(b, l, grey)
    local k = 1 - dark
    return r * k, g * k, b * k
end

-- The sky for an hour and a weather class: top and bottom colours as 0..255 (setSkyGradient). The bottom colour is
-- also the colour of GTA's distance fog (gta-reversed app.cpp DefinedState), so it is what the horizon fades to.
function M.sky(curves, hour, class)
    local tr, tg, tb, br, bg, bb
    if class.kind == "fog" then
        br, bg, bb = M.linear(curves.fog, hour)
        tr, tg, tb = M.grade(br, bg, bb, 0, 0.12)
    elseif class.kind == "sand" then
        br, bg, bb = M.linear(curves.fogSand, hour)
        tr, tg, tb = M.grade(br, bg, bb, 0, 0.2)
    else
        tr, tg, tb = M.linear(curves.skyUpper, hour)
        br, bg, bb = M.linear(curves.skyLower, hour)
        tr, tg, tb = M.grade(tr, tg, tb, class.grey, class.dark)
        br, bg, bb = M.grade(br, bg, bb, class.grey * 0.8, class.dark * 0.6)
    end
    local t1, t2, t3 = bytes(M.hdr(tr), M.hdr(tg), M.hdr(tb))
    local b1, b2, b3 = bytes(M.hdr(br), M.hdr(bg), M.hdr(bb))
    return t1, t2, t3, b1, b2, b3
end

-- The visible sun: core and corona colours (setSunColor). DE's sun colour curve is the directional light's.
function M.sun(curves, hour, class)
    local r, g, b = M.linear(curves.sun, hour)
    r, g, b = M.grade(r, g, b, class.grey * 0.5, class.dark * 0.7)
    local cr, cg, cb = bytes(r, g, b)
    -- the corona is the same light, a touch warmer: DE's sun saturation setting is 1.5 (BP_GTA_ProceduralSky)
    local l = M.luma(r, g, b)
    local sr, sg, sb = bytes(M.lerp(l, r, 1.5), M.lerp(l, g, 1.5), M.lerp(l, b, 1.5))
    return cr, cg, cb, sr, sg, sb
end

-- Cloud colours (setWorldProperty LowCloudsColor / BottomCloudsColor): DE's upper and lower cloud colours.
function M.clouds(curves, hour, class)
    local ur, ug, ub = M.linear(curves.cloudsUpper, hour)
    local lr, lg, lb = M.linear(curves.cloudsLower, hour)
    -- DE's night cloud keys carry colours (a pink 23:00) that its volumetric clouds never light that brightly
    local k = (1 - class.dark) * (0.25 + 0.75 * M.daylight(curves, hour))
    ur, ug, ub = M.grade(ur * k, ug * k, ub * k, class.grey, 0)
    lr, lg, lb = M.grade(lr * k, lg * k, lb * k, class.grey, 0)
    local u1, u2, u3 = bytes(ur, ug, ub)
    local l1, l2, l3 = bytes(lr, lg, lb)
    return u1, u2, u3, l1, l2, l3
end

-- How much daylight there is at an hour, 0 at night to 1 by day, from the brightness of DE's horizon colour.
function M.daylight(curves, hour)
    local r, g, b = M.linear(curves.skyLower, hour)
    return clamp((M.luma(r, g, b) - 0.01) / 0.5, 0, 1)
end

-- Water. DE's ocean material (MI_Water_Base) has a base colour of linear (0.0275, 0.0756, 0.08) and a crest colour of
-- (0.635, 0.939, 1.0); GTA has one colour for all water, so the base colour is used and follows the daylight.
M.WATER_BASE = { 0.02752, 0.07563, 0.08 }
M.WATER_NIGHT = 0.3

function M.water(curves, hour)
    local k = M.lerp(M.WATER_NIGHT, 1, M.daylight(curves, hour))
    local r, g, b = bytes(M.WATER_BASE[1] * k, M.WATER_BASE[2] * k, M.WATER_BASE[3] * k)
    return r, g, b
end

-- The post-process volumes. DE has one for the open air and one for interiors (BP_ExteriorPostProcess,
-- BP_InteriorPostProcess). The interior's numbers are all in the asset; the exterior one overrides exposure, bloom
-- off its default and little else, so its grade is the engine's own default film curve plus the bias.
-- ev: auto-exposure bias in stops. sat/contrast/gamma/gain: the colour grading. Shadows/mid: extra saturation and
-- contrast of the shadows and the midtones. curve: how much of an S-curve on the luminance (DE's film slope .88 and
-- .85 are close to straight). bloom, vignette, fringe:
-- intensities. warm: white balance, -1 (cooler) to 1 (warmer), from the white temperature against 6500 K.
M.GRADE = {
    exterior = {
        ev = 0.17,
        sat = 1.0,
        contrast = 1.0,
        gamma = 1.0,
        gain = 1.0,
        shadowSat = 1.0,
        midSat = 1.0,
        midContrast = 1.0,
        curve = 0.2,
        bloom = 0.675,
        vignette = 0.0,
        fringe = 0.0,
        warm = 0.0,
        ao = 1.0,
        aoRadius = 0.5, -- metres (DE: 50 cm)
        haze = 0.35, -- DE's fog max opacity
    },
    interior = {
        ev = -0.5,
        sat = 1.05,
        contrast = 0.85,
        gamma = 1.05,
        gain = 1.2,
        shadowSat = 1.5,
        midSat = 1.1,
        midContrast = 1.1,
        curve = 0.15,
        bloom = 0.75,
        vignette = 0.25,
        fringe = 0.333,
        warm = 0.04, -- 6250 K against 6500 K
        ao = 1.0,
        aoRadius = 0.6,
        haze = 0.0, -- interiors have their own fog, GTA's own is already off there
    },
}

-- DE's numbers are for an HDR picture that its auto-exposure keeps in range; the screen here is GTA's own LDR
-- frame, already exposed. Applied whole (gain 1.2 on top of -0.5 EV, contrast and gamma on top of the film curve)
-- they crush the shadows and clip the sky, so only DE_STRENGTH of each number's distance from neutral is used and
-- the exposure bias moves the picture by a third of a stop for each stop (EV_SCALE). client/post.fx then keeps
-- black, white and the middle fixed whatever it is given.
M.DE_STRENGTH = 0.4
M.EV_SCALE = 0.3

-- What client/post.fx takes, from a grade (as in M.GRADE, or eased between two).
function M.shader(g)
    local s = M.DE_STRENGTH
    local function dev(v)
        return 1 + (v - 1) * s
    end
    return {
        exposure = 2 ^ (g.ev * M.EV_SCALE),
        sat = dev(g.sat),
        contrast = dev(g.contrast),
        gamma = dev(g.gamma),
        gain = dev(g.gain),
        shadowSat = dev(g.shadowSat),
        midSat = dev(g.midSat),
        midContrast = dev(g.midContrast),
        warm = g.warm * s,
        bloom = g.bloom * 0.6,
        vignette = g.vignette * 0.6,
        fringe = g.fringe * 0.5,
        curve = g.curve,
    }
end

-- The direction to the sun (x east, y north, z up) from DE's sky blueprint: up for 16 hours (SunVisibleDuration)
-- centred on noon, never higher than 88 degrees (SunMaxAltitude); GTA's sun comes up in the east and goes down in
-- the west. At night the same arc is the moon's.
function M.sunDirection(hour)
    local day = hour >= 4 and hour <= 20
    local t = day and (hour - 4) / 16 or ((hour - 20) % 24) / 8
    local altitude = math.rad(88) * math.sin(math.pi * clamp(t, 0, 1))
    local azimuth = math.rad(90 + 180 * clamp(t, 0, 1))
    return math.cos(altitude) * math.sin(azimuth), math.cos(altitude) * math.cos(azimuth), math.sin(altitude)
end

-- Gradual: a parameter set eased towards another (the player walks in or out of a building).
function M.easeGrade(current, target, t)
    local out = {}
    for k, v in pairs(target) do
        out[k] = M.lerp(current[k] or v, v, t)
    end
    return out
end

-- DE's city glow (the night haze over built-up areas, GlobalParams CityGlowAmount) lifts the bloom at night: the glow
-- curve is 0 by day and about 1 at night, so the bloom grows by up to this much after dark.
M.GLOW_BLOOM = 0.35

function M.bloomAt(curves, hour, base)
    return base * (1 + M.GLOW_BLOOM * clamp(M.sample(curves.cityGlow[1], hour), 0, 1.2))
end

return M
