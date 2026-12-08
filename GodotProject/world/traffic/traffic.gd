extends Node3D
## Background traffic: closed, disjoint lane routes; fixed inter-vehicle headway.
const Car = preload("res://world/traffic/traffic_car.gd")
const ROUTES_FILE := "res://world/traffic/routes.json"
const COLORS := ["#b84c42","#d8cdb5","#4f738f","#79956b","#d8ae51","#afb9bf"]
const LOCAL_CARS := ["Car_Mercedes.glb","Car_cadillac.glb","Car_electro_white.glb"]
var cars: Array[Node3D] = []
var routes: Array[Dictionary] = []
var states: Array[Dictionary] = []
var reference_count := 0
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
    var local_layer := get_node_or_null("../ReferenceLayer")
    var local := local_layer != null and bool(local_layer.get("enabled"))
    var ri := 0
    for route: Dictionary in data["routes"]:
        var path := Path3D.new()
        path.name = "Lane_"+str(route["name"])
        var curve := Curve3D.new()
        curve.bake_interval = .2
        for p: Array in route["points"]:
            curve.add_point(Vector3(float(p[0]),.071,float(p[1])))
        curve.add_point(curve.get_point_position(0))
        path.curve = curve
        add_child(path)
        var length := curve.get_baked_length()
        var amount := int(route["cars"])
        if length/amount < 10.0:
            push_error("Traffic headway too short")
            return
        routes.append({"curve":curve,"length":length,"speed":float(route["speed"]),"count":amount})
        for i in range(amount):
            var car := Car.new()
            car.name = "Car_%02d" % cars.size()
            var path_to_body := ""
            if local:
                path_to_body = "res://world/reference_local/Vehicles/"+LOCAL_CARS[cars.size()%LOCAL_CARS.size()]
            car.make(Color.html(COLORS[cars.size()%COLORS.size()]),path_to_body)
            if car.used_reference:
                reference_count += 1
            add_child(car)
            cars.append(car)
            states.append({"route":ri,"start":length*(float(i)+.33)/amount,"progress":0.0})
        ri += 1
    advance(0.0)
    print("TRAFFIC_READY cars=",cars.size()," routes=",routes.size()," local_bodies=",reference_count)
func _physics_process(delta: float) -> void:
    advance(delta)
func advance(delta: float) -> void:
    clock += maxf(delta,0.0)
    for i in range(cars.size()):
        var state: Dictionary = states[i]
        var route: Dictionary = routes[int(state["route"])]
        var curve: Curve3D = route["curve"]
        var length: float = route["length"]
        var speed: float = route["speed"]
        var s := fposmod(float(state["start"])+clock*speed,length)
        state["progress"] = s
        var p := curve.sample_baked(s)
        var tangent := curve.sample_baked(fposmod(s+.8,length))-curve.sample_baked(fposmod(s-.8,length))
        var car := cars[i]
        car.position = p
        car.rotation.y = atan2(-tangent.x,-tangent.z)
        car.call("roll",speed*maxf(delta,0.0))

func use_runtime_bodies(meshes: Dictionary) -> void:
    reference_count = 0
    for i in range(cars.size()):
        var old := cars[i]
        var mesh: Mesh = meshes.get("Vehicles/"+LOCAL_CARS[i%LOCAL_CARS.size()]) as Mesh
        if mesh == null:
            continue
        var replacement := Car.new()
        replacement.make(Color.html(COLORS[i%COLORS.size()]),"",mesh)
        replacement.transform = old.transform
        old.queue_free()
        add_child(replacement)
        cars[i] = replacement
        if replacement.used_reference:
            reference_count += 1
    advance(0.0)
