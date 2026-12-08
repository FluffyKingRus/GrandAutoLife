extends Node3D
# Reusable roadside parts, instanced in material batches.
const Layout=preload("res://world/map_layout.gd")
const WOOD=preload("res://assets/textures/coast/wood.jpg")
var roads: Node
var batches: Dictionary={}
var reserved: Array[Vector3]=[]
var lamps: int=0
var fences: int=0
var poles: int=0
var signs: int=0
var unit_box: BoxMesh
var unit_cylinder: CylinderMesh
var unit_ball: SphereMesh
var materials: Dictionary={}

func build(network: Node) -> void:
	roads=network
	unit_box=BoxMesh.new()
	unit_box.size=Vector3.ONE
	unit_cylinder=CylinderMesh.new()
	unit_cylinder.top_radius=0.5
	unit_cylinder.bottom_radius=0.5
	unit_cylinder.height=1.0
	unit_cylinder.radial_segments=12
	unit_ball=SphereMesh.new()
	unit_ball.radius=0.5
	unit_ball.height=1.0
	unit_ball.radial_segments=12
	unit_ball.rings=6
	materials["wood"]=make_material(Color("#ad7946"),WOOD)
	materials["blue"]=make_material(Color("#505b85"))
	materials["dark"]=make_material(Color("#303039"))
	materials["metal"]=make_material(Color("#92969b"))
	materials["porcelain"]=make_material(Color("#ded8c4"))
	materials["yellow"]=make_material(Color("#e6b334"))
	materials["white"]=make_material(Color("#eae2ca"))
	materials["lamp"]=make_material(Color("#fff0bb"))
	for route in Layout.routes():
		var points: PackedVector2Array=Layout.sample(route["points"])
		var half_width: float=route["half"]
		var route_id: String=route["id"]
		for row in samples(points,13.0,7.0):
			var p: Vector2=row[0]
			var f: Vector2=row[1]
			var n:=Vector2(-f.y,f.x)
			var side: float=-1.0 if route_id=="coastal_loop" else 1.0
			var q: Vector2=p+n*(half_width+0.88)*side
			var dist: float=road_dist(q)
			if not near_junction(p,10.0) and dist>=0.40 and dist<=1.65 and valid_ground(q) and clear_of_lots(q,0.3) and clear_reserved(q,2.1):
				lamp(q,-n*side)
		if route_id=="highway":
			build_powerline(points,half_width)
	build_coast_fence()
	for spec in [[Vector2(75,-40),Vector2(-0.65,0.76)], [Vector2(-69,33),Vector2(0.7,-0.7)], [Vector2(69,29),Vector2(-1,0)]]:
		var target: Vector2=spec[0]
		var normal: Vector2=Vector2(spec[1]).normalized()
		var q: Vector2=sign_position(target)
		if q!=Vector2.INF:
			warning_sign(q,normal)
	flush_batches()
	print("GAL_ROADSIDE_READY lamps=%d fence_spans=%d poles=%d signs=%d" % [lamps,fences,poles,signs])

func make_material(c: Color,tex: Texture2D=null) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.albedo_texture=tex
	m.roughness=0.89
	if tex!=null:
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return m

func samples(points: PackedVector2Array,spacing: float,offset: float) -> Array:
	var result: Array=[]
	var distance: float=0.0
	var next: float=offset
	for i in range(1,points.size()):
		var a: Vector2=points[i-1]
		var b: Vector2=points[i]
		var length: float=a.distance_to(b)
		if length<0.00001:
			continue
		var f: Vector2=(b-a)/length
		while next<=distance+length:
			result.append([a+f*(next-distance),f])
			next+=spacing
		distance+=length
	return result

func road_dist(p: Vector2) -> float:
	return float(roads.call("distance_at",p))

func valid_ground(p: Vector2) -> bool:
	return Layout.shore(p.x)-p.y>=5.2

func near_junction(p: Vector2,r: float) -> bool:
	for j in Layout.JUNCTIONS:
		if p.distance_to(j)<r:
			return true
	return false

func clear_of_lots(p: Vector2,margin: float) -> bool:
	for lot in Layout.lots():
		var center: Vector2=lot["center"]
		var radii: Vector2=lot["radii"]
		var angle: float=lot["rotation"]
		var q: Vector2=(p-center).rotated(-angle)/(radii+Vector2.ONE*margin)
		if pow(absf(q.x),3.1)+pow(absf(q.y),3.1)<1.12:
			return false
	return true

