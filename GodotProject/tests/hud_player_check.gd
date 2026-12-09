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
    var compass:=h.find_child("Compass",true,false) as Button
    check(compass.text.is_empty(),"Compass icon only")
    for button in h.find_child("CameraTools",true,false).get_children():
        check(absf(button.size.x-button.size.y)<1.0,"Square camera control")
    var q:=h.find_child("QuestCard",true,false) as Button
    check(q.text.is_empty(),"Compact quest icon")
    check(h.find_child("PlayerStatus",true,false).size.x<480,"Compact player status")
    for index in range(1,6):
        h.call("_select",index)
        check(bool(h.get("menu_open")) and not bool(p.get("controls_enabled")),"Menu opens and stops movement "+str(index))
        h.call("_select",index)
        check(not bool(h.get("menu_open")) and bool(p.get("controls_enabled")),"Menu closes "+str(index))
    # Reflow the actual HUD at portrait, landscape and tall portrait logical sizes.
    var original_size:=h.size
    for target in [Vector2(720,1280),Vector2(1280,720),Vector2(720,1560)]:
        h.size=target
        h.call("_layout")
        h.call("_select",3)
        await process_frame
        await process_frame
        var rect:=Rect2(Vector2.ZERO,h.size)
        for id in ["TopHUD","NavigationBar","MenuPanel"]:
            var c:=h.find_child(id,true,false) as Control
            check(rect.grow(1.0).encloses(c.get_global_rect()),"Responsive "+id+" "+str(target))
        var menu:=h.find_child("MenuPanel",true,false) as Control
        var bottom:=h.find_child("NavigationBar",true,false) as Control
        check(menu.get_global_rect().end.y<=bottom.get_global_rect().position.y,"Menu leaves navigation accessible")
        h.call("_select",3)
    h.size=original_size
    h.call("_layout")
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
