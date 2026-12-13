extends Control
const TouchScroll = preload("res://ui/touch_scroll.gd")
const Yard = preload("res://locations/scrapyard/yard_view.gd")
const Business = preload("res://locations/scrapyard/business.gd")
const Market = preload("res://locations/market/market_view.gd")
var selling := false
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
var clock_label: Label
var heaps: Array[TextureRect] = []
var selected_slot := -1
var selected_items := {}
var by_condition := false
var previous := "town"
var collapsed := false
var last_minute := -1
var last_notice: Control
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
const AutoView = preload("res://locations/market/auto_view.gd")
var site_id := ""
const PLACE_SIGNS := [
    ["Автомойка","Districts/car_wash_lv5","WashCanopy"],
    ["Автосервис","ReferenceLayer/island_lv5","ServiceBuilding"],
    ["Шиномонтаж","ReferenceLayer/island_lv5","TireShop"],
    ["Гаражи","Districts/garage_coop_lv5","GarageRows"],
    ["Переработка","Districts/recycling_plant_lv5","ProcessingHall"],
    ["Авторынок","East/Showroom","ShowRoof"],
    ["Дом бабушки","East/Cottage","Cabin"]
]
var places: Array[Dictionary] = []
var pins: Array[Button] = []
var marker: Button
var market_marker: Button
var scrap_button: Button
var job_info: Label
var external := false
var market_return := "town"

func _ready() -> void:
    yard_roof = _roof_corners(yard_site,["Roof_Left","Roof_Right","Chimney"])
    market_roof = _roof_corners(market_site,["MarketStalls","MarketRoofDetails"])
    for spec in PLACE_SIGNS:
        var site := world.get_node(spec[1]) as Node3D
        var roof := site.find_child(spec[2],true,false) as MeshInstance3D
        var center := roof.to_global(roof.get_aabb().get_center())
        # Service and tyre shop share one lot, but have distinct entrances.
        var target := roof if site==world.get_node("ReferenceLayer/island_lv5") else site
        story.trade.sites[spec[0]] = center
        places.append({"caption":spec[0],"target":target,"corners":_roof_corners(site,[spec[2]]),"center":center})
    theme = hud.theme.duplicate()
    theme.set_stylebox("normal","Button",hud._box(Color("#173645"),Color("#486674"),2,18))
    theme.set_stylebox("hover","Button",hud._box(Color("#244959"),Color("#f9c453"),2,18))
    theme.set_stylebox("pressed","Button",hud._box(Color("#ffbe42"),Color("#ffdd86"),2,18))
    theme.set_type_variation("GoldButton","Button")
    for state in ["normal","hover","pressed"]:
        theme.set_stylebox(state,"GoldButton",hud._box(Color("#ffbe40") if state=="normal" else Color("#ffda79"),Color("#ffe09a"),2,18))
        theme.set_color("font_color" if state=="normal" else "font_"+state+"_color","GoldButton",Color("#192b34"))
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
        if child.has_meta("stretch"):
            child.size.y = float(child.get_meta("stretch"))+extra
        elif child.has_meta("anchor"):
            child.position.y = y + extra * float(child.get_meta("anchor"))
        elif child.name == "Foreground":
            child.size.y = 392.0+extra
        elif y >= 568.0:
            child.position.y = y + extra * clampf((y-450.0)/360.0,0,1)

    if page == "town":_place_markers()
    elif page == "market":Market.layout(self,extra)

func _clear() -> void:
    heaps.clear()
    clock_label = null
    last_notice = null
    car_preview = null
    money = null
    scrap_button = null
    job_info = null
    sheet = null
    pins.clear()
    marker = null
    market_marker = null
    for node in frame.get_children():
        frame.remove_child(node)
        node.queue_free()

