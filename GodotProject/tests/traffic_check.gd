extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
func _initialize() -> void:
    var scene := (load("res://main.tscn") as PackedScene).instantiate() as Node3D
    root.add_child.call_deferred(scene)
    await process_frame
    await physics_frame
    await physics_frame
    var traffic := scene.get_node("Traffic")
    traffic.set_physics_process(false)
    var cars: Array = traffic.get("cars")
    var routes: Array = traffic.get("routes")
    check(cars.size()==12 and routes.size()==6,"Traffic count")
    if cars.size()!=12 or routes.size()!=6:
        quit(1)
        return
    var local := false
    check(int(traffic.get("original_count"))==12 and int(traffic.get("reference_count"))==0,"Original body selection")
    var types: Dictionary = {}
    for car: Node3D in cars:
        var id: String = car.get("asset_id")
        types[id] = int(types.get(id,0))+1
        var wheels: Array = car.get("wheels")
        check(wheels.size()==4,"Four independent wheel pivots: "+id)
        for wheel: Node3D in wheels:
            var old := wheel.rotation.x
            car.call("roll",0.0)
            check(absf(angle_difference(old,wheel.rotation.x))<.001,"Wheel stationary: "+id)
        if wheels.size()==4:
            var pivot: Node3D = wheels[0]
            var old_angle := pivot.rotation.x
            car.call("roll",.25)
            var step := angle_difference(old_angle,pivot.rotation.x)
            check(step<0.0 and step>-.63,"Forward wheel step without aliasing: "+id)
    var catalog=preload("res://game/fleet.gd").IDS
    check(types.size()==catalog.size(),"Collectible vehicle types")
    for id in catalog:
        check(types.get(id,0)==1,"Catalog vehicle in traffic: "+str(id))
    var space := scene.get_world_3d().direct_space_state
    var samples := 0
    var misses := 0
    for route: Dictionary in routes:
        var curve: Curve3D = route["curve"]
        var length: float = route["length"]
        for i in range(ceili(length/1.5)):
            var s := float(i)*length/ceili(length/1.5)
            if bool(route["open"]) and (s<9.0 or s>length-9.0):continue
            var p := curve.sample_baked(s)
            var f := (curve.sample_baked(fposmod(s+.8,length))-curve.sample_baked(fposmod(s-.8,length))).normalized()
            var right := Vector3(-f.z,0,f.x)
            for x in [-.9,.9]:
                for z in [-2.1,2.1]:
                    var corner: Vector3 = p+right*x+f*z
                    var ray := PhysicsRayQueryParameters3D.create(Vector3(corner.x,.22,corner.z),Vector3(corner.x,.04,corner.z))
                    var hit := space.intersect_ray(ray)
                    samples += 1
                    if hit.is_empty():
                        misses += 1
                    else:
                        var hit_pos: Vector3 = hit["position"]
                        if absf(hit_pos.y-.06)>.015:
                            misses += 1
    check(misses==0,"Road footprint misses: "+str(misses)+"/"+str(samples))
    var traffic_box := BoxShape3D.new()
    traffic_box.size = Vector3(1.76,1.23,3.85)
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = traffic_box
    query.collision_mask = 1
    var destinations := {}
    for state: Dictionary in traffic.states:
        var journey: Dictionary = state.journey
        if not journey.has("destination"):continue
        destinations[journey.destination] = false
        var distance: float = journey.visit_start
        while distance <= journey.visit_end:
            var pose: Dictionary = traffic._pose(journey,distance)
            query.transform = Transform3D(Basis.looking_at(pose.forward),pose.p+Vector3.UP*.82)
            check(space.intersect_shape(query,1).is_empty(),"Vehicle clearance at "+str(journey.destination))
            distance += .35
    check(destinations.size()==4,"Four business destinations connected to traffic lanes")
    var initial: Array[Vector3] = []
    for car: Node3D in cars:
        initial.append(car.position)
    var min_gap := INF
    var max_step := 0.0
    for tick in range(5400):
        var before: Array[Vector3] = []
        var was_visible: Array[bool]=[]
        for car: Node3D in cars:
            before.append(car.position)
            was_visible.append(car.visible)
        traffic.call("advance",1.0/30.0)
        for state: Dictionary in traffic.states:
            if state.wait > 6.0:
                destinations[state.journey.destination] = true
        for i in range(cars.size()):
            var a: Node3D = cars[i]
            if a.visible and was_visible[i]:max_step = maxf(max_step,a.position.distance_to(before[i]))
            for j in range(i+1,cars.size()):
                var b: Node3D = cars[j]
                if a.visible and b.visible:min_gap = minf(min_gap,a.position.distance_to(b.position))
    check(not destinations.values().has(false),"Traffic stops at every business")
    check(max_step>.1 and max_step<.4,"Movement/wrap jump "+str(max_step))
    check(min_gap>1.8,"Car spacing "+str(min_gap))
    check(routes.filter(func(r):return bool(r["open"])).size()==2,"Two tunnel directions")
    for i in range(cars.size()):
        var car: Node3D = cars[i]
        check(car.position.distance_to(initial[i])>1.0,"Car did not move")
    # Exercise free-lane recovery separately from the traffic queue at the western crossing.
    var free_lane := -1
    for i in cars.size():
        var vehicle = cars[i]
        if not vehicle.visible or vehicle.velocity.length()<4.0:continue
        var clear := true
        for neighbor in cars:
            if neighbor!=vehicle and neighbor.visible and neighbor.position.distance_to(vehicle.position)<16.0:clear=false
        if clear:
            free_lane=i
            break
    check(free_lane>=0,"Moving vehicle with room to rejoin")
    if free_lane<0:
        quit(1)
        return
    await physics_frame
    var struck = cars[free_lane]
    var initial_route_point: Vector3 = struck.position
    struck.receive_impulse(struck.global_basis.x*struck.mass_kg*3.0)
    var max_offset := 0.0
    var recovery_step := 0.0
    traffic.set_physics_process(true)
    for tick in 150:
        var last: Vector3 = struck.position
        await physics_frame
        var state: Dictionary = traffic.states[free_lane]
        var lane: Vector3 = state.journey.curve.sample_baked(state.progress)
        max_offset = maxf(max_offset,lane.distance_to(struck.position))
        recovery_step = maxf(recovery_step,last.distance_to(struck.position))
    check(not struck.recovering and struck.position.distance_to(initial_route_point)>2.0,"Struck car rejoins moving traffic")
    print("TRAFFIC_CHECK ",failures," failures; samples=",samples," misses=",misses," min_gap=",min_gap," max_step=",max_step," local=",local)
    quit(1 if failures else 0)
