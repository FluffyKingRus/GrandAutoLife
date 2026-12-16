extends Control
const Showcase=preload("res://locations/market/showcase.gd")
const Metal=preload("res://ui/metal.gd")
const Park=preload("res://locations/market/park_view.gd")
var pay:="V"
var rolling:=false
var roll_mode:="all"
var expanded:=0
const TouchScroll = preload("res://ui/touch_scroll.gd")
const Yard = preload("res://locations/scrapyard/yard_view.gd")
const Business = preload("res://locations/scrapyard/business.gd")
const ClubView = preload("res://locations/club/club_view.gd")
const Market = preload("res://locations/market/market_view.gd")
const Management = preload("res://locations/market/management.gd")
var company := "Свалка"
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
    ["Автосалон","East/Showroom","ShowRoof"],
    ["Дом бабушки","East/Cottage","Cabin"]
]
var places: Array[Dictionary] = []
var arrivals=preload("res://world/traffic/arrivals.gd").new()
var pins: Array[Button] = []
enum Labels { ALL, SMART, OFF }
var label_mode := Labels.SMART
var preferences := ConfigFile.new()
var waterfront := preload("res://world/waterfront.gd").new()
@export var start_with_prologue := false
var new_profile := false
var speaking_intro := false
var tour: Tween
var v_balance: Label
var progress_button: Button
const LEVEL_LINES := {2:"О, а ты, оказывается, не совсем бесполезен.",5:"Ещё немного, и тебя перестанут считать местным бездельником.",7:"Седьмой уровень? Ладно, езжай на гонки. Только не забудь, сколько времени ты собирал эту колымагу.",10:"Неплохо. Заколдобино начинает узнавать тебя."}
var observed_level := 0
var marker: Button
var market_marker: Button
var scrap_button: Button
var job_info: Label
var external := false
var market_return := "town"
var shared_return := "town"

var car_pin: Button
var car_ring: Line2D

func _ready() -> void:
    yard_roof = _roof_corners(yard_site,["Roof_Left","Roof_Right","Chimney"])
    market_roof = _roof_corners(market_site,["MarketStalls","MarketRoofDetails"])
    var signs := PLACE_SIGNS.duplicate()
    for entry in world.get_node("East").SITES:signs.append([entry[0],"East/"+entry[0],"Roof"])
    for spec in signs:
        var site := world.get_node(spec[1]) as Node3D
        var roof := site.find_child(spec[2],true,false) as MeshInstance3D
        var center := roof.to_global(roof.get_aabb().get_center())
        # Service and tyre shop share one lot, but have distinct entrances.
        var target := roof if site==world.get_node("ReferenceLayer/island_lv5") else site
        story.trade.sites[spec[0]] = center
        places.append({"caption":spec[0],"target":target,"corners":_roof_corners(site,[spec[2]]),"center":center})
    arrivals.configure(world,story)
    theme = hud.theme.duplicate()
    Metal.apply(theme)
    background.color = Color("#151311")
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
    var districts := preload("res://world/enterprise_view.gd").new()
    districts.setup.call_deferred(self)
    var civic:=preload("res://world/civic.gd").new()
    civic.setup.call_deferred(self)
    for target in story.targets.values():
        target.node.get_node("Caption").hide()
    hud.hide()
    hud.overlay.visibility_changed.connect(_overlay_changed)
    hud.drive_group.visibility_changed.connect(_drive_changed)
    player.stats_changed.connect(_wallet)
    story.calendar_changed.connect(_refresh_daily_stock)
    story.business_changed.connect(_business_changed)
    story.district.food_changed.connect(_food_updated)
    resized.connect(_layout)
    # Frame the business district once, then retain the player's camera on every visit.
    _initial_view.call_deferred()
    preferences.load("user://town.cfg")
    label_mode = clampi(int(preferences.get_value("town","labels",Labels.SMART)),0,2)
    for entry in [["Нудистский пляж",waterfront.BEACH],["Пятачок",waterfront.PARK]]:
        var point: Vector3 = entry[1]
        places.append({"caption":entry[0],"center":point,"corners":PackedVector3Array([point+Vector3.UP*3]),"coast":true})
    waterfront.setup.call_deferred(self)
    _start.call_deferred()

func _initial_view() -> void:
    # Centre the first view on the town's service district, east of the market.
    world._focus = Vector2(-33,13)
    world._distance = 158.0
    world.call("_apply_camera")

func _layout() -> void:
    var factor := minf(size.x / FRAME.x, size.y / FRAME.y)
    frame.scale = Vector2.ONE * factor
    if factor <= 0:return
    var extra := maxf(0.0, size.y / factor - FRAME.y)
    frame.size = Vector2(FRAME.x,FRAME.y+extra)
    frame.position = Vector2((size.x-FRAME.x*factor)*0.5,0)
    for child: Control in frame.get_children():
        if child.has_meta("master"):
            Studio.arrange(child,frame.size.y-101.)
            continue
        if child.has_meta("dock"):
            child.position=Vector2(0,frame.size.y-101.)
            child.scale=Vector2.ONE*(640./992.)
            continue
        if not child.has_meta("layout_y"):child.set_meta("layout_y",child.position.y)
        var y := float(child.get_meta("layout_y"))
        if child.has_meta("hero"):
            child.size.y=314.+extra*.33
        elif child.has_meta("body"):
            child.position.y=384.+extra*.33
            child.size.y=458.+extra*.67
        elif child.has_meta("stretch"):
            child.size.y = float(child.get_meta("stretch"))+extra
        elif child.has_meta("anchor"):
            child.position.y = y + extra * float(child.get_meta("anchor"))
        elif child.name == "Foreground":
            child.size.y = 392.0+extra
        elif y >= 568.0:
            child.position.y = y + extra * clampf((y-450.0)/360.0,0,1)

    if page == "town":_place_markers()
    elif page == "market":Market.layout(self,extra)

const Studio=preload("res://ui/studio/atlas.gd")
var service_detail:=""
var destination:=""
var guide:MeshInstance3D
var roads:=preload("res://world/traffic/guide.gd").new()
var purchase:={}

func _clear() -> void:
    heaps.clear()
    clock_label = null
    last_notice = null
    car_preview = null
    v_balance = null
    progress_button = null
    money = null
    scrap_button = null
    job_info = null
    sheet = null
    car_pin = null
    car_ring = null
    pins.clear()
    marker = null
    market_marker = null
    for node in frame.get_children():
        frame.remove_child(node)
        node.queue_free()

func _park_for_menu() -> void:
    if page!="bay" or not story.chassis.driving:return
    _leave_bay()
    story.chassis._leave()

func go(next: String) -> void:
    if busy:return
    if next!="bay":_park_for_menu()
    if next=="site" and site_id=="МРЭО" and story.registry.data.active.issued:next="registry"
    if next!=page:
        selected_slot = -1
        selected_items.clear()
        if next in ["tasks","storage","profile"]:previous = page if page in ["town","yard","garage","business"] else previous
        result = ""
    if next!=page:
        story.market_stall = -1
        purchase.clear()
    page = next
    # Locations owns every non-driving screen. Never reveal the fallback HUD here.
    if not external and page!="drive":
        hud.hide()
        show()
    player.hide()
    player.collision_layer = 0
    player.collision_mask = 0
    story.location = "yard" if next in ["yard","dialog","garage","business","sale","mentor"] else next
    if next=="site" and site_id=="Дом бабушки":story.location="yard"
    if next=="town" and story.business.sentence_pending:
        story.business.sentence_pending=false
        story.registry.data.jail="Присвоение переплаты"
        story._save()
    if next!="title" and story.registry.data.jail!="":
        page="jail"
        story.location="jail"
    if page=="town" and story.registry.data.done.has("first_sale_lesson") and not story.registry.data.done.has("first_sale_lesson_seen"):
        result="Ну вот, первая машина продана! Теперь можешь снова собирать автомобили на свалке и продавать их в автосалоне или гаражах. Покупай запчасти дешевле, продавай дороже — занимайся перекупством. Развивайся, выкупай предприятия города, а когда накопишь 500 000 ₽, сможешь уехать из Заколдобино. Начни с нового кузова на свалке."
        _initial_view()
    if page=="inspect":story.registry.mark("inspect")
    if page=="registry":story.registry.mark("visitМРЭО")
    _render()

func _render() -> void:
    _clear()
    background.visible = not page in ["town","site","bay","intro","sand"]
    mouse_filter = MOUSE_FILTER_IGNORE if page == "town" else MOUSE_FILTER_STOP
    # The town stays resident to preserve its camera, without rendering it behind the yard.
    world.visible = page in ["town","site","bay","intro","sand","move","races"]
    world.get_node("Traffic").set_physics_process(world.visible)
    world.get_node("Railway").set_physics_process(world.visible)

    match page:
        "yard","dialog","garage","business","sale","mentor":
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
        "sand":waterfront.prompt()
        "intro":_intro()
        "races":_race_preview()
        "move":_move_preview()
        "town":_town()
        "market":Market.build(self)
        "club":ClubView.show(self)
        "yard":_yard()
        "dialog":_dialog()
        "storage":_storage()
        "profile":Studio.build(self,true)
        "property":
            _head("‹ Профиль","profile")
            _card(Rect2(15,100,610,732),"Имущество")
            for item in [["Мой автопарк","park"],["Бизнес","business"],["Коллекция","collection"],["События","messages"]]:
                _button(list,item[0],go.bind(item[1]))
            _button(list,"История операций",_open_external.bind("Финансы","profile","property"))
            _button(list,"Подсказки во дворе · "+("вкл" if story.guided else "выкл"),_toggle_guide)
        "settings","finance","reset":_shared_screen()
        "details":_details_page()
        "vehicle":Studio.build(self,false)
        "heat":
            Showcase.hero(self,false,true)
            Showcase.title(self,"Перед поездкой",go.bind("vehicle"))
            Showcase.body(self)
            _text(list,"Нет исправного радиатора",28).modulate=Metal.AMBER
            _text(list,"Ехать можно, но двигатель быстро перегреется. Остановись, если температура растёт.",23)
            if story.items.any(func(part):return part.id=="radiator" and part.condition>0):
                _button(list,"Установить радиатор",_radiator_slot,true)
            elif destination not in story.DELIVERY:_button(list,"На рынок за радиатором",_parts_market,true)
            _button(list,"Ехать · "+destination if destination in story.DELIVERY else "Всё равно ехать",_drive,destination in story.DELIVERY)
        "mentor":_mentor()
        "garage":_garage()
        "business":_business()
        "site","bay":AutoView.show_site(self)
        "firm":Management.show(self)
        "daily":Management.daily(self)
        "complete":Management.complete(self)
        "collection":_collection()
        "tasks":_tasks()
        _:if Park.TITLES.has(page):Park.show(self)
    if (Park.TITLES.has(page) and page!="jail") or page in ["property","details","town","profile","vehicle","heat","bay","garage","business","storage","tasks","yard","market","site","firm","daily","complete"]:_navigation()
    _layout()
    _wallet()
