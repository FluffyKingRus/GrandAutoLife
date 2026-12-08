extends Node3D
const Layout = preload("res://world/map_layout.gd")
const Surfaces=preload("res://world/surface_materials.gd")

func build() -> void:
	var ground := PackedVector3Array()
	# One continuous surface: avoid stair-step boundaries between grass and stone.
	for x in range(-288,288,3):
		for z in range(-282,72,3):
			var a := Vector3(x,Layout.height_at(x,z),z)
			var b := Vector3(x+3,Layout.height_at(x+3,z),z)
			var c := Vector3(x+3,Layout.height_at(x+3,z+3),z+3)
			var d := Vector3(x,Layout.height_at(x,z+3),z+3)
			quad(ground,a,b,c,d)
	mesh("Continuous coastal terrace",ground,Color("#b28a60")).material_override=Surfaces.textured(Color("#b28a60"),5)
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
			var p: Vector2=lot_edge(center,radii,rotation,a)
			var q: Vector2=lot_edge(center,radii,rotation,b)
			v.append_array(PackedVector3Array([Vector3(center.x,0.012,center.y),Vector3(p.x,0.012,p.y),Vector3(q.x,0.012,q.y)]))
		mesh(lot["id"],v,Color("#bda06b")).material_override=Surfaces.lot(Color("#bda06b"),center,radii,rotation)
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
		var colors: Array[Color]=[Color("#59784f"),Color("#617f89"),Color("#758ea5")]
		var ridge_node:=mesh("Distant ridge "+str(band),ridge,colors[band])
		ridge_node.material_override=Surfaces.textured(colors[band],6 if band>0 else 0)

func lot_edge(center: Vector2,radii: Vector2,rotation: float,a: float) -> Vector2:
	var x: float=cos(a)
	var z: float=sin(a)
	var p:=Vector2(signf(x)*pow(absf(x),2.0/3.1),signf(z)*pow(absf(z),2.0/3.1))
	return center+(p*radii*1.06).rotated(rotation)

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

