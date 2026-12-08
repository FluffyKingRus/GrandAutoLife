extends RefCounted
const SurfaceShader = preload("res://world/materials/surface.gdshader")
const WaterShader = preload("res://world/materials/water.gdshader")
const GRASS_MAP = preload("res://assets/textures/coast/grass.jpg")
const DIRT_MAP = preload("res://assets/textures/coast/dirt.jpg")
const SANDSTONE_MAP = preload("res://assets/textures/coast/sandstone.jpg")
const ASPHALT_MAP = preload("res://assets/textures/coast/asphalt.jpg")
const PAVING_MAP = preload("res://assets/textures/coast/paving.jpg")
const WATER_MAP = preload("res://assets/textures/coast/water.jpg")

static func textured(color: Color,kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=SurfaceShader
	mat.set_shader_parameter("base_color",color)
	mat.set_shader_parameter("surface_kind",kind)
	mat.set_shader_parameter("meadow_color",Color("#63863a"))
	mat.set_shader_parameter("grass_map",GRASS_MAP)
	mat.set_shader_parameter("dirt_map",DIRT_MAP)
	mat.set_shader_parameter("stone_map",SANDSTONE_MAP)
	mat.set_shader_parameter("asphalt_map",ASPHALT_MAP)
	mat.set_shader_parameter("paving_map",PAVING_MAP)
	return mat

static func water() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=WaterShader
	mat.set_shader_parameter("water_map",WATER_MAP)
	return mat

static func lot(color: Color,center: Vector2,radii: Vector2,angle: float) -> ShaderMaterial:
	var mat:=textured(color,1)
	mat.set_shader_parameter("lot_center",center)
	mat.set_shader_parameter("lot_radii",radii)
	mat.set_shader_parameter("lot_angle",angle)
	return mat
