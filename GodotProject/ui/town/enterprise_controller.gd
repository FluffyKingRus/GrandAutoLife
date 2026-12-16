extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.
const Yard=preload("res://locations/scrapyard/yard_view.gd")
const Business=preload("res://locations/scrapyard/business.gd")
const AutoView=preload("res://locations/market/auto_view.gd")

static func run_show_city_equipment(ui) -> void:
    if not ui.city_props.is_inside_tree():return
    ui.shown_level = ui.story.business.level
    for old in ui.city_props.get_children():old.queue_free()
    var origin: Vector3 = ui.story.target_position("BareChassis")
    var modules = [
        [2,"bench",Vector3(5,1.0,0),0.008],
        [3,"canopy",Vector3(6,2.1,1),0.014],
        [4,"forklift",Vector3(2,1.1,3),0.009],
        [5,"canopy",Vector3(10,2.1,1),0.014]]
    for module in modules:
        if ui.shown_level < int(module[0]):continue
        var piece = Sprite3D.new()
        piece.texture = Yard.TEXTURES[module[1]]
        piece.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
        piece.pixel_size = float(module[3])
        ui.city_props.add_child(piece)
        piece.global_position = origin + Vector3(module[2])

static func run_business(ui) -> void:
    ui._head("‹ Во двор","yard")
    var b = ui.story.business
    ui._card(Rect2(16,275,608,556),"Разборка  ·  "+str(Business.LEVEL_NAMES[b.level]))
    ui.sheet.get_parent().set_meta("stretch",556)
    ui._button(ui.list,"Доходы и расходы",ui._open_external.bind("Финансы","business","business"))
    if not ui.result.is_empty():ui._text(ui.list,ui.result,20)
    ui.job_info = ui._text(ui.list,"",22)
    ui._business_changed()
    if b.first_sale:
        ui._button(ui.list,"Автосалон · сделки",ui._visit.bind("Автосалон"),true)
        ui._button(ui.list,"Гаражи · частники",ui._visit.bind("Гаражи"))
        ui._button(ui.list,"Контейнеры · клуб ГСК",ui.go.bind("club"))
    if b.level==0:
        ui._text(ui.list,"Хозяин · Пока ты на подработке, собранные машины твои. После первой продажи могу уступить тебе двор.",21)
        var upgrade = ui._button(ui.list,("Выкупить участок" if b.level==0 else "Ур. %d · %s" % [b.level+1,Business.LEVEL_NAMES[b.level+1]])+" · %d ₽" % Business.PRICES[b.level],ui._work.bind("upgrade") if b.level==0 else ui._visit.bind("Прокат"),true)
        upgrade.disabled = not b.first_sale or ui.player.rubles < Business.PRICES[b.level]
        if not b.first_sale:ui._text(ui.list,"Выкуп откроется после продажи первой машины.",20)
    if b.level > 0:
        if not ui.story.firms.unlocked(ui.story):ui._text(ui.list,"Для выкупа остальных предприятий улучши свалку до ур. 3 и найми разборщика.",21)
        ui._button(ui.list,"Управление свалкой · ур. %d" % b.level,ui._manage.bind("Свалка"),true)
        ui._button(ui.list,"Доставить 3 кузова · 450 ₽",ui._work.bind("delivery"))
        if not b.crew:
            ui._button(ui.list,"Разобрать один кузов · +420 ₽",ui._work.bind("work"))

        ui.scrap_button = ui._button(ui.list,"На завод · партий лома: %d" % b.scrap,ui._visit.bind("Переработка"))

    if b.first_sale:
        ui._text(ui.list,"Восточный район",26)
        for spec in ui.world.get_node("East").SITES:
            ui._button(ui.list,("Прокат · эвакуация и стройка" if spec[0]=="Прокат" else str(spec[0]))+" ›",ui._visit.bind(spec[0]))
        ui._text(ui.list,"Городские предприятия",26)
        AutoView.ownership(ui,"Рынок")
        for id in ui.story.trade.COST:
            if id in ["Рынок","Гаражи","Автосалон"]:continue
            ui._button(ui.list,id+(" · куплено" if ui.story.trade.owned.has(id) else " ›"),ui._visit.bind(id))

