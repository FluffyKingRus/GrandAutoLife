extends Node3D
## Overview is a development camera. Future gameplay will restrict the eastern region.
@onready var camera: Camera3D = $MapCamera
var _dragging := false
var _rotating := false
const INITIAL_YAW := deg_to_rad(35.0)
var _yaw := INITIAL_YAW
var _display_yaw := INITIAL_YAW
var _pinch_angle := 0.0
var _compass: Button
var _focus := Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_distance := 0.0
const PITCH := deg_to_rad(35.0)
const INITIAL_DISTANCE := 280.0
const MIN_DISTANCE := 28.0
const MAX_DISTANCE := 320.0
var _distance := INITIAL_DISTANCE
var _display_focus := Vector2.ZERO
var _display_distance := INITIAL_DISTANCE
const CAMERA_RESPONSE := 19.0
var _pinch_center := Vector2.ZERO
# Unlit blockout palette: reference geometry is evaluated without exposure or fog.
const BLOCKOUT_COLORS := {
    "extension_asphalt": "#665e5e", "extension_shoulder": "#b6ad91", "extension_mark": "#edc134",
    "shore_foam": "#b9e8e4", "tunnel_dark": "#252f30", "tunnel_lining": "#555e59",
    "rock_0": "#c9995d", "rock_1": "#d4a36a", "rock_2": "#bc8b57",
    "sidewalk": "#e5bf97", "asphalt": "#665e5e", "curb": "#bb9c7d",
    "white": "#f4f1e8", "yellow": "#edc134"
}
const COLLIDABLE := ["grass", "asphalt", "sidewalk", "curb", "rock_0", "rock_1", "rock_2", "extension_asphalt"]
const LAND_SHADER = preload("res://world/environment/land.gdshader")
const SEA_SHADER = preload("res://world/environment/sea.gdshader")

func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    if OS.has_feature("web") or "--assets-preview" in args or "--coast-view" in args:
        _focus = Vector2(-51,4)
        _distance = 64.0
    if "--market-wash-view" in args:
        _focus = Vector2(-51,16)
        _distance = 83.0
    if "--wide-view" in args:
        _focus = Vector2.ZERO
        _distance = MAX_DISTANCE
    elif "--west-view" in args:
        _focus = Vector2(-100,-60)
        _distance = MAX_DISTANCE
    elif "--east-view" in args:
        _focus = Vector2(100,-60)
        _distance = MAX_DISTANCE
    elif "--mountain-view" in args:
        _focus = Vector2(-34,-83)
        _distance = 110.0
    elif "--shore-close" in args:
        _focus = Vector2(-53,30)
        _distance = MIN_DISTANCE
    for arg in args:
        if arg.begins_with("--yaw="):
            _yaw = deg_to_rad(float(arg.trim_prefix("--yaw=")))
    _make_compass()
    _apply_camera()
    for n in $MapGeometry.find_children("*", "MeshInstance3D", true, false):
        var instance := n as MeshInstance3D
        var key := String(instance.name)
        if key in ["grass","water","tunnel_hills"]:
            var material := ShaderMaterial.new()
            material.shader = SEA_SHADER if key == "water" else LAND_SHADER
            instance.material_override = material
        elif BLOCKOUT_COLORS.has(key):
            var mat := StandardMaterial3D.new()
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            mat.albedo_color = Color.html(BLOCKOUT_COLORS[key])
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
            instance.material_override = mat
        if key in COLLIDABLE and instance.mesh != null:
            instance.create_trimesh_collision()
    if $MapGeometry.find_child("tunnel_masonry",true,false) != null:
        print("MAINLAND_READY coast=1 exits=2")

func _apply_camera() -> void:
    # Immediate sync reserved for initial framing, previews and teleports.
    _display_focus = _focus
    _display_distance = _distance
    _display_yaw = _yaw
    _draw_camera()

func _draw_camera() -> void:
    camera.rotation = Vector3(-PITCH,_display_yaw,0.0)
    if is_instance_valid(_compass):
        _compass.text = "N " + str(int(round(rad_to_deg(fposmod(_display_yaw,TAU)))) % 360) + "°  ↺"
        _compass.tooltip_text = "Вернуть исходный ракурс"
    camera.position = Vector3(_display_focus.x, 0.0, _display_focus.y) + camera.basis.z * _display_distance

func _process(delta: float) -> void:
    _smooth_camera(delta)

