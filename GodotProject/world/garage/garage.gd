extends Node3D
## Separate replaceable blockout meshes; actual geometry and collision, not a billboard.
func _ready() -> void:
    for child in find_children("*", "MeshInstance3D", true, false):
        var m := child as MeshInstance3D
        if m.mesh == null:
            continue
        var key := String(m.name)
        if key == "Yard" or key == "Driveway" or key == "Garage_Floor":
            continue # existing world surface is the temporary ground collider
        m.create_trimesh_collision()
