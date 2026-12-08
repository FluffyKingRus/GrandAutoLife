extends RefCounted
const ROOT="res://assets/models/generated/"

static func add_model(parent: Node3D,id: String,position: Vector3=Vector3.ZERO,angle: float=0.0) -> Node3D:
	var scene:=load(ROOT+id+".glb") as PackedScene
	if scene==null:
		push_error("Missing Blender model: "+id)
		return null
	var node:=scene.instantiate() as Node3D
	if node==null:
		push_error("Invalid Blender model: "+id)
		return null
	node.position=position
	node.rotation.y=angle
	parent.add_child(node)
	return node

static func batch(parent: Node3D,id: String,transforms: Array[Transform3D]) -> int:
	if transforms.is_empty():
		return 0
	var scene:=load(ROOT+id+".glb") as PackedScene
	if scene==null:
		push_error("Missing Blender model: "+id)
		return 0
	var source:=scene.instantiate() as Node3D
	if source==null:
		push_error("Invalid Blender scene: "+id)
		return 0
	var count: int=emit_meshes(parent,source,Transform3D.IDENTITY,transforms,id)
	source.free()
	if count==0:
		push_error("Blender model contains no mesh: "+id)
	return count

static func emit_meshes(parent: Node3D,node: Node,local: Transform3D,transforms: Array[Transform3D],id: String) -> int:
	var here:=local
	if node is Node3D:
		here=local*(node as Node3D).transform
	var count: int=0
	if node is MeshInstance3D:
		var src:=node as MeshInstance3D
		if src.mesh!=null:
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=src.mesh
			mm.instance_count=transforms.size()
			for i in range(transforms.size()):
				mm.set_instance_transform(i,transforms[i]*here)
			var instance:=MultiMeshInstance3D.new()
			instance.name=id+"_"+str(parent.get_child_count())
			instance.multimesh=mm
			instance.material_override=src.material_override
			parent.add_child(instance)
			count+=1
	for child in node.get_children():
		count+=emit_meshes(parent,child,here,transforms,id)
	return count
