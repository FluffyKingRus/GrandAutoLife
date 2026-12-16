extends RefCounted
const Metal=preload("res://ui/metal.gd")
const TouchScroll=preload("res://ui/touch_scroll.gd")
const Tutorial=preload("res://game/tutorial.gd")
const PLACE_SIGNS := [
    ["Автомойка","Districts/car_wash_lv5","WashCanopy"],
    ["Автосервис","ReferenceLayer/island_lv5","ServiceBuilding"],
    ["Шиномонтаж","ReferenceLayer/island_lv5","TireShop"],
    ["Гаражи","Districts/garage_coop_lv5","GarageRows"],
    ["Переработка","Districts/recycling_plant_lv5","ProcessingHall"],
    ["Автосалон","East/Showroom","ShowRoof"],
    ["Дом бабушки","East/Cottage","Cabin"]
]

## Register authored building labels once, separately from driveable arrival points.
static func register_sites(ui) -> void:
    ui.yard_roof = roof_corners(ui,ui.yard_site,["Roof_Left","Roof_Right","Chimney"])
    ui.market_roof = roof_corners(ui,ui.market_site,["MarketStalls","MarketRoofDetails"])
    var signs := PLACE_SIGNS.duplicate()
    for entry in ui.world.get_node("East").SITES:
        if entry[0]=="Склад":continue
        signs.append([entry[0],"East/"+entry[0],"Roof"])
    for spec in signs:
        var site := ui.world.get_node(spec[1]) as Node3D
        var roof := site.find_child(spec[2],true,false) as MeshInstance3D
        var center := roof.to_global(roof.get_aabb().get_center())
        # Service and tyre shop share one lot, but have distinct entrances.
        var target: Node3D = roof if site==ui.world.get_node("ReferenceLayer/island_lv5") else site
        ui.story.trade.sites[spec[0]] = center
        ui.places.append({"caption":spec[0],"target":target,"corners":roof_corners(ui,site,[spec[2]]),"center":center})
    ui.arrivals.configure(ui.world,ui.story)
    var services:Dictionary=ui.yard_site.install_services()
    for id in services:
        var point:Vector3=services[id]
        ui.story.trade.sites[id]=point
        ui.places.append({"caption":id,"target":ui.yard_site,"center":point,"corners":PackedVector3Array([point])})

static func register_coast(ui) -> void:
    for entry in [["Нудистский пляж",ui.waterfront.BEACH],["Пятачок",ui.waterfront.PARK]]:
        var point: Vector3 = entry[1]
        ui.places.append({"caption":entry[0],"center":point,"corners":PackedVector3Array([point+Vector3.UP*3]),"coast":true})

static func show(ui) -> void:
    ui._head("Меню","town")
    ui.marker = ui._map_sign("Свалка",ui.enter_yard)
    ui.market_marker = ui._map_sign("Рынок",ui._market)
    for place in ui.places:
        ui.pins.append(ui._map_sign(ui.site_title(place.caption),ui._focus_place.bind(place)))
    if ui.story.stage>0 and not ui.story.business.needs_shell:
        ui.car_pin = ui._map_sign("Моё авто",ui._car_action)
        ui.car_pin.add_theme_stylebox_override("normal",Metal.skin("key"))
        ui.car_pin.icon=ui.hud._icon("car",Metal.AMBER)
        ui.car_pin.expand_icon=true
        ui.car_pin.add_theme_constant_override("icon_max_width",27)
        ui.car_pin.size=Vector2(169,54)
        ui.car_pin.get_child(-1).color = Metal.AMBER
        ui.car_ring = Line2D.new()
        ui.car_ring.width = 4
        ui.car_ring.default_color = Metal.AMBER
        ui.car_ring.antialiased = true
        for i in 41:
            var a := TAU*i/40
            ui.car_ring.add_point(Vector2(62*cos(a),33*sin(a)))
        ui.car_pin.add_child(ui.car_ring)
        var pulse: Tween = ui.car_ring.create_tween().set_loops()
        pulse.tween_property(ui.car_ring,"modulate:a",.42,.65)
        pulse.tween_property(ui.car_ring,"modulate:a",1.0,.65)
    var compass: Button = ui._at("",Rect2(550,759,72,72),ui.world.call.bind("_reset_yaw"))
    compass.name="Compass"
    compass.set_meta("anchor",1.0)
    ui._icon_button(compass,"compass","На север")
    var center: Button = ui._at("",Rect2(550,674,72,72),ui._initial_view)
    center.set_meta("anchor",1.0)
    ui._icon_button(center,"map","Показать район")
    if ui.result.is_empty():
        var tasks: Button = ui._at("",Rect2(14,104,54,54),ui.go.bind("tasks"))
        var toggle: Button = ui._at("",Rect2(572,104,54,54),ui._toggle_labels)
        for button in [tasks,toggle]:
            button.custom_minimum_size = Vector2(54,54)
            button.size = Vector2(54,54)
        ui._icon_button(tasks,"quest","Задания")
        ui._icon_button(toggle,["tags","smart","hidden"][ui.label_mode],["Все метки","Умные метки","Метки выключены"][ui.label_mode])
        toggle.tooltip_text = toggle.accessibility_name
        var goal: Button = ui._at(ui._objective(),Rect2(76,104,488,54),ui._do_goal)
        goal.custom_minimum_size.y = 54
        goal.size.y = 54
        goal.add_theme_font_size_override("font_size",19)
        goal.clip_text = true
        goal.tooltip_text = goal.text

    if not ui.result.is_empty():
        var panel: PanelContainer = ui._panel(Rect2(20,88,600,252))
        var stack := VBoxContainer.new()
        panel.add_child(stack)
        ui.sheet = TouchScroll.new()
        ui.sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        ui.sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
        stack.add_child(ui.sheet)
        var message: Label = ui._text(ui.sheet,ui.result,27)
        message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        ui._button(stack,"Понятно",ui._dismiss_town_message)

