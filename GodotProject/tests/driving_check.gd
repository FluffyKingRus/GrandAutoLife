extends SceneTree
var failures:=0
func check(ok: bool,label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world: Node3D=(load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    var story:=world.get_node("Story")
    var hero:=world.get_node("Player") as CharacterBody3D
    var car:=story.get("chassis") as CharacterBody3D
    story.set("stage",1)
    hero.global_position=story.call("target_position","BareChassis")
    check(bool(story.call("enter_car")),"Board an unfinished owned car")
    check("колёса (0/4)" in car.status_text,"HUD identifies missing parts")
    var start := car.global_position
    car.set_hold("car_gas",true)
    for tick in 8:await physics_frame
    car.set_hold("car_gas",false)
    car.set_hold("car_brake",true)
    for tick in 8:await physics_frame
    check(car.global_position.is_equal_approx(start) and is_zero_approx(car.speed),"Unfinished car stays parked in either gear")
    car.request_exit()
    await physics_frame
    await physics_frame
    hero.global_position=story.call("target_position","BareChassis")
    for id in ["engine","suspension","seat","wheel","wheel","wheel","wheel"]:
        var items: Array=story.get("items")
        items.append({"id":id,"uid":"test"+str(items.size())+"_"+str(story.call("installed_total")),"name":id,"condition":80})
        check(bool(story.call("fit_from_inventory",id,int(story.call("count_installed",id)))),"Fit "+id)
    check(bool(story.call("enter_car")),"Enter assembled car")
    check(bool(hero.get("in_car")) and not hero.visible,"Driver hidden")
    var hud:=world.get_node("GameUI/HUD")
    check(hud.find_child("DrivingHUD",true,false).visible,"Drive controls visible")
    # Open part of the yard: position away from the chassis and obstacle props.
    var yard:=world.get_node("GarageBlockout") as Node3D
    car.global_position=yard.to_global(Vector3(-5,.08,-6))
    car.global_rotation.y=yard.global_rotation.y
    var parked := car.global_position
    car.set_hold("car_brake",true)
    for tick in 25:await physics_frame
    check(car.speed<-.6 and (car.global_position-parked).dot(car.global_basis.z)>.1,"Held brake reverses from rest")
    car.set_hold("car_brake",false)
    car.speed = 2.0
    car.set_hold("car_brake",true)
    var stopped := false
    for tick in 40:
        await physics_frame
        if is_zero_approx(car.speed):stopped = true
    check(stopped and car.speed<-.6,"One held pedal brakes to zero, then reverses")
    car.set_hold("car_brake",false)
    car.speed = 0.0
    car.global_position=yard.to_global(Vector3(-5,.08,-3))
    car.global_rotation.y=yard.global_rotation.y
    car.call("set_hold","car_gas",true)
    for i in range(25):await physics_frame
    check(float(car.get("temperature"))>25.0,"Motor heats under gas")
    # Put a city vehicle across the driver's path, using its shipped collision shape.
    var traffic = world.get_node("Traffic")
    traffic.set_physics_process(false)
    var other = traffic.cars[0]
    other.global_transform = car.global_transform
    other.global_position -= car.global_basis.z * 5.0
    other.constant_linear_velocity = Vector3.ZERO
    var before: int = story.car_condition()
    car.speed = 7.0
    for tick in 35:await physics_frame
    check(story.car_condition()<before,"Impact damages fitted parts")
    check(car.global_position.distance_to(other.global_position)>3.6,"Traffic body stops the sedan")
    var damaged: int = story.car_condition()
    for tick in 20:await physics_frame
    check(story.car_condition()==damaged,"Resting contact does not repeatedly damage the sedan")

    var wash = world.get_node("Districts/car_wash_lv5")
    var middle: Vector3 = wash.find_child("WashBay2",true,false).global_position
    var across: Vector3 = (wash.find_child("WashBay3",true,false).global_position-middle).normalized()
    var along := across.cross(Vector3.UP)
    car.global_basis = Basis.looking_at(along)
    car.global_position = middle-along*6.5+Vector3.UP*.08
    car.speed = 7.0
    for tick in 130:await physics_frame
    check((car.global_position-middle).dot(along)>5.5,"Drive completely through an open wash bay")
    check(story.car_condition()==damaged,"Clear wash lane has no invisible obstacle")
    var snapshot: Dictionary=story.call("capture")
    check(snapshot.has("car") and snapshot["car"]["was_driving"],"Vehicle saved")
    car.call("set_hold","car_gas",false)
    car.call("request_exit")
    for i in range(150):
        await physics_frame
        if not bool(car.get("driving")):break
    check(not bool(hero.get("in_car")) and hero.visible,"Safe exit restores hero")
    check(not hud.find_child("DrivingHUD",true,false).visible,"Drive controls hidden")
    print("DRIVING_CHECK ",failures," failures")
    quit(1 if failures else 0)
