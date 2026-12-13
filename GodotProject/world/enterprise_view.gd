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
    world=ui.world
    story=ui.story
    east=world.get_node("East")
    world.add_child(self)
    for place in ui.places:
        if MODELS.has(place.caption):_add(place.caption,place.center,place.target)
    _add("Свалка",ui.yard_site.find_child("Garage_Floor",true,false).global_position,ui.yard_site)
    _add("Рынок",ui.market_site.global_position,ui.market_site)

func _add(id: String,pos: Vector3,target: Node3D) -> void:
    var root := Node3D.new()
    add_child(root)
    root.global_position=Vector3(pos.x,.12,pos.z)
    root.global_rotation.y=target.global_rotation.y
    var tag := Label3D.new()
    tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    tag.font_size=42
    tag.pixel_size=.021
    tag.outline_size=10
    tag.modulate=Color("#ffe083")
    tag.position=Vector3(0,1.4,4.2)
    root.add_child(tag)
    sites[id]={"root":root,"target":target,"level":0,"model":null,"works":null,"truck":null,"tag":tag}

func _model(id: String,info: Dictionary,n: int) -> void:
    if info.level==n:return
    info.level=n
    if info.model:
        info.model.queue_free()
        info.model=null
        info.target.show()
    var path:=model_path(id,n)
    if ResourceLoader.exists(path):
        info.model=load(path).instantiate()
        info.root.add_child(info.model)
        info.target.hide()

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
