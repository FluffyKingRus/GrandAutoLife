# Unity Build 001 — cloud smoke test
Unity Cloud Build Automation: repository main; project subfolder UnityProject; WebGL; 6000.6.12f1; automatic builds off. Advanced settings → Script hooks → Pre-Export method: GrandAutoLife.Editor.CloudBuild.PreExport. Save before manual build. Use project scene list (Build001.unity). Do not override scene list with other scenes.

The pre-export method generates the actual scene, URP assets and materials using editor APIs in the cloud checkout. The committed scene is a seed; Build001Guard rejects a build without preparation. Generated editor assets are not automatically written back to GitHub. Technical geometry only, not the GDD artistic target. No external FBX used for this smoke scene.

Acceptance:
1. Build status successful; log contains GAL_BUILD_001_PREEXPORT_OK.
2. Open hosted WebGL player or deploy extracted artifact to a static web host. For GitHub Pages deployment see ../webgl/README.md.
3. Main camera sees green ground, road, curb, lane marks, two blocks, moving orange object; no pink shaders.
4. HUD reads GrandAutoLife | Unity Build 001, URP, resolution and approximate FPS.
5. Pause/resume works; rotate phone to test both aspect ratios.
6. Runtime log GAL_BUILD_001_RUNTIME_OK, no fatal JS/WASM errors.
7. Record build time and quota. Do not retry repeatedly without checking log.

Official hook docs: https://docs.unity.com/en-us/build-automation/advanced-build-configuration/run-custom-scripts-during-the-build-process

## Cloud build #1 diagnosis (2026-12-08)
Cloud editor 6000.6.12f1 started with valid licensing; URP 17.6.0 resolved. Compilation failed at CloudBuild.cs:54 with CS0117 for PlayerSettings.defaultScreenOrientation. Removed the unsupported WebGL setting; runtime aspect-ratio handling remains unchanged. Start a new build from the latest main revision (not a replay of the failed revision). Editor compilation and actual WebGL rendering still require verification.

## Cloud build #2
2026-12-08: Ruslan's phone screenshot confirms WebGL runtime, URP, visible road and HUD (56 FPS at the captured moment). GitHub Pages hosting is a separate step; viewport clipping in Unity preview needs mobile verification.
