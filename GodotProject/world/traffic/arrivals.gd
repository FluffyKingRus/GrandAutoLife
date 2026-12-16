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
    put("Рынок",story.delivery_point("Рынок"))
    put("Автомойка",marker(wash,"WashBay2"),PackedVector3Array([marker(wash,"Entry"),marker(wash,"VehicleAccess2")]))
    put("Автосервис",island.to_global(Vector3(4.12,.1,-2.3)),PackedVector3Array([island.to_global(Vector3(4.12,.1,3.5))]))
    put("Шиномонтаж",island.to_global(Vector3(9.45,.1,4.12)),PackedVector3Array([island.to_global(Vector3(5.1,.1,4.12))]))
    put("Переработка",story.delivery_point("Переработка"),PackedVector3Array([marker(plant,"FactoryGate")]))
    put("Гаражи",marker(garage,"RaceMeet"),PackedVector3Array([marker(garage,"Entry")]))
    put("Автосалон",(east.get_node("Showroom") as Node3D).to_global(Vector3(0,.1,6.5)))
    put("Дом бабушки",(east.get_node("Cottage") as Node3D).to_global(Vector3(0,.1,6.5)))
    for spec in east.SITES:
        var node:=east.get_node(str(spec[0])) as Node3D
        var offset:float=float(spec[4])*.5+2.2
        if spec[0]=="АЗС":offset=0.
        put(str(spec[0]),node.to_global(Vector3(0,.1,offset)))
