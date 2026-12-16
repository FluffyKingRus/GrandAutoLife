extends Node3D
## Stage 2 models use a ground-centred pivot, with +Z toward the entrance.
## No GLB is preloaded. The original site remains visible until a replacement exists.
const MODELS = {"Свалка":"yard","Рынок":"market","АЗС":"fuel","Гаражи":"garages","Шиномонтаж":"tyres","Автосервис":"service","Автомойка":"wash","Переработка":"plant","Хостел":"hostel","Склад":"storage","Прокат":"rental","Автосалон":"dealer"}
var sites := {}
var roads := AStar3D.new()
var clock := 0.
var story
var world
var east

static func model_path(id: String,n: int) -> String:
    return "res://world/levels/%s_%d.glb" % [MODELS[id],n]

func setup(ui) -> void:
    name="EnterpriseView"
    locations=ui
    finish.shader=preload("res://world/level_finish.gdshader")
    finish.set_shader_parameter("finish_tile",preload("res://world/environment/textures/enamel.webp"))
    world=ui.world
    story=ui.story
    east=world.get_node("East")
    world.add_child(self)
    for place in ui.places:
        if MODELS.has(place.caption):_add(place.caption,place.target)
    _add("Свалка",ui.yard_site)
    _add("Рынок",ui.market_site)

# Preserve the lot, parking, driveway and interaction anchors. Only replace the shell.
const SHELLS = {
    "Рынок":["MarketStalls","MarketRoofDetails","Sign"],
    "Автомойка":["WashCanopy","Sign"],
    "Гаражи":["GarageRows","Sign"],
    "Переработка":["ProcessingHall","Sign","Smoke1","Smoke2"]
}
# Offset within the original island, local yaw, physical sign position.
const LAYOUT = {
    "Свалка":[-5.95,-16.2,0,3.43,4.27],
    "Рынок":[0,0,0,3.34,4.38],
    "Автомойка":[1,-1,-50,3.46,3.54],
    "Гаражи":[2,-7.5,0,2.94,7.14],
    "Переработка":[-6.72,-.52,0,8.28,4.92],
    "Автосервис":[0,-2.7,0,3.68,3.21],
    "Шиномонтаж":[9.6,3.5,-90,2.98,2.48],
    "Хостел":[0,0,0,2.99,4.49],
    "Склад":[0,0,0,3.53,3.46],
    "Прокат":[0,0,0,3.53,3.46],
    "АЗС":[0,0,0,3.87,3.54],
    "Автосалон":[0,0,0,3.66,3.36]
}
var locations
var finish := ShaderMaterial.new()

func _add(id: String,target: Node3D) -> void:
    var root := Node3D.new()
    add_child(root)
    var layout: Array=LAYOUT[id]
    var site:=target
    var shell: Array=[]
    var cars: Array=[]
    if id in ["Автосервис","Шиномонтаж"]:
        site=world.get_node("ReferenceLayer/island_lv5")
        shell=[target,site.find_child("ServiceSign" if id=="Автосервис" else "TireSign",true,false)]
    elif id=="Склад":
        site=target.get_node("Storehouse")
        shell=site.get_children().filter(func(child):return child is MeshInstance3D)
    elif id=="Свалка":
        for part in site.find_children("*","MeshInstance3D",true,false):
            var key:=str(part.name)
            if (key.begins_with("Garage_") and key!="Garage_Floor") or key.begins_with("Roof_") or key.begins_with("Chimney"):
                shell.append(part)
    elif SHELLS.has(id):
        for key in SHELLS[id]:shell.append(site.find_child(key,true,false))
    else:
        for part in site.get_children():
            if part is StaticBody3D:continue
            if id=="Автосалон" and not (part is MeshInstance3D or part is Label3D):
                cars.append(part)
            else:shell.append(part)
    if id=="Склад":root.scale=site.global_transform.basis.get_scale()
    root.global_position=site.to_global(Vector3(layout[0],.05,layout[1]))
    root.global_rotation.y=site.global_rotation.y+deg_to_rad(layout[2])
    var tag := Label3D.new()
    tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    tag.font_size=42
    tag.pixel_size=.021
    tag.outline_size=10
    tag.modulate=Color("#ffe083")
    tag.position=Vector3(0,1.4,layout[4]+.6)
    root.add_child(tag)
    var corners=locations.yard_roof if id=="Свалка" else locations.market_roof
    for place in locations.places:
        if place.caption==id:corners=place.corners
    var info:={"root":root,"target":target,"level":0,"model":null,"works":null,"truck":null,
        "tag":tag,"shell":shell,"cars":cars,"corners":corners}
    sites[id]=info
    _model(id,info,story.firms.level(story,id))

