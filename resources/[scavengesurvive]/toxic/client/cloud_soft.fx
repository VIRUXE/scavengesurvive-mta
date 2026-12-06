// The toxic gas (client/main.lua draws every quad of it with this): a cell of files/puff_atlas.png, or a round
// blob made here, eaten at its edge by two layers of files/noise.png that stream with the wind, lit from above,
// in the gas's colour. The game's own distance fog is off (it would paint a far quad wholly in the fog's colour);
// the gas pales into the fog's colour here instead: its foot as the ground it stands on does, its crown never all
// the way, so a front shows from afar and does not hang in the air. Where the quad nears what the scene already
// drew it fades out (read from the scene's depth), so it has no hard line against the ground and the buildings,
// and it fades as the camera comes up to it. On a foggy day or in a sandstorm (Murk) the fog takes the gas as it takes
// everything else: wholly, well short of the far clip distance. client/main.lua compiles this file twice: as it is, and with NO_DEPTH defined in front of it for
// cards whose depth buffer cannot be read.
//
// What a quad is comes in its vertex colour (one colour for the whole quad):
//   a  alpha
//   r  high 4 bits: its brightness; low 4 bits: how much of its height, from the foot, is sunk out of sight
//   g  high 4 bits: the soft distance, 0.25 m * 1.5 ^ n; low 4 bits: its place in the noise
//   b  high 4 bits: the atlas cell 0..7, + 8 mirrored; low 4 bits: how much the noise eats 0..7, + 8 for the blob
//      (a blob has no cell: its high 4 bits are how fine the noise on it is)
texture Atlas;
texture Noise;
float3 Gas = float3(0.9, 0.87, 0.6); // the gas in this light where the sun is on it (a crown),
float3 GasLow = float3(0.5, 0.47, 0.22); // and in its own shade (its foot, its hollows)
float4 Scroll = float4(0, 0, 0, 0); // where the two noise layers have streamed to on an upright quad (xy, zw)
float4 ScrollFlat = float4(0, 0, 0, 0); // and on a quad lying flat, drawn from upwind to downwind
float3 Haze = float3(0.5, 0.6, 0.7); // the colour the distance takes (the game's fog) and, in HazeAt, where the gas
float4 HazeAt = float4(0, 0, 0, 0); // starts to (metres), one over the metres it takes, the most a crown and a foot take
// how thick the weather's own fog is (a foggy day, a sandstorm), 0..1: the gas is not seen through it
float Murk = 0;
float2 HalfPixel = float2(0, 0);

matrix gWorldViewProjection : WORLDVIEWPROJECTION;
#ifndef NO_DEPTH
texture gDepthBuffer : DEPTHBUFFER;
matrix gProjectionMainScene : PROJECTION_MAIN_SCENE;
sampler DepthSampler = sampler_state
{
    Texture = (gDepthBuffer);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Point;
    MagFilter = Point;
    MipFilter = None;
};
#endif

