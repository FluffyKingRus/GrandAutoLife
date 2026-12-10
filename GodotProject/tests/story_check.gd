extends SceneTree
var failures:=0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world: Node3D=(load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    var story:=world.get_node("Story")
    var h:=world.get_node("GameUI/HUD")
    var player:=world.get_node("Player") as CharacterBody3D
    check(story.get("targets").size()==6,"Owner, three piles, chassis and market")
    check(story.get("stage")==0,"Initial quest locked")
    check(story.call("search","Pile1")=="Поиск пока недоступен.","No search before permission")
    var owner: Dictionary=story.get("targets")["Owner"]
    var garage:=world.get_node("GarageBlockout") as Node3D
    player.global_position=garage.to_global(owner["approach"])
    check(bool(story.call("request","Owner")),"Owner interaction")
    check(h.get("current_page")=="Разговор","Dialogue opened")
    for i in range(8):story.call("advance_dialogue")
    check(story.get("stage")==1,"Permission unlocked")
    check(not bool(h.get("menu_open")),"Dialogue closes")
    var before:=int(player.get("xp"))
    for i in range(6):story.call("search","Pile1")
    check(story.get("items").size()==3,"Finite pile stock")
    check(player.get("xp")==before+30,"XP granted per unique find")
    check(story.get("stage")==2,"First part progress")
    check(bool(story.call("set_profile","Тест","124",2,3)),"Profile accepts data")
    check(not bool(story.call("set_profile","","x",0,0)),"Invalid profile rejected")
    var save=load("res://game/save_store.gd")
    var path: String="user://gal_test_016.json"
    var snapshot: Dictionary=story.call("capture")
    check(save.write(path,snapshot)==OK,"Save writes")
    var data: Dictionary=save.read(path)
    check(data.get("stage")==2 and data.get("items",[]).size()==3 and data["profile"]["name"]=="Тест","Round trip")
    check(save.write(path,snapshot)==OK,"Backup created")
    var f:=FileAccess.open(path,FileAccess.WRITE)
    f.store_string("{")
    f.close()
    check(save.read(path).get("stage")==2,"Corrupt primary recovered")
    for suffix in ["",".bak",".tmp"]:
        DirAccess.remove_absolute(path+suffix)
    print("STORY_CHECK ",failures," failures")
    quit(1 if failures else 0)
