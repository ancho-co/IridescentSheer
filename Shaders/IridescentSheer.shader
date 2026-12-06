// Iridescent sheer fabric (URP) - simplified
// - Iridescence: soft bands in reflection-vector space, hue rotated across the bands
// - Fold highlight: sharp specular from mesh normals only
// - Halftone dots that break up the glowing parts
// - Lighting: blend between scene main light and a camera-fixed light
// Same logic as the web sample (index.html)
Shader "Custom/IridescentSheer"
{
    Properties
    {
        _BaseColor ("Tint (RGB) / Alpha (A)", Color) = (0.10, 0.11, 0.13, 0.55)

        [Header(Iridescence)]
        _IridStrength ("Strength", Range(0, 3)) = 0.3
        _IridBands ("Band Count", Range(0.5, 10)) = 2.5
        _IridAngle ("Band Angle (deg)", Range(-180, 180)) = 70
        _IridSharpness ("Band Sharpness", Range(1, 32)) = 6
        _IridHueFreq ("Hue Frequency", Range(0, 4)) = 0.6
        _IridHueOffset ("Hue Offset", Range(0, 1)) = 0.3

        [Header(Fold Highlight)]
        _HLColor ("Glow Color", Color) = (1.0, 0.72, 0.18, 1)
        _HLIntensity ("Intensity", Range(0, 8)) = 1.2
        _HLSharpness ("Sharpness", Range(8, 1024)) = 200
        _HLThreshold ("Threshold", Range(0, 1)) = 0.4

        [Header(Lighting)]
        _FixedLightDir ("Fixed Light Dir (view space)", Vector) = (-0.5, 0.25, 1, 0)
        _FixedLightWeight ("Scene (0) - Fixed (1)", Range(0, 1)) = 0.5

        [Header(Dots)]
        _DotDensity ("Density", Float) = 90
        _DotRadius ("Radius", Range(0.05, 0.5)) = 0.22
        _DotGlow ("Breakup in Glow", Range(0, 1)) = 0.3
    }

    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

    CBUFFER_START(UnityPerMaterial)
        float4 _BaseColor;
        float  _IridStrength;
        float  _IridBands;
        float  _IridAngle;
        float  _IridSharpness;
        float  _IridHueFreq;
        float  _IridHueOffset;
        float4 _HLColor;
        float  _HLIntensity;
        float  _HLSharpness;
        float  _HLThreshold;
        float4 _FixedLightDir;
        float  _FixedLightWeight;
        float  _DotDensity;
        float  _DotRadius;
        float  _DotGlow;
    CBUFFER_END

    struct Attributes
    {
        float4 positionOS : POSITION;
        float3 normalOS   : NORMAL;
        float2 uv         : TEXCOORD0;
    };

    struct Varyings
    {
        float4 positionCS : SV_POSITION;
        float2 uv         : TEXCOORD0;
        float3 positionVS : TEXCOORD1;
        float3 normalVS   : TEXCOORD2;
        float  fogFactor  : TEXCOORD3;
    };

    Varyings vert(Attributes IN)
    {
        Varyings OUT;
        VertexPositionInputs p = GetVertexPositionInputs(IN.positionOS.xyz);
        OUT.positionCS = p.positionCS;
        OUT.positionVS = p.positionVS;
        OUT.normalVS   = mul((float3x3)UNITY_MATRIX_V, TransformObjectToWorldNormal(IN.normalOS));
        OUT.uv         = IN.uv;
        OUT.fogFactor  = ComputeFogFactor(p.positionCS.z);
        return OUT;
    }

    float3 HueToRGB(float h)
    {
        return saturate(abs(frac(h + float3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0);
    }

    half4 frag(Varyings IN, FRONT_FACE_TYPE face : FRONT_FACE_SEMANTIC) : SV_Target
    {
        // everything in view space
        float3 N = normalize(IN.normalVS) * IS_FRONT_VFACE(face, 1.0, -1.0);
        float3 V = normalize(-IN.positionVS);

        // light: scene main light <-> camera-fixed light
        Light mainLight = GetMainLight();
        float3 Ls = mul((float3x3)UNITY_MATRIX_V, mainLight.direction);
        float3 L = normalize(lerp(Ls, normalize(_FixedLightDir.xyz), _FixedLightWeight));
        float lightAmt = lerp(dot(mainLight.color, float3(0.299, 0.587, 0.114)), 1.0, _FixedLightWeight);

        // iridescence: cosine bands in reflection space, hue rotated across them
        float3 R = reflect(-V, N);
        float2 m = R.xy / max(length(float3(R.xy, R.z + 1.0)), 1e-4);   // -1..1
        float2 dir = float2(cos(radians(_IridAngle)), sin(radians(_IridAngle)));
        float band = pow(0.5 + 0.5 * cos(TWO_PI * dot(m, dir) * _IridBands * 0.5), _IridSharpness);
        float hue = dot(m, float2(-dir.y, dir.x)) * _IridHueFreq + _IridHueOffset;
        float3 irid = HueToRGB(hue) * band * _IridStrength * lightAmt;

        // fold highlight
        float spec = pow(saturate(dot(N, normalize(L + V))), _HLSharpness) * lightAmt;
        float glow = smoothstep(0.0, _HLThreshold, spec);                  // soft colored falloff
        float core = smoothstep(_HLThreshold, _HLThreshold * 2.0, spec);   // thin white core
        float3 hl = lerp(_HLColor.rgb * glow, float3(1, 1, 1), core) * _HLIntensity;

        // halftone dots: average brightness kept, pattern appears only where it glows
        float2 duv = IN.uv * _DotDensity;
        float d = length(frac(duv) - 0.5);
        float aa = max(fwidth(d), 1e-4);
        float coverage = PI * _DotRadius * _DotRadius;
        float dots = 1.0 - smoothstep(_DotRadius - aa, _DotRadius + aa, d);
        dots = lerp(dots, coverage, saturate(max(fwidth(duv.x), fwidth(duv.y)) * 2.0 - 0.5));
        float dotGlow = lerp(1.0, dots / coverage, _DotGlow);

        // compose (premultiplied alpha)
        float3 col = _BaseColor.rgb * lightAmt * _BaseColor.a + (irid + hl) * dotGlow;
        col = MixFog(col, IN.fogFactor);
        return half4(col, _BaseColor.a);
    }
    ENDHLSL

    SubShader
    {
        Tags
        {
            "RenderType" = "Transparent"
            "Queue" = "Transparent"
            "RenderPipeline" = "UniversalPipeline"
            "IgnoreProjector" = "True"
        }

        Pass
        {
            Name "BackFaces"
            Tags { "LightMode" = "SRPDefaultUnlit" }
            Cull Front
            ZWrite Off
            Blend One OneMinusSrcAlpha

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            ENDHLSL
        }

        Pass
        {
            Name "FrontFaces"
            Tags { "LightMode" = "UniversalForward" }
            Cull Back
            ZWrite Off
            Blend One OneMinusSrcAlpha

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            ENDHLSL
        }
    }
    FallBack Off
}
