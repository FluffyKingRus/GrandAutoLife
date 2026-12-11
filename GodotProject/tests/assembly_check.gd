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
    var garage:=world.get_node("GarageBlockout") as Node3D
    story.set("stage",1)
    for id in ["Pile1","Pile2","Pile3"]:
        for i in range(8):story.call("search",id)
    check(story.get("items").size()==10,"Finite stock across all piles")
    var inventory: Array=story.get("items").duplicate(true)
    for item: Dictionary in inventory:
        if not bool(story.call("can_install",str(item["id"]))):continue
        check(bool(story.call("pick_up",str(item["uid"]))),"Pick unique part")
        check(not bool(story.call("pick_up",str(item["uid"]))),"Hands occupied")
        hero.global_position=garage.to_global(Vector3(4,0,-2))
        check(not bool(story.call("install_carried")),"Cannot install remotely")
        hero.global_position=garage.to_global(Vector3(-2,0,-6))
        check(bool(story.call("install_carried")),"Install near chassis")
        check(not bool(story.call("install_carried")),"No double installation")
    check(bool(story.call("can_roll")),"Minimum assembly reachable")
    check(int(story.call("count_installed","wheel"))==4,"Four separate wheels")
    check(int(story.call("count_installed","radiator"))==0,"Market part reserved")
    check(story.get("items").size()==1,"Scrap remains, parts consumed")
    var parts:=story.get("component_root") as Node3D
    var shell := story.chassis.get_node("SalvageSedan/Shell") as MeshInstance3D
    check(shell.visible and not story.door_panels.visible,"Painted shell with open door apertures")
    for slot in 4:
        var spin := parts.get_node("WheelSteer%d/Spin" % slot)
        check(spin.get_child(0).mesh == story.wheel_template.mesh,"Fitted wheel uses the sedan hub")
    story.items.append({"id":"doors","uid":"test-doors","name":"Двери","condition":80})
    check(story.fit_from_inventory("doors",0) and story.door_panels.visible,"Door kit closes the same shell")
    var snapshot: Dictionary=story.call("capture")
    var saver=load("res://game/save_store.gd")
    var path: String="user://gal_test_017.json"
    check(saver.write(path,snapshot)==OK,"Save assembly")
    var loaded: Dictionary=saver.read(path)
    check(loaded.get("installed",[]).size()==10,"Installed parts restored from data")
    check(loaded.get("remaining",{}).size()==3,"Pile stock persisted")
    DirAccess.remove_absolute(path)
    print("ASSEMBLY_CHECK ",failures," failures")
    quit(1 if failures else 0)