func _button(parent: Control, caption: String, action: Callable, primary := false) -> Button:
    var button: Button = hud._button(caption, action, "", primary)
    button.custom_minimum_size = Vector2(0,60)
    button.add_theme_font_size_override("font_size",24)
    if parent is VBoxContainer and not caption.is_empty():
        button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        button.add_theme_font_size_override("font_size",22)
        var icon_id := Metal.icon_for(caption)
        if icon_id!="":
            button.icon=hud._icon(icon_id,hud.INK if primary else Metal.AMBER)
            button.expand_icon=true
            button.add_theme_constant_override("icon_max_width",32)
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
    panel.add_theme_stylebox_override("panel",Metal.skin("panel"))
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
    var title_label := _text(list,title,29)
    title_label.add_theme_font_override("font",Metal.BOLD)
    title_label.modulate=Metal.AMBER

func _head(back: String, next: String, override_back := Callable()) -> void:
    var action := override_back if override_back.is_valid() else go.bind(next)
    if page=="town":
        back = "Ур. %d" % player.level
        action = go.bind("profile")
    var left := _at(back,Rect2(14,8,174,88) if page=="town" else Rect2(14,14,174,66),action)
    if page=="town":
        left.text=""
        left.accessibility_name="Уровень, опыт и репутация · Профиль"
        var badge_icon := TextureRect.new()
        badge_icon.texture=preload("res://ui/studio/badge.svg")
        badge_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        badge_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        badge_icon.mouse_filter=MOUSE_FILTER_IGNORE
        left.add_child(badge_icon)
        badge_icon.position=Vector2(9,5)
        badge_icon.size=Vector2(42,40)
        var xp_label: Label = hud._label("",18)
        xp_label.name="XPValue"
        xp_label.mouse_filter=MOUSE_FILTER_IGNORE
        xp_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        left.add_child(xp_label)
        xp_label.position=Vector2(53,8)
        xp_label.size=Vector2(112,32)
        var bar := ProgressBar.new()
        bar.name = "Experience"
        bar.show_percentage = false
        bar.mouse_filter = MOUSE_FILTER_IGNORE
        bar.add_theme_stylebox_override("background",hud._box(Color("#161311"),Color.TRANSPARENT,0,3))
        bar.add_theme_stylebox_override("fill",hud._box(Color("#ffce64"),Color.TRANSPARENT,0,3))
        for style in ["background","fill"]:
            bar.get_theme_stylebox(style).set_content_margin_all(0)
        left.add_child(bar)
        bar.position = Vector2(16,46)
        bar.size = Vector2(142,5)
        progress_button = left
        Studio.caption(left,str(player.level),Rect2(9,5,42,40),22,Metal.AMBER,true).name="Rank"
        var rep_label: Label = hud._label("",14,Color("#9bcdb1"))
        rep_label.name="ReputationValue"
        rep_label.mouse_filter=MOUSE_FILTER_IGNORE
        rep_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        left.add_child(rep_label)
        rep_label.position=Vector2(8,53)
        rep_label.size=Vector2(158,20)
        var rep_bar := ProgressBar.new()
        rep_bar.name="Reputation"
        rep_bar.show_percentage=false
        rep_bar.mouse_filter=MOUSE_FILTER_IGNORE
        rep_bar.add_theme_stylebox_override("background",hud._box(Color("#161311"),Color.TRANSPARENT,0,3))
        rep_bar.add_theme_stylebox_override("fill",hud._box(Color("#83bd9c"),Color.TRANSPARENT,0,3))
        for style in ["background","fill"]:
            rep_bar.get_theme_stylebox(style).set_content_margin_all(0)
        left.add_child(rep_bar)
        rep_bar.position=Vector2(16,76)
        rep_bar.size=Vector2(142,5)
    clock_label = _text(_panel(Rect2(197,8,196,88) if page=="town" else Rect2(197,14,196,66)),"",20)
    clock_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _update_clock()
    if page=="town":
        money = _currency(8,"coins","Пополнить баланс")
        v_balance = _currency(52,"vossen","Пополнить V")
        return
    money = _text(_panel(Rect2(402,14,224,66)),"",26)
    money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _currency(y:int,id:String,caption:String) -> Label:
    var row:=HBoxContainer.new()
    _panel(Rect2(401,y,225,44)).add_child(row)
    var icon:=TextureRect.new()
    icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.custom_minimum_size.x=30
    icon.texture=Studio.crop(Studio.CAR,Rect2(673,15,45,46)) if id=="coins" else hud._icon(id,Metal.AMBER)
    row.add_child(icon)
    var value:=_text(row,"",20)
    value.autowrap_mode=TextServer.AUTOWRAP_OFF
    value.size_flags_horizontal=SIZE_EXPAND_FILL
    value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    value.add_theme_font_override("font",Metal.BOLD)
    var plus:=_button(row,"+",_show_reward_info,true)
    plus.add_theme_font_size_override("font_size",18)
    plus.custom_minimum_size=Vector2(36,32)
    plus.accessibility_name=caption
    return value

func _update_clock() -> void:
    if is_instance_valid(clock_label):
        last_minute = floori(story.economy.seconds*6.0)
        clock_label.text = ("Возраст · %d лет\n" % player.age if page=="town" else "") + story.economy.clock_text()

func _update_reputation() -> void:
    if not is_instance_valid(progress_button):return
    var rank: int = story.career.rank(story)
    var limits: Array = story.Career.LIMIT
    var rep: int = story.reputation
    var rep_bar := progress_button.get_node("Reputation") as ProgressBar
    var rep_label := progress_button.get_node("ReputationValue") as Label
    var goal: int = limits[mini(rank+1,limits.size()-1)]
    var floor_value: int = limits[rank] if rank<limits.size()-1 else 0
    rep_bar.max_value=maxi(1,goal-floor_value)
    rep_bar.value=clampi(rep-floor_value,0,int(rep_bar.max_value))
    var caption := "Репутация %d" % rep
    if rep_label.text!=caption:rep_label.text=caption
    progress_button.tooltip_text="%s · %d / %d" % [story.Career.RANKS[rank],rep,goal]

func _wallet() -> void:
    if is_instance_valid(progress_button):
        var bar := progress_button.get_node("Experience") as ProgressBar
        bar.max_value = player.xp_goal
        bar.value = player.xp
        progress_button.get_node("Rank").text=str(player.level)
        progress_button.get_node("XPValue").text = "%d/%d XP" % [player.xp,player.xp_goal]
        _update_reputation()
    if observed_level > 0 and player.level > observed_level:
        if LEVEL_LINES.has(player.level):_speak(LEVEL_LINES[player.level])
        var notice := hud._label("НОВЫЙ УРОВЕНЬ  ·  %d" % player.level,30) as Label
        get_parent().add_child(notice)
        notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
        notice.position.y = 96
        notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var fade := notice.create_tween()
        fade.tween_interval(2.4)
        fade.tween_property(notice,"modulate:a",0.0,0.5)
        fade.tween_callback(notice.queue_free)
    observed_level = player.level
    if is_instance_valid(money):
        if is_instance_valid(v_balance):
            v_balance.text=str(player.vossens)+" V"
            money.text=Metal.amount(player.rubles)
            money.add_theme_font_size_override("font_size",15 if money.text.length()>9 else 20)
            return
        if page in ["details","profile","vehicle","heat","site","bay"]:
            money.text=Metal.amount(player.rubles)
            money.add_theme_font_size_override("font_size",19 if money.text.length()>9 else 23)
            return
        money.add_theme_font_size_override("font_size",15 if player.rubles >= 100000 else 18)
        money.text = "%s ₽  ·  %d V\nРепутация %d" % [player.rubles,player.vossens,story.reputation]

func _start() -> void:
    if start_with_prologue and str(story.profile.name).is_empty() and not story.save_blocked and not story.prologue_complete:
        _start_prologue()
        return
    if start_with_prologue and story.prologue_complete and str(story.profile.name).is_empty():
        go("intro")
        return
    go("town")
    if str(story.profile.name).is_empty():
        new_profile = true
        _open_external("Создание персонажа","profile","town")

