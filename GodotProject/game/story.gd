extends Node3D
const Saves=preload("res://game/save_store.gd")
const SAVE_PATH="user://gal_progress_v1.json"
const DIALOGUE=[{"id":"intro_1","speaker":"Владелец свалки","text":"Ну чего стоишь? Работу ищешь?"},{"id":"intro_2","speaker":"Герой","text":"Скорее возможность начать. В кармане пусто, а пешком всю жизнь ходить не хочется."},{"id":"intro_3","speaker":"Владелец свалки","text":"Знакомая история. Я в твои годы тоже с голой задницей начинал. Один хороший человек тогда мне помог. Отблагодарить его так и не успел… Считай, пришло время вернуть кармический долг."},{"id":"intro_4","speaker":"Владелец свалки","text":"Видишь вон тот голый кузов у забора? Покопайся в кучах, может, чего путного найдёшь. Соберёшь машину — твоя."},{"id":"intro_5","speaker":"Герой","text":"И сколько я буду вам должен?"},{"id":"intro_6","speaker":"Владелец свалки","text":"Мне? Ничего. Когда сам на ноги встанешь, поможешь кому-нибудь другому."},{"id":"intro_7","speaker":"Владелец свалки","text":"И запомни одну вещь. В этой жизни можно заработать состояние, играя не по правилам. Только деньги иногда приходят быстрее, чем понимание их настоящей цены. А время, проведённое за решёткой, даже за миллиарды обратно не купишь."},{"id":"intro_8","speaker":"Владелец свалки","text":"Ладно, хватит философии. Вон первая куча. Дерзай, будущий миллионер!"}]
const PARTS=[{"id":"wheel","name":"Колесо"},{"id":"radiator","name":"Радиатор"},{"id":"battery","name":"Аккумулятор"},{"id":"seat","name":"Сиденье"},{"id":"metal","name":"Металлолом"},{"id":"starter","name":"Стартер"}]
const PILES=[Vector3(3,0,-8),Vector3(8,0,-13),Vector3(8,0,-18)]
var profile: Dictionary={"name":"","region":"","outfit":0,"hair":0}
var items: Array=[]
var searched: Array=[]
var stage:=0
var dialogue_index:=-1
var target:=""
var message:=""
var save_status:=""
var save_blocked:=false
var world: Node3D
var player: CharacterBody3D
var garage: Node3D
var targets: Dictionary={}
var grid:=AStarGrid2D.new()
func _ready() -> void:
    world=get_parent() as Node3D
    player=world.get_node("Player") as CharacterBody3D
    garage=world.get_node("GarageBlockout") as Node3D
    _make_yard()
    _make_grid()
    if not DisplayServer.get_name()=="headless" and OS.get_cmdline_user_args().is_empty():
        _restore()
    print("STORY_READY piles=3 lines=8")
func hud() -> Control:
    return world.get_node("GameUI/HUD") as Control
func _mat(c: String) -> StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(c)
    m.roughness=.86
    return m
