extends Node3D
## Background traffic: closed, disjoint lane routes; fixed inter-vehicle headway.
const Visits = preload("res://world/traffic/business_visits.gd")
const Car = preload("res://world/traffic/traffic_car.gd")
const ROUTES_FILE := "res://world/traffic/routes.json"
# Eastbound and returning lanes cross in a tight turn at the east_right junction.
const EAST_CROSSING := Vector3(87,.071,-6)
const CROSSING_RADIUS_SQ := 56.25
const MODELS := ["sedan","hatchback","convertible","crossover","offroad","sportcoupe"]
var cars: Array[Node3D] = []
var routes: Array[Dictionary] = []
var states: Array[Dictionary] = []
var reference_count := 0
var original_count := 0
var clock := 0.0
func _ready() -> void:
    var file := FileAccess.open(ROUTES_FILE,FileAccess.READ)
    if file == null:
        push_error("Traffic routes missing")
        return
    var data: Variant = JSON.parse_string(file.get_as_text())
    if not data is Dictionary:
        push_error("Traffic routes invalid")
        return
    var ri := 0
    for route: Dictionary in data["routes"]:
        var path := Path3D.new()
        path.name = "Lane_"+str(route["name"])
        var curve := Curve3D.new()
        curve.bake_interval = .2
        for p: Array in route["points"]:
            curve.add_point(Vector3(float(p[0]),.071,float(p[1])))
        var open_route:=bool(route.get("open",false))
        if not open_route:curve.add_point(curve.get_point_position(0))
        path.curve = curve
        add_child(path)
        var length := curve.get_baked_length()
        var amount := int(route["cars"])
        if length/amount < 10.0:
            push_error("Traffic headway too short")
            return
        routes.append({"curve":curve,"length":length,"speed":float(route["speed"]),"count":amount,"open":open_route})
        for i in range(amount):
            var car := Car.new()
            car.name = "Car_%02d" % cars.size()
            var id: String = MODELS[cars.size()%MODELS.size()]
            if car.make(id):
                original_count += 1
            else:
                push_error("Original vehicle missing: "+id)
                car.free()
                return
            add_child(car)
            cars.append(car)
            var journey := Visits.build(get_parent(),cars.size()-1,routes[ri])
            var start := float(journey.length)*(float(i)+.33)/amount
            states.append({"route":ri,"journey":journey,"start":start,"progress":start,"wait":0.0})
        ri += 1
    advance(0.0)
    print("TRAFFIC_READY cars=",cars.size()," routes=",routes.size()," local_bodies=",reference_count)
    print("ORIGINAL_TRAFFIC_READY cars=",original_count," types=",MODELS.size())
func _physics_process(delta: float) -> void:
    advance(delta)
func _pose(route: Dictionary,s: float) -> Dictionary:
    var curve: Curve3D=route["curve"]
    var length: float=route["length"]
    var open_route:=bool(route["open"])
    var before:=maxf(0,s-.8) if open_route else fposmod(s-.8,length)
    var after:=minf(length,s+.8) if open_route else fposmod(s+.8,length)
    var reverse := false
    if route.has("stops"):
        for stop: float in route.stops:
            if s <= stop:after = minf(after,stop)
            else:before = maxf(before,stop)
        if route.stops.size() == 2:
            reverse = s > route.stops[0] and s <= route.stops[1]
    var p:=curve.sample_baked(s)
    var forward:=(curve.sample_baked(after)-curve.sample_baked(before)).normalized()
    if reverse:forward = -forward
    return {"p":p,"forward":forward,"visible":not open_route or (s>=8.0 and s<=length-8.0)}
func _overlaps(a: Dictionary,b: Dictionary) -> bool:
    if not a["visible"] or not b["visible"]:return false
    var ap: Vector3=a["p"]
    var bp: Vector3=b["p"]
    var delta:=bp-ap
    if delta.length_squared()>27.0:return false
    var af: Vector3=a["forward"]
    var bf: Vector3=b["forward"]
    var ar:=Vector3(-af.z,0,af.x)
    var br:=Vector3(-bf.z,0,bf.x)
    for axis: Vector3 in [af,ar,bf,br]:
        var ra:=2.22*absf(axis.dot(af))+1.01*absf(axis.dot(ar))
        var rb:=2.22*absf(axis.dot(bf))+1.01*absf(axis.dot(br))
        if absf(delta.dot(axis))>=ra+rb:return false
    return true
