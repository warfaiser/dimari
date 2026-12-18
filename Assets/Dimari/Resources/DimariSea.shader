Shader "Dimari/Animated Sea"
{
    Properties
    {
        _DeepColor ("Deep Water", Color) = (0.008, 0.09, 0.15, 1)
        _HorizonColor ("Grazing Light", Color) = (0.035, 0.24, 0.31, 1)
        _FoamColor ("Crest Foam", Color) = (0.68, 0.86, 0.84, 1)
        _WaveScale ("Wave Scale", Range(0.015, 0.35)) = 0.11
        _WaveSpeed ("Wave Speed", Range(0.05, 1.5)) = 0.42
        _WaveAmplitude ("Normal Strength", Range(0, 2)) = 0.85
        _Smoothness ("Smoothness", Range(0.2, 1)) = 0.91
        _SpecularStrength ("Sun Glint", Range(0, 2)) = 0.8
        _FoamAmount ("Crest Foam Amount", Range(0, 0.5)) = 0.12
    }

    SubShader
    {
        Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry-1" }
        LOD 200
        Cull Back
        ZWrite On

        Pass
        {
            Name "Forward"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fog
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                half4 _DeepColor;
                half4 _HorizonColor;
                half4 _FoamColor;
                half _WaveScale;
                half _WaveSpeed;
                half _WaveAmplitude;
                half _Smoothness;
                half _SpecularStrength;
                half _FoamAmount;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                half3 normalWS : TEXCOORD1;
                half fogFactor : TEXCOORD2;
            };

            Varyings Vert(Attributes input)
            {
                Varyings output;
                VertexPositionInputs positionInputs = GetVertexPositionInputs(input.positionOS.xyz);
                output.positionCS = positionInputs.positionCS;
                output.positionWS = positionInputs.positionWS;
                output.normalWS = TransformObjectToWorldNormal(input.normalOS);
                output.fogFactor = ComputeFogFactor(positionInputs.positionCS.z);
                return output;
            }

            half4 Frag(Varyings input) : SV_Target
            {
                float2 p = input.positionWS.xz;
                float time = _Time.y * _WaveSpeed;
                float2 d1 = normalize(float2(0.83, 0.55));
                float2 d2 = normalize(float2(-0.38, 0.92));
                float2 d3 = normalize(float2(0.97, -0.24));
                float a = dot(p, d1) * _WaveScale + time;
                float b = dot(p, d2) * _WaveScale * 1.73 - time * 0.77;
                float c = dot(p, d3) * _WaveScale * 2.61 + time * 0.49;
                float wave = (sin(a) * 0.48 + sin(b) * 0.34 + sin(c) * 0.18);
                float2 slope = d1 * cos(a) * 0.48 * _WaveScale
                             + d2 * cos(b) * 0.34 * _WaveScale * 1.73
                             + d3 * cos(c) * 0.18 * _WaveScale * 2.61;

                half3 normalWS = normalize(half3(-slope.x * _WaveAmplitude, 1.0, -slope.y * _WaveAmplitude));
                half3 viewDir = SafeNormalize(GetWorldSpaceViewDir(input.positionWS));
                half ndv = saturate(dot(normalWS, viewDir));
                half fresnel = pow(1.0h - ndv, 4.0h);
                half3 baseColor = lerp(_DeepColor.rgb, _HorizonColor.rgb, saturate(fresnel * 1.15h + 0.06h));

                Light mainLight = GetMainLight();
                half3 lightDir = SafeNormalize(mainLight.direction);
                half diffuse = saturate(dot(normalWS, lightDir));
                half3 halfDir = SafeNormalize(lightDir + viewDir);
                half shininess = lerp(48.0h, 320.0h, _Smoothness);
                half specular = pow(saturate(dot(normalWS, halfDir)), shininess) * _SpecularStrength;
                half glint = specular * saturate(mainLight.color.r * 0.8h + 0.2h);

                half crest = smoothstep(0.78h, 0.97h, wave) * _FoamAmount;
                half3 color = baseColor * (0.72h + diffuse * 0.22h) + mainLight.color * glint;
                color = lerp(color, _FoamColor.rgb, crest);
                color = MixFog(color, input.fogFactor);
                return half4(color, 1.0h);
            }
            ENDHLSL
        }
    }
    FallBack Off
}
