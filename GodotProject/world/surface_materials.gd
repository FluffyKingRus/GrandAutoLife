extends RefCounted
const SurfaceShader = preload("res://world/materials/surface.gdshader")
const WaterShader = preload("res://world/materials/water.gdshader")

static func textured(color: Color,kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=SurfaceShader
	mat.set_shader_parameter("base_color",color)
	mat.set_shader_parameter("surface_kind",kind)
	return mat

static func water() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=WaterShader
	return mat
