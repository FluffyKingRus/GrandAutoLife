extends SceneTree
const Regions=preload("res://game/regions.gd")
var failures:=0
func check(ok: bool,label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world: Node3D=(load("res://town.tscn") as PackedScene).instantiate()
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
    var u=world.get_node("GameUI/Locations")
    if not u.external:u._open_external("Создание персонажа","profile","town")
    await process_frame
    check(u.external and h.get("menu_open"),"Current identity screen")
    var form=h.get("identity")
    check(is_instance_valid(form),"Studio identity")
    if not is_instance_valid(form):quit(1);return
    form.editor.text="Руслан"
    form.manual.text="124"
    form.manual.text_changed.emit("124")
    check(form.title.text=="Красноярский край","Manual code updates region")
    form.step(1)
    check(form.manual.text==form.plate.text and form.plate.text!="124","Region selector")
    form.manual.text="124"
    form.manual.text_changed.emit("124")
    check(form.editor.virtual_keyboard_enabled,"Touch name input")
    form.find_child("ConfirmIdentity",true,false).pressed.emit()
    check(story.get("profile").get("name")=="Руслан" and story.get("profile").get("region")=="124","Create profile")
    check(not h.get("menu_open") and not u.external,"Identity closes into current UI")
    hero.set("rubles",1000)
    story.set("stage",2)
    check(bool(story.call("reset_progress")),"Reset")
    check(hero.get("rubles")==0 and hero.get("vossens")==20 and hero.get("xp")==0,"Reset finances")
    check(story.get("stage")==0 and story.get("items").is_empty() and story.get("installed").is_empty(),"Reset progress")
    check(str(story.get("profile").get("name")).is_empty(),"Reset profile")
    print("PROFILE_CHECK ",failures," failures")
    quit(1 if failures else 0)
