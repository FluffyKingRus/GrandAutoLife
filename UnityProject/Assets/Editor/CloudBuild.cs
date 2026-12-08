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
    // Stable cloud entrypoint; Build 002 creates a preliminary coast environment.
    public static class CloudBuild
    {
        private const string Root = "Assets/GrandAutoLife/Generated002";
        private const string ScenePath = "Assets/GrandAutoLife/Scenes/Build002.unity";

        [MenuItem("GrandAutoLife/Prepare Build 002")]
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
            pipeline.shadowDistance = 60f;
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
            PlayerSettings.companyName = "GrandAutoLife";
            PlayerSettings.bundleVersion = "0.0.2";
            // WebGL orientation follows the browser viewport; the runtime camera adapts to its aspect ratio.
            PlayerSettings.defaultWebScreenWidth = 540;
            PlayerSettings.defaultWebScreenHeight = 960;
            PlayerSettings.WebGL.compressionFormat = WebGLCompressionFormat.Disabled;
            PlayerSettings.colorSpace = ColorSpace.Linear;

            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            CoastalEnvironment.Build(Root);
            if (!EditorSceneManager.SaveScene(scene, ScenePath))
                throw new BuildFailedException("Build 002 scene could not be saved.");
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
            AssetDatabase.SaveAssets();
            if (GraphicsSettings.defaultRenderPipeline != pipeline || EditorBuildSettings.scenes.Length != 1)
                throw new BuildFailedException("Build 002 pipeline or scene configuration missing.");
            Debug.Log("GAL_BUILD_002_PREEXPORT_OK: coastal environment, roads, sea and camera.");
        }
    }
}
