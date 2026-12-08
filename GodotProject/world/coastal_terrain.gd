extends Node3D
const Layout = preload("res://world/map_layout.gd")
const Surfaces=preload("res://world/surface_materials.gd")

func build() -> void:
	var grass := PackedVector3Array()
	var cliff := PackedVector3Array()
	for x in range(-180,180,3):
		for z in range(-145,64,3):
			var a := Vector3(x,Layout.height_at(x,z),z)
			var b := Vector3(x+3,Layout.height_at(x+3,z),z)
			var c := Vector3(x+3,Layout.height_at(x+3,z+3),z+3)
			var d := Vector3(x,Layout.height_at(x,z+3),z+3)
			if float(z)>Layout.shore(x)-6.0:
				quad(cliff,a,b,c,d)
			else:
				quad(grass,a,b,c,d)
	mesh("Terrace grass",grass,Color("#83ad4c")).material_override=Surfaces.textured(Color("#83ad4c"),0)
	mesh("Sandstone coast",cliff,Color("#c69a6a")).material_override=Surfaces.textured(Color("#d0a073"),2)
	var ocean := PackedVector3Array()
	quad(ocean,Vector3(-350,-6.0,-160),Vector3(350,-6.0,-160),Vector3(350,-6.0,300),Vector3(-350,-6.0,300))
	var sea: MeshInstance3D=mesh("Ocean",ocean,Color("#258ba8"))
	sea.material_override=Surfaces.water()
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for lot in Layout.lots():
		var center: Vector2=lot["center"]
		var radii: Vector2=lot["radii"]
		var rotation: float=lot["rotation"]
		var v := PackedVector3Array()
		for i in range(48):
			var a: float=TAU*float(i)/48.0
			var b: float=TAU*float(i+1)/48.0
			var p: Vector2=center+Vector2(cos(a)*radii.x,sin(a)*radii.y).rotated(rotation)
			var q: Vector2=center+Vector2(cos(b)*radii.x,sin(b)*radii.y).rotated(rotation)
			v.append_array(PackedVector3Array([Vector3(center.x,0.012,center.y),Vector3(p.x,0.012,p.y),Vector3(q.x,0.012,q.y)]))
		mesh(lot["id"],v,Color("#c9aa72")).material_override=Surfaces.textured(Color("#d5b87f"),1)
	# Distant hills sit north of the playable road corridor; no road is buried.
	for band in range(3):
		var ridge := PackedVector3Array()
		for x in range(-210,210,5):
			for z in range(-22,22,4):
				var a: Vector3=mountain(x,z,band)
				var b: Vector3=mountain(x+5,z,band)
				var c: Vector3=mountain(x+5,z+4,band)
				var d: Vector3=mountain(x,z+4,band)
				quad(ridge,a,b,c,d)
		var colors: Array[Color]=[Color("#849b67"),Color("#829d9b"),Color("#9db2c5")]
		mesh("Distant ridge "+str(band),ridge,colors[band])

func mountain(x: float,z: float,band: int) -> Vector3:
	var h: float=exp(-pow(z/13.0,2.0))*(19.0+band*12.0)*(0.72+0.24*sin(x*0.035+band)+0.13*cos(x*0.094)+0.08*sin(x*0.21+band))
	return Vector3(x,h-0.2,-148.0-float(band)*35.0+z)

func quad(out: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	out.append_array(PackedVector3Array([a,b,c,a,c,d]))

func mesh(label: String,vertices: PackedVector3Array,color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices:
		st.add_vertex(v)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.95
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	instance.material_override=mat
	add_child(instance)
	return instance

