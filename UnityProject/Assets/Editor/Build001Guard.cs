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
                || !System.IO.File.Exists("Assets/GrandAutoLife/Generated001/MobileURP.asset"))
                throw new BuildFailedException("Run GrandAutoLife.Editor.CloudBuild.PreExport before building.");
        }
    }
}
