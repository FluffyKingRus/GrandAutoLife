extends RefCounted

static func dress(model:Node3D,tint:Color,hair:int) -> void:
    var clothes:=StandardMaterial3D.new()
    clothes.albedo_color=tint
    clothes.roughness=.88
    var locks:=StandardMaterial3D.new()
    locks.albedo_color=Color(["#49382c","#242424","#ad835a","#8a4c34"][posmod(hair,4)])
    for part in model.find_children("*","MeshInstance3D",true,false):
        var id:=String(part.name)
        if id in ["Hoodie","Sleeve"] or id.begins_with("Collar"):
            part.material_override=clothes
        elif id in ["Hair","Nape"] or id.begins_with("Fringe") or id.begins_with("Brow"):
            part.material_override=locks

static func resident(hero:Node3D,tint:String,index:int) -> Node3D:
    var body:=hero.duplicate() as Node3D
    body.transform=Transform3D.IDENTITY
    body.scale=Vector3(1.+.08*(index%4-1),.93+.032*(index%5),1.)
    dress(body,Color(tint),index)
    if index%3==1:
        body.get_node("Nape").scale.y=.29
        body.get_node("Nape").position.y=1.6
    for part in body.find_children("*","MeshInstance3D",true,false):
        if part.name.begins_with("Fringe") and index%3==2:part.hide()
        if (part.position.y>1.49 and part.name not in ["Hair","Nape"]) or part.name.begins_with("Cord"):
            part.visibility_range_end=35.
    return body

static func step(body:Node3D,stride:float) -> void:
    for side in ["L","R"]:
        var swing:=stride if side=="L" else -stride
        var hip:=body.get_node("Hip"+side)
        hip.rotation.x=swing
        hip.get_node("Knee"+side).rotation.x=minf(swing,0.)*.65
        body.get_node("Arm"+side).rotation.x=-swing*.74
