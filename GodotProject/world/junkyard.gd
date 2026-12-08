extends Node3D
# A separate level-one visual scene. The business state will live outside this scene.
const Layout=preload("res://world/map_layout.gd")
const DIRT=preload("res://assets/textures/coast/dirt.jpg")
const RUST=preload("res://assets/textures/coast/rust.jpg")
const WOOD=preload("res://assets/textures/coast/wood.jpg")
const FENCE_SHADER=preload("res://world/materials/chain_link.gdshader")
const HALF_X: float=12.8
const HALF_Z: float=8.0
const GATE_MIN: float=-2.7
const GATE_MAX: float=3.0
var mats: Dictionary={}
var batches: Dictionary={}
var level: Node3D
var box_mesh: BoxMesh
var cylinder_mesh: CylinderMesh
var sheet_mesh: QuadMesh
var panels: int=0
var containers: int=0
var workshop_count: int=0
var gate_width: float=GATE_MAX-GATE_MIN
var driveway_length: float=0.0

func build(network: Node) -> void:
	var lot: Dictionary={}
	for candidate in Layout.lots():
		if candidate["id"]=="junkyard_reserved":
			lot=candidate
			break
	if lot.is_empty():
		push_error("Missing junkyard lot")
		return
	var c: Vector2=lot["center"]
	var a: float=lot["rotation"]
	position=Vector3(c.x,0,c.y)
	rotation.y=-a
	set_meta("business_id","zakoldobino_junkyard")
	set_meta("visual_level",1)
	set_meta("max_level",5)
	level=Node3D.new()
	level.name="Level01"
	add_child(level)
	box_mesh=BoxMesh.new()
	box_mesh.size=Vector3.ONE
	cylinder_mesh=CylinderMesh.new()
	cylinder_mesh.top_radius=0.5
	cylinder_mesh.bottom_radius=0.5
	cylinder_mesh.height=1.0
	cylinder_mesh.radial_segments=12
	sheet_mesh=QuadMesh.new()
	sheet_mesh.size=Vector2.ONE
	mats["rust"]=material(Color("#a97556"),RUST)
	mats["steel"]=material(Color("#686461"))
	mats["blue"]=material(Color("#455e72"))
	mats["red"]=material(Color("#a55237"))
	mats["roof"]=material(Color("#69625b"),RUST)
	mats["plaster"]=material(Color("#b59a79"))
	mats["wood"]=material(Color("#ad8252"),WOOD)
	mats["dark"]=material(Color("#36383a"))
	mats["glass"]=material(Color("#667c84"))
	mats["yellow"]=material(Color("#dfb348"))
	mats["white"]=material(Color("#e1d7bc"))
	var link:=ShaderMaterial.new()
	link.shader=FENCE_SHADER
	mats["link"]=link
	# Validate the reserved footprint against the existing connected road mesh.
	for side in range(4):
		for i in range(25):
			var t: float=float(i)/24.0
			var p:=Vector2.ZERO
			if side==0:
				p=Vector2(lerpf(-HALF_X,HALF_X,t),-HALF_Z)
			elif side==1:
				p=Vector2(lerpf(-HALF_X,HALF_X,t),HALF_Z)
			elif side==2:
				p=Vector2(-HALF_X,lerpf(-HALF_Z,HALF_Z,t))
			else:
				p=Vector2(HALF_X,lerpf(-HALF_Z,HALF_Z,t))
			var world: Vector2=c+p.rotated(a)
			if float(network.call("distance_at",world))<1.6:
				push_error("Junkyard boundary intersects road/sidewalk")
				return
	var ground:=PlaneMesh.new()
	ground.size=Vector2(HALF_X*2.0,HALF_Z*2.0)
	var floor_node:=MeshInstance3D.new()
	floor_node.name="Compacted earth"
	floor_node.mesh=ground
	var soil:=material(Color("#c5aa83"),DIRT)
	soil.uv1_scale=Vector3(7.0,4.0,1.0)
	floor_node.material_override=soil
	floor_node.position.y=0.026
	level.add_child(floor_node)
	build_driveway(network,c,a)
	fence_line(Vector2(-HALF_X,-HALF_Z),Vector2(HALF_X,-HALF_Z),9)
	fence_line(Vector2(-HALF_X,HALF_Z),Vector2(HALF_X,HALF_Z),9)
	fence_line(Vector2(-HALF_X,-HALF_Z),Vector2(-HALF_X,HALF_Z),6)
	fence_line(Vector2(HALF_X,-HALF_Z),Vector2(HALF_X,GATE_MIN),2)
	fence_line(Vector2(HALF_X,GATE_MAX),Vector2(HALF_X,HALF_Z),2)
	build_gate()
	workshop(Vector3(-7.3,0,-3.3))
	container(Vector3(1.7,0,-5.7),"blue")
	container(Vector3(8.3,0,-5.7),"red")
	build_pallet(Vector3(-9.0,0,4.9))
	build_pallet(Vector3(-6.9,0,5.4))
	for i in range(3):
		barrel(Vector3(-11.0+float(i)*0.82,0,2.1),"red" if i%2==0 else "blue")
	marker("TruckEntry",Vector3(HALF_X,0.03,(GATE_MIN+GATE_MAX)*0.5))
	marker("TruckUnload",Vector3(5.5,0.03,0.4))
	marker("FutureBody",Vector3(-6.7,0.03,3.8))
	marker("FutureScrapPile",Vector3(0,0.03,4.7))
	marker("WorkshopEntrance",Vector3(-7.3,0.03,0.2))
	flush()
	print("GAL_JUNKYARD_READY level=1 panels=%d containers=%d workshop=%d gate=%.1f driveway=%.1f" % [panels,containers,workshop_count,gate_width,driveway_length])

