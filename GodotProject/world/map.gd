extends Node3D
## Overview is a development camera. Future gameplay will restrict the eastern region.
@onready var camera: Camera3D = $MapCamera
var _dragging := false
var _focus := Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_distance := 0.0
const PITCH := deg_to_rad(35.0)
const INITIAL_DISTANCE := 280.0
const MIN_DISTANCE := 28.0
const MAX_DISTANCE := 320.0
var _distance := INITIAL_DISTANCE
# Unlit blockout palette: reference geometry is evaluated without exposure or fog.
const BLOCKOUT_COLORS := {
    "grass": "#acc74a", "grass_high": "#b0c94c", "water": "#0595ba",
    "rock_0": "#c9995d", "rock_1": "#d4a36a", "rock_2": "#bc8b57",
    "sidewalk": "#e5bf97", "asphalt": "#665e5e", "curb": "#bb9c7d",
    "white": "#f4f1e8", "yellow": "#edc134"
}
const COLLIDABLE := ["grass", "grass_high", "asphalt", "sidewalk", "curb", "rock_0", "rock_1", "rock_2"]

func _ready() -> void:
    if OS.has_feature("web") or "--assets-preview" in OS.get_cmdline_user_args():
        _focus = Vector2(-51,4)
        _distance = 64.0
    _apply_camera()
    for n in $MapGeometry.find_children("*", "MeshInstance3D", true, false):
        var instance := n as MeshInstance3D
        var key := String(instance.name)
        if BLOCKOUT_COLORS.has(key):
            var mat := StandardMaterial3D.new()
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            mat.albedo_color = Color.html(BLOCKOUT_COLORS[key])
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
            instance.material_override = mat
        if key in COLLIDABLE and instance.mesh != null:
            instance.create_trimesh_collision()

func _apply_camera() -> void:
    camera.position = Vector3(_focus.x, 0.0, _focus.y) + camera.basis.z * _distance

func _move(delta: Vector2) -> void:
    # Screen-relative pan, projected onto the horizontal ground plane.
    var factor := 2.0 * _distance * tan(deg_to_rad(camera.fov) * 0.5) / maxf(1.0, get_viewport().get_visible_rect().size.y)
    var right := Vector2(camera.basis.x.x, camera.basis.x.z).normalized()
    var back := Vector2(camera.basis.z.x, camera.basis.z.z).normalized()
    _focus -= (right * delta.x + back * delta.y / sin(PITCH)) * factor
    _focus.x = clampf(_focus.x, -100.0, 100.0)
    _focus.y = clampf(_focus.y, -85.0, 85.0)
    _apply_camera()

func _zoom(factor: float) -> void:
    # Dolly zoom with fixed FOV and camera orientation; focus remains fixed.
    _distance = clampf(_distance * factor, MIN_DISTANCE, MAX_DISTANCE)
    _apply_camera()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_MIDDLE:
            _dragging = event.pressed
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom(0.87)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom(1.15)
    elif event is InputEventMouseMotion and _dragging and _touches.is_empty():
        _move(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed:
            _touches[event.index] = event.position
        else:
            _touches.erase(event.index)
        _pinch_distance = 0.0
    elif event is InputEventScreenDrag:
        _touches[event.index] = event.position
        if _touches.size() == 1:
            _move(event.relative)
        elif _touches.size() == 2:
            var points := _touches.values()
            var a: Vector2 = points[0]
            var b: Vector2 = points[1]
            var distance := a.distance_to(b)
            if _pinch_distance > 1.0 and distance > 1.0:
                _zoom(_pinch_distance / distance)
            _pinch_distance = distance
