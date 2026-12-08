extends SceneTree

func _initialize() -> void:
	for path in ["res://world/materials/surface.gdshader","res://world/materials/water.gdshader"]:
		var shader:=load(path) as Shader
		if shader==null:
			push_error("Missing shader "+path)
			quit(1)
			return
		shader.get_shader_uniform_list()
	print("GAL_SHADER_CHECK_OK")
	quit(0)
