extends Node3D
## Background traffic: closed, disjoint lane routes; fixed inter-vehicle headway.
const Visits = preload("res://world/traffic/business_visits.gd")
const Car = preload("res://world/traffic/traffic_car.gd")
const ROUTES_FILE := "res://world/traffic/routes.json"
# Eastbound and returning lanes cross in a tight turn at the east_right junction.
const EAST_CROSSING := Vector3(94,.071,-6)
# Shared junctions and narrow customer entrances. Negative lane means every route.
const BOTTLENECKS := [
    [Vector3(-18.63,0,-13.3),110.25,-1],[EAST_CROSSING,110.25,-1],
    [Vector3(-49,0,-24),49.,-1],[Vector3(-27,0,15),110.25,0],[Vector3(-62,0,31),110.25,1]
]
const MODELS = preload("res://game/fleet.gd").IDS
var cars: Array[Node3D] = []
var routes: Array[Dictionary] = []
var states: Array[Dictionary] = []
var reference_count := 0
var original_count := 0
var clock := 0.0
const JUNCTIONS := [Vector3(-38.25,0,13),Vector3(-18.63,0,-13.3),Vector3(44,0,-6.3),Vector3(71.13,0,-6),EAST_CROSSING]
var lights := []
var phases := []
var bypass_shape := BoxShape3D.new()

func _signals() -> void:
    bypass_shape.size = Vector3(1.82,1.3,4.0)
    var east = get_parent().get_node("East")
    # Points on the outer curb, sampled from the buffered asphalt outline.
    var curbs := [[-34.3,19.8,-30.6,9.9],[-14.1,-6.9,-17.5,-20.4],[49.,-1.7,50.2,-11.5],[75.9,-1.3,76.1,-11.],[98.5,-.8,97.7,-11.5]]
    for curb in curbs:
        var pair := []
        for axis in 2:
            var head := preload("res://world/road_prop.gd").new()
            add_child(head)
            head.build_existing(8,Vector3(curb[axis*2],0,curb[axis*2+1]),Vector3(.3,3.,.3),Vector3(0,1.5,0))
            get_parent().get_node("Story").calendar_changed.connect(head.reset_day)
            east._box(head,Vector3(0,1.5,0),Vector3(.13,3,.13),"#354352")
            east._box(head,Vector3(0,3.35,0),Vector3(.55,1.48,.55),"#17232f")
            var lamps := []
            for n in 3:
                var light = east._box(head,Vector3(0,3.82-.47*n,0),Vector3(.59,.32,.59),"#243440")
                light.material_override = light.material_override.duplicate()
                light.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
                lamps.append(light)
            pair.append(lamps)
        lights.append(pair)
        phases.append(-1)

func _update_signals() -> void:
    for k in lights.size():
        var time := fmod(clock+k*3.,18.)
        var phase := int(time/9.)*2 + int(fmod(time,9.)>=7.5)
        if phases[k]==phase:continue
        phases[k]=phase
        for axis in 2:
            var active := 0 if phase/2!=axis else (2 if phase%2==0 else 1)
            for n in 3:
                lights[k][axis][n].material_override.albedo_color = Color(["#ff3933","#ffbf24","#40fa85"][n] if active==n else "#25333b")

func _red(pos: Vector3, direction: Vector3) -> bool:
    for k in JUNCTIONS.size():
        var delta: Vector3 = JUNCTIONS[k]-pos
        var radius := 10.5 if k in [1,4] else 6.
        if delta.length()>radius and delta.length()<radius+1.6 and delta.dot(direction)>3.:
            return phases[k] != (0 if absf(direction.x)>absf(direction.z) else 2)
    return false

