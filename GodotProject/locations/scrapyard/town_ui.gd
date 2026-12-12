extends Control
const TouchScroll = preload("res://ui/touch_scroll.gd")
const Yard = preload("res://locations/scrapyard/yard_view.gd")
const Business = preload("res://locations/scrapyard/business.gd")
const FRAME := Vector2(640,960)
@onready var world := get_parent().get_parent() as Node3D
@onready var story = world.get_node("Story")
@onready var player = world.get_node("Player")
@onready var hud = get_node("../HUD")
var city_props := Node3D.new()
var shown_level := -1
var frame := Control.new()
var background := ColorRect.new()
var page := "title"
var dialog_line := 0
var result := ""
var pile_id := ""
var busy := false
var sheet: ScrollContainer
var list: VBoxContainer
var money: Label
var car_preview: Control
var overview_distance := 85.0
var overview_yaw := 0.0
@onready var yard_site: Node3D = world.get_node("GarageBlockout")
@onready var market_site: Node3D = world.get_node("Districts/parts_market_lv5")
var yard_roof := PackedVector3Array()
var market_roof := PackedVector3Array()
var marker: Button
var market_marker: Button
var scrap_button: Button
var job_info: Label
var external := false
var market_return := "town"

func _ready() -> void:
    yard_roof = _roof_corners(yard_site,["Roof_Left","Roof_Right","Chimney"])
    market_roof = _roof_corners(market_site,["MarketStalls","MarketRoofDetails"])
    theme = hud.theme
    background.color = Color("#182322")
    background.mouse_filter = MOUSE_FILTER_STOP
    add_child(background)
    background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    add_child(frame)
    frame.mouse_filter = MOUSE_FILTER_IGNORE
    player.hide()
    player.set_physics_process(false)
    player.collision_layer = 0
    player.collision_mask = 0
    world.add_child.call_deferred(city_props)
    for target in story.targets.values():
        target.node.get_node("Caption").hide()
    hud.hide()
    hud.overlay.visibility_changed.connect(_overlay_changed)
    hud.drive_group.visibility_changed.connect(_drive_changed)
    player.stats_changed.connect(_wallet)
    story.calendar_changed.connect(_refresh_daily_stock)
    story.business_changed.connect(_business_changed)
    resized.connect(_layout)
    # Frame the business district once, then retain the player's camera on every visit.
    _initial_view.call_deferred()
    go("title")

func _initial_view() -> void:
    var yard := yard_site.find_child("Garage_Floor",true,false) as MeshInstance3D
    var market := market_site.find_child("MarketStalls",true,false) as MeshInstance3D
    var center := (yard.to_global(yard.get_aabb().get_center()) + market.to_global(market.get_aabb().get_center())) * 0.5
    world.set("_focus",Vector2(center.x,center.z))
    world.set("_distance",85.0)
    world.call("_apply_camera")

func _layout() -> void:
    var factor := minf(size.x / FRAME.x, size.y / FRAME.y)
    frame.scale = Vector2.ONE * factor
    if factor <= 0:return
    var extra := maxf(0.0, size.y / factor - FRAME.y)
    frame.size = Vector2(FRAME.x,FRAME.y+extra)
    frame.position = Vector2((size.x-FRAME.x*factor)*0.5,0)
    for child: Control in frame.get_children():
        if not child.has_meta("layout_y"):child.set_meta("layout_y",child.position.y)
        var y := float(child.get_meta("layout_y"))
        if child.name == "Foreground":
            child.size.y = 392.0+extra
        elif y >= 568.0:
            child.position.y = y + extra * clampf((y-450.0)/360.0,0,1)

    if page == "town":_place_markers()

func _clear() -> void:
    car_preview = null
    money = null
    scrap_button = null
    job_info = null
    sheet = null
    marker = null
    market_marker = null
    for node in frame.get_children():
        frame.remove_child(node)
        node.queue_free()

