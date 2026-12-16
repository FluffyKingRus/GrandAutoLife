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
    check(p.get("age")==18 and p.get("rubles")==0 and p.get("vossens")==20,"Starting player stats")
    check(p.find_children("*","MeshInstance3D",true,false).size()>=25,"Articulated model")
    check(p.get_node_or_null("CollisionShape3D")!=null,"Capsule collision")
    var old:=p.global_position
    p.call("set_destination",old+Vector3(0,0,-1.2))
    for i in range(18):
        await physics_frame
    p.call("cancel_destination")
    check(p.global_position.distance_to(old)>.25,"Player moves")
    check(p.global_position.y>-.2,"Player stays on ground")
    await physics_frame
    check(Vector2(p.velocity.x,p.velocity.z).length()<.01,"Release stops movement")
    world.queue_free()
    await process_frame
    var town=load("res://town.tscn").instantiate()
    root.add_child(town)
    await process_frame
    await process_frame
    var u=town.get_node("GameUI/Locations")
    var s=u.story
    s.set_profile("Проверка","124",0,0)
    u.hud._close()
    u.go("town")
    check(u.frame.find_child("Compass",true,false)!=null,"Actual city compass")
    check(u.hud.find_child("TopHUD",true,false)==null and u.hud.find_child("BottomMenu",true,false)==null,"No legacy UI instantiated")
    check(u.frame.find_children("Tab_*","Button",true,false).size()==5,"Five current tabs")
    check(u.progress_button.get_node_or_null("Experience")!=null and u.progress_button.get_node_or_null("Reputation")!=null,"Experience and reputation")
    for target in [Vector2(720,1280),Vector2(1280,720),Vector2(720,1560)]:
        u.size=target
        u._layout()
        await process_frame
        var rect:=Rect2(Vector2.ZERO,target)
        for id in ["Tab_town","Tab_profile","Compass"]:
            var control:=u.frame.find_child(id,true,false) as Control
            check(control!=null and rect.grow(2).encloses(control.get_global_rect()),"Current HUD fits "+id+" "+str(target))
    town.queue_free()
    await process_frame
    print("HUD_PLAYER_CHECK ",failures," failures")
    quit(1 if failures else 0)
