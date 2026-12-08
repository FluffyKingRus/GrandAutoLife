extends Node3D
const Layout = preload("res://world/map_layout.gd")
const Surfaces=preload("res://world/surface_materials.gd")
# Rasterized signed-distance union of all centerlines, then clip each triangle
# exactly at material boundaries. No stacked circular junction patches.
const STEP: float = 0.75
const ORIGIN := Vector2(-168,-120)
const NX: int = 449
const NZ: int = 233
var field := PackedFloat32Array()
var routes: Array[Dictionary] = []

func build() -> void:
	field.resize(NX*NZ)
	field.fill(1000.0)
	routes = Layout.routes()
	for route in routes:
		var points: PackedVector2Array = Layout.sample(route["points"])
		route["sampled"] = points
		var half_width: float = route["half"]
		for i in range(points.size()-1):
			raster_segment(points[i],points[i+1],half_width)
	var pavement := PackedVector3Array()
	var curb := PackedVector3Array()
	var walk := PackedVector3Array()
	for z in range(NZ-1):
		for x in range(NX-1):
			var i: int = z*NX+x
			var da: float = field[i]
			var db: float = field[i+1]
			var dc: float = field[i+NX+1]
			var dd: float = field[i+NX]
			if minf(minf(da,db),minf(dc,dd))>1.55:
				continue
			var p: Vector2 = ORIGIN+Vector2(x,z)*STEP
			var a := Vector3(p.x,p.y,da)
			var b := Vector3(p.x+STEP,p.y,db)
			var c := Vector3(p.x+STEP,p.y+STEP,dc)
			var d := Vector3(p.x,p.y+STEP,dd)
			for tri in [PackedVector3Array([a,b,c]),PackedVector3Array([a,c,d])]:
				var inner: PackedVector3Array = clip(tri,0.0,true)
				var outer: PackedVector3Array = clip(tri,0.0,false)
				emit_polygon(pavement,inner,0.045)
				emit_polygon(curb,clip(outer,0.22,true),0.14)
				emit_polygon(walk,clip(clip(outer,0.22,false),1.55,true),0.12)
	add_surface("Connected asphalt",pavement,Color("#646568"))
	add_surface("Continuous curb",curb,Color("#c6baa5"))
	add_surface("Continuous sidewalk",walk,Color("#c6b79c"))
	build_markings()
	print("GAL_ROADS_READY routes=%d asphalt_triangles=%d sidewalk_triangles=%d" % [routes.size(),pavement.size()/3,walk.size()/3])

func raster_segment(a: Vector2,b: Vector2,half_width: float) -> void:
	var pad: float = half_width+3.0
	var lo: Vector2 = (Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2.ONE*pad-ORIGIN)/STEP
	var hi: Vector2 = (Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2.ONE*pad-ORIGIN)/STEP
	var ab: Vector2 = b-a
	var denom: float = ab.length_squared()
	if denom<0.00001:
		return
	for z in range(maxi(0,floori(lo.y)),mini(NZ-1,ceili(hi.y))+1):
		for x in range(maxi(0,floori(lo.x)),mini(NX-1,ceili(hi.x))+1):
			var p: Vector2 = ORIGIN+Vector2(x,z)*STEP
			var t: float = clampf((p-a).dot(ab)/denom,0.0,1.0)
			var dist: float = p.distance_to(a+ab*t)-half_width
			var i: int = z*NX+x
			field[i]=minf(field[i],dist)

func clip(poly: PackedVector3Array, limit: float, lower: bool) -> PackedVector3Array:
	var result := PackedVector3Array()
	if poly.is_empty():
		return result
	var a: Vector3 = poly[poly.size()-1]
	var inside_a: bool = a.z<=limit if lower else a.z>=limit
	for b in poly:
		var inside_b: bool = b.z<=limit if lower else b.z>=limit
		if inside_a!=inside_b:
			var t: float = (limit-a.z)/(b.z-a.z)
			result.append(a.lerp(b,t))
		if inside_b:
			result.append(b)
		a=b
		inside_a=inside_b
	return result

