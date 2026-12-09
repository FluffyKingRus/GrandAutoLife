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
        if key.begins_with("FrontL") or key.begins_with("FrontR") or key.begins_with("Left_") or key.begins_with("Right_") or key.begins_with("Back_") or key in ["Gate_Left","Gate_Right","Gate_Header"]:
            var bounds:=m.get_aabb()
            var body:=StaticBody3D.new()
            body.collision_layer=1
            m.add_child(body)
            var solid:=CollisionShape3D.new()
            var shape:=BoxShape3D.new()
            shape.size=bounds.size
            solid.shape=shape
            solid.position=bounds.get_center()
            body.add_child(solid)
        else:
            m.create_trimesh_collision()

    print("GAL_GARAGE_READY meshes=", meshes.size())
