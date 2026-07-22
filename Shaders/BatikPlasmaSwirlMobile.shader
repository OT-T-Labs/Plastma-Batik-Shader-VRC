// ============================================================================
//  OTT Labs — Batik Plasma Swirl (Mobile)
//
//  Quest / mobile variant of "OTT Labs/Batik Plasma Swirl" (Built-in RP,
//  forward rendering). Same look and AudioLink behavior as the PC version,
//  with the heavy paths cut for tiled mobile GPUs:
//    - single-octave gradient noise instead of 3-octave FBM
//    - one plasma layer instead of two
//    - ForwardBase + ShadowCaster only (no ForwardAdd point/spot pass)
//    - no convection overlay, wax bevel glint, height compositing,
//      triplanar masking, wax hue shift, or dark-world light-direction
//      fallback (the contact-shadow + under-glow layer depth cues ARE
//      included, matching PC)
//    - half precision in the color domain, float in the spatial/time domain
//    - runtime uniform branches instead of keyword variants
//    - animation time wrapped (fmod 1000) so trig/hash arguments stay
//      within float precision on long instance uptimes
//
//  Requires the same UV2/UV3 rest-pose bake as the PC version
//  ("OTT Labs/Batik Shader/Bake Triplanar UVs") and AudioLink
//  (com.llealloo.audiolink).
//
//  MIT License
//
//  Copyright (c) 2026 Cyrus Otter
//
//  Permission is hereby granted, free of charge, to any person obtaining a
//  copy of this software and associated documentation files (the "Software"),
//  to deal in the Software without restriction, including without limitation
//  the rights to use, copy, modify, merge, publish, distribute, sublicense,
//  and/or sell copies of the Software, and to permit persons to whom the
//  Software is furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included
//  in all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
//  OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
//  MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
//  IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
//  CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
//  TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
//  SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
// ============================================================================

