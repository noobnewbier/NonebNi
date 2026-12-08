#include "Packages/com.unity.toonshader/Runtime/Shaders/UTSLighting.hlsl"

// https://gamedev.stackexchange.com/questions/68401/how-can-i-draw-outlines-around-3d-models
// For typical isometric pixel art blocks,
// shading is performed with a color ramp filter on a standard BRDF.
// To get the edge highlight and shadow effects, the depth buffer is sampled for adjacent points, 
// and the pixel is brightened or dimmed based on whether it is closer or further to the camera than its neighbors.

uniform float4 _LightColor0; // this is not set in c# code ?

struct VertexInput {
    float4 vertex : POSITION;
    float3 normal : NORMAL;
    float4 tangent : TANGENT;
    float2 texcoord0 : TEXCOORD0;

    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct VertexOutput {
    float4 pos : SV_POSITION;
    float2 uv0 : TEXCOORD0;
    float3 normalDir : TEXCOORD1;
    float3 tangentDir : TEXCOORD2;
    float3 bitangentDir : TEXCOORD3;
    float4 posWorld: TEXCOORD4;
    float mirrorFlag : TEXCOORD5;
    float4 positionCS : TEXCOORD6;
    // SV_IsFrontFace - maybe I can use that. 
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

VertexOutput vert(VertexInput v) {
    VertexOutput o = (VertexOutput)0;

    UNITY_SETUP_INSTANCE_ID(v);
    UNITY_TRANSFER_INSTANCE_ID(v, o);

    o.uv0 = v.texcoord0;
    o.normalDir = UnityObjectToWorldNormal(v.normal);
    o.tangentDir = normalize(mul(GetObjectToWorldMatrix(), float4(v.tangent.xyz, 0.0)).xyz);
    o.bitangentDir = normalize(cross(o.normalDir, o.tangentDir) * v.tangent.w);
    o.posWorld = mul(GetObjectToWorldMatrix(), v.vertex);

    o.pos = UnityObjectToClipPos(v.vertex);
    //Detection of the inside the mirror (right or left-handed) o.mirrorFlag = -1 then "inside the mirror".

    float3 crossFwd = cross(UNITY_MATRIX_V[0].xyz, UNITY_MATRIX_V[1].xyz);
    o.mirrorFlag = dot(crossFwd, UNITY_MATRIX_V[2].xyz) < 0 ? 1 : -1;

    //
    float3 positionWS = TransformObjectToWorld(v.vertex.xyz);
    float4 positionCS = TransformWorldToHClip(positionWS);
    
    return o;
}


float4 frag(VertexOutput i) : SV_Target {
    
    return _Outline_Color;
    
    //v.2.0.5
//     if (_ZOverDrawMode > 0.99f)
//     {
//         return float4(1.0f, 1.0f, 1.0f, 1.0f); // but nothing should be drawn except Z value as colormask is set to 0
//     }
//     _Color = _BaseColor;
//     float4 objPos = mul(GetObjectToWorldMatrix(), float4(0, 0, 0, 1));
//     //v.2.0.9
//     float3 envLightSource_GradientEquator = unity_AmbientEquator.rgb > 0.05
//                                                 ? unity_AmbientEquator.rgb
//                                                 : half3(0.05, 0.05, 0.05);
//     float3 envLightSource_SkyboxIntensity = max(ShadeSH9(half4(0.0, 0.0, 0.0, 1.0)),
//         ShadeSH9(half4(0.0, -1.0, 0.0, 1.0))).rgb;
//     float3 ambientSkyColor = envLightSource_SkyboxIntensity.rgb > 0.0
//                                  ? envLightSource_SkyboxIntensity * _Unlit_Intensity
//                                  : envLightSource_GradientEquator * _Unlit_Intensity;
//     //
//     float3 lightColor = _LightColor0.rgb > 0.05 ? _LightColor0.rgb : ambientSkyColor.rgb;
//     float lightColorIntensity = Intensity(lightColor);
//     lightColor = lightColorIntensity < 1 ? lightColor : lightColor / lightColorIntensity;
//     lightColor = lerp(half3(1.0, 1.0, 1.0), lightColor, _Is_LightColor_Outline);
//     float2 Set_UV0 = i.uv0;
//     float4 _MainTex_var = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, TRANSFORM_TEX(Set_UV0, _MainTex));
//     float3 Set_BaseColor = _BaseColor.rgb * _MainTex_var.rgb;
//     float3 _Is_BlendBaseColor_var = lerp(_Outline_Color.rgb * lightColor,
//         (_Outline_Color.rgb * Set_BaseColor * Set_BaseColor * lightColor), _Is_BlendBaseColor);
//     //
//     float3 _OutlineTex_var = tex2D(_OutlineTex,TRANSFORM_TEX(Set_UV0, _OutlineTex)).rgb;
//     //v.2.0.7.5
// #ifdef _IS_OUTLINE_CLIPPING_NO
//     float3 Set_Outline_Color = lerp(_Is_BlendBaseColor_var, _OutlineTex_var.rgb * _Outline_Color.rgb * lightColor,
//         _Is_OutlineTex);
//     return float4(Set_Outline_Color, 1.0);
// #elif _IS_OUTLINE_CLIPPING_YES
//     float4 _ClippingMask_var = SAMPLE_TEXTURE2D(_ClippingMask, sampler_MainTex, TRANSFORM_TEX(Set_UV0, _MainTex));
//     float Set_MainTexAlpha = _MainTex_var.a;
//     float _IsBaseMapAlphaAsClippingMask_var =
//         lerp(_ClippingMask_var.r, Set_MainTexAlpha, _IsBaseMapAlphaAsClippingMask);
//     float _Inverse_Clipping_var = lerp(_IsBaseMapAlphaAsClippingMask_var, (1.0 - _IsBaseMapAlphaAsClippingMask_var),
//         _Inverse_Clipping);
//     float Set_Clipping = saturate((_Inverse_Clipping_var + _Clipping_Level));
//     clip(Set_Clipping - 0.5);
//     float4 Set_Outline_Color = lerp(float4(_Is_BlendBaseColor_var, Set_Clipping),
//         float4((_OutlineTex_var.rgb * _Outline_Color.rgb * lightColor), Set_Clipping), _Is_OutlineTex);
//     return Set_Outline_Color;
// #endif
}

// End of File
