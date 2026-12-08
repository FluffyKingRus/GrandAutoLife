extends Node3D
# New Blender-authored Level01; no mesh construction or old yard geometry.
const Layout=preload("res://world/map_layout.gd")
const Models=preload("res://world/blender_models.gd")

func build(roads: Node) -> bool:
	var lot: Dictionary={}
	for entry in Layout.lots():
		if entry["id"]=="junkyard_reserved":
			lot=entry
			break
	if lot.is_empty():
		return false
	var center: Vector2=lot["center"]
	var angle: float=lot["rotation"]
	for side in range(4):
		for i in range(25):
			var t: float=float(i)/24.0
			var p:=Vector2.ZERO
			if side<2:
				p=Vector2(lerpf(-12.8,12.8,t),-8.0 if side==0 else 8.0)
			else:
				p=Vector2(-12.8 if side==2 else 12.8,lerpf(-8.0,8.0,t))
			if float(roads.call("distance_at",center+p.rotated(angle)))<1.6:
				push_error("New yard boundary intersects sidewalk")
				return false
	position=Vector3(center.x,0,center.y)
	rotation.y=-angle
	set_meta("business_id","zakoldobino_junkyard")
	set_meta("visual_level",1)
	set_meta("max_level",5)
	var level:=Models.add_model(self,"junkyard_level01")
	if level==null:
		return false
	level.name="Level01"
	for pair in [["TruckEntry",Vector3(12.8,0.04,0.15)],["TruckUnload",Vector3(5.5,0.04,0.4)],["FutureBody",Vector3(-8.8,0.04,4.2)],["FutureScrapPile",Vector3(-5.1,0.04,5.3)]]:
		var m:=Marker3D.new()
		m.name=pair[0]
		m.position=pair[1]
		add_child(m)
	var meshes:int=count_meshes(level)
	if meshes<20:
		push_error("Incomplete imported junkyard")
		return false
	print("GAL_NEW_JUNKYARD_READY glb=1 meshes=%d level=1"%meshes)
	return true

func count_meshes(node: Node) -> int:
	var n:int=1 if node is MeshInstance3D else 0
	for child in node.get_children():
		n+=count_meshes(child)
	return n
