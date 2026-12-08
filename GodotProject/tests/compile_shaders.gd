extends SceneTree

func _initialize() -> void:
	for path in ["res://world/materials/surface.gdshader","res://world/materials/water.gdshader","res://world/materials/mountain.gdshader","res://world/materials/chain_link.gdshader","res://world/materials/yard_soil.gdshader"]:
		var shader:=load(path) as Shader
		if shader==null:
			push_error("Missing shader "+path)
			quit(1)
			return
		shader.get_shader_uniform_list()
	for name in ["asphalt","paving","dirt","grass","sandstone","water","wood","rust"]:
		var tex:=load("res://assets/textures/coast/"+name+".jpg") as Texture2D
		if tex==null or tex.get_width()!=96 or tex.get_height()!=96:
			push_error("Missing or invalid reference texture "+name)
			quit(1)
			return
	print("GAL_TEXTURES_OK count=8")
	var cloud:=load("res://assets/textures/sky/cloud.svg") as Texture2D
	if cloud==null or cloud.get_width()!=1024 or cloud.get_height()!=512:
		push_error("Cloud texture missing or wrong dimensions")
		quit(1)
		return
	print("GAL_SKY_TEXTURE_OK")
	print("GAL_SHADER_CHECK_OK")
	quit(0)
