// Draws a part of a captured picture over a whole render target. No vertex buffer.
// Compiled into gsc_blit.h by tools/windows/shaders.ps1 (fxc, vs_4_0 / ps_4_0).
Texture2D picture : register(t0);
SamplerState smp : register(s0);
cbuffer Params : register(b0)
{
    float4 part;   // x, y, width, height in 0..1 of the texture
    float white;   // scRGB value of the desktop's white; 0: the picture is an ordinary one
    float3 unused;
};

struct V
{
    float4 pos : SV_Position;
    float2 uv : TEXCOORD0;
};

V vs_main(uint id : SV_VertexID)
{
    V o;
    float2 t = float2((id << 1) & 2, id & 2);
    o.uv = part.xy + t * part.zw;
    o.pos = float4(t * float2(2, -2) + float2(-1, 1), 0, 1);
    return o;
}

float4 ps_main(V i) : SV_Target
{
    float3 c = picture.Sample(smp, i.uv).rgb;
    if (white > 0)
    {
        // linear light of an HDR desktop -> an ordinary sRGB picture; brighter than white becomes white
        c = saturate(c / white);
        c = c <= 0.0031308 ? c * 12.92 : 1.055 * pow(abs(c), 1 / 2.4) - 0.055;
    }
    return float4(c, 1);
}