func go(next: String) -> void:
    if busy:return
    if page == "find" and next != "find":result = ""
    page = next
    player.hide()
    player.collision_layer = 0
    player.collision_mask = 0
    story.location = "yard" if next in ["yard","dialog","find","garage","business","sale"] else next
    if next == "town" and story.business.sentence_pending:
        var age := int(player.age)
        story.business.sentence_pending = false
        player.age = age + 1
        if story._save():
            result = "За присвоенную переплату прошёл год заключения. Возраст: %d." % player.age
        else:
            player.age = age
            story.business.sentence_pending = true
            result = story.save_status
    _render()

func _render() -> void:
    _clear()
    background.visible = page != "town"
    mouse_filter = MOUSE_FILTER_IGNORE if page == "town" else MOUSE_FILTER_STOP
    # The town stays resident to preserve its camera, without rendering it behind the yard.
    world.visible = page == "town"
    world.get_node("Traffic").set_physics_process(world.visible)
    world.get_node("Railway").set_process(world.visible)

    match page:
        "title","yard","dialog","find","garage","business","sale":
            Yard.backdrop(frame)
            Yard.equipment(frame,story.business.level)
            if not story.business.needs_shell and page != "garage":
                var body := Yard.car(frame,story,Rect2(104,618,429,199))
                if page == "yard":
                    var target := _button(body,"",go.bind("garage"))
                    target.flat = true
                    target.tooltip_text = "Осмотреть автомобиль"
                    target.accessibility_name = "Осмотреть автомобиль"
                    target.size = Vector2(560,260)

    match page:
        "title":_title()
        "town":_town()
        "yard":_yard()
        "dialog":_dialog()
        "find":_find()
        "garage":_garage()
        "business":_business()
        "sale":_sale()
        "tasks":_tasks()
    _layout()
    _wallet()
    var first := frame.find_children("*","Button",true,false)
    if not first.is_empty():(first[0] as Button).grab_focus()

func _button(parent: Control, caption: String, action: Callable, primary := false) -> Button:
    var button: Button = hud._button(caption, action, "", primary)
    button.custom_minimum_size = Vector2(0,60)
    button.add_theme_font_size_override("font_size",24)
    parent.add_child(button)
    return button

func _at(caption: String, rect: Rect2, action: Callable, primary := false) -> Button:
    var button := _button(frame,caption,action,primary)
    button.position = rect.position
    button.size = rect.size
    return button

func _text(parent: Control, caption: String, points := 25) -> Label:
    var node: Label = hud._label(caption,points)
    node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(node)
    return node

func _panel(rect: Rect2) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel",hud._box(Color("#202825"),Color("#746f59"),1,14))
    frame.add_child(panel)
    panel.position = rect.position
    panel.size = rect.size
    return panel

func _card(rect: Rect2, title: String) -> void:
    var panel := _panel(rect)
    sheet = TouchScroll.new()
    panel.add_child(sheet)
    sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    list = VBoxContainer.new()
    list.size_flags_horizontal = SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation",10)
    sheet.add_child(list)
    _text(list,title,31).modulate = Color("#f0c65c")

func _head(back: String, next: String) -> void:
    _at(back,Rect2(16,18,190,62),go.bind(next))
    var panel := _panel(Rect2(399,18,225,62))
    money = _text(panel,"",26)
    money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _wallet() -> void:
    if is_instance_valid(money):money.text = "%s ₽" % player.rubles

func _title() -> void:
    _card(Rect2(24,779,592,160),"GrandAutoLife")
    _text(list,"Заколдобино  ·  Свалка" if story.stage == 0 else "Заколдобино  ·  Собрано %d/%d" % [story.installed_total(),story.total_slots()])
    _button(list,"Начать историю" if str(story.profile.name).is_empty() else "Продолжить",_start,true)

func _start() -> void:
    if str(story.profile.name).is_empty():
        _open_external("Создание персонажа","profile","town")
    else:go("town")

