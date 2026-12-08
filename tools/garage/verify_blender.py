"""Check the real glTF mesh in Blender and roundtrip GLB for review."""
import bpy, sys
from pathlib import Path
src, out = map(Path, sys.argv[sys.argv.index("--")+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
assert "FINISHED" in bpy.ops.import_scene.gltf(filepath=str(src))
objs = [o for o in bpy.context.scene.objects if o.type=="MESH"]
assert len(objs)==89, len(objs)
for o in objs:
    assert len(o.data.polygons)>0 and o.data.uv_layers, o.name
    assert not o.data.validate(verbose=False), o.name
    assert all(p.area > 1e-7 for p in o.data.polygons), o.name
out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out.with_suffix(".blend")))
assert "FINISHED" in bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB")
bpy.ops.wm.read_factory_settings(use_empty=True)
assert "FINISHED" in bpy.ops.import_scene.gltf(filepath=str(out))
assert len([o for o in bpy.context.scene.objects if o.type=="MESH"])==89
print("GARAGE_BLENDER_OK")
