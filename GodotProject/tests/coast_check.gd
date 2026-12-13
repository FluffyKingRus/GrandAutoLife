extends SceneTree
const Water = preload("res://world/water_recovery.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        push_error(label)
        failures += 1

func _initialize() -> void:
    var world = load("res://town.tscn").instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    await physics_frame
    var ui = world.get_node("GameUI/Locations")
    var story = world.get_node("Story")
    var traffic = world.get_node("Traffic")
    var car = story.chassis
    story.stage = 1
    ui.go("town")
    ui._drive()
    var npc = traffic.cars[0]
    var drops := [car,npc]
    var x := 0.0
    for vehicle in drops:
        var shore := Vector3(x,.08,-40)
        while shore.z<130 and not Water.over_sea(vehicle,shore):
            shore.z += .2
        check(shore.z<130 and car._ground_ok(shore-Vector3.BACK),"Find coast")
        vehicle.global_position = shore-Vector3.BACK*.5
        vehicle.rotation.y = PI
        x += 12.0
    car.speed = 8.0
    car.assembly_ready = true
    npc.velocity = Vector3.ZERO
    npc.receive_impulse(Vector3.BACK*npc.mass_kg*8)
    for i in 12:await physics_frame
    for vehicle in drops:
        check(vehicle.water.active and vehicle.collision_layer==0,"Fall after crossing shoreline")
    check(absf(car.snapshot().position[1])<.8,"Save on land while falling")
    for i in 72:await physics_frame
    for vehicle in drops:
        check(not vehicle.visible and vehicle.global_position.y< -7,"Splash and hide")
    for i in 270:await physics_frame
    for vehicle in drops:
        check(vehicle.water.active and not vehicle.visible,"Still underwater before five seconds")
    for i in 26:await physics_frame
    for vehicle in drops:
        check(not vehicle.water.active and vehicle.visible and vehicle.collision_layer!=0,"Back in traffic after five seconds")
        check(car._ground_ok(vehicle.global_position),"Respawn on dry ground")
    check(car.driving and not npc.recovering,"Player keeps driving and traffic resumes route")
    # Also exercise a simultaneous rescue on every route, including shop visits.
    for vehicle in traffic.cars:
        vehicle.global_position = Vector3(0,.08,110)
        vehicle.water.begin(vehicle,Vector3.BACK*6)
    for i in 375:await physics_frame
    for vehicle in traffic.cars:
        check(vehicle.visible and not vehicle.water.active and vehicle.collision_layer==16,"Restore traffic layer on each route")
        check(car._ground_ok(vehicle.global_position),"Every lane returns to land")
        for other in traffic.cars:
            if other!=vehicle:check(other.global_position.distance_to(vehicle.global_position)>2.0,"Separate respawn points")
    print("COAST_CHECK ",failures," failures")
    quit(1 if failures else 0)
