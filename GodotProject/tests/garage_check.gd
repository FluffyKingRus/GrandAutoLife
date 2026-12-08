extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
func _initialize() -> void:
    var scene := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(scene)
    await process_frame
    await physics_frame
    await physics_frame
    var g := scene.get_node_or_null("GarageBlockout") as Node3D
    check(g != null, "Garage missing")
    if g == null:
        quit(1)
        return
    var meshes := g.find_children("*", "MeshInstance3D", true, false)
    check(meshes.size() == 89, "Missing garage mesh")
    check(g.find_children("*", "StaticBody3D", true, false).size() >= 86, "Missing collision")
    for name in ["Garage_Left", "Garage_Right", "Garage_Lintel", "Roof_Left", "Gate_Left", "Gate_Right", "Gate_Header", "Driveway"]:
        check(g.find_child(name, true, false) != null, "Missing " + name)
    var space := g.get_world_3d().direct_space_state
    var open_gate := PhysicsRayQueryParameters3D.create(g.to_global(Vector3(5.5, 1.1, 2.8)), g.to_global(Vector3(5.5, 1.1, -3)))
    check(space.intersect_ray(open_gate).is_empty(), "Gate obstructed")
    var fence_ray := PhysicsRayQueryParameters3D.create(g.to_global(Vector3(-5, 1.1, 1)), g.to_global(Vector3(-5, 1.1, -1)))
    check(not space.intersect_ray(fence_ray).is_empty(), "Fence not solid")
    var door_ray := PhysicsRayQueryParameters3D.create(g.to_global(Vector3(-5.4, 1.1, -11.2)), g.to_global(Vector3(-5.4, 1.1, -14.2)))
    check(space.intersect_ray(door_ray).is_empty(), "Garage door obstructed")
    check(absf(scene.get_node("MapCamera").rotation_degrees.x + 35.0) < .02, "Camera changed")
    print("GARAGE_CHECK ", failures, " failures; ", meshes.size(), " mesh parts")
    quit(1 if failures else 0)