func go(next: String) -> void:
    if busy:return
    if next!=page:
        selected_slot = -1
        selected_items.clear()
        if next in ["tasks","storage","profile"]:previous = page if page in ["town","yard","garage","business"] else previous
        result = ""
    if next!=page:story.market_stall = -1
    page = next
    player.hide()
    player.collision_layer = 0
    player.collision_mask = 0
    story.location = "yard" if next in ["yard","dialog","garage","business","sale","mentor"] else next
    if next=="site" and site_id=="Дом бабушки":story.location="yard"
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
    background.visible = not page in ["town","site"]
    mouse_filter = MOUSE_FILTER_IGNORE if page == "town" else MOUSE_FILTER_STOP
    # The town stays resident to preserve its camera, without rendering it behind the yard.
    world.visible = page in ["town","site"]
    world.get_node("Traffic").set_physics_process(world.visible)
    world.get_node("Railway").set_process(world.visible)

    match page:
        "title","yard","dialog","garage","business","sale","mentor":
            Yard.backdrop(frame)
            for index in Yard.PILES.size():
                var remaining: int = story.remaining["Pile%d" % (index+1)].size()
                var heap := Yard.heap(frame,index,remaining,story.YARD_LOOT[index].size())
                heap.set_meta("anchor",.08+.23*(index%3))
                heaps.append(heap)
            Yard.equipment(frame,story.business.level)
            if not story.business.needs_shell and page != "garage":
                var body := Yard.car(frame,story,Rect2(95,602,450,209))
                body.set_meta("anchor",.78)
                if page == "yard":
                    var target := _button(body,"",go.bind("garage"))
                    target.flat = true
                    target.focus_mode = FOCUS_NONE
                    target.tooltip_text = "Осмотреть автомобиль"
                    target.accessibility_name = "Осмотреть автомобиль"
                    target.size = Vector2(560,260)

    match page:
        "title":_title()
        "town":_town()
        "market":Market.build(self)
        "yard":_yard()
        "dialog":_dialog()
        "storage":_storage()
        "profile":_profile()
        "mentor":_mentor()
        "garage":_garage()
        "business":_business()
        "site":AutoView.show_site(self)
        "tasks":_tasks()
    if page in ["town","garage","business","storage","tasks","yard","market","site"]:_navigation()
    _layout()
    _wallet()
    var first := frame.find_children("*","Button",true,false)
    if page=="title" and not first.is_empty():(first[0] as Button).grab_focus()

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
    panel.add_theme_stylebox_override("panel",hud._box(Color("#122b38f8"),Color("#54727a"),2,20))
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

func _head(back: String, next: String, override_back := Callable()) -> void:
    var action := override_back if override_back.is_valid() else go.bind(next)
    if page=="town":
        back = "Ур. %d" % player.level
        action = go.bind("profile")
    var left := _at(back,Rect2(14,14,174,66),action)
    if page=="town":
        left.icon = hud._icon("person",Color("#ffce64"))
        left.expand_icon = true
        left.add_theme_constant_override("icon_max_width",34)
    clock_label = _text(_panel(Rect2(197,14,196,66)),"",20)
    clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _update_clock()
    var panel := _panel(Rect2(402,14,224,66))
    money = _text(panel,"",26)
    money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _update_clock() -> void:
    if is_instance_valid(clock_label):
        last_minute = floori(story.economy.seconds*6.0)
        clock_label.text = story.economy.clock_text()

func _wallet() -> void:
    if is_instance_valid(money):
        money.text = "%s ₽" % player.rubles
        if page=="town":
            money.add_theme_font_size_override("font_size",21)
            money.text += "  ·  %d V" % player.vossens