func _piece(parent: Node3D,mesh: Mesh,p: Vector3,c: String,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.mesh=mesh
    node.material_override=_mat(c)
    node.position=p
    node.rotation=rot
    parent.add_child(node)
    return node
func _box(parent: Node3D,p: Vector3,size_value: Vector3,c: String,rot: Vector3=Vector3.ZERO) -> void:
    var mesh:=BoxMesh.new()
    mesh.size=size_value
    _piece(parent,mesh,p,c,rot)
func _anchor(id: String,p: Vector3,caption: String,extent: Vector3,approach: Vector3) -> Node3D:
    var node:=Node3D.new()
    node.name=id
    add_child(node)
    node.global_position=garage.to_global(p)
    node.global_rotation.y=garage.global_rotation.y
    var area:=Area3D.new()
    area.collision_layer=4
    area.collision_mask=0
    area.monitoring=false
    area.set_meta("interaction_id",id)
    node.add_child(area)
    var shape:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=extent
    shape.shape=box
    shape.position.y=extent.y*.5
    area.add_child(shape)
    var label:=Label3D.new()
    label.name="Caption"
    label.text=caption
    label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size=42
    label.pixel_size=.009
    label.outline_size=8
    label.modulate=Color("#fff0b0")
    label.position.y=extent.y+.30
    node.add_child(label)
    targets[id]={"node":node,"approach":approach}
    return node
func _make_yard() -> void:
    var owner:=_anchor("Owner",Vector3(7,0,-5),"Владелец свалки",Vector3(1.1,2.1,1.1),Vector3(6,0,-4))
    # Reuse the game's articulated original model, with workwear and gray hair.
    var original:=player.get("visual") as Node3D
    var body:=original.duplicate() as Node3D
    owner.add_child(body)
    body.position=Vector3.ZERO
    body.scale=Vector3(1.12,1.04,1.12)
    body.rotation.y=PI
    for part in body.find_children("*","MeshInstance3D",true,false):
        var mesh:=part as MeshInstance3D
        if String(mesh.name) in ["Hoodie","Shoulders","Sleeve","Hood","Pocket"]:
            mesh.material_override=_mat("#786044")
        elif String(mesh.name)=="Hair":mesh.material_override=_mat("#96928a")
    var rng:=RandomNumberGenerator.new()
    rng.seed=1601
    for i in range(PILES.size()):
        var p: Vector3=PILES[i]
        var pile:=_anchor("Pile"+str(i+1),p,"Куча хлама "+str(i+1),Vector3(3.0,1.5,2.8),p+Vector3(0,0,2.2))
        for j in range(16):
            var q:=Vector3(rng.randf_range(-1.1,1.1),rng.randf_range(.15,.55),rng.randf_range(-1,1))
            var rot:=Vector3(rng.randf_range(-.4,.4),rng.randf_range(-PI,PI),rng.randf_range(-.5,.5))
            _box(pile,q,Vector3(rng.randf_range(.35,.8),.19,rng.randf_range(.3,.7)),["#8b5943","#65706d","#b08a5a","#4c5454"][j%4],rot)
        for j in range(3):
            var tire:=TorusMesh.new()
            tire.inner_radius=.20
            tire.outer_radius=.35
            tire.rings=18
            tire.ring_segments=8
            _piece(pile,tire,Vector3(-.8+j*.7,.40,.65), "#292b2d",Vector3(.4,j*.7,.3))
        var blocker:=StaticBody3D.new()
        pile.add_child(blocker)
        var shape:=CollisionShape3D.new()
        var box:=BoxShape3D.new()
        box.size=Vector3(2.5,1.0,2.3)
        shape.shape=box
        shape.position.y=.50
        blocker.add_child(shape)
    # First chassis is a visible story prop, not yet an assembled/driveable car.
    var chassis:=Node3D.new()
    chassis.name="BareChassis"
    add_child(chassis)
    chassis.global_position=garage.to_global(Vector3(-5,0,-6))
    chassis.global_rotation.y=garage.global_rotation.y
    _box(chassis,Vector3(0,.35,0),Vector3(1.55,.18,3.8),"#925e42")
    for x in [-.73,.73]:
        _box(chassis,Vector3(x,.66,0),Vector3(.12,.48,3.2),"#a37250")
        for z in [-.92,.9]:_box(chassis,Vector3(x,1.05,z),Vector3(.10,.82,.10),"#925e42",Vector3(.18,0,0))
    _box(chassis,Vector3(0,1.46,0),Vector3(1.35,.10,1.9),"#925e42")
func _make_grid() -> void:
    # Meter-based local yard routing, with clearance for the hero capsule.
    grid.region=Rect2i(-12,-20,25,20)
    grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    for x in range(-12,13):
        for z in range(-20,0):
            var cell:=Vector2i(x,z)
            var solid:=x<=1 and z<=-12
            solid=solid or (absf(x+5)<2 and absf(z+6)<3)
            for p in PILES:
                solid=solid or (absf(x-p.x)<2.0 and absf(z-p.z)<1.9)
            if solid:grid.set_point_solid(cell)
func _local_cell(p: Vector3) -> Vector2i:
    return Vector2i(roundi(p.x),roundi(p.z))
func _route(from: Vector3,to: Vector3) -> Array[Vector3]:
    var out: Array[Vector3]=[]
    var a:=_local_cell(garage.to_local(from))
    var b:=_local_cell(to)
    if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):return out
    if grid.is_point_solid(a) or grid.is_point_solid(b):return out
    for cell in grid.get_id_path(a,b):
        out.append(garage.to_global(Vector3(cell.x,.05,cell.y)))
    if not out.is_empty():out.pop_front()
    return out
