extends RefCounted
const ShaderAsset=preload("res://world/materials/mountain.gdshader")
const ROCK=preload("res://assets/textures/coast/sandstone.jpg")
static var detail: ImageTexture

static func relief_texture() -> ImageTexture:
	if detail==null:
		var noise:=FastNoiseLite.new()
		noise.seed=72219
		noise.frequency=0.024
		noise.fractal_octaves=5
		var img: Image=noise.get_seamless_image(512,512)
		img.generate_mipmaps()
		detail=ImageTexture.create_from_image(img)
	return detail

static func material(band: int) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=ShaderAsset
	var lows: Array[Color]=[Color("#688e48"),Color("#588a9b"),Color("#6594bd")]
	var highs: Array[Color]=[Color("#c79d75"),Color("#8d9fb5"),Color("#9eb6ce")]
	mat.set_shader_parameter("rock_map",ROCK)
	mat.set_shader_parameter("relief_map",relief_texture())
	mat.set_shader_parameter("low_color",lows[band])
	mat.set_shader_parameter("high_color",highs[band])
	mat.set_shader_parameter("snow_line",65.0 if band==0 else 27.0+float(band)*7.0)
	mat.set_shader_parameter("haze",0.03+float(band)*0.08)
	return mat