func _town() -> void:
    _head("Меню","title")
    marker = _map_sign("Свалка",enter_yard)
    market_marker = _map_sign("Рынок",_market)
    _at("Север ↑",Rect2(450,810,170,60),world.call.bind("_reset_yaw"))
    _at("Район",Rect2(17,885,193,62),_initial_view)
    _at("Гараж",Rect2(220,885,193,62),_open_garage)
    _at("Дела",Rect2(423,885,200,62),go.bind("tasks"))
    if not result.is_empty():
        var panel := _panel(Rect2(20,88,600,252))
        var stack := VBoxContainer.new()
        panel.add_child(stack)
        sheet = TouchScroll.new()
        sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        sheet.size_flags_vertical = SIZE_EXPAND_FILL
        stack.add_child(sheet)
        var message := _text(sheet,result,27)
        message.size_flags_horizontal = SIZE_EXPAND_FILL
        _button(stack,"Понятно",func():result="";go("town"))

func _process(_delta: float) -> void:
    if page == "town" and visible:
        _place_markers()
        if shown_level != story.business.level:_show_city_equipment()

func _show_city_equipment() -> void:
    if not city_props.is_inside_tree():return
    shown_level = story.business.level
    for old in city_props.get_children():old.queue_free()
    var origin: Vector3 = story.target_position("BareChassis")
    var modules := [
        [2,"bench",Vector3(5,1.0,0),0.008],
        [3,"canopy",Vector3(6,2.1,1),0.014],
        [4,"forklift",Vector3(2,1.1,3),0.009],
        [5,"canopy",Vector3(10,2.1,1),0.014]]
    for module in modules:
        if shown_level < int(module[0]):continue
        var piece := Sprite3D.new()
        piece.texture = Yard.TEXTURES[module[1]]
        piece.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
        piece.pixel_size = float(module[3])
        city_props.add_child(piece)
        piece.global_position = origin + Vector3(module[2])


func _map_sign(caption: String, action: Callable) -> Button:
    var button := _button(frame,caption,action)
    button.custom_minimum_size = Vector2(104,44)
    button.add_theme_font_size_override("font_size",22)
    button.theme_type_variation = "MapSign"
    if not theme.has_stylebox("normal","MapSign"):
        theme.set_type_variation("MapSign","Button")
        theme.set_stylebox("normal","MapSign",hud._box(Color("#26342e"),Color("#d6bb78"),2,12))
    button.size = button.get_combined_minimum_size()
    var tip := Polygon2D.new()
    tip.polygon = PackedVector2Array([Vector2(-5,0),Vector2(5,0),Vector2(0,6)])
    tip.color = Color("#d6bb78")
    tip.position = Vector2(button.size.x*0.5,button.size.y)
    button.add_child(tip)
    return button

func _roof_corners(site: Node3D, mesh_names: Array) -> PackedVector3Array:
    var corners := PackedVector3Array()
    for mesh_name: String in mesh_names:
        var roof := site.find_child(mesh_name,true,false) as MeshInstance3D
        var bounds := roof.get_aabb()
        for i in 8:corners.append(roof.to_global(bounds.get_endpoint(i)))
    return corners

func _place_markers() -> void:
    if not is_instance_valid(marker) or frame.scale.x <= 0:return
    _project(marker,yard_roof)
    _project(market_marker,market_roof)
    if marker.visible and market_marker.visible and marker.get_rect().intersects(market_marker.get_rect()):
        var upper := marker if marker.position.y < market_marker.position.y else market_marker
        var lower := market_marker if upper == marker else marker
        upper.position.y = lower.position.y - upper.size.y - 4.0
        upper.visible = upper.position.y >= 0

func _project(pin: Button, corners: PackedVector3Array) -> void:
    var camera: Camera3D = world.get_node("MapCamera")
    var bounds := Rect2()
    for i in corners.size():
        if camera.is_position_behind(corners[i]):
            pin.hide()
            return
        var point := camera.unproject_position(corners[i])
        bounds = Rect2(point,Vector2.ZERO) if i == 0 else bounds.expand(point)
    var anchor := Vector2(bounds.get_center().x,bounds.position.y)
    pin.position = frame.get_global_transform().affine_inverse()*anchor - Vector2(pin.size.x*0.5,pin.size.y+6.0)
    pin.visible = get_viewport_rect().intersects(pin.get_global_rect())

