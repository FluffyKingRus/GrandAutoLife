"""Import the exported GLB into a clean Blender scene and verify dimensions."""
import argparse
import json
import sys
from pathlib import Path
import bpy
from mathutils import Vector

p = argparse.ArgumentParser()
p.add_argument("--output", required=True, type=Path)
out = p.parse_args(sys.argv[sys.argv.index("--") + 1:]).output
bpy.ops.wm.read_factory_settings(use_empty=True)
assert "FINISHED" in bpy.ops.import_scene.gltf(filepath=str(out / "road-smoke.glb"))
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(meshes) == 11, len(meshes)
bpy.context.view_layer.update()
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = [min(v[i] for v in corners) for i in range(3)]
hi = [max(v[i] for v in corners) for i in range(3)]
dims = [b-a for a,b in zip(lo,hi)]
for actual, target in zip(dims, (16, 10.4, 0.33)):
    assert abs(actual-target) < 0.005, dims
report = {"imported_meshes": len(meshes), "dimensions_m_blender_xyz": dims,
          "blender": bpy.app.version_string}
(out / "roundtrip.json").write_text(json.dumps(report, indent=2) + "\n")
print(report)
