extends SceneTree
const Store=preload("res://game/save_store.gd")
const PATH="user://ci_critical_save.json"
var failures:=0
func check(ok: bool,reason: String) -> void:
    if not ok:
        failures+=1
        push_error(reason)
func _initialize() -> void:
    for suffix in ["",".tmp",".bak"]:
        if FileAccess.file_exists(PATH+suffix):DirAccess.remove_absolute(PATH+suffix)
    var state: Dictionary={"version":Store.VERSION,"profile":{"name":"CI","region":"124","outfit":1,"hair":2},"items":[{"uid":"1","id":"wheel","condition":42}],"searched":["Pile1"],"stage":2,"installed":[{"uid":"2","id":"engine","condition":55}],"carried":{},"remaining":{"Pile2":["metal"]},"next_item_id":3,"stats":{"rubles":375,"vossens":20,"xp":15}}
    check(Store.write(PATH,state)==OK,"Save writes")
    var read:=Store.read(PATH)
    check(read.get("profile",{})==state["profile"],"Profile survives")
    check(read.get("items",[])==state["items"],"Inventory survives")
    check(read.get("installed",[])==state["installed"],"Assembly survives")
    check(read.get("stats",{})==state["stats"],"Money and XP survive")
    check(Store.write(PATH,state)==OK,"Second write")
    var changed:=state.duplicate(true)
    changed["stats"]["rubles"]=500
    check(Store.write(PATH,changed)==OK,"Third write")
    check(Store.read(PATH).get("stats",{}).get("rubles")==500,"Latest save restored")
    var file:=FileAccess.open(PATH,FileAccess.WRITE)
    if file:
        file.store_string("{")
        file.close()
        check(Store.read(PATH).get("stats",{}).get("rubles")==375,"Recovery from backup")
    else:check(false,"Could not simulate damaged save")
    for suffix in ["",".tmp",".bak"]:
        if FileAccess.file_exists(PATH+suffix):DirAccess.remove_absolute(PATH+suffix)
    print("SAVE_CRITICAL_CHECK ",failures," failures")
    quit(1 if failures else 0)
