// Blackout for buildings: GTA bakes lit windows and lamp pools into each building's night vertex colours (the
// day/night prelight blend). Capping the brightness of that colour at night leaves every window as dark as the wall
// around it. Cap is 1 by day (no change) and falls to NightCap as the game's own day/night balance rises
// (client/blackout.lua). The hue is kept, only the brightness is limited.
//
// Lights a player brings (a Flood Light, items/client/floodlight.lua; a Flashlight, items/client/flashlight.lua) add
// on top of that: up to four spot lights, fading with distance and across the cone, with a glow round the lamp
// itself that lights the room behind it too. Each is LightNPos (xyz, w = 1 / radius), LightNDir (xyz = the aim
// divided by the cone's width, the difference of the cosines of the half angles where it is full and where it is
// gone; w = the glow's share) and LightNCol (rgb; w = the cosine where it is gone, divided by that width too).
// client/blackout.lua does those divisions: anything the shader worked out from a uniform took a constant register
// of its own, and ps_2_a has 32 (four per-light cones worked out here asked for 34 and the shader did not compile).
// GTA's vertex processing is left as it is: the world position comes from texture stage 1's
// generated camera-space position turned back by the inverse view matrix, so the pixel shader gets it as TEXCOORD1.
// There are no shadows: the light passes through walls, which the short radius keeps to the next room. A card that
// cannot run ps_2_a gets the plain blackout and no lights.
//
// A building lit by its own mains (the power resource, a Generator wired to its box) is up to two rooms,
// RoomNMin / RoomNMax (xyz; Min.w = the light added over the night colours, Max.w = 1 while lit) and RoomNCol
// (rgb, w = inverse fade distance):
// inside one the cap is lifted, so the building's baked night colours (its lamps' pools) show as GTA lit them, and
// the room's light is added on top. Each room sets how far the light spills past its walls.
//
// Goggles (items/client/goggles.lua) see through the dark. Vision is (night, thermal), each 0 or 1, set while GTA's
// own vision effect is on: that effect relights peds, vehicles and objects itself, and the buildings follow here.
// Night vision lifts whatever light there is to at least NIGHT_SEEN of the surface's own shade (lit windows no
// brighter than the wall, GTA then multiplies the frame by green); thermal paints every building and object cold
// blue whatever the hour, so the living, which GTA lights red, stand out as the only heat.
//
// WRECK_PAINT (the junk car wrecks' wreck_finish atlas, tools/build_car_wrecks.py): the atlas carries its paint in
// neutral grey, PaintMask says how much of each texel is paint, a channel per car's body and per car's odd panel, and
// PaintPalette holds the colours: a column per combination, a row per channel (grey 0.5 times twice the colour is the
// colour). The column comes from where the wreck stands (its world matrix), so one shader paints every wreck and
// every client sees the same car in the same paint. To stay inside ps_2_a's constant registers that variant does
// without the fourth light and the second room.
//
// FOLIAGE (trees and plants, while something stands behind them that is drawn after the world: the toxic cloud): the
// game fades a tree in over the last metres of its draw distance through the alpha of its colour, and blends the soft
// edges of its leaves, but writes all of it into the depth buffer. Whatever is drawn later against that depth then
// leaves a hole of sky in the tree's shape. This variant takes the alpha from the texture alone and cuts the leaves
// out hard instead of blending them: a tree is there or it is not.
//
// REPLACE (another resource's texture drawn instead of the game's, replaceWorldTexture in client/blackout.lua, e.g.
// definitive's Definitive Edition particle textures): samples Replacement where the others sample the game's own.
texture gTexture0 < string textureState = "0,Texture"; >;
float4x4 gViewInverse : VIEWINVERSE;
float Cap = 1;
float Gain = 1;
float2 Vision = float2(0, 0);
float4 Light0Pos = float4(0, 0, 0, 0);
float4 Light0Dir = float4(0, 0, 0, 0);
float4 Light0Col = float4(0, 0, 0, 0);
float4 Light1Pos = float4(0, 0, 0, 0);
float4 Light1Dir = float4(0, 0, 0, 0);
float4 Light1Col = float4(0, 0, 0, 0);
float4 Light2Pos = float4(0, 0, 0, 0);
float4 Light2Dir = float4(0, 0, 0, 0);
float4 Light2Col = float4(0, 0, 0, 0);
#ifdef WRECK_PAINT
float4x4 gWorld : WORLD;
#else
float4 Light3Pos = float4(0, 0, 0, 0);
float4 Light3Dir = float4(0, 0, 0, 0);
float4 Light3Col = float4(0, 0, 0, 0);
#endif
float4 Room0Min = float4(0, 0, -10000, 0);
float4 Room0Max = float4(0, 0, -10000, 0);
float4 Room0Col = float4(0, 0, 0, 0);
#ifndef WRECK_PAINT
float4 Room1Min = float4(0, 0, -10000, 0);
float4 Room1Max = float4(0, 0, -10000, 0);
float4 Room1Col = float4(0, 0, 0, 0);
#endif

