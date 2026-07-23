// ============================================================================
//  OTT Labs — Batik Plasma Swirl
//
//  Audio-reactive batik surface shader (Built-in RP, forward rendering).
//  A voronoi wax-crack web and a swirling plasma color field are projected
//  triplanarly from rest-pose data baked into the mesh (UV2 = object-space
//  position, UV3 = object-space normal — bake via
//  "OTT Labs/Batik Shader/Bake Triplanar UVs"), so the pattern stays glued
//  to skinned meshes while bones move.
//
//  Features:
//    - Animation modes: Auto (wall clock) or AudioLink — chronotensity-driven
//      pattern time plus band-reactive swirl, distortion and emission
//      (soft-knee limited so beat transients cannot bloom to white),
//      and an optional ColorChord color blend.
//    - Plasma styles: Classic (quasi-periodic sine plasma) or Marble
//      (domain-warped noise — aperiodic ink-marbling).
//    - Layer depth cues: wax contact shadow + under-glow seams, bevel
//      glint, and optional height-occlusion compositing (layers interlock
//      by procedural height).
//    - Optional metallic/smoothness surface response (standard GGX BRDF +
//      reflection probes) with per-layer values, plasma heat-to-gloss
//      mapping, and AudioLink gloss reactivity.
//    - Emission with per-layer strengths (plasma / wax / convection under a
//      master slider), pulse, hue shift, crack-derived normal bumping,
//      solar-convection overlay, and effect masking (UV or world-space
//      triplanar).
//
//  Passes: ForwardBase (light + ambient + emission + AudioLink),
//          ForwardAdd (point/spot lights), ShadowCaster.
//  Requires: AudioLink (com.llealloo.audiolink).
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

