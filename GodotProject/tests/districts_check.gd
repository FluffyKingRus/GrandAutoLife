extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
func _initialize() -> void:
    var scene := (load("res://main.tscn") as PackedScene).instantiate() as Node3D
    root.add_child.call_deferred(scene)
    await process_frame
    await physics_frame
    var districts := scene.get_node("Districts")
    check(int(districts.get("loaded_count"))==4,"Four districts loaded")
    for spec: Dictionary in districts.get_script().get_script_constant_map()["SITES"]:
        var id: String = spec["id"]
        var item := districts.get_node_or_null(id) as Node3D
        check(item!=null,"Missing "+id)
        if item==null:
            continue
        check(absf(item.rotation_degrees.y-(0.0 if id=="recycling_plant_lv5" else 35.0))<.01,"Facing "+id)
        for key in ["SitePaving","PedestrianAccess" if id=="parts_market_lv5" else "Driveway","Entry","Sign"]:
            check(item.find_child(key,true,false)!=null,"Missing "+id+" "+key)
        for key in spec["markers"]:
            check(item.find_child(key,true,false)!=null,"Missing interaction anchor "+str(key))
        for key in spec["solids"]:
            var m := item.find_child(key,true,false)
            check(m!=null and m.find_children("*","StaticBody3D",true,false).size()==1,"Collision "+str(key))
    # Lock approved world layout: new wash must not displace any existing business.
    var service := scene.get_node_or_null("ReferenceLayer/island_lv5") as Node3D
    check(service!=null and service.position.distance_to(Vector3(-45,0,-7))<.01,"Service placement unchanged")
    var wash := districts.get_node_or_null("car_wash_lv5") as Node3D
    check(wash!=null and wash.position.distance_to(Vector3(-34,0,29))<.01,"Wash on separate coastal island")
    if wash:
        var p1:=wash.find_child("DryingParking1",true,false) as Node3D
        var p2:=wash.find_child("DryingParking2",true,false) as Node3D
        check(p1!=null and p2!=null,"Two drying parking spaces")
        if p1 and p2:check(p1.position.distance_to(p2.position)>2.6,"Separate drying bays")
    var coop_site := districts.get_node_or_null("garage_coop_lv5") as Node3D
    check(coop_site!=null and coop_site.position.distance_to(Vector3(-8,0,14))<.01,"Cooperative placement unchanged")
    var market := districts.get_node_or_null("parts_market_lv5")
    if market:
        check(market.find_child("Parking1",true,false)==null and market.find_child("Driveway",true,false)==null,"Market is pedestrian only")
        check(market.find_child("PedestrianEntry1",true,false)!=null,"Pedestrian access")
        check(market.find_child("MarketRoofDetails",true,false)!=null,"Permanent market hall and roof equipment")
        var tents:=market.find_children("MarketTent*","Node3D",true,false)
        check(tents.size()>=3,"Market stalls added")
        var left:=false
        var right:=false
        for tent in tents:
            if String(tent.name)=="MarketTents":continue
            left=left or tent.position.x<0
            right=right or tent.position.x>0
        check(left and right,"Market stalls on both sides")
    var factory := districts.get_node_or_null("recycling_plant_lv5")
    if factory:
        check(factory.find_children("StackSmoke","CPUParticles3D",true,false).size()==2,"Two smoke stacks")
    var coop := districts.get_node_or_null("garage_coop_lv5")
    if coop:
        for i in range(1,7):
            check(coop.find_child("Garage_1_"+str(i),true,false)!=null,"Rear garage "+str(i))
        for i in range(1,7):
            check(coop.find_child("Garage_2_"+str(i),true,false)!=null,"Front garage "+str(i))
    var rail := scene.get_node("Railway")
    rail.set_process(false)
    var cars: Array = rail.get("consist")
    check(cars.size()==3 and float(rail.get("length"))>90.0,"Freight train and rail")
    if cars.size()==3:
        var first: Node3D = cars[0]
        var before := first.position
        rail.call("advance",8.0)
        check(first.position.distance_to(before)>10.0,"Train moves along rail")
        for i in range(1,3):
            var a: Node3D = cars[i-1]
            var b: Node3D = cars[i]
            check(a.position.distance_to(b.position)>6.0 and a.position.distance_to(b.position)<6.9,"Consist spacing")
    check(rail.find_child("RailTunnelPortal",true,false)!=null,"Dedicated rail portal")
    check(float(rail.get("length"))-float(rail.get("portal_distance"))>27.0,"Tunnel hides entire consist")
    if cars.size()==3:
        rail.set("clock",3.0+(float(rail.get("length"))-4.0-17.0)/4.4)
        rail.call("advance",0.0)
        check(not cars[0].visible and not cars[1].visible and not cars[2].visible,"All cars behind portal at destination")
    print("DISTRICTS_CHECK ",failures," failures")
    quit(1 if failures else 0)
