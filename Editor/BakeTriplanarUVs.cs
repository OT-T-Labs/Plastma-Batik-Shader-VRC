using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;
using System.Collections.Generic;

namespace OTTLabs
{
    public class BakeTriplanarUVs : EditorWindow
    {
        private GameObject targetObject;
        private Vector2    _scroll;

        // Scan cache — refreshed when the target changes, on Rescan, and after a bake.
        private GameObject _scannedTarget;
        private readonly List<MeshEntry> _entries = new();

        private struct MeshEntry
        {
            public Mesh mesh;
            public bool skinned;
            public bool baked;      // 3-component TEXCOORD2 + TEXCOORD3 present
        }

        private static readonly Color ColBaked    = new(0.55f, 1f,    0.65f);
        private static readonly Color ColNotBaked = new(1f,    0.75f, 0.4f);

        [MenuItem("OTT Labs/Batik Shader/Bake Triplanar UVs")]
        static void ShowWindow()
        {
            GetWindow<BakeTriplanarUVs>("Bake Triplanar UVs");
        }

        void OnGUI()
        {
            EditorGUILayout.LabelField("Bake Rest-Pose Positions into UV Channels", EditorStyles.boldLabel);
            EditorGUILayout.HelpBox(
                "The Batik Plasma Swirl shader reads its triplanar projection from:\n" +
                "  UV2 (TEXCOORD2) = object-space rest position\n" +
                "  UV3 (TEXCOORD3) = object-space rest normal\n" +
                "so the pattern stays glued to the surface while bones move.\n\n" +
                "Baking saves a copy of each mesh as a new .asset (originals are untouched) " +
                "and assigns the copy to its renderer. Re-bake after any change to the " +
                "source mesh.",
                MessageType.Info);

            targetObject = (GameObject)EditorGUILayout.ObjectField(
                "Target Object", targetObject, typeof(GameObject), true);

            if (targetObject == null && Selection.activeGameObject != null)
                targetObject = Selection.activeGameObject;

            if (_scannedTarget != targetObject)
                ScanTarget();

            if (targetObject == null)
            {
                EditorGUILayout.HelpBox(
                    "Select a GameObject with SkinnedMeshRenderers or MeshFilters.",
                    MessageType.None);
                return;
            }

            EditorGUILayout.Space();

            // ── Discovered meshes ────────────────────────────────────────────
            int bakedCount = 0;
            foreach (var e in _entries)
                if (e.baked) bakedCount++;

            EditorGUILayout.BeginHorizontal();
            EditorGUILayout.LabelField(
                _entries.Count == 0
                    ? "No meshes found under the target."
                    : $"{_entries.Count} mesh(es) found — {bakedCount} baked, {_entries.Count - bakedCount} not baked",
                EditorStyles.miniLabel);
            if (GUILayout.Button("Rescan", GUILayout.Width(60)))
                ScanTarget();
            EditorGUILayout.EndHorizontal();

            if (_entries.Count > 0)
            {
                _scroll = EditorGUILayout.BeginScrollView(_scroll,
                    GUILayout.MaxHeight(Mathf.Min(_entries.Count * 22f + 8f, 240f)));

                foreach (var e in _entries)
                    DrawEntryRow(e);

                EditorGUILayout.EndScrollView();
            }

            EditorGUILayout.Space();

            EditorGUI.BeginDisabledGroup(_entries.Count == 0);
            if (GUILayout.Button($"Bake UVs ({_entries.Count} mesh(es))", GUILayout.Height(28)))
            {
                BakeAll(targetObject);
                ScanTarget();
            }
            EditorGUI.EndDisabledGroup();

            if (bakedCount == _entries.Count && _entries.Count > 0)
                EditorGUILayout.LabelField(
                    "All meshes carry bake data. Re-baking creates fresh copies.",
                    EditorStyles.miniLabel);
        }

        void DrawEntryRow(MeshEntry e)
        {
            EditorGUILayout.BeginHorizontal();

            // Object field for click-to-ping; disabled so it can't be reassigned.
            EditorGUI.BeginDisabledGroup(true);
            EditorGUILayout.ObjectField(e.mesh, typeof(Mesh), false, GUILayout.MinWidth(140));
            EditorGUI.EndDisabledGroup();

            GUILayout.Label(e.skinned ? "skinned" : "static", EditorStyles.miniLabel, GUILayout.Width(50));
            GUILayout.Label($"{e.mesh.vertexCount:n0} verts", EditorStyles.miniLabel, GUILayout.Width(80));

            Color prev = GUI.color;
            GUI.color = e.baked ? ColBaked : ColNotBaked;
            GUILayout.Label(e.baked ? "baked ✓" : "not baked", EditorStyles.miniLabel, GUILayout.Width(70));
            GUI.color = prev;

            EditorGUILayout.EndHorizontal();
        }