func _smooth_camera(delta: float) -> void:
    var weight := 1.0 - exp(-CAMERA_RESPONSE * maxf(delta,0.0))
    _display_focus = _display_focus.lerp(_focus,weight)
    _display_distance = lerpf(_display_distance,_distance,weight)
    _display_yaw = lerp_angle(_display_yaw,_yaw,weight)
    _draw_camera()

func _move(delta: Vector2) -> void:
    # Screen-relative pan, projected onto the horizontal ground plane.
    var factor := 2.0 * _distance * tan(deg_to_rad(camera.fov) * 0.5) / maxf(1.0, get_viewport().get_visible_rect().size.y)
    var right := Vector2(camera.basis.x.x, camera.basis.x.z).normalized()
    var back := Vector2(camera.basis.z.x, camera.basis.z.z).normalized()
    _focus -= (right * delta.x + back * delta.y / sin(PITCH)) * factor
    _focus.x = clampf(_focus.x, -100.0, 100.0)
    _focus.y = clampf(_focus.y, -85.0, 85.0)

func _zoom(factor: float) -> void:
    # Dolly zoom with fixed FOV and camera orientation; focus remains fixed.
    _distance = clampf(_distance * factor, MIN_DISTANCE, MAX_DISTANCE)

func _orbit(delta: float) -> void:
    _yaw = wrapf(_yaw+delta,-PI,PI)

func _reset_yaw() -> void:
    _yaw = INITIAL_YAW
    _dragging = false
    _rotating = false

func _make_compass() -> void:
    var hud := CanvasLayer.new()
    hud.name = "CameraHUD"
    add_child(hud)
    _compass = Button.new()
    _compass.name = "Compass"
    _compass.focus_mode = Control.FOCUS_NONE
    _compass.add_theme_font_size_override("font_size",32)
    _compass.pressed.connect(_reset_yaw)
    hud.add_child(_compass)
    _compass.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    _compass.offset_left = -192
    _compass.offset_right = -20
    _compass.offset_top = 20
    _compass.offset_bottom = 104

func _sync_pinch() -> void:
    _pinch_distance = 0.0
    if _touches.size()==2:
        var pair := _touches.values()
        var a: Vector2 = pair[0]
        var b: Vector2 = pair[1]
        _pinch_distance = a.distance_to(b)
        _pinch_angle = (b-a).angle()
        _pinch_center = (a+b)*.5

func _input(event: InputEvent) -> void:
    # Releases over GUI must also clear tracked world gestures.
    if event is InputEventScreenTouch and not event.pressed and _touches.has(event.index):
        _touches.erase(event.index)
        _sync_pinch()
    elif event is InputEventMouseButton and not event.pressed:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            _rotating=false
        elif event.button_index==MOUSE_BUTTON_LEFT or event.button_index==MOUSE_BUTTON_MIDDLE:
            _dragging=false

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_Q:
            _orbit(deg_to_rad(-30.0))
        elif event.keycode==KEY_E:
            _orbit(deg_to_rad(30.0))
        elif event.keycode==KEY_R:
            _reset_yaw()
        return
    if event is InputEventMouseButton:
        if not _touches.is_empty():
            return
        if event.button_index == MOUSE_BUTTON_RIGHT:
            _rotating = event.pressed
        elif event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_MIDDLE:
            _dragging = event.pressed
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom(0.87)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom(1.15)
    elif event is InputEventMouseMotion and _touches.is_empty():
        if _rotating:
            _orbit(-event.relative.x*.006)
        elif _dragging:
            _move(event.relative)
    elif event is InputEventScreenTouch:
        _dragging = false
        if event.pressed:
            _touches[event.index] = event.position
        else:
            _touches.erase(event.index)
        _rotating = false
        _sync_pinch()
    elif event is InputEventScreenDrag:
        if not _touches.has(event.index):
            return
        var previous: Vector2 = _touches[event.index]
        _touches[event.index] = event.position
        if _touches.size() == 1:
            _move(event.position-previous)
        elif _touches.size() == 2:
            var points := _touches.values()
            var a: Vector2 = points[0]
            var b: Vector2 = points[1]
            var distance := a.distance_to(b)
            if _pinch_distance > 1.0 and distance > 1.0:
                _zoom(_pinch_distance / distance)
            var angle := (b-a).angle()
            if _pinch_distance>1.0 and distance>1.0:
                _orbit(-wrapf(angle-_pinch_angle,-PI,PI))
            _pinch_angle=angle
            var center := (a+b)*.5
            _move(center-_pinch_center)
            _pinch_center = center
            _pinch_distance = distance
