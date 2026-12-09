extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
func _initialize() -> void:
    var scene := (load("res://main.tscn") as PackedScene).instantiate() as Node3D
    root.add_child.call_deferred(scene)
    await process_frame
    await physics_frame
    var districts := scene.get_node("Districts")
    check(int(districts.get("loaded_count"))==3,"Three districts loaded")
    for spec: Dictionary in districts.get_script().get_script_constant_map()["SITES"]:
        var id: String = spec["id"]
        var item := districts.get_node_or_null(id) as Node3D
        check(item!=null,"Missing "+id)
        if item==null:
            continue
        check(absf(item.rotation_degrees.y-35.0)<.01,"Facing "+id)
        for key in ["SitePaving","Driveway","Entry","Sign"]:
            check(item.find_child(key,true,false)!=null,"Missing "+id+" "+key)
        for key in spec["markers"]:
            check(item.find_child(key,true,false)!=null,"Missing interaction anchor "+str(key))
        for key in spec["solids"]:
            var m := item.find_child(key,true,false)
            check(m!=null and m.find_children("*","StaticBody3D",true,false).size()==1,"Collision "+str(key))
    var coop := districts.get_node_or_null("garage_coop_lv5")
    if coop:
        for i in range(1,7):
            check(coop.find_child("Garage_1_"+str(i),true,false)!=null,"Rear garage "+str(i))
        for i in range(1,5):
            check(coop.find_child("Garage_2_"+str(i),true,false)!=null,"Front garage "+str(i))
    print("DISTRICTS_CHECK ",failures," failures")
    quit(1 if failures else 0)
