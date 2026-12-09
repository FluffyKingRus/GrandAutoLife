extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
func _initialize() -> void:
    var scene := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(scene)
    await process_frame
    await physics_frame
    var buildings := scene.get_node("ReferenceLayer")
    check(int(buildings.get("building_count"))==2,"Both buildings in main")
    var island := buildings.get_node_or_null("island_lv5") as Node3D
    check(island!=null and int(buildings.get("level"))==5,"Unified level five territory")
    if island == null:
        quit(1)
        return
    for id in ["ServiceBuilding","TireShop"]:
        var item := island.find_child(id,true,false) as Node3D
        check(item!=null,"Missing "+id)
        if item:
            check(item is MeshInstance3D or not item.find_children("*","MeshInstance3D",true,false).is_empty(),"No mesh "+id)
            check(item.find_children("*","StaticBody3D",true,false).size()==1,"Collision "+id)
    for id in ["ServiceBay1","ServiceBay2","ServiceBay3","TireBay","Parking1","Parking2","Parking3","Parking4","SitePaving","Driveway"]:
        check(island.find_child(id,true,false)!=null,"Missing territory part "+id)
    var camera := scene.get_node("MapCamera") as Camera3D
    check(island.global_basis.z.dot(Vector3(camera.basis.z.x,0,camera.basis.z.z).normalized())>.999,"Service facade orientation")
    var tire_bay := island.find_child("TireBay",true,false) as Node3D
    if tire_bay:
        var local_bay := island.to_local(tire_bay.global_position)
        check(local_bay.distance_to(Vector3(7.36,0,4.12))<.04,"Tire entrance faces the shared yard: "+str(local_bay))
        check(tire_bay.global_basis.z.dot(-island.global_basis.x)>.999,"Tire sign and entrance rotated")
    print("ISLAND_CHECK ",failures," failures")
    for id in ["sedan","hatchback","convertible","crossover","offroad","sportcoupe"]:
        var car := load("res://world/assets/"+id+".glb") as PackedScene
        check(car!=null,"Missing "+id)
        if car:
            var model := car.instantiate() as Node3D
            var parts := model.find_children("*","MeshInstance3D",true,false)
            check(parts.size()>=5,"Body/wheel meshes "+id)
            for key in ["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"]:
                check(model.find_child(key,true,false)!=null,"Wheel pivot "+id+" "+key)
            model.free()
    var traffic := scene.get_node("Traffic")
    check(int(traffic.get("original_count"))==12,"All traffic original")
    print("ORIGINAL_ASSETS_CHECK ",failures," failures")
    quit(1 if failures else 0)
