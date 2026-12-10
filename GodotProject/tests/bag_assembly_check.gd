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
    var h:=world.get_node("GameUI/HUD") as Control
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
    for i in range(40):
        story.get("items").append({"id":"metal","uid":"s"+str(i),"name":"Металлолом","condition":42})
    h.call("_open","Инвентарь")
    await process_frame
    await process_frame
    var grid:=h.find_child("InventoryGrid",true,false) as GridContainer
    check(grid!=null and grid.columns==4,"Inventory grid")
    var sc:=h.find_child("SheetScroll",true,false) as ScrollContainer
    var start:=sc.get_global_rect().get_center()
    var tap:=InputEventScreenTouch.new()
    tap.index=7
    tap.pressed=true
    tap.position=start
    h.call("_input",tap)
    var drag:=InputEventScreenDrag.new()
    drag.index=7
    drag.position=start-Vector2(0,150)
    drag.relative=Vector2(0,-150)
    h.call("_input",drag)
    check(sc.scroll_vertical>0,"Swipe scrolls")
    tap.pressed=false
    tap.position=drag.position
    h.call("_input",tap)
    check(bool(h.get("menu_open")),"Scroll does not dismiss")
    var head:=h.find_child("SheetHeader",true,false) as Control
    tap.pressed=true
    tap.position=head.get_global_rect().get_center()
    h.call("_input",tap)
    drag.position=tap.position+Vector2(0,120)
    drag.relative=Vector2(0,120)
    h.call("_input",drag)
    tap.pressed=false
    tap.position=drag.position
    h.call("_input",tap)
    check(not bool(h.get("menu_open")),"Swipe down closes sheet")
    print("BAG_ASSEMBLY_CHECK ",failures," failures")
    quit(1 if failures else 0)
