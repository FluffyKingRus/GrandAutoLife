extends Camera3D
const HOME := Vector3(0,0,6)
const MIN_ZOOM: float = 0.55/3.0
const MAX_ZOOM: float = 1.25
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

func clamp_focus() -> void:
	focus.x = clampf(focus.x,-75,75)
	focus.z = clampf(focus.z,-55,40)

func ground_point(screen: Vector2) -> Vector3:
	var origin:=project_ray_origin(screen)
	var direction:=project_ray_normal(screen)
	if absf(direction.y)<0.00001:
		return focus
	return origin+direction*(-origin.y/direction.y)

func zoom_at(value: float,before_screen: Vector2,after_screen: Vector2) -> void:
	var before:=ground_point(before_screen)
	zoom=clampf(value,MIN_ZOOM,MAX_ZOOM)
	update_view()
	var after:=ground_point(after_screen)
	focus+=before-after
	focus.y=0.0
	clamp_focus()
	update_view()

func pan_at(before: Vector2,after: Vector2) -> void:
	focus+=ground_point(before)-ground_point(after)
	focus.y=0.0
	clamp_focus()
	update_view()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		mouse_drag=false
		if event.pressed:
			touches[event.index] = event.position
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if not touches.has(event.index):
			return
		if touches.size() == 2:
			var old_points: Array = touches.values()
			var a: Vector2=old_points[0]
			var b: Vector2=old_points[1]
			var old_distance: float=a.distance_to(b)
			var old_center: Vector2=(a+b)*0.5
			touches[event.index] = event.position
			var new_points: Array = touches.values()
			a=new_points[0]
			b=new_points[1]
			var new_distance: float=a.distance_to(b)
			if old_distance>2.0 and new_distance>2.0:
				zoom_at(zoom*old_distance/new_distance,old_center,(a+b)*0.5)
		elif touches.size()==1:
			var before: Vector2=touches[event.index]
			touches[event.index]=event.position
			pan_at(before,event.position)
		else:
			touches[event.index]=event.position
	elif event is InputEventMouseButton and touches.is_empty():
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(zoom*0.9,event.position,event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(zoom/0.9,event.position,event.position)
	elif event is InputEventMouseMotion and mouse_drag and touches.is_empty():
		pan_at(event.position-event.relative,event.position)