func _title() -> void:
    _card(Rect2(24,749,592,197),"GrandAutoLife")
    sheet.get_parent().set_meta("anchor",1.0)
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
    for place in places:
        pins.append(_map_sign(place.caption,_focus_place.bind(place)))
    var compass := _at("",Rect2(550,759,72,72),world.call.bind("_reset_yaw"))
    compass.set_meta("anchor",1.0)
    _icon_button(compass,"compass","На север")
    var center := _at("",Rect2(550,674,72,72),_initial_view)
    center.set_meta("anchor",1.0)
    _icon_button(center,"map","Показать район")
    var east := _at("Авторынок ›",Rect2(432,595,190,62),_visit.bind("Авторынок"))
    east.set_meta("anchor",1.0)
    if result.is_empty():
        if not collapsed:
            var goal := _at(_objective(),Rect2(14,92,535,62),go.bind("tasks"))
            goal.add_theme_font_size_override("font_size",21)
        _at("+" if collapsed else "−",Rect2(557,92,69,62),_toggle_goal)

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
    if visible and is_instance_valid(clock_label) and last_minute != floori(story.economy.seconds*6.0):_update_clock()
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

func _focus_place(place: Dictionary) -> void:
    _visit(place.caption)

func _visit(id: String) -> void:
    site_id = id
    result = ""
    var center: Vector3 = story.trade.sites[id]
    world._yaw = .12 if id in ["Авторынок","Дом бабушки"] else world.INITIAL_YAW
    world._distance = 29.0 if id=="Дом бабушки" else (42.0 if id=="Авторынок" else 60.0)
    var back := Vector2(sin(world._yaw),cos(world._yaw))
    world._focus = Vector2(center.x,center.z)+back*world._distance*.22
    world._apply_camera()
    go("site")

func _deal(id: String,action: String,amount: int) -> void:
    result = story.trade.transact(story,id,action,amount)
    player.hide()
    _render()

func _place_markers() -> void:
    if not is_instance_valid(marker) or frame.scale.x <= 0:return
    _project(marker,yard_roof)
    _project(market_marker,market_roof)
    var ordered: Array[Button] = [marker,market_marker]
    for i in pins.size():
        _project(pins[i],places[i].corners)
        ordered.append(pins[i])
    # Stack from the lowest roof up. Each adjustment clears one more sign.
    ordered.sort_custom(func(a,b):return a.position.y>b.position.y)
    var occupied: Array[Rect2] = []
    for pin in ordered:
        if not pin.visible:continue
        for rect in occupied:
            if pin.get_rect().intersects(rect):
                pin.position.y = rect.position.y-pin.size.y-9
        if pin.position.y < (86 if collapsed else 160):
            pin.hide()
        else:
            occupied.append(pin.get_rect())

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
    if pin.visible:
        pin.position.x = clampf(pin.position.x,4.0,frame.size.x-pin.size.x-4.0)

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
    else:
        for place in places:
            if place.target.is_ancestor_of(collider):
                _focus_place(place)
                return

func enter_yard() -> void:
    result = ""
    if story.stage == 0:
        dialog_line = 0
        go("dialog")
    else:go("yard")

func _open_garage() -> void:
    if story.stage == 0:enter_yard()
    else:go("garage")

func _icon_button(button: Button,id: String,caption: String) -> void:
    button.icon = hud._icon(id,Color("#ffcb61"))
    button.expand_icon = true
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.add_theme_constant_override("icon_max_width",38)
    button.accessibility_name = caption

func _navigation() -> void:
    var compact := page=="yard" and not external
    var entries := [["town","Город","map"],["storage","Склад","bag"],["garage","Авто","car"],["business","Бизнес","money"],["tasks","Задания","quest"]]
    if compact:entries = [entries[1],entries[4]]
    var panel := _panel(Rect2(10,850,620,100))
    var row := HBoxContainer.new()
    panel.add_child(row)
    for entry in entries:
        var active: bool = entry[0]==page and not external
        var item := _button(row,entry[1],_navigate.bind(entry[0]),active)
        item.size_flags_horizontal = SIZE_EXPAND_FILL
        item.add_theme_font_size_override("font_size",21 if compact else 19)
        item.expand_icon = true
        item.add_theme_constant_override("icon_max_width",40 if entry[0]=="garage" else 32)
        item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        item.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
        var tint := Color("#172e37") if active else Color("#ffcd68")
        item.icon = hud._icon(entry[2],tint)
        item.name = "Tab_"+entry[0]

