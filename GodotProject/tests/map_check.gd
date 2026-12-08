extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
func _initialize() -> void:
    var packed := load("res://main.tscn") as PackedScene
    if packed == null:
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child.call_deferred(scene)
    await process_frame
    await process_frame
    var cam := scene.get_node_or_null("MapCamera") as Camera3D
    check(cam != null and cam.current, "Current map camera missing")
    if cam != null:
        check(cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "Camera projection")
        check(absf(rad_to_deg(cam.rotation.x) + 55.0) < 0.01, "Pitch changed")
        check(absf(cam.size - 116.0) < 0.01, "Map scale changed")
    var meshes := scene.get_node("MapGeometry").find_children("*", "MeshInstance3D", true, false)
    check(meshes.size() == 11, "Unexpected number of mesh layers")
    check(scene.find_children("*", "StaticBody3D", true, false).size() >= 7, "Missing terrain collision")
    for n in meshes:
        check((n as MeshInstance3D).mesh != null, "Empty mesh " + String(n.name))
    print("MAP_CHECK ", failures, " failures; ", meshes.size(), " mesh layers")
    quit(1 if failures else 0)
