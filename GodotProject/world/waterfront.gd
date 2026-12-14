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
var boats := []
var slider: Node3D

func setup(view) -> void:
    ui = view
    east = ui.world.get_node("East")
    name = "Waterfront"
    ui.world.add_child(self)
    _beach()
    _rides()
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
    var sites := [Vector2(-124,58),Vector2(-117,58),Vector2(-87,58),Vector2(-141,58),Vector2(-172,58),Vector2(-201,58),
        Vector2(22,11),Vector2(29,11),Vector2(25,19),Vector2(19,27),Vector2(28,27)]
    var types := ["БАР","ШАУРМА","ХОТ-ДОГИ","МОРОЖЕНОЕ","КАФЕ","ЛИМОНАД","БАР","КАФЕ","ПИЦЦА","КОФЕ","КАРАОКЕ"]
    var ids: Array = ui.story.district.FOOD.keys()
    for i in sites.size():
        var pos: Vector2=sites[i]
        var shop := _group(Vector3(pos.x,-5.7 if i<6 else 0.,pos.y))
        shop.name=ids[i]
        var tint: String = ["#138f92","#cf543a","#e09a25","#cc5680","#38759d","#78a440"][i%6]
        if i>=6:_box(shop,Vector3(0,.045,1.35),Vector3(6,.09,6.1),"#9c9284")
        var point := shop.position+Vector3.UP*2.35
        ui.story.trade.sites[ids[i]]=point
        ui.places.append({"caption":ids[i],"target":shop,"center":point,"corners":PackedVector3Array([point+Vector3.UP*(3. if i==3 else .4)])})
        if i==3:
            _round(shop,Vector3(0,3.17,0),.09,1.65,"#d68738",.78)
            for k in 3:
                _round(shop,Vector3(0,4.1+k*.31,0),.85-.18*k,.4,["#fa8da9","#ffefcd","#9be0ca"][k],.68-.19*k)
        _round(shop,Vector3(-1.3,.46,3.26),.09,.92,STEEL)
        _round(shop,Vector3(-1.3,.94,3.26),.73,.11,WOOD)
        for side in [-1,1]:
            _round(shop,Vector3(-1.3+side,.29,3.26),.32,.58,tint)
        _person(shop.position+Vector3(1,.08,2.52),"guest",["#427da1","#dc6943",SUN][i%3])
        _box(shop,Vector3(0,1,0),Vector3(5,2,2.6),tint)
        _box(shop,Vector3(0,1.43,1.31),Vector3(4.4,.95,.1),STEEL)
        _box(shop,Vector3(0,.98,1.52),Vector3(5,.12,.58),WOOD)
        _box(shop,Vector3(0,2.23,0),Vector3(5.4,.5,3),tint)
        for k in 10:
            _box(shop,Vector3(-2.25+k*.5,2,1.93),Vector3(.5,.12,1),tint if k%2 else "#fff2cd").rotation.x=.22
        var sign := Label3D.new()
        sign.text = types[i]+" · "+str(ids[i]).to_upper()
        sign.pixel_size = .006
        sign.position = Vector3(0,2.28,1.52)
        shop.add_child(sign)
        east._solid(shop,Vector3(0,1.24,0),Vector3(5.4,2.48,3))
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
    _sail()
    for person in residents:
        var t: float = clock + person.origin.x
        var body: Node3D = person.body
        if person.action=="walk":
            body.position.x = person.origin.x + 2.3*sin(t*.5)
            body.rotation.y = PI*.5*signf(cos(t*.5))
            person.legs[0].rotation.x = .42*sin(t*5)
            person.legs[1].rotation.x = -.42*sin(t*5)
        elif person.action=="guest":
            body.position.z=person.origin.z+1.35*smoothstep(.15,.95,sin(t*.45))
            body.rotation.y=PI if cos(t*.45)<0 else 0.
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

func _rider(parent: Node3D, at: Vector3, color: String) -> Node3D:
    _person(Vector3.ZERO,"rider",color)
    var person = residents.pop_back()
    var rider: Node3D = person.body
    rider.reparent(parent,false)
    rider.position=at
    rider.scale=Vector3.ONE*.85
    return rider