static const float GLOW = 4.0; // metres round the lamp lit whichever way they lie
static const float MAX_LIGHT = 1.6;
static const float NIGHT_SEEN = 0.45; // the darkest a surface shows through night vision
static const float NIGHT_SHADE = 0.75; // how much of its own shading adds to that
static const float3 COLD = float3(0.0, 0.05, 0.4); // a cold surface through thermal vision, before its shading

#ifdef REPLACE
texture Replacement;
sampler Sampler0 = sampler_state
{
    Texture = (Replacement);
};
#else
sampler Sampler0 = sampler_state
{
    Texture = (gTexture0);
};
#endif

#ifdef WRECK_PAINT
texture PaintMask;
sampler PaintSampler = sampler_state
{
    Texture = (PaintMask);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};
texture PaintPalette;
sampler PaletteSampler = sampler_state
{
    Texture = (PaintPalette);
    AddressU = Wrap;
    AddressV = Clamp;
    MinFilter = Point;
    MagFilter = Point;
    MipFilter = None;
};
#endif

#if defined(DIRT_DETAIL) || defined(CLIFF_DETAIL)
texture DirtDetail;
sampler DirtSampler = sampler_state
{
    Texture = (DirtDetail);
    AddressU = Wrap;
    AddressV = Wrap;
    MinFilter = Anisotropic;
    MagFilter = Linear;
    MipFilter = Linear;
    MaxAnisotropy = 4;
};
#endif

float3 cappedAt(float4 diffuse, float cap)
{
    float peak = max(max(diffuse.r, diffuse.g), max(diffuse.b, 0.0001));
    return diffuse.rgb * min(1, cap / peak);
}

// what the goggles make of a surface the shader lit as `light`
float3 seen(float3 light, float4 diffuse)
{
    float3 shade = cappedAt(diffuse, 0.6);
    float3 night = max(light, NIGHT_SEEN + NIGHT_SHADE * shade);
    float3 thermal = COLD * (1 + max(shade.r, max(shade.g, shade.b)));
    return lerp(lerp(light, night, Vision.x), thermal, Vision.y);
}

float3 capped(float4 diffuse)
{
    return seen(cappedAt(diffuse, Cap), diffuse);
}

float inside(float4 mn, float4 mx, float3 wp, float invFade)
{
    float3 past = max(max(mn.xyz - wp, wp - mx.xyz), 0);
    return saturate(1 - length(past) * invFade);
}

float3 spot(float4 pos, float4 dir, float4 col, float3 wp)
{
    float3 d = pos.xyz - wp;
    float dist = max(length(d), 0.001);
    float fall = saturate(1 - dist * pos.w);
    float cone = saturate(dot(-d / dist, dir.xyz) - col.w);
    float glow = saturate(1 - dist / GLOW);
    return col.rgb * (fall * fall * cone + dir.w * glow * glow);
}

