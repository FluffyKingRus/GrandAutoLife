using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine.Rendering.Universal;
using UnityEngine.Rendering;

namespace GrandAutoLife.Editor
{
    public sealed class Build001Guard : IPreprocessBuildWithReport
    {
        public int callbackOrder => -100;
        public void OnPreprocessBuild(BuildReport report)
        {
            if (!(GraphicsSettings.defaultRenderPipeline is UniversalRenderPipelineAsset)
                || !System.IO.File.Exists("Assets/GrandAutoLife/Generated002/MobileURP.asset")
                || EditorBuildSettings.scenes.Length != 1
                || EditorBuildSettings.scenes[0].path != "Assets/GrandAutoLife/Scenes/Build002.unity")
                throw new BuildFailedException("Run GrandAutoLife.Editor.CloudBuild.PreExport before building.");
        }
    }
}