sampler AtlasSampler = sampler_state
{
    Texture = (Atlas);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

sampler NoiseSampler = sampler_state
{
    Texture = (Noise);
    AddressU = Wrap;
    AddressV = Wrap;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

// where the gas is inside each 512 px cell, as shares of the cell (left, top, right, bottom): the quad shows only
// that, so its width and height are the gas's own (client/main.lua has the same list for the proportions)
static const float4 RECT[8] = {
    float4(10, 195, 501, 500) / 512.0,
    float4(10, 168, 501, 500) / 512.0,
    float4(11, 201, 501, 500) / 512.0,
    float4(12, 73, 500, 500) / 512.0,
    float4(11, 380, 500, 501) / 512.0,
    float4(11, 392, 501, 501) / 512.0,
    float4(10, 197, 500, 313) / 512.0,
    float4(10, 215, 496, 296) / 512.0,
};

struct VSInput
{
    float3 Position : POSITION0;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION0;
    float4 Diffuse : COLOR0;
    float4 Atlas : TEXCOORD0; // xy in the atlas, zw across the quad
    float4 NoiseUV : TEXCOORD1; // the two layers
    float4 Puff : TEXCOORD2; // soft distance, eaten share, blob, gain
    float2 Look : TEXCOORD4; // brightness, sunk share
    float4 Clip : TEXCOORD3;
};

PSInput VertexShaderFunction(VSInput VS)
{
    PSInput PS;
    PS.Position = mul(float4(VS.Position, 1), gWorldViewProjection);
    PS.Clip = PS.Position;
    PS.Diffuse = VS.Diffuse;

    float b = floor(VS.Diffuse.b * 255.0 + 0.5);
    float high = floor(b / 16.0);
    float low = b - high * 16.0;
    float blob = step(7.5, low);
    float eaten = (low - 8.0 * blob) / 7.0;
    float mirrored = step(7.5, high);
    float cell = high - 8.0 * mirrored;

    float r = floor(VS.Diffuse.r * 255.0 + 0.5);
    float bright = floor(r / 16.0);
    PS.Look = float2(0.78 + 0.22 * bright / 15.0, (r - bright * 16.0) / 15.0);

    float g = floor(VS.Diffuse.g * 255.0 + 0.5);
    float softStep = floor(g / 16.0);
    float place = g - softStep * 16.0;

    float4 rect = RECT[(int)cell];
    float2 uv = VS.TexCoord;
    float2 across = float2(lerp(uv.x, 1.0 - uv.x, mirrored), uv.y);
    float row = floor(cell / 4.0 + 0.01);
    float2 inCell = lerp(rect.xy, rect.zw, across);
    PS.Atlas.xy = (float2(cell - 4.0 * row, row) + inCell) * float2(0.25, 0.5);
    PS.Atlas.zw = uv;

    // the noise keeps its proportions on a wide quad, and every quad reads another part of it
    float wide = lerp((rect.z - rect.x) / (rect.w - rect.y), 1.0, blob);
    float2 start = frac(float2(place * 0.0625 + bright * 0.37, place * 0.3125 + bright * 0.91));
    float4 stream = lerp(Scroll, ScrollFlat, blob);
    // (a blob is drawn along the wind: the noise is drawn out along it, into streaks)
    float tiles = 1.0 + high * blob;
    float2 grainSize = float2(wide, lerp(1.0, 0.3, blob)) * tiles;
    PS.NoiseUV.xy = uv * grainSize * 0.8 + start + stream.xy;
    PS.NoiseUV.zw = uv * grainSize * 1.9 - start + stream.zw;

    // the wisps of the atlas are faint: they are drawn stronger
    PS.Puff = float4(0.25 * pow(1.6, softStep), eaten, blob, 1.0 + 0.9 * step(5.5, cell));
    return PS;
}

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    // far away the atlas's fine billows would read as leaves: they are read blurred there, sharp only close by
    float depth = PS.Clip.w;
    float away = saturate((depth - HazeAt.x) * HazeAt.y);
    float4 puff = tex2Dbias(AtlasSampler, float4(PS.Atlas.xy, 0.0, 2.2 * saturate(away * 2.5 - 1.5)));
    float2 centred = PS.Atlas.zw * 2.0 - 1.0;
    float disc = saturate(1.0 - dot(centred, centred));
    puff = lerp(puff, float4(0.92, 0.92, 0.92, smoothstep(0.0, 0.7, disc)), PS.Puff.z);

    float grain = tex2D(NoiseSampler, PS.NoiseUV.xy).r * 0.62 + tex2D(NoiseSampler, PS.NoiseUV.zw).g * 0.38;
    float eaten = PS.Puff.y;
    float alpha = saturate((puff.a * PS.Puff.w - eaten * (1.0 - grain)) / (1.0 - 0.5 * eaten));
    // what stands under the sheet that tops the gas is out of sight from above
    alpha *= saturate((1.0 - PS.Atlas.w - PS.Look.y) / 0.14 + step(PS.Look.y, 0.001));

    // lit from above: the crown brighter than the foot (a blob is seen from above or from within: evenly lit)
    // and a blob takes its relief from the noise
    float shadow = saturate((puff.r - 0.62) * 3.6);
    float light = lerp(0.12 + shadow * 0.7 + (1.0 - PS.Atlas.w) * 0.42 + (grain - 0.5) * 0.3, 3.0 * grain - 0.62, PS.Puff.z);
    float3 colour = lerp(GasLow, Gas, saturate(light)) * PS.Look.x;
    // gas, not a solid: its crown and its rim let the sky through, only layers of it close the view
    alpha *= lerp(lerp(0.92, 1.0, smoothstep(0.0, 0.6, PS.Atlas.w)), 1.0, PS.Puff.z);
    // a thin veil of it over the sky takes the sky's colour: the faintest of its edge is left out
    alpha = lerp(saturate(alpha * 1.25 - 0.08), alpha, PS.Puff.z);

    float low = smoothstep(0.3, 1.0, PS.Atlas.w) * (1.0 - PS.Puff.z);
    // (a blob lying flat reaches to the far clip distance, where the ground under it is all fog)
    float most = lerp(lerp(HazeAt.z, HazeAt.w, low), 0.22, PS.Puff.z);
    // (it pales and loses contrast, but keeps its own hue)
    float3 weigh = float3(0.3, 0.59, 0.11);
    float3 own = colour * min(2.0, dot(Haze, weigh) / max(dot(colour, weigh), 0.04));
    colour = lerp(colour, lerp(Haze, own, 0.65 * (1.0 - Murk)), away * lerp(most, 1.0, Murk));
    // in the weather's fog it is gone where the buildings are: a quad from past the far clip distance is drawn at
    // 0.78 of it or further (client/outside.lua), so none of those is seen
    float murky = 1.0 - Murk * smoothstep(0.3, 0.75, away);
    float fade = saturate((depth - 0.4) / (PS.Puff.x * 1.5));
#ifndef NO_DEPTH
    float2 screen = PS.Clip.xy / PS.Clip.w * float2(0.5, -0.5) + 0.5 + HalfPixel;
#if IS_DEPTHBUFFER_RAWZ
    float3 raw = floor(255.0 * tex2D(DepthSampler, screen).arg + 0.5);
    float3 scaler = float3(0.996093809371817670572857294849, 0.0038909914428586627756752238080039,
        1.5199185323666651467481343000015e-5);
    float stored = dot(raw, scaler / 255.0);
#else
    float stored = tex2D(DepthSampler, screen).r;
#endif
    float scene = gProjectionMainScene[3][2] / (stored - gProjectionMainScene[2][2]);
    // What stands before the gas hides it, but not what the game has all but lost in its fog: a far tree or
    // tower is drawn in the sky's colour there, or half faded in, and would be a hole of sky in the gas behind
    // it. The more the fog has of it, the more the gas has. (So the depth test is this one, not the card's.)
    // (not in the weather's fog: the gas itself is gone that far out, and a building half in the fog hides it)
    float lost = saturate((saturate((scene - HazeAt.x) * HazeAt.y) - 0.4) / 0.35) * (1.0 - Murk);
    fade *= max(saturate((scene - depth) / PS.Puff.x), lost * lost);
#endif
    // one bank lets the view through, but not at its crown: alone against the sky it would be a film of the
    // sky's colour
    float crown = smoothstep(0.8, 0.3, PS.Atlas.w) * (1.0 - PS.Puff.z);
    float veil = lerp(PS.Diffuse.a, saturate(PS.Diffuse.a * 1.5), crown);
    return float4(colour, alpha * veil * fade * murky);
}

technique cloud_soft
{
    pass P0
    {
        VertexShader = compile vs_3_0 VertexShaderFunction();
        PixelShader = compile ps_3_0 PixelShaderFunction();
#ifdef NO_DEPTH
        ZEnable = true;
#else
        ZEnable = false;
#endif
        ZWriteEnable = false;
        FogEnable = false;
        CullMode = None;
        AlphaBlendEnable = true;
        SrcBlend = SrcAlpha;
        DestBlend = InvSrcAlpha;
        AlphaTestEnable = false;
    }
}
