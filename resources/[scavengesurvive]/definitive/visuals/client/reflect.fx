// Sky reflections, drawn as an extra layer over a texture (client/surfaces.lua): DE reflects its sky and the
// street in car paint and wet roads (CarReflectionMethod, M_WetRoads); GTA has no cube map to reflect, so this
// reflects the current sky gradient: a fresnel term (strong at a grazing angle, which is what makes a wet road glare
// far away) times the sky colour in the reflected direction, plus a glint of the sun. Added to what is already there.
texture gTexture0 < string textureState = "0,Texture"; >;
float4x4 gWorld : WORLD;
float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;
float3 gCameraPosition : CAMERAPOSITION;

float3 Zenith = float3(0.2, 0.4, 0.8);
float3 Horizon = float3(0.7, 0.8, 0.9);
float3 Ground = float3(0.05, 0.05, 0.05);
float3 SunDir = float3(0.5, 0.5, 0.7); // towards the sun, normalised
float3 SunColor = float3(1, 0.9, 0.8);
float Strength = 0.3; // overall, 0 draws nothing
float F0 = 0.04; // reflectance looking straight at the surface
float SpecPower = 60;
float Fade = 0; // metres a layer is gone by (it thins over its last third), 0 for no fade

sampler Sampler0 = sampler_state
{
    Texture = (gTexture0);
};

struct VSInput
{
    float3 Position : POSITION0;
    float3 Normal : NORMAL0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
    float3 Normal : TEXCOORD1;
    float3 View : TEXCOORD2;
};

PSInput vs(VSInput i)
{
    PSInput o;
    o.Position = mul(float4(i.Position, 1), gWorldViewProjection);
    o.TexCoord = i.TexCoord;
    float3 wp = mul(float4(i.Position, 1), gWorld).xyz;
    o.Normal = mul(i.Normal, (float3x3)gWorld);
    o.View = gCameraPosition - wp;
    return o;
}

float4 ps(PSInput i) : COLOR0
{
    float4 t = tex2D(Sampler0, i.TexCoord);
    float3 n = i.Normal;
    float nl = dot(n, n);
    n = nl > 0.0001 ? n * rsqrt(nl) : float3(0, 0, 1); // a mesh without normals reflects as if flat
    float dist = length(i.View);
    float3 v = i.View / max(dist, 0.001);
    float far = Fade > 0 ? saturate((Fade - dist) / (Fade * 0.3)) : 1;
    float ndv = saturate(dot(n, v));
    float fresnel = F0 + (1 - F0) * pow(1 - ndv, 5);
    float3 r = reflect(-v, n);
    float up = saturate(r.z * 1.5);
    float down = saturate(-r.z * 3);
    float3 sky = lerp(Horizon, Zenith, up);
    sky = lerp(sky, Ground, down);
    float glint = pow(saturate(dot(r, SunDir)), SpecPower) * 1.5;
    float3 c = (sky * fresnel + SunColor * glint * (F0 + fresnel)) * Strength * far * step(0.5, t.a);
    return float4(c, t.a);
}

technique reflect
{
    pass P0
    {
        VertexShader = compile vs_2_0 vs();
        PixelShader = compile ps_2_0 ps();
        AlphaBlendEnable = true;
        SrcBlend = One;
        DestBlend = One;
        ZWriteEnable = false;
        DepthBias = -0.0002;
    }
}

technique fallback
{
    pass P0
    {
    }
}