func pick_place(point: Vector2) -> void:
    if page != "town" or external:return
    var camera: Camera3D = world.get_node("MapCamera")
    var origin := camera.project_ray_origin(point)
    var ray := PhysicsRayQueryParameters3D.create(origin,origin + camera.project_ray_normal(point)*camera.far,25)
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
    if hit.is_empty():return
    var collider := hit.collider as Node
    if collider == story.chassis:
        if story.stage == 0:enter_yard()
        else:_drive()
    elif yard_site.is_ancestor_of(collider):enter_yard()
    elif market_site.is_ancestor_of(collider):_market()

func enter_yard() -> void:
    result = ""
    if story.stage == 0:
        dialog_line = 0
        go("dialog")
    else:go("yard")

func _open_garage() -> void:
    if story.stage == 0:enter_yard()
    else:go("garage")

func _refresh_daily_stock() -> void:
    if visible and not busy and page in ["yard","find"]:
        _render()

func _yard() -> void:
    _head("‹ В город","town")
    for i in Yard.PILES.size():
        var rect: Rect2 = Yard.PILES[i]
        var left := int(story.remaining["Pile%d" % (i+1)].size())
        var target := _at("%s\nОсталось: %d" % [Yard.NAMES[i],left],rect,_search.bind(i))
        target.disabled = left == 0
        target.flat = true
        target.add_theme_color_override("font_outline_color",Color("#232521"))
        target.add_theme_constant_override("outline_size",7)

    if story.business.stock > 0:Yard.sprite(frame,"delivery",Rect2(239,217,150,96))
    _at("Участок",Rect2(237,485,159,63),go.bind("business"))
    _at("К машине",Rect2(207,769,215,64),go.bind("garage"),true)
    _card(Rect2(16,853,608,98),"Свалка  ·  "+("участок наставника" if story.business.level==0 else "ур. %d" % story.business.level))
    _text(list,"День %d · Кучи пополняются завтра." % story.economy.day(),19)

func _dialog() -> void:
    _head("‹ В город","town")
    var line: Dictionary = story.DIALOGUE[dialog_line]
    _card(Rect2(16,99,608,369),str(line.speaker) if line.speaker != "Герой" else str(story.profile.name))
    var row := HBoxContainer.new()
    list.add_child(row)
    if line.speaker != "Герой":
        var face := Yard.sprite(row,"owner",Rect2(0,0,112,120))
        face.custom_minimum_size = Vector2(112,120)
        face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    var speech := _text(row,str(line.text),22)
    speech.size_flags_horizontal = SIZE_EXPAND_FILL
    _button(list,"Далее" if dialog_line < story.DIALOGUE.size()-1 else "Осмотреть двор",_advance_dialog,true)

func _advance_dialog() -> void:
    if dialog_line + 1 < story.DIALOGUE.size():
        dialog_line += 1
        _render()
    else:
        story.stage = 1
        if story._save():go("yard")
        else:
            story.stage = 0
            _text(list,story.save_status)

func _search(index: int) -> void:
    if busy:return
    pile_id = "Pile%d" % (index+1)
    var rect: Rect2 = Yard.PILES[index]
    # Lift the actual painted pile briefly while rummaging.
    var patch := TextureRect.new()
    var atlas := AtlasTexture.new()
    atlas.atlas = Yard.TEXTURES.yard
    atlas.region = Rect2(rect.position*1.6,rect.size*1.6)
    patch.texture = atlas
    patch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    patch.mouse_filter = MOUSE_FILTER_IGNORE
    frame.add_child(patch)
    patch.position = rect.position
    patch.size = rect.size
    busy = true
    var tween := create_tween()
    tween.tween_property(patch,"position:x",rect.position.x+7,0.09)
    tween.tween_property(patch,"position:x",rect.position.x-4,0.09)
    tween.tween_property(patch,"position:x",rect.position.x,0.09)
    tween.tween_callback(func():busy=false; result=""; go("find"))

