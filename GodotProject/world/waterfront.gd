extends Node3D
## Beach access follows the western lip of the mainland. Heights are in world metres.
const BEACH := Vector3(-138,-5.7,62)
const PARK := Vector3(19,.105,44)
const FEE := 1500
const STEEL := "#28445a"
const SUN := "#ffb43c"
const WOOD := "#a96237"
var ui
var east
var towing := false
var clock := 0.0
var residents := []

func setup(view) -> void:
    ui = view
    east = ui.world.get_node("East")
    name = "Waterfront"
    ui.world.add_child(self)
    _beach()
    _park()
    preload("res://world/prison_yard.gd").new().build(view)

func _box(parent, at: Vector3, size: Vector3, color: String):
    return east._box(parent,at,size,color)

func _group(at: Vector3) -> Node3D:
    var node := Node3D.new()
    add_child(node)
    node.position = at
    return node

func _round(parent, at: Vector3, radius: float, height: float, color: String, top := -1.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.bottom_radius = radius
    mesh.top_radius = radius if top < 0 else top
    mesh.height = height
    mesh.radial_segments = 12
    var node := MeshInstance3D.new()
    node.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(color)
    node.material_override = mat
    parent.add_child(node)
    node.position = at
    return node

func _beach() -> void:
    for side in [-1,1]:
        for z in range(30,52,5):
            var height := -5.7*smoothstep(29.,55.,z)
            var post := Vector3(-105-1.8*sin((z-29)*.122)+side*3.65,height+.45,z)
            _box(self,post,Vector3(.14,.9,.14),STEEL)
            _box(self,post+Vector3.UP*.35,Vector3(.16,.15,.16),SUN)
    for i in 3:
        var shop := _group(Vector3([-124,-117,-87][i],-5.7,58))
        var tint: String = ["#138f92","#cf543a","#e09a25"][i]
        _box(shop,Vector3(0,1,0),Vector3(5,2,2.6),tint)
        _box(shop,Vector3(0,1.43,1.31),Vector3(4.4,.95,.1),STEEL)
        _box(shop,Vector3(0,.98,1.52),Vector3(5,.12,.58),WOOD)
        _box(shop,Vector3(0,2.23,0),Vector3(5.4,.5,3),tint)
        for k in 10:
            _box(shop,Vector3(-2.25+k*.5,2,1.93),Vector3(.5,.12,1),tint if k%2 else "#fff2cd").rotation.x=.22
        var sign := Label3D.new()
        sign.text = ["БАР","ШАУРМА","ХОТ-ДОГИ"][i]
        sign.pixel_size = .008
        sign.position = Vector3(0,2.28,1.52)
        shop.add_child(sign)
        east._solid(shop,Vector3(0,1,0),Vector3(5,2,2.6))
    for i in 3:
        var booth := _group(Vector3(-97+i*1.9,-5.7,58))
        _box(booth,Vector3(0,1.1,0),Vector3(1.7,2.2,1.6),"#e2efe9")
        _box(booth,Vector3(0,1,.82),Vector3(1.3,1.94,.08),"#338da8")
        _box(booth,Vector3(0,2.25,0),Vector3(1.9,.15,1.8),STEEL)
        east._solid(booth,Vector3(0,1,0),Vector3(1.7,2,1.6))
    var spots := [-211,-203,-188,-181,-175,-152,-145,-139,-125,-119,-113,-97,-91,-85]
    for i in spots.size():
        var base := Vector3(spots[i],-5.7,63)
        var shade := _group(base)
        _round(shade,Vector3(0,1.2,0),.06,2.4,WOOD)
        _round(shade,Vector3(0,2.35,0),1.68,.64,["#dd4736","#1c9eac",SUN][i%3],.09)
        _round(shade,Vector3(0,2.58,0),.68,.26,"#ffefcc",.05)
        _box(shade,Vector3(1,.14,0),Vector3(.85,.25,2.2),"#fff0cc")
        _person(base+Vector3(1,.46,-.8),"rest","#bd855e")
    for x in [-207,-180,-160,-144,-121,-114,-96,-88]:
        _person(Vector3(x,-5.7,60),"walk","#d5a77c")

func _park() -> void:
    var court := _group(PARK)

    for x in [-7,-4,-1]:
        var h: float = 2.45 + (x+7)*.08
        for side in [-1,1]:
            _box(court,Vector3(x+side,h*.5,-2),Vector3(.12,h,.12),STEEL)
        _box(court,Vector3(x,h,-2),Vector3(2.12,.11,.11),SUN)
        _person(PARK+Vector3(x,h-2.05,-2),"pull","#287bb3")
    for side in [-1,1]:
        for z in [-1,1]:
            _box(court,Vector3(2+side*.37,.7,z),Vector3(.11,1.4,.11),STEEL)
        _box(court,Vector3(2+side*.37,1.4,0),Vector3(.12,.12,2.4),SUN)
    _person(PARK+Vector3(2,.54,0),"dip","#cc4e32")
    for x in [5,7]:
        for z in [-3,1]:
            _box(court,Vector3(x,1.3,z),Vector3(.13,2.6,.13),STEEL)
        _box(court,Vector3(x,2.6,-1),Vector3(.13,.13,4.2),STEEL)
    for i in 9:
        _box(court,Vector3(6,2.6,-3+i*.5),Vector3(2,.09,.09),SUN)
        _box(court,Vector3(6,.25+i*.27,-3),Vector3(2,.08,.08),SUN)
    for seat in [Vector2(-13,45),Vector2(-6,43),Vector2(2,47),Vector2(9,51),Vector2(16,54),Vector2(23,53),Vector2(30,51)]:
        var bench := _group(Vector3(seat.x,.105,seat.y))
        bench.rotation.y = -.38 if seat.x>0 and seat.x<15 else .2
        for side in [-1,1]:
            _box(bench,Vector3(side,.3,0),Vector3(.16,.6,.6),STEEL)
        _box(bench,Vector3(0,.61,0),Vector3(2.8,.12,.72),WOOD)
        _box(bench,Vector3(0,.96,-.3),Vector3(2.8,.5,.12),WOOD)
    east._solid(court,Vector3(0,1,0),Vector3(17,2,9))
    _person(PARK+Vector3(-4,.05,2),"walk","#27a17d")

func _person(at: Vector3, action: String, tint: String) -> void:
    var body := _group(at)
    _box(body,Vector3(0,1,0),Vector3(.45,.65,.28),tint)
    _round(body,Vector3(0,1.53,0),.19,.36,tint)
    var legs := []
    for side in [-1,1]:
        var leg := Node3D.new()
        body.add_child(leg)
        leg.position = Vector3(.13*side,.72,0)
        _box(leg,Vector3(0,-.35,0),Vector3(.17,.7,.2),tint)
        legs.append(leg)
        _box(body,Vector3(.31*side,1.63 if action=="pull" else 1,0),Vector3(.14,.84,.15),tint)
    if action=="rest":
        body.rotation.x=PI*.5
    else:
        residents.append({"body":body,"action":action,"origin":at,"legs":legs})

func _process(delta: float) -> void:
    if not is_visible_in_tree():return
    clock += delta
    for person in residents:
        var t: float = clock + person.origin.x
        var body: Node3D = person.body
        if person.action=="walk":
            body.position.x = person.origin.x + 2.3*sin(t*.5)
            body.rotation.y = PI*.5*signf(cos(t*.5))
            person.legs[0].rotation.x = .42*sin(t*5)
            person.legs[1].rotation.x = -.42*sin(t*5)
        else:
            body.position.y = person.origin.y + .2*(1+sin(t*3))

func check_sand(car) -> bool:
    var pos: Vector3 = car.global_position
    if car.water.active or pos.x < -220 or pos.x > -82 or pos.z < 56 or pos.y < -7.1:return false
    var limit := 6.0 if pos.y > -5.86 else 2.5
    car.speed = clampf(car.speed,-limit,limit)
    if pos.y > -6.35:return false
    car.clear_input()
    car.speed = 0.0
    car.lateral_speed = 0.0
    car.set_physics_process(false)
    ui.page = "sand"
    ui.hud.hide()
    ui.show()
    ui.go("sand")
    return true

func prompt() -> void:
    ui._card(Rect2(24,566,592,310),"Машина завязла в песке")
    var free: bool = ui.story.trade.owned.has("Прокат") or ui.player.rubles < FEE
    var price := 0 if free else FEE
    ui._text(ui.list,"Грузовой парк «Прокат» вытащит машину на сухой песок.",22)
    ui._button(ui.list,"Вызвать трактор · "+("бесплатно" if free else "1 500 ₽"),_rescue.bind(price),true)

func _rescue(price: int) -> void:
    if towing or ui.page!="sand":return
    towing = true
    ui._clear()
    var car = ui.story.chassis
    var tractor := _group(Vector3(car.position.x,-5.7,57))
    _box(tractor,Vector3(0,.9,0),Vector3(1.8,1,3.6),"#d9552e")
    _box(tractor,Vector3(0,2,.65),Vector3(1.7,1.4,1.6),STEEL)
    _box(tractor,Vector3(0,2.76,.65),Vector3(2,.16,1.9),SUN)
    for side in [-1,1]:
        for z in [-1,1]:
            var radius := .78 if z>0 else .52
            var wheel := _round(tractor,Vector3(side,radius,z),radius,.5,"#23272b")
            wheel.rotation.z = PI*.5
    var end := Vector3(car.position.x,-5.685,66)
    tractor.position.x = end.x
    var tow := create_tween()
    var hitch := Vector3(car.position.x,-5.7,car.position.z-5)
    tow.tween_property(tractor,"position",hitch,2.0)
    var cable = _box(tractor,Vector3(0,.75,2.65),Vector3(.06,.06,2.3),STEEL)
    cable.visible = false
    tow.tween_callback(cable.show)
    tow.tween_property(tractor,"position",end-Vector3(0,0,5),2.8)
    tow.parallel().tween_property(car,"position",end,2.8)
    await tow.finished
    tractor.queue_free()
    var cost := mini(price,ui.player.rubles)
    ui.player.rubles -= cost
    if not ui.story._save():
        ui.player.rubles += cost
    towing = false
    ui._leave_bay()