float4 psLit(float4 diffuse : COLOR0, float2 uv : TEXCOORD0, float3 wp : TEXCOORD1) : COLOR0
{
#ifdef WRECK_PAINT
    float3 added = spot(Light0Pos, Light0Dir, Light0Col, wp) + spot(Light1Pos, Light1Dir, Light1Col, wp)
        + spot(Light2Pos, Light2Dir, Light2Col, wp);
    float room = inside(Room0Min, Room0Max, wp, Room0Col.w) * Room0Max.w;
    added += Room0Col.rgb * Room0Min.w * room;
#else
    float3 added = spot(Light0Pos, Light0Dir, Light0Col, wp) + spot(Light1Pos, Light1Dir, Light1Col, wp)
        + spot(Light2Pos, Light2Dir, Light2Col, wp) + spot(Light3Pos, Light3Dir, Light3Col, wp);
    float in0 = inside(Room0Min, Room0Max, wp, Room0Col.w);
    float in1 = inside(Room1Min, Room1Max, wp, Room1Col.w);
#ifdef TUBES
    // The tube material has bright day AND night prelight. Dim it inside a mains room even at noon.
    diffuse.rgb = lerp(diffuse.rgb, cappedAt(diffuse, 0.12), step(1, max(in0, in1)));
#endif
    in0 *= Room0Max.w;
    in1 *= Room1Max.w;
    float room = saturate(in0 + in1);
    added += Room0Col.rgb * Room0Min.w * in0 + Room1Col.rgb * Room1Min.w * in1;
#endif
    float3 light = min(cappedAt(diffuse, lerp(Cap, 1, room)) + added * Gain, MAX_LIGHT);
    float4 surface = tex2D(Sampler0, uv);
#ifdef TUBES
    // Only the fittings inside a powered room glow. Elsewhere keep the normal blackout and flashlights.
    light = lerp(light, float3(1.15, 1.2, 1.3), step(1, room));
#elif defined(DIRT_DETAIL)
    // One repeat per two metres, in world space so the grain crosses mesh joins. The mip chain averages toward
    // neutral grey (x1) at a distance. Only literals the shader already has: one more and ps_2_a runs out of constant
    // registers, and ps_3_0 gets no texture coordinates from GTA's fixed-function vertex stage (flat ground).
    surface.rgb *= tex2D(DirtSampler, wp.xy * 0.5).g + 0.5;
#elif defined(CLIFF_DETAIL)
    // Steep faces have stretched UVs. Keep the painted strata in those UVs, and blend
    // metre-scale grain across three world-space planes using the geometric normal.
    float3 weights = abs(cross(ddx(wp), ddy(wp)));
    weights /= max(weights.x + weights.y + weights.z, 0.0001);
    float3 grain = float3(tex2D(DirtSampler, wp.yz * 0.5).g,
                          tex2D(DirtSampler, wp.xz * 0.5).g,
                          tex2D(DirtSampler, wp.xy * 0.5).g);
    surface.rgb *= dot(weights, grain) + 0.5;
#elif defined(WRECK_PAINT)
    float4 paint = tex2D(PaintSampler, uv);
    float column = dot(gWorld[3].xyz, float3(0.731, 0.413, 0.297));
    float3 colour = paint.r * tex2D(PaletteSampler, float2(column, 0.125)).rgb
        + paint.g * tex2D(PaletteSampler, float2(column, 0.375)).rgb
        + paint.b * tex2D(PaletteSampler, float2(column, 0.625)).rgb
        + paint.a * tex2D(PaletteSampler, float2(column, 0.875)).rgb;
    surface.rgb = surface.rgb * saturate(1 - paint.r - paint.g - paint.b - paint.a) + surface.rgb * colour * 2;
#endif
#ifdef FOLIAGE
    return float4(surface.rgb * seen(light, diffuse), surface.a);
#else
    return surface * float4(seen(light, diffuse), diffuse.a);
#endif
}

float4 ps(float4 diffuse : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
#ifdef FOLIAGE
    float4 surface = tex2D(Sampler0, uv);
    return float4(surface.rgb * capped(diffuse), surface.a);
#else
    return tex2D(Sampler0, uv) * float4(capped(diffuse), diffuse.a);
#endif
}

#ifdef FOLIAGE
#define CUT_OUT AlphaBlendEnable = false; AlphaTestEnable = true; AlphaRef = 110; AlphaFunc = GreaterEqual;
#else
#define CUT_OUT
#endif

technique lit
{
    pass P0
    {
        // D3DTSS_TCI_CAMERASPACEPOSITION (0x20000) on stage 1, three coordinates (D3DTTFF_COUNT3), times the
        // inverse view: the world position
        TexCoordIndex[1] = 131073;
        TextureTransformFlags[1] = 3;
        TextureTransform[1] = (gViewInverse);
        CUT_OUT
        PixelShader = compile ps_2_a psLit();
    }
}

technique blackout
{
    pass P0
    {
        CUT_OUT
        PixelShader = compile ps_2_0 ps();
    }
}

technique fallback
{
    pass P0
    {
#ifdef REPLACE
        Texture[0] = (Replacement);
#endif
#ifdef FOLIAGE
        AlphaOp[0] = SelectArg1;
        AlphaArg1[0] = Texture;
#endif
        CUT_OUT
    }
}
