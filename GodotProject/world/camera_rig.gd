extends Camera3D
const HOME := Vector3(0,0,6)
var focus := HOME
var zoom: float = 1.0
var touches: Dictionary = {}
var mouse_drag := false

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	far = 500.0
	get_viewport().size_changed.connect(update_view)
	update_view()

func update_view() -> void:
	var rect := get_viewport().get_visible_rect()
	var aspect := rect.size.x / maxf(rect.size.y,1.0)
	var width: float = 142.0 if aspect >= 1.0 else 92.0
	size = maxf(70.0, width/aspect) * zoom
	position = focus + Vector3(19, 88, 105)
	look_at(focus)

func reset_view() -> void:
	focus = HOME
	zoom = 1.0
	update_view()

func pan(delta: Vector2) -> void:
	var ratio := size / maxf(get_viewport().get_visible_rect().size.y,1.0)
	var right := global_transform.basis.x
	var forward := -global_transform.basis.z
	forward.y = 0.0
	focus -= right * delta.x * ratio
	focus += forward.normalized() * delta.y * ratio
	focus.x = clampf(focus.x,-75,75)
	focus.z = clampf(focus.z,-55,40)
	update_view()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if not touches.has(event.index):
			return
		if touches.size() == 2:
			var old_points: Array = touches.values()
			var old_distance: float = old_points[0].distance_to(old_points[1])
			touches[event.index] = event.position
			var new_points: Array = touches.values()
			var new_distance: float = new_points[0].distance_to(new_points[1])
			if new_distance > 2.0:
				zoom = clampf(zoom * old_distance / new_distance,0.55,1.25)
				update_view()
		else:
			touches[event.index] = event.position
			pan(event.relative)
	elif event is InputEventMouseButton and touches.is_empty():
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 0.9,0.55,1.25)
			update_view()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom / 0.9,0.55,1.25)
			update_view()
	elif event is InputEventMouseMotion and mouse_drag and touches.is_empty():
		pan(event.relative)
