extends Node3D
const Layout = preload("res://world/map_layout.gd")
const Surfaces=preload("res://world/surface_materials.gd")
const Mountains=preload("res://world/mountain_materials.gd")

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
	var terrace:=mesh("Continuous coastal terrace",ground,Color("#b28a60"))
	terrace.material_override=Surfaces.textured(Color("#c49b71"),5)
	terrace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	# Denser, angular ridges with valleys and snow determined by height and slope.
	for band in range(3):
		var ridge := PackedVector3Array()
		for x in range(-240,240,3):
			for z in range(-30,30,3):
				var a: Vector3=mountain(x,z,band)
				var b: Vector3=mountain(x+3,z,band)
				var c: Vector3=mountain(x+3,z+3,band)
				var d: Vector3=mountain(x,z+3,band)
				quad(ridge,a,b,c,d)
		var ridge_node:=mesh("Distant ridge "+str(band),ridge,Color.WHITE)
		ridge_node.material_override=Mountains.material(band)
		ridge_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("GAL_MOUNTAINS_READY detail=512 ridges=3")

func lot_edge(center: Vector2,radii: Vector2,rotation: float,a: float) -> Vector2:
	var x: float=cos(a)
	var z: float=sin(a)
	var p:=Vector2(signf(x)*pow(absf(x),2.0/3.1),signf(z)*pow(absf(z),2.0/3.1))
	return center+(p*radii*1.06).rotated(rotation)

func mountain(x: float,z: float,band: int) -> Vector3:
	var peak: float=0.24+0.76*pow(absf(sin(x*0.047+float(band)*0.9)),2.8)
	peak+=0.15*pow(absf(cos(x*0.127+z*0.071)),3.0)
	var profile: float=maxf(0.0,1.0-absf(z+6.0*sin(x*0.045))/30.0)
	var erosion: float=sin(x*0.23+z*0.19)*sin(x*0.17-z*0.25)*3.0
	var h: float=pow(profile,1.45)*(21.0+float(band)*21.0)*peak+erosion*profile
	return Vector3(x,h-0.2,-153.0-float(band)*44.0+z)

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

