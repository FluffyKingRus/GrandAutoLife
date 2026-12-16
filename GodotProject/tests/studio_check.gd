extends SceneTree
var failures:=0
func check(ok:bool,what:String) -> void:
    if not ok:
        push_error(what)
        failures+=1

func _initialize() -> void:
    var world=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    var u=world.get_node("GameUI/Locations")
    var s=u.story
    s.set_profile("Проверка","77",0,0)
    s.stage=2
    s.business.first_sale=true
    s.player.rubles=100000
    u.hud._close()
    s.install_used_car(70,"Автосалон")
    u.go("profile")
    u.frame.find_child("Tab_garage",true,false).pressed.emit()
    check(u.page=="vehicle","Car tab")
    for title in ["Документы","Внешний вид","Диагностика","Продать"]:
        u._service_details(title)
        check(u.page=="details" and u.list.get_child_count()>3,title)
        u.go("vehicle")
    var pos:Vector3=s.chassis.global_position
    for target in ["Автосервис","Гаражи","МРЭО","Автосалон"]:
        u._route(target)
        check(u.page=="town" and is_instance_valid(u.guide) and u.destination==target and s.chassis.global_position==pos,"Route without teleport "+target)
        u._clear_guide()
    s.installed.remove_at(s._installed_index("radiator",0))
    u.go("vehicle")
    u._request_drive()
    check(u.page=="heat","Missing radiator")
    s.chassis.global_position=s.DELIVERY["Рынок"]
    u._parts_market()
    u._trade("radiator",s.career.price(s,"radiator"))
    check(u.purchase.get("id","")=="radiator","Purchased part")
    u._purchased_part()
    check(u.page=="garage" and u.selected_slot>=0,"Open assembly at the radiator")
    if u.page=="garage" and u.selected_slot>=0:
        u.list.get_child(1).pressed.emit()
        check(s.component_condition("radiator")>0,"Fit exact purchase")
    u.go("vehicle")
    u._request_drive()
    await physics_frame
    check(s.is_driving() and u.hud.drive_group.visible,"Drive after installation")
    if s.is_driving():
        world._apply_camera()
        check(is_equal_approx(world.camera.rotation.x,deg_to_rad(-13)),"Chase camera pitch")
        u.hud.cockpit.action("Фары")
        check(u.hud.cockpit.beam.visible,"Working lights")
        u.hud.cockpit.action("Настройки")
        check(u.page=="settings" and not s.is_driving() and not u.hud.visible,"Settings from cockpit use shared page after safe stop")
        u.go(u.shared_return)
        check(u.page=="town","Return to parked car on map")
    world.queue_free()
    await process_frame
    print("STUDIO_CHECK %d failures"%failures)
    quit(int(failures>0))
