extends SceneTree
const Store=preload("res://game/save_store.gd")
const Paint=preload("res://game/paint.gd")
const Registry=preload("res://game/registry.gd")
var failures:=0
func check(ok:bool,label:String):
    if not ok:
        push_error(label)
        failures+=1

# Fail at commit time, after mutations, without touching any player's save.
class WriteFailure:
    var live
    var writes:=0
    var save_status:="write failed"
    func _init(story):
        live=story
    func _get(key:StringName):
        return live.get(key)
    func _set(key:StringName,value) -> bool:
        live.set(key,value)
        return true
    func can_roll():return live.can_roll()
    func component_condition(id):return live.component_condition(id)
    func car_at_delivery(id):return live.car_at_delivery(id)
    func capture():return live.capture()
    func _save():
        writes+=1
        return false

func _initialize():
    var r:=Registry.new()
    r.data.region="777"
    for mode in ["digits","letters","all"]:
        for i in 3000:
            var plate:=r.generate("А001КК777",mode)
            check(r.valid_plate(plate) and plate.ends_with("777"),mode)
    r.data.active.plate="Г123АА77"
    r.data.active.candidate="A123АА77"
    r.data.cars=[{"plate":"А123АА77","deadline":5}]
    r.data.sold=[{"plate":"Т456ГА124"}]
    r.data.plates=["А123АА77","В222СС99"]
    r.migrate_plates()
    var unique:Dictionary={}
    for p in r.data.plates+[r.data.active.plate,r.data.active.candidate,r.data.cars[0].plate,r.data.sold[0].plate]:
        check(r.valid_plate(p) and not unique.has(p),"Unique "+p)
        unique[p]=true
    check(r.data.cars[0].plate=="А123АА77" and r.data.plates[1]=="В222СС99" and r.data.sold[0].plate=="Т456АА124","Keep valid parts")
    var once:=r.data.duplicate(true)
    r.migrate_plates()
    check(once==r.data,"Idempotent")
    var town=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(town)
    await process_frame
    await physics_frame
    var s=town.get_node("Story")
    var ui=town.get_node("GameUI/Locations")
    s.set_profile("Тест","777",0,0)
    ui.hud._close()
    if ui.page=="intro":ui._finish_intro()
    s.stage=2
    s.business.first_sale=true
    s.fleet.choose(0,true)
    s.install_used_car(71,"test")
    s._rebuild_car()
    s.player.rubles=10000
    var id:=int(s.registry.data.active.id)
    var events:=[]
    s.sound_requested.connect(func(cue):events.append(cue))
    s.fleet.paint=4
    Paint.apply(s,3,id)
    check(s.player.rubles==10000 and s.fleet.paint==4,"Remote rejected")
    s.chassis.global_position=ui.arrivals.point("Покрасочная")
    ui._visit("Покрасочная")
    var preview_buttons=ui.list.find_children("*","Button",true,false)
    var selected:=false
    for b in preview_buttons:
        if b.text.begins_with("Золотой"):
            b.pressed.emit()
            selected=true
    check(selected and s.player.rubles==10000 and s.fleet.paint==4,"Preview is free")
    var parts=s.installed.duplicate(true)
    s.player.rubles=0
    Paint.apply(s,3,id)
    check(s.player.rubles==0 and s.fleet.paint==4,"Insufficient funds")
    s.player.rubles=10000
    var before:int=s.trade.price(s,"Автосалон")
    Paint.apply(s,3,id+1)
    s.save_blocked=true
    Paint.apply(s,3,id)
    s.save_blocked=false
    check(s.player.rubles==10000 and events.is_empty(),"Wrong id and blocked save")
    var broken:=WriteFailure.new(s)
    var journal=s.economy.journal.duplicate(true)
    check(Paint.apply(broken,3,id)=="write failed" and broken.writes==1,"Save failure reached")
    check(s.player.rubles==10000 and s.fleet.paint==4 and events.is_empty() and journal==s.economy.journal,"Paint rollback")
    Paint.apply(s,3,id)
    var gain:int=s.trade.price(s,"Автосалон")-before
    check(gain>0 and gain<=Paint.RANDOM_PRICE and s.player.rubles==9750 and events==["spray"],"Price and event")
    for i in 30:
        var old:int=s.fleet.paint
        Paint.apply(s,0,id)
        check(old!=s.fleet.paint,"No repeats")
    check(s.installed==parts and s.player.rubles==5250,"Condition and payments")
    s.chassis.global_position=s.delivery_point("Переработка")
    s.business.scrap=3
    var row=s.district.offers(s,"Переработка")[0]
    var batch_events:=events.size()
    s.district.act(broken,"Переработка",row)
    check(broken.writes==2 and s.business.scrap==3 and s.district.state.cargo==0 and events.size()==batch_events,"Unload rollback")
    s.district.act(s,"Переработка",row)
    s.district.dispatch(broken)
    check(broken.writes==3 and s.player.rubles==5250 and s.district.state.cargo==3 and events.size()==batch_events+1,"Payout rollback")
    s.district.state.shelf=[1,1]
    s.trade.owned["Склад"]=true
    var path:="user://build055-test.json"
    var saved:Dictionary=s.capture()
    saved.registry=r.data
    check(Store.write(path,saved)==OK,"Save")
    var state:=Store.read(path)
    check(state.fleet.paint==s.fleet.paint and state.district.shelf.size()==2 and state.auto_trade.owned.has("Склад"),"Restore")
    var restored:=Registry.new()
    restored.data=state.registry
    restored.migrate_plates()
    check(restored.data.active.plate==r.data.active.plate and restored.data.plates==r.data.plates and restored.data.active.candidate==r.data.active.candidate,"Plate round trip")
    check(state.district.cargo==3,"Cargo persists")
    s.district.dispatch(s)
    s.district.dispatch(s)
    check(s.player.rubles==5250+3*145 and events.size()==batch_events+2,"Single payout")
    var trees=town.find_children("RoadTree*","MeshInstance3D",true,false)
    check(trees.size()==124,"Forest split")
    var fence=town.get_node("Districts/recycling_plant_lv5").get_children().filter(func(n):return n.has_method("knock"))
    check(fence.size()>31,"Factory sections")
    for prop in [trees[0].get_parent(),fence[0],s.garage.find_child("FrontL_Panel_0",true,false).get_parent()]:
        check(prop.collision_layer==64 and prop.knock(Vector3.FORWARD,1,11.)>0,"Impact")
        check(prop.collision_layer==0 and prop.knock(Vector3.FORWARD,1,11.)==0,"No second charge")
        prop.reset_day()
        check(prop.collision_layer==64,"Restored")
    ui.go("town")
    var car=s.chassis
    car.global_position=s.garage.to_global(Vector3(5.5,.1,4))
    car.global_rotation.y=s.garage.global_rotation.y
    check(car.enter(),"Drive through gate")
    car.set_hold("car_gas",true)
    for tick in 130:car._physics_process(1./60.)
    car.clear_input()
    check(s.garage.to_local(car.global_position).z< -2.0,"Physical yard entry")
    for start in [Vector3(100,.15,-35),ui.arrivals.approach("Переработка")[0]+Vector3.BACK*4]:
        car.global_position=start
        car.global_rotation.y=0
        car.speed=0
        car.set_hold("car_gas",true)
        for tick in 130:car._physics_process(1./60.)
        car.clear_input()
        check(car.global_position.z<start.z-5.,"Free drive from "+str(start))
    for a in ["Покрасочная","Склад","Рынок","Переработка","Автомойка","Автосервис","Шиномонтаж","Автосалон","Дом бабушки"]:
        for b in ["Рынок","Автосалон","Переработка"]:
            if a==b:continue
            var start:Vector3=ui.arrivals.approach(a)[0]
            var end:Vector3=ui.arrivals.approach(b)[0]
            check(ui.roads.route(town,start,end).size()>1 and ui.roads.route(town,end,start).size()>1,"Both directions "+a+" "+b)
    town.queue_free()
    await process_frame
    print("BUILD055_CHECK ",failures," failures")
    quit(int(failures>0))
