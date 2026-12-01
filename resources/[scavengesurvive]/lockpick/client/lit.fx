// The lock's parts in their box (client/scene.lua): lit by one fixed lamp and an ambient floor instead of the
// game's own time-of-day light, so the cut-away reads the same at noon and at four in the morning. gTexture0 is
// bound by MTA to whichever texture each material is drawing.
texture gTexture0 < string textureState = "0,Texture"; >;
float4x4 gWorld : WORLD;
float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;
float3 LightDir = float3(-0.78, 0.22, -0.58); // the way the lamp's light travels, in the world
float Ambient = 0.42;
float Bright = 1.15;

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
    float Light : TEXCOORD1;
};

PSInput vs(VSInput VS)
{
    PSInput PS;
    PS.Position = mul(float4(VS.Position, 1), gWorldViewProjection);
    PS.TexCoord = VS.TexCoord;
    float3 normal = normalize(mul(VS.Normal, (float3x3)gWorld));
    PS.Light = Ambient + (1 - Ambient) * saturate(dot(normal, -normalize(LightDir)));
    return PS;
}

float4 ps(PSInput PS) : COLOR0
{
    float4 texel = tex2D(Sampler0, PS.TexCoord);
    return float4(texel.rgb * PS.Light * Bright, texel.a);
}

technique lit
{
    pass P0
    {
        VertexShader = compile vs_2_0 vs();
        PixelShader = compile ps_2_0 ps();
    }
}
