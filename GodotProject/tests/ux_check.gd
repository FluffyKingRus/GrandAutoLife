extends SceneTree
var failures:=0
func check(ok: bool,label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await process_frame
    var u=world.get_node("GameUI/Locations")
    var s=u.story
    s.set_profile("Тест","124",0,0)
    u.hud._close()
    for sz in [Vector2(720,1280),Vector2(720,1560),Vector2(1280,720)]:
        u.size=sz
        for page in ["storage","tasks","profile","settings","finance","messages","reset"]:
            u.go(page)
            u._layout()
            await process_frame
            await process_frame
            check(u.visible and not u.hud.visible and not u.hud.menu_open,"Single active UI "+page)
            var rect:=Rect2(Vector2.ZERO,u.size)
            if is_instance_valid(u.sheet):
                check(rect.grow(2).encloses(u.sheet.get_global_rect()),"Current scroll fits "+page+" "+str(sz))
        u.go("town")
        check(u.frame.find_child("Tab_town",true,false)!=null,"Current navigation")
    print("UX_CHECK ",failures," failures")
    quit(1 if failures else 0)
