extends RefCounted
## Arrival transitions and driving lifecycle, using existing arrival registry.
const Tutorial=preload("res://game/tutorial.gd")

static func check_bay(ui, delta: float) -> void:
    var car = ui.story.chassis
    if ui.waterfront.check_sand(car):return
    var spot: String=ui.arrivals.detect(ui.world,ui.story,ui.destination,ui.waterfront.buyer.visible)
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
            Tutorial.dealer_arrival(ui.story,spot)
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
    var tunnel: String=ui.arrivals.tunnel_at(ui.story.chassis.global_position)
    if tunnel!="":ui.serviced=tunnel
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

