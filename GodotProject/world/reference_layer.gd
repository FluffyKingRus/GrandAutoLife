extends Node3D
## Single business territory; one level per island, not per building.
var enabled := false
var building_count := 0
var level := 5
var island: Node3D
func _ready() -> void:
    var packed := load("res://world/assets/island_lv5.glb") as PackedScene
    if packed == null:
        push_error("Missing island_lv5")
        return
    island = packed.instantiate() as Node3D
    island.name = "island_lv5"
    island.position = Vector3(-45,0,-7)
    island.rotation_degrees.y = 35.0
    add_child(island)
    _collision("ServiceBuilding",Vector3(0,1.85,-5.33),Vector3(12.5,3.7,.24))
    for x in [-6.13,6.13]:
        _collision("ServiceBuilding",Vector3(x,1.85,-2.7),Vector3(.24,3.7,5.49))
    for x in [-5.92,-2.32,-1.8,1.8,2.32,5.92]:
        _collision("ServiceBuilding",Vector3(x,1.85,-.11),Vector3(.34,3.7,.30))
    _collision("ServiceBuilding",Vector3(0,3.84,-2.7),Vector3(12.88,.28,5.92))
    for z in [1.27,5.73]:
        _collision("TireShop",Vector3(9.6,1.5,z),Vector3(4.03,3,.22))
    _collision("TireShop",Vector3(11.5,1.5,3.5),Vector3(.22,3,4.68))
    _collision("TireShop",Vector3(7.7,1.5,1.94),Vector3(.22,3,1.55))
    _collision("TireShop",Vector3(9.6,3.1,3.5),Vector3(4.03,.22,4.68))
    _sign("ServiceSign","АВТОСЕРВИС",.019)
    _sign("TireSign","ШИНОМОНТАЖ",.009)
    print("ORIGINAL_BUILDINGS_READY count=",building_count)
    print("ISLAND_LV5_READY bays=3 parking=4 tire=1")
    if "--island-view" in OS.get_cmdline_user_args():
        _preview.call_deferred()
func _collision(id: String, at: Vector3, dimensions: Vector3) -> void:
    var target := island.find_child(id,true,false) as Node3D
    if target == null:
        push_error("Missing island building "+id)
        return
    var body := target.get_node_or_null("Walls") as StaticBody3D
    if not body:
        body = StaticBody3D.new()
        body.name = "Walls"
        target.add_child(body)
        body.global_transform = island.global_transform
        building_count += 1
    var shape := CollisionShape3D.new()
    var bounds := BoxShape3D.new()
    bounds.size = dimensions
    shape.shape = bounds
    body.add_child(shape)
    shape.position = at

func _sign(id: String, value: String, pixel: float) -> void:
    var anchor := island.find_child(id,true,false) as Node3D
    if anchor == null:
        push_error("Missing sign anchor "+id)
        return
    var sign := Label3D.new()
    sign.text = value
    sign.font_size = 48
    sign.pixel_size = pixel
    sign.outline_size = 0
    sign.modulate = Color("#fff4d8")
    sign.no_depth_test = false
    anchor.add_child(sign)
    sign.position.z = .04
func _preview() -> void:
    var world := get_parent()
    world.set("_focus",Vector2(-45,-4))
    world.set("_distance",36.0)
    world.call("_apply_camera")