Shader "OTT Labs/Batik Plasma Swirl Mobile"
{
    Properties
    {
        [Header(Base)]
        _MainTex ("Base Color Texture", 2D) = "white" {}
        _Color ("Base Tint", Color) = (1, 1, 1, 1)

        [Header(Effect Mask)]
        _MaskTex ("Effect Mask (R channel)", 2D) = "white" {}
        [Toggle] _InvertMask ("Invert Mask", Float) = 0

        [Header(Triplanar Settings)]
        _TriplanarSharpness ("Triplanar Blend Sharpness", Range(0.5, 20)) = 2.0

        [Header(Batik Plasma Settings)]
        _BatikScale ("Batik Pattern Scale", Range(0.5, 20)) = 4.0
        _PlasmaScale ("Plasma Swirl Scale", Range(0.5, 20)) = 3.0
        _SwirlIntensity ("Swirl Intensity", Range(0, 5)) = 1.5
        _SwirlSpeed ("Swirl Speed (Auto Mode)", Range(0, 5)) = 1.0
        _Distortion ("Distortion Amount", Range(0, 3)) = 1.0
        _WaxEdge ("Wax Crack Edge Width", Range(0, 0.5)) = 0.15

        [Header(Colors)]
        _ColorA ("Plasma Color A", Color) = (0.1, 0.3, 0.8, 1)
        _ColorB ("Plasma Color B", Color) = (0.8, 0.1, 0.5, 1)
        _ColorC ("Plasma Color C", Color) = (0.1, 0.8, 0.4, 1)
        _WaxColor ("Wax Crack Color", Color) = (0.02, 0.02, 0.02, 1)
        _PlasmaBlend ("Plasma vs Base Blend", Range(0, 1)) = 0.7
        _PlasmaAlpha ("Plasma Opacity", Range(0, 1)) = 1.0

        [Header(Layer Depth Cues)]
        _CrackShadow ("Crack Contact Shadow", Range(0, 1)) = 0.4
        _CrackShadowWidth ("Contact Shadow Width", Range(0.01, 0.5)) = 0.12
        _CrackGlow ("Crack Under Glow", Range(0, 3)) = 0.5

        [Header(Emission)]
        [Toggle] _EnableEmission ("Enable Emission", Float) = 1
        _EmissionStrength ("Emission Strength (Master)", Range(0, 5)) = 1.0
        _PlasmaEmission ("Plasma Layer Emission", Range(0, 5)) = 1.0
        _WaxEmission ("Wax Crack Emission", Range(0, 5)) = 1.0
        _EmissionPulseSpeed ("Emission Pulse Speed", Range(0, 5)) = 0.5
        _EmissionPulseAmount ("Emission Pulse Amount", Range(0, 1)) = 0.3

        [Header(Animation Mode)]
        [KeywordEnum(Auto, AudioLink)] _AnimMode ("Animation Mode", Float) = 0

        [Header(AudioLink Settings)]
        _ALBassReact ("Bass Reactivity", Range(0, 2)) = 1.0
        _ALLowMidReact ("Low Mid Reactivity", Range(0, 2)) = 0.5
        _ALHighMidReact ("High Mid Reactivity", Range(0, 2)) = 0.3
        _ALTrebleReact ("Treble Reactivity", Range(0, 2)) = 0.2
        _ALColorBlend ("AudioLink Color Blend", Range(0, 1)) = 0.5
        _ALSwirlReact ("AudioLink Swirl Reactivity", Range(0, 3)) = 1.0
        _ALCrackReact ("Crack Bass Reactivity", Range(0, 2)) = 1.0
        _ALFlowReact ("Pattern Flow Reactivity", Range(0, 2)) = 0.5
        _ALEmissionBoost ("AudioLink Emission Boost", Range(0, 5)) = 2.0
        _ALSmoothing ("AudioLink Smoothing", Range(0, 1)) = 0.5
        _ALMinSpeed ("Min Base Speed", Range(0, 5)) = 0.2
        _ALMaxSpeed ("Max Speed", Range(0, 5)) = 2.0

        [Header(Hue Shift)]
        [Toggle] _EnableHueShift ("Enable Hue Shift", Float) = 0
        _HueShiftSpeed ("Hue Shift Speed", Range(0, 2)) = 0.2

        [Header(Crack Normals)]
        [Toggle] _EnableCrackNormals ("Enable Crack Normals", Float) = 0
        _CrackNormalStrength ("Crack Normal Strength", Range(0, 2)) = 0.5
    }

    SubShader
    {
        // VRCFallback: what safety-blocked viewers see instead of this shader
        // (_MainTex/_Color carry over to the fallback toon material).
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "VRCFallback"="Toon" }

        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fwdbase
            #pragma multi_compile_instancing
            #pragma skip_variants DYNAMICLIGHTMAP_ON LIGHTMAP_ON LIGHTMAP_SHADOW_MIXING DIRLIGHTMAP_COMBINED
            #pragma target 3.0

            #include "UnityCG.cginc"
            #include "UnityLightingCommon.cginc"
            #include "AutoLight.cginc"
            #include "Packages/com.llealloo.audiolink/Runtime/Shaders/AudioLink.cginc"

            struct appdata
            {
                float4 vertex      : POSITION;
                float3 normal      : NORMAL;
                float2 uv          : TEXCOORD0;
                float3 bakedPos    : TEXCOORD2;
                float3 bakedNormal : TEXCOORD3;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos         : SV_POSITION;
                float2 uv          : TEXCOORD0;
                half3  worldNormal : TEXCOORD1;
                float3 worldPos    : TEXCOORD2;
                SHADOW_COORDS(3)
                float3 bakedPos    : TEXCOORD4;
                half3  bakedNormal : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            sampler2D _MainTex; float4 _MainTex_ST;
            sampler2D _MaskTex; float4 _MaskTex_ST;
            half4 _Color;
            half  _InvertMask;

            half  _BatikScale;
            half  _PlasmaScale;
            half  _SwirlIntensity;
            half  _SwirlSpeed;
            half  _Distortion;
            half  _WaxEdge;
            half  _TriplanarSharpness;
            half  _AnimMode;

            half4 _ColorA;
            half4 _ColorB;
            half4 _ColorC;
            half4 _WaxColor;
            half  _PlasmaBlend;
            half  _PlasmaAlpha;

            half  _CrackShadow;
            half  _CrackShadowWidth;
            half  _CrackGlow;

            half  _EnableEmission;
            half  _EmissionStrength;
            half  _PlasmaEmission;
            half  _WaxEmission;
            half  _EmissionPulseSpeed;
            half  _EmissionPulseAmount;

            half  _ALBassReact;
            half  _ALLowMidReact;
            half  _ALHighMidReact;
            half  _ALTrebleReact;
            half  _ALColorBlend;
            half  _ALSwirlReact;
            half  _ALCrackReact;
            half  _ALEmissionBoost;
            half  _ALSmoothing;
            // Time-domain uniforms stay float — they multiply into animTime.
            float _ALMinSpeed;
            float _ALMaxSpeed;
            float _ALFlowReact;

            half  _EnableHueShift;
            half  _HueShiftSpeed;
            half  _EnableCrackNormals;
            half  _CrackNormalStrength;

            // Spatial helpers stay float for UV accuracy
            float2 hash2(float2 p)
            {
                float3 p3 = frac(float3(p.xyx) * float3(443.897, 441.423, 437.195));
                p3 += dot(p3, p3.yzx + 19.19);
                return frac(float2(p3.x + p3.y, p3.y + p3.z)) * 2.0 - 1.0;
            }

            float gradientNoise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * (3.0 - 2.0 * f);
                return lerp(lerp(dot(hash2(i + float2(0,0)), f - float2(0,0)),
                                 dot(hash2(i + float2(1,0)), f - float2(1,0)), u.x),
                            lerp(dot(hash2(i + float2(0,1)), f - float2(0,1)),
                                 dot(hash2(i + float2(1,1)), f - float2(1,1)), u.x), u.y);
            }

            float voronoi(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float minDist = 1.0, secondDist = 1.0;
                [unroll]
                for (int y = -1; y <= 1; y++)
                {
                    [unroll]
                    for (int x = -1; x <= 1; x++)
                    {
                        float2 neighbor = float2(x, y);
                        float2 cellPoint = hash2(i + neighbor) * 0.5 + 0.5;
                        float dist = length(neighbor + cellPoint - f);
                        if (dist < minDist) { secondDist = minDist; minDist = dist; }
                        else if (dist < secondDist) { secondDist = dist; }
                    }
                }
                return secondDist - minDist;
            }

            // Hue shift stays float: on Adreno, mediump (real fp16) hue math bands
            // through smooth sweeps and flickers on near-gray colors (the (q.w-q.y)/d
            // quotient jumps whole hue steps in fp16). Cost is gated behind the
            // _EnableHueShift uniform branch.
            float3 rgb2hsv(float3 c)
            {
                float4 K = float4(0.0, -1.0/3.0, 2.0/3.0, -1.0);
                float4 p = lerp(float4(c.bg, K.wz), float4(c.gb, K.xy), step(c.b, c.g));
                float4 q = lerp(float4(p.xyw, c.r), float4(c.r, p.yzx), step(p.x, c.r));
                float d = q.x - min(q.w, q.y);
                return float3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
            }

            float3 hsv2rgb(float3 c)
            {
                float4 K = float4(1.0, 2.0/3.0, 1.0/3.0, 3.0);
                float3 p = abs(frac(c.xxx + K.xyz) * 6.0 - K.www);
                return c.z * lerp(K.xxx, saturate(p - K.xxx), c.y);
            }

            float3 hueShift(float3 col, float shift)
            {
                float3 hsv = rgb2hsv(col);
                hsv.x = frac(hsv.x + shift);
                return hsv2rgb(hsv);
            }

            // Single-octave batik plane (3x cheaper than the 3-octave FBM on PC)
            void computeBatikPlane(float2 coord, float animTime, float crackTime, float swirlSpin, half audioDistortMult,
                half audioCrackMult, float antialiasFade, half crackNormalsOn,
                out half plasmaVal, out half waxMask, out half edgeBand, out float2 crackGrad)
            {
                float2 uv_b = coord * _BatikScale;
                float2 uv_p = coord * _PlasmaScale;

                // Scroll speed and the 0.5 amplitude match PC's fbm (dominant octave
                // weight 0.5), so shared material values give the same swirl strength.
                // swirlSpin adds a monotonic global rotation (audio-ratcheted,
                // pre-wrapped to 2π) — an envelope-scaled angle would twist and
                // untwist on every beat (matches PC).
                float swirlAngle = gradientNoise(uv_p + float2(animTime * 0.04, animTime * 0.025)) * 0.5
                                 * _SwirlIntensity + swirlSpin;
                float cosA = cos(swirlAngle);
                float sinA = sin(swirlAngle);
                float2 swirlUV = float2(uv_p.x * cosA - uv_p.y * sinA,
                                        uv_p.x * sinA + uv_p.y * cosA);

                // Quasi-periodic wave set: golden-angle second direction with
                // incommensurate (phi / sqrt2) frequency and rate ratios — the
                // pattern never visibly tiles or loops (matches PC's Classic style).
                half v = sin(swirlUV.x * 10.0 + animTime)
                       + sin(dot(swirlUV, float2(-0.7374, 0.6756)) * 6.1803 + animTime * 0.6180);
                // Fixed center, phase advances with time — rings always expand outward.
                v += sin(sqrt(swirlUV.x * swirlUV.x + swirlUV.y * swirlUV.y + 1.0) * 7.0711 + animTime * 0.7071);
                plasmaVal = saturate(v * 0.333 + 0.5);

                // 0.5 matches PC's fbm amplitude, keeping _Distortion calibrated the
                // same across both shader versions. The warp field scrolls on
                // crackTime — a monotonic clock bass ratchets forward (matches PC);
                // scaling the gain with the bass envelope would oscillate the pattern.
                float2 distortedUV = uv_b + float2(
                    gradientNoise(uv_b + crackTime * 0.15),
                    gradientNoise(uv_b + float2(5.2, 1.3) + crackTime * 0.15)
                ) * (0.5 * _Distortion * (1.0 + audioDistortMult));

                float cracks = voronoi(distortedUV);

                // Gradient taps only when crack normals are on. The branch is uniform,
                // so disabled materials skip 2 of the 3 voronoi evaluations per plane
                // (the PC version gets the same skip at compile time via #ifdef).
                crackGrad = float2(0, 0);
                [branch]
                if (crackNormalsOn > 0.5)
                {
                    static const float EPS = 0.05;
                    // Bass deepens the emboss as well as warping the field (matches PC).
                    crackGrad = float2(
                        voronoi(distortedUV + float2(EPS, 0)) - cracks,
                        voronoi(distortedUV + float2(0, EPS)) - cracks
                    ) * (1.0 / EPS) * antialiasFade * (1.0 + audioCrackMult);
                }

                // Floor matches PC's default edge half-width (_WaxEdge / _WaxEdgeSharpness
                // at sharpness 10) — without it, edges render up to ~15x sharper than PC
                // up close and shimmer under head motion. Also keeps smoothstep(a, a, x)
                // from degenerating where fwidth is 0.
                float fw = max(fwidth(cracks), max(_WaxEdge * 0.1, 1e-4));
                waxMask = (1.0 - smoothstep(_WaxEdge - fw, _WaxEdge + fw, cracks)) * antialiasFade;

                // 0 at the wax edge -> 1 past the shadow band; drives the contact
                // shadow and the under-glow seam (matches PC).
                edgeBand = smoothstep(_WaxEdge, _WaxEdge + _CrackShadowWidth, cracks);
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_INITIALIZE_OUTPUT(v2f, o);
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos         = UnityObjectToClipPos(v.vertex);
                o.uv          = TRANSFORM_TEX(v.uv, _MainTex);
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                o.worldPos    = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.bakedPos    = v.bakedPos;
                o.bakedNormal = normalize(v.bakedNormal);
                TRANSFER_SHADOW(o);
                return o;
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);

                half3 worldNormal = normalize(i.worldNormal);
                half4 baseTex = tex2D(_MainTex, i.uv) * _Color;

                // UV mask only — triplanar mask would add 3 extra texture samples
                float2 maskUV = TRANSFORM_TEX(i.uv, _MaskTex);
                half mask = tex2D(_MaskTex, maskUV).r;
                mask = lerp(mask, 1.0 - mask, _InvertMask);

                float animTime  = fmod(_Time.y, 1000.0) * _SwirlSpeed;
                float crackTime = animTime;
                float flowTime  = animTime;
                half audioIntensity    = 0.0;
                half4 audioColor       = half4(0, 0, 0, 0);
                float audioSwirlSpin   = 0.0;
                half audioDistortMult  = 0.0;
                half audioCrackMult    = 0.0;
                half audioEmissionBoost = 0.0;
                bool audioActive       = false;

                [branch]
                if (_AnimMode > 0.5 && AudioLinkIsAvailable())
                {
                    // Live bands (x=0) blended toward the ~178ms history column (x=16),
                    // matching PC. The old slider-selected column was a pure delay, not
                    // smoothing, and read past the 128px row at _ALSmoothing = 1.
                    half4 bandLive = half4(
                        AudioLinkLerp(float2(0, 0)).r,
                        AudioLinkLerp(float2(0, 1)).r,
                        AudioLinkLerp(float2(0, 2)).r,
                        AudioLinkLerp(float2(0, 3)).r);
                    half4 bandDelay = half4(
                        AudioLinkLerp(float2(16, 0)).r,
                        AudioLinkLerp(float2(16, 1)).r,
                        AudioLinkLerp(float2(16, 2)).r,
                        AudioLinkLerp(float2(16, 3)).r);
                    half4 bands  = lerp(bandLive, bandDelay, _ALSmoothing);
                    half bass    = bands.x;
                    half lowMid  = bands.y;
                    half highMid = bands.z;
                    half treble  = bands.w;

                    audioIntensity = bass    * _ALBassReact    + lowMid  * _ALLowMidReact
                                   + highMid * _ALHighMidReact + treble  * _ALTrebleReact;

                    // WIDTH-1: AudioLinkLerp taps texel x+1, and an out-of-bounds
                    // texelFetch is undefined on GLES3/Vulkan (defined 0 only on D3D).
                    float ccStripPos = frac(i.worldPos.x * 0.5 + i.worldPos.y * 0.3);
                    audioColor = AudioLinkLerp(ALPASS_CCSTRIP + float2(ccStripPos * (AUDIOLINK_WIDTH - 1), 0));

                    // Capped at 0.5: beats may not push the crack warp past 1.5x the
                    // authored _Distortion (matches PC).
                    audioDistortMult = min((lowMid * _ALLowMidReact + highMid * _ALHighMidReact) * (half)0.5, (half)0.5);
                    // Bass reactivity for the crack layer, depth component: deepens the
                    // normal emboss on hits, capped at 1 to keep normals sane.
                    // (The motion component is crackTime, set below — matches PC.)
                    audioCrackMult   = min(bass * _ALCrackReact, (half)1.0);
                    // Soft knee: all four bands pin at 1.0 together on a broadband hit,
                    // so the raw sum reaches the total of the reactivity sliders. x/(1+x)
                    // caps the boost at _ALEmissionBoost so beat frames can't bloom to
                    // white (matches PC).
                    audioEmissionBoost = (audioIntensity / (1.0 + audioIntensity)) * _ALEmissionBoost;

                    // Chronotensity via AudioLinkGetChronoTime (counter / 100000), the
                    // _Time.y-scale decoder — AudioLinkDecodeDataAsSeconds runs 100x
                    // faster and wraps at 27 bits. _ALMinSpeed gives a wall-clock
                    // baseline; chronotensity adds beat-driven acceleration on top
                    // (matches PC). fmod keeps trig/hash arguments precision-safe.
                    float chronoTime = AudioLinkGetChronoTime(0, 0);
                    animTime = fmod(_Time.y * _ALMinSpeed + chronoTime * max(0.0, _ALMaxSpeed - _ALMinSpeed), 1000.0) * _SwirlSpeed;

                    // Crack-field clock: bass hits ratchet the warp field FORWARD via
                    // the monotonic chronotensity accumulator — advances on onsets,
                    // holds between them, never runs backwards. fmod keeps the sum
                    // precision-safe (mobile time-wrap policy).
                    crackTime = animTime + fmod(chronoTime * _ALCrackReact, 1000.0);
                    // Same forward ratchet for the plasma/swirl clock — waves surge
                    // ahead on hits, drift at _ALMinSpeed between them (matches PC).
                    flowTime  = animTime + fmod(chronoTime * _ALFlowReact, 1000.0);
                    // Swirl: monotonic forward rotation ratcheted by chronotensity —
                    // hits kick the spin ahead, it never twists back. Wrapped to 2π,
                    // so the wrap is seamless and precision holds (matches PC).
                    audioSwirlSpin = fmod(chronoTime * ((float)_ALSwirlReact * 0.15), 6.2831853);
                    audioActive = true;
                }

                // Triplanar blend weights from baked rest-pose normal.
                // Float, not half: pow(0.577, 20) ~ 1.7e-5 underflows fp16 on Adreno
                // (min normal 6.1e-5), which would zero all three weights on diagonal
                // surfaces at high sharpness and erase the pattern.
                float3 bNorm = abs((float3)i.bakedNormal);
                bNorm = pow(bNorm, (float)_TriplanarSharpness);
                bNorm /= max(bNorm.x + bNorm.y + bNorm.z, 0.0001);
                bNorm = saturate(bNorm - 0.05);
                bNorm /= max(bNorm.x + bNorm.y + bNorm.z, 0.0001);

                float pixelFootprint = length(fwidth(i.bakedPos)) * _BatikScale;
                float antialiasFade = 1.0 - smoothstep(0.05, 0.25, pixelFootprint);

                half plasmaXY, waxXY, plasmaYZ, waxYZ, plasmaXZ, waxXZ;
                half ebXY, ebYZ, ebXZ;
                float2 cgXY, cgYZ, cgXZ;
                computeBatikPlane(i.bakedPos.xy,                      flowTime, crackTime, audioSwirlSpin, audioDistortMult, audioCrackMult, antialiasFade, _EnableCrackNormals, plasmaXY, waxXY, ebXY, cgXY);
                computeBatikPlane(i.bakedPos.yz + float2(17.3, 31.7), flowTime, crackTime, audioSwirlSpin, audioDistortMult, audioCrackMult, antialiasFade, _EnableCrackNormals, plasmaYZ, waxYZ, ebYZ, cgYZ);
                computeBatikPlane(i.bakedPos.xz + float2(59.1, 23.4), flowTime, crackTime, audioSwirlSpin, audioDistortMult, audioCrackMult, antialiasFade, _EnableCrackNormals, plasmaXZ, waxXZ, ebXZ, cgXZ);

                half plasmaVal = plasmaXY * bNorm.z + plasmaYZ * bNorm.x + plasmaXZ * bNorm.y;
                half waxMask   = waxXY    * bNorm.z + waxYZ    * bNorm.x + waxXZ    * bNorm.y;
                half edgeBand  = ebXY     * bNorm.z + ebYZ     * bNorm.x + ebXZ     * bNorm.y;

                // Crack normals
                [branch]
                if (_EnableCrackNormals > 0.5)
                {
                    float3 nXY = float3(-cgXY.x, -cgXY.y, 1.0);
                    float3 nYZ = float3(1.0, -cgYZ.x, -cgYZ.y);
                    float3 nXZ = float3(-cgXZ.x, 1.0, -cgXZ.y);
                    float3 bumpedNormal = normalize(
                        nXY * (float)bNorm.z + nYZ * (float)bNorm.x + nXZ * (float)bNorm.y
                    );
                    worldNormal = (half3)normalize(lerp((float3)worldNormal, bumpedNormal, saturate((float)_CrackNormalStrength)));
                }

                // Color mixing
                half3 plasmaColor = lerp(_ColorA.rgb, _ColorB.rgb, saturate(plasmaVal * 2.0));
                plasmaColor = lerp(plasmaColor, _ColorC.rgb, saturate(plasmaVal * 2.0 - 1.0));

                if (audioActive)
                    plasmaColor = lerp(plasmaColor, audioColor.rgb, _ALColorBlend * saturate(audioIntensity));

                [branch]
                if (_EnableHueShift > 0.5)
                    plasmaColor = (half3)hueShift((float3)plasmaColor, frac(_Time.y * (float)_HueShiftSpeed * 0.1));

                // Contact shadow: the raised wax web shades the plasma just outside
                // each crack (matches PC).
                plasmaColor *= lerp((half)(1.0 - _CrackShadow), (half)1.0, edgeBand);

                // Plasma layer opacity: fades the plasma toward the base texture
                // without touching the wax web or the overall effect blend.
                half3 plasmaLayer = lerp(baseTex.rgb, plasmaColor, _PlasmaAlpha);
                half3 batikColor = lerp(plasmaLayer, _WaxColor.rgb, waxMask);
                half3 finalColor = lerp(baseTex.rgb, batikColor, _PlasmaBlend * mask);

                // Lighting
                float ndotl = max(0.0, dot((float3)worldNormal, _WorldSpaceLightPos0.xyz));
                float shadow = SHADOW_ATTENUATION(i);
                half3 lighting = (half3)(_LightColor0.rgb * ndotl * shadow);
                half3 ambient  = (half3)max(0, ShadeSH9(float4((float3)worldNormal, 1.0)));
                finalColor *= (lighting + ambient);

                // Emission
                half3 emission = half3(0, 0, 0);
                [branch]
                if (_EnableEmission > 0.5)
                {
                    // The *0.5+0.5 remap must stay inside the sin term — outside the
                    // group it adds a constant +0.5 at pulse amount 0 (same operator-
                    // precedence bug fixed on PC).
                    half sinVal = (half)(sin(fmod(_Time.y, 1000.0) * _EmissionPulseSpeed * 6.2832) * 0.5 + 0.5);
                    half pulse  = lerp((half)1.0, sinVal, _EmissionPulseAmount);
                    // Emission is deliberately independent of _PlasmaAlpha — that
                    // slider fades the plasma ALBEDO only; glow is authored per layer
                    // via _PlasmaEmission/_WaxEmission times the master (matches PC).
                    half emissionMask = (1.0 - waxMask) * mask;
                    emission  = plasmaColor * _EmissionStrength * _PlasmaEmission * pulse * emissionMask;
                    emission += _WaxColor.rgb * _EmissionStrength * _WaxEmission * pulse * waxMask * mask;
                    if (audioActive)
                        emission += plasmaColor * audioEmissionBoost * _PlasmaEmission * emissionMask;

                    // Under-glow: plasma light spilling at the wax seams; bass flares
                    // it via the soft-knee-limited boost (matches PC).
                    emission += plasmaColor * _CrackGlow * (1.0 - edgeBand) * (1.0 - waxMask) * mask
                              * (1.0 + audioEmissionBoost);
                }

                finalColor += emission;
                return half4(finalColor, baseTex.a);
            }
            ENDCG
        }

        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }
            Cull Back
            CGPROGRAM
            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing
            #pragma target 3.0

            #include "UnityCG.cginc"

            struct appdata_shadow
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f_shadow
            {
                V2F_SHADOW_CASTER;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f_shadow vertShadow(appdata_shadow v)
            {
                v2f_shadow o;
                UNITY_INITIALIZE_OUTPUT(v2f_shadow, o);
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o);
                return o;
            }

            float4 fragShadow(v2f_shadow i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                return 0;
            }
            ENDCG
        }
    }

    FallBack "Diffuse"
}