func _navigate(destination: String) -> void:
    if busy:return
    if external:
        hud._close()
        if page==destination:return
    if destination=="town" and page=="town":
        if story.business.needs_shell or story.stage==0:_initial_view()
        else:
            var pos: Vector3 = story.chassis.global_position
            world._focus = Vector2(pos.x,pos.z)
            world._distance = 36.0
        return
    if destination in ["garage","business"] and story.stage==0:
        enter_yard()
        return
    if destination!=page:
        result = ""
        go(destination)

func _toggle_goal() -> void:
    collapsed = not collapsed
    _render()

func _refresh_daily_stock() -> void:
    if not visible or external or busy:return
    if page=="site":_render()
    elif page=="market" and story.market_stall>=0:
        story.trade_feedback = "Наступил новый день. Цены и запасы обновились."
        _render()
    elif page=="yard":_render()
    elif page=="storage":
        selected_items.clear()
        _render()

func _yard() -> void:
    _head("‹ Город","town")
    var caption := "Ангар  ·  ур. %d" % story.business.level if story.business.first_sale else "Наставник"
    var hangar := _at(caption,Rect2(187,89,266,96),go.bind("business" if story.business.first_sale else "mentor"))
    hangar.flat = true
    hangar.add_theme_color_override("font_outline_color",Color("#12232d"))
    hangar.add_theme_constant_override("outline_size",10)
    for i in Yard.PILES.size():
        var rect: Rect2 = Yard.PILES[i]
        var left: int = story.remaining["Pile%d" % (i+1)].size()
        var target := _at("",rect,_search.bind(i))
        target.set_meta("anchor",heaps[i].get_meta("anchor"))
        target.disabled = left == 0
        target.flat = true
        target.focus_mode = FOCUS_NONE
        target.accessibility_name = "Поиск · осталось %d" % left
        var badge := PanelContainer.new()
        badge.mouse_filter = MOUSE_FILTER_IGNORE
        target.add_child(badge)
        badge.position = Vector2(54,91)
        var color := Color("#193542") if left>0 else Color("#494b4e")
        badge.add_theme_stylebox_override("panel",hud._box(color,Color("#ffe09a") if left else Color("#aaaaaa"),2,20))
        var count: Label = hud._label("%d / %d" % [left,story.YARD_LOOT[i].size()] if left else "Завтра",22)
        var stats := HBoxContainer.new()
        stats.mouse_filter = MOUSE_FILTER_IGNORE
        badge.add_child(stats)
        if left:
            var glass := TextureRect.new()
            glass.texture = hud._icon("search",Color("#ffcc5e"))
            glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            glass.custom_minimum_size = Vector2(25,25)
            glass.mouse_filter = MOUSE_FILTER_IGNORE
            stats.add_child(glass)
        count.custom_minimum_size.x = 57 if left else 95
        count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        stats.add_child(count)
    if story.business.stock > 0:Yard.sprite(frame,"delivery",Rect2(239,217,150,96))
    if story.business.needs_shell:
        _at("Купить кузов · 250 ₽",Rect2(123,696,394,80),go.bind("garage"),true)
    else:
        var progress := _at("Сборка  %d / %d" % [story.installed_total(),story.total_slots()],Rect2(185,778,270,60),go.bind("garage"))
        progress.add_theme_font_size_override("font_size",22)

func _mentor() -> void:
    _head("‹ Во двор","yard")
    _card(Rect2(22,213,596,460),"Владелец свалки")
    var face := Yard.sprite(list,"owner",Rect2(0,0,110,110))
    face.custom_minimum_size.y=125
    face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _text(list,"«Проверь, как машина держит дорогу. Потом познакомлю тебя с покупательницей»." if story.can_roll() else "«Ищи детали в любой куче. Всё, что найдёшь, я сложу на склад. Нажми на машину, чтобы начать сборку».")
    _button(list,"К машине",go.bind("garage"),true)
    _button(list,"Условия выкупа",go.bind("business"))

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
    if busy or page!="yard":return
    var pile := "Pile%d" % (index+1)
    if story.remaining[pile].is_empty():return
    var before: int = story.items.size()
    var feedback: String = story.search(pile)
    if story.items.size()==before:
        _notice(feedback)
        return
    var part: Dictionary = story.items.back()
    busy = true
    var heap := heaps[index]
    var x := heap.position.x
    var tween := heap.create_tween()
    for shift in [8,-6,4,0]:tween.tween_property(heap,"position:x",x+shift,.055)
    tween.tween_callback(_found.bind(index,part))

