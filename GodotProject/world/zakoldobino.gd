extends Node3D
# First spatial prototype, not final approved art.
const CameraRig = preload("res://world/camera_rig.gd")
var camera: Camera3D
var status: Label
var surf: MeshInstance3D
var time: float = 0.0

func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#a6cfe1")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e1eaf2")
	environment.ambient_light_energy = 0.65
	var env := WorldEnvironment.new()
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("#fff1d2")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	build_coast()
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
	print("GAL_GODOT_BUILD_001_READY")

func _process(delta: float) -> void:
	time += delta
	if is_instance_valid(surf):
		surf.position.z = sin(time * 0.8) * 0.7
	if is_instance_valid(status):
		status.text = "GrandAutoLife | Godot 001\nFPS %d" % Engine.get_frames_per_second()

func material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func box_at(p: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	node.mesh = shape
	node.material_override = material(color)
	node.position = p
	add_child(node)
	return node

func coast(x: float) -> float:
	return 17.0 + 2.4 * sin(x * 0.08) + 1.0 * sin(x * 0.17)

func land_height(x: float, z: float) -> float:
	var inland := coast(x) - z
	if inland < 0:
		return -0.5
	if inland < 5:
		return lerpf(-0.5, 0.0, smoothstep(0.0, 5.0, inland))
	if z < -20:
		var factor := smoothstep(-20.0, -55.0, z)
		return factor * (8.0 + 4.0 * sin(x * 0.09) + 2.0 * cos(x * 0.15 + z * 0.1))
	return 0.0

func surface(vertices: PackedVector3Array, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices:
		st.add_vertex(v)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material(color)
	add_child(node)
	return node

func quad(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	out.append_array(PackedVector3Array([a, b, c, a, c, d]))

func build_coast() -> void:
	var ground := PackedVector3Array()
	var beach := PackedVector3Array()
	for x in range(-80, 80, 2):
		for z in range(-65, 24, 2):
			var a := Vector3(x, land_height(x, z), z)
			var b := Vector3(x+2, land_height(x+2, z), z)
			var c := Vector3(x+2, land_height(x+2, z+2), z+2)
			var d := Vector3(x, land_height(x, z+2), z+2)
			if z > coast(x) - 5.0:
				quad(beach, a, b, c, d)
			else:
				quad(ground, a, b, c, d)
	surface(ground, Color("#719f49"))
	surface(beach, Color("#e0c58b"))
	box_at(Vector3(0,-0.65,40), Vector3(300,0.3,100), Color("#399cb2"))
	var line := PackedVector3Array()
	for x in range(-80,80,2):
		quad(line,Vector3(x,-0.46,coast(x)+1),Vector3(x+2,-0.46,coast(x+2)+1),Vector3(x+2,-0.46,coast(x+2)+1.4),Vector3(x,-0.46,coast(x)+1.4))
	surf = surface(line,Color("#d3f0e9"))
	var route := Curve3D.new()
	route.bake_interval = 0.5
	for point in [Vector3(-75,0,-1),Vector3(-32,0,-5),Vector3(-8,0,2),Vector3(24,0,-2),Vector3(75,0,-7)]:
		route.add_point(point,Vector3(-8,0,0),Vector3(8,0,0))
	var points := route.get_baked_points()
	strip(points,-4.5,4.5,0.055,Color("#62666b"))
	strip(points,-5.7,-4.5,0.075,Color("#d7c6a9"))
	strip(points,4.5,5.7,0.075,Color("#d7c6a9"))
	strip(points,-4.27,-4.17,0.065,Color("#f4eedc"))
	strip(points,4.17,4.27,0.065,Color("#f4eedc"))
	for i in range(0,points.size()-5,10):
		strip(points.slice(i,i+5),-0.065,0.065,0.07,Color("#f4eedc"))

func strip(points: PackedVector3Array, left: float, right: float, y: float, color: Color) -> void:
	var vertices := PackedVector3Array()
	for i in range(points.size()-1):
		var a := points[i]
		var b := points[i+1]
		var n1 := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized().cross(Vector3.UP)
		var n2 := (points[mini(i+2,points.size()-1)]-points[i]).normalized().cross(Vector3.UP)
		a.y = y
		b.y = y
		quad(vertices,a+n1*left,b+n2*left,b+n2*right,a+n1*right)
	if not vertices.is_empty():
		surface(vertices,color)
