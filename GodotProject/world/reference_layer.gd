extends Node3D
## Local user-supplied geometry; the Web pack contains no reference models.
const ROOT := "res://world/reference_local/"
var enabled := false
var count := 0
var triangles := 0
var errors := 0
var colors: Dictionary = {}
var cached: Dictionary = {}
var runtime_meshes: Dictionary = {}
var browser: JavaScriptObject
const ARCHIVE_SHA := "920375e362268d758f3ceb69da1449070e10bd18c49a3adf79b7239223f46ee5"
const FILES := ["Buildings/Car_Service.glb", "Buildings/TireService_MainBuilding.glb", "Buildings/Mafia_DecoBuilding_01.glb", "Buildings/Mafia_DecoBuilding_02.glb", "Vegetation/Mafia_Tree_01_Bark.glb", "Vegetation/Mafia_Tree_01_Leaves.glb", "Vegetation/Mafia_Tree_02_Bark.glb", "Vegetation/Mafia_Tree_02_Leaves.glb", "Vegetation/square_bush.glb", "Vehicles/Car_Mercedes.glb", "Vehicles/Car_cadillac.glb", "Vehicles/Car_electro_white.glb", "Roads/Mafia_Road.glb"]
@onready var layer: Node3D = self

func _ready() -> void:
    set_process(false)
    if OS.has_feature("web"):
        browser = JavaScriptBridge.get_interface("window")
        set_process(browser != null)
        return
    if not OS.has_feature("editor"):
        return
    if get_parent().get_parent() != get_tree().root:
        return
    if not ResourceLoader.exists(ROOT+"Buildings/Car_Service.glb"):
        return
    enabled = true
    _populate()

func _populate() -> void:
    _place("Buildings/Car_Service.glb", Vector3(-47, .02, -7), 1.8, 0, "#e1c8a9")
    _place("Buildings/TireService_MainBuilding.glb", Vector3(-65, .02, 19), 1.65, 20, "#b8c2c6")
    _place("Buildings/Mafia_DecoBuilding_01.glb", Vector3(9, .02, -18), 1.25, 0, "#e0c3a0")
    _place("Buildings/Mafia_DecoBuilding_02.glb", Vector3(20, .02, -18), 1.35, 0, "#c2b9a2")
    _tree(Vector3(-54, .02, -8), 0.92, 0, 1)
    _tree(Vector3(-42, .02, -7), 0.84, 100, 2)
    _tree(Vector3(-75, .02, 18), 0.9, 35, 1)
    _tree(Vector3(-70, .02, 23), 0.8, 115, 2)
    _tree(Vector3(-59, .02, 22), 0.8, 90, 1)
    _tree(Vector3(0, .02, -18), 0.95, 20, 2)
    _tree(Vector3(15, .02, -18), 0.78, 70, 1)
    _place("Vegetation/square_bush.glb", Vector3(-47,.02,-12.1),1.0,0,"#63853f")
    _place("Vegetation/square_bush.glb", Vector3(-66,.02,23.8),1.0,20,"#63853f")
    _place("Roads/straight_test.glb", Vector3(30,.066,-6.256),1.0,0,"#69676b")
    if errors:
        push_error("REFERENCE_LAYER incomplete: "+str(errors))
    print("REFERENCE_LAYER_READY instances=", count)

func _tree(at: Vector3, factor: float, yaw: float, variant: int) -> void:
    var stem := "Vegetation/Mafia_Tree_0" + str(variant)
    _place(stem+"_Bark.glb",at,factor,yaw,"#806446")
    _place(stem+"_Leaves.glb",at,factor,yaw,"#789747" if variant==1 else "#537f40")

func _place(file: String, at: Vector3, factor: float, yaw: float, hex: String, ground_align: bool=false) -> void:
    var item: Node3D
    if runtime_meshes.has(file):
        var instance := MeshInstance3D.new()
        instance.mesh = runtime_meshes[file] as Mesh
        item = instance
    else:
        item = _local_instance(file)
    if item == null:
        errors += 1
        return
    layer.add_child(item)
    item.position = at
    item.rotation_degrees.y = yaw
    item.scale = Vector3.ONE*factor
    var meshes := item.find_children("*","MeshInstance3D",true,false)
    if item is MeshInstance3D:
        meshes.append(item)
    if meshes.is_empty():
        errors += 1
        return
    var bottom := INF
    for node in meshes:
        var mesh_node := node as MeshInstance3D
        if mesh_node.mesh == null:
            errors += 1
            continue
        bottom = minf(bottom, mesh_node.get_aabb().position.y)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color.html(hex)
        mat.roughness = .88
        if file.begins_with("Roads/"):
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        if "Leaves" in file:
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mesh_node.material_override = mat
        colors[mesh_node] = Color.html(hex)
        for surface in mesh_node.mesh.get_surface_count():
            var a := mesh_node.mesh.surface_get_arrays(surface)
            var indexes = a[Mesh.ARRAY_INDEX]
            triangles += int(indexes.size()/3) if indexes != null and indexes.size()>0 else int(a[Mesh.ARRAY_VERTEX].size()/3)
    if ground_align and bottom < INF:
        item.position.y -= bottom*factor
    count += 1