func _start_prologue() -> void:
    page = "prologue"
    story.location = page
    external = false
    hide()
    world.hide()
    world.get_node("GameAudio").silence()
    world.process_mode = PROCESS_MODE_DISABLED
    var ride = load("res://prologue/ride.gd").new()
    ride.name = "Prologue"
    ride.process_mode = PROCESS_MODE_ALWAYS
    ride.finished.connect(_arrive_in_town, CONNECT_ONE_SHOT)
    get_parent().add_child(ride)
    hud.process_mode = PROCESS_MODE_ALWAYS
    hud.prologue_car = ride
    hud.set_driving(true)
    hud.cockpit.setup_ride(true)
    hud.show()

func _arrive_in_town() -> void:
    hud.hide()
    hud.set_driving(false)
    hud.cockpit.setup_ride(false)
    hud.prologue_car = null
    hud.process_mode = PROCESS_MODE_INHERIT
    world.process_mode = PROCESS_MODE_INHERIT
    world.camera.make_current()
    player.vossens = 0
    story.prologue_complete = true
    story._save()
    show()
    _start()

func _show_reward_info() -> void:
    result = "Скоро можно будет заработать денежек всего лишь за просмотр рекламы"
    _render()

func _toggle_labels() -> void:
    label_mode = (label_mode + 1) % 3
    preferences.set_value("town","labels",label_mode)
    preferences.save("user://town.cfg")
    _render()

func _speak(line: String) -> void:
    if not story.sound_enabled or DisplayServer.get_name()=="headless":return
    var voices := DisplayServer.tts_get_voices_for_language("ru")
    if not voices.is_empty():
        speaking_intro = page=="intro"
        DisplayServer.tts_speak(line,voices[0],85,1.0,1.0,0,true)

func _intro() -> void:
    var subtitle := _text(_panel(Rect2(24,714,592,154)),"",24)
    _at("Пропустить",Rect2(418,24,198,62),_finish_intro)
    var stops := [places[0].center,places[1].center,places[3].center,places[4].center,
        places[5].center,story.trade.sites["АЗС"],market_site.global_position,_yard_center()]
    var lines := ["В Заколдобино полно предприятий. Только взгляни, до чего их довели!",
        "У сервиса краска облезла, станки еле дышат. Хозяина бы сюда…",
        "А что, если ты возьмёшься за дело? Накопишь денег и купишь свой первый бизнес.",
        "Обновляй оборудование, нанимай людей, налаживай поставки. Сюда на завод вези металлолом.",
        "Приведи фасады в порядок, смени вывески. Глядишь, и город преобразится!",
        "А пока у тебя ни машины, ни денег даже на бензин.",
        "На рынке найдутся запчасти. А где взять первый кузов?",
        "Знакомься — местная свалка. Хозяину как раз нужен помощник."]
    var mixer=world.get_node("GameAudio")
    mixer.tour_sources={"market":Vector2(stops[6].x,stops[6].z),"yard":Vector2(stops[7].x,stops[7].z)}
    var cues:=["splash","fit","bump","container","counter","fit","counter","search"]
    tour = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    for i in stops.size():
        tour.tween_callback(subtitle.set_text.bind(lines[i]))
        tour.tween_callback(_speak.bind(lines[i]))
        var stop: Vector3 = stops[i]
        tour.tween_method(_tour_focus,world._focus if i==0 else Vector2(stops[i-1].x,stops[i-1].z),Vector2(stop.x,stop.z),4.3)
        tour.parallel().tween_method(_zoom_tour,world._distance if i==0 else 89.,_yard_zoom() if i==stops.size()-1 else 89.,4.3)
        tour.tween_callback(mixer.visit.bind(cues[i]))
        tour.tween_interval(1.7)
    tour.tween_callback(_finish_intro)

func _zoom_tour(distance: float) -> void:
    world._distance=distance
    world._apply_camera()

func _yard_zoom() -> float:
    return clampf(40.*size.y/maxf(1.,size.x),46.,110.)

func _yard_center() -> Vector3:
    var floor_mesh := yard_site.find_child("Garage_Floor",true,false) as MeshInstance3D
    var yard := yard_site.find_child("Yard",true,false) as MeshInstance3D
    return floor_mesh.to_global(floor_mesh.get_aabb().get_center()).lerp(yard.to_global(yard.get_aabb().get_center()),.65)

func _move_preview() -> void:
    _head("‹ Назад","drive",_leave_bay)
    _card(Rect2(24,320,592,520),"Переезд из Заколдобино")
    sheet.get_parent().set_meta("anchor",1.)
    _text(list,"Требуется 500 000 ₽  ·  "+("Доступно" if player.rubles>=500000 else "Ещё "+Metal.amount(500000-player.rubles)),21).modulate=Metal.AMBER
    list.add_child(hud._progress(player.rubles,500000))
    var line := "Переезд в другой город станет доступен, когда ты накопишь 500 тыс. руб., иначе ты там скукожишься на картонке через пару месяцев"
    if player.rubles >= 500000:
        line = "Ну надо же. А я думал, ты здесь до пенсии останешься. Собирайся! Ты можешь ещё тут подкопить денежек, пока не уехал, а то при первой же проверке прочешут все твои бизнесы, поймут, как ты тут работал, и отожмут всё без тебя"
    _text(list,line,24)
    _button(list,"Вернуться к машине",_leave_bay,true)

func _race_preview() -> void:
    _head("‹ Назад","drive",_leave_bay)
    _card(Rect2(24,214,592,618),"Территория гонок")
    sheet.get_parent().set_meta("stretch",618)
    _button(list,"Вернуться к машине",_leave_bay,true)
    _text(list,"Уровень %d · Гонки станут доступны после 7 уровня" % player.level if player.level < 7 else "Уровень %d · Территория гонок открыта" % player.level,22)
    for caption in ["Ретро · уклоняйся от потока","Кольцо · обойди соперников","Дрифт · набирай очки за заносы","Драг · вовремя переключай передачи","Горы · продержись до переворота","Парковка · маневрируй в тесноте","Ночные гонки · уличные заезды","Слалом · огибай препятствия"]:
        _text(list,caption,22)

func _tour_focus(point: Vector2) -> void:
    world._focus = point
    world._apply_camera()

func _finish_intro() -> void:
    if page != "intro":return
    tour.kill()
    world.get_node("GameAudio").tour_fx.stop()
    if speaking_intro:
        DisplayServer.tts_stop()
        speaking_intro = false
    _clear()
    var center := _yard_center()
    world._focus=Vector2(center.x,center.z)
    _zoom_tour(_yard_zoom())
    var target := _at("",Rect2(64,290,512,380),enter_yard)
    target.name="YardTarget"
    target.modulate.a=0.
    target.set_meta("anchor",.5)
    var sign := _at("Свалка  ↓",Rect2(215,230,210,60),enter_yard,true)
    sign.set_meta("anchor",.5)
    var pulse := sign.create_tween().set_loops()
    pulse.tween_property(sign,"modulate:a",.68,.7)
    pulse.tween_property(sign,"modulate:a",1.,.7)
    _at("Нажми на свалку",Rect2(70,822,500,78),enter_yard,true).set_meta("anchor",1.)
    _layout()

func site_title(id: String) -> String:
    return "Мой дом" if id=="Дом игрока" and story.district.state.home else id

func _town() -> void:
    _head("Меню","town")
    marker = _map_sign("Свалка",enter_yard)
    market_marker = _map_sign("Рынок",_market)
    for place in places:
        pins.append(_map_sign(site_title(place.caption),_focus_place.bind(place)))
    if story.stage>0 and not story.business.needs_shell:
        car_pin = _map_sign("Моё авто",_car_action)
        car_pin.add_theme_stylebox_override("normal",Metal.skin("key"))
        car_pin.icon=hud._icon("car",Metal.AMBER)
        car_pin.expand_icon=true
        car_pin.add_theme_constant_override("icon_max_width",27)
        car_pin.size=Vector2(169,54)
        car_pin.get_child(-1).color = Metal.AMBER
        car_ring = Line2D.new()
        car_ring.width = 4
        car_ring.default_color = Metal.AMBER
        car_ring.antialiased = true
        for i in 41:
            var a := TAU*i/40
            car_ring.add_point(Vector2(62*cos(a),33*sin(a)))
        car_pin.add_child(car_ring)
        var pulse := car_ring.create_tween().set_loops()
        pulse.tween_property(car_ring,"modulate:a",.42,.65)
        pulse.tween_property(car_ring,"modulate:a",1.0,.65)
    var compass := _at("",Rect2(550,759,72,72),world.call.bind("_reset_yaw"))
    compass.name="Compass"
    compass.set_meta("anchor",1.0)
    _icon_button(compass,"compass","На север")
    var center := _at("",Rect2(550,674,72,72),_initial_view)
    center.set_meta("anchor",1.0)
    _icon_button(center,"map","Показать район")
    if result.is_empty():
        var tasks := _at("",Rect2(14,104,54,54),go.bind("tasks"))
        var toggle := _at("",Rect2(572,104,54,54),_toggle_labels)
        for button in [tasks,toggle]:
            button.custom_minimum_size = Vector2(54,54)
            button.size = Vector2(54,54)
        _icon_button(tasks,"quest","Задания")
        _icon_button(toggle,["tags","smart","hidden"][label_mode],["Все метки","Умные метки","Метки выключены"][label_mode])
        toggle.tooltip_text = toggle.accessibility_name
        var goal := _at(_objective(),Rect2(76,104,488,54),_do_goal)
        goal.custom_minimum_size.y = 54
        goal.size.y = 54
        goal.add_theme_font_size_override("font_size",19)
        goal.clip_text = true
        goal.tooltip_text = goal.text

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
        _button(stack,"Понятно",_dismiss_town_message)

func _dismiss_town_message() -> void:
    if story.registry.data.done.has("first_sale_lesson") and not story.registry.data.done.has("first_sale_lesson_seen"):
        story.registry.mark("first_sale_lesson_seen")
        if not story._save():story.registry.data.done.erase("first_sale_lesson_seen");return
    result=""
    go("town")