func emit_polygon(out: PackedVector3Array,poly: PackedVector3Array,y: float) -> void:
	for i in range(1,poly.size()-1):
		var a: Vector3 = poly[0]
		var b: Vector3 = poly[i]
		var c: Vector3 = poly[i+1]
		if absf((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x))<0.000001:
			continue
		for p in [a,b,c]:
			out.append(Vector3(p.x,Layout.height_at(p.x,p.y)+y,p.y))

func add_surface(label: String, vertices: PackedVector3Array,color: Color) -> void:
	if vertices.is_empty():
		push_error("Missing mesh "+label)
		return
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.95
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=mesh
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.material_override=mat
	if label=="Connected asphalt":
		instance.material_override=Surfaces.textured(Color("#696064"),3)
	elif label=="Continuous sidewalk":
		instance.material_override=Surfaces.textured(Color("#d1b798"),4)
	elif label=="Continuous curb":
		instance.material_override=Surfaces.textured(Color("#c6baa5"),7)
	add_child(instance)

func near_junction(p: Vector2,radius: float) -> bool:
	for j in Layout.JUNCTIONS:
		if p.distance_to(j)<radius:
			return true
	return false

func rectangle(out: PackedVector3Array,p: Vector2,f: Vector2,half_length: float,half_width: float) -> void:
	var n := Vector2(-f.y,f.x)
	var a: Vector2 = p-f*half_length-n*half_width
	var b: Vector2 = p+f*half_length-n*half_width
	var c: Vector2 = p+f*half_length+n*half_width
	var d: Vector2 = p-f*half_length+n*half_width
	for v in [a,b,c,a,c,d]:
		out.append(Vector3(v.x,Layout.height_at(v.x,v.y)+0.063,v.y))

func build_markings() -> void:
	var white := PackedVector3Array()
	var yellow := PackedVector3Array()
	var zebra := PackedVector3Array()
	for route in routes:
		var points: PackedVector2Array=route["sampled"]
		var half_width: float=route["half"]
		var distance: float=0.0
		var next_dash: float=2.5
		for i in range(1,points.size()):
			var a: Vector2=points[i-1]
			var b: Vector2=points[i]
			var length: float=a.distance_to(b)
			if length<0.00001:
				continue
			var f: Vector2=(b-a)/length
			var mid: Vector2=(a+b)*0.5
			if not near_junction(mid,8.5):
				var n := Vector2(-f.y,f.x)
				rectangle(white,mid+n*(half_width-0.25),f,length*0.51,0.045)
				rectangle(white,mid-n*(half_width-0.25),f,length*0.51,0.045)
			while next_dash<=distance+length:
				var p: Vector2=a+f*(next_dash-distance)
				if not near_junction(p,10.5):
					if route["yellow"]:
						rectangle(yellow,p,f,1.15,0.075)
					else:
						rectangle(white,p,f,1.05,0.065)
				next_dash+=5.2
			distance+=length
	# Zebra crossings on the local arms, positioned by surveyed direction vectors.
	for crossing in [
		[Vector2(-24,-26),Vector2(-32,-8)],
		[Vector2(34,-25),Vector2(28,-9)],
		[Vector2(63,-25),Vector2(74,-38)],
		[Vector2(-44,9),Vector2(-21,9)],
		[Vector2(25,9),Vector2(17,25)],
		[Vector2(25,9),Vector2(45,13)],
		[Vector2(25,9),Vector2(1,11)]
	]:
		var j: Vector2=crossing[0]
		var f: Vector2=(Vector2(crossing[1])-j).normalized()
		var p: Vector2=j+f*7.7
		var n := Vector2(-f.y,f.x)
		for k in range(-4,5):
			rectangle(zebra,p+n*float(k)*0.62,f,0.85,0.17)
	add_surface("White lane markings",white,Color("#eee9da"))
	add_surface("Yellow highway markings",yellow,Color("#e9c250"))
	add_surface("Crosswalks",zebra,Color("#fff5df"))

func distance_at(p: Vector2) -> float:
	var g: Vector2=(p-ORIGIN)/STEP
	var x: int=clampi(roundi(g.x),0,NX-1)
	var z: int=clampi(roundi(g.y),0,NZ-1)
	return field[z*NX+x]