static func sign(ui, caption: String, action: Callable) -> Button:
    var button: Button = ui._button(ui.frame,caption,action)
    if ui.page=="town" and caption!="Моё авто":
        var icons:={"Свалка":"hook","Рынок":"store","Автосервис":"tool","Автомойка":"drop","Автосалон":"car","Шиномонтаж":"suspension","Банк":"coins","МРЭО":"shield","Тюрьма":"shield","Дом бабушки":"house","Дом игрока":"house","Мой дом":"house","Штрафстоянка":"car","Склад":"bag"}
        var target: String=Tutorial.highlight_target(ui.story)
        button.accessibility_name=caption
        button.set_meta("objective",caption==target)
        button.theme_type_variation="LocationPin"
        if not ui.theme.has_stylebox("normal","LocationPin"):
            ui.theme.set_type_variation("LocationPin","Button")
            for state in ["normal","hover","pressed","focus","hover_pressed"]:
                ui.theme.set_stylebox(state,"LocationPin",StyleBoxEmpty.new())
        button.icon=ui.hud._icon("pin_"+icons.get(caption,"case"),Metal.AMBER)
        button.expand_icon=true
        button.vertical_icon_alignment=VERTICAL_ALIGNMENT_BOTTOM
        button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
        button.add_theme_constant_override("icon_max_width",47)
        button.add_theme_font_size_override("font_size",23)
        button.add_theme_color_override("font_outline_color",Color("#160f0c"))
        button.add_theme_constant_override("outline_size",7)
        if caption==target:button.add_theme_color_override("font_color",Metal.AMBER)
        return button
    button.custom_minimum_size = Vector2(104,44)
    button.add_theme_font_size_override("font_size",22)
    button.theme_type_variation = "MapSign"
    if not ui.theme.has_stylebox("normal","MapSign"):
        ui.theme.set_type_variation("MapSign","Button")
        ui.theme.set_stylebox("normal","MapSign",ui.hud._box(Color("#26342e"),Color("#d6bb78"),2,12))
    button.size = button.get_combined_minimum_size()
    var tip := Polygon2D.new()
    tip.polygon = PackedVector2Array([Vector2(-5,0),Vector2(5,0),Vector2(0,6)])
    tip.color = Color("#d6bb78")
    tip.position = Vector2(button.size.x*0.5,button.size.y)
    button.add_child(tip)
    return button

static func roof_corners(ui, site: Node3D, mesh_names: Array) -> PackedVector3Array:
    var corners := PackedVector3Array()
    for mesh_name: String in mesh_names:
        var roof := site.find_child(mesh_name,true,false) as MeshInstance3D
        var bounds := roof.get_aabb()
        for i in 8:corners.append(roof.to_global(bounds.get_endpoint(i)))
    return corners

static func focus_place(ui, place: Dictionary) -> void:
    if place.has("coast"):
        ui._locate(place.center)
        ui.world._distance = 48.0
        ui.world._apply_camera()
        return
    ui._visit(place.caption)

static func car_action(ui) -> void:
    if not ui.car_ring.visible:ui._navigate("town")
    elif ui.story.trade.ready(ui.story):ui._request_drive()
    else:ui._open_garage()

