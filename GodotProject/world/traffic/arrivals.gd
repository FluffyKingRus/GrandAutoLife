extends RefCounted
## Explicit arrival points, separate from roof positions used for map labels.
var entries:Dictionary={}

func put(id:String,point:Vector3,via:PackedVector3Array=PackedVector3Array()) -> void:
    entries[id]={"point":point,"via":via}

func point(id:String) -> Vector3:
    return entries[id].point

func approach(id:String) -> PackedVector3Array:
    var points:PackedVector3Array=entries[id].via.duplicate()
    points.append(point(id))
    return points

func marker(site:Node3D,id:String) -> Vector3:
    var anchor:=site.find_child(id,true,false) as Node3D
    return anchor.global_position

func configure(world:Node3D,story) -> void:
    var island:=world.get_node("ReferenceLayer/island_lv5") as Node3D
    var wash:=world.get_node("Districts/car_wash_lv5") as Node3D
    var plant:=world.get_node("Districts/recycling_plant_lv5") as Node3D
    var garage:=world.get_node("Districts/garage_coop_lv5") as Node3D
    var yard:=world.get_node("GarageBlockout") as Node3D
    var east:=world.get_node("East") as Node3D
    put("Свалка",yard.to_global(Vector3(5.5,.1,1.)))
    var gate:=yard.to_global(Vector3(5.5,.1,0))
    put("Склад",yard.to_global(Vector3(.5,.1,-11)),PackedVector3Array([gate,yard.to_global(Vector3(-.6,.1,-4))]))
    put("Покрасочная",yard.to_global(preload("res://game/paint.gd").STOP),PackedVector3Array([gate,yard.to_global(Vector3(-1,.1,-4))]))
    put("Рынок",story.delivery_point("Рынок"))
    put("Автомойка",marker(wash,"WashBay2"),PackedVector3Array([marker(wash,"Entry"),marker(wash,"VehicleAccess2")]))
    put("Автосервис",island.to_global(Vector3(4.12,.1,-2.3)),PackedVector3Array([island.to_global(Vector3(4.12,.1,3.5))]))
    put("Шиномонтаж",island.to_global(Vector3(9.45,.1,4.12)),PackedVector3Array([island.to_global(Vector3(5.1,.1,4.12))]))
    put("Переработка",story.delivery_point("Переработка"),PackedVector3Array([marker(plant,"FactoryGate")]))
    put("Гаражи",marker(garage,"RaceMeet"),PackedVector3Array([marker(garage,"Entry")]))
    put("Автосалон",(east.get_node("Showroom") as Node3D).to_global(Vector3(0,.1,6.5)))
    put("Дом бабушки",story.first_buyer_point())
    for spec in east.SITES:
        if spec[0]=="Склад":continue
        var node:=east.get_node(str(spec[0])) as Node3D
        var offset:float=float(spec[4])*.5+2.2
        if spec[0]=="АЗС":offset=0.
        put(str(spec[0]),node.to_global(Vector3(0,.1,offset)))

## Arrival zones are world geometry, not a screen decision. Keep existing service
## rectangles, approach distances and precedence exactly as in the shipped game.
func tunnel_at(position:Vector3) -> String:
    var point:=Vector2(position.x,position.z)
    if point.distance_to(Vector2(-45,-109))<7:return "Переезд"
    if point.distance_to(Vector2(-25,-99))<7:return "Гонки"
    return ""

func detect(world:Node3D,story,destination:String,buyer_visible:bool) -> String:
    var car: Node3D=story.chassis
    var site:=world.get_node("ReferenceLayer/island_lv5") as Node3D
    var local:=site.to_local(car.global_position)
    var spot:=""
    if local.z<-.4 and local.z>-4.7 and absf(local.x)<5.9:spot="Автосервис"
    elif absf(local.x-9.45)<1.45 and absf(local.z-4.12)<1.24:spot="Шиномонтаж"
    else:
        var wash:Node=world.get_node("Districts/car_wash_lv5")
        for i in 3:
            var anchor:=wash.find_child("WashBay"+str(i+1),true,false) as Node3D
            if anchor.global_position.distance_to(car.global_position)<2.05:spot="Автомойка"
    if car.global_position.distance_to(preload("res://world/civic.gd").DRIVE)<1.65:spot="МРЭО"
    if absf(car.global_position.x-104)<2. and car.global_position.z>-.7 and car.global_position.z<14.4:spot="Мои гаражи"
    var tunnel:=tunnel_at(car.global_position)
    if tunnel!="":spot=tunnel
    if spot=="" and entries.has("Покрасочная") and car.global_position.distance_to(point("Покрасочная"))<2.8:spot="Покрасочная"
    if spot=="" and buyer_visible and story.first_buyer_near():spot="Дом бабушки"
    if spot=="" and destination!="" and entries.has(destination) and destination not in story.trade.PREP and destination not in story.DELIVERY and (destination!="Дом бабушки" or story.business.first_sale or story.first_buyer_near()) and car.global_position.distance_to(point(destination))<3.5:spot=destination
    if spot=="" and story.car_at_delivery("Рынок"):spot="Рынок"
    if spot=="" and destination in story.DELIVERY and story.car_at_delivery(destination):spot=destination
    return spot