func clear_reserved(p: Vector2,margin: float) -> bool:
	for r in reserved:
		if p.distance_to(Vector2(r.x,r.y))<r.z+margin:
			return false
	return true

func reserve(p: Vector2,r: float) -> void:
	reserved.append(Vector3(p.x,p.y,r))

func point(p: Vector2,h: float=0.0) -> Vector3:
	return Vector3(p.x,Layout.height_at(p.x,p.y)+h,p.y)

func part(kind: String,mat: String,t: Transform3D) -> void:
	var key: String=kind+"_"+mat
	if not batches.has(key):
		batches[key]=[]
	var list: Array=batches[key]
	list.append(t)

func box(pos: Vector3,dimensions: Vector3,mat: String,basis: Basis=Basis.IDENTITY) -> void:
	part("box",mat,Transform3D(basis*Basis.from_scale(dimensions),pos))

func ball(pos: Vector3,dimensions: Vector3,mat: String) -> void:
	part("ball",mat,Transform3D(Basis.from_scale(dimensions),pos))

func rod(a: Vector3,b: Vector3,diameter: float,mat: String) -> void:
	var d: Vector3=b-a
	if d.length()<0.0001:
		return
	var basis:=Basis(Quaternion(Vector3.UP,d.normalized()))
	part("cylinder",mat,Transform3D(basis*Basis.from_scale(Vector3(diameter,d.length(),diameter)),(a+b)*0.5))

func beam(a: Vector3,b: Vector3,width: float,depth: float,mat: String) -> void:
	var d: Vector3=b-a
	if d.length()<0.0001:
		return
	var basis:=Basis(Quaternion(Vector3.UP,d.normalized()))
	box((a+b)*0.5,Vector3(width,d.length(),depth),mat,basis)

func lamp(p: Vector2,towards_road: Vector2) -> void:
	var base:=point(p,0.13)
	var f:=Vector3(towards_road.x,0,towards_road.y)
	box(base+Vector3.UP*0.10,Vector3(0.48,0.20,0.48),"metal")
	rod(base,base+Vector3.UP*0.64,0.25,"blue")
	rod(base+Vector3.UP*0.45,base+Vector3.UP*3.65,0.135,"blue")
	var prev:=base+Vector3.UP*3.65
	for i in range(1,7):
		var a: float=PI*0.5*float(i)/6.0
		var next:=base+Vector3.UP*(3.65+0.66*sin(a))+f*(0.66*(1.0-cos(a)))
		rod(prev,next,0.125,"blue")
		prev=next
	var tip:=prev+f*0.40
	rod(prev,tip,0.12,"blue")
	var orientation:=Basis(Vector3.UP,atan2(f.x,f.z))
	box(tip,Vector3(0.39,0.17,0.72),"blue",orientation)
	box(tip-Vector3.UP*0.10,Vector3(0.28,0.055,0.54),"lamp",orientation)
	reserve(p,0.8)
	lamps+=1

func build_powerline(points: PackedVector2Array,half_width: float) -> void:
	var last: Array=[]
	for row in samples(points,22.0,9.0):
		var p: Vector2=row[0]
		var f: Vector2=row[1]
		var n:=Vector2(-f.y,f.x)
		var q: Vector2=p-n*(half_width+3.1)
		if not valid_ground(q) or road_dist(q)<2.1 or near_junction(p,9.0) or not clear_of_lots(q,0.7) or not clear_reserved(q,1.3):
			last=[]
			continue
		var start:=point(q)
		rod(start,start+Vector3.UP*7.0,0.30,"wood")
		rod(start,start+Vector3.UP*0.6,0.38,"dark")
		var cross:=Vector3(n.x,0,n.y)
		beam(start+Vector3.UP*6.6-cross*1.12,start+Vector3.UP*6.6+cross*1.12,0.17,0.19,"wood")
		var ends: Array=[]
		for k in range(-1,2):
			var top:=start+Vector3.UP*6.88+cross*float(k)*0.80
			rod(top-Vector3.UP*0.22,top,0.19,"porcelain")
			ball(top,Vector3(0.21,0.12,0.21),"porcelain")
			ends.append(top)
		if poles%3==0:
			box(start+Vector3.UP*4.8+cross*0.29,Vector3(0.48,0.68,0.45),"metal")
		reserve(q,1.0)
		if not last.is_empty():
			var a: Vector3=last[1]
			var b: Vector3=ends[1]
			if a.distance_to(b)<31.0:
				for k in range(3):
					var aa: Vector3=last[k]
					var bb: Vector3=ends[k]
					var prev: Vector3=aa
					for i in range(1,13):
						var t: float=float(i)/12.0
						var next: Vector3=aa.lerp(bb,t)-Vector3.UP*(1.0*4.0*t*(1.0-t))
						rod(prev,next,0.045,"dark")
						prev=next
				for i in range(1,8):
					var v: Vector3=a.lerp(b,float(i)/8.0)
					reserve(Vector2(v.x,v.z),0.7)
		last=ends
		poles+=1

