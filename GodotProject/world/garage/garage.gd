extends Node3D
## Separate replaceable blockout meshes; actual geometry and collision, not a billboard.
func _ready() -> void:
    var meshes := find_children("*", "MeshInstance3D", true, false)
    for child in meshes:
        var m := child as MeshInstance3D
        if m.mesh == null:
            continue
        var key := String(m.name)
        if key == "Yard" or key == "Driveway" or key == "Garage_Floor":
            continue # existing world surface is the temporary ground collider
        m.create_trimesh_collision()

    print("GAL_GARAGE_READY meshes=", meshes.size())
