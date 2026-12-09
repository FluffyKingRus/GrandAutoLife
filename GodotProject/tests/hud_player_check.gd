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
    await physics_frame
    var p:=world.get_node("Player") as CharacterBody3D
    var h:=world.get_node("GameUI/HUD") as Control
    check(p.get("age")==18 and p.get("rubles")==0 and p.get("vossens")==20,"Starting player stats")
    check(p.find_children("*","MeshInstance3D",true,false).size()>=25,"Articulated model")
    check(p.get_node_or_null("CollisionShape3D")!=null,"Capsule collision")
    check(h.get("tabs").size()==6,"Six menu tabs")
    check(h.find_child("Compass",true,false)!=null,"Compass integrated")
    var visible_rect:=Rect2(Vector2.ZERO,h.size)
    for id in ["TopHUD","QuestCard","BottomMenu","CameraTools"]:
        var control:=h.find_child(id,true,false) as Control
        check(control!=null and visible_rect.encloses(control.get_global_rect()),"HUD fits viewport: "+id)
    check(h.find_child("Joystick",true,false)==null,"No on-screen joystick")
    for index in range(1,6):
        h.call("_select",index)
        check(bool(h.get("menu_open")) and not bool(p.get("controls_enabled")),"Menu opens and stops movement "+str(index))
        h.call("_select",index)
        check(not bool(h.get("menu_open")) and bool(p.get("controls_enabled")),"Menu closes "+str(index))
    var old:=p.global_position
    p.call("set_destination",old+Vector3(0,0,-1.2))
    for i in range(18):
        await physics_frame
    p.call("cancel_destination")
    check(p.global_position.distance_to(old)>.25,"Player moves")
    check(p.global_position.y>-.2,"Player stays on ground")
    await physics_frame
    check(Vector2(p.velocity.x,p.velocity.z).length()<.01,"Release stops movement")
    print("HUD_PLAYER_CHECK ",failures," failures")
    quit(1 if failures else 0)