static func place_markers(ui) -> void:
    if not is_instance_valid(ui.marker) or ui.frame.scale.x <= 0:return
    ui._project(ui.marker,ui.yard_roof)
    ui._project(ui.market_marker,ui.market_roof)
    var ordered: Array[Button] = [ui.marker,ui.market_marker]
    for i in ui.pins.size():
        ui._project(ui.pins[i],ui.places[i].corners)
        ordered.append(ui.pins[i])
    # Stack from the lowest roof up. Each adjustment clears one more sign.
    if ui.label_mode == ui.Labels.SMART:
        var center: Vector2 = ui.frame.size * .5
        ordered.sort_custom(func(a,b):return a.get_rect().get_center().distance_squared_to(center) < b.get_rect().get_center().distance_squared_to(center))
    else:
        ordered.sort_custom(func(a,b):return a.position.y>b.position.y)
    var occupied: Array[Rect2] = []
    if ui.car_pin:
        var camera: Camera3D = ui.world.get_node("MapCamera")
        var pos: Vector3 = ui.story.chassis.global_position
        var point: Vector2 = ui.frame.get_global_transform().affine_inverse()*camera.unproject_position(pos)
        ui.car_pin.visible = ui.result.is_empty()
        ui.car_ring.visible = not camera.is_position_behind(pos) and Rect2(20,260,600,ui.frame.size.y-420).has_point(point)
        ui.car_pin.get_child(0).visible = ui.car_ring.visible
        ui.car_pin.text = "Моё авто" if ui.car_ring.visible else "К машине"
        ui.car_pin.position = Vector2(clampf(point.x-ui.car_pin.size.x*.5,4,636-ui.car_pin.size.x),point.y-103) if ui.car_ring.visible else Vector2(16,ui.frame.size.y-193)
        ui.car_ring.position = point-ui.car_pin.position
        ui.car_ring.scale = Vector2.ONE*clampf(42.0/ui.world._distance,.6,2.0)
        if ui.car_pin.visible:occupied.append(ui.car_pin.get_rect())
    var highlighted := false
    for pin in ordered:
        if not pin.visible:continue
        if ui.label_mode == ui.Labels.SMART:
            pin.modulate = Color.WHITE
            if ui.world._distance > 180 and highlighted and pin != ui.marker:
                pin.hide()
                continue
        for rect in occupied:
            if pin.get_rect().intersects(rect):
                if ui.label_mode == ui.Labels.SMART:
                    pin.hide()
                    break
                pin.position.y = rect.position.y-pin.size.y-9
        if not pin.visible:continue
        if pin.position.y < 164 or pin.get_rect().end.y > ui.frame.size.y-110:
            pin.hide()
        else:
            if ui.label_mode == ui.Labels.SMART and not highlighted:
                highlighted = true
            occupied.append(pin.get_rect())

static func project_pin(ui, pin: Button, corners: PackedVector3Array) -> void:
    if ui.label_mode == ui.Labels.OFF and ui.page=="town":
        pin.hide()
        return
    if pin.has_meta("objective"):
        var named:bool=ui.label_mode==ui.Labels.ALL or pin.get_meta("objective") or ui.world._distance<40
        var caption:=pin.accessibility_name if named else ""
        if pin.text!=caption or pin.custom_minimum_size.y==60:
            pin.text=caption
            pin.custom_minimum_size=Vector2(50,81 if named else 51)
            pin.reset_size()
    var camera: Camera3D = ui.world.get_node("MapCamera")
    var bounds := Rect2()
    for i in corners.size():
        if camera.is_position_behind(corners[i]):
            pin.hide()
            return
        var point := camera.unproject_position(corners[i])
        bounds = Rect2(point,Vector2.ZERO) if i == 0 else bounds.expand(point)
    var anchor := Vector2(bounds.get_center().x,bounds.position.y)
    pin.position = ui.frame.get_global_transform().affine_inverse()*anchor - Vector2(pin.size.x*0.5,pin.size.y+6.0)
    pin.visible = ui.get_viewport_rect().intersects(pin.get_global_rect())
    if pin.visible:
        pin.position.x = clampf(pin.position.x,4.0,ui.frame.size.x-pin.size.x-4.0)

static func pick_place(ui, point: Vector2) -> void:
    if ui.page not in ["town","drive"] or ui.external:return
    if ui.page=="drive" and not ui.story.car_at_delivery("Рынок",12.):return
    var camera: Camera3D = ui.world.get_node("MapCamera")
    var origin := camera.project_ray_origin(point)
    var ray := PhysicsRayQueryParameters3D.create(origin,origin + camera.project_ray_normal(point)*camera.far,25 | 128)
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
    if hit.is_empty():return
    var collider := hit.collider as Node
    if ui.page=="drive":
        if ui.market_site.is_ancestor_of(collider) or (collider.has_meta("business") and collider.get_meta("business")=="Рынок"):
            ui._clear_guide()
            ui.story.chassis._leave()
            ui._market()
            ui._stall(0)
        return
    if collider.has_meta("auto"):
        ui.go("park")
        ui._registry("select",collider.get_meta("auto"))
    elif collider.has_meta("sale_id"):
        ui.story.registry.mark("meet")
        ui.go("history")
    elif collider.has_meta("business"):
        var id: String=collider.get_meta("business")
        if id=="Свалка":ui.enter_yard()
        elif id=="Рынок":ui._market()
        else:ui._visit(id)
    elif collider == ui.story.chassis:
        if ui.story.stage == 0:ui.enter_yard()
        else:ui._request_drive()
    elif ui.yard_site.is_ancestor_of(collider):ui.enter_yard()
    elif ui.market_site.is_ancestor_of(collider):ui._market()
    else:
        for place in ui.places:
            if place.has("target") and place.target.is_ancestor_of(collider):
                ui._focus_place(place)
                return

static func toggle_labels(ui) -> void:
    ui.label_mode = (ui.label_mode + 1) % 3
    ui.preferences.set_value("town","labels",ui.label_mode)
    ui.preferences.save("user://town.cfg")
    ui._render()

