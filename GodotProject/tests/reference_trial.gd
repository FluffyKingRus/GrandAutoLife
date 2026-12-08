extends Node3D
## Explicit local-only scene. Normal main never loads these assets.
const ROOT := "res://world/reference_local/"
@onready var world := $World
@onready var layer: Node3D = $TrialAssets
var count := 0
var triangles := 0
var errors := 0
var label: Label
var neutral := false
var colors: Dictionary = {}
var cached: Dictionary = {}

func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    var east := "--trial-east" in args
    var closeup := "--trial-close" in args
    world.set("_focus", Vector2(26, -10) if east else (Vector2(-54, -3) if closeup else Vector2(-46, 1)))
    world.set("_distance", 63.0 if east else (58.0 if closeup else 95.0))
    world.call("_apply_camera")
    # Use original geometry, only uniform scale and our own neutral colors.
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
    # Cars normalized to approx. 4.3–5 m, ground-aligned from original lower bound.
    _place("Vehicles/Car_Mercedes.glb",Vector3(-39,.12,-13),2.0,35,"#a44535",true)
    _place("Vehicles/Car_cadillac.glb",Vector3(-53,.06,5.1),1.85,-115,"#d4c2a2",true)
    _place("Vehicles/Car_electro_white.glb",Vector3(23,.06,-4.5),2.0,90,"#b7d5da",true)
    _place("Vehicles/Car_Mercedes.glb",Vector3(33,.06,-8),2.0,-90,"#405f83",true)
    # Existing street at z=-6.256; keep existing lane markings above the surface.
    _place("Roads/straight_test.glb", Vector3(30,.066,-6.256),1.0,0,"#69676b")
    var hud := CanvasLayer.new()
    add_child(hud)
    label = Label.new()
    label.position = Vector2(16, 12)
    label.add_theme_font_size_override("font_size", 22)
    label.add_theme_color_override("font_shadow_color",Color.BLACK)
    label.add_theme_constant_override("shadow_offset_x",2)
    label.add_theme_constant_override("shadow_offset_y",2)
    hud.add_child(label)
    var toggle := Button.new()
    toggle.text = "Before / after"
    toggle.position = Vector2(16,48)
    toggle.pressed.connect(_toggle)
    hud.add_child(toggle)
    var material := Button.new()
    material.text = "Clay / color"
    material.position = Vector2(160,48)
    material.pressed.connect(_materials)
    hud.add_child(material)
    if "--trial-before" in args:
        layer.visible = false
    _label()
    if errors != 0:
        push_error("REFERENCE_TRIAL missing assets: " + str(errors))
        if "--trial-check" in OS.get_cmdline_user_args():
            get_tree().quit(1)
    else:
        print("REFERENCE_TRIAL_READY instances=", count, " triangles=", triangles)
        if "--trial-check" in OS.get_cmdline_user_args():
            get_tree().quit(0)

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

func _label() -> void:
    label.text = "LOCAL MESH TRIAL  |  %d instances  |  %d triangles  |  %s" % [count,triangles,"ON" if layer.visible else "OFF"]
func _toggle() -> void:
    layer.visible = not layer.visible
    _label()
func _materials() -> void:
    neutral = not neutral
    for mesh in colors:
        (mesh.material_override as StandardMaterial3D).albedo_color = Color("#c5c6c6") if neutral else colors[mesh]
func _unhandled_key_input(event: InputEvent) -> void:
    if event.is_pressed() and event is InputEventKey and event.keycode == KEY_F:
        _toggle()
