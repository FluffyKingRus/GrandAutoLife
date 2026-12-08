extends SceneTree
const Rig=preload("res://world/camera_rig.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var camera:=Rig.new()
	root.add_child(camera)
	camera.make_current()
	var center: Vector2=root.get_visible_rect().size*0.5
	var old_min: float=camera.size*0.55
	camera.zoom_at(0.001,center,center)
	if not is_equal_approx(camera.size*3.0,old_min):
		push_error("Camera minimum is not 3x closer than Build 005")
		quit(1)
		return
	camera.reset_view()
	var anchor: Vector2=center+Vector2(30,40)
	var before: Vector3=camera.ground_point(anchor)
	camera.zoom_at(0.5,anchor,anchor)
	if before.distance_to(camera.ground_point(anchor))>0.01:
		push_error("Pinch anchor moved unexpectedly")
		quit(1)
		return
	camera.zoom_at(99.0,center,center)
	if not is_equal_approx(camera.zoom,1.25):
		push_error("Maximum zoom-out changed")
		quit(1)
		return
	camera.reset_view()
	if not is_equal_approx(camera.zoom,1.0) or camera.focus!=camera.HOME:
		push_error("Camera reset failed")
		quit(1)
		return
	print("GAL_CAMERA_3X_OK")
	quit(0)
