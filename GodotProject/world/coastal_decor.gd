extends Node3D
const Layout=preload("res://world/map_layout.gd")
const Surfaces=preload("res://world/surface_materials.gd")
const Models=preload("res://world/blender_models.gd")
var rng:=RandomNumberGenerator.new()
var roads: Node
var roadside_reserved: Array[Vector3]=[]
var plateaus: Array[Vector3]=[]
var trees_a: Array[Transform3D]=[]
var trees_b: Array[Transform3D]=[]
var shrubs: Array[Transform3D]=[]
var flowering_shrubs: Array[Transform3D]=[]
var stones: Array[Transform3D]=[]
var stones_b: Array[Transform3D]=[]
var cloud_group: Node3D
var cloud_clock: float=0.0
var cloud_origins: Array[Vector3]=[]
var tree_count: int=0

func build(network: Node,reservations: Array[Vector3]=[]) -> void:
	roads=network
	roadside_reserved=reservations
	rng.seed=34126
	for spec in [
		Vector3(-96,-24,14),Vector3(-66,-58,15),Vector3(-20,-53,18),
		Vector3(14,-60,18),Vector3(46,-65,15),Vector3(110,-55,19),
		Vector3(113,-92,22),Vector3(-113,-92,14)
	]:
		var center:=Vector2(spec.x,spec.y)
		var radius: float=spec.z
		if plateau_clear(center,radius):
			make_plateau(center,radius,rng.randf_range(8.5,15.0))
	for i in range(540):
		if tree_count>=100:
			break
		var p:=Vector2(rng.randf_range(-120,120),rng.randf_range(-105,47))
		if free_ground(p,3.8):
			tree(p,Layout.height_at(p.x,p.y),rng.randf_range(0.78,1.22))
	for i in range(320):
		var p:=Vector2(rng.randf_range(-112,112),rng.randf_range(-80,48))
		if free_ground(p,2.0):
			var y: float=Layout.height_at(p.x,p.y)
			var s: float=rng.randf_range(0.4,1.1)
			if i%3==0:
				add_stone(Vector3(p.x,y+0.30*s,p.y),Vector3(1.6*s,0.8*s,1.25*s))
			else:
				var t:=make_transform(Vector3(p.x,y+0.32*s,p.y),Vector3(1.7*s,1.2*s,1.7*s))
				if i%4==0:
					flowering_shrubs.append(t)
				else:
					shrubs.append(t)
	# Rock groups along the actual coastline, below and above the waterline.
	for i in range(98):
		var x: float=-135.0+float(i)*2.8+rng.randf_range(-0.8,0.8)
		var z: float=Layout.shore(x)+rng.randf_range(-2.2,3.3)
		var p:=Vector2(x,z)
		if float(roads.call("distance_at",p))<2.8:
			continue
		var y: float=Layout.height_at(x,z)
		var s: float=rng.randf_range(0.75,2.1)
		add_stone(Vector3(x,y+0.4*s,z),Vector3(1.7*s,1.25*s,1.5*s))
	var groups:int=0
	groups+=Models.batch(self,"tree_a",trees_a)
	groups+=Models.batch(self,"tree_b",trees_b)
	groups+=Models.batch(self,"shrub",shrubs)
	groups+=Models.batch(self,"shrub_flowers",flowering_shrubs)
	groups+=Models.batch(self,"rock_a",stones)
	groups+=Models.batch(self,"rock_b",stones_b)
	if groups<6:
		push_error("Missing imported nature geometry")
	print("GAL_BLENDER_NATURE_READY mesh_groups=%d"%groups)
	make_clouds()
	print("GAL_DECOR_READY trees=%d stones=%d plateaus=%d" % [tree_count,stones.size()+stones_b.size(),plateaus.size()])

func free_ground(p: Vector2,margin: float) -> bool:
	for r in roadside_reserved:
		if p.distance_to(Vector2(r.x,r.y))<r.z+margin:
			return false
	if Layout.shore(p.x)-p.y<6.0+margin:
		return false
	if float(roads.call("distance_at",p))<margin+1.55:
		return false
	for lot in Layout.lots():
		var c: Vector2=lot["center"]
		var r: Vector2=lot["radii"]
		var a: float=lot["rotation"]
		var q: Vector2=(p-c).rotated(-a)/(r+Vector2.ONE*margin)
		if pow(absf(q.x),3.1)+pow(absf(q.y),3.1)<1.12:
			return false
	for hill in plateaus:
		if p.distance_to(Vector2(hill.x,hill.y))<hill.z+margin:
			return false
	return true

