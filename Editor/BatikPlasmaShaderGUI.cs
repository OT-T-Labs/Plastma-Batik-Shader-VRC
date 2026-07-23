using System.Collections.Generic;
using System.Linq;
using UnityEditor;
using UnityEngine;

namespace OTTLabs
{
    // Foldout-grouped material inspector for "OTT Labs/Batik Plasma Swirl" and
    // its Mobile variant. Groups list property names; entries missing from the
    // active shader are skipped, so both shaders share this GUI. Properties not
    // listed in any group render in a trailing "Other" group, so new shader
    // properties never silently vanish from the inspector.
    public class BatikPlasmaShaderGUI : ShaderGUI
    {
        private struct Group
        {
            public string title;
            public bool openByDefault;
            public string[] props;
        }

        private static readonly Group[] Groups =
        {
            new Group { title = "Base", openByDefault = true, props = new[]
                { "_MainTex", "_Color" } },
            new Group { title = "Effect Mask", props = new[]
                { "_MaskTex", "_InvertMask", "_MaskTriplanar" } },
            new Group { title = "Pattern", openByDefault = true, props = new[]
                { "_PlasmaStyle", "_TriplanarSharpness", "_BatikScale", "_PlasmaScale",
                  "_SwirlIntensity", "_SwirlSpeed", "_Distortion", "_WaxEdge", "_WaxEdgeSharpness" } },
            new Group { title = "Colors", openByDefault = true, props = new[]
                { "_ColorA", "_ColorB", "_ColorC", "_WaxColor", "_PlasmaBlend", "_PlasmaAlpha" } },
            new Group { title = "Wax Iridescence", props = new[]
                { "_EnableIridescence", "_IridescenceStrength", "_IridescenceShift", "_IridescencePower" } },
            new Group { title = "Layer Depth Cues", props = new[]
                { "_CrackShadow", "_CrackShadowWidth", "_CrackGlow", "_BevelStrength", "_BevelSharpness" } },
            new Group { title = "Height Compositing", props = new[]
                { "_HeightComposite", "_BaseHeight", "_HeightSoftness" } },
            new Group { title = "Surface (Metallic / Smoothness)", props = new[]
                { "_EnablePBR", "_BaseMetallic", "_BaseSmoothness", "_PlasmaMetallic", "_PlasmaSmoothness",
                  "_HeatGloss", "_WaxMetallic", "_WaxSmoothness", "_ConvectionMetallic",
                  "_ConvectionSmoothness", "_ALGlossReact" } },
            new Group { title = "Emission", props = new[]
                { "_EnableEmission", "_EmissionStrength", "_PlasmaEmission", "_WaxEmission",
                  "_ConvectionEmission", "_EmissionPulseSpeed", "_EmissionPulseAmount" } },
            new Group { title = "Animation / AudioLink", props = new[]
                { "_AnimMode", "_ALBassReact", "_ALLowMidReact", "_ALHighMidReact", "_ALTrebleReact",
                  "_ALColorBlend", "_ALSwirlReact", "_ALCrackReact", "_ALCrackWiden", "_ALFlowReact",
                  "_ALEmissionBoost", "_ALSmoothing", "_ALMinSpeed", "_ALMaxSpeed" } },
            new Group { title = "Hue Shift", props = new[]
                { "_EnableHueShift", "_HueShiftSpeed", "_WaxHueShiftSpeed" } },
            new Group { title = "Crack Normals", props = new[]
                { "_EnableCrackNormals", "_CrackNormalStrength" } },
            new Group { title = "Convection", props = new[]
                { "_EnableConvection", "_ConvectionScale", "_ConvectionSpeed", "_ConvectionBlend",
                  "_ConvectionHotColor", "_ConvectionCoolColor", "_ConvectionSpotDensity",
                  "_ConvectionSpotColor", "_ConvectionSpotHueSpeed" } },
        };

        public override void OnGUI(MaterialEditor materialEditor, MaterialProperty[] properties)
        {
            var byName = properties.ToDictionary(p => p.name, p => p);
            var consumed = new HashSet<string>();

            foreach (var group in Groups)
            {
                var present = group.props.Where(byName.ContainsKey).ToArray();
                if (present.Length == 0)
                    continue;
                foreach (var name in present)
                    consumed.Add(name);

                if (!Foldout(group.title, group.openByDefault))
                    continue;

                EditorGUI.indentLevel++;
                foreach (var name in present)
                {
                    var p = byName[name];
                    materialEditor.ShaderProperty(p, p.displayName);
                }
                EditorGUI.indentLevel--;
                EditorGUILayout.Space(4);
            }

            var leftovers = properties.Where(p => !consumed.Contains(p.name)
                && (p.flags & MaterialProperty.PropFlags.HideInInspector) == 0).ToArray();
            if (leftovers.Length > 0 && Foldout("Other", false))
            {
                EditorGUI.indentLevel++;
                foreach (var p in leftovers)
                    materialEditor.ShaderProperty(p, p.displayName);
                EditorGUI.indentLevel--;
            }

            EditorGUILayout.Space(8);
            materialEditor.RenderQueueField();
            materialEditor.EnableInstancingField();
            materialEditor.DoubleSidedGIField();
        }

        // Foldout state persists per editor session (survives selection changes,
        // resets on editor restart).
        private static bool Foldout(string title, bool openByDefault)
        {
            string key = "OTTLabs.BatikPlasmaShaderGUI." + title;
            bool open = SessionState.GetBool(key, openByDefault);
            bool next = EditorGUILayout.BeginFoldoutHeaderGroup(open, title);
            EditorGUILayout.EndFoldoutHeaderGroup();
            if (next != open)
                SessionState.SetBool(key, next);
            return next;
        }
    }
}