func _model(id: String,info: Dictionary,n: int) -> void:
    if info.level==n:return
    var original:=n==4
    var path:=model_path(id,n)
    if not original and not ResourceLoader.exists(path):
        push_error("Missing business model "+path)
        return
    info.level=n
    if info.model:
        info.model.get_parent().remove_child(info.model)
        info.model.queue_free()
        info.model=null
    for part in info.shell:part.visible=original
    for i in info.cars.size():info.cars[i].visible=i<n
    var corners: PackedVector3Array=info.corners
    if not original:
        var model: Node3D=load(path).instantiate()
        info.model=model
        info.root.add_child(model)
        var mesh:=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
        mesh.material_override=finish
        var bounds:=mesh.get_aabb()
        corners=PackedVector3Array()
        for i in 8:corners.append(mesh.to_global(bounds.get_endpoint(i)))
        var sign:=Label3D.new()
        model.add_child(sign)
        sign.text="" if id=="Свалка" else id.to_upper()
        sign.position=Vector3(0,LAYOUT[id][3],LAYOUT[id][4])
        sign.pixel_size=.008 if id in ["Шиномонтаж","Хостел"] else .012
        sign.font_size=52
        sign.outline_size=2
        sign.modulate=Color("#fff1c8")
        # Dedicated map selection layer, separate from the permanent vehicle walls.
        var pick:=StaticBody3D.new()
        pick.collision_layer=128
        pick.collision_mask=0
        pick.set_meta("business",id)
        mesh.add_child(pick)
        var shape:=CollisionShape3D.new()
        shape.shape=mesh.mesh.create_trimesh_shape()
        pick.add_child(shape)
    if id=="Свалка":locations.yard_roof=corners
    elif id=="Рынок":locations.market_roof=corners
    else:
        for place in locations.places:
            if place.caption==id:place.corners=corners

func _path(target: Vector3) -> Curve3D:
    if roads.get_point_count()==0:
        var index:=0
        for route in world.get_node("Traffic").routes:
            var curve: Curve3D=route.curve
            var start:=index
            for i in range(0,ceili(curve.get_baked_length()),3):
                var point:=curve.sample_baked(i)
                var nearest:=roads.get_closest_point(point) if index else -1
                roads.add_point(index,point)
                if index>start:roads.connect_points(index,index-1)
                if nearest>=0 and nearest!=index-1 and roads.get_point_position(nearest).distance_to(point)<5.4:roads.connect_points(index,nearest)
                index+=1
            if not route.open:roads.connect_points(start,index-1)
    var path:=Curve3D.new()
    var origin: Vector3=sites["Прокат"].root.to_global(Vector3(0,0,4))
    path.add_point(origin)
    for point in roads.get_point_path(roads.get_closest_point(origin),roads.get_closest_point(target)):
        path.add_point(point)
    path.add_point(target)
    return path

func _build(info: Dictionary) -> void:
    var works:=Node3D.new()
    info.root.add_child(works)
    info.works=works
    for side in [-1,1]:
        for z in [-2,0,2]:
            east._box(works,Vector3(side*3.65,2.4,z),Vector3(.1,4.8,.1),"#ffba43")
        for h in [1.2,3.8]:east._box(works,Vector3(side*3.65,h,0),Vector3(.42,.12,4.7),"#bf8d56")
        for i in 6:east._box(works,Vector3(side*(2+i*.45),.65,3.6),Vector3(.45,.49,.15),"#f3dbb7" if i%2 else "#e36128")
    var truck:=Node3D.new()
    add_child(truck)
    info.truck=truck
    info.path=_path(info.root.to_global(Vector3(0,0,4.55)))
    var base=(load("res://world/assets/offroad.glb") as PackedScene).instantiate()
    truck.add_child(base)
    east._box(truck,Vector3(0,2.1,0),Vector3(.42,.36,4.1),"#eab12a")
    east._box(truck,Vector3(0,2.44,-1.7),Vector3(.6,.25,.5),"#eb6d1d")

func _process(delta: float) -> void:
    if not is_visible_in_tree():return
    clock-=delta
    if clock>0:return
    clock=.09
    for id in sites:
        var info: Dictionary=sites[id]
        var owned: bool=story.firms.owned(story,id)
        var n: int=story.firms.level(story,id)
        _model(id,info,n)
        var state: Dictionary=story.firms.site(id)
        info.tag.visible=owned and not story.is_driving()
        if state.remaining>0:
            if not info.works:_build(info)
            info.tag.text="Стройка · %d с" % ceili(state.remaining)
            var path: Curve3D=info.path
            var progress:=clampf(2.*(1.-state.remaining/state.duration),0.,1.)
            var dist:=path.get_baked_length()*progress
            info.truck.global_position=path.sample_baked(dist)
            var next:=path.sample_baked(dist+.5)
            if info.truck.global_position.distance_to(next)>.02:info.truck.look_at(next)
            info.works.visible=progress>.45
        else:
            if info.works:
                info.works.queue_free()
                info.truck.queue_free()
                info.works=null
            info.tag.text="Ур. %d · очередь %d/%d" % [n,state.queue,n+1]
