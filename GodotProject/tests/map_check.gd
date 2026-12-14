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
        check(cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "Perspective projection missing")
        check(absf(cam.rotation_degrees.x + 35.0) < 0.02, "Pitch changed")
        check(absf(cam.rotation_degrees.y - 35.0) < 0.02, "Yaw conversion changed")
        check(absf(cam.fov - 50.0) < 0.01, "FOV changed")
        check(absf(cam.near - 0.3) < 0.01 and absf(cam.far - 1500.0) < 0.01, "Clip planes changed")
        var player := scene.get_node("Player") as Node3D
        var start_focus := Vector3(player.position.x,0,player.position.z)
        check(cam.position.distance_to(start_focus+cam.basis.z*38.0)<.02,"Initial camera frames the hero")
        # Retain the previous wide-map regression checks at their original distance.
        scene.set("_focus",Vector2.ZERO)
        scene.set("_distance",280.0)
        scene.call("_apply_camera")
        scene.set_process(false)
        scene.call("_zoom", 0.5)
        check(cam.position.distance_to(cam.basis.z * 280.0) < .02,"Zoom input must not snap")
        scene.call("_smooth_camera",1.0/60.0)
        check(cam.position.distance_to(cam.basis.z * 280.0)>1.0 and cam.position.distance_to(cam.basis.z * 140.0)>1.0,"Zoom eases")
        for i in range(120):
            scene.call("_smooth_camera",1.0/60.0)
        check(cam.position.distance_to(cam.basis.z * 140.0) < 0.02, "Zoom lost focus")
        check(absf(cam.fov - 50.0) < 0.01, "Zoom altered FOV")
        var before := cam.position
        scene.call("_move", Vector2(30, 0))
        scene.call("_smooth_camera",1.0/30.0)
        check((cam.position - before).dot(cam.basis.x) < 0.0, "Horizontal pan direction")
        check(absf(cam.position.y - before.y) < 0.01, "Pan changed elevation")
        var goal: Vector2 = scene.get("_focus")
        scene.call("_apply_camera")
        check(cam.position.distance_to(Vector3(goal.x,0,goal.y)+cam.basis.z*140.0)<.02,"Camera settles at target")
        scene.set("_focus",Vector2.ZERO)
        scene.call("_apply_camera")
        scene.set("_focus",Vector2(12,5))
        for i in range(30):
            scene.call("_smooth_camera",1.0/30.0)
        var slow := cam.position
        scene.set("_focus",Vector2.ZERO)
        scene.call("_apply_camera")
        scene.set("_focus",Vector2(12,5))
        for i in range(144):
            scene.call("_smooth_camera",1.0/144.0)
        check(cam.position.distance_to(slow)<.01,"Camera rate independence")
    var meshes := scene.get_node("MapGeometry").find_children("*", "MeshInstance3D", true, false)
    check(meshes.size() == 24, "Unexpected number of mainland mesh layers: "+str(meshes.size()))
    for id in ["granite","promenade"]:
        check(scene.get_node("MapGeometry").find_child(id,true,false)!=null,"Missing "+id)
    check(scene.find_children("*", "StaticBody3D", true, false).size() >= 7, "Missing terrain collision")
    for n in meshes:
        check((n as MeshInstance3D).mesh != null, "Empty mesh " + String(n.name))
    print("MAP_CHECK ", failures, " failures; ", meshes.size(), " mesh layers")
    quit(1 if failures else 0)