func material(c: Color,tex: Texture2D=null) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.albedo_texture=tex
	m.roughness=0.92
	return m

func part(kind: String,mat: String,t: Transform3D) -> void:
	var key: String=kind+"_"+mat
	if not batches.has(key):
		batches[key]=[]
	var list: Array=batches[key]
	list.append(t)

func box(p: Vector3,s: Vector3,mat: String,b: Basis=Basis.IDENTITY) -> void:
	part("box",mat,Transform3D(b*Basis.from_scale(s),p))

func rod(a: Vector3,b: Vector3,d: float,mat: String) -> void:
	var delta: Vector3=b-a
	if delta.length()<0.0001:
		return
	var basis:=Basis(Quaternion(Vector3.UP,delta.normalized()))
	part("cyl",mat,Transform3D(basis*Basis.from_scale(Vector3(d,delta.length(),d)),(a+b)*0.5))

func post(p: Vector2,height: float=2.1) -> void:
	var base:=Vector3(p.x,0.03,p.y)
	box(base+Vector3.UP*0.08,Vector3(0.33,0.16,0.33),"plaster")
	rod(base,base+Vector3.UP*height,0.13,"rust")

func fence_line(a: Vector2,b: Vector2,count: int) -> void:
	var f: Vector2=(b-a).normalized()
	var normal:=Vector3(-f.y,0,f.x)
	var basis:=Basis(Vector3(f.x,0,f.y),Vector3.UP,normal)
	for i in range(count+1):
		post(a.lerp(b,float(i)/float(count)))
	for i in range(count):
		var p: Vector2=a.lerp(b,float(i)/float(count))
		var q: Vector2=a.lerp(b,float(i+1)/float(count))
		var mid: Vector2=(p+q)*0.5
		var length: float=p.distance_to(q)
		var center:=Vector3(mid.x,1.05,mid.y)
		if i%4==0 or i%4==3:
			box(center,Vector3(length-0.09,1.86,0.08),"rust",basis)
			for k in range(1,10):
				var offset: float=(float(k)/10.0-0.5)*(length-0.10)
				box(center+basis.x*offset+normal*0.045,Vector3(0.055,1.83,0.075),"rust",basis)
		else:
			part("quad","link",Transform3D(basis*Basis.from_scale(Vector3(length-0.06,1.86,1)),center))
		for y in [0.17,1.99]:
			rod(Vector3(p.x,float(y),p.y),Vector3(q.x,float(y),q.y),0.065,"steel")
		panels+=1

func build_gate() -> void:
	post(Vector2(HALF_X,GATE_MIN),2.6)
	post(Vector2(HALF_X,GATE_MAX),2.6)
	for z in [GATE_MIN,GATE_MAX]:
		var sign_z: float=float(z)
		var p:=Vector3(HALF_X-0.18,0.95,sign_z)
		box(p,Vector3(0.17,0.12,0.46),"yellow")
		box(p+Vector3.UP*0.18,Vector3(0.17,0.11,0.46),"dark")
	# Gate leaves parked open towards the yard. Keep the 5.7m entrance clear.
	for z in [GATE_MIN-0.07,GATE_MAX+0.07]:
		var zz: float=float(z)
		var center:=Vector3(HALF_X-1.42,1.04,zz)
		part("quad","link",Transform3D(Basis.from_scale(Vector3(2.7,1.86,1)),center))
		for h in [0.13,1.98]:
			rod(Vector3(HALF_X-2.8,float(h),zz),Vector3(HALF_X,float(h),zz),0.08,"steel")
		rod(Vector3(HALF_X-2.8,0.13,zz),Vector3(HALF_X-2.8,1.98,zz),0.08,"steel")

func build_driveway(network: Node,c: Vector2,a: float) -> void:
	var start_x: float=HALF_X-0.04
	var end_x: float=start_x
	var z: float=(GATE_MIN+GATE_MAX)*0.5
	# Stop at the existing sidewalk; its lowered curb is a future geometry pass.
	for i in range(1,81):
		var x: float=start_x+float(i)*0.15
		var valid: bool=true
		for offset in [-2.4,0.0,2.4]:
			var p: Vector2=c+Vector2(x,z+float(offset)).rotated(a)
			if float(network.call("distance_at",p))<1.58:
				valid=false
		if not valid:
			break
		end_x=x
	driveway_length=end_x-start_x
	if driveway_length>0.1:
		var drive:=PlaneMesh.new()
		drive.size=Vector2(driveway_length,4.8)
		var node:=MeshInstance3D.new()
		node.name="Truck access apron"
		node.mesh=drive
		var m:=material(Color("#bda383"),DIRT)
		m.uv1_scale=Vector3(maxf(1.0,driveway_length/2.0),2.4,1.0)
		node.material_override=m
		node.position=Vector3((start_x+end_x)*0.5,0.034,z)
		level.add_child(node)

