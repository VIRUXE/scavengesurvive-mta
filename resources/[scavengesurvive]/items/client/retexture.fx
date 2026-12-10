// Draws one texture of an item object with a texture of the port's own (the Burnt Log's charred bark and end grain),
// in place of a DefineItemType colour that would only darken the model's own texture. Lit by the vertex colour like
// the model; Unlit skips that for the full-bright gear previews.
texture Tex;
bool Unlit = false;
float Floor = 0;

sampler Sampler0 = sampler_state
{
    Texture = (Tex);
    MipFilter = Linear;
    MinFilter = Linear;
    MagFilter = Linear;
};

float4 ps(float4 diffuse : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float4 light = Unlit ? float4(1, 1, 1, 1) : float4(max(diffuse.rgb, Floor), diffuse.a);
    return tex2D(Sampler0, uv) * light;
}

technique retexture
{
    pass P0
    {
        AlphaBlendEnable = true;
        PixelShader = compile ps_2_0 ps();
    }
}