Shader "OTT Labs/Batik Plasma Swirl"
{
    Properties
    {
        _MainTex ("Base Color Texture", 2D) = "white" {}
        _Color ("Base Tint", Color) = (1, 1, 1, 1)

        _MaskTex ("Effect Mask (R channel)", 2D) = "white" {}
        [Toggle] _InvertMask ("Invert Mask", Float) = 0
        [Toggle(_MASK_TRIPLANAR)] _MaskTriplanar ("Mask Uses Triplanar (world space)", Float) = 0

        _TriplanarSharpness ("Triplanar Blend Sharpness", Range(0.5, 20)) = 2.0

        [KeywordEnum(Classic, Marble)] _PlasmaStyle ("Plasma Style", Float) = 0
        _BatikScale ("Batik Pattern Scale", Range(0.5, 20)) = 4.0
        _PlasmaScale ("Plasma Swirl Scale", Range(0.5, 20)) = 3.0
        _SwirlIntensity ("Swirl Intensity", Range(0, 5)) = 1.5
        _SwirlSpeed ("Swirl Speed (Auto Mode)", Range(0, 5)) = 1.0
        _Distortion ("Distortion Amount", Range(0, 3)) = 1.0
        _WaxEdge ("Wax Crack Edge Width", Range(0, 0.5)) = 0.15
        _WaxEdgeSharpness ("Wax Crack Sharpness", Range(1, 50)) = 10.0

        _ColorA ("Plasma Color A", Color) = (0.1, 0.3, 0.8, 1)
        _ColorB ("Plasma Color B", Color) = (0.8, 0.1, 0.5, 1)
        _ColorC ("Plasma Color C", Color) = (0.1, 0.8, 0.4, 1)
        _WaxColor ("Wax Crack Color", Color) = (0.02, 0.02, 0.02, 1)
        _PlasmaBlend ("Plasma vs Base Blend", Range(0, 1)) = 0.7
        _PlasmaAlpha ("Plasma Opacity", Range(0, 1)) = 1.0

        [Toggle(_ENABLE_IRIDESCENCE)] _EnableIridescence ("Enable Wax Iridescence", Float) = 0
        _IridescenceStrength ("Iridescence Strength", Range(0, 1)) = 0.5
        _IridescenceShift ("Hue Sweep Amount", Range(0, 2)) = 1.0
        _IridescencePower ("Fresnel Power", Range(0.5, 8)) = 3.0

        _CrackShadow ("Crack Contact Shadow", Range(0, 1)) = 0.4
        _CrackShadowWidth ("Contact Shadow Width", Range(0.01, 0.5)) = 0.12
        _CrackGlow ("Crack Under Glow", Range(0, 3)) = 0.5
        _BevelStrength ("Wax Bevel Glint", Range(0, 2)) = 0.5
        _BevelSharpness ("Wax Bevel Sharpness", Range(2, 64)) = 16

        [Toggle(_HEIGHT_COMPOSITE)] _HeightComposite ("Height Occlusion Compositing", Float) = 0
        _BaseHeight ("Base Layer Height", Range(0, 1)) = 0.5
        _HeightSoftness ("Layer Blend Softness", Range(0.02, 1)) = 0.15

        [Toggle(_ENABLE_PBR)] _EnablePBR ("Enable Metallic Smoothness", Float) = 0
        _BaseMetallic ("Base Metallic", Range(0, 1)) = 0.0
        _BaseSmoothness ("Base Smoothness", Range(0, 1)) = 0.3
        _PlasmaMetallic ("Plasma Metallic", Range(0, 1)) = 0.3
        _PlasmaSmoothness ("Plasma Smoothness", Range(0, 1)) = 0.6
        _HeatGloss ("Plasma Heat to Gloss", Range(-1, 1)) = 0.35
        _WaxMetallic ("Wax Metallic", Range(0, 1)) = 0.0
        _WaxSmoothness ("Wax Smoothness", Range(0, 1)) = 0.8
        _ConvectionMetallic ("Convection Metallic", Range(0, 1)) = 0.9
        _ConvectionSmoothness ("Convection Smoothness", Range(0, 1)) = 0.45
        _ALGlossReact ("AudioLink Gloss Reactivity", Range(0, 1)) = 0.0

        [Toggle(_ENABLE_EMISSION)] _EnableEmission ("Enable Emission", Float) = 1
        _EmissionStrength ("Emission Strength (Master)", Range(0, 5)) = 1.0
        _PlasmaEmission ("Plasma Layer Emission", Range(0, 5)) = 1.0
        _WaxEmission ("Wax Crack Emission", Range(0, 5)) = 1.0
        _ConvectionEmission ("Convection Emission", Range(0, 5)) = 0.0
        _EmissionPulseSpeed ("Emission Pulse Speed", Range(0, 5)) = 0.5
        _EmissionPulseAmount ("Emission Pulse Amount", Range(0, 1)) = 0.3

        [KeywordEnum(Auto, AudioLink)] _AnimMode ("Animation Mode", Float) = 0

        _ALBassReact ("Bass Reactivity", Range(0, 2)) = 1.0
        _ALLowMidReact ("Low Mid Reactivity", Range(0, 2)) = 0.5
        _ALHighMidReact ("High Mid Reactivity", Range(0, 2)) = 0.3
        _ALTrebleReact ("Treble Reactivity", Range(0, 2)) = 0.2
        _ALColorBlend ("AudioLink Color Blend", Range(0, 1)) = 0.5
        _ALSwirlReact ("AudioLink Swirl Reactivity", Range(0, 3)) = 1.0
        _ALCrackReact ("Crack Bass Reactivity", Range(0, 2)) = 1.0
        _ALCrackWiden ("Crack Widen On Bass", Range(0, 3)) = 0.0
        _ALFlowReact ("Pattern Flow Reactivity", Range(0, 2)) = 0.5
        _ALEmissionBoost ("AudioLink Emission Boost", Range(0, 5)) = 2.0
        _ALSmoothing ("AudioLink Smoothing", Range(0, 1)) = 0.5
        _ALMinSpeed ("Min Base Speed", Range(0, 5)) = 0.2
        _ALMaxSpeed ("Max Speed", Range(0, 5)) = 2.0

        [Toggle(_ENABLE_HUE_SHIFT)] _EnableHueShift ("Enable Hue Shift", Float) = 0
        _HueShiftSpeed ("Hue Shift Speed", Range(0, 2)) = 0.2
        _WaxHueShiftSpeed ("Wax Crack Hue Shift Speed", Range(0, 2)) = 0.0

        [Toggle(_ENABLE_CRACK_NORMALS)] _EnableCrackNormals ("Enable Crack Normals", Float) = 0
        _CrackNormalStrength ("Crack Normal Strength", Range(0, 2)) = 0.5

        [Toggle(_ENABLE_CONVECTION)] _EnableConvection ("Enable Convection", Float) = 0
        _ConvectionScale ("Cell Scale", Range(0.5, 10)) = 2.0
        _ConvectionSpeed ("Convection Speed", Range(0, 2)) = 0.3
        _ConvectionBlend ("Convection Blend", Range(0, 1)) = 0.5
        _ConvectionHotColor ("Hot Color", Color) = (1.0, 0.7, 0.2, 1)
        _ConvectionCoolColor ("Cool Color", Color) = (0.3, 0.08, 0.02, 1)
        _ConvectionSpotDensity ("Sunspot Density", Range(0, 1)) = 0.2
        _ConvectionSpotColor ("Sunspot Color", Color) = (0.02, 0.01, 0.01, 1)
        _ConvectionSpotHueSpeed ("Sunspot Hue Shift Speed", Range(0, 2)) = 0.1
    }

    SubShader
    {
        // VRCFallback: what safety-blocked viewers see instead of this shader
        // (_MainTex/_Color carry over to the fallback toon material).
        Tags { "RenderType"="Opaque" "Queue"="Geometry" "VRCFallback"="Toon" }
        LOD 200

        // Shared uniforms, helpers, and pattern functions compiled into every pass.
        // Keeps the ForwardBase and ForwardAdd fragment shaders in sync without duplication.
        CGINCLUDE
        #include "UnityCG.cginc"
        #include "UnityLightingCommon.cginc"
        #include "AutoLight.cginc"
        #include "UnityPBSLighting.cginc"
        #include "UnityImageBasedLighting.cginc"
        #include "Packages/com.llealloo.audiolink/Runtime/Shaders/AudioLink.cginc"

        sampler2D _MainTex;
        float4 _MainTex_ST;
        float4 _Color;

        sampler2D _MaskTex;
        float4 _MaskTex_ST;
        float _InvertMask;

        float _BatikScale;
        float _PlasmaScale;
        float _SwirlIntensity;
        float _SwirlSpeed;
        float _Distortion;
        float _WaxEdge;
        float _WaxEdgeSharpness;

        float4 _ColorA;
        float4 _ColorB;
        float4 _ColorC;
        float4 _WaxColor;
        float _PlasmaBlend;
        float _PlasmaAlpha;

        float _BaseMetallic;
        float _BaseSmoothness;
        float _PlasmaMetallic;
        float _PlasmaSmoothness;
        float _HeatGloss;
        float _WaxMetallic;
        float _WaxSmoothness;
        float _ConvectionMetallic;
        float _ConvectionSmoothness;
        float _ALGlossReact;

        float _EmissionStrength;
        float _PlasmaEmission;
        float _WaxEmission;
        float _ConvectionEmission;
        float _EmissionPulseSpeed;
        float _EmissionPulseAmount;

        float _ALBassReact;
        float _ALLowMidReact;
        float _ALHighMidReact;
        float _ALTrebleReact;
        float _ALColorBlend;
        float _ALSwirlReact;
        float _ALCrackReact;
        float _ALCrackWiden;
        float _ALFlowReact;
        float _ALEmissionBoost;
        float _ALSmoothing;
        float _ALMinSpeed;
        float _ALMaxSpeed;
        float _TriplanarSharpness;
        float _CrackShadow;
        float _CrackShadowWidth;
        float _CrackGlow;
        float _BevelStrength;
        float _BevelSharpness;
        float _BaseHeight;
        float _HeightSoftness;

        float _HueShiftSpeed;
        float _WaxHueShiftSpeed;
        float _CrackNormalStrength;

        float _IridescenceStrength;
        float _IridescenceShift;
        float _IridescencePower;

        float _ConvectionScale;
        float _ConvectionSpeed;
        float _ConvectionBlend;
        float4 _ConvectionHotColor;
        float4 _ConvectionCoolColor;
        float _ConvectionSpotDensity;
        float4 _ConvectionSpotColor;
        float _ConvectionSpotHueSpeed;

        float _AnimMode;

        // --- Hue shift ---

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

        // Thin-film-style iridescence for the wax web: a fresnel-driven sweep
        // through hue space, blended in with fresnel-weighted strength so the
        // authored wax color survives face-on and the rainbow lives at grazing
        // angles. A saturated ramp (not hueShift of the wax color) on purpose —
        // the default wax is near-black/achromatic, where a hue shift is a no-op.
        float3 applyIridescence(float3 waxColor, float3 normal, float3 viewDir)
        {
            float fres = pow(1.0 - saturate(dot(normal, viewDir)), _IridescencePower);
            float3 sheen = hsv2rgb(float3(frac(fres * _IridescenceShift), 1.0, 1.0));
            return lerp(waxColor, sheen, fres * _IridescenceStrength);
        }

        // --- Noise & pattern helpers ---

        // Constant rotation matrix for FBM octave decorrelation.
        // Declared static const so the compiler guarantees folding —
        // previously rebuilt inside fbm() on every one of the 9 calls per fragment.
        static const float2x2 FBM_ROT = float2x2(
            cos(0.5),  sin(0.5),
            -sin(0.5), cos(0.5)
        );

        // Fast sin-free hash (shadertrixx pattern).
        // Replaces the original sin()-based hash — sin() is ~4-8 ALU on GPU,
        // frac/dot is ~1. Saves ~8 ALU per gradientNoise call across 30 octaves.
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

            return lerp(lerp(dot(hash2(i + float2(0, 0)), f - float2(0, 0)),
                             dot(hash2(i + float2(1, 0)), f - float2(1, 0)), u.x),
                        lerp(dot(hash2(i + float2(0, 1)), f - float2(0, 1)),
                             dot(hash2(i + float2(1, 1)), f - float2(1, 1)), u.x), u.y);
        }

        float fbm(float2 p)
        {
            float value = 0.0;
            float amplitude = 0.5;
            static const float2 shift = float2(100.0, 100.0);
            [unroll]
            for (int i = 0; i < 3; i++)
            {
                value += amplitude * gradientNoise(p);
                p = mul(FBM_ROT, p) * 2.0 + shift;
                amplitude *= 0.5;
            }
            return value;
        }

        // Voronoi for batik wax-crack look
        float voronoi(float2 p)
        {
            float2 i = floor(p);
            float2 f = frac(p);
            float minDist = 1.0;
            float secondDist = 1.0;

            [unroll]
            for (int y = -1; y <= 1; y++)
            {
                [unroll]
                for (int x = -1; x <= 1; x++)
                {
                    float2 neighbor = float2(x, y);
                    float2 cellPoint = hash2(i + neighbor) * 0.5 + 0.5;
                    float dist = length(neighbor + cellPoint - f);
                    if (dist < minDist)
                    {
                        secondDist = minDist;
                        minDist = dist;
                    }
                    else if (dist < secondDist)
                    {
                        secondDist = dist;
                    }
                }
            }
            return secondDist - minDist;
        }

        // Plasma pattern (Classic style).
        // Quasi-periodic wave set: directions at golden-angle spacing with
        // incommensurate (phi / sqrt2) frequency and rate ratios. A sum of
        // incommensurate sinusoids never exactly re-aligns, so the pattern has
        // no visible spatial tile and no temporal loop — commensurate ratios
        // (10/5/3.33, rates 1/0.5/0.33/0.8) made the old version repeat.
        float plasma(float2 uv, float time)
        {
            float v = 0.0;
            v += sin(uv.x * 10.0 + time);
            v += sin(dot(uv, float2(-0.7374, 0.6756)) * 6.1803 + time * 0.6180);
            v += sin(dot(uv, float2(0.0874, -0.9962)) * 3.8197 + time * 0.3820);
            // Fixed center, phase advances with time — rings always expand outward.
            v += sin(sqrt(uv.x * uv.x + uv.y * uv.y + 1.0) * 7.0711 + time * 0.7071);
            return v * 0.25;
        }

        // Compute batik plasma for a single 2D plane.
        // antialiasFade is computed once from the 3D bakedPos in computeBatikTriplanar
        // and passed here so all three planes share the same fade value — avoids seams
        // at triplanar blend boundaries where per-plane fwidth values would diverge.
        void computeBatikPlane(float2 coord, float batikScale, float plasmaScale,
            float animTime, float crackTime, float swirlSpin, float audioDistortMult, float audioCrackMult,
            float waxEdge, float antialiasFade,
            out float plasmaVal, out float waxMask, out float edgeBand, out float2 crackGrad)
        {
            float2 uv_b = coord * batikScale;
            float2 uv_p = coord * plasmaScale;

            // Slow unidirectional scroll through FBM space — warp field evolves
            // organically but the traversal never reverses, so no backwards rotation.
            // swirlSpin adds a monotonic global rotation (audio-ratcheted, pre-wrapped
            // to 2π) — an envelope-scaled angle would twist and untwist on every beat.
            float swirlAngle = fbm(uv_p + float2(animTime * 0.04, animTime * 0.025)) * _SwirlIntensity + swirlSpin;
            float cosA = cos(swirlAngle);
            float sinA = sin(swirlAngle);
            float2 swirlUV = float2(
                uv_p.x * cosA - uv_p.y * sinA,
                uv_p.x * sinA + uv_p.y * cosA
            );

            #ifdef _PLASMASTYLE_MARBLE
                // Domain-warped fbm ("marble"): the inner fbm pair warps the outer
                // fbm's sampling domain — ink-in-water marbling. Hash noise is
                // aperiodic and every scroll offset rides the monotonic animTime,
                // so the veins flow forward with the music and never repeat.
                float2 q = float2(
                    fbm(swirlUV + float2(animTime * 0.030, animTime * 0.021)),
                    fbm(swirlUV + float2(5.2, 1.3) + float2(animTime * 0.026, animTime * 0.034))
                );
                plasmaVal = saturate(fbm(swirlUV + q * 1.8 + float2(animTime * 0.02, 0.0)) * 1.6 + 0.5);
            #else
                float p1 = plasma(swirlUV, animTime);
                float p2 = plasma(swirlUV * 1.5 + float2(3.1, 7.2), animTime * 0.7);
                plasmaVal = saturate((p1 + p2) * 0.5 + 0.5);
            #endif

            // The crack warp field scrolls on crackTime — a monotonic clock that bass
            // ratchets forward via chronotensity. Hits push the pattern in ONE
            // direction and it holds between hits; scaling the warp gain with the
            // bass envelope instead would lunge the pattern out and retract it.
            float2 distortedUV = uv_b + float2(
                fbm(uv_b + crackTime * 0.15),
                fbm(uv_b + float2(5.2, 1.3) + crackTime * 0.15)
            ) * (_Distortion * (1.0 + audioDistortMult));

            float cracks = voronoi(distortedUV);
            static const float EPS = 0.05;
            crackGrad = float2(
                voronoi(distortedUV + float2(EPS, 0)) - cracks,
                voronoi(distortedUV + float2(0, EPS)) - cracks
            ) * (1.0 / EPS);

            // Bass deepens the crack-normal emboss — a depth pop, not motion; the
            // field's forward motion comes from crackTime above.
            crackGrad *= antialiasFade * (1.0 + audioCrackMult);
            float fw = fwidth(cracks);
            float edgeHalfWidth = max(fw, waxEdge / _WaxEdgeSharpness);
            waxMask = (1.0 - smoothstep(waxEdge - edgeHalfWidth, waxEdge + edgeHalfWidth, cracks)) * antialiasFade;

            // 0 at the wax edge -> 1 past the shadow band. Drives the wax-overhang
            // contact shadow and the under-glow seam in the fragment stage.
            edgeBand = smoothstep(waxEdge, waxEdge + _CrackShadowWidth, cracks);
        }

        // Run all three triplanar planes and blend. Also outputs the crack-derived bumped
        // normal (object space) when _ENABLE_CRACK_NORMALS is active; otherwise passes
        // through float3(0,0,1) as an unused sentinel.
        void computeBatikTriplanar(
            float3 bakedPos, float3 bakedNormal,
            float animTime, float crackTime, float swirlSpin, float audioDistortMult, float audioCrackMult,
            float waxEdge, float3 triBlend,
            out float plasmaVal, out float waxMask, out float edgeBand, out float3 bumpedNormal)
        {
            // Compute antialiasFade once from 3D bakedPos so all three planes share
            // the same value. Per-plane fwidth diverges at blend seams; 3D fwidth doesn't.
            float pixelFootprint = length(fwidth(bakedPos)) * _BatikScale;
            float antialiasFade = 1.0 - smoothstep(0.05, 0.25, pixelFootprint);

            float plasmaXY, waxXY, plasmaYZ, waxYZ, plasmaXZ, waxXZ;
            float ebXY, ebYZ, ebXZ;
            float2 cgXY, cgYZ, cgXZ;
            computeBatikPlane(bakedPos.xy,                       _BatikScale, _PlasmaScale, animTime, crackTime, swirlSpin, audioDistortMult, audioCrackMult, waxEdge, antialiasFade, plasmaXY, waxXY, ebXY, cgXY);
            computeBatikPlane(bakedPos.yz + float2(17.3, 31.7), _BatikScale, _PlasmaScale, animTime, crackTime, swirlSpin, audioDistortMult, audioCrackMult, waxEdge, antialiasFade, plasmaYZ, waxYZ, ebYZ, cgYZ);
            computeBatikPlane(bakedPos.xz + float2(59.1, 23.4), _BatikScale, _PlasmaScale, animTime, crackTime, swirlSpin, audioDistortMult, audioCrackMult, waxEdge, antialiasFade, plasmaXZ, waxXZ, ebXZ, cgXZ);

            plasmaVal = plasmaXY * triBlend.z + plasmaYZ * triBlend.x + plasmaXZ * triBlend.y;
            waxMask   = waxXY   * triBlend.z + waxYZ   * triBlend.x + waxXZ   * triBlend.y;
            edgeBand  = ebXY    * triBlend.z + ebYZ    * triBlend.x + ebXZ    * triBlend.y;

            // Crack normals: reconstruct object-space normal from per-plane voronoi
            // gradients (computed via finite differences). Each plane maps its 2D gradient
            // to a local normal, then blend triplanarly.
            #ifdef _ENABLE_CRACK_NORMALS
                float3 nXY = float3(-cgXY.x, -cgXY.y, 1.0);
                float3 nYZ = float3(1.0, -cgYZ.x, -cgYZ.y);
                float3 nXZ = float3(-cgXZ.x, 1.0, -cgXZ.y);
                bumpedNormal = normalize(nXY * triBlend.z + nYZ * triBlend.x + nXZ * triBlend.y);
            #else
                bumpedNormal = float3(0, 0, 1);
            #endif
        }

        // Voronoi variant that also returns F1 (center distance) and a per-cell hash.
        // The existing voronoi() only exposes F2-F1 (edge distance).
        float3 convectionCell(float2 p)
        {
            float2 i = floor(p);
            float2 f = frac(p);
            float minDist = 8.0, secondDist = 8.0;
            float2 minCell = 0;
            [unroll]
            for (int cy = -1; cy <= 1; cy++)
            {
                [unroll]
                for (int cx = -1; cx <= 1; cx++)
                {
                    float2 neighbor = float2(cx, cy);
                    float2 cellPt   = hash2(i + neighbor) * 0.5 + 0.5;
                    float  dist     = length(neighbor + cellPt - f);
                    if (dist < minDist) { secondDist = minDist; minDist = dist; minCell = i + neighbor; }
                    else if (dist < secondDist) { secondDist = dist; }
                }
            }
            // Hash the winning cell's grid coord for sunspot designation.
            float h = frac(dot(minCell, float2(127.1, 311.7)) * 43758.5453);
            return float3(minDist, secondDist - minDist, h);
        }

        // Solar granulation plane: FBM-drifted voronoi cells with hot centers,
        // cool boundaries, and hash-selected sunspot regions.
        void computeConvectionPlane(float2 coord, float animTime,
            out float granuleVal, out float spotMask)
        {
            float2 uv = coord * _ConvectionScale;
            float  t  = animTime * _ConvectionSpeed;

            // Two FBM layers at different timescales to prevent axis-aligned streaking.
            float2 drift = float2(
                fbm(uv * 0.5 + float2(89.5, 23.1) + t * 0.15),
                fbm(uv * 0.5 + float2(12.3, 67.8) + t * 0.11)
            ) * 0.35;

            float3 cell     = convectionCell(uv + drift);
            float  F1       = cell.x;
            float  edgeDist = cell.y; // F2 - F1: 0 at cell boundary, larger inside
            float  cellHash = cell.z;

            // pow(0.5) widens the hot centre so it fills most of the cell;
            // the boundary term carves a dark lane at cell edges (edgeDist near 0),
            // making cell structure clearly readable without relying on colour contrast alone.
            float center   = pow(saturate(1.0 - F1 * 2.5), 0.5);
            float boundary = 1.0 - smoothstep(0.0, 0.07, edgeDist);
            granuleVal = saturate(center - boundary * 0.8);

            // Sunspot: selected by hash, darkest at centre, fades toward edge.
            spotMask = step(cellHash, _ConvectionSpotDensity) * saturate(1.0 - F1 * 3.5);
        }

        void computeConvectionTriplanar(
            float3 bakedPos, float3 triBlend, float animTime,
            out float granuleVal, out float spotMask)
        {
            float gXY, sXY, gYZ, sYZ, gXZ, sXZ;
            computeConvectionPlane(bakedPos.xy,                       animTime, gXY, sXY);
            computeConvectionPlane(bakedPos.yz + float2(41.7, 53.2), animTime, gYZ, sYZ);
            computeConvectionPlane(bakedPos.xz + float2(29.8, 73.6), animTime, gXZ, sXZ);
            granuleVal = gXY * triBlend.z + gYZ * triBlend.x + gXZ * triBlend.y;
            spotMask   = sXY * triBlend.z + sYZ * triBlend.x + sXZ * triBlend.y;
        }

        // Compute triplanar blend weights from a normal vector.
        float3 triplanarWeights(float3 n)
        {
            float3 w = abs(n);
            w = pow(w, _TriplanarSharpness);
            w /= max(w.x + w.y + w.z, 0.0001);
            w = saturate(w - 0.05);
            w /= max(w.x + w.y + w.z, 0.0001);
            return w;
        }

        // Standard metallic-workflow BRDF (GGX + energy-conserving diffuse), shared
        // by the ForwardBase and ForwardAdd passes when _ENABLE_PBR is active.
        // ms = (metallic, smoothness) composited per layer by the caller.
        float3 batikBRDF(float3 albedo, float2 ms, float3 normal, float3 viewDir,
                         float3 lightColor, float3 lightDir,
                         float3 indirectDiffuse, float3 indirectSpecular)
        {
            half3 specColor;
            half oneMinusReflectivity;
            half3 diffColor = DiffuseAndSpecularFromMetallic(albedo, ms.x, specColor, oneMinusReflectivity);
            UnityLight l;
            l.color = lightColor;
            l.dir   = lightDir;
            l.ndotl = 0; // deprecated field, recomputed inside UNITY_BRDF_PBS
            UnityIndirect gi;
            gi.diffuse  = indirectDiffuse;
            gi.specular = indirectSpecular;
            return UNITY_BRDF_PBS(diffColor, specColor, oneMinusReflectivity, ms.y, normal, viewDir, l, gi).rgb;
        }

        // Sample the effect mask, triplanar or UV, with invert.
        float sampleMask(float2 uv, float3 worldPos, float3 worldNormal)
        {
            float mask;
            #ifdef _MASK_TRIPLANAR
                float3 mNorm = abs(worldNormal);
                mNorm = pow(mNorm, _TriplanarSharpness);
                mNorm /= max(mNorm.x + mNorm.y + mNorm.z, 0.0001);
                float maskXY = tex2D(_MaskTex, worldPos.xy * _MaskTex_ST.xy + _MaskTex_ST.zw).r;
                float maskYZ = tex2D(_MaskTex, worldPos.yz * _MaskTex_ST.xy + _MaskTex_ST.zw).r;
                float maskXZ = tex2D(_MaskTex, worldPos.xz * _MaskTex_ST.xy + _MaskTex_ST.zw).r;
                mask = maskXY * mNorm.z + maskYZ * mNorm.x + maskXZ * mNorm.y;
            #else
                mask = tex2D(_MaskTex, TRANSFORM_TEX(uv, _MaskTex)).r;
            #endif
            return lerp(mask, 1.0 - mask, _InvertMask);
        }
        ENDCG

        // ------------------------------------------------------------------
        // ForwardBase — main directional light + ambient + emission + AL
        // ------------------------------------------------------------------
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fwdbase
            #pragma multi_compile_instancing
            #pragma skip_variants DYNAMICLIGHTMAP_ON LIGHTMAP_ON LIGHTMAP_SHADOW_MIXING DIRLIGHTMAP_COMBINED
            #pragma target 5.0
            #pragma warning (default : 3206)

            #pragma shader_feature_local _ANIMMODE_AUTO _ANIMMODE_AUDIOLINK
            #pragma shader_feature_local _PLASMASTYLE_CLASSIC _PLASMASTYLE_MARBLE
            #pragma shader_feature_local _HEIGHT_COMPOSITE
            #pragma shader_feature_local _ENABLE_PBR
            #pragma shader_feature_local _ENABLE_EMISSION
            #pragma shader_feature_local _ENABLE_HUE_SHIFT
            #pragma shader_feature_local _ENABLE_CRACK_NORMALS
            #pragma shader_feature_local _ENABLE_CONVECTION
            #pragma shader_feature_local _ENABLE_IRIDESCENCE
            #pragma shader_feature_local _MASK_TRIPLANAR

            struct appdata
            {
                float4 vertex    : POSITION;
                float3 normal    : NORMAL;
                float2 uv        : TEXCOORD0;
                float3 bakedPos  : TEXCOORD2;
                float3 bakedNormal : TEXCOORD3;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 pos         : SV_POSITION;
                float2 uv          : TEXCOORD0;
                float3 worldNormal : TEXCOORD1;
                float3 worldPos    : TEXCOORD2;
                SHADOW_COORDS(3)
                float3 bakedPos    : TEXCOORD4;
                float3 bakedNormal : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };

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

            float4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);

                // Normalize once, reuse throughout — each normalize() is a rsqrt+mul.
                float3 worldNormal = normalize(i.worldNormal);

                float4 baseTex = tex2D(_MainTex, i.uv) * _Color;
                float  mask    = sampleMask(i.uv, i.worldPos, worldNormal);

                // ---- Animation time & audio data ----
                float animTime          = _Time.y * _SwirlSpeed;
                float crackTime         = animTime;
                float flowTime          = animTime;
                float audioSwirlSpin    = 0.0;
                float audioDistortMult  = 0.0;
                float audioCrackMult    = 0.0;
                float audioIntensity    = 0.0;
                float4 audioColor       = float4(0, 0, 0, 0);
                float audioEmissionBoost = 0.0;
                float waxEdgeEff        = _WaxEdge;

                [branch]
                if (_AnimMode > 0.5 && AudioLinkIsAvailable())
                {
                    // Live bands (x=0) vs ~16-frame history (x=16, ~270ms at 60fps).
                    // Lerping between them gives true temporal smoothing rather than
                    // the old approach of picking a single distant history column.
                    float4 bandLive = float4(
                        AudioLinkLerp(float2(0, 0)).r,
                        AudioLinkLerp(float2(0, 1)).r,
                        AudioLinkLerp(float2(0, 2)).r,
                        AudioLinkLerp(float2(0, 3)).r
                    );
                    float4 bandDelay = float4(
                        AudioLinkLerp(float2(16, 0)).r,
                        AudioLinkLerp(float2(16, 1)).r,
                        AudioLinkLerp(float2(16, 2)).r,
                        AudioLinkLerp(float2(16, 3)).r
                    );
                    float4 bands  = lerp(bandLive, bandDelay, _ALSmoothing);
                    float bass    = bands.x;
                    float lowMid  = bands.y;
                    float highMid = bands.z;
                    float treble  = bands.w;

                    audioIntensity = bass    * _ALBassReact
                                   + lowMid  * _ALLowMidReact
                                   + highMid * _ALHighMidReact
                                   + treble  * _ALTrebleReact;

                    // ColorChord strip — world pos for triplanar consistency.
                    // WIDTH-1: AudioLinkLerp taps texel x+1, keeping both taps inside
                    // the 128-wide strip (out-of-bounds loads are undefined off-D3D).
                    float ccStripPos = frac(i.worldPos.x * 0.5 + i.worldPos.y * 0.3);
                    audioColor = AudioLinkLerp(ALPASS_CCSTRIP + float2(ccStripPos * (AUDIOLINK_WIDTH - 1), 0));

                    // Capped at 0.5: beats may not push the crack warp past 1.5x the authored
                    // _Distortion — beyond that, fwidth(cracks) inflates and the wax edge
                    // smears across whole voronoi cells for the duration of the transient.
                    audioDistortMult  = min((lowMid * _ALLowMidReact + highMid * _ALHighMidReact) * 0.5, 0.5);
                    // Bass reactivity for the crack layer, depth component: deepens the
                    // normal emboss on hits. Capped at 1 to keep normals sane.
                    // (The motion component is crackTime, set below.)
                    audioCrackMult    = min(bass * _ALCrackReact, 1.0);
                    // Beat-driven crack propagation: bass onsets widen the wax edge
                    // so the crack web spiders open on hits and heals between them.
                    // Deliberately an envelope (not a ratchet) — width is supposed
                    // to breathe with the beat, unlike the motion clocks above.
                    // Uses the smoothed band so _ALSmoothing damps the flutter.
                    waxEdgeEff        = _WaxEdge * (1.0 + min(bass * _ALCrackWiden, 3.0));
                    // Soft knee on the band sum: on a broadband hit all four bands pin at 1.0
                    // in the same frame, so the raw sum reaches the total of the reactivity
                    // sliders (up to 8). x/(1+x) asymptotes at 1, capping the boost at
                    // _ALEmissionBoost so beat frames stay out of bloom-to-white territory.
                    audioEmissionBoost = (audioIntensity / (1.0 + audioIntensity)) * _ALEmissionBoost;

                    // Chronotensity: monotonically increasing time accumulated by AudioLink.
                    // Unlike _Time.y * audioSpeed (which snaps backwards when speed drops after
                    // a loud beat), chronotensity never decreases between frames.
                    // _ALMinSpeed drives a wall-clock baseline; chronotensity adds beat-driven
                    // acceleration up to _ALMaxSpeed on top.
                    // Must be decoded with AudioLinkGetChronoTime (counter / 100000, the
                    // _Time.y-scale decoder) — AudioLinkDecodeDataAsSeconds runs 100x faster
                    // (enough to strobe the plasma per-frame on beats) and wraps at 27 bits.
                    float chronoTime = AudioLinkGetChronoTime(0, 0);
                    animTime = (_Time.y * _ALMinSpeed + chronoTime * max(0.0, _ALMaxSpeed - _ALMinSpeed)) * _SwirlSpeed;

                    // Crack-field clock: bass hits ratchet the warp field FORWARD via
                    // the monotonic chronotensity accumulator — it advances on onsets,
                    // holds between them, and can never run backwards.
                    crackTime = animTime + chronoTime * _ALCrackReact;
                    // Same forward ratchet for the plasma/swirl/convection clock —
                    // waves surge ahead on hits, drift at _ALMinSpeed between them.
                    flowTime  = animTime + chronoTime * _ALFlowReact;
                    // Swirl: monotonic forward rotation ratcheted by chronotensity —
                    // hits kick the spin ahead, it never twists back. Wrapped to 2π
                    // (rotation is periodic, so the wrap is seamless and sin/cos
                    // precision holds over long sessions). 0.15 tunes rad-per-chrono-unit.
                    audioSwirlSpin = fmod(chronoTime * (_ALSwirlReact * 0.15), 6.2831853);
                }

                // ---- View vector (per eye in VR; used by the wax bevel glint) ----
                #if defined(USING_STEREO_MATRICES)
                    float3 toCamera = unity_StereoWorldSpaceCameraPos[unity_StereoEyeIndex] - i.worldPos;
                #else
                    float3 toCamera = _WorldSpaceCameraPos.xyz - i.worldPos;
                #endif
                float3 viewDir = toCamera / max(length(toCamera), 0.0001);

                // ---- Triplanar batik plasma (baked rest-pose UVs, stable on skinned meshes) ----
                float3 bNorm = triplanarWeights(i.bakedNormal);

                float plasmaVal, waxMask, edgeBand;
                float3 bumpedNormal;
                computeBatikTriplanar(i.bakedPos, i.bakedNormal, flowTime, crackTime, audioSwirlSpin, audioDistortMult, audioCrackMult,
                    waxEdgeEff, bNorm, plasmaVal, waxMask, edgeBand, bumpedNormal);

                // Strength lerps between the geometric normal and the fully bumped result.
                #ifdef _ENABLE_CRACK_NORMALS
                    worldNormal = normalize(lerp(worldNormal, bumpedNormal, saturate(_CrackNormalStrength)));
                #endif

                // ---- Color mixing ----
                float3 plasmaColor = lerp(_ColorA.rgb, _ColorB.rgb, saturate(plasmaVal * 2.0));
                plasmaColor = lerp(plasmaColor, _ColorC.rgb, saturate(plasmaVal * 2.0 - 1.0));

                if (_AnimMode > 0.5)
                    plasmaColor = lerp(plasmaColor, audioColor.rgb, _ALColorBlend * saturate(audioIntensity));

                #ifdef _ENABLE_HUE_SHIFT
                    plasmaColor = hueShift(plasmaColor, frac(_Time.y * _HueShiftSpeed * 0.1));
                #endif

                // Contact shadow: the raised wax web shades the plasma in a soft
                // band just outside each crack — the strongest single cue that the
                // wax layer sits above the plasma.
                plasmaColor *= lerp(1.0 - _CrackShadow, 1.0, edgeBand);

                float3 waxColor = hueShift(_WaxColor.rgb, frac(_Time.y * _WaxHueShiftSpeed * 0.1));
                #ifdef _ENABLE_IRIDESCENCE
                    // Uses the (possibly crack-bumped) normal, so the sheen follows
                    // the wax relief. Also tints the wax emission below.
                    waxColor = applyIridescence(waxColor, worldNormal, viewDir);
                #endif

                // Plasma layer opacity: fades the plasma toward the base texture
                // without touching the wax web or the overall effect blend.
                float3 plasmaLayer = lerp(baseTex.rgb, plasmaColor, _PlasmaAlpha);

                // ---- Convection (evaluated before compositing) ----
                float  convGranule = 0.0, convSpot = 0.0;
                float3 convColor   = float3(0, 0, 0);
                #ifdef _ENABLE_CONVECTION
                    computeConvectionTriplanar(i.bakedPos, bNorm, flowTime, convGranule, convSpot);
                    convColor = lerp(_ConvectionCoolColor.rgb, _ConvectionHotColor.rgb, convGranule);
                    // Sunspots drift through hue on a wall clock, independent of audio.
                    convColor = lerp(convColor, hueShift(_ConvectionSpotColor.rgb, frac(_Time.y * _ConvectionSpotHueSpeed * 0.1)), convSpot);
                #endif

                // Per-layer surface response (metallic, smoothness), mirrored over
                // the albedo compositing below so each layer's gloss tracks exactly
                // where that layer is visible.
                #ifdef _ENABLE_PBR
                    float2 msBase   = float2(_BaseMetallic, _BaseSmoothness);
                    // Heat-to-gloss: bright (hot) plasma reads glossier — molten —
                    // with a positive slider, matte with a negative one.
                    float2 msPlasma = float2(_PlasmaMetallic,
                        saturate(_PlasmaSmoothness + (plasmaVal - 0.5) * _HeatGloss));
                    float2 msPlasmaLayer = lerp(msBase, msPlasma, _PlasmaAlpha);
                    float2 msWax    = float2(_WaxMetallic, _WaxSmoothness);
                    float2 msConv   = float2(_ConvectionMetallic, _ConvectionSmoothness);
                #endif

                #ifdef _HEIGHT_COMPOSITE
                    // Height-occlusion compositing: base / plasma / convection claim
                    // the pixel by height (softmax painter's algorithm) instead of
                    // blending uniformly — plasma crests poke through, granule tops
                    // rise out of the valleys. The blend sliders act as height gains;
                    // the wax web always composites on top.
                    float k       = 1.0 / _HeightSoftness;
                    float wBase   = exp2(_BaseHeight * k);
                    float wPlasma = exp2(plasmaVal * _PlasmaBlend * k);
                    #ifdef _ENABLE_CONVECTION
                        float wConv = exp2(convGranule * _ConvectionBlend * k);
                    #else
                        float wConv = 0.0;
                    #endif
                    float wSum = wBase + wPlasma + wConv;
                    float3 composite = (baseTex.rgb * wBase + plasmaLayer * wPlasma + convColor * wConv) / wSum;
                    composite = lerp(composite, waxColor, waxMask);
                    float3 finalColor  = lerp(baseTex.rgb, composite, mask);
                    // Per-layer emission below only where that layer wins the pixel.
                    float plasmaWeight = wPlasma / wSum;
                    float convWeight   = wConv / wSum;
                    #ifdef _ENABLE_PBR
                        float2 msComposite = (msBase * wBase + msPlasmaLayer * wPlasma + msConv * wConv) / wSum;
                        msComposite  = lerp(msComposite, msWax, waxMask);
                        float2 surfMS = lerp(msBase, msComposite, mask);
                    #endif
                #else
                    float3 batikColor  = lerp(plasmaLayer, waxColor, waxMask);
                    float3 finalColor  = lerp(baseTex.rgb, batikColor, _PlasmaBlend * mask);
                    #ifdef _ENABLE_CONVECTION
                        finalColor = lerp(finalColor, convColor, _ConvectionBlend * mask);
                    #endif
                    float plasmaWeight = 1.0;
                    float convWeight   = _ConvectionBlend;
                    #ifdef _ENABLE_PBR
                        float2 msBatik  = lerp(msPlasmaLayer, msWax, waxMask);
                        float2 surfMS   = lerp(msBase, msBatik, _PlasmaBlend * mask);
                        #ifdef _ENABLE_CONVECTION
                            surfMS = lerp(surfMS, msConv, _ConvectionBlend * mask);
                        #endif
                    #endif
                #endif

                #ifdef _ENABLE_PBR
                    // Bass liquefies the surface: the same soft-knee band sum that
                    // limits the emission boost pushes smoothness up on hits.
                    surfMS.y = saturate(surfMS.y + (audioIntensity / (1.0 + audioIntensity)) * _ALGlossReact * mask);
                #endif

                // ---- Lighting ----
                // Fix #3: in dark VRChat worlds _LightColor0 is black, collapsing diffuse
                // to zero. When luminance is low, fall back to the SH probe dominant
                // direction so specular/diffuse still reads correctly in unlit scenes.
                float lightLum        = Luminance(_LightColor0.rgb);
                float lightWeight     = smoothstep(0.0, 0.15, lightLum);
                float3 probeDominant  = normalize(float3(unity_SHAr.r, unity_SHAg.g, unity_SHAb.b));
                float3 effectiveLightDir = lerp(probeDominant, _WorldSpaceLightPos0.xyz, lightWeight);

                float shadow    = SHADOW_ATTENUATION(i);
                float3 ambient  = max(0, ShadeSH9(float4(worldNormal, 1.0)));

                #ifdef _ENABLE_PBR
                    // Metallic workflow: GGX specular + reflection probe. The probe
                    // sample keeps metals alive in unlit worlds the same way the SH
                    // dominant-direction fallback keeps diffuse alive.
                    Unity_GlossyEnvironmentData g;
                    g.roughness = SmoothnessToPerceptualRoughness(surfMS.y);
                    g.reflUVW   = reflect(-viewDir, worldNormal);
                    float3 probeSpec = Unity_GlossyEnvironment(
                        UNITY_PASS_TEXCUBE(unity_SpecCube0), unity_SpecCube0_HDR, g);
                    finalColor = batikBRDF(finalColor, surfMS, worldNormal, viewDir,
                        _LightColor0.rgb * shadow, effectiveLightDir, ambient, probeSpec);
                #else
                    float ndotl     = max(0.0, dot(worldNormal, effectiveLightDir));
                    float3 lighting = _LightColor0.rgb * ndotl * shadow;
                    finalColor *= (lighting + ambient);
                #endif

                // ---- Wax bevel glint ----
                #ifdef _ENABLE_CRACK_NORMALS
                {
                    // waxMask*(1-waxMask) peaks exactly on the edge transition, so
                    // the existing mask doubles as the bevel band — no extra field
                    // evaluation. Blinn highlight on the crack-bumped normal makes
                    // the wax rim catch the light like rounded raised wax.
                    float3 halfDir = normalize(effectiveLightDir + viewDir);
                    float  glint   = pow(max(0.0, dot(worldNormal, halfDir)), _BevelSharpness);
                    float  rim     = saturate(waxMask * (1.0 - waxMask) * 4.0);
                    finalColor += (_LightColor0.rgb * shadow + ambient) * glint * rim * _BevelStrength * mask;
                }
                #endif

                // ---- Emission ----
                #ifdef _ENABLE_EMISSION
                {
                    // Fix #1: previous formula had incorrect operator precedence —
                    // the * 0.5 + 0.5 remapping was floating outside the pulse group,
                    // adding a constant +0.5 when _EmissionPulseAmount was 0.
                    float sinVal = sin(_Time.y * _EmissionPulseSpeed * 6.2832) * 0.5 + 0.5;
                    float pulse  = lerp(1.0, sinVal, _EmissionPulseAmount);

                    // Emission is deliberately independent of _PlasmaAlpha — that
                    // slider fades the plasma ALBEDO toward the base texture; glow is
                    // authored per layer via the _*Emission sliders (scaled by the
                    // _EmissionStrength master). Tying glow to albedo opacity silently
                    // killed the plasma emission on low-alpha materials.
                    float emissionMask = (1.0 - waxMask) * mask * plasmaWeight;
                    float3 emission    = plasmaColor * _EmissionStrength * _PlasmaEmission * pulse * emissionMask;
                    emission          += waxColor * _EmissionStrength * _WaxEmission * pulse * waxMask * mask;
                    #ifdef _ENABLE_CONVECTION
                        emission      += convColor * _EmissionStrength * _ConvectionEmission * pulse
                                       * convWeight * (1.0 - waxMask) * mask;
                    #endif

                    if (_AnimMode > 0.5)
                        emission += plasmaColor * audioEmissionBoost * _PlasmaEmission * emissionMask;

                    // Under-glow: plasma light spilling out at the wax seams — the
                    // inverse of the contact-shadow band. Rides the (soft-knee
                    // limited) audio boost, so bass flares the seams.
                    emission += plasmaColor * _CrackGlow * (1.0 - edgeBand) * (1.0 - waxMask) * mask
                              * (1.0 + audioEmissionBoost);

                    finalColor += emission;
                }
                #endif

                return float4(finalColor, baseTex.a);
            }
            ENDCG
        }

        // ------------------------------------------------------------------
        // ShadowCaster — minimal pass for correct shadow casting
        // ------------------------------------------------------------------
        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }
            Cull Back
            CGPROGRAM
            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing
            #pragma target 5.0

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

        // ------------------------------------------------------------------
        // ForwardAdd — additional point/spot lights illuminate the full batik
        // pattern, not just the base texture.
        // Fix #4: bakedPos/bakedNormal now passed through so computeBatikTriplanar
        // runs here too, keeping lighting consistent with the base pass.
        // Uses auto animTime (no AudioLink — emission is base-pass only).
        // ------------------------------------------------------------------
        Pass
        {
            Tags { "LightMode" = "ForwardAdd" }
            Blend One One
            ZWrite Off

            CGPROGRAM
            #pragma vertex vertAdd
            #pragma fragment fragAdd
            #pragma multi_compile_fwdadd_fullshadows
            #pragma multi_compile_instancing
            #pragma target 5.0

            #pragma shader_feature_local _PLASMASTYLE_CLASSIC _PLASMASTYLE_MARBLE
            #pragma shader_feature_local _HEIGHT_COMPOSITE
            #pragma shader_feature_local _ENABLE_PBR
            #pragma shader_feature_local _ENABLE_CRACK_NORMALS
            #pragma shader_feature_local _ENABLE_CONVECTION
            #pragma shader_feature_local _ENABLE_IRIDESCENCE
            #pragma shader_feature_local _MASK_TRIPLANAR

            struct appdata_add
            {
                float4 vertex      : POSITION;
                float3 normal      : NORMAL;
                float2 uv          : TEXCOORD0;
                float3 bakedPos    : TEXCOORD2;
                float3 bakedNormal : TEXCOORD3;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f_add
            {
                float4 pos         : SV_POSITION;
                float2 uv          : TEXCOORD0;
                float3 worldNormal : TEXCOORD1;
                float3 worldPos    : TEXCOORD2;
                SHADOW_COORDS(3)
                float3 bakedPos    : TEXCOORD4;
                float3 bakedNormal : TEXCOORD5;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f_add vertAdd(appdata_add v)
            {
                v2f_add o;
                UNITY_INITIALIZE_OUTPUT(v2f_add, o);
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

            fixed4 fragAdd(v2f_add i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);

                float3 worldNormal = normalize(i.worldNormal);
                float4 baseTex     = tex2D(_MainTex, i.uv) * _Color;
                float  mask        = sampleMask(i.uv, i.worldPos, worldNormal);

                // Auto animation time — no AudioLink in add pass (emission is base only).
                float animTime = _Time.y * _SwirlSpeed;

                // View vector (per eye in VR) — used by iridescence and the PBR path.
                #if defined(USING_STEREO_MATRICES)
                    float3 toCamera = unity_StereoWorldSpaceCameraPos[unity_StereoEyeIndex] - i.worldPos;
                #else
                    float3 toCamera = _WorldSpaceCameraPos.xyz - i.worldPos;
                #endif
                float3 viewDir = toCamera / max(length(toCamera), 0.0001);

                float3 bNorm = triplanarWeights(i.bakedNormal);

                float plasmaVal, waxMask, edgeBand;
                float3 bumpedNormal;
                computeBatikTriplanar(i.bakedPos, i.bakedNormal, animTime, animTime, 0.0, 0.0, 0.0,
                    _WaxEdge, bNorm, plasmaVal, waxMask, edgeBand, bumpedNormal);

                #ifdef _ENABLE_CRACK_NORMALS
                    worldNormal = normalize(lerp(worldNormal, bumpedNormal, saturate(_CrackNormalStrength)));
                #endif

                float3 plasmaColor  = lerp(_ColorA.rgb, _ColorB.rgb, saturate(plasmaVal * 2.0));
                plasmaColor         = lerp(plasmaColor, _ColorC.rgb, saturate(plasmaVal * 2.0 - 1.0));
                // Contact shadow — keeps the add-pass shading consistent with base.
                plasmaColor        *= lerp(1.0 - _CrackShadow, 1.0, edgeBand);
                float3 waxColor     = hueShift(_WaxColor.rgb, frac(_Time.y * _WaxHueShiftSpeed * 0.1));
                #ifdef _ENABLE_IRIDESCENCE
                    waxColor = applyIridescence(waxColor, worldNormal, viewDir);
                #endif
                // Plasma layer opacity (matches base pass).
                float3 plasmaLayer  = lerp(baseTex.rgb, plasmaColor, _PlasmaAlpha);

                float  convGranule = 0.0, convSpot = 0.0;
                float3 convColor   = float3(0, 0, 0);
                #ifdef _ENABLE_CONVECTION
                    computeConvectionTriplanar(i.bakedPos, bNorm, animTime, convGranule, convSpot);
                    convColor = lerp(_ConvectionCoolColor.rgb, _ConvectionHotColor.rgb, convGranule);
                    convColor = lerp(convColor, hueShift(_ConvectionSpotColor.rgb, frac(_Time.y * _ConvectionSpotHueSpeed * 0.1)), convSpot);
                #endif

                // Per-layer surface response, mirrored from the base pass.
                #ifdef _ENABLE_PBR
                    float2 msBase   = float2(_BaseMetallic, _BaseSmoothness);
                    float2 msPlasma = float2(_PlasmaMetallic,
                        saturate(_PlasmaSmoothness + (plasmaVal - 0.5) * _HeatGloss));
                    float2 msPlasmaLayer = lerp(msBase, msPlasma, _PlasmaAlpha);
                    float2 msWax    = float2(_WaxMetallic, _WaxSmoothness);
                    float2 msConv   = float2(_ConvectionMetallic, _ConvectionSmoothness);
                #endif

                #ifdef _HEIGHT_COMPOSITE
                    // Mirror of the base pass height compositing (see there).
                    float k       = 1.0 / _HeightSoftness;
                    float wBase   = exp2(_BaseHeight * k);
                    float wPlasma = exp2(plasmaVal * _PlasmaBlend * k);
                    #ifdef _ENABLE_CONVECTION
                        float wConv = exp2(convGranule * _ConvectionBlend * k);
                    #else
                        float wConv = 0.0;
                    #endif
                    float wSum = wBase + wPlasma + wConv;
                    float3 composite = (baseTex.rgb * wBase + plasmaLayer * wPlasma + convColor * wConv) / wSum;
                    composite = lerp(composite, waxColor, waxMask);
                    float3 surfaceColor = lerp(baseTex.rgb, composite, mask);
                    #ifdef _ENABLE_PBR
                        float2 msComposite = (msBase * wBase + msPlasmaLayer * wPlasma + msConv * wConv) / wSum;
                        msComposite  = lerp(msComposite, msWax, waxMask);
                        float2 surfMS = lerp(msBase, msComposite, mask);
                    #endif
                #else
                    float3 batikColor   = lerp(plasmaLayer, waxColor, waxMask);
                    float3 surfaceColor = lerp(baseTex.rgb, batikColor, _PlasmaBlend * mask);
                    #ifdef _ENABLE_CONVECTION
                        surfaceColor = lerp(surfaceColor, convColor, _ConvectionBlend * mask);
                    #endif
                    #ifdef _ENABLE_PBR
                        float2 msBatik  = lerp(msPlasmaLayer, msWax, waxMask);
                        float2 surfMS   = lerp(msBase, msBatik, _PlasmaBlend * mask);
                        #ifdef _ENABLE_CONVECTION
                            surfMS = lerp(surfMS, msConv, _ConvectionBlend * mask);
                        #endif
                    #endif
                #endif

                float3 lightDir;
                #if defined(POINT) || defined(SPOT) || defined(POINT_COOKIE)
                    lightDir = normalize(_WorldSpaceLightPos0.xyz - i.worldPos);
                #else
                    lightDir = normalize(_WorldSpaceLightPos0.xyz);
                #endif

                float atten = SHADOW_ATTENUATION(i);

                #ifdef _ENABLE_PBR
                    // Add-pass specular: same BRDF as base, no indirect terms
                    // (ambient and probe reflections are base-pass only).
                    float3 lit = batikBRDF(surfaceColor, surfMS, worldNormal, viewDir,
                        _LightColor0.rgb * atten, lightDir, float3(0, 0, 0), float3(0, 0, 0));
                    return float4(lit, 1.0);
                #else
                    float ndotl    = max(0.0, dot(worldNormal, lightDir));
                    float3 diffuse = surfaceColor * _LightColor0.rgb * ndotl * atten;
                    return float4(diffuse, 1.0);
                #endif
            }
            ENDCG
        }
    }

    FallBack "Diffuse"
    CustomEditor "OTTLabs.BatikPlasmaShaderGUI"
}
