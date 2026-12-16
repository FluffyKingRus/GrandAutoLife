extends SceneTree
var failures := 0
func check(ok: bool,msg: String) -> void:
    if not ok:
        push_error(msg)
        failures+=1

func _initialize() -> void:
    var town = load("res://town.tscn").instantiate()
    root.add_child.call_deferred(town)
    await process_frame
    await physics_frame
    var ui = town.get_node("GameUI/Locations")
    var story = town.get_node("Story")
    var player = town.get_node("Player")
    var car = story.chassis
    story.trade.restore({"owned":{"Авторынок":true},"staff":{"Авторынок":true}})
    check(story.trade.owned.has("Автосалон") and story.trade.staff.has("Автосалон"),"Legacy ownership")
    story.stage = 2
    story.business.first_sale = true
    player.rubles = 100000
    for i in 12:
        story.business.needs_shell = true
        story.installed.clear()
        story.fleet.choose(i,false)
        story.install_used_car(70,"test")
        story._rebuild_car()
        check(i==0 or story.fleet.wheels.size()==4,"Model wheels")
        story.fleet.award(story)
        story.fleet.award(story)
        ui.go("garage")
        await process_frame
    check(story.reputation==1200 and player.vossens==70,"Completion once")
    ui.go("collection")
    ui.go("town")
    for spec in town.get_node("East").SITES:ui._visit(spec[0])
    var district = story.district
    for site in ["Банк","Банк","Дом игрока","Гаражи","Прокат"]:
        var row = district.offers(story,site)[0]
        check(district.act(story,site,row).begins_with("Готово"),site)
    story.business.level = 1
    story.business.stock = 1
    story.business.crew = true
    story.firms.migrate(story)
    check(story.business.level>=3 and story.firms.workers.size()==2,"Migrate workers")
    story.firms.tick(story,61.)
    check(story.business.scrap==1,"Staff dismantle")
    district.act(story,"Переработка",district.offers(story,"Переработка")[0])
    check(story.business.scrap==1,"Remote delivery blocked")
    story.chassis.global_position=story.delivery_point("Переработка")
    story.items.append({"id":"metal","uid":"test_scrap_1","name":"Металлолом","condition":20})
    story.items.append({"id":"metal","uid":"test_scrap_2","name":"Металлолом","condition":50})
    var quote:Dictionary=district.metal_quote(story)
    check(quote.total==3 and quote.payout==435,"Quoted total including backpack and yard")
    var cash:int=story.player.rubles
    var row:Array=district.offers(story,"Переработка")[0]
    district.act(story,"Переработка",row)
    check(district.state.cargo==3 and district.metal_count(story)==0 and story.business.scrap==0,"One batch accepted")
    district.act(story,"Переработка",row)
    check(district.state.cargo==3 and story.player.rubles==cash,"No duplicate and no premature payout")
    town.get_node("Railway").advance(60.)
    check(district.state.shipped==3 and story.player.rubles==cash+435,"Rail shipment")
    var island = town.get_node("ReferenceLayer/island_lv5")
    for pair in [["Шиномонтаж",island.to_global(Vector3(9.38,.2,4.12))],["Автосервис",island.to_global(Vector3(0,.1,-2))],["Автомойка",town.get_node("Districts/car_wash_lv5").find_child("WashBay2",true,false).global_position]]:
        ui.go("town")
        if not car.driving:ui._drive()
        car.global_position = pair[1]
        ui._check_bay(1.0)
        check(ui.page=="bay" and ui.site_id==pair[0] and car.driving,"Open "+pair[0])
        ui._deal(pair[0],"prepare",story.trade.quote(story,pair[0],"prepare"))
        check(story.trade.prepared.has(pair[0]),"Paid in car "+pair[0])
        ui._leave_bay()
        ui._check_bay(1.0)
        check(ui.page=="drive" and car.is_physics_processing(),"Resume")
    var barrel = town.get_node("East").get_children().filter(func(node):return node.has_method("knock") and node.kind==1)[0]
    var before: int = story.car_condition()
    car.global_position = barrel.global_position+Vector3(3.8,0,0)
    car.rotation.y = PI*.5
    car.speed = 9.
    for j in 17:car._physics_process(1./60)
    print("IMPACT ",barrel.collision_layer," ",before," ",story.car_condition()," ",car.global_position," ",car.collision_mask)
    check(barrel.collision_layer==0 and story.car_condition()<before,"Breakaway prop impact")
    story.calendar_changed.emit()
    check(barrel.collision_layer==0,"No respawn under player")
    car.global_position+=Vector3.RIGHT*8
    barrel.reset_day()
    check(barrel.collision_layer==64,"Daily reset")
    for path in [[Vector3(-55,0,-113),Vector3.RIGHT],[Vector3(-35,0,-103),Vector3.RIGHT],[Vector3(111,0,-51),Vector3.FORWARD]]:
        var point: Vector3 = path[0]
        car.global_position = point
        car.rotation.y = -PI*.5 if path[1]==Vector3.RIGHT else 0
        car.set_hold("car_gas",true)
        car.speed = 5.
        for j in 80:car._physics_process(1./60)
        print("DRIVE ",car.global_position)
        check(car.global_position.y>4.0,"Drive up the hillside")
        car.clear_input()
        var height := 0.
        for i in 110:
            point+=path[1]*.1
            var g = car._ground(point)
            if not g.is_empty():point.y=g.position.y
            height=maxf(height,point.y)
        print("SUMMIT ",point," height ",height)
        check(height>5.5,"Above tunnel")
    var data = JSON.parse_string(JSON.stringify(story.capture()))
    district.restore(data.district)
    story.fleet.restore(data.fleet)
    check(int(district.state.shipped)==3 and story.fleet.model==11,"Save round trip")
    town.queue_free()
    await process_frame
    print("EXPANSION_CHECK ",failures," failures")
    quit(1 if failures else 0)
