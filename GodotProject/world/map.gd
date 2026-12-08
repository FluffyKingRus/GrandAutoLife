extends Node3D
## Overview is a development camera. Future gameplay will restrict the eastern region.
@onready var camera: Camera3D = $MapCamera
var _dragging := false
var _focus := Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_distance := 0.0
const PITCH := deg_to_rad(55.0)
const COLLIDABLE := ["grass", "grass_high", "asphalt", "sidewalk", "curb", "rock_0", "rock_1", "rock_2"]

func _ready() -> void:
    for n in $MapGeometry.find_children("*", "MeshInstance3D", true, false):
        var instance := n as MeshInstance3D
        if String(instance.name) in COLLIDABLE and instance.mesh != null:
            instance.create_trimesh_collision()

func _move(delta: Vector2) -> void:
    var factor := camera.size / maxf(1.0, get_viewport().get_visible_rect().size.y)
    _focus -= Vector2(delta.x, delta.y / sin(PITCH)) * factor
    _focus.x = clampf(_focus.x, -100.0, 100.0)
    _focus.y = clampf(_focus.y, -85.0, 85.0)
    camera.position = Vector3(_focus.x, 147.4474, 103.2438 + _focus.y)

func _zoom(factor: float) -> void:
    camera.size = clampf(camera.size * factor, 24.0, 160.0)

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