func advance(delta: float) -> void:
    clock+=maxf(delta,0.0)
    var poses: Array[Dictionary]=[]
    for i in cars.size():
        var state := states[i]
        var pose := _pose(state.journey,float(state.progress))
        if cars[i].water.active:
            pose.visible = false
        elif cars[i].recovering:
            pose.p = cars[i].position
            pose.forward = -cars[i].basis.z
        poses.append(pose)
    var player_car := get_node_or_null("../Story/BareChassis") as Node3D
    var player_pose := {"visible":is_instance_valid(player_car) and player_car.visible and not player_car.water.active}
    if player_pose.visible:
        player_pose.p = player_car.global_position
        player_pose.forward = -player_car.global_basis.z
    for i in range(cars.size()):
        var car := cars[i] as Car
        if car.water.active:continue
        var state: Dictionary=states[i]
        var route: Dictionary=state.journey
        var length: float=route["length"]
        var speed: float=route["speed"]
        var old:=float(state["progress"])
        var pause := 0.0
        var next := old
        if car.coast_left > 0.0:
            # Follow the forward component of the displacement along this leg, including stops.
            var lane := _pose(route,old)
            var step: float = car.velocity.dot(lane.forward)*delta
            if route.get("stops",[]).size()==2 and old > route.stops[0] and old <= route.stops[1]:step = -step
            if state.wait <= 0.0 and step > 0.0:
                var coasting_progress := fposmod(old+step,length)
                for stop: float in route.get("stops",[]):
                    if old < stop and coasting_progress >= stop:
                        coasting_progress = stop
                        state.wait = 7.0 if stop == route.stops[0] else .6
                        break
                state.progress = coasting_progress
            continue
        if state.wait > 0.0:
            state.wait = maxf(0.0,state.wait-delta)
        else:
            if route.has("stops") and old >= route.visit_start and old <= route.visit_end:
                speed = 3.0
                if route.stops.size() == 2 and old >= route.stops[0] and old < route.stops[1]:
                    speed = 1.8
            # Slow before a car already in our lane. A sudden cut-in can still cause contact.
            if player_pose.visible and delta > 0 and car.position.distance_squared_to(player_pose.p) < 225:
                speed = minf(speed,car.velocity.length()+3.0*delta)
                var stopping_distance := car.velocity.length_squared()/12.0
                var ahead := _pose(route,fposmod(old+stopping_distance,length))
                if _overlaps(ahead,player_pose):
                    speed = minf(speed,maxf(0.0,car.velocity.length()-6.0*delta))
            var civic=get_parent().get_node_or_null("Civic")
            if civic and civic.stop_for(car):speed=0.
            next = fposmod(old+speed*maxf(delta,0.0),length)
            for stop: float in route.get("stops",[]):
                if old < stop and next >= stop:
                    next = stop
                    pause = 7.0 if stop == route.stops[0] else .6
                    break
        var candidate:=_pose(route,next)
        var target_position: Vector3 = candidate.p
        if car.recovering:
            candidate.p = car.position.move_toward(target_position,(speed+2.5)*delta)
        var blocked := _overlaps(candidate,player_pose)
        if blocked and _overlaps(poses[i],player_pose):
            blocked = candidate.p.distance_squared_to(player_pose.p) <= poses[i].p.distance_squared_to(player_pose.p)
        if blocked and player_car.driving and not car.recovering:
            car.emergency_brake()
            if car.coast_left > 0.0:continue
        var entering_crossing: bool = candidate.visible and candidate.p.distance_squared_to(EAST_CROSSING)<CROSSING_RADIUS_SQ and poses[i].p.distance_squared_to(EAST_CROSSING)>=CROSSING_RADIUS_SQ
        for j in range(poses.size()):
            if i!=j and entering_crossing and poses[j].visible and poses[j].p.distance_squared_to(EAST_CROSSING)<CROSSING_RADIUS_SQ:
                blocked=true
                break
            if i!=j and _overlaps(candidate,poses[j]):
                # Allow an initially overlapping pair to separate, never to move closer.
                if _overlaps(poses[i],poses[j]):
                    var prior: Vector3=poses[i]["p"]
                    var proposed: Vector3=candidate["p"]
                    var other: Vector3=poses[j]["p"]
                    if proposed.distance_squared_to(other)>prior.distance_squared_to(other)+.0001:continue
                blocked=true
                break
        if car.recovering and not blocked:
            var correction: Vector3 = candidate.p-car.position
            blocked = not correction.is_zero_approx() and car.test_move(car.global_transform,correction)
        if not blocked:
            if pause > 0.0:
                state.wait = pause
                if pause>1.0 and i<4:
                    var story = get_parent().get_node("Story")
                    story.firms.arrive(story,["Автомойка","Гаражи","Рынок","Автосервис"][i])
            if not car.recovering or candidate.p.distance_to(target_position)<1.0:
                state["progress"]=next
            if car.recovering and candidate.p.is_equal_approx(target_position):car.recovering = false
            poses[i]=candidate
        var was_visible := car.visible
        car.visible=bool(poses[i]["visible"])
        car.set_collision_layer_value(5,car.visible)
        var displacement: Vector3 = poses[i].p-car.position
        car.velocity = displacement/delta if delta > 0 and was_visible and car.visible and displacement.length_squared()<1 else Vector3.ZERO
        car.position=poses[i]["p"]
        var tangent: Vector3=poses[i]["forward"]
        car.rotation.y=atan2(-tangent.x,-tangent.z)
        car.call("roll",displacement.dot(tangent) if displacement.length_squared()<1.0 else 0.0)

# Find a clear stretch of road. Visitors restart on their own lane, outside a business.
func return_to_road(body: CharacterBody3D) -> bool:
    var index := cars.find(body)
    var route: Dictionary = states[index].journey if index>=0 else routes[0]
    var box := BoxShape3D.new()
    box.size = Vector3(2.2,1.3,6.0)
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = box
    query.collision_mask = 17
    var space := get_world_3d().direct_space_state
    var start := float(states[index].progress) if index>=0 else 0.0
    for step in ceili(route.length/4.0):
        var offset := fposmod(start+step*4.0,route.length)
        if route.has("visit_start") and offset>=route.visit_start and offset<=route.visit_end:continue
        var pose := _pose(route,offset)
        if not pose.visible or absf(pose.p.x)>105 or absf(pose.p.z)>80:continue
        var transform_on_road := Transform3D(Basis.looking_at(pose.forward),pose.p)
        query.transform = transform_on_road.translated(Vector3.UP*.84)
        if not space.intersect_shape(query,1).is_empty():continue
        if index>=0:
            states[index].progress = offset
            states[index].wait = 0.0
        body.global_transform = transform_on_road
        body.reset_physics_interpolation()
        body.velocity = Vector3.ZERO
        body.collision_layer = 16 if index>=0 else 1
        body.show()
        return true
    return false
