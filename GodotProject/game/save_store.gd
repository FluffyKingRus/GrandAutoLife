extends RefCounted
const VERSION:=1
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
        if int(raw.get("version",0))!=VERSION:continue
        if not raw.get("profile") is Dictionary or not raw.get("items") is Array or not raw.get("searched") is Array:continue
        if not raw.get("stats") is Dictionary:continue
        return raw
    return {}