func _found(index: int,part: Dictionary) -> void:
    busy = false
    _render()
    var origin := heaps[index].position + Vector2(70,0)
    var dust := CPUParticles2D.new()
    frame.add_child(dust)
    dust.position = origin+Vector2(45,76)
    dust.one_shot = true
    dust.amount = 16
    dust.explosiveness = 1.0
    dust.lifetime = .42
    dust.direction = Vector2.UP
    dust.spread = 81
    dust.gravity = Vector2(0,125)
    dust.initial_velocity_min = 75
    dust.initial_velocity_max = 180
    dust.scale_amount_min = 3
    dust.scale_amount_max = 7
    dust.color = Color("#eaca8dab")
    dust.finished.connect(dust.queue_free)
    dust.emitting = true
    var icon := TextureRect.new()
    icon.texture = Yard.TEXTURES.get(part.id,hud._icon(hud._part_icon(part.id),Color("#ffe294")))
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = MOUSE_FILTER_IGNORE
    frame.add_child(icon)
    icon.size = Vector2(86,86)
    icon.position = origin
    var fly := icon.create_tween()
    fly.tween_property(icon,"position",origin-Vector2(0,60),.16)
    fly.tween_property(icon,"position",Vector2(124,frame.size.y-105),.47).set_trans(Tween.TRANS_QUAD)
    fly.parallel().tween_property(icon,"scale",Vector2.ONE*.45,.47)
    fly.tween_callback(icon.queue_free)
    var value: int = story.market_sale_price(part)
    var quality := "%d%%" % part.condition
    var best: int = story.component_condition(part.id)
    if best>0 and part.condition>best:quality = "%d → %d%%" % [best,part.condition]
    _notice("%s · %s · %d ₽" % [part.name,quality,value])

func _notice(message: String) -> void:
    if is_instance_valid(last_notice):last_notice.queue_free()
    var panel := _panel(Rect2(50,90,540,70))
    last_notice = panel
    panel.mouse_filter = MOUSE_FILTER_IGNORE
    var label := _text(panel,message,22)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var tween := panel.create_tween()
    tween.tween_interval(1.5)
    tween.tween_property(panel,"modulate:a",0,.25)
    tween.tween_callback(panel.queue_free)

