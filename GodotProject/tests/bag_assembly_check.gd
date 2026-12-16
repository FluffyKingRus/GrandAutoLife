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
    var yard:=world.get_node("GarageBlockout") as Node3D
    hero.call("add_xp",135)
    check(int(hero.get("level"))==2 and int(hero.get("xp"))==35 and int(hero.get("xp_goal"))==150,"135 XP levels up and retains 35")
    hero.call("add_xp",320)
    check(int(hero.get("level"))==4 and int(hero.get("xp"))==5,"Multiple levels")
    var e: RefCounted=story.get("economy")
    e.set("seconds",33*240.0)
    check(e.call("elapsed_text")=="1 мес. 3 дня","Elapsed month/day")
    story.set("stage",1)
    var items: Array=story.get("items")
    items.append({"id":"engine","uid":"old","name":"Двигатель","condition":40})
    check(not bool(story.call("fit_from_inventory","engine",0)),"No remote install")
    var target: Dictionary=story.get("targets")["BareChassis"]
    hero.global_position=yard.to_global(target["approach"])
    check(bool(story.call("fit_from_inventory","engine",0)),"Install directly")
    check(story.get("items").is_empty(),"Inventory debited")
    story.get("items").append({"id":"engine","uid":"new","name":"Двигатель","condition":85})
    check(bool(story.call("fit_from_inventory","engine",0)),"Upgrade from inventory")
    check(story.get("installed")[0]["uid"]=="new" and story.get("items")[0]["uid"]=="old","Old part returns to bag")
    check(not bool(story.call("fit_from_inventory","engine",0)),"No downgrade or repeated upgrade")
    for i in [3,0,2,1]:
        story.get("items").append({"id":"wheel","uid":"w"+str(i),"name":"Колесо","condition":30+i})
        check(bool(story.call("fit_from_inventory","wheel",i)),"Independent wheel "+str(i))
    check(int(story.call("count_installed","wheel"))==4,"Four wheels")
    for slot in story.call("assembly_slots"):
        if slot["id"]=="wheel":check(slot["current"]["uid"]=="w"+str(slot["slot"]),"Exact physical wheel slot")
    world.queue_free()
    await process_frame
    var town=load("res://town.tscn").instantiate()
    root.add_child(town)
    await process_frame
    await process_frame
    var u=town.get_node("GameUI/Locations")
    u.story.set_profile("Проверка","124",0,0)
    u.hud._close()
    for i in range(40):
        u.story.items.append({"id":"metal","uid":"s"+str(i),"name":"Металлолом","condition":42})
    u.go("storage")
    await process_frame
    await process_frame
    var sc:ScrollContainer=u.sheet
    check(sc!=null and not u.hud.visible,"One current inventory")
    var start:=sc.get_global_rect().get_center()
    var tap:=InputEventScreenTouch.new()
    tap.index=7
    tap.pressed=true
    tap.position=start
    sc.call("_input",tap)
    var drag:=InputEventScreenDrag.new()
    drag.index=7
    drag.position=start-Vector2(0,150)
    drag.relative=Vector2(0,-150)
    sc.call("_input",drag)
    check(sc.scroll_vertical>0,"Swipe scrolls current inventory")
    tap.pressed=false
    tap.position=drag.position
    sc.call("_input",tap)
    check(u.page=="storage","Scroll does not dismiss")
    u.go("town")
    check(u.page=="town" and not u.hud.visible,"Return to city")
    print("BAG_ASSEMBLY_CHECK ",failures," failures")
    quit(1 if failures else 0)
