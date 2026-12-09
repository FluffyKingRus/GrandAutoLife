extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    world.set_process(false)
    var camera := world.get_node("MapCamera") as Camera3D
    var focus: Vector2 = world.get("_focus")
    var distance: float = world.get("_distance")
    for i in range(0,24):
        world.set("_yaw",deg_to_rad(float(i)*15.0))
        world.call("_apply_camera")
        check(absf(camera.position.distance_to(Vector3(focus.x,0,focus.y))-distance)<.02,"Orbit radius")
        check(absf(camera.rotation.x+deg_to_rad(35))<.001,"Fixed pitch")
    world.call("_reset_yaw")
    world.call("_smooth_camera",1.0)
    check(absf(wrapf(camera.rotation.y-deg_to_rad(35),-PI,PI))<.001,"Compass reset")
    check(world.find_child("Compass",true,false)!=null,"Compass HUD")
    # Simulate pinch rotation from horizontal to vertical, same separation.
    var a := InputEventScreenTouch.new()
    a.index=0;a.pressed=true;a.position=Vector2(100,100)
    world.call("_unhandled_input",a)
    var b := InputEventScreenTouch.new()
    b.index=1;b.pressed=true;b.position=Vector2(200,100)
    world.call("_unhandled_input",b)
    var d := InputEventScreenDrag.new()
    d.index=1;d.position=Vector2(100,200)
    world.call("_unhandled_input",d)
    check(absf(wrapf(float(world.get("_yaw"))-deg_to_rad(35),-PI,PI))>1.4,"Two-finger rotation")
    check(absf(float(world.get("_distance"))-distance)<.001,"Rotation independent from zoom")
    print("CAMERA_CHECK ",failures," failures")
    quit(1 if failures else 0)
