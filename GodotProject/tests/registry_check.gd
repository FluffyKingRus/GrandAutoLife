extends SceneTree
var failures:=0
func check(ok:bool,label:String):
    if not ok:
        push_error(label)
        failures+=1

func _initialize():
    var town=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(town)
    await process_frame
    await process_frame
    var u=town.get_node("GameUI/Locations")
    var civic=town.get_node("Civic")
    var s=town.get_node("Story")
    var p=s.player
    s.set_profile("Тест","777",0,0)
    u.hud._close()
    if u.page=="intro":u._finish_intro()
    s.stage=2
    p.rubles=100000
    s.business.first_sale=true
    var r=s.registry
    var d=r.data
    u.go("town")
    for place in ["МРЭО","Тюрьма","Мои гаражи","Штрафстоянка"]:u._visit(place)
    u.go("garage")
    s.business.needs_shell=true
    var cash=p.rubles
    s.business_action("shell1")
    check(s.business.needs_shell and p.rubles==cash,"Tier gate")
    var test_fleet=s.Fleet.new()
    var early:Array=[0]
    test_fleet.counts={"classic":1}
    for i in 3:
        var restored=s.Fleet.new()
        restored.restore(test_fleet.snapshot())
        restored.draw(0)
        check(not early.has(restored.model),"First four budget models are distinct")
        early.append(restored.model)
        restored.counts[s.Fleet.IDS[restored.model]]=1
        test_fleet=restored
    check(early.size()==4 and test_fleet.built(0)==4,"All four early models covered")
    for tier in 3:
        for id in s.Fleet.TIERS[tier]:
            test_fleet.choose(id,false)
            test_fleet.choose(7,true)
            var restored=s.Fleet.new()
            restored.restore(test_fleet.snapshot())
            check(not restored.shell_pool(tier).has(id),"Last shell excluded across save and used car")
            restored.draw(tier)
            check(restored.model!=id and restored.shell_pool(tier).has(id),"A-B-A allowed")
    var initial=s.fleet.snapshot()
    s.fleet.counts={"fourteen":10}
    s.reputation=6000
    s.fleet.choose(5,false)
    s.business_action("shell2",5)
    check(s.business.needs_shell and p.rubles==cash,"No repeat premium selection or charge")
    s.business_action("shell2",8)
    check(s.fleet.model==8 and p.rubles==cash-3200,"Other premium available")
    s.business.needs_shell=true
    s.fleet.restore(initial)
    s.reputation=0
    p.rubles=cash
    s.fleet.counts={"classic":9,"nine":1}
    s.business_action("shell1")
    check(not s.business.needs_shell and p.rubles==cash-1200,"Ten cheap builds")
    s.install_used_car(70,"test")
    s.fleet.award(s)
    s._rebuild_car()
    u.go("registry")
    u._registry("issue")
    var plate=d.active.plate
    var first_id=d.active.id
    await process_frame
    check(plate.ends_with("777") and d.active.issued,"Free first number")
    u._registry("digits","V")
    check(p.vossens==19 and d.active.plate==plate and d.active.candidate.substr(4)==plate.substr(4),"Paid digits")
    await process_frame
    await process_frame
    var save:Button=u.list.find_child("SaveCandidate",true,false)
    var remove:Button=u.list.find_child("RemovePlate",true,false)
    var spin:Button=u.list.find_child("SpinPlate",true,false)
    check(save.get_parent()==remove.get_parent() and save.get_parent() is HBoxContainer and save.get_global_rect().end.x<=remove.get_global_rect().position.x,"Collection actions share a row")
    check(u.sheet.scroll_vertical==0 and u.sheet.get_global_rect().encloses(spin.get_global_rect()),"Repeat spin visible without scrolling")
    check(spin.text.contains("Крутить ещё") and spin.text.contains("1 V"),"Repeat price")
    spin.pressed.emit()
    check(p.vossens==18 and d.active.plate==plate and d.active.candidate.substr(4)==plate.substr(4),"Repeat digits charges once and keeps region")
    u.list.find_child("SaveCandidate",true,false).pressed.emit()
    for mode in ["all","digits","letters"]:
        var before_spin = p.rubles
        u._registry(mode,"R")
        check(p.rubles==before_spin-3000 and d.plates.size()==1,"Ruble price: "+mode)
        check(d.active.candidate.ends_with("777"),"Region stays fixed: "+mode)
    u._registry("accept")
    var keep=d.active.plate
    check(d.plates.has(plate),"Keep previous")
    u.go("special")
    var fee=p.rubles
    u._registry("sell_plate",plate)
    check(p.rubles==fee,"Special locked")
    s.trade.owned["Рынок"]=true
    s.firms.set_level(s,"Рынок",2)
    u._registry("sell_plate",plate)
    u._registry("sell_plate",plate)
    check(p.rubles==fee+r.price(plate),"One plate sale")
    for page in u.Park.TITLES:
        u.go(page)
        await process_frame
    u.go("tasks")
    for i in 13:u._expand(i)
    u.go("park")
    u._registry("box",0)
    u._registry("store",1)
    check(s.business.needs_shell and r.parked(1),"Garage")
    u.go("garage")
    s.business_action("shell")
    s.install_used_car(82,"test")
    s.fleet.award(s)
    s._rebuild_car()
    s.trade.prepared["Автомойка"]=true
    u.go("park")
    u._registry("select",first_id)
    check(d.active.plate==keep and d.cars.size()==1 and s.trade.prepared.is_empty(),"Swap data")
    civic.sync()
    check(s.chassis.has_node("Plates") and civic.fleet.get_child_count()==1,"Physical fleet")
    var raw=JSON.parse_string(JSON.stringify(s.capture()))
    r.data=raw.registry
    d=r.data
    u.go("town")
    u._drive()
    check(s.is_driving(),"Enter before incident")
    s.business.first_sale=false
    var protected_id:int=d.active.id
    var protected_model:int=s.fleet.model
    var protected_parts:Array=s.installed.duplicate(true)
    var parked_count:int=d.cars.size()
    await civic.seize(true)
    r.penalty(s,true)
    check(s.is_driving() and not civic.pending and d.jail=="","No pedestrian sentence before first sale")
    check(d.active.id==protected_id and s.fleet.model==protected_model and d.cars.size()==parked_count and not s.business.needs_shell and s.installed==protected_parts,"No confiscation, replacement or loss of the tutorial car")
    s.business.first_sale=true
    await civic.seize(true)
    check(not s.is_driving() and u.page=="jail","Stop driving on sentence")
    check(s.business.needs_shell and d.cars.back().deadline==-1,"Pending sentence")
    var age=p.age
    u.go("town")
    check(u.page=="jail","Jail screen")
    u._registry("release")
    check(p.age==age+1 and d.cars.back().deadline==s.economy.day()+15,"15 days after release")
    var before=p.rubles
    var held:Dictionary=d.cars.back().duplicate(true)
    r.act(s,"redeem",first_id)
    check(p.rubles==before-5500 and not s.business.needs_shell,"Impound bill")
    check(int(d.active.id)==int(held.id) and s.fleet.model==int(held.model) and s.fleet.paint==int(held.paint) and s.installed==held.parts and d.active.plate==held.plate,"Redeem activates exact vehicle")
    check(d.cars.size()==1 and not d.cars.any(func(row):return int(row.id)==int(held.id)),"No duplicate reclaimed vehicle")
    r.act(s,"redeem",first_id)
    check(p.rubles==before-5500,"No second impound payment")
    civic.sync()
    for parked in civic.fleet.get_children():check(not parked.get_children().any(func(node):return node is Label3D),"No floating registry ID")
    d.fine=2950
    check(not r.charge_damage(0) and d.fine==3000,"Old threshold retired")
    d.fine=9000
    check(not r.charge_damage(7) and d.fine==9500,"Below impound threshold")
    check(r.charge_damage(7) and d.fine==10000,"Impound at exactly 10000")
    r.penalty(s,false)
    s.economy.advance(14*240)
    r.day(s)
    check(d.cars.size()==2,"Held until day 15")
    s.economy.advance(240)
    r.day(s)
    check(d.cars.size()==1 and d.plates.has(keep) and d.lost==1,"Scrap and recover plate")
    r.act(s,"select",d.cars.front().id)
    check(s.trade.prepared.has("Автомойка"),"Restore second vehicle")
    r.act(s,"issue")
    r.act(s,"all","V")
    var paid=d.active.candidate
    s.trade.transact(s,"Автосалон","sell",s.trade.price(s,"Автосалон"))
    civic.sync()
    check(paid!="" and d.plates.has(paid),"Keep paid draw after sale")
    check(town.get_node("Traffic").cars[0].has_node("Resold"),"Sold car in traffic")
    # Reproduce the reported yellow/green pair at the handover point.
    p.rubles+=20000
    s.fleet.choose(0,true)
    s.fleet.paint=3
    s.install_used_car(71,"test")
    s._rebuild_car()
    var yellow_id:int=int(d.active.id)
    var yellow_parts:Array=s.installed.duplicate(true)
    d.fine=1000
    r.penalty(s,false)
    check(s.business.needs_shell,"Yellow car impounded")
    s.fleet.choose(0,true)
    s.fleet.paint=4
    s.install_used_car(82,"test")
    s._rebuild_car()
    var green_id:int=int(d.active.id)
    var green_parts:Array=s.installed.duplicate(true)
    s.chassis.global_position=Vector3(100,.15,-35)
    u.go("impound")
    u._registry("redeem",yellow_id)
    check(int(d.active.id)==yellow_id and s.fleet.paint==3 and s.installed==yellow_parts,"Yellow car is active, not green")
    var stored:Array=d.cars.filter(func(row):return int(row.id)==green_id)
    check(stored.size()==1,"Green vehicle kept once")
    if stored.size()==1:
        var row:Dictionary=stored[0]
        check(int(row.paint)==4 and row.parts==green_parts,"Green vehicle identity preserved")
        var pos:Array=row.state.position
        check(Vector2(pos[0],pos[2]).distance_to(Vector2(s.chassis.global_position.x,s.chassis.global_position.z))>=4.6,"Separate physical positions after reclaim")
    check(not d.cars.any(func(row):return int(row.id)==yellow_id),"Returned car is not also parked")
    u.go("club")
    u._club_action("watch",-1)
    u._skip_club()
    check(s.club.opened==10 and s.club.reserve.is_empty(),"Spectator")
    town.queue_free()
    await process_frame
    print("REGISTRY_CHECK ",failures," failures")
    quit(1 if failures else 0)
