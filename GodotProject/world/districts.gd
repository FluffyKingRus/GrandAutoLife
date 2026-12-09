extends Node3D
## Three original district compounds; gameplay markers are data anchors only.
const SITES := [
    {"id":"car_wash_lv5","origin":Vector3(-34,0,29),"label":"АВТОМОЙКА","pixel":.013,"solids":["WashCanopy","WashEquipment"],"markers":["WashBay1","WashBay2","WashBay3","Vacuum","EquipmentRoom","VehicleAccess1","VehicleAccess2","DryingParking1","DryingParking2"]},
    {"id":"parts_market_lv5","origin":Vector3(-68,0,16),"label":"РЫНОК","pixel":.014,"solids":["MarketStalls","MarketTents"],"markers":["PartsCounter","GoodsCounter","TraderCounter"]},
    {"id":"recycling_plant_lv5","origin":Vector3(20,0,-31),"label":"ВТОРСЫРЬЁ","pixel":.018,"solids":["ProcessingHall","RecyclingEquipment","FactoryFence","LoadingCranes"],"markers":["Dropoff_glass","Dropoff_plastic","Dropoff_metal","Dropoff_paper","TruckUnload","FactoryGate","RailLoad1","RailLoad2"]},
    {"id":"garage_coop_lv5","origin":Vector3(-8,0,14),"label":"ГСК","pixel":.013,"solids":["GarageRows"],"markers":["RaceMeet","TuningBay","QuestMeet","StoryCourt"]}
]
var loaded_count := 0
func _ready() -> void:
    for spec: Dictionary in SITES:
        var id: String = spec["id"]
        var packed := load("res://world/assets/"+id+".glb") as PackedScene
        if packed == null:
            push_error("Missing district "+id)
            continue
        var item := packed.instantiate() as Node3D
        item.name = id
        add_child(item)
        item.position = spec["origin"]
        item.rotation_degrees.y = 0.0 if id=="recycling_plant_lv5" else 35.0
        # Mesh collision only for walls and industrial equipment in this blockout.
        # Site paving uses original terrain collider; open bays remain open.
        for key in spec["solids"]:
            var m := item.find_child(key,true,false) as MeshInstance3D
            if m:
                m.create_trimesh_collision()
            else:
                push_error("District solid missing "+str(key))
        var anchor := item.find_child("Sign",true,false) as Node3D
        if anchor:
            var label := Label3D.new()
            label.text = spec["label"]
            label.font_size = 48
            label.pixel_size = float(spec["pixel"])
            label.outline_size = 0
            label.modulate = Color("#fff4d8")
            anchor.add_child(label)
            label.position.z = .045
        else:
            push_error("District sign missing "+id)
        for key in spec["markers"]:
            if item.find_child(key,true,false)==null:
                push_error("District marker missing "+str(key))
        if id=="recycling_plant_lv5":
            _smoke(item,"Smoke1")
            _smoke(item,"Smoke2")
        loaded_count += 1
        if "--view-"+id in OS.get_cmdline_user_args():
            _preview.call_deferred(item.position)
    print("DISTRICTS_READY count=",loaded_count)
func _preview(pos: Vector3) -> void:
    var world := get_parent()
    world.set("_focus",Vector2(pos.x,pos.z))
    world.set("_distance",82.0 if pos.x>0 else 48.0)
    world.call("_apply_camera")

func _smoke(item: Node3D, key: String) -> void:
    var anchor := item.find_child(key,true,false) as Node3D
    if anchor == null:
        push_error("Missing factory smoke anchor "+key)
        return
    var p := CPUParticles3D.new()
    p.name = "StackSmoke"
    p.amount = 18
    p.lifetime = 4.5
    p.preprocess = 4.5
    p.local_coords = false
    p.direction = Vector3(.35,1,0)
    p.spread = 17.0
    p.gravity = Vector3(.12,.06,0)
    p.initial_velocity_min = 1.1
    p.initial_velocity_max = 1.8
    p.scale_amount_min = .55
    p.scale_amount_max = 1.35
    var scale_curve := Curve.new()
    scale_curve.add_point(Vector2(0,.35))
    scale_curve.add_point(Vector2(1,1.8))
    p.scale_amount_curve = scale_curve
    var smoke := SphereMesh.new()
    smoke.radius = .55
    smoke.height = 1.10
    smoke.radial_segments = 8
    smoke.rings = 4
    var material := StandardMaterial3D.new()
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(.76,.77,.73,.38)
    smoke.material = material
    p.mesh = smoke
    anchor.add_child(p)
    p.emitting = true