func workshop(p: Vector3) -> void:
	# Rear and side walls, open front bay, independent corrugated pitched roof.
	box(p+Vector3(0,0.12,0),Vector3(7.9,0.24,5.6),"plaster")
	box(p+Vector3(0,1.75,-2.55),Vector3(7.6,3.5,0.20),"plaster")
	for x in [-3.7,3.7]:
		box(p+Vector3(float(x),1.75,0),Vector3(0.20,3.5,5.15),"plaster")
	for x in [-2.85,2.85]:
		box(p+Vector3(float(x),1.75,2.52),Vector3(1.8,3.5,0.18),"plaster")
	box(p+Vector3(0,3.12,2.52),Vector3(3.9,0.77,0.22),"steel")
	box(p+Vector3(0,1.32,-1.7),Vector3(3.1,2.4,0.13),"dark")
	for side in [-1.0,1.0]:
		var f: float=float(side)
		var b:=Basis(Vector3.BACK,-f*0.28)
		box(p+Vector3(f*2.0,3.96,0),Vector3(4.28,0.18,5.9),"roof",b)
		for k in range(11):
			var dz: float=-2.65+float(k)*0.53
			box(p+Vector3(f*2.0,4.07,dz),Vector3(4.20,0.09,0.075),"rust",b)
	box(p+Vector3(0,4.52,0),Vector3(0.24,0.14,5.95),"steel")
	box(p+Vector3(-2.7,1.92,2.64),Vector3(1.13,0.83,0.10),"dark")
	box(p+Vector3(-2.7,1.92,2.71),Vector3(0.98,0.68,0.035),"glass")
	box(p+Vector3(2.7,2.70,2.67),Vector3(1.36,0.34,0.08),"rust")
	box(p+Vector3(0,0.14,3.20),Vector3(3.8,0.16,1.50),"plaster")
	workshop_count+=1

func container(p: Vector3,color: String) -> void:
	box(p+Vector3(0,1.30,0),Vector3(5.85,2.60,2.38),color)
	for side in [-1.0,1.0]:
		var f: float=float(side)
		for i in range(19):
			var x: float=-2.70+float(i)*0.30
			box(p+Vector3(x,1.30,f*1.225),Vector3(0.10,2.31,0.09),color)
		for h in [0.13,2.47]:
			box(p+Vector3(0,float(h),f*1.23),Vector3(6.0,0.13,0.15),"steel")
		for x in [-2.91,2.91]:
			box(p+Vector3(float(x),1.30,f*1.23),Vector3(0.14,2.59,0.15),"steel")
	for z in [-0.67,0.67]:
		var zz: float=float(z)
		box(p+Vector3(2.96,1.30,zz),Vector3(0.09,2.34,1.06),color)
		rod(p+Vector3(3.03,0.24,zz),p+Vector3(3.03,2.38,zz),0.065,"steel")
		box(p+Vector3(3.07,1.15,zz+0.16),Vector3(0.09,0.06,0.37),"steel")
	for i in range(19):
		box(p+Vector3(-2.70+float(i)*0.30,2.64,0),Vector3(0.09,0.08,2.25),color)
	containers+=1

func build_pallet(p: Vector3) -> void:
	for z in [-0.41,0.0,0.41]:
		box(p+Vector3(0,0.11,float(z)),Vector3(1.24,0.16,0.13),"wood")
	for i in range(5):
		box(p+Vector3(-0.49+float(i)*0.245,0.23,0),Vector3(0.19,0.10,1.01),"wood")

func barrel(p: Vector3,color: String) -> void:
	rod(p+Vector3.UP*0.04,p+Vector3.UP*0.89,0.60,color)
	for y in [0.12,0.44,0.82]:
		rod(p+Vector3.UP*float(y),p+Vector3.UP*(float(y)+0.05),0.65,"steel")

func marker(label: String,p: Vector3) -> void:
	var m:=Marker3D.new()
	m.name=label
	m.position=p
	level.add_child(m)

func flush() -> void:
	for key in batches:
		var tokens: PackedStringArray=String(key).split("_")
		var mesh: Mesh=box_mesh
		if tokens[0]=="cyl":
			mesh=cylinder_mesh
		elif tokens[0]=="quad":
			mesh=sheet_mesh
		var transforms: Array=batches[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=transforms.size()
		for i in range(transforms.size()):
			mm.set_instance_transform(i,transforms[i])
		var node:=MultiMeshInstance3D.new()
		node.name=String(key)
		node.multimesh=mm
		node.material_override=mats[tokens[1]]
		level.add_child(node)
