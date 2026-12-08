extends Node3D
## Optional development-only reference geometry. Never used in the public Web build.
const ROOT := "res://world/reference_local/"
var enabled := false
var count := 0
var triangles := 0
var errors := 0
var colors: Dictionary = {}
var cached: Dictionary = {}
@onready var layer: Node3D = self

func _ready() -> void:
    if OS.has_feature("web") or not OS.has_feature("editor"):
        return
    if get_parent().get_parent() != get_tree().root:
        return
    if not ResourceLoader.exists(ROOT+"Buildings/Car_Service.glb"):
        return
    enabled = true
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
    var resource: PackedScene = cached.get(file) as PackedScene
    if resource == null:
        var path := ROOT+file
        if not ResourceLoader.exists(path):
            errors += 1
            return
        resource = load(path) as PackedScene
        if resource == null:
            errors += 1
            return
        cached[file] = resource
    var item := resource.instantiate() as Node3D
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

