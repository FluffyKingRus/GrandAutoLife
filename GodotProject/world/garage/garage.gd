extends Node3D
## Separate replaceable blockout meshes; actual geometry and collision, not a billboard.
func _ready() -> void:
    var meshes := find_children("*", "MeshInstance3D", true, false)
    for child in meshes:
        var m := child as MeshInstance3D
        if m.mesh == null:
            continue
        var key := String(m.name)
        if key == "Yard" or key == "Driveway" or key == "Garage_Floor":
            continue # existing world surface is the temporary ground collider
        if "_Panel_" in key or "_Post_" in key:
            var prop:=preload("res://world/road_prop.gd").new()
            m.get_parent().add_child(prop)
            var box:=m.transform*m.get_aabb()
            var base:=box.get_center()-Vector3.UP*box.size.y*.5
            prop.build_existing(11,base,box.size,Vector3.UP*box.size.y*.5)
            prop.set_meta("hit_sound","barrier")
            m.reparent(prop)
            get_parent().get_node("Story").calendar_changed.connect(prop.reset_day)
        elif key in ["Gate_Left","Gate_Right","Gate_Header"]:
            var bounds:=m.get_aabb()
            var body:=StaticBody3D.new()
            body.collision_layer=1
            m.add_child(body)
            var solid:=CollisionShape3D.new()
            var shape:=BoxShape3D.new()
            shape.size=bounds.size
            solid.shape=shape
            solid.position=bounds.get_center()
            body.add_child(solid)
        else:
            m.create_trimesh_collision()

    print("GAL_GARAGE_READY meshes=", meshes.size())

func install_services() -> Dictionary:
    var depot:=Node3D.new()
    depot.name="Storehouse"
    add_child(depot)
    depot.position=Vector3(1.6,0,-16)
    depot.scale=Vector3(.47,.75,.66)
    var east=get_parent().get_node("East")
    east._box(depot,Vector3(0,1.8,0),Vector3(11,3.6,6),"#bc613d")
    east._box(depot,Vector3(0,3.7,0),Vector3(11.25,.25,6.25),"#263c51")
    east._solid(depot,Vector3(0,1.8,0),Vector3(11,3.6,6))
    var sign:=Label3D.new()
    add_child(sign)
    sign.text="ПОКРАСОЧНАЯ"
    sign.position=Vector3(-5.95,3.3,-11.65)
    sign.pixel_size=.012
    sign.font_size=42
    sign.outline_size=8
    var pick:=StaticBody3D.new()
    pick.collision_layer=128
    pick.collision_mask=0
    pick.set_meta("business","Покрасочная")
    sign.add_child(pick)
    var shape:=CollisionShape3D.new()
    shape.shape=BoxShape3D.new()
    shape.shape.size=Vector3(5,.9,.18)
    pick.add_child(shape)
    return {"Склад":depot.to_global(Vector3.UP*3.7),"Покрасочная":sign.global_position}
