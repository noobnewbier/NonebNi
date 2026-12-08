Shader "NonebNi/Outline"
{
    SubShader
    {
        Tags
        {
            "RenderPipeline" = "UniversalPipeline"
        }

        Cull Off
        ZWrite Off
        ZTest Always
        Blend SrcAlpha OneMinusSrcAlpha

        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            float4 frag(Varyings input) : SV_Target
            {
                float2 uv = float2(input.texcoord.x, input.texcoord.y);
                float2 halfTexelSize = _BlitTexture_TexelSize.xy * .501; // a little bit more than half so we are sampling the next texel
                
                float2 snappedUv = uv / _BlitTexture_TexelSize.xy;
                snappedUv = floor(snappedUv); // into texel coord
                snappedUv += half2(.5, .5); // goes to the center
                snappedUv *= _BlitTexture_TexelSize.xy; // goes back to the UV space
                // snappedUv += halfTexelSize;

                //todo: different color outline overlap what happens.
                //todo: actually commit
                //todo: prevent l-corner
                //todo: uses cardinal opposites isntead?
                // expecting the blit texture the be the outline mask
                half4 outlineCol = SAMPLE_TEXTURE2D(_BlitTexture, sampler_PointClamp, snappedUv);
                if (outlineCol.a <= 0)
                {
                    // I cannot outline here - it's outside of the object.
                    return half4(0, 0, 0, 0);
                }

                half4 upCol = SAMPLE_TEXTURE2D(_BlitTexture, sampler_PointClamp, snappedUv + float2(0, halfTexelSize.y));
                if (upCol.a <= 0)
                {
                    return outlineCol;
                }

                half4 downCol = SAMPLE_TEXTURE2D(_BlitTexture, sampler_PointClamp, snappedUv - float2(0, halfTexelSize.y));
                if (downCol.a <= 0)
                {
                    return outlineCol;
                }

                half4 leftCol = SAMPLE_TEXTURE2D(_BlitTexture, sampler_PointClamp, snappedUv - float2(halfTexelSize.x, 0));
                if (leftCol.a <= 0)
                {
                    return outlineCol;
                }

                half4 rightCol = SAMPLE_TEXTURE2D(_BlitTexture, sampler_PointClamp, snappedUv + float2(halfTexelSize.x, 0));
                if (rightCol.a <= 0)
                {
                    return outlineCol;
                }

                // transparent means no edge here
                //todo:maybe discard instead?
                return half4(0, 0, 0, 0);
            }
            ENDHLSL
        }
    }
}