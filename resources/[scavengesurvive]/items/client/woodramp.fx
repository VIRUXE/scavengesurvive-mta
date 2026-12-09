float4x4 WorldViewProjection : WORLDVIEWPROJECTION;
texture Tex;
texture EdgeTex;
bool Unlit = false;

sampler Deck = sampler_state
{
    Texture = (Tex);
    AddressU = Wrap;
    AddressV = Wrap;
    MipFilter = Linear;
    MinFilter = Linear;
    MagFilter = Linear;
};

sampler Edge = sampler_state
{
    Texture = (EdgeTex);
    AddressU = Wrap;
    AddressV = Wrap;
    MipFilter = Linear;
    MinFilter = Linear;
    MagFilter = Linear;
};

struct RampVertex
{
    float4 ClipPosition : POSITION0;
    float4 Diffuse : COLOR0;
    float2 DeckUV : TEXCOORD0;
    float3 LocalPosition : TEXCOORD1;
};

RampVertex vs(float3 position : POSITION0, float4 diffuse : COLOR0, float2 uv : TEXCOORD0)
{
    RampVertex output;
    output.ClipPosition = mul(float4(position, 1), WorldViewProjection);
    output.Diffuse = diffuse;
    output.DeckUV = uv;
    output.LocalPosition = position;
    return output;
}

float4 ps(RampVertex input) : COLOR0
{
    float3 p = input.LocalPosition;
    // The stock 5153 mesh shares UV space between the deck, sides and ends.
    // The local face normal separates them even when the ramp is rotated.
    float3 n = abs(cross(ddx(p), ddy(p)));
    float alongEdge = n.x > n.y ? p.y : p.x;
    // Remove the rise along local X to keep the grain parallel to the long edges.
    float acrossEdge = p.z - 0.437 * p.x;
    float4 timber = tex2D(Edge, float2(alongEdge, acrossEdge) * 0.5);
    float4 planks = tex2D(Deck, input.DeckUV);
    float4 wood = n.z > max(n.x, n.y) ? planks : timber;
    return Unlit ? wood : wood * input.Diffuse;
}

technique woodRamp
{
    pass P0
    {
        AlphaBlendEnable = true;
        VertexShader = compile vs_3_0 vs();
        PixelShader = compile ps_3_0 ps();
    }
}

// Leave the stock material available on hardware without shader model 3.
technique stock
{
    pass P0 {}
}