func _garage() -> void:
    var shade := ColorRect.new()
    shade.color = Color("#071a25bc")
    shade.size = Vector2(640,960)
    shade.set_meta("stretch",960)
    frame.add_child(shade)
    _head("‹ Во двор","yard")
    if story.business.needs_shell:
        _card(Rect2(16,255,608,510),"Следующий автомобиль")
        _text(list,"Место для машины свободно.")
        _button(list,"Купить на авторынке",_visit.bind("Авторынок"))
        _button(list,"Частники в гаражах",_visit.bind("Гаражи"))
        if not result.is_empty():_text(list,result)
        _button(list,"Купить кузов · 250 ₽",_work.bind("shell"),true)
        _button(list,"К участку",go.bind("business"))
        return
    car_preview = Yard.car(frame,story,Rect2(42,205,556,258))
    var slots: Array = story.assembly_slots()
    var top := {"engine":0,"battery":1,"starter":2,"radiator":3}
    var bottom := {"suspension":0,"seat":1,"doors":2}
    for i in slots.size():
        var slot: Dictionary = slots[i]
        var rect: Rect2
        if slot.id=="wheel":
            rect = Rect2(14+int(slot.slot)*154,435,148,72)
        elif top.has(slot.id):
            rect = Rect2(14+int(top[slot.id])*154,105,148,76)
        else:
            rect = Rect2(14+int(bottom[slot.id])*205,516,198,70)
        var label: String = {"battery":"АКБ","doors":"Двери","wheel":"Колесо %d" % (slot.slot+1)}.get(slot.id,slot.name)
        var color := Color("#e66b52") if slot.current.is_empty() else Color("#f0eee3")
        var detail := "Нет" if slot.current.is_empty() else "%d%%" % slot.current.condition
        if slot.actionable:
            color = Color("#65e1a3") if slot.current.is_empty() else Color("#ffd15f")
            detail = "+ %d%%" % slot.candidate.condition if slot.current.is_empty() else "%d → %d%%" % [slot.current.condition,slot.candidate.condition]
        var button := _at(label+"\n"+detail,rect,_choose_slot.bind(i))
        button.add_theme_font_size_override("font_size",19)
        button.add_theme_stylebox_override("normal",hud._box(Color("#254658") if selected_slot==i else Color("#112934"),color,4 if selected_slot==i else 2,16))
        button.add_theme_color_override("font_color",color)
    if selected_slot>=0:
        var slot: Dictionary = slots[selected_slot]
        _card(Rect2(14,598,612,156),slot.name)
        sheet.get_parent().set_meta("stretch",156)
        if slot.actionable:
            for part in story.items+[story.carried]:
                if part.get("id","")!=slot.id:continue
                if not slot.current.is_empty() and part.condition<=slot.current.condition:continue
                var caption := "Установить · %d%%" % part.condition if slot.current.is_empty() else "Заменить · %d%% → %d%%" % [slot.current.condition,part.condition]
                _button(list,caption,_fit.bind(slot.id,slot.slot,str(part.uid)),true)
        else:
            _button(list,"Найти на рынке" if slot.current.is_empty() else "Посмотреть на рынке",_market)
    else:
        var info := _panel(Rect2(14,598,612,156))
        info.set_meta("anchor",.42)
        var stack := VBoxContainer.new()
        info.add_child(stack)
        var summary := _text(stack,result if not result.is_empty() else story.assembly_text(),22)
        stack.add_child(hud._progress(story.installed_total(),story.total_slots()))
        summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var drive := _at("За руль",Rect2(14,766,300,72),_drive,true)
    var sell := _at("Продать",Rect2(326,766,300,72),_visit.bind("Авторынок" if story.business.first_sale else "Дом бабушки"))
    sell.disabled = not story.can_roll() or story.component_condition("engine")<=0
    drive.set_meta("anchor",1.0)
    sell.set_meta("anchor",1.0)

func _choose_slot(index: int) -> void:
    selected_slot = -1 if selected_slot==index else index
    result = ""
    _render()

func _fit(id: String, slot: int,uid := "") -> void:
    var success := bool(story.fit_from_inventory(id,slot,uid))
    result = ("Установлено: "+str(story.PARTS[id])+" · %d/%d" % [story.installed_total(),story.total_slots()]) if success else "Установка недоступна."
    selected_slot = -1
    _render()
    if success and is_instance_valid(car_preview):
        var resting_y := car_preview.position.y
        car_preview.position.y += 8
        car_preview.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(car_preview,"position:y",resting_y,0.28)

func _sell(honest: bool) -> void:
    if story.sell_first_car(honest):
        go("business")
        _notice("Продано · награда в заданиях")
    else:_text(list,story.save_status)

