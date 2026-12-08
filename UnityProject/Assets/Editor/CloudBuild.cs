using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace GrandAutoLife.Editor
{
    // Build 001 is intentionally a technical test, not the approved village design.
    public static class CloudBuild
    {
        private const string Root = "Assets/GrandAutoLife/Generated001";
        private const string ScenePath = "Assets/GrandAutoLife/Scenes/Build001.unity";

        [MenuItem("GrandAutoLife/Prepare Build 001")]
        public static void PreExport()
        {
            Directory.CreateDirectory(Root);
            AssetDatabase.Refresh();
            var renderer = AssetDatabase.LoadAssetAtPath<UniversalRendererData>(Root + "/Renderer.asset");
            if (renderer == null)
            {
                renderer = ScriptableObject.CreateInstance<UniversalRendererData>();
                AssetDatabase.CreateAsset(renderer, Root + "/Renderer.asset");
            }
            var pipeline = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(Root + "/MobileURP.asset");
            if (pipeline == null)
            {
                pipeline = UniversalRenderPipelineAsset.Create(renderer);
                AssetDatabase.CreateAsset(pipeline, Root + "/MobileURP.asset");
            }
            pipeline.renderScale = 1f;
            pipeline.msaaSampleCount = 2;
            pipeline.shadowDistance = 35f;
            pipeline.supportsHDR = false;
            GraphicsSettings.defaultRenderPipeline = pipeline;
            int currentQuality = QualitySettings.GetQualityLevel();
            for (int i = 0; i < QualitySettings.names.Length; i++)
            {
                QualitySettings.SetQualityLevel(i, false);
                QualitySettings.renderPipeline = pipeline;
            }
            QualitySettings.SetQualityLevel(currentQuality, false);
            EditorUtility.SetDirty(renderer);
            EditorUtility.SetDirty(pipeline);
            AssetDatabase.SaveAssets();

            PlayerSettings.productName = "GrandAutoLife";
            PlayerSettings.companyName = "Risovalle Russo";
            PlayerSettings.bundleVersion = "0.0.1";
            PlayerSettings.defaultScreenOrientation = UIOrientation.Portrait;
            PlayerSettings.defaultWebScreenWidth = 540;
            PlayerSettings.defaultWebScreenHeight = 960;
            PlayerSettings.WebGL.compressionFormat = WebGLCompressionFormat.Disabled;
            PlayerSettings.WebGL.memorySize = 128;
            PlayerSettings.colorSpace = ColorSpace.Linear;

            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            RenderSettings.ambientMode = AmbientMode.Flat;
            RenderSettings.ambientLight = new Color(0.55f, 0.60f, 0.68f);
            var cameraObject = new GameObject("Main Camera");
            cameraObject.tag = "MainCamera";
            var camera = cameraObject.AddComponent<Camera>();
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(0.49f, 0.72f, 0.87f);
            camera.orthographic = true;
            camera.orthographicSize = 11f;
            camera.nearClipPlane = 0.1f;
            camera.farClipPlane = 100f;
            cameraObject.transform.position = new Vector3(15, 20, -18);
            cameraObject.transform.LookAt(new Vector3(0, 0, 0));
            cameraObject.AddComponent<AudioListener>();
            cameraObject.AddComponent<Build001Probe>();

            var sunObject = new GameObject("Sun");
            var sun = sunObject.AddComponent<Light>();
            sun.type = LightType.Directional;
            sun.color = new Color(1f, 0.91f, 0.76f);
            sun.intensity = 1.3f;
            sun.shadows = LightShadows.Soft;
            sunObject.transform.rotation = Quaternion.Euler(48f, -35f, 0);
            RenderSettings.sun = sun;

            var grass = Mat("Grass", new Color(0.32f, 0.53f, 0.25f));
            var asphalt = Mat("Asphalt", new Color(0.17f, 0.19f, 0.22f));
            var curb = Mat("Concrete", new Color(0.62f, 0.59f, 0.51f));
            var white = Mat("Marking", new Color(0.96f, 0.91f, 0.78f));
            var orange = Mat("TestOrange", new Color(0.92f, 0.36f, 0.10f));
            var blue = Mat("TestBlue", new Color(0.10f, 0.46f, 0.71f));

            Box("Ground", new Vector3(0, -0.3f, 0), new Vector3(18, 0.5f, 18), grass);
            Box("Road", new Vector3(0, 0, 0), new Vector3(16, 0.15f, 5), asphalt);
            foreach (float z in new[] {-3f, 3f})
                Box("Sidewalk", new Vector3(0, 0.11f, z), new Vector3(16, 0.22f, 1), curb);
            for (int i = -3; i <= 3; i++)
                Box("Road marking " + i, new Vector3(i * 2f, 0.09f, 0), new Vector3(0.95f, 0.015f, 0.09f), white);
            Box("Orange test block", new Vector3(-2, 0.8f, 5), new Vector3(2, 1.7f, 2), orange);
            Box("Blue test block", new Vector3(2, 1.4f, 5), new Vector3(2, 2.9f, 2), blue);
            var moving = Box("Moving test object", new Vector3(-5, 0.45f, -1.2f), new Vector3(1.5f, 0.7f, 0.85f), orange);
            cameraObject.GetComponent<Build001Probe>().SetMovingObject(moving.transform);

            if (!EditorSceneManager.SaveScene(scene, ScenePath))
                throw new BuildFailedException("Build 001 scene could not be saved.");
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
            AssetDatabase.SaveAssets();
            if (GraphicsSettings.defaultRenderPipeline != pipeline || EditorBuildSettings.scenes.Length != 1)
                throw new BuildFailedException("Build 001 pipeline or scene configuration missing.");
            Debug.Log("GAL_BUILD_001_PREEXPORT_OK: URP, camera, light, scene and materials generated.");
        }

        private static Material Mat(string name, Color color)
        {
            var path = Root + "/" + name + ".mat";
            var mat = AssetDatabase.LoadAssetAtPath<Material>(path);
            var shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null) throw new BuildFailedException("URP Lit shader missing.");
            if (mat == null)
            {
                mat = new Material(shader);
                AssetDatabase.CreateAsset(mat, path);
            }
            mat.shader = shader;
            mat.SetColor("_BaseColor", color);
            mat.SetFloat("_Metallic", 0f);
            mat.SetFloat("_Smoothness", 0.15f);
            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static GameObject Box(string name, Vector3 pos, Vector3 scale, Material mat)
        {
            var go = GameObject.CreatePrimitive(PrimitiveType.Cube);
            go.name = name;
            go.transform.position = pos;
            go.transform.localScale = scale;
            go.GetComponent<MeshRenderer>().sharedMaterial = mat;
            return go;
        }
    }
}
