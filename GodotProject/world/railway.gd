extends Node3D
## Freight cycle connected to the processing plant.
var curve := Curve3D.new()
var consist: Array[AnimatableBody3D] = []
var last_positions: Array[Vector3]=[]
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
        var mesh := item.duplicate() as Node3D
        source.free()
        var car:=AnimatableBody3D.new()
        car.name = "Locomotive" if i==0 else "Wagon"+str(i)
        car.collision_layer=16
        car.collision_mask=0
        car.sync_to_physics=false
        car.set_meta("train",true)
        car.set_meta("rail_velocity",Vector3.ZERO)
        add_child(car)
        car.add_child(mesh)
        var shape:=BoxShape3D.new()
        shape.size=Vector3(6.5 if i==0 else 6.1,2.5,2.25)
        var hit:=CollisionShape3D.new()
        hit.shape=shape
        hit.position=Vector3(0,1.35,0)
        car.add_child(hit)
        var area:=Area3D.new()
        area.collision_layer=0
        area.collision_mask=1
        car.add_child(area)
        var sensor:=CollisionShape3D.new()
        var envelope:=BoxShape3D.new()
        envelope.size=shape.size+Vector3(.14,.1,.14)
        sensor.shape=envelope
        sensor.position=hit.position
        area.add_child(sensor)
        area.body_entered.connect(_contact.bind(car))
        consist.append(car)
        last_positions.append(Vector3.ZERO)
    advance(0.0)
    if "--rail-tunnel-view" in OS.get_cmdline_user_args():
        _preview.call_deferred()
    print("RAILWAY_READY cars=3")
func _physics_process(delta: float) -> void:
    advance(delta)

func _contact(body:Node3D,train:AnimatableBody3D) -> void:
    var story=get_parent().get_node_or_null("Story")
    if not story or body!=story.chassis or story.business.needs_shell or not train.visible:return
    body.call_deferred("train_contact",train.get_meta("rail_velocity",Vector3.ZERO))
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
        var unit:=consist[i]
        unit.set_meta("rail_velocity",(pos-last_positions[i])/delta if delta>0. and delta<.25 else Vector3.ZERO)
        last_positions[i]=pos
        unit.position=pos
        unit.rotation.y=atan2(-tangent.z,tangent.x)
        unit.visible=d-3.8<portal_distance+5.0
        unit.collision_layer=16 if unit.visible else 0
        for area in unit.find_children("*","Area3D",false,false):area.monitoring=unit.visible

func _preview() -> void:
    var world := get_parent()
    world.set("_focus",Vector2(95,-62))
    world.set("_distance",45.0)
    world.call("_apply_camera")
    clock=PAUSE+(portal_distance-START-3.0)/SPEED
    advance(0.0)