        // ── Scanning ─────────────────────────────────────────────────────────

        void ScanTarget()
        {
            _scannedTarget = targetObject;
            _entries.Clear();

            if (targetObject == null) return;

            foreach (var smr in targetObject.GetComponentsInChildren<SkinnedMeshRenderer>(true))
            {
                if (smr.sharedMesh == null) continue;
                _entries.Add(new MeshEntry { mesh = smr.sharedMesh, skinned = true, baked = IsBaked(smr.sharedMesh) });
            }

            foreach (var mf in targetObject.GetComponentsInChildren<MeshFilter>(true))
            {
                if (mf.sharedMesh == null) continue;
                _entries.Add(new MeshEntry { mesh = mf.sharedMesh, skinned = false, baked = IsBaked(mf.sharedMesh) });
            }
        }

        // The shader needs xyz in both channels; a plain 2D UV set in TEXCOORD2/3
        // (e.g. a lightmap UV) must not count as baked.
        static bool IsBaked(Mesh m) =>
            m.HasVertexAttribute(VertexAttribute.TexCoord2) &&
            m.HasVertexAttribute(VertexAttribute.TexCoord3) &&
            m.GetVertexAttributeDimension(VertexAttribute.TexCoord2) >= 3 &&
            m.GetVertexAttributeDimension(VertexAttribute.TexCoord3) >= 3;

        // ── Baking ───────────────────────────────────────────────────────────

        static void BakeAll(GameObject root)
        {
            int count = 0;

            foreach (var smr in root.GetComponentsInChildren<SkinnedMeshRenderer>(true))
            {
                Mesh original = smr.sharedMesh;
                if (original == null) continue;
                Mesh baked = BakeMesh(original);
                if (baked != null)
                {
                    Undo.RecordObject(smr, "Bake Triplanar UVs");
                    smr.sharedMesh = baked;
                    count++;
                }
            }

            foreach (var mf in root.GetComponentsInChildren<MeshFilter>(true))
            {
                Mesh original = mf.sharedMesh;
                if (original == null) continue;
                Mesh baked = BakeMesh(original);
                if (baked != null)
                {
                    Undo.RecordObject(mf, "Bake Triplanar UVs");
                    mf.sharedMesh = baked;
                    count++;
                }
            }

            if (count > 0)
                EditorUtility.DisplayDialog("Bake Triplanar UVs",
                    $"Successfully baked triplanar UVs for {count} mesh(es).\n\n" +
                    "UV2 = object-space position\nUV3 = object-space normal", "OK");
            else
                EditorUtility.DisplayDialog("Bake Triplanar UVs",
                    "No meshes found on the selected object.", "OK");
        }

        static Mesh BakeMesh(Mesh original)
        {
            Mesh mesh = Object.Instantiate(original);
            mesh.name = original.name.EndsWith("_TriplanarUV")
                ? original.name
                : original.name + "_TriplanarUV";

            Vector3[] vertices = mesh.vertices;
            Vector3[] normals  = mesh.normals;

            if (vertices == null || vertices.Length == 0) return null;

            if (normals == null || normals.Length != vertices.Length)
            {
                mesh.RecalculateNormals();
                normals = mesh.normals;
            }

            var uv2 = new List<Vector3>(vertices.Length);
            for (int i = 0; i < vertices.Length; i++) uv2.Add(vertices[i]);

            var uv3 = new List<Vector3>(normals.Length);
            for (int i = 0; i < normals.Length; i++) uv3.Add(normals[i]);

            mesh.SetUVs(2, uv2);
            mesh.SetUVs(3, uv3);

            string path = EditorUtility.SaveFilePanelInProject(
                "Save Baked Mesh", mesh.name, "asset",
                "Choose where to save the mesh with baked triplanar UVs");

            if (string.IsNullOrEmpty(path)) return null;

            AssetDatabase.CreateAsset(mesh, path);
            AssetDatabase.SaveAssets();
            return mesh;
        }
    }
}
