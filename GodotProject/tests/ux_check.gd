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
    var h:=world.get_node("GameUI/HUD") as Control
    var story:=world.get_node("Story")
    story.call("set_profile","Тест","124",0,0)
    for sz in [Vector2(720,1280),Vector2(720,1560),Vector2(1280,720)]:
        h.size=sz
        for page in ["Создание персонажа","Инвентарь","Авто","Задания","Профиль","Настройки","Магазин","Уведомления","Сброс прогресса","Сборка автомобиля"]:
            h.call("_open",page)
            await process_frame
            await process_frame
            var panel:=h.find_child("MenuPanel",true,false) as Control
            var head:=h.find_child("SheetHeader",true,false) as Control
            var scroll:=h.find_child("SheetScroll",true,false) as Control
            var footer:=h.find_child("SheetActions",true,false) as Control
            check(Rect2(Vector2.ZERO,h.size).grow(2).encloses(panel.get_global_rect()),"Sheet fits "+page+" "+str(sz))
            check(head.get_global_rect().end.y<=scroll.get_global_rect().position.y,"Header fixed "+page)
            if footer.visible:
                check(scroll.get_global_rect().end.y<=footer.get_global_rect().position.y,"Footer fixed "+page)
                check(panel.get_global_rect().grow(1).encloses(footer.get_global_rect()),"Footer visible "+page)
            if page=="Создание персонажа":
                var input:=h.find_child("CharacterName",true,false) as Control
                var wheel:=h.find_child("RegionWheel",true,false) as Control
                check(input.global_position.x<wheel.global_position.x,"Name left, wheel right")
                check(wheel.size.y>=270,"Large region wheel")
            h.call("_close")
    print("UX_CHECK ",failures," failures")
    quit(1 if failures else 0)
