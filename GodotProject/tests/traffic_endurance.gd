extends SceneTree
## Exercise moving pedestrians together with the business visitors and through traffic.
## Run separately from the short traffic check. Pass a random seed after -- if desired.
func _initialize() -> void:
    await process_frame
    var town = load("res://town.tscn").instantiate()
    root.add_child(town)
    await physics_frame
    await process_frame
    var args := OS.get_cmdline_user_args()
    var scenario := 41 if args.is_empty() else int(args[0])
    seed(scenario)
    var civic = town.get_node("Civic")
    var traffic = town.get_node("Traffic")
    traffic.set_physics_process(false)
    var delays := PackedFloat64Array()
    delays.resize(traffic.cars.size())
    var worst := 0.
    for tick in 24000:
        civic._physics_process(.05)
        traffic.advance(.05)
        for i in traffic.cars.size():
            var car = traffic.cars[i]
            delays[i]=delays[i]+.05 if car.visible and car.velocity.length()<.05 else 0.
            worst=maxf(worst,delays[i])
            if delays[i]>45.:
                push_error("Queue stalled at %s, car %d, seed %d, time %.1f" % [car.position,i,scenario,tick*.05])
                quit(1)
                return
    print("TRAFFIC_ENDURANCE seed=%d duration=1200 longest_stop=%.2f" % [scenario,worst])
    quit()