func _business() -> void:
    _head("‹ Во двор","yard")
    var b = story.business
    _card(Rect2(16,275,608,556),"Разборка  ·  "+str(Business.LEVEL_NAMES[b.level]))
    sheet.get_parent().set_meta("stretch",556)
    _button(list,"Доходы и расходы",_open_external.bind("Финансы","business","business"))
    if not result.is_empty():_text(list,result,20)
    job_info = _text(list,"",22)
    _business_changed()
    if b.first_sale:
        _button(list,"Авторынок · сделки",_visit.bind("Авторынок"),true)
        _button(list,"Гаражи · частники",_visit.bind("Гаражи"))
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

    if b.first_sale:
        _text(list,"Городские предприятия",26)
        AutoView.ownership(self,"Рынок")
        for id in story.trade.COST:
            if id in ["Рынок","Гаражи","Авторынок"]:continue
            _button(list,id+(" · куплено" if story.trade.owned.has(id) else " ›"),_visit.bind(id))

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

func _objective() -> String:
    if story.stage==0:return "Поговори с владельцем свалки"
    if story.business.first_sale and not story.claimed.has("deal"):return "Первая сделка · забери награду"
    if story.quest_done("trial") and not story.claimed.has("trial"):return "Обкатка · забери награду"
    if story.business.needs_shell:return "Купи кузов для следующей машины"
    if story.business.first_sale and story.trade.ready(story):return "Авторынок или сделка в гаражах"
    if not story.can_roll():return "Собери машину · %d / %d" % [story.installed_total(),story.total_slots()]
    if story.component_condition("engine")<=0:return "Замени двигатель в гараже"
    if not story.quest_done("trial"):return "Обкатка · %d / 50 м" % story.trial_meters
    if not story.business.first_sale:return "Встреть первую покупательницу"
    return "Развивай разборку"

func _tasks() -> void:
    _head("‹ Назад",previous)
    _card(Rect2(16,105,608,724),"Задания")
    sheet.get_parent().set_meta("stretch",724)
    if not story.can_roll() and not story.business.first_sale:
        _text(list,_objective(),23)
        _button(list,"На свалку",enter_yard,true)
        _text(list,"Собери четыре колеса, подвеску, двигатель и сиденье. Откроются два задания.",22)
    else:
        _quest_row("trial","Обкатка","Проедь 50 м за рулём собранной машины. Пробег складывается из всех поездок.")
        _quest_row("deal","Первая сделка","Продай первую машину покупательнице. Откроется выкуп участка.")
    if story.business.first_sale:_button(list,"Перейти на авторынок",_visit.bind("Авторынок"),true)
    _button(list,"Рынок запчастей",_market)
    if story.can_roll() or story.business.first_sale:_button(list,"На свалку",enter_yard)

func _quest_row(id: String,title: String,description: String) -> void:
    var reward: int = story.QUEST_REWARDS[id]
    _text(list,title+"   +%d ₽" % reward,27).modulate = Color("#ffcf66")
    _text(list,description,21)
    if story.claimed.has(id):
        _text(list,"Выполнено · награда получена",21).modulate = Color("#65e1a3")
    elif story.quest_done(id):
        _button(list,"Забрать %d ₽" % reward,_claim.bind(id),true)
    elif id=="trial":
        list.add_child(hud._progress(story.trial_meters,story.TRIAL_METERS))
        _button(list,"К машине · %d / 50 м" % story.trial_meters,_open_garage)
    else:
        _button(list,"Осмотреть авто",_open_garage)

func _claim(id: String) -> void:
    if story.claim_quest(id):
        _render()
        _notice("Получено %d ₽" % story.QUEST_REWARDS[id])
    else:_notice(story.save_status)

func _profile() -> void:
    _head("‹ Назад",previous)
    _card(Rect2(16,110,608,732),str(story.profile.name))
    _text(list,"Уровень %d · Опыт %d / %d · Воссены %d" % [player.level,player.xp,player.xp_goal,player.vossens],22)
    for entry in [["Профиль","Профиль"],["История операций","Финансы"],["Настройки","Настройки"]]:
        _button(list,entry[0],_open_external.bind(entry[1],"profile","profile"))
    _button(list,"Главное меню",go.bind("title"))

