extends Node3D
## Background traffic: closed, disjoint lane routes; fixed inter-vehicle headway.
const Car = preload("res://world/traffic/traffic_car.gd")
const ROUTES_FILE := "res://world/traffic/routes.json"
const COLORS := ["#b84c42","#d8cdb5","#4f738f","#79956b","#d8ae51","#afb9bf"]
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
            states.append({"route":ri,"start":length*(float(i)+.33)/amount,"progress":length*(float(i)+.33)/amount})
        ri += 1
    advance(0.0)
    print("TRAFFIC_READY cars=",cars.size()," routes=",routes.size()," local_bodies=",reference_count)
    print("ORIGINAL_TRAFFIC_READY cars=",original_count," types=",MODELS.size())
func _process(delta: float) -> void:
    advance(delta)
func _pose(route: Dictionary,s: float) -> Dictionary:
    var curve: Curve3D=route["curve"]
    var length: float=route["length"]
    var open_route:=bool(route["open"])
    var before:=maxf(0,s-.8) if open_route else fposmod(s-.8,length)
    var after:=minf(length,s+.8) if open_route else fposmod(s+.8,length)
    var p:=curve.sample_baked(s)
    var forward:=(curve.sample_baked(after)-curve.sample_baked(before)).normalized()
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
    for state in states:
        poses.append(_pose(routes[int(state["route"])],float(state["progress"])))
    for i in range(cars.size()):
        var state: Dictionary=states[i]
        var route: Dictionary=routes[int(state["route"])]
        var length: float=route["length"]
        var speed: float=route["speed"]
        var old:=float(state["progress"])
        var next:=fposmod(old+speed*maxf(delta,0.0),length)
        var candidate:=_pose(route,next)
        var blocked:=false
        for j in range(poses.size()):
            if i!=j and _overlaps(candidate,poses[j]):
                # Allow an initially overlapping pair to separate, never to move closer.
                if _overlaps(poses[i],poses[j]):
                    var prior: Vector3=poses[i]["p"]
                    var proposed: Vector3=candidate["p"]
                    var other: Vector3=poses[j]["p"]
                    if proposed.distance_squared_to(other)>prior.distance_squared_to(other)+.0001:continue
                blocked=true
                break
        if not blocked:
            state["progress"]=next
            poses[i]=candidate
        var car:=cars[i]
        car.visible=bool(poses[i]["visible"])
        car.position=poses[i]["p"]
        var tangent: Vector3=poses[i]["forward"]
        car.rotation.y=atan2(-tangent.x,-tangent.z)
        car.call("roll",0.0 if blocked else speed*maxf(delta,0.0))
