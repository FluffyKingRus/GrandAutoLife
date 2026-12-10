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
    var state: Dictionary={"version":Store.VERSION,"business":{"level":2,"stock":3,"crew":true},"car":{"position":[-60.0,0.1,-15.0],"yaw":0.5,"temperature":90.0,"overheated":false,"was_driving":false},"economy":{"seconds":260.0,"speed":2,"bought":{"radiator":1},"journal":[{"kind":"buy","amount":-550}],"salvage_day":{"Pile1":2}},"profile":{"name":"CI","region":"124","outfit":1,"hair":2},"items":[{"uid":"1","id":"wheel","condition":42}],"searched":["Pile1"],"stage":2,"installed":[{"uid":"2","id":"engine","condition":55}],"carried":{},"remaining":{"Pile2":["metal"]},"next_item_id":3,"stats":{"rubles":375,"vossens":20,"xp":15}}
    check(Store.write(PATH,state)==OK,"Save writes")
    var read:=Store.read(PATH)
    # Godot JSON decodes numbers as floats. Compare normalized JSON values,
    # including every key and array element, not pre-serialization Variant types.
    var expected: Dictionary=JSON.parse_string(JSON.stringify(state))
    for key in ["profile","items","installed","stats","searched","stage","carried","remaining","next_item_id","version","economy","car","business"]:
        check(read.has(key) and JSON.stringify(read.get(key))==JSON.stringify(expected.get(key)),"Round trip: "+key)
    # Negative control: normalization must not hide a changed amount.
    var altered: Dictionary=expected.duplicate(true)
    altered["stats"]["rubles"]=376
    check(JSON.stringify(read.get("stats"))!=JSON.stringify(altered["stats"]),"Comparison detects changed balance")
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
    # Exercise the v2 migration without touching the player's real save.
    var old: Dictionary=state.duplicate(true)
    old.erase("economy")
    old.erase("car")
    old["version"]=2
    check(Store.write(PATH,old)==OK,"Legacy save writes")
    var upgraded:=Store.read(PATH)
    check(int(upgraded.get("version",0))==Store.VERSION and upgraded.has("economy"),"Legacy v2 migrates")
    check(int(upgraded.get("stats",{}).get("rubles",0))==375,"Migration preserves balance")
    for suffix in ["",".tmp",".bak"]:
        if FileAccess.file_exists(PATH+suffix):DirAccess.remove_absolute(PATH+suffix)
    print("SAVE_CRITICAL_CHECK ",failures," failures")
    quit(1 if failures else 0)
