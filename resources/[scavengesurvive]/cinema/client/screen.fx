// The drive-in screen (drvin_screen) shows the film's browser: a projected picture is not darkened by
// world/client/blackout.fx (this is applied above it), so at night it is at its full strength. By day the sun on
// the white screen drowns it: Wash (0 at night .. about 0.8 at noon, shared/logic/booth.lua) is the share of the
// picture the daylit screen takes.
texture Tex;
float Wash = 0;
static const float3 DAYLIT = float3(0.86, 0.85, 0.82); // the sunlit screen's own white

sampler Sampler0 = sampler_state
{
    Texture = (Tex);
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
    AddressU = Clamp;
    AddressV = Clamp;
};

// The stock face tiles its 64x64 texture: u runs -0.998..3.998 across it and v 1.501..3.999 from top to bottom
// (drvin_screen.dff), so the film's picture is stretched back over the whole face.
static const float2 UV_MIN = float2(-0.998, 1.501);
static const float2 UV_SPAN = float2(4.996, 2.498);

float4 ps(float2 uv : TEXCOORD0) : COLOR0
{
    return float4(lerp(tex2D(Sampler0, (uv - UV_MIN) / UV_SPAN).rgb, DAYLIT, Wash), 1);
}

technique screen
{
    pass p0
    {
        PixelShader = compile ps_2_0 ps();
    }
}