func _clear_shoulder(pose: Dictionary) -> bool:
    var space := get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(pose.p+Vector3.UP,pose.p-Vector3.UP,8)
    if space.intersect_ray(ray).is_empty():return false
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = bypass_shape
    query.collision_mask = 1|64|128
    query.transform = Transform3D(Basis.looking_at(pose.forward),pose.p+Vector3.UP*.85)
    if not space.intersect_shape(query,1).is_empty():return false
    var civic = get_parent().get_node_or_null("Civic")
    if civic:
        for walker in civic.walkers:
            if walker.node.position.distance_squared_to(pose.p)<6.25:return false
    return true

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
    _signals()
    for i in states.size():
        states[i].delay = 0.
        states[i].patience = 6.+(i*7)%15
        states[i].offset = 0.
        states[i].pass_left = 0.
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
    _update_signals()
    var poses: Array[Dictionary]=[]
    for i in cars.size():
        var state := states[i]
        var pose := _pose(state.journey,float(state.progress))
        if state.offset!=0.:pose.p=cars[i].position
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
        var civic=get_parent().get_node_or_null("Civic")
        var crossing: bool = civic!=null and civic.stop_for(car)
        var red := _red(poses[i].p,poses[i].forward)
        var waiting: bool = state.wait > 0.0
        var passing: bool = state.delay >= state.patience or state.pass_left>0.
        var old_offset: float = state.offset
        var offset := move_toward(old_offset,2.85 if passing else 0.,delta*1.65)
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
            if crossing:speed=0.
            if red:speed=0.
            if passing or old_offset!=0.:speed=minf(speed,3.)
            next = fposmod(old+speed*maxf(delta,0.0),length)
            for stop: float in route.get("stops",[]):
                if old < stop and next >= stop:
                    next = stop
                    pause = 7.0 if stop == route.stops[0] else .6
                    break
        var candidate:=_pose(route,next)
        if (offset!=0. or old_offset!=0.) and not car.recovering:
            candidate.p += candidate.forward.cross(Vector3.UP)*offset
            candidate.p = car.position.move_toward(candidate.p,delta*4.5)
        var target_position: Vector3 = candidate.p
        if car.recovering:
            candidate.p = car.position.move_toward(target_position,(speed+2.5)*delta)
        var blocked := _overlaps(candidate,player_pose)
        if blocked and _overlaps(poses[i],player_pose):
            blocked = candidate.p.distance_squared_to(player_pose.p) <= poses[i].p.distance_squared_to(player_pose.p)
        if blocked and player_car.driving and not car.recovering:
            car.emergency_brake()
            if car.coast_left > 0.0:continue
        # Yield before the bend, leaving enough space for the lead car to turn.
        var yielding := false
        for zone in BOTTLENECKS:
            var center: Vector3=zone[0]
            var radius_sq: float=zone[1]
            var lane: int=zone[2]
            if lane>=0 and state.route!=lane:continue
            if candidate.p.distance_squared_to(center)>=radius_sq or poses[i].p.distance_squared_to(center)<radius_sq:continue
            for j in poses.size():
                if lane>=0 and states[j].route!=lane:continue
                if i!=j and poses[j].visible and poses[j].p.distance_squared_to(center)<radius_sq:
                    yielding=true
                    blocked=true
                    break
        for j in range(poses.size()):
            if i==j:continue
            if candidate.visible and poses[j].visible and candidate.p.distance_squared_to(poses[j].p)<26.:
                var gap: Vector3 = poses[j].p-candidate.p
                if gap.dot(candidate.forward)>3. and absf(gap.dot(candidate.forward.cross(Vector3.UP)))<1.6 and candidate.forward.dot(poses[j].forward)>.8 and not passing:
                    yielding=true
                    blocked=true
                    break
            if _overlaps(candidate,poses[j]):
                # Allow an initially overlapping pair to separate, never to move closer.
                if _overlaps(poses[i],poses[j]):
                    var prior: Vector3=poses[i]["p"]
                    var proposed: Vector3=candidate["p"]
                    var other: Vector3=poses[j]["p"]
                    if proposed.distance_squared_to(other)>prior.distance_squared_to(other)+.0001:continue
                blocked=true
                break
        if (offset!=0. or old_offset!=0.) and not blocked:
            blocked = not _clear_shoulder(candidate)
        if not waiting and not yielding and not crossing and not red and not car.recovering and (blocked or next==old):
            var previous: float = state.delay
            state.delay += delta
            if previous<5. and state.delay>=5. and state.patience<14.:
                if Vector2(car.position.x,car.position.z).distance_to(get_parent()._display_focus)<26.:
                    get_parent().get_node("Story").sound_requested.emit("horn")
            if blocked and passing and offset>old_offset:
                # Move sideways first when there is no forward gap.
                var side := poses[i].duplicate()
                side.p += side.forward.cross(Vector3.UP)*(offset-old_offset)
                if _clear_shoulder(side) and not _overlaps(side,player_pose):
                    var free := true
                    for j in poses.size():
                        if i!=j and _overlaps(side,poses[j]):free=false
                    if free:
                        poses[i]=side
                        state.offset=offset
                        state.pass_left=4.
        elif not blocked and next!=old:
            if state.delay>=state.patience:state.pass_left=4.
            state.delay=0.
            state.pass_left=maxf(0.,state.pass_left-delta)
        if car.recovering and not blocked:
            var correction: Vector3 = candidate.p-car.position
            blocked = not correction.is_zero_approx() and car.test_move(car.global_transform,correction)
        if not blocked:
            state.offset=offset if not car.recovering else 0.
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
