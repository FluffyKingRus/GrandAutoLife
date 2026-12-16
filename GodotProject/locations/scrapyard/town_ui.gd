extends Control
const MapView=preload("res://ui/town/map_view.gd")
const ArrivalController=preload("res://ui/town/arrival_controller.gd")
const YardController=preload("res://ui/town/yard_controller.gd")
const AssemblyView=preload("res://ui/town/assembly_view.gd")
const Tutorial=preload("res://game/tutorial.gd")
const StorageView=preload("res://ui/town/storage_view.gd")
const QuestView=preload("res://ui/town/quest_view.gd")
const SharedView=preload("res://ui/town/shared_view.gd")
const CollectionView=preload("res://ui/town/collection_view.gd")
const RouteView=preload("res://ui/town/route_view.gd")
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
    MapView.toggle_labels(self)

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
    MapView.show(self)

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
    return MapView.sign(self, caption,action)

func _roof_corners(site: Node3D, mesh_names: Array) -> PackedVector3Array:
    return MapView.roof_corners(self, site,mesh_names)

func _focus_place(place: Dictionary) -> void:
    MapView.focus_place(self, place)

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
    MapView.car_action(self)

func _place_markers() -> void:
    MapView.place_markers(self)

func _project(pin: Button, corners: PackedVector3Array) -> void:
    MapView.project_pin(self, pin,corners)

func pick_place(point: Vector2) -> void:
    MapView.pick_place(self, point)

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
    YardController.show(self)

func _mentor() -> void:
    YardController.mentor(self)

func _dialog() -> void:
    YardController.dialog(self)

func _skip_dialog() -> void:
    YardController.skip_dialog(self)

func _advance_dialog() -> void:
    YardController.advance_dialog(self)

func _search(index: int) -> void:
    YardController.search(self, index)

func _found(index: int,part: Dictionary) -> void:
    YardController.found(self, index,part)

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
    AssemblyView.show(self)

func _choose_slot(index: int) -> void:
    AssemblyView.choose_slot(self, index)

func _fit(id: String, slot: int,uid := "") -> void:
    AssemblyView.fit(self, id,slot,uid)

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
    return Tutorial.next_slot(story)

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
    var step: Array=Tutorial.goal(story)
    return [step[0],Callable(self,step[1]).bindv(step[2])]

func _objective() -> String:
    return _goal()[0]

func _do_goal() -> void:
    _goal()[1].call()

func _toggle_guide() -> void:
    story.guided = not story.guided
    if not story._save():story.guided = not story.guided
    _render()

func _tasks() -> void:
    QuestView.show(self)

func _quest_row(id: String,title: String,description: String) -> void:
    QuestView.quest_row(self, id,title,description)

func _claim(id: String) -> void:
    QuestView.claim(self, id)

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
    StorageView.show(self)

func _sort_storage() -> void:
    StorageView.sort(self)

func _toggle_part(uid: String,price: int) -> void:
    StorageView.toggle(self, uid,price)

func _install_stock(id: String,slot: int,uid: String) -> void:
    StorageView.install(self, id,slot,uid)

func _sell_stock() -> void:
    StorageView.sell(self)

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
    SharedView.show(self)

func _shared_speed(value: int) -> void:
    SharedView.speed(self, value)

func _shared_sound() -> void:
    SharedView.sound(self)

func _shared_reset() -> void:
    SharedView.reset(self)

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
    ArrivalController.drive(self)

func _drive_changed() -> void:
    ArrivalController.drive_changed(self)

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
    ArrivalController.check_bay(self, delta)

func _leave_bay() -> void:
    ArrivalController.leave_bay(self)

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
    CollectionView.show(self)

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
    RouteView.clear(self)

func _arrival_point(target:String) -> Vector3:
    return RouteView.point(self, target)

func _route(target:String) -> void:
    RouteView.route(self, target)

func _draw_route(target:String,show_map:bool) -> void:
    RouteView.draw(self, target,show_map)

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
