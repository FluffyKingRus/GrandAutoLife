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
    await process_frame
    var pedals: Dictionary = hud.drive_buttons
    var audio = world.get_node("GameAudio")
    audio.set_process(true)
    for cue in audio.voices:
        check(audio.voices[cue].stream.loop==(cue in ["city","engine","traffic","horn","yard","market","drift","brake"]),"Loop mode for "+cue)
    var cues: Array[String] = []
    story.sound_requested.connect(func(cue):cues.append(cue))
    var panel=hud.cockpit
    check(panel.wheel_mode,"Start with steering wheel")
    check(pedals.car_horn.tooltip_text.is_empty(),"No keyboard tooltip")
    check(pedals.car_horn.get_global_rect().get_center().distance_to(panel.position+panel.wheel_center*panel.scale)<2,"Horn on hub")
    check(panel.strip.end.y==panel.size.y and absf(panel.strip.size.x*panel.scale.x-hud.size.x)<1.,"Flush full-width status")
    panel.action("Фары")
    check(panel.beams.size()==2 and panel.lenses.size()==1 and absf(panel.beam.position.x)>.5,"Classic headlights")
    panel.action("Фары")
    check(not panel.active and panel.beams.is_empty(),"Lights switch off")
    var press := InputEventScreenTouch.new()
    press.pressed=true
    press.position=pedals.car_horn.get_global_rect().get_center()
    root.push_input(press,true)
    await process_frame
    check(audio.voices.horn.playing and not car._held("car_gas"),"Touch horn independently from gas")
    press.pressed=false
    root.push_input(press,true)
    await create_timer(.3).timeout
    check(not audio.voices.horn.playing,"Horn releases")
    press.pressed=true
    press.position=pedals.car_gas.get_global_rect().get_center()
    root.push_input(press,true)
    var swipe:=InputEventScreenDrag.new()
    swipe.position=pedals.car_handbrake.get_global_rect().get_center()
    root.push_input(swipe,true)
    check(car._held("car_handbrake") and not car._held("car_gas"),"Swipe from gas to handbrake")
    swipe.position=press.position
    root.push_input(swipe,true)
    check(car._held("car_gas") and not car._held("car_handbrake"),"Return finger to gas")
    press.pressed=false
    root.push_input(press,true)
    panel.track_damage(0,100)
    check(panel.damage_until==0,"No initial damage notification")
    panel.track_damage(150,200)
    panel.track_damage(150,5200)
    check(panel.damage_until==10200,"Damage lasts ten seconds without renewal")
    panel.track_damage(250,6200)
    check(panel.damage_until==16200,"Next damage resets the timer")
    panel.last_fine=0
    panel.damage_until=0
    panel.wheel_mode=true
    var center:Vector2=panel.position+panel.wheel_center*panel.scale
    press.pressed=true
    press.position=center+Vector2.UP*80*panel.scale
    root.push_input(press,true)
    swipe.position=center+Vector2.RIGHT*80*panel.scale
    root.push_input(swipe,true)
    check(absf(car.wheel_input)>.5,"Wheel swipe steers")
    press.pressed=false
    root.push_input(press,true)
    check(car.wheel_input==0.,"Steering returns on release")
    panel.wheel_mode=false
    hud._layout()
    check(pedals.car_horn.get_global_rect().end.y<=pedals.car_left.get_global_rect().position.y,"Corner horn above left arrow")
    check(pedals.car_handbrake.get_global_rect().end.y<=pedals.car_brake.get_global_rect().position.y,"Handbrake above brake")
    press.position=pedals.car_horn.get_global_rect().get_center()
    press.pressed=true
    root.push_input(press,true)
    check(car._held("car_horn") and not car._held("car_left"),"Horn independent of arrows")
    press.pressed=false
    root.push_input(press,true)
    car.temperature=112.2
    for tick in 5:await physics_frame
    check(cues.count("steam")==1,"Steam plays once on overheating")
    car.temperature=25.0
    car.overheated=false
    check(pedals.car_brake.get_global_rect().end.x <= pedals.car_gas.get_global_rect().position.x and pedals.car_gas.size.y>pedals.car_brake.size.y,"Brake left of taller gas pedal")
    # Integrate one steering step on a clear patch. In a gripping turn the rear axle rolls along its tangent.
    var basis_before := car.global_basis
    car.steering = .8
    car.speed = 6.5
    var center_step: Vector3 = car._steering_motion(1.0/60,false,true)
    var rear_step := center_step + (car.global_basis.z-basis_before.z)*1.25
    check(absf(rear_step.dot((basis_before.x+car.global_basis.x).normalized()))<.0001,"Rear wheels track without lateral slip")
    check(is_zero_approx(car.lateral_speed),"Steady throttle keeps grip")
    car._steering_motion(1.0/60,true,false)
    for tick in 15:car._steering_motion(1.0/60,false,true)
    check(car.drift_left>0.0 and car.lateral_speed>1.0,"Brake then throttle in a turn releases rear grip")
    car.steering = 0.0
    for tick in 90:car._steering_motion(1.0/60,false,true)
    check(is_zero_approx(car.lateral_speed) and is_zero_approx(car.drift_left),"Grip returns after countersteering or straightening")
    car._steering_motion(1.0/60,true,false)
    car._steering_motion(1.0/60,false,true)
    check(is_zero_approx(car.drift_left),"Braking on a straight does not initiate drift")
    press.position = pedals.car_handbrake.get_global_rect().get_center()
    press.pressed = true
    root.push_input(press,true)
    car.steering = .9
    for tick in 12:car._steering_motion(1.0/60,false,false)
    audio._process(.02)
    check(car.drift_left>0 and car.lateral_speed>1.5 and audio.voices.drift.playing,"Handbrake starts slide with tyre squeal")
    press.pressed = false
    root.push_input(press,true)
    car.steering = 0
    for tick in 55:car._steering_motion(1.0/60,false,false)
    car.set_hold("car_brake",true)
    audio._process(.02)
    check(audio.voices.brake.playing and not audio.voices.drift.playing,"Brake sound replaces skid after release")
    car.set_hold("car_brake",false)
    car.global_basis=basis_before
    car.speed=0.0
    var parked := car.global_position
    car.set_hold("car_brake",true)
    for tick in 25:await physics_frame
    check(car.speed<-.6 and (car.global_position-parked).dot(car.global_basis.z)>.1,"Held brake reverses from rest")
    check(story.trial_meters>0.1 and story.trial_meters<1.0,"Quest counts actual travel, excluding teleports")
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
    other.velocity = Vector3.ZERO
    var traffic_start: Vector3 = other.global_position
    var before: int = story.car_condition()
    car.speed = 7.0
    for tick in 35:await physics_frame
    check(story.car_condition()<before,"Impact damages fitted parts")
    check(cues.count("impact")==1,"One sound for initial impact")
    check((other.global_position-traffic_start).dot(-car.global_basis.z)>.15,"Slower vehicle is pushed forward")
    check(car.global_position.distance_to(other.global_position)>3.6,"Cars separate after impact")
    var damaged: int = story.car_condition()
    for tick in 20:await physics_frame
    check(story.car_condition()==damaged,"Resting contact does not repeatedly damage the sedan")

    # Reverse the roles: a faster NPC coasts into the back of the stationary player.
    car.set_hold("car_gas",false)
    car.global_position=yard.to_global(Vector3(-5,.08,-6))
    car.global_rotation.y=yard.global_rotation.y
    car.speed=0.0
    car.lateral_speed=0.0
    other.global_transform=car.global_transform
    other.global_position+=car.global_basis.z*4.8
    other.velocity=-car.global_basis.z*7.0
    other.coast_left=.8
    var stopped_position := car.global_position
    for tick in 30:await physics_frame
    check((stopped_position-car.global_position).dot(car.global_basis.z)>.1,"A faster NPC pushes the slower player")
    damaged=story.car_condition()
    car.set_hold("car_gas",true)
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
    audio.set_process(false)
    audio.silence()
    await create_timer(.2).timeout
    print("DRIVING_CHECK ",failures," failures")
    quit(1 if failures else 0)
