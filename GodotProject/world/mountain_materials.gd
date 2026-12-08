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
	var lows: Array[Color]=[Color("#56734a"),Color("#56787f"),Color("#647c94")]
	var highs: Array[Color]=[Color("#a08b77"),Color("#788c99"),Color("#879baa")]
	mat.set_shader_parameter("rock_map",ROCK)
	mat.set_shader_parameter("relief_map",relief_texture())
	mat.set_shader_parameter("low_color",lows[band])
	mat.set_shader_parameter("high_color",highs[band])
	mat.set_shader_parameter("snow_line",62.0 if band==0 else 34.0+float(band)*6.0)
	mat.set_shader_parameter("haze",0.10+float(band)*0.13)
	return mat