func request(id: String) -> bool:
    if not targets.has(id) or not bool(player.get("controls_enabled")):return false
    var entry: Dictionary=targets[id]
    var local: Vector3=entry["approach"]
    var end:=garage.to_global(local)
    target=id
    if player.global_position.distance_to(end)<1.15:
        _arrive()
        return true
    var path:=_route(player.global_position,local)
    if path.is_empty():player.call("set_destination",end)
    else:player.call("set_waypoints",path)
    return true
func cancel() -> void:
    target=""
func _physics_process(_delta: float) -> void:
    if target.is_empty():return
    if not bool(player.get("controls_enabled")):
        cancel()
        return
    var entry: Dictionary=targets[target]
    var end:=garage.to_global(entry["approach"])
    if player.global_position.distance_to(end)<.7:_arrive()
    elif not bool(player.get("has_destination")):cancel()
func _arrive() -> void:
    var id:=target
    target=""
    player.call("cancel_destination")
    if id=="Owner":
        if stage==0:
            dialogue_index=0
            hud().call("_open","Разговор")
        else:
            message="Покопайся в кучах — там ещё может быть что-нибудь полезное."
            hud().call("_open","Свалка")
    elif stage==0:
        message="Сначала поговори с владельцем свалки."
        hud().call("_open","Свалка")
    else:
        message=search(id)
        hud().call("_open","Свалка")
func advance_dialogue() -> void:
    if dialogue_index<0:return
    dialogue_index+=1
    if dialogue_index>=DIALOGUE.size():
        dialogue_index=-1
        if stage==0:
            stage=1
            _save()
        hud().call("_close")
    else:hud().call("_open","Разговор")
func quest_text() -> String:
    if stage==0:return "Поговори с владельцем свалки."
    if stage==1:return "Обыщи одну из трёх куч хлама."
    return "Первая деталь найдена. Обыщи оставшиеся кучи: "+str(searched.size())+" / 3."
func search(id: String) -> String:
    if stage==0 or not id.begins_with("Pile") or not targets.has(id):return "Поиск пока недоступен."
    if searched.has(id):return "Эта куча уже обыскана."
    var part: Dictionary=PARTS[randi_range(0,PARTS.size()-1)]
    var item: Dictionary={"id":part["id"],"name":part["name"],"condition":randi_range(25,75),"source":id}
    items.append(item)
    searched.append(id)
    stage=2
    player.set("xp",int(player.get("xp"))+10)
    _save()
    return "Найдено: "+str(item["name"])+" · состояние "+str(item["condition"])+"%.\nПредмет добавлен в инвентарь."
func set_profile(name_value: String,region: String,outfit: int,hair: int) -> bool:
    var cleaned:=name_value.strip_edges()
    if cleaned.length()<2 or cleaned.length()>32:return false
    if region.length()<2 or region.length()>3 or not region.is_valid_int() or int(region)<=0:return false
    profile={"name":cleaned,"region":region,"outfit":posmod(outfit,4),"hair":posmod(hair,4)}
    player.call("apply_appearance",profile["outfit"],profile["hair"])
    _save()
    return true
func capture() -> Dictionary:
    return {"version":1,"profile":profile.duplicate(true),"stage":stage,"items":items.duplicate(true),"searched":searched.duplicate(),"stats":{"age":player.get("age"),"level":player.get("level"),"xp":player.get("xp"),"xp_goal":player.get("xp_goal"),"rubles":player.get("rubles"),"vossens":player.get("vossens")}}
func _save() -> void:
    if save_blocked:
        save_status="Сохранение недоступно: файл более новой версии."
        return
    if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().is_empty():return
    var err:=Saves.write(SAVE_PATH,capture())
    save_status="Прогресс сохранён" if err==OK else "Не удалось сохранить прогресс."
func _restore() -> void:
    var data:=Saves.read(SAVE_PATH)
    if bool(data.get("unsupported",false)):
        save_blocked=true
        save_status="Сохранение из более новой версии."
        return
    if data.is_empty():return
    profile=data["profile"]
    stage=clampi(int(data.get("stage",0)),0,2)
    items=data["items"]
    searched=data["searched"]
    var stats: Dictionary=data["stats"]
    for key in ["age","level","xp","xp_goal","rubles","vossens"]:
        if stats.has(key):player.set(key,maxi(0,int(stats[key])))
    player.call("apply_appearance",int(profile.get("outfit",0)),int(profile.get("hair",0)))
