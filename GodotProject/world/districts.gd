extends Node3D
## Three original district compounds; gameplay markers are data anchors only.
const SITES := [
    {"id":"parts_market_lv5","origin":Vector3(-68,0,16),"label":"РЫНОК","pixel":.014,"solids":["MarketStalls"],"markers":["PartsCounter","GoodsCounter","TraderCounter"]},
    {"id":"recycling_plant_lv5","origin":Vector3(10,0,-25),"label":"ВТОРСЫРЬЁ","pixel":.018,"solids":["ProcessingHall","RecyclingEquipment"],"markers":["Dropoff_glass","Dropoff_plastic","Dropoff_metal","Dropoff_paper","TruckUnload"]},
    {"id":"garage_coop_lv5","origin":Vector3(-1,0,15),"label":"ГСК","pixel":.013,"solids":["GarageRows"],"markers":["RaceMeet","TuningBay","QuestMeet"]}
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
        item.rotation_degrees.y = 35.0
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
        loaded_count += 1
        if "--view-"+id in OS.get_cmdline_user_args():
            _preview.call_deferred(item.position)
    print("DISTRICTS_READY count=",loaded_count)
func _preview(pos: Vector3) -> void:
    var world := get_parent()
    world.set("_focus",Vector2(pos.x,pos.z))
    world.set("_distance",48.0)
    world.call("_apply_camera")