func build_coast_fence() -> void:
	var previous: Vector2=Vector2.INF
	for i in range(75):
		var x: float=-111.0+float(i)*3.0
		var p:=Vector2(x,Layout.shore(x)-5.8)
		if not valid_ground(p) or road_dist(p)<1.9 or not clear_of_lots(p,0.2) or not clear_reserved(p,0.35):
			previous=Vector2.INF
			continue
		var base:=point(p)
		box(base+Vector3.UP*0.53,Vector3(0.20,1.06,0.20),"wood")
		box(base+Vector3.UP*1.07,Vector3(0.23,0.08,0.23),"wood")
		reserve(p,0.3)
		if previous!=Vector2.INF:
			var mid: Vector2=(previous+p)*0.5
			if road_dist(mid)>=1.9 and valid_ground(mid):
				for height in [0.34,0.78]:
					beam(point(previous,height),point(p,height),0.13,0.12,"wood")
				fences+=1
		previous=p

func sign_position(target: Vector2) -> Vector2:
	for radius in [0.0,1.0,2.0,3.0,4.0,5.0]:
		for i in range(16):
			var a: float=TAU*float(i)/16.0
			var p: Vector2=target+Vector2(cos(a),sin(a))*float(radius)
			var dist: float=road_dist(p)
			if dist>=1.65 and dist<=3.0 and valid_ground(p) and clear_of_lots(p,0.4) and clear_reserved(p,0.6):
				return p
	return Vector2.INF

func warning_sign(p: Vector2,normal: Vector2) -> void:
	var base:=point(p)
	var front:=Vector3(normal.x,0,normal.y)
	var right:=Vector3.UP.cross(front).normalized()
	var facing:=Basis(right,Vector3.UP,front)
	var center:=base+Vector3.UP*2.35
	rod(base,center,0.10,"metal")
	var diamond:=facing*Basis(Vector3.FORWARD,PI*0.25)
	box(center,Vector3(0.94,0.94,0.075),"dark",diamond)
	box(center+front*0.045,Vector3(0.87,0.87,0.035),"yellow",diamond)
	# Raised black curve arrow built as independent geometry, not a billboard.
	for side in [-1.0,1.0]:
		var face: Vector3=front*float(side)*0.072
		var flip: float=float(side)
		var a: Vector3=center+face-Vector3.UP*0.27-right*0.13*flip
		var b: Vector3=center+face+Vector3.UP*0.05-right*0.13*flip
		var c: Vector3=center+face+Vector3.UP*0.23+right*0.14*flip
		beam(a,b,0.09,0.045,"dark")
		beam(b,c,0.09,0.045,"dark")
		beam(c,c-right*0.21*flip-Vector3.UP*0.01,0.08,0.045,"dark")
		beam(c,c-right*0.02*flip-Vector3.UP*0.20,0.08,0.045,"dark")
	reserve(p,0.5)
	signs+=1

func flush_batches() -> void:
	for key in batches:
		var pieces: PackedStringArray=String(key).split("_")
		var shape: Mesh=unit_box
		if pieces[0]=="cylinder":
			shape=unit_cylinder
		elif pieces[0]=="ball":
			shape=unit_ball
		var transforms: Array=batches[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=shape
		mm.instance_count=transforms.size()
		for i in range(transforms.size()):
			mm.set_instance_transform(i,transforms[i])
		var node:=MultiMeshInstance3D.new()
		node.name=String(key)
		node.multimesh=mm
		node.material_override=materials[pieces[1]]
		add_child(node)