static func run_business_changed(ui) -> void:
    if is_instance_valid(ui.job_info):
        var b = ui.story.business
        if is_instance_valid(ui.scrap_button):ui.scrap_button.text = "На завод · партий лома: %d" % b.scrap
        ui.job_info.text = "Кузовов: %d   ·   Металл: %d\n%s" % [b.stock,b.scrap,
            ("Механик · %.0f с на кузов" % b.cycle_seconds()) if b.crew else "Ручной разбор"]

static func run_work(ui, action: String,choice := -1) -> void:
    var previous_stock = int(ui.story.business.stock)
    ui.result = ui.story.business_action(action,choice)
    ui._render()
    if action.begins_with("shell") and not ui.story.business.needs_shell:
        var delivery = Yard.sprite(ui.frame,"delivery",Rect2(520,260,176,112))
        var ride = delivery.create_tween()
        ride.tween_property(delivery,"position:x",230.,.55)
        ride.tween_property(delivery,"modulate:a",0.,.45)
    if action == "delivery" and ui.story.business.stock > previous_stock:
        var truck = Yard.sprite(ui.frame,"delivery",Rect2(520,260,176,112))
        var tween = truck.create_tween()
        tween.tween_property(truck,"position:x",240.0,0.65)
        tween.tween_interval(0.35)
        tween.tween_property(truck,"modulate:a",0.0,0.25)
        tween.tween_callback(truck.queue_free)

static func run_manage(ui, id: String) -> void:
    ui.company = id
    ui.go("firm")

static func run_operate(ui, kind: String,name_value := "",to := "",price := -1) -> void:
    ui.result=ui.story.firms.act(ui.story,ui.company,kind,name_value,to,price)
    ui._render()

static func run_food_updated(ui, site: String) -> void:
    if ui.page!="site" or ui.site_id!=site:return
    var offset = ui.sheet.scroll_vertical
    ui._render()
    ui.sheet.set_deferred("scroll_vertical",offset)

static func run_district_action(ui, row: Array) -> void:
    ui.result = ui.story.district.act(ui.story,ui.site_id,row)
    if ui.site_id=="Прокат":ui.player.hide()
    ui._render()
    if ui.page=="bay" and ui.result.begins_with("Готово"):ui._service_fx()

static func run_service_fx(ui) -> void:
    if ui.site_id=="Автомойка":
        for i in 36:
            var drop = Polygon2D.new()
            var points = PackedVector2Array()
            for j in 12:points.append(Vector2.from_angle(j*TAU/12)*randf_range(11,14))
            drop.polygon = points
            drop.color = Color("#d6faffcf") if i%2 else Color("#81c5ffea")
            ui.car_preview.add_child(drop)
            drop.position = Vector2(randf_range(42,510),randf_range(60,186))
            var foam = drop.create_tween()
            foam.tween_property(drop,"position:y",242,.85)
            foam.parallel().tween_property(drop,"modulate:a",0.,.9)
            foam.tween_callback(drop.queue_free)
    else:
        var lift = ui.car_preview.create_tween()
        var y = ui.car_preview.position.y
        lift.tween_property(ui.car_preview,"position:y",y-34,.35)
        lift.tween_interval(.46)
        lift.tween_property(ui.car_preview,"position:y",y,.36)
        for i in 12:
            var spark = Polygon2D.new()
            spark.polygon = PackedVector2Array([Vector2(-2,0),Vector2(2,0),Vector2(0,20)])
            spark.color = Color("#ffcf64")
            spark.position = Vector2(412 if i%2 else 104,172)
            ui.car_preview.add_child(spark)
            var hit = spark.create_tween()
            hit.tween_interval(.3)
            hit.tween_property(spark,"position",spark.position+Vector2(randf_range(-50,50),58),.4)
            hit.tween_callback(spark.queue_free)

static func run_park_for_purchase(ui, id:String) -> void:
    if ui.page=="bay":
        ui._park_for_menu()
        ui._visit(id)

static func run_deal(ui, id: String,action: String,amount: int) -> void:
    if action=="acquire":ui._park_for_purchase(id)
    ui.result = ui.story.trade.transact(ui.story,id,action,amount)
    ui.waterfront.refresh_buyer()
    ui.player.hide()
    ui._render()
    if action=="prepare" and ui.story.trade.prepared.has(id) and is_instance_valid(ui.car_preview):ui._service_fx()