func _process(_delta: float) -> void:
    if visible and is_instance_valid(clock_label) and last_minute != floori(story.economy.seconds*6.0):_update_clock()
    if page=="drive":
        if not story.is_driving():_drive_changed()
        else:_check_bay(_delta)
    if page=="town" and visible:_update_reputation()
    if is_instance_valid(guide):
        guide.visible=page in ["town","drive"]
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
    if page=="town" and caption!="Моё авто":
        var icons:={"Свалка":"hook","Рынок":"store","Автосервис":"tool","Автомойка":"drop","Автосалон":"car","Шиномонтаж":"suspension","Банк":"coins","МРЭО":"shield","Тюрьма":"shield","Дом бабушки":"house","Дом игрока":"house","Мой дом":"house","Штрафстоянка":"car","Склад":"bag"}
        var goal:=_objective().to_lower()
        var target:="Свалка"
        var destinations:={"обслужи":"Автосервис","продай машину":"Автосалон","рынк":"Рынок","покупательниц":"Дом бабушки","автосалон":"Автосалон","зарегистр":"МРЭО"}
        for key in destinations:
            if key in goal:target=destinations[key]
        if story.first_trip()!="":target=story.first_trip()
        button.accessibility_name=caption
        button.set_meta("objective",caption==target)
        button.theme_type_variation="LocationPin"
        if not theme.has_stylebox("normal","LocationPin"):
            theme.set_type_variation("LocationPin","Button")
            for state in ["normal","hover","pressed","focus","hover_pressed"]:
                theme.set_stylebox(state,"LocationPin",StyleBoxEmpty.new())
        button.icon=hud._icon("pin_"+icons.get(caption,"case"),Metal.AMBER)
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
    if place.has("coast"):
        _locate(place.center)
        world._distance = 48.0
        world._apply_camera()
        return
    _visit(place.caption)

func _visit(id: String) -> void:
    _park_for_menu()
    site_id = id
    story.registry.mark("visit"+id)
    result = ""
    var center: Vector3 = story.trade.sites[id]
    if id=="Дом бабушки" and waterfront.buyer.visible:center=waterfront.BUYER
    world._yaw = .12 if id in ["Автосалон","Дом бабушки"] else world.INITIAL_YAW
    world._distance = 29.0 if id=="Дом бабушки" else (42.0 if id=="Автосалон" else 60.0)
    var back := Vector2(sin(world._yaw),cos(world._yaw))
    world._focus = Vector2(center.x,center.z)+back*world._distance*.22
    world._apply_camera()
    go("site")

