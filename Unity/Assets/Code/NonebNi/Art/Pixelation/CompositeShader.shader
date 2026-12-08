Shader "NonebNi/OutlineComposite"
{
    /*
    Used by outline 
    - expecting all parameters to be set by render feature
    - blit texture to be the outline
    - and target to be the camera target.
    */
    
    Properties
    {
        [HideInInspector] _OutlineDepthTexture ("Outline Depth Texture", 2D) = "white" {}
    }
    
    SubShader
    {
        Tags
        {
            "RenderPipeline" = "UniversalPipeline"
        }

        // todo: maybe able to turn off zwrite and ztest.
        Cull Off
        ZWrite Off
        ZTest Always //todo: isn't this part of ztest?
//        ZTest LEqual //todo: isn't this part of ztest?
        Blend SrcAlpha OneMinusSrcAlpha

        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            TEXTURE2D(_CameraDepthTexture);
            TEXTURE2D(_OutlineDepthTexture);
            
            float4 frag(Varyings input) : SV_Target
            {
                float2 uv = float2(input.texcoord.x, input.texcoord.y);
                
                float depthInCamera = SAMPLE_TEXTURE2D(_CameraDepthTexture, sampler_PointClamp, uv);
                float depthInBlit = SAMPLE_TEXTURE2D(_OutlineDepthTexture, sampler_PointClamp, uv);
                if (depthInCamera > depthInBlit)
                {
                    // do not show outline if it's behind other objects.  
                    return half4(0,0,0,0);
                }
                
                half4 color = SAMPLE_TEXTURE2D(_BlitTexture, sampler_PointClamp, uv);
                return color;
            }
            ENDHLSL
        }
    }
}