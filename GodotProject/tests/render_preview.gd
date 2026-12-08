extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var scene:=load("res://world/zakoldobino.tscn") as PackedScene
	var world:=scene.instantiate()
	root.add_child(world)
	current_scene=world
	await process_frame
	await process_frame
	var cam:=world.get("camera") as Camera3D
	if cam==null:
		push_error("Missing runtime camera")
		quit(1)
		return
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Missing preview output folder")
		quit(1)
		return
	var folder: String=args[0]
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(folder.path_join("01-overview.png"))!=OK:
		push_error("Could not save rendered overview")
		quit(1)
		return
	cam.set("focus",Vector3(-55,0,-12))
	cam.set("zoom",0.30)
	cam.call("update_view")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	img=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(folder.path_join("02-junkyard.png"))!=OK:
		push_error("Could not save rendered junkyard")
		quit(1)
		return
	print("GAL_RENDER_PREVIEW_OK")
	quit(0)
