extends Node3D
## Freight cycle connected to the processing plant.
var curve := Curve3D.new()
var consist: Array[Node3D] = []
var length := 0.0
var portal_distance := 0.0
var clock := 0.0
const SPEED := 4.4
const OFFSETS := [0.0,6.65,13.20]
const START := 17.0
const END_MARGIN := 4.0
const PAUSE := 3.0
func _ready() -> void:
    var track := load("res://world/assets/railway_010.glb") as PackedScene
    var train := load("res://world/assets/freight_train_010.glb") as PackedScene
    var file := FileAccess.open("res://world/railway_path.json",FileAccess.READ)
    if track==null or train==null or file==null:
        push_error("Missing railway assets")
        return
    var rail_mesh := track.instantiate() as Node3D
    add_child(rail_mesh)
    var hill := rail_mesh.find_child("RailTunnelHill",true,false) as MeshInstance3D
    hill.create_trimesh_collision()
    for body in hill.find_children("*","StaticBody3D",false,false):body.collision_layer = 8
    if rail_mesh.find_child("RailTunnelPortal",true,false)==null:
        push_error("Rail portal missing")
    var data: Variant = JSON.parse_string(file.get_as_text())
    if not data is Dictionary:
        push_error("Invalid railway path")
        return
    curve.bake_interval = .2
    for p: Array in data["points"]:
        curve.add_point(Vector3(float(p[0]),0.0,float(p[1])))
    length=curve.get_baked_length()
    portal_distance=float(data["portal_distance"])
    if length<80.0:
        push_error("Rail route too short")
        return
    for i in range(3):
        var source := train.instantiate() as Node3D
        var item := source.find_child("Locomotive" if i==0 else "Wagon",true,false) as Node3D
        if item==null:
            source.free()
            push_error("Rail vehicle mesh missing")
            return
        var car := item.duplicate() as Node3D
        source.free()
        car.name = "Locomotive" if i==0 else "Wagon"+str(i)
        add_child(car)
        consist.append(car)
    advance(0.0)
    if "--rail-tunnel-view" in OS.get_cmdline_user_args():
        _preview.call_deferred()
    print("RAILWAY_READY cars=3")
func _process(delta: float) -> void:
    advance(delta)
func advance(delta: float) -> void:
    if consist.size()!=3:
        return
    var previous := clock
    clock+=maxf(0.0,delta)
    var travel := (length-END_MARGIN-START)/SPEED
    var t := fposmod(clock,2.0*(travel+PAUSE))
    var cycle := 2.0*(travel+PAUSE)
    if floori((clock-PAUSE)/cycle)>floori((previous-PAUSE)/cycle):
        var story = get_parent().get_node_or_null("Story")
        if story:story.district.dispatch(story)
    var s := START
    if t<PAUSE:
        s=START
    elif t<PAUSE+travel:
        s=START+(t-PAUSE)*SPEED
    elif t<2.0*PAUSE+travel:
        s=length-END_MARGIN
    else:
        s=length-END_MARGIN-(t-2.0*PAUSE-travel)*SPEED
    for i in range(consist.size()):
        var d: float = s-float(OFFSETS[i])
        var pos := curve.sample_baked(d)
        var a := curve.sample_baked(maxf(0.0,d-.5))
        var b := curve.sample_baked(minf(length,d+.5))
        var tangent := b-a
        consist[i].position=pos
        consist[i].rotation.y=atan2(-tangent.z,tangent.x)
        consist[i].visible=d-3.8<portal_distance+5.0

func _preview() -> void:
    var world := get_parent()
    world.set("_focus",Vector2(95,-62))
    world.set("_distance",45.0)
    world.call("_apply_camera")
    clock=PAUSE+(portal_distance-START-3.0)/SPEED
    advance(0.0)
