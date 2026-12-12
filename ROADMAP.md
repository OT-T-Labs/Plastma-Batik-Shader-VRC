# Batik Plasma Swirl — Roadmap

Feature planning for the `de.ott-labs.batik-plasma-shader` VPM package.
Status: ✅ shipped · 🔨 in progress · 💡 planned · 🧊 backlog (no committed release)

## v1.1.0 — Emission overhaul (released 2026-07-22)

- ✅ Per-layer emission strengths (`_PlasmaEmission`, `_WaxEmission`, `_ConvectionEmission`)
  under the `_EmissionStrength` master
- ✅ Emission decoupled from `_PlasmaAlpha` (albedo opacity no longer kills glow)

## v1.2.0 — Surface response & inspector (released 2026-07-26)

- ✅ **Metallic / smoothness PBR path** (`_ENABLE_PBR`, PC only): standard GGX BRDF +
  reflection probes, per-layer metallic/smoothness composited with the albedo weights,
  plasma heat-to-gloss mapping (`_HeatGloss`), AudioLink gloss reactivity (`_ALGlossReact`)
- ✅ **Iridescent wax veins** (`_ENABLE_IRIDESCENCE`): fresnel-driven hue sweep on the
  wax web — oil-slick colors that shift with viewing angle; also tints wax emission
- ✅ **Beat-driven crack propagation** (`_ALCrackWiden`): bass onsets widen the wax
  edge so the crack web visibly spiders open on hits and heals between them
- ✅ **Custom ShaderGUI**: foldout sections for the (now 70+) properties, shared by the
  PC and Mobile shaders

## v1.2.2 - Comments (released 2026-12-12)

- 1.2.1 was tagged, but its release job did not build; 1.2.2 is the same package.
- ✅ Shader comments describe the code only. No change in behaviour.

## v1.3.0 — Material depth (planned)

- 💡 Clearcoat: second fixed high-gloss specular lobe (lacquered cloth)
- 💡 Wax parallax: view-dependent offset of the plasma inside crack cells so the wax
  web reads as physically raised (2–3 extra pattern taps)
- 💡 Gradient LUT colors: ramp texture replaces the fixed A/B/C plasma colors
- 💡 Blackbody emission ramp: plasma value through a temperature curve
  (deep red → orange → white-blue); combines with heat-to-gloss

## v1.4.0 — Audio choreography (planned)

- 💡 Band-split layer mapping: bass → convection, mids → plasma, treble → wax glint
- 💡 Ripple-from-center: sample AudioLink amplitude history by baked-space distance so
  beats radiate outward across the mesh
- 💡 VU-meter mode: four bands mapped against baked-space height
- 💡 Anisotropic plasma specular: GGX highlight stretched along the swirl flow

## Backlog

- 🧊 Third plasma style "Lichtenberg" (branching fractal cracks)
- 🧊 Distance LOD: full effect fade to base texture at range (fill-rate saver)
- 🧊 Mobile parity for iridescence (fresnel is cheap — candidate for promotion)
- 🧊 Matcap fallback for probe-less worlds