func _rides() -> void:
    var slide := _group(Vector3(-156,-7.12,78))
    _box(slide,Vector3(0,.42,0),Vector3(4,.9,11),"#18bcb1")
    _box(slide,Vector3(0,2.5,-3.9),Vector3(3.9,5,2.3),SUN)
    for k in 10:
        _box(slide,Vector3(0,.5+k*.46,-5.1),Vector3(1.7,.14,.42),STEEL)
    _box(slide,Vector3(0,2.86,.8),Vector3(3.1,.4,8.35),"#469ee5").rotation.x=.53
    for side in [-1,1]:
        _box(slide,Vector3(side*1.63,3.25,.8),Vector3(.58,.94,8.5),"#eb5545").rotation.x=.53
        _round(slide,Vector3(side*1.57,5.25,-3.74),.44,2.38,"#ffdf40")
    _box(slide,Vector3(0,6.44,-3.74),Vector3(4,.51,1.1),"#ed5247")
    slider=_rider(slide,Vector3.ZERO,"#663780")
    slider.rotation.x=-1.05
    for i in 2:
        var dock := _group(Vector3(-191+64*i,-7.12,85))
        _box(dock,Vector3(0,.51,-8),Vector3(2,.32,19),WOOD)
        for k in 7:
            _round(dock,Vector3(-.84,.5,-16+k*2.8),.13,1.84,STEEL)
        var boat := _group(dock.position)
        var tint: String = ["#ee4935","#1bbacf"][i]
        _box(boat,Vector3(0,.35,0),Vector3(2.15,.85,4.35),"#f9f1dc")
        _box(boat,Vector3(0,.6,0),Vector3(2.24,.24,4.42),tint)
        _box(boat,Vector3(0,1.12,-.84),Vector3(1.88,.75,.22),STEEL).rotation.x=.43
        _rider(boat,Vector3(0,.34,0),tint)
        var tow := Node3D.new()
        boat.add_child(tow)
        _box(tow,Vector3(0,.53,4.8),Vector3(.055,.055,5.6),"#eeeadd")
        for side in [-1,1]:
            _box(tow,Vector3(side*1.65,.095,4),Vector3(.32,.08,5),"#c9faf3").rotation.y=side*.28
        if i==0:
            _box(tow,Vector3(0,.18,7.8),Vector3(1.93,.15,.61),"#ef5936")
            _rider(tow,Vector3(0,.24,7.8),"#53c7fb").rotation.x=.27
        else:
            _round(tow,Vector3(0,.48,9.7),.56,4.7,"#ffdc1c").rotation.x=PI*.5
            _round(tow,Vector3(0,.77,7.31),.48,1.1,SUN,.24).rotation.x=-.5
            for j in 4:
                _rider(tow,Vector3(0,.6,8.23+j),"#e26837" if j%2 else STEEL)
        boats.append({"boat":boat,"tow":tow,"dock":dock,"guest":_rider(dock,Vector3.ZERO,tint)})
    _sail()

func _sail() -> void:
    var u := fmod(clock,8.)/3.
    slider.visible=u<1.
    slider.position=Vector3(0,5.56-4.1*u*u,-2.62+7.13*u*u)
    for i in boats.size():
        var trip: Dictionary=boats[i]
        var time := fmod(clock+i*24.,54.)
        var angle := TAU*clampf((time-10.)/40.,0.,1.)
        var boat: Node3D=trip.boat
        boat.position=trip.dock.position+Vector3(23*sin(angle),.08*sin(clock*3.),2+19*(1-cos(angle)))
        boat.rotation.y=atan2(-23*cos(angle),-19*sin(angle))
        trip.tow.visible=time>=10. and time<50.
        trip.guest.visible=not trip.tow.visible
        trip.guest.position=Vector3(0,.67,1.-8.*(1.-smoothstep(0.,10.,time)) if time<10. else 1.-2.*(time-50.))
