# Batik Plasma Swirl Shader

Audio-reactive batik surface shader for VRChat (Built-in render pipeline, forward
rendering). A voronoi wax-crack web and a swirling plasma color field are projected
triplanarly from rest-pose data baked into the mesh, so the pattern stays glued to
skinned meshes while bones move.

## Shaders

| Shader | Use |
|---|---|
| `OTT Labs/Batik Plasma Swirl` | PC — full feature set (convection overlay, depth parallax, triplanar masking, ForwardAdd lights) |
| `OTT Labs/Batik Plasma Swirl Mobile` | Quest / mobile — reduced cost, same AudioLink behavior. Note: VRChat only allows custom shaders in **worlds** on Android; Quest avatars are restricted to the `VRChat/Mobile` whitelist. |

## Features

- **Animation modes:** Auto (wall clock) or **AudioLink** — chronotensity-driven
  pattern time plus band-reactive swirl, distortion and emission (soft-knee limited
  so beat transients cannot bloom to white), optional ColorChord color blend.
- Emission with pulse, hue shift, crack-derived normal bumping, effect masking.
- PC only: solar-convection overlay, stereo depth parallax, world-space triplanar masking.

## Setup

1. Install via VCC (this package depends on [AudioLink](https://github.com/llealloo/audiolink)).
2. Bake rest-pose UVs into your mesh: **OTT Labs → Batik Shader → Bake Triplanar UVs**
   (writes object-space positions to UV2 and normals to UV3, saved as a new mesh asset).
3. Assign one of the shaders to a material on the baked mesh.

## License

MIT — see [LICENSE](LICENSE).
