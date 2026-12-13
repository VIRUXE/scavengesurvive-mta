// DE's post-process on the screen (client/post.lua, shared/logic/look.lua GRADE). Everything works on the picture as
// GTA drew it (display space, 0..1), and every step is built to leave black, white and the middle where they are
// (no step can clip a white or crush a black): a gentle S-curve on the luminance only (hue kept), exposure and white
// balance, saturation (more in the shadows), a contrast and a gain that pivot instead of clipping, underwater tint,
// vignette. Beyond that, unless BASIC: scene fringe (chromatic aberration), bloom, and with DEPTH (the depth buffer
// is readable) ambient occlusion and height fog.
// Macros: BASIC (one texture read), DEPTH (AO and fog; IS_DEPTHBUFFER_RAWZ is set by MTA).
texture ScreenTexture;
// Constants are packed in float4s: ps_2_b has 32 constant registers and a scalar takes one each.
float4 Screen = float4(0.001, 0.001, 1, 1); // one pixel in uv (xy), the aspect ratio (z)
float4 GradeA = float4(1, 1, 1, 1); // exposure (a multiplier), saturation, contrast, gamma
float4 GradeB = float4(1, 1, 1, 1); // gain, saturation of the shadows, saturation of the midtones, contrast of the mids
float4 GradeC = float4(0, 0, 0, 0); // warmth (white balance), bloom, vignette, fringe
float4 Curve = float4(0, 0, 0, 0); // how much of the S-curve to apply, 0..1
float4 Tint = float4(1, 1, 1, 0); // rgb colour to mix in, a how much (underwater)
float4 Ao = float4(0, 0.5, 50, 0.0002); // occlusion strength, its radius (m); haze start (m), haze density (a metre)
float4 Haze = float4(0.6, 0.7, 0.8, 0); // rgb the haze colour, a its largest opacity (DE's FogMaxOpacity)

#ifdef DEPTH
texture gDepthBuffer : DEPTHBUFFER;
float4x4 gProjectionMainScene : PROJECTION_MAIN_SCENE;
sampler DepthSampler = sampler_state
{
    Texture = (gDepthBuffer);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Point;
    MagFilter = Point;
    MipFilter = None;
};

// metres from the camera at a screen position, 1000000 for the sky
float depthAt(float2 uv)
{
#if IS_DEPTHBUFFER_RAWZ
    float3 raw = floor(255.0 * tex2D(DepthSampler, uv).arg + 0.5);
    float3 scaler = float3(0.996093809371817670572857294849, 0.0038909914428586627756752238080039,
        1.5199185323666651467481343000015e-5);
    float stored = dot(raw, scaler / 255.0);
#else
    float stored = tex2D(DepthSampler, uv).r;
#endif
    float z = gProjectionMainScene[3][2] / (stored - gProjectionMainScene[2][2]);
    return (z > 0.1 && stored < 0.99999) ? z : 1000000;
}

// How much a pair of opposite taps says the pixel sits in a crease: the pixel is farther than the middle of the
// two. On a flat slope, however steep, the middle is the pixel's own depth, so it says nothing there.
float crease(float z, float2 uv, float2 o, float radius)
{
    float a = depthAt(uv + o);
    float b = depthAt(uv - o);
    float d = z - (a + b) * 0.5;
    float both = (a < 900000 && b < 900000) ? 1 : 0;
    return saturate(d / (0.4 * radius + 0.05)) * saturate(1 - d / (4 * radius)) * both;
}
#endif

sampler ScreenSampler = sampler_state
{
    Texture = (ScreenTexture);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
};

