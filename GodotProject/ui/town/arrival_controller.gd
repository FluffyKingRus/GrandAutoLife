extends RefCounted
## Arrival transitions and driving lifecycle, using existing arrival registry.

static func check_bay(ui, delta: float) -> void:
    var car = ui.story.chassis
    if ui.waterfront.check_sand(car):return
    var site := ui.world.get_node("ReferenceLayer/island_lv5") as Node3D
    var point := site.to_local(car.global_position)
    var spot := ""
    if point.z<-.4 and point.z>-4.7 and absf(point.x)<5.9:spot = "Автосервис"
    elif absf(point.x-9.45)<1.45 and absf(point.z-4.12)<1.24:spot = "Шиномонтаж"
    else:
        var wash: Node = ui.world.get_node("Districts/car_wash_lv5")
        for i in 3:
            var anchor := wash.find_child("WashBay"+str(i+1),true,false) as Node3D
            if anchor.global_position.distance_to(car.global_position)<2.05:spot = "Автомойка"
    if car.global_position.distance_to(preload("res://world/civic.gd").DRIVE)<1.65:spot="МРЭО"
    if absf(car.global_position.x-104)<2. and car.global_position.z>-.7 and car.global_position.z<14.4:spot="Мои гаражи"
    var car_position := Vector2(car.global_position.x,car.global_position.z)
    if car_position.distance_to(Vector2(-45,-109)) < 7:spot = "Переезд"
    elif car_position.distance_to(Vector2(-25,-99)) < 7:spot = "Гонки"
    if spot=="" and ui.waterfront.buyer.visible and ui.story.first_buyer_near():
        spot="Дом бабушки"
    if spot=="" and ui.destination!="" and ui.arrivals.entries.has(ui.destination) and ui.destination not in ui.story.trade.PREP and ui.destination not in ui.story.DELIVERY and (ui.destination!="Дом бабушки" or ui.story.business.first_sale or ui.story.first_buyer_near()) and car.global_position.distance_to(ui._arrival_point(ui.destination))<3.5:spot=ui.destination
    if spot=="" and ui.story.car_at_delivery("Рынок"):spot="Рынок"
    if spot=="" and ui.destination in ui.story.DELIVERY and ui.story.car_at_delivery(ui.destination):spot=ui.destination
    if spot=="":ui.serviced = ""
    var tunnel := spot in ["Переезд","Гонки"]
    if spot=="" or spot==ui.serviced or (not tunnel and absf(car.speed)>.3) or car.exit_requested:
        ui.bay_timer = 0
        return
    ui.bay_timer += delta
    if not tunnel and ui.bay_timer<.9:return
    ui.bay_timer = 0
    ui.serviced = spot
    ui.site_id = spot
    if tunnel:
        car.speed = 0.0
    if spot==ui.destination or spot=="Дом бабушки":ui._clear_guide()
    if spot in ui.story.DELIVERY:
        car._leave()
        if spot=="Рынок":ui._parts_market()
        else:ui._visit(spot)
        return
    if not tunnel and spot not in ui.story.trade.PREP:
        car._leave()
        if spot=="Свалка":
            ui.enter_yard()
            return
        if spot=="Автосалон" and ui.story.first_trip()=="Автосалон":
            ui.story.registry.mark("first_dealer_referral")
            if not ui.story._save():ui.story.registry.data.done.erase("first_dealer_referral")
            ui.waterfront.refresh_buyer()
        ui._visit(spot)
        return
    car.clear_input()
    for finger in ui.hud.drive_fingers.keys():ui.hud._drive_release(finger)
    car.set_physics_process(false)
    ui.page = "bay"
    ui.result = ""
    ui.hud.hide()
    ui.show()
    if tunnel:
        ui.go("move" if spot=="Переезд" else "races")
    else:
        ui.go("bay")

static func leave_bay(ui) -> void:
    var next:String=ui.story.first_trip()
    if ui.page=="bay" and next!="" and next!=ui.site_id and ui.story.trade.prepared.has(ui.site_id):
        ui._draw_route(next,false)
    ui.story.chassis.set_physics_process(true)
    if not ui.story.is_driving():
        ui.hud.hide()
        ui.go("town")
        ui.world.camera.make_current()
        return
    ui.page = "drive"
    ui.story.location = ui.page
    ui.world.show()
    ui.world.get_node("Traffic").set_physics_process(true)
    ui.world.get_node("Railway").set_physics_process(true)
    ui.world.camera.make_current()
    ui.hide()
    ui.hud.set_driving(true)
    ui.story.chassis.clear_input()
    ui.hud.show()

static func drive(ui) -> void:
    if ui.page in ["vehicle","heat","tasks","site","complete","park"]:ui.go("town")
    if ui.destination=="" and ui.story.first_trip()!="":ui._draw_route(ui.story.first_trip(),false)
    if not ui.story.enter_car():return
    # A saved car inside a tunnel zone must be able to leave it before another prompt.
    var position_2d := Vector2(ui.story.chassis.global_position.x,ui.story.chassis.global_position.z)
    if position_2d.distance_to(Vector2(-45,-109))<7:ui.serviced="Переезд"
    elif position_2d.distance_to(Vector2(-25,-99))<7:ui.serviced="Гонки"
    ui.story.chassis.set_physics_process(true)
    ui.result = ""
    ui.overview_distance = ui.world._distance
    ui.overview_yaw = ui.world._yaw
    ui.world._yaw = ui.story.chassis.global_rotation.y
    ui.world._distance = ui.world.drive_distance
    ui.page = "drive"
    ui.story.location = ui.page
    ui.world.show()
    ui.world.get_node("Traffic").set_physics_process(true)
    ui.world.get_node("Railway").set_physics_process(true)
    ui.hide()
    ui.hud.show()

static func drive_changed(ui) -> void:
    if ui.page == "drive" and not ui.story.is_driving():
        ui.world._distance = ui.overview_distance
        ui.world._yaw = ui.overview_yaw
        ui.player.hide()
        ui.player.collision_layer=0
        ui.player.collision_mask=0
        ui.story.chassis.set_physics_process(true)
        ui.hud.hide()
        ui.world.camera.make_current()
        ui.show()
        ui.go("town")

