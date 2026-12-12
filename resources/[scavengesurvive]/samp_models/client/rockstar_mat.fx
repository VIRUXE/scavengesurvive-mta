texture Original < string textureState = "0,Texture"; >;
sampler Artwork = sampler_state
{
    Texture = (Original);
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

float4 shade(float2 uv : TEXCOORD0, float4 diffuse : COLOR0) : COLOR0
{
    float4 pixel = tex2D(Artwork, uv);
    float2 cell = floor(uv * float2(164.0, 240.0));
    float grain = frac(dot(cell, float2(0.7548777, 0.5698403)));
    float strength = saturate(0.8 - 260.0 * (length(ddx(uv)) + length(ddy(uv))));
    pixel.rgb *= 1.0 + (grain - 0.5) * 0.27 * strength;
    return pixel * diffuse;
}

technique coir_detail
{
    pass P0
    {
        PixelShader = compile ps_3_0 shade();
    }
}

technique stock
{
    pass P0 { }
}
