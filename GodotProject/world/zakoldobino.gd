extends Node3D
# Reference-based spatial layout, not final approved art.
const CameraRig = preload("res://world/camera_rig.gd")
const Roads = preload("res://world/road_network.gd")
const Terrain = preload("res://world/coastal_terrain.gd")
const Layout = preload("res://world/map_layout.gd")
const Decor=preload("res://world/coastal_decor.gd")
const Roadside=preload("res://world/roadside_props.gd")
const Junkyard=preload("res://world/junkyard.gd")
var camera: Camera3D
var status: Label

func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#87b8d5")
	environment.fog_enabled=false
	environment.fog_light_color=Color("#91b3c9")
	environment.fog_density=0.0007
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#fff1da")
	environment.ambient_light_energy = 0.52
	var env := WorldEnvironment.new()
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-53, -32, 0)
	sun.light_color = Color("#fff4e3")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance=160.0
	sun.shadow_bias=0.07
	sun.shadow_normal_bias=1.1
	add_child(sun)
	var terrain := Terrain.new()
	terrain.name = "CoastalTerrain"
	add_child(terrain)
	terrain.build()
	var roads := Roads.new()
	roads.name = "RoadNetwork"
	add_child(roads)
	roads.build()
	for j in Layout.JUNCTIONS:
		if roads.distance_at(j) >= -2.0:
			push_error("Junction not connected: %s" % j)
			return
	var props:=Roadside.new()
	props.name="RoadsideProps"
	add_child(props)
	props.build(roads)
	if props.lamps<8 or props.fences<8 or props.poles<3 or props.signs<1:
		push_error("Roadside placement incomplete")
		return
	var yard:=Junkyard.new()
	yard.name="ZakoldobinoJunkyard"
	add_child(yard)
	yard.build(roads)
	if yard.panels<20 or yard.containers!=2 or yard.body_count!=2 or yard.tire_count<18 or yard.barrier_count!=2 or yard.gate_width<5.0:
		push_error("Junkyard level-one geometry incomplete")
		return
	var decor:=Decor.new()
	decor.name="EnvironmentDetails"
	add_child(decor)
	decor.build(roads,props.reserved)
	if decor.tree_count<25 or decor.stones.size()<20 or decor.plateaus.is_empty():
		push_error("Environment placement failed")
		return
	camera = Camera3D.new()
	camera.set_script(CameraRig)
	add_child(camera)
	camera.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	status = Label.new()
	status.position = Vector2(18, 20)
	status.add_theme_font_size_override("font_size", 21)
	status.add_theme_color_override("font_color", Color.WHITE)
	status.add_theme_color_override("font_shadow_color", Color("#203642"))
	status.add_theme_constant_override("shadow_offset_x", 2)
	status.add_theme_constant_override("shadow_offset_y", 2)
	ui.add_child(status)
	var center := Button.new()
	center.text = "Center"
	center.position = Vector2(18, 82)
	center.pressed.connect(func(): camera.call("reset_view"))
	ui.add_child(center)
	print("GAL_DAYLIGHT_READY fog=false ambient=0.52 sun=0.88")
	print("GAL_GODOT_BUILD_008_READY")

func _process(_delta: float) -> void:
	if is_instance_valid(status):
		status.text = "GrandAutoLife | Godot 008\nFPS %d" % Engine.get_frames_per_second()