func _storage() -> void:
    _head("‹ Назад",previous)
    var sorter := _at("По состоянию" if not by_condition else "По типу",Rect2(16,96,298,66),_sort_storage)
    sorter.add_theme_font_size_override("font_size",22)
    _at("Рынок",Rect2(326,96,298,66),_market)
    _card(Rect2(16,176,608,570),"Склад · %d" % story.items.size())
    sheet.get_parent().set_meta("stretch",570)
    if not story.carried.is_empty():
        _button(list,"Убрать деталь из рук",func():story.put_away();_render())
    if story.items.is_empty():
        _text(list,"Здесь появятся найденные детали. Нажми на любую кучу во дворе.")
        _button(list,"На свалку",enter_yard,true)
    var slots: Array = story.assembly_slots()
    var parts: Array = story.items.duplicate()
    parts.sort_custom(func(a,b):
        if by_condition or a.id==b.id:return a.condition>b.condition
        return str(a.name)<str(b.name))
    for part in parts:
        var row := HBoxContainer.new()
        list.add_child(row)
        var price: int = story.market_sale_price(part)
        var uid := str(part.uid)
        var pick := _button(row,"%s · %d%%\n%d ₽" % [part.name,part.condition,price],_toggle_part.bind(uid,price),selected_items.has(uid))
        pick.size_flags_horizontal = SIZE_EXPAND_FILL
        pick.add_theme_font_size_override("font_size",20)
        pick.custom_minimum_size.y=82
        pick.icon = Yard.TEXTURES.get(part.id,hud._icon(hud._part_icon(part.id)))
        pick.expand_icon = true
        pick.add_theme_constant_override("icon_max_width",64)
        var best := -1
        var quality := 101
        for slot in slots:
            if slot.id!=part.id:continue
            var installed := int(slot.current.get("condition",-1))
            if installed<quality and installed<int(part.condition):
                best = slot.slot
                quality = installed
        if best>=0 and story.stage>0 and not story.business.needs_shell:
            var action := _button(row,"Установить" if quality<0 else "Заменить\n%d → %d%%" % [quality,part.condition],_install_stock.bind(part.id,best,uid))
            action.add_theme_font_size_override("font_size",20)
            action.custom_minimum_size.x = 168
    var sum := 0
    for value in selected_items.values():sum+=int(value)
    var sell := _at("Продать выбранное · %d ₽" % sum,Rect2(16,764,608,72),_sell_stock,true)
    sell.set_meta("anchor",1.0)
    sell.disabled = selected_items.is_empty()

func _sort_storage() -> void:
    by_condition = not by_condition
    _render()

func _toggle_part(uid: String,price: int) -> void:
    var offset := sheet.scroll_vertical
    if selected_items.has(uid):selected_items.erase(uid)
    else:selected_items[uid]=price
    _render()
    sheet.set_deferred("scroll_vertical",offset)

func _install_stock(id: String,slot: int,uid: String) -> void:
    go("garage")
    _fit(id,slot,uid)

func _sell_stock() -> void:
    if page!="storage" or selected_items.is_empty():return
    var success: bool = story.sell_selection(selected_items)
    selected_items.clear()
    _render()
    _notice("Продано" if success else "Проверь цену и повтори продажу")

func _market() -> void:
    market_return = page
    go("market")

func _stall(index: int) -> void:
    if index==5:
        _notice("Особые товары появятся позже")
        return
    story.market_stall = index
    _trade_mode(false)

func _trade_mode(sell: bool) -> void:
    selling = sell
    story.trade_feedback = ""
    _render()

func _trade(key: String, price: int) -> void:
    var offset := sheet.scroll_vertical
    if selling:story.sell_part(key,price)
    else:story.buy_part(key,price)
    _render()
    sheet.set_deferred("scroll_vertical",offset)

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
    world._distance = world.drive_distance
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
    if external or not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):return
    match page:
        "town":go("title")
        "market":
            if story.market_stall>=0:_stall(-1)
            else:go(market_return)
        "yard","dialog":go("town")
        "storage","tasks","profile":go(previous)
        "mentor","business","garage":go("yard")
        "site":go("town")
    get_viewport().set_input_as_handled()