func _club_action(action: String, slot: int) -> void:
    if busy or page!="club":return
    if action=="open" and story.club.opened!=story.club.turn:slot=randi_range(story.club.opened,story.club.lots.size()-1)
    if not story.club.play(story,action,slot):
        _notice("Проверь баланс и сохранение")
        return
    result = ""
    if action=="take":result = "Приз доставлен во двор"
    if action=="sell":result = "Машина продана"
    _render()
    if action=="open":
        var doors = frame.get_node("Doors")
        doors.opening = 0.0
        frame.get_node("Doors").create_tween().tween_property(doors,"opening",1.0,.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        var next = list.find_child("OpenLot",true,false)
        if next:
            next.disabled = true
            var delay: Tween = next.create_tween()
            delay.tween_interval(.85)
            delay.tween_callback(next.set.bind("disabled",false))

func _park_for_purchase(id:String) -> void:
    if page=="bay":
        _park_for_menu()
        _visit(id)

func _deal(id: String,action: String,amount: int) -> void:
    if action=="acquire":_park_for_purchase(id)
    result = story.trade.transact(story,id,action,amount)
    waterfront.refresh_buyer()
    player.hide()
    _render()
    if action=="prepare" and story.trade.prepared.has(id) and is_instance_valid(car_preview):_service_fx()

func _car_action() -> void:
    if not car_ring.visible:_navigate("town")
    elif story.trade.ready(story):_request_drive()
    else:_open_garage()

func _place_markers() -> void:
    if not is_instance_valid(marker) or frame.scale.x <= 0:return
    _project(marker,yard_roof)
    _project(market_marker,market_roof)
    var ordered: Array[Button] = [marker,market_marker]
    for i in pins.size():
        _project(pins[i],places[i].corners)
        ordered.append(pins[i])
    # Stack from the lowest roof up. Each adjustment clears one more sign.
    if label_mode == Labels.SMART:
        var center := frame.size * .5
        ordered.sort_custom(func(a,b):return a.get_rect().get_center().distance_squared_to(center) < b.get_rect().get_center().distance_squared_to(center))
    else:
        ordered.sort_custom(func(a,b):return a.position.y>b.position.y)
    var occupied: Array[Rect2] = []
    if car_pin:
        var camera: Camera3D = world.get_node("MapCamera")
        var pos: Vector3 = story.chassis.global_position
        var point: Vector2 = frame.get_global_transform().affine_inverse()*camera.unproject_position(pos)
        car_pin.visible = result.is_empty()
        car_ring.visible = not camera.is_position_behind(pos) and Rect2(20,260,600,frame.size.y-420).has_point(point)
        car_pin.get_child(0).visible = car_ring.visible
        car_pin.text = "Моё авто" if car_ring.visible else "К машине"
        car_pin.position = Vector2(clampf(point.x-car_pin.size.x*.5,4,636-car_pin.size.x),point.y-103) if car_ring.visible else Vector2(16,frame.size.y-193)
        car_ring.position = point-car_pin.position
        car_ring.scale = Vector2.ONE*clampf(42.0/world._distance,.6,2.0)
        if car_pin.visible:occupied.append(car_pin.get_rect())
    var highlighted := false
    for pin in ordered:
        if not pin.visible:continue
        if label_mode == Labels.SMART:
            pin.modulate = Color.WHITE
            if world._distance > 180 and highlighted and pin != marker:
                pin.hide()
                continue
        for rect in occupied:
            if pin.get_rect().intersects(rect):
                if label_mode == Labels.SMART:
                    pin.hide()
                    break
                pin.position.y = rect.position.y-pin.size.y-9
        if not pin.visible:continue
        if pin.position.y < 164 or pin.get_rect().end.y > frame.size.y-110:
            pin.hide()
        else:
            if label_mode == Labels.SMART and not highlighted:
                highlighted = true
            occupied.append(pin.get_rect())

func _project(pin: Button, corners: PackedVector3Array) -> void:
    if label_mode == Labels.OFF and page=="town":
        pin.hide()
        return
    if pin.has_meta("objective"):
        var named:bool=label_mode==Labels.ALL or pin.get_meta("objective") or world._distance<40
        var caption:=pin.accessibility_name if named else ""
        if pin.text!=caption or pin.custom_minimum_size.y==60:
            pin.text=caption
            pin.custom_minimum_size=Vector2(50,81 if named else 51)
            pin.reset_size()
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
    if page not in ["town","drive"] or external:return
    if page=="drive" and not story.car_at_delivery("Рынок",12.):return
    var camera: Camera3D = world.get_node("MapCamera")
    var origin := camera.project_ray_origin(point)
    var ray := PhysicsRayQueryParameters3D.create(origin,origin + camera.project_ray_normal(point)*camera.far,25 | 128)
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
    if hit.is_empty():return
    var collider := hit.collider as Node
    if page=="drive":
        if market_site.is_ancestor_of(collider) or (collider.has_meta("business") and collider.get_meta("business")=="Рынок"):
            _clear_guide()
            story.chassis._leave()
            _market()
            _stall(0)
        return
    if collider.has_meta("auto"):
        go("park")
        _registry("select",collider.get_meta("auto"))
    elif collider.has_meta("sale_id"):
        story.registry.mark("meet")
        go("history")
    elif collider.has_meta("business"):
        var id: String=collider.get_meta("business")
        if id=="Свалка":enter_yard()
        elif id=="Рынок":_market()
        else:_visit(id)
    elif collider == story.chassis:
        if story.stage == 0:enter_yard()
        else:_request_drive()
    elif yard_site.is_ancestor_of(collider):enter_yard()
    elif market_site.is_ancestor_of(collider):_market()
    else:
        for place in places:
            if place.has("target") and place.target.is_ancestor_of(collider):
                _focus_place(place)
                return

func enter_yard() -> void:
    if page=="intro" and str(story.profile.name).is_empty():
        dialog_line=0
        _open_external("Создание персонажа","profile","dialog")
        return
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
    var selected:=page
    if page in ["vehicle","heat","park","registry","inspect","bay","plates","details"]:selected="garage"
    elif page in ["firm","complete"]:selected="business"
    elif page in ["property","tasks","daily","collection","messages"]:selected="profile"
    elif page in ["site","market","yard"]:selected="town"
    Studio.navigation(self,selected)

func _navigate(destination: String) -> void:
    if busy:return
    _park_for_menu()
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
    if destination=="garage" and not story.business.needs_shell:destination="vehicle"
    if destination!=page:
        result = ""
        go(destination)

func _refresh_daily_stock() -> void:
    if not visible or external or busy:return
    if page in ["site","club","collection","daily","impound","messages","park","special"]:_render()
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
    hangar.add_theme_color_override("font_outline_color",Color("#14100d"))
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
        var color := Color("#332d25") if left>0 else Color("#494b4e")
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
    if story.guided and story.stage==1:
        var hint := _at("Искать",Rect2(236,215,166,64),_search.bind(0),true)
        hint.set_meta("anchor",.08)
        hint.accessibility_name = "Искать в первой куче"
    if story.business.stock > 0:Yard.sprite(frame,"delivery",Rect2(239,217,150,96))
    if story.business.needs_shell:
        _at("Выбрать новый кузов",Rect2(123,696,394,80),go.bind("garage"),true)
    else:
        var install: bool = story.guided and _next_slot()>=0 and not story.can_roll()
        var progress := _at("Сборка  %d / %d" % [story.installed_total(),story.total_slots()],Rect2(185,778,270,60),_install_next if install else go.bind("garage"))
        if install:
            progress.text = "Установить деталь"
            progress.add_theme_color_override("font_color",Color("#ffce64"))
        progress.add_theme_font_size_override("font_size",22)

func _mentor() -> void:
    _head("‹ Во двор","yard")
    _card(Rect2(16,525,608,415),"Владелец свалки")
    sheet.get_parent().set_meta("anchor",1.)
    var face := Yard.sprite(frame,"owner",Rect2(28,366,168,168))
    face.set_meta("anchor",1.)
    face.custom_minimum_size.y=125
    face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    if not story.trade.sellable(story):
        _text(list,"«Двери и радиатор в кучах не найдёшь. Загляни на рынок, а лишние детали продай. Покупатель возьмёт только машину со всеми 11 исправными деталями».",21)
        _button(list,"За запчастями",_parts_market,true)
    else:_text(list,"«Проверь, как машина держит дорогу. Потом познакомлю тебя с покупательницей»." if story.can_roll() else "«Ищи детали в любой куче. Всё, что найдёшь, я сложу на склад. Нажми на машину, чтобы начать сборку».")
    _button(list,"К машине",go.bind("garage"),true)
    _button(list,"Условия выкупа",go.bind("business"))

func _dialog() -> void:
    _head("‹ В город","town")
    var line: Dictionary = story.DIALOGUE[dialog_line]
    var hero: bool = line.speaker=="Герой"
    _card(Rect2(16,651,608,202),str(story.profile.name) if hero else str(line.speaker))
    sheet.get_parent().set_meta("anchor",1.)
    _text(list,str(line.text),24)
    var face: Control
    if hero:
        var portrait:=TextureRect.new()
        portrait.texture=preload("res://ui/hero.png")
        portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        portrait.position=Vector2(385,433)
        portrait.size=Vector2(224,224)
        portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
        frame.add_child(portrait)
        face=portrait
    else:
        face=Yard.sprite(frame,"owner",Rect2(28,492,168,168))
        face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    face.set_meta("anchor",1.)
    face.modulate.a=0.
    face.create_tween().tween_property(face,"modulate:a",1.,.16)
    _at("Далее" if dialog_line < story.DIALOGUE.size()-1 else "Осмотреть двор",Rect2(16,864,608,76),_advance_dialog,true).set_meta("anchor",1.)
    _at("Пропустить",Rect2(396,99,228,60),_skip_dialog)

func _skip_dialog() -> void:
    dialog_line = story.DIALOGUE.size()-1
    _advance_dialog()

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
    if part.id=="metal":
        _notice("Металлолом принимают на заводе переработки")
        return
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
    shade.color = Color("#100e0cd0")
    shade.size = Vector2(640,960)
    shade.set_meta("stretch",960)
    frame.add_child(shade)
    _head("‹ Во двор","yard")
    if story.business.needs_shell:
        _card(Rect2(16,255,608,510),"Следующий автомобиль")
        _text(list,"Место для машины свободно.")
        _button(list,"Купить в автосалоне",_visit.bind("Автосалон"))
        _button(list,"Частники в гаражах",_visit.bind("Гаражи"))
        if not result.is_empty():_text(list,result)
        for i in 3:
            var names := PackedStringArray()
            for id in story.fleet.shell_pool(i):names.append(story.Fleet.NAMES[id])
            var unlocked:bool=story.fleet.unlocked(i)
            var choice:=_button(list,"%s · %s" % [["Бюджетный","Стандарт","Премиум"][i],Metal.amount(story.Fleet.PRICES[i])],_work.bind(["shell","shell1","shell2"][i]),unlocked)
            choice.name="ShellTier%d"%i
            choice.disabled=not unlocked or player.rubles<story.Fleet.PRICES[i]
            if not unlocked:
                choice.modulate=Color(.62,.62,.62,1.)
                _text(list,"Откроется после сборки 10 авто класса «%s» · %d/10" % [["Бюджетный","Стандарт"][i-1],story.fleet.built(i-1)],20)
            else:_text(list,"Случайный кузов · "+", ".join(names),19)
        if story.career.rank(story)>=5 and story.fleet.unlocked(2):
            for id in story.fleet.shell_pool(2):_button(list,story.Fleet.NAMES[id]+" · 3 200 ₽",_work.bind("shell2",id))
        _button(list,"К участку",go.bind("business"))
        return
    var model_label := _text(frame,story.Fleet.NAMES[story.fleet.model],21)
    model_label.position = Vector2(30,184)
    model_label.size = Vector2(580,32)
    model_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    car_preview = Yard.car(frame,story,Rect2(42,205,556,258) if story.fleet.model==0 else Rect2(62,183,516,238))
    var slots: Array = story.assembly_slots()
    var top := {"engine":0,"battery":1,"starter":2,"radiator":3}
    var bottom := {"suspension":0,"seat":1,"doors":2}
    var need: Dictionary = story.career.needs(story)
    var free := {}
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
        if slot.current.is_empty() or slot.current.condition<=0:
            var count := int(free.get(slot.id,0))
            free[slot.id]=count+1
            var stock: int = (story.items+[story.carried]).filter(func(part):return part.get("id","")==slot.id and part.condition>0).size()
            if count<stock:
                detail = "На складе"
                color=Color("#ffcc61")
            elif not slot.current.is_empty():detail = "Сломано"
            elif story.career.in_yard(story,slot.id):
                detail="Свалка"
                color=Color("#8ecfff")
            else:detail="Рынок"
        else:color=Color("#76dfae")
        var button := _at(label+"\n"+detail,rect,_choose_slot.bind(i))
        button.add_theme_font_size_override("font_size",19)
        button.add_theme_stylebox_override("normal",hud._box(Color("#61431f") if selected_slot==i else Color("#24201d"),color,4 if selected_slot==i else 2,16))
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
            if story.career.in_yard(story,slot.id):_button(list,"Искать в кучах",enter_yard)
            _button(list,"На рынке · %d ₽" % story.career.price(story,slot.id),_parts_market,true)
    else:
        _card(Rect2(14,598,612,156),"%d / 11  ·  %s" % [story.installed_total(),"Готово к продаже" if story.trade.sellable(story) else ("На ходу" if story.trade.ready(story) else "Не на ходу")])
        sheet.get_parent().set_meta("stretch",156)
        if not need.is_empty():
            var offer: Dictionary = story.career.basket(story)
            _button(list,"На рынок · комплект за %d ₽" % offer.total,_parts_market,true)
            _text(list,"Наставник · Двери и радиатор только на рынке. Продай лишнее, если не хватает денег.",20)
            _text(list,"Нужно купить или найти · "+offer.names,20)
        elif not story.trade.sellable(story):_button(list,"Установить со склада",_install_next,true)
        else:_button(list,"Мой автопарк · состояние %d%%"%story.car_condition(),go.bind("park"))
        if result!="":_text(list,result,20)
    var drive := _at("За руль",Rect2(14,766,300,72),_request_drive,true)
    var sell := _at("Продать" if story.business.first_sale else story.quest_title(),Rect2(326,766,300,72),_visit.bind("Автосалон") if story.business.first_sale else _first_trip)
    sell.disabled = not story.trade.sellable(story)
    if sell.disabled:sell.text="Продажа · нужно 11/11"
    sell.add_theme_font_size_override("font_size",20)
    drive.set_meta("anchor",1.0)
    sell.set_meta("anchor",1.0)

func _choose_slot(index: int) -> void:
    selected_slot = -1 if selected_slot==index else index
    result = ""
    _render()

func _fit(id: String, slot: int,uid := "") -> void:
    var was_ready: bool = story.trade.sellable(story)
    var rep: int = story.reputation
    var success := bool(story.fit_from_inventory(id,slot,uid))
    result = ("Установлено: "+str(story.PARTS[id])+" · %d/%d" % [story.installed_total(),story.total_slots()]) if success else "Установка недоступна."
    selected_slot = -1
    _render()
    if success and story.trade.sellable(story) and not was_ready:
        go("complete")
        if story.reputation>rep:
            result = "Новая модель · +100 репутации"
            _render()
        story.sound_requested.emit("start")
        return
    if success and is_instance_valid(car_preview):
        var resting_y := car_preview.position.y
        car_preview.position.y += 8
        car_preview.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(car_preview,"position:y",resting_y,0.28)

func _sell(honest: bool) -> void:
    if story.sell_first_car(honest):
        waterfront.refresh_buyer()
        _clear_guide()
        go("town")
    else:_notice("Для сделки привези машину к дому покупательницы." if not story.first_buyer_near() else story.save_status)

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
        _button(list,"Автосалон · сделки",_visit.bind("Автосалон"),true)
        _button(list,"Гаражи · частники",_visit.bind("Гаражи"))
        _button(list,"Контейнеры · клуб ГСК",go.bind("club"))
    if b.level==0:
        _text(list,"Хозяин · Пока ты на подработке, собранные машины твои. После первой продажи могу уступить тебе двор.",21)
        var upgrade := _button(list,("Выкупить участок" if b.level==0 else "Ур. %d · %s" % [b.level+1,Business.LEVEL_NAMES[b.level+1]])+" · %d ₽" % Business.PRICES[b.level],_work.bind("upgrade") if b.level==0 else _visit.bind("Прокат"),true)
        upgrade.disabled = not b.first_sale or player.rubles < Business.PRICES[b.level]
        if not b.first_sale:_text(list,"Выкуп откроется после продажи первой машины.",20)
    if b.level > 0:
        if not story.firms.unlocked(story):_text(list,"Для выкупа остальных предприятий улучши свалку до ур. 3 и найми разборщика.",21)
        _button(list,"Управление свалкой · ур. %d" % b.level,_manage.bind("Свалка"),true)
        _button(list,"Доставить 3 кузова · 450 ₽",_work.bind("delivery"))
        if not b.crew:
            _button(list,"Разобрать один кузов · +420 ₽",_work.bind("work"))

        scrap_button = _button(list,"На завод · партий лома: %d" % b.scrap,_visit.bind("Переработка"))

    if b.first_sale:
        _text(list,"Восточный район",26)
        for spec in world.get_node("East").SITES:
            _button(list,("Прокат · эвакуация и стройка" if spec[0]=="Прокат" else str(spec[0]))+" ›",_visit.bind(spec[0]))
        _text(list,"Городские предприятия",26)
        AutoView.ownership(self,"Рынок")
        for id in story.trade.COST:
            if id in ["Рынок","Гаражи","Автосалон"]:continue
            _button(list,id+(" · куплено" if story.trade.owned.has(id) else " ›"),_visit.bind(id))

func _business_changed() -> void:
    if is_instance_valid(job_info):
        var b = story.business
        if is_instance_valid(scrap_button):scrap_button.text = "На завод · партий лома: %d" % b.scrap
        job_info.text = "Кузовов: %d   ·   Металл: %d\n%s" % [b.stock,b.scrap,
            ("Механик · %.0f с на кузов" % b.cycle_seconds()) if b.crew else "Ручной разбор"]

func _work(action: String,choice := -1) -> void:
    var previous_stock := int(story.business.stock)
    result = story.business_action(action,choice)
    _render()
    if action.begins_with("shell") and not story.business.needs_shell:
        var delivery := Yard.sprite(frame,"delivery",Rect2(520,260,176,112))
        var ride := delivery.create_tween()
        ride.tween_property(delivery,"position:x",230.,.55)
        ride.tween_property(delivery,"modulate:a",0.,.45)
    if action == "delivery" and story.business.stock > previous_stock:
        var truck := Yard.sprite(frame,"delivery",Rect2(520,260,176,112))
        var tween := truck.create_tween()
        tween.tween_property(truck,"position:x",240.0,0.65)
        tween.tween_interval(0.35)
        tween.tween_property(truck,"modulate:a",0.0,0.25)
        tween.tween_callback(truck.queue_free)

func _next_slot() -> int:
    var slots: Array = story.assembly_slots()
    for i in slots.size():
        var slot: Dictionary = slots[i]
        if not slot.candidate.is_empty() and slot.candidate.condition>0 and (slot.current.is_empty() or slot.current.condition<=0):
            return i
    return -1

func _install_next() -> void:
    var index := _next_slot()
    go("garage")
    if index>=0:_choose_slot(index)

func _first_trip() -> void:
    var target:String=story.first_trip()
    if target=="":return
    _park_for_menu()
    _route(target)
    if destination==target:_request_drive()

func _goal() -> Array:
    if story.first_trip()!="":return [story.quest_title(),_first_trip]
    if story.stage==0:return ["Поговори с владельцем свалки",enter_yard]
    if story.business.needs_shell and story.registry.data.done.has("first_sale_lesson") and not story.registry.data.done.has("second_shell_bought"):return ["Купи новый кузов на свалке",enter_yard]
    for id in ["trial","deal"]:
        if story.quest_done(id) and not story.claimed.has(id):
            return ["Забери награду · %d ₽" % story.QUEST_REWARDS[id],_claim.bind(id)]
    if story.business.needs_shell:
        if story.business.level==0 and story.business.first_sale and player.rubles>=Business.PRICES[0]:return ["Выкупи разборку",go.bind("business")]
        if not story.club.reserve.is_empty():return ["Забери авто из гаражей",go.bind("club")]
        return ["Выбери следующую машину",_open_garage]
    if not story.trade.ready(story):
        var index := _next_slot()
        if index>=0:return ["Установи · "+str(story.assembly_slots()[index].name),_install_next]
        for batch in story.remaining.values():
            if not batch.is_empty() and not story.can_roll():
                return ["Обыщи кучу на свалке" if story.stage==1 else "Ищи детали · собрано %d / %d" % [story.installed_total(),story.total_slots()],enter_yard]
        return ["Купи детали на рынке",_market]
    if not story.trade.sellable(story):
        if _next_slot()>=0:return ["Установи детали для продажи",_install_next]
        return ["Купи запчасти" if story.car_at_delivery("Рынок") else "Доедь до рынка за деталями",_parts_market]
    if not story.quest_done("trial"):return ["Обкатка · %d / 50 м" % story.trial_meters,_request_drive]
    if story.business.level==0 and player.rubles>=1200:return ["Предложение хозяина · выкуп",go.bind("business")]
    if story.business.level in [1,2] and player.rubles>=Business.PRICES[story.business.level]:return ["Улучши свалку",_manage.bind("Свалка")]
    if story.business.level>=3 and not story.firms.first_hire:return ["Найми разборщика",_manage.bind("Свалка")]
    if story.registry.data.active.plate=="":return ["Зарегистрируй авто",go.bind("registry")]
    return ["Оцени авто в автосалоне",_visit.bind("Автосалон")]

func _objective() -> String:
    return _goal()[0]

func _do_goal() -> void:
    _goal()[1].call()

func _toggle_guide() -> void:
    story.guided = not story.guided
    if not story._save():story.guided = not story.guided
    _render()

func _tasks() -> void:
    _head("‹ Назад",previous)
    _card(Rect2(16,105,608,724),"Задания · 12 глав")
    sheet.get_parent().set_meta("stretch",724)
    _button(list,"Задания дня · %d / 3" % story.career.data.claimed.size(),go.bind("daily"))
    if result!="":_text(list,result,20)
    _button(list,_objective(),_do_goal,true)
    if story.business.first_sale:_button(list,"Управлять бизнесом",go.bind("business"))
    if story.can_roll() or story.business.first_sale:
        _quest_row("trial","Обкатка","Проедь 50 м за рулём собранной машины. Пробег складывается из всех поездок.")
        _quest_row("deal","Первая сделка","Продай первую машину покупательнице. Откроется выкуп участка.")
    Park.tasks(self)
    _button(list,"Рынок запчастей",_market)
    _button(list,"На свалку",enter_yard)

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

func _request_drive() -> void:
    if story.trade.ready(story) and story.component_condition("radiator")<=0:go("heat")
    else:_drive()

func _radiator_slot() -> void:
    go("garage")
    var slots: Array=story.assembly_slots()
    for i in slots.size():
        if slots[i].id=="radiator":
            _choose_slot(i)
            return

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
        if part.id=="metal":
            _button(row,"Металлолом · На завод",_visit.bind("Переработка"))
            continue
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
    if story.location=="yard" and not story.car_at_delivery("Рынок"):
        _delivery("Рынок")
        return
    market_return = page
    go("market")

func _stall(index: int) -> void:
    if index==5:
        if not story.registry.special(story):
            _notice("Лавка откроется после улучшения рынка до 2 уровня")
            return
        go("special")
        return
    story.market_stall = index
    _trade_mode(false)

func _trade_mode(sell: bool) -> void:
    purchase.clear()
    selling = sell
    story.trade_feedback = ""
    _render()

func _trade(key: String, price: int) -> void:
    var offset := sheet.scroll_vertical
    purchase.clear()
    if selling:story.sell_part(key,price)
    elif story.buy_part(key,price) and story.market_stall==0:
        purchase=story.items.back().duplicate()
    _render()
    sheet.set_deferred("scroll_vertical",offset)

# Shared navigation: one production screen for every feature, regardless of entry point.
func open_shared_menu(title: String) -> void:
    if busy or external or page=="prologue" or story.registry.data.jail!="":return
    if story.is_driving():
        # Keep the existing profile rule for all full-screen menus: stop before parking.
        if absf(story.chassis.speed)>.3 or story.chassis.water.active:
            story.chassis.status_text="Остановись, чтобы открыть меню"
            return
        if page in ["bay","move","races"]:_leave_bay()
        if page!="drive":return
        story.chassis.clear_input()
        story.chassis._leave()
        if story.is_driving():return
        # The drive visibility signal normally restores the town synchronously.
        if page=="drive":_drive_changed()
        if page!="town":go("town")
    if page=="jail":return
    match title:
        "Инвентарь":go("storage")
        "Задания":go("tasks")
        "Уведомления":go("messages")
        "Профиль","Ещё":go("profile")
        "Авто","Сборка автомобиля":_open_garage()
        "Рынок запчастей":_market()
        "Разговор","Свалка":enter_yard()
        "Настройки","Финансы":
            if page not in ["settings","finance","reset"]:shared_return=page
            go("settings" if title=="Настройки" else "finance")
        "Сброс прогресса":
            if page!="settings":shared_return=page
            go("reset")
        "Магазин":
            go("town")
            if page=="town":_show_reward_info()

func _shared_screen() -> void:
    _head("‹ Назад","settings" if page=="reset" else shared_return)
    _card(Rect2(15,100,610,735),{"settings":"Настройки","finance":"Доходы и расходы","reset":"Сброс прогресса"}[page])
    sheet.get_parent().set_meta("stretch",735)
    match page:
        "settings":
            _text(list,"Игровое время",25)
            var row:=HBoxContainer.new()
            list.add_child(row)
            for value in [1,2,4]:
                var option:=_button(row,"×%d"%value,_shared_speed.bind(value),story.economy.speed==value)
                option.size_flags_horizontal=SIZE_EXPAND_FILL
            _button(list,"Звук · "+("включён" if story.sound_enabled else "выключен"),_shared_sound)
            _text(list,"Касание — открыть участок. Два пальца — поворот и масштаб карты.",20)
            _button(list,"Сбросить тестовый прогресс",go.bind("reset")).modulate=Color("#ff7468")
        "finance":
            _text(list,"Баланс · "+Metal.amount(player.rubles),24)
            _text(list,story.economy.clock_text(),20)
            if story.economy.journal.is_empty():_text(list,"Пока нет операций.",22)
            for entry in story.economy.journal:
                var amount:=int(entry["amount"])
                _text(list,str(entry["name"])+" · "+("+" if amount>=0 else "−")+Metal.amount(absi(amount)),22).modulate=Color("#a1d6a0") if amount>=0 else Color("#efad95")
                _text(list,str(entry["time"]),18)
        "reset":
            _text(list,"Удалить персонажа, деньги, детали, автомобили и задания на этом устройстве?",24).modulate=Color("#efad95")
            if not result.is_empty():_text(list,result,20)
            _button(list,"Отмена",go.bind("settings"),true)
            _button(list,"Удалить и начать заново",_shared_reset).modulate=Color("#ff7468")

func _shared_speed(value: int) -> void:
    story.set_time_speed(value)
    _render()

func _shared_sound() -> void:
    story.sound_enabled=not story.sound_enabled
    if not story.sound_enabled:world.get_node("GameAudio").silence()
    story._save()
    _render()

func _shared_reset() -> void:
    if page!="reset":return
    if story.reset_progress():
        get_tree().reload_current_scene.call_deferred()
    else:
        result=story.save_status
        _render()

func _open_external(title: String, place: String, return_to: String) -> void:
    # The identity editor is the approved studio component. Other shared pages use Locations.
    if title in ["Настройки","Финансы"]:
        shared_return=return_to
        go("settings" if title=="Настройки" else "finance")
        return
    market_return = return_to
    story.location = place
    external = true
    hide()
    hud.show()
    hud._open(title)
    hud._layout()

func _overlay_changed() -> void:
    if external and not hud.overlay.visible:
        external = false
        hud.hide()
        show()
        result = ""
        if new_profile and not str(story.profile.name).is_empty():
            new_profile = false
            go("intro")
        else:
            new_profile = false
            go(market_return)

func _drive() -> void:
    if page in ["vehicle","heat","tasks","site","complete","park"]:go("town")
    if destination=="" and story.first_trip()!="":_draw_route(story.first_trip(),false)
    if not story.enter_car():return
    # A saved car inside a tunnel zone must be able to leave it before another prompt.
    var position_2d := Vector2(story.chassis.global_position.x,story.chassis.global_position.z)
    if position_2d.distance_to(Vector2(-45,-109))<7:serviced="Переезд"
    elif position_2d.distance_to(Vector2(-25,-99))<7:serviced="Гонки"
    story.chassis.set_physics_process(true)
    result = ""
    overview_distance = world._distance
    overview_yaw = world._yaw
    world._yaw = story.chassis.global_rotation.y
    world._distance = world.drive_distance
    page = "drive"
    story.location = page
    world.show()
    world.get_node("Traffic").set_physics_process(true)
    world.get_node("Railway").set_physics_process(true)
    hide()
    hud.show()

func _drive_changed() -> void:
    if page == "drive" and not story.is_driving():
        world._distance = overview_distance
        world._yaw = overview_yaw
        player.hide()
        player.collision_layer=0
        player.collision_mask=0
        story.chassis.set_physics_process(true)
        hud.hide()
        world.camera.make_current()
        show()
        go("town")

func _unhandled_key_input(event: InputEvent) -> void:
    if external or not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):return
    match page:
        "races","move":_leave_bay()
        "intro":_finish_intro()
        "town":go("profile")
        "market":
            if story.market_stall>=0:_stall(-1)
            else:go(market_return)
        "yard","dialog":go("town")
        "storage","tasks","profile":go(previous)
        "details":go("vehicle")
        "property":go("profile")
        "settings","finance":go(shared_return)
        "reset":go("settings")
        "mentor","business","garage":go("yard")
        "site":go("town")
        "bay":_leave_bay()
        "collection":go("profile")
        "complete":go("garage")
        "daily":go("tasks")
        "firm":go("business")
        "club":_visit("Гаражи")
        _:if Park.TITLES.has(page) and page!="jail":go("town")
    get_viewport().set_input_as_handled()