func plateau_clear(p: Vector2,radius: float) -> bool:
	if not free_ground(p,2.0):
		return false
	for ring in range(1,4):
		for i in range(20):
			var a: float=TAU*float(i)/20.0
			var q: Vector2=p+Vector2(cos(a),sin(a))*radius*float(ring)/3.0
			if not free_ground(q,1.8):
				return false
	return true

func make_plateau(p: Vector2,r: float,h: float) -> void:
	var rings: Array[PackedVector3Array]=[]
	var steps: int=28
	var variations:=PackedFloat32Array()
	for i in range(steps):
		variations.append(rng.randf_range(0.78,1.0))
	for level in range(4):
		var verts:=PackedVector3Array()
		var factors: Array[float]=[1.0,0.94,0.79,0.70]
		var heights: Array[float]=[-0.30,h*0.30,h*0.79,h]
		for i in range(steps):
			var a: float=TAU*float(i)/float(steps)
			var radius: float=r*factors[level]*variations[i]*(1.0+0.042*sin(a*7.0+float(level)*0.85))
			verts.append(Vector3(p.x+cos(a)*radius,heights[level]+sin(a*3.0)*0.57+sin(a*7.0+float(level))*0.26,p.y+sin(a)*radius))
		rings.append(verts)
	var side:=PackedVector3Array()
	var top:=PackedVector3Array()
	for i in range(steps):
		var j: int=(i+1)%steps
		for k in range(3):
			side.append_array(PackedVector3Array([rings[k][i],rings[k+1][i],rings[k+1][j],rings[k][i],rings[k+1][j],rings[k][j]]))
		top.append_array(PackedVector3Array([Vector3(p.x,h+0.12,p.y),rings[3][i],rings[3][j]]))
	surface("Terraced sandstone",side,Surfaces.textured(Color("#d0a071"),2))
	surface("Meadow on plateau",top,Surfaces.textured(Color("#63863a"),0))
	plateaus.append(Vector3(p.x,p.y,r))
	for k in range(3):
		var a: float=TAU*float(k)/3.0+rng.randf_range(-0.3,0.3)
		var q: Vector2=p+Vector2(cos(a),sin(a))*r*0.34
		tree(q,h,rng.randf_range(0.80,1.10))

func tree(p: Vector2,y: float,s: float) -> void:
	tree_count+=1
	var t:=make_transform(Vector3(p.x,y,p.y),Vector3.ONE*s)
	if tree_count%2==0:
		trees_a.append(t)
	else:
		trees_b.append(t)

func add_stone(p: Vector3,s: Vector3) -> void:
	var t:=make_transform(p,s*1.45)
	if (stones.size()+stones_b.size())%2==0:
		stones.append(t)
	else:
		stones_b.append(t)

func make_transform(p: Vector3,s: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(s),p)

func surface(label: String,verts: PackedVector3Array,mat: Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		st.add_vertex(v)
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=st.commit()
	node.material_override=mat
	add_child(node)

func make_clouds() -> void:
	cloud_group=Node3D.new()
	cloud_group.name="Drifting textured clouds"
	add_child(cloud_group)
	var texture: Texture2D=preload("res://assets/textures/sky/cloud.svg")
	var sizes: Array[float]=[22.0,29.0,21.0,32.0,26.0,30.0,20.0]
	for i in range(7):
		var cluster:=Node3D.new()
		cluster.position=Vector3(-157.0+float(i)*52.0,41.0+float(i%3)*11.0,-146.0-float(i%3)*26.0)
		cloud_group.add_child(cluster)
		cloud_origins.append(cluster.position)
		var sprite:=Sprite3D.new()
		sprite.name="Soft cumulus"
		sprite.texture=texture
		sprite.pixel_size=sizes[i]/float(texture.get_width())
		sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded=false
		sprite.double_sided=true
		sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate=Color(1.0,1.0,1.0,0.94)
		cluster.add_child(sprite)
	print("GAL_CLOUDS_READY texture=%dx%d count=%d" % [texture.get_width(),texture.get_height(),cloud_origins.size()])

func _process(delta: float) -> void:
	cloud_clock+=delta
	if is_instance_valid(cloud_group):
		for i in range(cloud_origins.size()):
			var cluster:=cloud_group.get_child(i) as Node3D
			cluster.position=cloud_origins[i]+Vector3(sin(cloud_clock*0.035+float(i)*0.7)*6.0,0.0,sin(cloud_clock*0.018+float(i))*1.6)
