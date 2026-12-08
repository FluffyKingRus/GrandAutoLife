"""Technical smoke asset, not the approved world design."""
import argparse
import sys
from pathlib import Path
import bpy
from mathutils import Vector

def material(name, color, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat

def block(name, loc, size, mat, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    ob = bpy.context.object
    ob.name = name
    ob.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    ob.data.materials.append(mat)
    if bevel:
        mod = ob.modifiers.new("Edge chamfer", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return ob

def aim(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat("-Z", "Y").to_euler()

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    asphalt = material("Asphalt_Warm", (0.105, 0.11, 0.12), 0.92)
    concrete = material("Sidewalk_Concrete", (0.57, 0.51, 0.40), 0.85)
    curb = material("Curb_Stone", (0.72, 0.66, 0.55), 0.8)
    paint = material("Marking_Ivory", (0.9, 0.87, 0.76), 0.65)
    # Road runs along Blender X; Z up, metres. Top of asphalt = 0.
    block("Road_Asphalt", (0, 0, -0.10), (16, 7, 0.2), asphalt)
    for side, sign in (("L", -1), ("R", 1)):
        block("Sidewalk_" + side, (0, sign * 4.40, 0.015), (16, 1.6, 0.23), concrete)
        block("Curb_" + side, (0, sign * 3.60, 0.005), (16, 0.2, 0.25), curb, 0.035)
        block("EdgeLine_" + side, (0, sign * 3.25, 0.004), (16, 0.10, 0.008), paint)
    for i, x in enumerate((-6, -2, 2, 6)):
        block(f"CenterDash_{i:02}", (x, 0, 0.004), (2, 0.12, 0.008), paint)
    meshes = [o for o in scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    result = bpy.ops.export_scene.gltf(filepath=str(out / "road-smoke.glb"), export_format="GLB",
        use_selection=True, export_yup=True, export_animations=False)
    assert "FINISHED" in result
    bpy.ops.object.select_all(action="DESELECT")
    # Preview lights and camera intentionally excluded from the runtime GLB.
    world = bpy.data.worlds.new("Preview_World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes.get("Background").inputs[0].default_value = (0.62, 0.72, 0.9, 1)
    world.node_tree.nodes.get("Background").inputs[1].default_value = 0.45
    bpy.ops.object.light_add(type="SUN", location=(4, -6, 12))
    sun = bpy.context.object
    sun.data.energy = 2.5
    sun.data.angle = 0.15
    aim(sun, (0, 0, 0))
    bpy.ops.object.camera_add(location=(13, -17, 15))
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 21
    aim(camera, (0, 0, 0))
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.render.resolution_x = 960
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = True
    scene.render.filepath = str(out / "road-smoke.png")
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "road-smoke.blend"))
    bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    main()
