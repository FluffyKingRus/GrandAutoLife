extends SceneTree
var failures:=0
func check(ok: bool,msg: String) -> void:
    if not ok:
        push_error(msg)
        failures+=1
func _initialize() -> void:
    var world=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    var s=world.get_node("Story")
    var ui=world.get_node("GameUI/Locations")
    var f=s.firms
    var p=s.player
    s.stage=2
    p.rubles=300000
    ui.go("town")
    ui._market()
    ui._stall(0)
    ui._basket(s.career.basket(s))
    check(p.rubles==300000 and s.items.is_empty(),"No remote basket")
    s.chassis.global_position=s.DELIVERY["Рынок"]
    ui._parts_market()
    var basket=s.career.basket(s)
    ui._basket(basket)
    var amount=p.rubles
    ui._basket(basket)
    check(amount==p.rubles and s.items.size()==11,"One basket charge")
    ui.go("garage")
    for slot in s.assembly_slots():ui._fit(slot.id,slot.slot)
    await process_frame
    check(s.trade.sellable(s) and ui.page=="complete","Full car")
    s.installed[2].condition=0
    check(not s.trade.sellable(s),"Broken part blocks sale")
    s.installed[2].condition=90
    ui.go("town")
    for stop in s.trade.PREP:s.trade.prepared[stop]=true
    check(s.Tutorial.dealer_arrival(s,"Автосалон"),"Complete dealer referral")
    s.chassis.global_position=s.first_buyer_point()
    ui._visit("Дом бабушки")
    ui._sell(true)
    check(s.business.first_sale,"First sale before hiring")
    ui.go("daily")
    s.career.daily(s)
    for task in s.career.data.tasks:
        s.career.event(s,task,1000)
        check(s.career.claim(s,task) and not s.career.claim(s,task),"Claim once")
    s.economy.advance(240)
    s.career.daily(s)
    check(s.career.data.claimed.is_empty(),"New day")
    s.business.level=3
    s.trade.transact(s,"Хостел","acquire",-s.trade.COST["Хостел"])
    check(s.trade.owned.is_empty(),"First worker required before expansion")
    var first=f.candidates(s)[0]
    f.act(s,"Свалка","hire",first.name,"",first.price)
    check(f.first_hire and f.workers.size()==1,"Service room at yard")
    for id in ["Автомойка","Хостел","АЗС"]:
        ui._visit(id)
        s.trade.transact(s,id,"acquire",-s.trade.COST[id])
        ui._manage(id)
        for i in 2:
            check(not f.can_staff(s,id),"No early employment")
            var costs=f.estimate(s,id)
            ui._operate("build","","",costs[0]+costs[1]+costs[2])
            ui.go("town")
            await process_frame
            await process_frame
            ui._manage(id)
            var old=p.rubles
            ui._operate("build","","",costs[0]+costs[1]+costs[2])
            check(p.rubles==old,"Single bill")
            f.restore(JSON.parse_string(JSON.stringify(f.snapshot())))
            f.tick(s,41)
        if id=="Автомойка":check(not f.can_staff(s,id),"Beds required")
    var person=f.candidates(s)[0]
    ui._manage("Автомойка")
    ui._operate("hire",person.name,"",person.price)
    check(f.staff("Автомойка").size()==1 and not f.can_staff(s,"Автомойка"),"Level 3 one worker")
    ui._operate("train",person.name)
    ui._operate("transfer",person.name,"АЗС")
    f.tick(s,61)
    check(f.site("АЗС").completed>0 and f.workers[1].xp>0,"Transfer and service")
    ui._manage("АЗС")
    ui._operate("fire",person.name)
    check(f.workers.size()==1 and f.staff("АЗС").is_empty(),"Fire")
    var lamp=world.get_node("ReferenceLayer/island_lv5").to_global(Vector3(-6.1,.07,7.1))
    var props=world.get_node("East").get_children().filter(func(node):return node.has_method("knock") and node.position.distance_to(lamp)<.3)
    check(props.size()==1,"Original parking lamp")
    props[0].knock(Vector3.RIGHT,2,14.)
    check(props[0].collision_layer==0,"Lamp falls")
    s.fleet.choose(0,false)
    s.installed.clear()
    s.install_used_car(64,"test")
    s._rebuild_car()
    ui.go("complete")
    await process_frame
    world.queue_free()
    await process_frame
    print("PROGRESSION_CHECK ",failures," failures")
    quit(1 if failures else 0)
