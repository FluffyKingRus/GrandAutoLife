extends RefCounted
const VERSION:=6
static func write(path: String,data: Dictionary) -> Error:
    var tmp:=path+".tmp"
    var f:=FileAccess.open(tmp,FileAccess.WRITE)
    if f==null:return FileAccess.get_open_error()
    if not f.store_string(JSON.stringify(data)):
        f.close()
        return ERR_FILE_CANT_WRITE
    f.close()
    if FileAccess.file_exists(path):
        var moved:=DirAccess.rename_absolute(path,path+".bak")
        if moved!=OK:return moved
    return DirAccess.rename_absolute(tmp,path)
static func read(path: String) -> Dictionary:
    for candidate in [path,path+".bak"]:
        if not FileAccess.file_exists(candidate):continue
        var parser:=JSON.new()
        if parser.parse(FileAccess.get_file_as_string(candidate))!=OK:continue
        var raw: Variant=parser.data
        if not raw is Dictionary:continue
        if int(raw.get("version",0))>VERSION:return {"unsupported":true}
        if int(raw.get("version",0))<1:continue
        if not raw.get("profile") is Dictionary or not raw.get("items") is Array or not raw.get("searched") is Array:continue
        if not raw.get("stats") is Dictionary:continue
        if int(raw.get("version",0))==1:
            # Keep old finds and XP; initialize new stock at story startup.
            var uid:=1
            for item in raw["items"]:
                if item is Dictionary:
                    item["uid"]=str(uid)
                    uid+=1
            raw["next_item_id"]=uid
            raw["installed"]=[]
            raw["carried"]={}
            raw["version"]=2
        if int(raw["version"])==2:
            raw["economy"]={"seconds":0.0,"speed":1,"bought":{},"journal":[],"salvage_day":{}}
            raw["version"]=3
        if not raw.get("economy") is Dictionary:continue
        if int(raw["version"])==3:
            raw["car"]={}
            raw["version"]=4
        if not raw.get("car") is Dictionary:continue
        if int(raw["version"])==4:
            raw["business"]={}
            raw["version"]=5
        if not raw.get("business") is Dictionary:continue
        if int(raw.version)<VERSION:raw.version=VERSION
        return raw
    return {}
