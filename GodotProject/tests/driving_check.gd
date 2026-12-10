extends SceneTree
var failures:=0
func check(ok: bool,label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world: Node3D=(load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    var story:=world.get_node("Story")
    var hero:=world.get_node("Player") as CharacterBody3D
    var car:=story.get("chassis") as CharacterBody3D
    story.set("stage",1)
    hero.global_position=story.call("target_position","BareChassis")
    check(not bool(story.call("enter_car")),"Incomplete car blocked")
    for id in ["engine","suspension","seat","wheel","wheel","wheel","wheel"]:
        var items: Array=story.get("items")
        items.append({"id":id,"uid":"test"+str(items.size())+"_"+str(story.call("installed_total")),"name":id,"condition":80})
        check(bool(story.call("fit_from_inventory",id,int(story.call("count_installed",id)))),"Fit "+id)
    check(bool(story.call("enter_car")),"Enter assembled car")
    check(bool(hero.get("in_car")) and not hero.visible,"Driver hidden")
    var hud:=world.get_node("GameUI/HUD")
    check(hud.find_child("DrivingHUD",true,false).visible,"Drive controls visible")
    # Open part of the yard: position away from the chassis and obstacle props.
    var yard:=world.get_node("GarageBlockout") as Node3D
    car.global_position=yard.to_global(Vector3(-5,.08,-3))
    car.global_rotation.y=yard.global_rotation.y
    car.call("set_hold","car_gas",true)
    for i in range(25):await physics_frame
    check(float(car.get("temperature"))>25.0,"Motor heats under gas")
    var snapshot: Dictionary=story.call("capture")
    check(snapshot.has("car") and snapshot["car"]["was_driving"],"Vehicle saved")
    car.call("set_hold","car_gas",false)
    car.call("request_exit")
    for i in range(150):
        await physics_frame
        if not bool(car.get("driving")):break
    check(not bool(hero.get("in_car")) and hero.visible,"Safe exit restores hero")
    check(not hud.find_child("DrivingHUD",true,false).visible,"Drive controls hidden")
    print("DRIVING_CHECK ",failures," failures")
    quit(1 if failures else 0)