func _find() -> void:
    _head("‹ Во двор","yard")
    _card(Rect2(22,578,596,318),"Находка")
    if result.is_empty():
        var stock: Array = story.remaining.get(pile_id,[])
        var item := str(stock.back()) if not stock.is_empty() else ""
        if item.is_empty():
            _text(list,"Здесь всё осмотрено. Загляни завтра.")
        else:
            if Yard.TEXTURES.has(item):
                var icon := Yard.sprite(list,item,Rect2(0,0,95,85))
                icon.custom_minimum_size.y=85
                icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            _text(list,str(story.PARTS[item]),35)
            _button(list,"Забрать",_take,true)
    else:
        _text(list,result)
    _button(list,"К кузову",go.bind("garage"))
    _button(list,"Вернуться во двор",go.bind("yard"))

func _take() -> void:
    if not result.is_empty():return
    result = story.search(pile_id)
    _render()

func _garage() -> void:
    _head("‹ Во двор","yard")
    if story.business.needs_shell:
        _card(Rect2(16,525,608,390),"Место для следующей машины")
        _text(list,"Первая машина уехала к покупательнице.")
        _button(list,"Купить кузов · 250 ₽",_work.bind("shell"))
        _button(list,"К участку",go.bind("business"))
        return
    car_preview = Yard.car(frame,story,Rect2(45,180,550,255))
    var x := 38
    for part in ["engine","battery","radiator"]:
        if story.count_installed(part)>0:
            Yard.sprite(frame,part,Rect2(x,382,62,64))
            x += 74
    _card(Rect2(16,455,608,488),"Сборка  ·  %d/%d" % [story.installed_total(),story.total_slots()])
    _text(list,result if not result.is_empty() else story.assembly_text(),21)
    for slot: Dictionary in story.assembly_slots():
        if slot.actionable:
            _button(list,"Установить: %s · %d%%" % [slot.name,slot.candidate.condition],_fit.bind(slot.id,slot.slot),true)
    if not story.carried.is_empty():_button(list,"Убрать деталь в рюкзак",func():story.put_away();_render())
    _button(list,"За руль",_drive)
    if story.can_roll() and not story.business.first_sale:_button(list,"Встретить покупательницу",go.bind("sale"))
    _button(list,"Рынок запчастей",_market)
    _button(list,"Инвентарь",_open_external.bind("Инвентарь","inventory","garage"))
    _button(list,"Вернуться во двор",go.bind("yard"))

func _fit(id: String, slot: int) -> void:
    var success := bool(story.fit_from_inventory(id,slot))
    result = ("Установлено: "+str(story.PARTS[id])) if success else "Установка недоступна."
    _render()
    if success and is_instance_valid(car_preview):
        var resting_y := car_preview.position.y
        car_preview.position.y += 8
        car_preview.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(car_preview,"position:y",resting_y,0.28)

func _sale() -> void:
    _head("‹ К машине","garage")
    _card(Rect2(16,426,608,470),"Первая покупательница")
    _text(list,"«У нас с дедом такая была. Давно на неё коплю». Договорились на 2 500 ₽. Бабушка по ошибке передаёт 25 000 ₽.")
    _button(list,"Вернуть лишнее · получить 2 500 ₽",_sell.bind(true),true)
    _button(list,"Оставить 25 000 ₽",_sell.bind(false))
    _button(list,"Отложить сделку",go.bind("garage"))

func _sell(honest: bool) -> void:
    if story.sell_first_car(honest):
        result = "Первая машина продана. Теперь можно выкупить свалку."
        go("business")
    else:_text(list,story.save_status)