var bay_timer := 0.0
var serviced := ""

func _check_bay(delta: float) -> void:
    var car = story.chassis
    if waterfront.check_sand(car):return
    var site := world.get_node("ReferenceLayer/island_lv5") as Node3D
    var point := site.to_local(car.global_position)
    var spot := ""
    if point.z<-.4 and point.z>-4.7 and absf(point.x)<5.9:spot = "Автосервис"
    elif absf(point.x-9.45)<1.45 and absf(point.z-4.12)<1.24:spot = "Шиномонтаж"
    else:
        var wash := world.get_node("Districts/car_wash_lv5")
        for i in 3:
            var anchor := wash.find_child("WashBay"+str(i+1),true,false) as Node3D
            if anchor.global_position.distance_to(car.global_position)<2.05:spot = "Автомойка"
    if car.global_position.distance_to(preload("res://world/civic.gd").DRIVE)<1.65:spot="МРЭО"
    if absf(car.global_position.x-104)<2. and car.global_position.z>-.7 and car.global_position.z<14.4:spot="Мои гаражи"
    var car_position := Vector2(car.global_position.x,car.global_position.z)
    if car_position.distance_to(Vector2(-45,-109)) < 7:spot = "Переезд"
    elif car_position.distance_to(Vector2(-25,-99)) < 7:spot = "Гонки"
    if spot=="" and waterfront.buyer.visible and story.first_buyer_near():
        spot="Дом бабушки"
    if spot=="" and destination!="" and arrivals.entries.has(destination) and destination not in story.trade.PREP and destination not in story.DELIVERY and (destination!="Дом бабушки" or story.business.first_sale or story.first_buyer_near()) and car.global_position.distance_to(_arrival_point(destination))<3.5:spot=destination
    if spot=="" and story.car_at_delivery("Рынок"):spot="Рынок"
    if spot=="" and destination in story.DELIVERY and story.car_at_delivery(destination):spot=destination
    if spot=="":serviced = ""
    var tunnel := spot in ["Переезд","Гонки"]
    if spot=="" or spot==serviced or (not tunnel and absf(car.speed)>.3) or car.exit_requested:
        bay_timer = 0
        return
    bay_timer += delta
    if not tunnel and bay_timer<.9:return
    bay_timer = 0
    serviced = spot
    site_id = spot
    if tunnel:
        car.speed = 0.0
    if spot==destination or spot=="Дом бабушки":_clear_guide()
    if spot in story.DELIVERY:
        car._leave()
        if spot=="Рынок":_parts_market()
        else:_visit(spot)
        return
    if not tunnel and spot not in story.trade.PREP:
        car._leave()
        if spot=="Свалка":
            enter_yard()
            return
        if spot=="Автосалон" and story.first_trip()=="Автосалон":
            story.registry.mark("first_dealer_referral")
            if not story._save():story.registry.data.done.erase("first_dealer_referral")
            waterfront.refresh_buyer()
        _visit(spot)
        return
    car.clear_input()
    for finger in hud.drive_fingers.keys():hud._drive_release(finger)
    car.set_physics_process(false)
    page = "bay"
    result = ""
    hud.hide()
    show()
    if tunnel:
        go("move" if spot=="Переезд" else "races")
    else:
        go("bay")