func _local_instance(file: String) -> Node3D:
    var resource: PackedScene = cached.get(file) as PackedScene
    if resource == null:
        var path := ROOT+file
        if not ResourceLoader.exists(path):
            return null
        resource = load(path) as PackedScene
        if resource == null:
            return null
        cached[file] = resource
    return resource.instantiate() as Node3D

func _process(_delta: float) -> void:
    if browser == null or browser.galArchive == null:
        return
    var buffer: JavaScriptObject = browser.galArchive
    browser.galArchive = null
    var bytes := JavaScriptBridge.js_buffer_to_packed_byte_array(buffer)
    var result := import_archive(bytes)
    if result.is_empty():
        browser.galSetStatus("Модели на карте • 12 машин")
        set_process(false)
    else:
        browser.galSetStatus(result)

func import_archive(bytes: PackedByteArray) -> String:
    if enabled:
        return "Модели уже загружены"
    if bytes.size() > 2000000 or bytes.is_empty():
        return "Выбери GAL_local_mesh_trial.zip (413 КБ)"
    var hash := HashingContext.new()
    hash.start(HashingContext.HASH_SHA256)
    hash.update(bytes)
    if hash.finish().hex_encode() != ARCHIVE_SHA:
        return "Нужен исходный GAL_local_mesh_trial.zip"
    var temp := "user://gal_trial_input.zip"
    var output := FileAccess.open(temp, FileAccess.WRITE)
    if output == null:
        return "Не удалось открыть локальный ZIP"
    output.store_buffer(bytes)
    output.close()
    var zip := ZIPReader.new()
    if zip.open(temp) != OK:
        DirAccess.remove_absolute(temp)
        return "Ошибка чтения ZIP"
    var meshes: Dictionary = {}
    for file: String in FILES:
        var path := "GAL_local_mesh_trial/"+file
        if not zip.file_exists(path):
            break
        var model_mesh := _decode_mesh(zip.read_file(path))
        if model_mesh == null:
            break
        meshes[file] = model_mesh
    zip.close()
    DirAccess.remove_absolute(temp)
    if meshes.size() != FILES.size():
        return "Не удалось прочитать все модели"
    var road := _road_piece(meshes["Roads/Mafia_Road.glb"] as Mesh)
    if road == null:
        return "Не удалось обработать дорожный меш"
    meshes["Roads/straight_test.glb"] = road
    runtime_meshes = meshes
    _populate()
    if errors != 0 or count != 21:
        for child in get_children():
            child.queue_free()
        runtime_meshes.clear()
        count = 0
        errors = 0
        colors.clear()
        return "Не удалось разместить модели"
    var traffic := get_node("../Traffic")
    traffic.call("use_runtime_bodies", runtime_meshes)
    if int(traffic.get("reference_count")) != 12:
        return "Не удалось заменить все кузова"
    enabled = true
    if OS.has_feature("web"):
        var world := get_parent()
        world.set("_focus",Vector2(-54,-3))
        world.set("_distance",58.0)
        world.call("_apply_camera")
    print("BROWSER_REFERENCE_READY static=",count," cars=",traffic.get("reference_count"))
    return ""

func _decode_mesh(blob: PackedByteArray) -> Mesh:
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    if doc.append_from_buffer(blob,"",state) != OK:
        return null
    var model := doc.generate_scene(state) as Node3D
    if model == null:
        return null
    var parts := model.find_children("*","MeshInstance3D",true,false)
    if model is MeshInstance3D:
        parts.append(model)
    var mesh: Mesh = null
    if parts.size() == 1:
        mesh = (parts[0] as MeshInstance3D).mesh
    model.free()
    return mesh

func _road_piece(source: Mesh) -> Mesh:
    if source.get_surface_count() != 1:
        return null
    var arrays := source.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var picked: PackedInt32Array = []
    for i in range(0,indices.size(),3):
        var good := true
        for j in range(3):
            var p := vertices[indices[i+j]]
            if p.x<34.26 or p.x>36.50 or p.z<27.44 or p.z>45.96:
                good = false
        if good:
            for j in range(3):
                picked.append(indices[i+j])
    if picked.size()!=6:
        return null
    var lo := Vector3(INF,0,INF)
    var hi := Vector3(-INF,0,-INF)
    for i in picked:
        var p := vertices[i]
        lo.x=minf(lo.x,p.x)
        lo.z=minf(lo.z,p.z)
        hi.x=maxf(hi.x,p.x)
        hi.z=maxf(hi.z,p.z)
    if hi.x-lo.x<.01 or hi.z-lo.z<.01:
        return null
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in picked:
        var p := vertices[i]
        st.set_normal(Vector3.UP)
        st.add_vertex(Vector3((p.z-(lo.z+hi.z)*.5)*22.0/(hi.z-lo.z),0,-(p.x-(lo.x+hi.x)*.5)*7.0/(hi.x-lo.x)))
    return st.commit()
