extends SceneTree
const Regions=preload("res://game/regions.gd")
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
    var h:=world.get_node("GameUI/HUD") as Control
    var story:=world.get_node("Story")
    var hero:=world.get_node("Player")
    check(Regions.codes().size()>140,"Region catalog")
    check(Regions.title("124")=="Красноярский край","Region name")
    check(Regions.canonical("1")=="01","Region normalization")
    check(Regions.canonical("000").is_empty(),"Reject invalid region")
    h.call("_open","Создание персонажа")
    await process_frame
    await process_frame
    check(not h.get("main_group").visible,"Welcome hides in-game HUD")
    var wheel:=h.find_child("RegionWheel",true,false)
    check(wheel!=null,"Region wheel")
    if wheel:
        wheel.call("select_code","124")
        check(wheel.call("selected")=="124","Wheel selection")
        wheel.call("step",1)
        check(wheel.call("selected")!="124","Wheel scroll")
    var code:=h.find_child("RegionCode",true,false) as LineEdit
    if code:
        var touch:=InputEventScreenTouch.new()
        touch.pressed=true
        code.call("_gui_input",touch)
        check(code.has_focus() and code.is_editing() and code.virtual_keyboard_enabled,"Tap opens numeric region editor")
        code.text="124"
        code.text_changed.emit(code.text)
        check(wheel.call("selected")=="124","Manual code updates wheel")
        wheel.call("step",1)
        check(code.text==wheel.call("selected"),"Wheel replaces typed value")
    else:check(false,"Manual code field")
    var name_field:=h.find_child("CharacterName",true,false) as LineEdit
    check(name_field!=null and name_field.virtual_keyboard_enabled,"Touch name input")
    if name_field:
        var tap:=InputEventScreenTouch.new()
        tap.pressed=true
        name_field.call("_gui_input",tap)
        check(name_field.has_focus(),"Touch enters edit mode")
        name_field.text="Руслан"
    var preview:=h.find_child("HeroPreview",true,false)
    check(preview!=null and is_instance_valid(preview.get("model")),"Actual 3D preview")
    check(bool(story.call("set_profile","Руслан","124",2,3)),"Create profile")
    h.call("_close")
    check(h.get("main_group").visible,"HUD restored")
    hero.set("rubles",1000)
    story.set("stage",2)
    check(bool(story.call("reset_progress")),"Reset")
    check(hero.get("rubles")==0 and hero.get("vossens")==20 and hero.get("xp")==0,"Reset finances")
    check(story.get("stage")==0 and story.get("items").is_empty() and story.get("installed").is_empty(),"Reset progress")
    check(str(story.get("profile").get("name")).is_empty(),"Reset profile")
    print("PROFILE_CHECK ",failures," failures")
    quit(1 if failures else 0)