func _leave_bay() -> void:
    var next:String=story.first_trip()
    if page=="bay" and next!="" and next!=site_id and story.trade.prepared.has(site_id):
        _draw_route(next,false)
    story.chassis.set_physics_process(true)
    if not story.is_driving():
        hud.hide()
        go("town")
        world.camera.make_current()
        return
    page = "drive"
    story.location = page
    world.show()
    world.get_node("Traffic").set_physics_process(true)
    world.get_node("Railway").set_physics_process(true)
    world.camera.make_current()
    hide()
    hud.set_driving(true)
    story.chassis.clear_input()
    hud.show()

func _food_updated(site: String) -> void:
    if page!="site" or site_id!=site:return
    var offset := sheet.scroll_vertical
    _render()
    sheet.set_deferred("scroll_vertical",offset)

func _district_action(row: Array) -> void:
    result = story.district.act(story,site_id,row)
    if site_id=="Прокат":player.hide()
    _render()
    if page=="bay" and result.begins_with("Готово"):_service_fx()

func _collection() -> void:
    _head("‹ Профиль","profile")
    _card(Rect2(15,100,610,830),"Коллекция · %d / 12" % story.fleet.counts.size())
    sheet.get_parent().set_meta("stretch",830)
    _text(list,"Собери все 11 деталей. Первая сборка модели даёт 100 репутации. За все 12 моделей — 50 V. Покупки и призы не засчитываются.",21)
    for i in story.Fleet.IDS.size():
        var count := int(story.fleet.counts.get(story.Fleet.IDS[i],0))
        var day: int = story.economy.day()
        var next := day+posmod(i-day,12)
        var row := _text(list,story.Fleet.NAMES[i]+"   ·   "+("Собрано %d" % count if count else "Не собрано"),24)
        row.modulate = Color("#74e1bc" if count else "#ffd083")
        _text(list,"Автосалон · день %d   /   +%d ₽ к оценке" % [next,story.Fleet.VALUES[i]],19)