func _business() -> void:
    _head("‹ Во двор","yard")
    var b = story.business
    _card(Rect2(16,550,608,395),"Разборка  ·  "+str(Business.LEVEL_NAMES[b.level]))
    if not result.is_empty():_text(list,result,20)
    job_info = _text(list,"",22)
    _business_changed()
    if b.level < 5:
        var upgrade := _button(list,("Выкупить участок" if b.level==0 else "Ур. %d · %s" % [b.level+1,Business.LEVEL_NAMES[b.level+1]])+" · %d ₽" % Business.PRICES[b.level],_work.bind("upgrade"),true)
        upgrade.disabled = not b.first_sale or player.rubles < Business.PRICES[b.level]
        if not b.first_sale:_text(list,"Выкуп откроется после продажи первой машины.",20)
    if b.level > 0:
        _button(list,"Доставить 3 кузова · 450 ₽",_work.bind("delivery"))
        if not b.crew:
            _button(list,"Разобрать один кузов · +420 ₽",_work.bind("work"))
            _button(list,"Нанять механика · 650 ₽",_work.bind("hire"))
        scrap_button = _button(list,"Сдать остатки металла · %d ₽" % (b.scrap*Business.SCRAP_VALUE),_work.bind("scrap"))

func _business_changed() -> void:
    if is_instance_valid(job_info):
        var b = story.business
        if is_instance_valid(scrap_button):scrap_button.text = "Сдать остатки металла · %d ₽" % (b.scrap*Business.SCRAP_VALUE)
        job_info.text = "Кузовов: %d   ·   Металл: %d\n%s" % [b.stock,b.scrap,
            ("Механик · %.0f с на кузов" % b.cycle_seconds()) if b.crew else "Ручной разбор"]

func _work(action: String) -> void:
    var previous_stock := int(story.business.stock)
    result = story.business_action(action)
    _render()
    if action == "delivery" and story.business.stock > previous_stock:
        var truck := Yard.sprite(frame,"delivery",Rect2(520,260,176,112))
        var tween := truck.create_tween()
        tween.tween_property(truck,"position:x",240.0,0.65)
        tween.tween_interval(0.35)
        tween.tween_property(truck,"modulate:a",0.0,0.25)
        tween.tween_callback(truck.queue_free)

func _tasks() -> void:
    _head("‹ В город","town")
    _card(Rect2(16,125,608,724),"Дела в Заколдобино")
    var objective := "Поговори с владельцем свалки."
    if story.stage > 0:objective = "Обыщи кучи во дворе и собери машину."
    if story.can_roll():objective = "Испытай машину или встреть первую покупательницу."
    if story.business.first_sale:objective = "Развивай участок и поставляй кузова на разборку."
    _text(list,objective)
    _button(list,"На свалку",enter_yard,true)
    _button(list,"На рынок",_market)
    for entry in [["Профиль","Профиль"],["История операций","Финансы"],["Настройки","Настройки"]]:
        _button(list,entry[0],_open_external.bind(entry[1],"tasks","tasks"))

func _market() -> void:
    _open_external("Рынок запчастей","market","garage" if page=="garage" else "town")

func _open_external(title: String, place: String, return_to: String) -> void:
    market_return = return_to
    story.location = place
    external = true
    hide()
    hud.show()
    hud._open(title)
    hud.main_group.hide()
    hud._layout()

func _overlay_changed() -> void:
    if external and not hud.overlay.visible:
        external = false
        hud.hide()
        show()
        result = ""
        go(market_return)

func _drive() -> void:
    if not story.enter_car():return
    result = ""
    overview_distance = world._distance
    overview_yaw = world._yaw
    world._yaw = story.chassis.global_rotation.y
    world._distance = world.MIN_DISTANCE
    page = "drive"
    story.location = page
    world.show()
    world.get_node("Traffic").set_physics_process(true)
    world.get_node("Railway").set_process(true)
    hide()
    hud.show()

func _drive_changed() -> void:
    if page == "drive" and not hud.drive_group.visible:
        world._distance = overview_distance
        world._yaw = overview_yaw
        player.hide()
        player.collision_layer=0
        player.collision_mask=0
        hud.hide()
        show()
        go("town")

func _unhandled_key_input(event: InputEvent) -> void:
    if not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):return
    match page:
        "town":go("title")
        "yard","dialog","tasks":go("town")
        "find","business","garage":go("yard")
        "sale":go("garage")
    get_viewport().set_input_as_handled()
