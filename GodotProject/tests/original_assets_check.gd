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
    for id in ["auto_service","tire_shop"]:
        var item := buildings.get_node_or_null(id) as Node3D
        check(item!=null,"Missing "+id)
        if item:
            check(not item.find_children("*","MeshInstance3D",true,false).is_empty(),"No mesh "+id)
            check(item.find_children("*","StaticBody3D",true,false).size()==1,"Collision "+id)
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
