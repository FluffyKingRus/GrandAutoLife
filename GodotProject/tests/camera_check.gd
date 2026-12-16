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
    # The map camera is tested here; the actual compass button is tested in the town scene.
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
    check(wrapf(float(world.get("_yaw"))-deg_to_rad(35),-PI,PI)>1.4,"Two-finger rotation")
    check(absf(float(world.get("_distance"))-distance)<.001,"Rotation independent from zoom")
    a.pressed=false
    b.pressed=false
    world._input(a)
    world._input(b)
    var car = world.get_node("Story").chassis
    world.get_node("Player").in_car = true
    car.global_rotation.y = -PI+.1
    car.speed = 6.0
    world._yaw = PI-.1
    world._process(.05)
    check(absf(angle_difference(world._yaw,car.global_rotation.y))<.2,"Follow takes short arc across north")
    for tick in 60:world._process(1.0/60)
    check(absf(angle_difference(camera.rotation.y,car.global_rotation.y))<.02,"Camera faces the road ahead")
    var lead: Vector2 = world._focus-Vector2(car.global_position.x,car.global_position.z)
    check(lead.dot(Vector2(-car.global_basis.z.x,-car.global_basis.z.z))>2.0,"Frame ahead of moving car")

    a.pressed=true
    world._unhandled_input(a)
    d.index=a.index
    d.position=a.position+Vector2(120,0)
    world._unhandled_input(d)
    var manual: float = world._yaw
    car.global_rotation.y += .8
    for tick in 90:world._process(1.0/30)
    check(is_equal_approx(manual,world._yaw),"Hold view while finger rests on screen")
    a.pressed=false
    world._input(a)
    for tick in 57:world._process(1.0/30)
    check(is_equal_approx(manual,world._yaw),"Hold manual angle for two seconds after release")
    for tick in 8:world._process(1.0/30)
    var remaining := absf(angle_difference(world._yaw,car.global_rotation.y))
    check(remaining>.05 and remaining<absf(angle_difference(manual,car.global_rotation.y)),"Blend back without snapping")
    for tick in 120:world._process(1.0/120)
    check(absf(angle_difference(camera.rotation.y,car.global_rotation.y))<.03,"Resume tracking the current heading")
    car.speed = -3.0
    var initial_yaw: float = world._yaw
    car.global_rotation.y += .3
    for tick in 230:world._process(1.0/60)
    check(absf(angle_difference(world._yaw,initial_yaw))<.001,"A short reverse leaves the angle alone")
    car.speed = 2.0
    for tick in 60:world._process(1.0/60)
    check(absf(angle_difference(world._yaw,car.global_rotation.y))<.02,"Cancel delayed flip after parking")
    car.speed = -3.0
    for tick in 252:world._process(1.0/60)
    var reversal := absf(angle_difference(world._yaw,car.global_rotation.y))
    check(reversal>.05 and reversal<.4,"Begin a gradual reversal after four seconds")
    for tick in 180:world._process(1.0/60)
    check(absf(angle_difference(camera.rotation.y,car.global_rotation.y+PI))<.02,"Look down the reversing path")
    car.speed = 0.0
    world._process(1.0)
    check(absf(angle_difference(camera.rotation.y,car.global_rotation.y+PI))<.02,"Stopping does not flip the view")
    check(is_equal_approx(world._distance,distance),"Automatic follow preserves zoom")
    world._zoom(.01)
    check(world._distance==world.DRIVE_MIN_DISTANCE and world._distance<world.MIN_DISTANCE,"Closer driving zoom")
    world._process(.5)
    check(world._distance==world.drive_distance,"Vehicle follow preserves chosen distance")
    print("CAMERA_CHECK ",failures," failures")
    quit(1 if failures else 0)