float4 ps(float2 uv : TEXCOORD0) : COLOR0
{
    float2 d = (uv - 0.5) * float2(Screen.z, 1);
    float edge = dot(d, d) * 2.2; // 0 in the middle, about 1 in the corners
    float3 c;
#ifdef BASIC
    c = tex2D(ScreenSampler, uv).rgb;
#else
    float2 off = (uv - 0.5) * GradeC.w * 0.004;
    c.r = tex2D(ScreenSampler, uv - off).r;
    c.g = tex2D(ScreenSampler, uv).g;
    c.b = tex2D(ScreenSampler, uv + off).b;

    // bloom: the bright part of a ring of taps, screened back over the picture (a screen never passes 1)
    float2 s = Screen.xy * 3;
    float3 b = tex2D(ScreenSampler, uv + float2(s.x, s.y)).rgb + tex2D(ScreenSampler, uv + float2(-s.x, s.y)).rgb
        + tex2D(ScreenSampler, uv + float2(s.x, -s.y)).rgb + tex2D(ScreenSampler, uv + float2(-s.x, -s.y)).rgb;
    s *= 2.5;
    b += tex2D(ScreenSampler, uv + float2(s.x, 0)).rgb + tex2D(ScreenSampler, uv + float2(-s.x, 0)).rgb
        + tex2D(ScreenSampler, uv + float2(0, s.y)).rgb + tex2D(ScreenSampler, uv + float2(0, -s.y)).rgb;
    b *= 0.125;
    c = 1 - (1 - c) * (1 - saturate(max(b - 0.75, 0) * GradeC.y));

#ifdef DEPTH
    float z = depthAt(uv);
    // ambient occlusion from four pairs of opposite taps on a ring whose size is the radius in metres at this depth
    // (never more than 3% of the screen); it fades out by 100 m, as DE's does, and never takes more than a third of
    // the light
    float fade = saturate(1 - z / 100) * Ao.x;
    if (fade > 0.001)
    {
        float2 r = float2(Ao.y * gProjectionMainScene[0][0] * 0.5 / z, Ao.y * gProjectionMainScene[1][1] * 0.5 / z);
        r = min(r, float2(0.03 / Screen.z, 0.03));
        float ao = crease(z, uv, float2(r.x, 0), Ao.y) + crease(z, uv, float2(0, r.y), Ao.y)
            + crease(z, uv, r * 0.7071, Ao.y) + crease(z, uv, float2(-r.x, r.y) * 0.7071, Ao.y);
        c *= 1 - 0.33 * saturate(ao * 0.25 * 1.5) * fade;
    }
    // height fog: DE's exponential fog, thicker towards the ground, up to its largest opacity; the sky is left to
    // its own colour
    float haze = (1 - exp(-max(z - Ao.z, 0) * Ao.w)) * Haze.a * step(z, 900000);
    c = lerp(c, Haze.rgb, saturate(haze));
#endif
#endif

    // exposure and white balance
    c = min(c * GradeA.x * float3(1 + GradeC.x, 1, 1 - GradeC.x), 1);

    // S-curve on the luminance only: darker shadows and lighter highlights by a little, hue and saturation of
    // every pixel kept; black stays black and white stays white
    float l = dot(c, float3(0.299, 0.587, 0.114));
    float shaped = l * l * (3 - 2 * l);
    c = min(c * (lerp(l, shaped, Curve.x) / max(l, 0.002)), 1);

    // saturation, more of it in the shadows and in the midtones
    l = dot(c, float3(0.299, 0.587, 0.114));
    float shadow = saturate(1 - l * 2.5);
    float mid = saturate(1 - abs(l - 0.5) * 2.2);
    float sat = GradeA.y * lerp(1, GradeB.y, shadow) * lerp(1, GradeB.z, mid);
    c = saturate(lerp(l.xxx, c, sat));

    // contrast around the middle that moves 0, 0.5 and 1 nowhere; gamma and gain only bend the curve between them
    float con = GradeA.z * lerp(1, GradeB.w, mid);
    float3 low = 0.5 * pow(max(2 * c, 0), con);
    float3 high = 1 - 0.5 * pow(max(2 * (1 - c), 0), con);
    c = c < 0.5 ? low : high;
    c = pow(max(c, 0), 1 / (GradeA.w * GradeB.x));

    c = lerp(c, Tint.rgb * l * 1.6, Tint.a);
    c *= 1 - GradeC.z * saturate(edge * edge);
    return float4(saturate(c), 1);
}

technique de_post
{
    pass P0
    {
        PixelShader = compile ps_2_b ps();
    }
}

technique fallback
{
    pass P0
    {
    }
}
