extends RefCounted
const SurfaceShader = preload("res://world/materials/surface.gdshader")
const WaterShader = preload("res://world/materials/water.gdshader")

static func textured(color: Color,kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=SurfaceShader
	mat.set_shader_parameter("base_color",color)
	mat.set_shader_parameter("surface_kind",kind)
	mat.set_shader_parameter("meadow_color",Color("#63863a"))
	return mat

static func water() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=WaterShader
	return mat

static func lot(color: Color,center: Vector2,radii: Vector2,angle: float) -> ShaderMaterial:
	var mat:=textured(color,1)
	mat.set_shader_parameter("lot_center",center)
	mat.set_shader_parameter("lot_radii",radii)
	mat.set_shader_parameter("lot_angle",angle)
	return mat