func _service_fx() -> void:
    if site_id=="Автомойка":
        for i in 36:
            var drop := Polygon2D.new()
            var points := PackedVector2Array()
            for j in 12:points.append(Vector2.from_angle(j*TAU/12)*randf_range(11,14))
            drop.polygon = points
            drop.color = Color("#d6faffcf") if i%2 else Color("#81c5ffea")
            car_preview.add_child(drop)
            drop.position = Vector2(randf_range(42,510),randf_range(60,186))
            var foam := drop.create_tween()
            foam.tween_property(drop,"position:y",242,.85)
            foam.parallel().tween_property(drop,"modulate:a",0.,.9)
            foam.tween_callback(drop.queue_free)
    else:
        var lift := car_preview.create_tween()
        var y := car_preview.position.y
        lift.tween_property(car_preview,"position:y",y-34,.35)
        lift.tween_interval(.46)
        lift.tween_property(car_preview,"position:y",y,.36)
        for i in 12:
            var spark := Polygon2D.new()
            spark.polygon = PackedVector2Array([Vector2(-2,0),Vector2(2,0),Vector2(0,20)])
            spark.color = Color("#ffcf64")
            spark.position = Vector2(412 if i%2 else 104,172)
            car_preview.add_child(spark)
            var hit := spark.create_tween()
            hit.tween_interval(.3)
            hit.tween_property(spark,"position",spark.position+Vector2(randf_range(-50,50),58),.4)
            hit.tween_callback(spark.queue_free)

func _manage(id: String) -> void:
    company = id
    go("firm")

func _operate(kind: String,name_value := "",to := "",price := -1) -> void:
    result=story.firms.act(story,company,kind,name_value,to,price)
    _render()

func _daily_claim(id: String) -> void:
    story.career.claim(story,id)
    _render()

func _delivery(target:String) -> void:
    if not story.trade.ready(story):
        _notice("Сначала собери машину на свалке.")
        return
    var warned:=page=="heat"
    _route(target)
    if destination!=target:return
    if warned:_drive()
    else:_request_drive()

func _parts_market() -> void:
    if not story.car_at_delivery("Рынок"):
        _delivery("Рынок")
        return
    if page!="market":_market()
    _stall(0)

func _basket(offer: Dictionary) -> void:
    story.trade_feedback=story.career.buy_all(story,offer)
    _render()

func _registry(action:String,arg:Variant=0):
    var msg:String=story.registry.act(story,action,arg)
    var spin:=action in ["digits","letters","all"]
    if spin:roll_mode=action
    rolling=spin and msg.contains("·")
    if action=="issue" and page=="site" and story.registry.data.active.issued:
        go("registry")
        return
    if action=="release" and story.registry.data.jail=="":
        _locate(Vector3(99,0,-46))
        return
    if action in ["select","store","park","redeem"] and msg.begins_with("Готово"):go("park")
    result=msg
    _render()

func _locate(pos:Vector3):
    go("town")
    world._focus=Vector2(pos.x,pos.z)
    world._distance=16
    world._apply_camera()

func _choose_roll(mode:String) -> void:
    roll_mode=mode
    _render()

func _pay_mode(k:String):
    pay=k
    _render()

func _expand(i:int):
    expanded=i if expanded!=i else -1
    _render()

func _guide(k:String):
    if k.begins_with("visit"):_visit(k.substr(5))
    elif k.begins_with("own"):go("business")
    elif k in ["watch","open","join","draw","show"]:go("club")
    elif k in ["intro","find"]:enter_yard()
    elif k in ["park","pair","select","inspect","box","stored"]:go("park")
    elif k in ["issue","saveplate","spin","gold"]:go("registry")
    elif k in ["sellplate","special"]:go("special")
    elif k in ["lift","hire","shift","train","workbench"] and story.business.level>0:_manage("Свалка")
    elif k in ["yard","delivery","work","expand","manager","empire"]:go("business")
    elif k in ["scrap","ship","rail"]:_visit("Переработка")
    elif k=="dealer":_visit("Автосалон")
    elif k=="first":_visit("Дом бабушки")
    elif k in story.trade.PREP:_visit(k)
    elif k=="tune":_visit("Гаражи")
    elif k=="home":_visit("Дом игрока")
    elif k=="redeem":go("impound")
    else:go("garage")

func _skip_club():
    var club=story.club
    while club.opened<club.lots.size() and (club.spectator or club.opened!=club.turn):
        if not club.play(story,"open",randi_range(club.opened,club.lots.size()-1)):break
    _render()

func _profile_vehicle(row:Dictionary) -> void:
    if row.is_empty():
        _open_garage()
        return
    if row.id!=story.registry.data.active.id:
        var message:String=story.registry.act(story,"select",row.id)
        if not message.begins_with("Готово"):
            _notice(message)
            return
    go("vehicle")

func _service_details(title:String) -> void:
    service_detail=title
    go("details")

func _details_page() -> void:
    var targets:={"Документы":"МРЭО","Диагностика":"Автосервис","Внешний вид":"Гаражи","Продать":"Автосалон" if story.business.first_sale else "Дом бабушки"}
    var target:String=targets[service_detail]
    var pic:=Studio.pic(frame,Studio.car(story.fleet.model),Rect2(0,18,640,384))
    pic.set_meta("hero",true)
    pic.position.y=72
    Showcase.title(self,service_detail,go.bind("vehicle"))
    Showcase.body(self)
    _text(list,story.Fleet.NAMES[story.fleet.model]+"   ·   "+target,28).modulate=Metal.AMBER
    match service_detail:
        "Документы":
            var doc:Dictionary=story.registry.data.active
            _text(list,("ПТС выдан" if doc.issued else "Нужно оформить ПТС")+" · "+("Нет номера" if doc.plate=="" else str(doc.plate)))
        "Диагностика":
            _text(list,"Состояние %d%%"%story.car_condition())
            for slot in story.assembly_slots():
                _text(list,slot.name+"  ·  "+("нет детали" if slot.current.is_empty() else str(slot.current.condition)+"%"),21)
        "Внешний вид":
            _text(list,"Тюнинг установлен" if story.fleet.tune else "Тюнинг доступен в гаражах ГСК")
        "Продать":
            _text(list,("Оценка  "+Metal.amount(story.trade.price(story,target) if story.business.first_sale else 2500)) if story.trade.sellable(story) else "Собери 11 исправных деталей для продажи")
    if arrivals.entries.has(target) and story.chassis.global_position.distance_to(_arrival_point(target))<5.5:_button(list,"Войти",_visit.bind(target),true)
    else:_button(list,"Проложить маршрут",_route.bind(target),true)
    _button(list,"К машине",go.bind("vehicle"))

func _clear_guide() -> void:
    if is_instance_valid(guide):guide.queue_free()
    destination=""
    guide=null

func _arrival_point(target:String) -> Vector3:
    return arrivals.point(target)

func _route(target:String) -> void:
    _draw_route(target,true)

func _draw_route(target:String,show_map:bool) -> void:
    if not arrivals.entries.has(target):
        _notice("Точка подъезда ещё не определена")
        return
    _clear_guide()
    var start:Vector3=story.chassis.global_position
    var end:Vector3=_arrival_point(target)
    var approach:PackedVector3Array=arrivals.approach(target)
    var local_start:=yard_site.to_local(start)
    var inside:=local_start.x>-13 and local_start.x<13 and local_start.z<0 and local_start.z>-21.
    var gate:=yard_site.to_global(Vector3(5.5,0,0))
    var exit_lane:=yard_site.to_global(Vector3(8.,0,5.))
    var path:=roads.route(world,exit_lane if inside else start,approach[0])
    if not path.is_empty():
        for i in range(1,approach.size()):path.append(approach[i])
    if inside and not path.is_empty():
        path.insert(0,exit_lane)
        path.insert(0,gate)
    if path.is_empty():
        _notice("Проезд не найден")
        return
    destination=target
    var mesh:=ImmediateMesh.new()
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=Color("#ffb41f")
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    var a:=path[0]+Vector3.UP*.22
    if inside:a=start+Vector3.UP*.22
    for point in path:
        var b:=point+Vector3.UP*.22
        var side:=(b-a).cross(Vector3.UP).normalized()*.32
        for v in [a-side,a+side,b+side,a-side,b+side,b-side]:mesh.surface_add_vertex(v)
        a=b
    if target in story.DELIVERY:
        var center:=end+Vector3.UP*.15
        for i in 48:
            var u:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/48.)
            var v:=Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/48.)
            for offset in [u*3.,u*3.25,v*3.25,u*3.,v*3.25,v*3.]:mesh.surface_add_vertex(center+offset)
    mesh.surface_end()
    guide=MeshInstance3D.new()
    guide.mesh=mesh
    guide.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(guide)
    if show_map:
        go("town")
        world._focus=Vector2(start.x+end.x,start.z+end.z)*.5
        world._distance=clampf(start.distance_to(end)*2.5,40,300)
        world._apply_camera()

func _keep_shopping() -> void:
    var offset:=sheet.scroll_vertical
    purchase.clear()
    _render()
    sheet.set_deferred("scroll_vertical",offset)

func _purchased_part() -> void:
    var part:=purchase.duplicate()
    if story.stage==0 or story.business.needs_shell:
        _notice("Сначала выбери кузов на свалке")
        return
    var slots:Array=story.assembly_slots()
    var index:=-1
    var weakest:int=part.condition
    for i in slots.size():
        if slots[i].id==part.id:
            if slots[i].current.is_empty():
                index=i
                break
            if slots[i].current.condition<weakest:
                index=i
                weakest=slots[i].current.condition
    if index<0:
        _notice("Такая деталь уже установлена и не хуже купленной" if story.COMPLETE.has(part.id) else "Деталь не подходит к этой машине")
        return
    go("garage")
    selected_slot=index
    _render()
    var use:=_button(list,"Установить · "+part.name,_fit.bind(part.id,slots[index].slot,part.uid),true)
    list.move_child(use,1)
