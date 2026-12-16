extends Control
const TownChrome=preload("res://ui/town/chrome.gd")
const TownNavigation=preload("res://ui/town/navigation.gd")
const TownScreens=preload("res://ui/town/screens.gd")
const TownIntro=preload("res://ui/town/intro.gd")
const EnterpriseController=preload("res://ui/town/enterprise_controller.gd")
const MarketController=preload("res://ui/town/market_controller.gd")
const VehicleController=preload("res://ui/town/vehicle_controller.gd")
const TownActivities=preload("res://ui/town/activities.gd")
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
    TownIntro.run_initial_view(self)

func _layout() -> void:
    TownChrome.run_layout(self)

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
    TownNavigation.run_park_for_menu(self)

func go(next: String) -> void:
    TownNavigation.run_go(self, next)

func _render() -> void:
    TownScreens.run_render(self)

func _button(parent: Control, caption: String, action: Callable, primary := false) -> Button:
    return TownChrome.run_button(self, parent,caption,action,primary)

func _at(caption: String, rect: Rect2, action: Callable, primary := false) -> Button:
    return TownChrome.run_at(self, caption,rect,action,primary)

func _text(parent: Control, caption: String, points := 25) -> Label:
    return TownChrome.run_text(self, parent,caption,points)

func _panel(rect: Rect2) -> PanelContainer:
    return TownChrome.run_panel(self, rect)

func _card(rect: Rect2, title: String) -> void:
    TownChrome.run_card(self, rect,title)

func _head(back: String, next: String, override_back := Callable()) -> void:
    TownChrome.run_head(self, back,next,override_back)

func _currency(y:int,id:String,caption:String) -> Label:
    return TownChrome.run_currency(self, y,id,caption)

func _update_clock() -> void:
    TownChrome.run_update_clock(self)

func _update_reputation() -> void:
    TownChrome.run_update_reputation(self)

func _wallet() -> void:
    TownChrome.run_wallet(self)

func _start() -> void:
    TownIntro.run_start(self)

func _start_prologue() -> void:
    TownIntro.run_start_prologue(self)

func _arrive_in_town() -> void:
    TownIntro.run_arrive_in_town(self)

func _show_reward_info() -> void:
    TownChrome.run_show_reward_info(self)

func _toggle_labels() -> void:
    MapView.toggle_labels(self)

func _speak(line: String) -> void:
    TownIntro.run_speak(self, line)

func _intro() -> void:
    TownIntro.run_intro(self)

func _zoom_tour(distance: float) -> void:
    TownIntro.run_zoom_tour(self, distance)

func _yard_zoom() -> float:
    return TownIntro.run_yard_zoom(self)

func _yard_center() -> Vector3:
    return TownIntro.run_yard_center(self)

func _move_preview() -> void:
    TownIntro.run_move_preview(self)

func _race_preview() -> void:
    TownIntro.run_race_preview(self)

func _tour_focus(point: Vector2) -> void:
    TownIntro.run_tour_focus(self, point)

func _finish_intro() -> void:
    TownIntro.run_finish_intro(self)

func site_title(id: String) -> String:
    return TownNavigation.run_site_title(self, id)

func _town() -> void:
    MapView.show(self)

func _dismiss_town_message() -> void:
    TownNavigation.run_dismiss_town_message(self)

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
    EnterpriseController.run_show_city_equipment(self)

func _map_sign(caption: String, action: Callable) -> Button:
    return MapView.sign(self, caption,action)

func _roof_corners(site: Node3D, mesh_names: Array) -> PackedVector3Array:
    return MapView.roof_corners(self, site,mesh_names)

func _focus_place(place: Dictionary) -> void:
    MapView.focus_place(self, place)

func _visit(id: String) -> void:
    TownNavigation.run_visit(self, id)

func _club_action(action: String, slot: int) -> void:
    TownActivities.run_club_action(self, action,slot)

func _park_for_purchase(id:String) -> void:
    EnterpriseController.run_park_for_purchase(self, id)

func _deal(id: String,action: String,amount: int) -> void:
    EnterpriseController.run_deal(self, id,action,amount)

func _car_action() -> void:
    MapView.car_action(self)

func _place_markers() -> void:
    MapView.place_markers(self)

func _project(pin: Button, corners: PackedVector3Array) -> void:
    MapView.project_pin(self, pin,corners)

func pick_place(point: Vector2) -> void:
    MapView.pick_place(self, point)

func enter_yard() -> void:
    TownNavigation.run_enter_yard(self)

func _open_garage() -> void:
    TownNavigation.run_open_garage(self)

func _icon_button(button: Button,id: String,caption: String) -> void:
    TownChrome.run_icon_button(self, button,id,caption)

func _navigation() -> void:
    TownNavigation.run_navigation(self)

func _navigate(destination: String) -> void:
    TownNavigation.run_navigate(self, destination)

func _refresh_daily_stock() -> void:
    TownScreens.run_refresh_daily_stock(self)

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
    TownChrome.run_notice(self, message)

func _garage() -> void:
    AssemblyView.show(self)

func _choose_slot(index: int) -> void:
    AssemblyView.choose_slot(self, index)

func _fit(id: String, slot: int,uid := "") -> void:
    AssemblyView.fit(self, id,slot,uid)

func _sell(honest: bool) -> void:
    VehicleController.run_sell(self, honest)

func _business() -> void:
    EnterpriseController.run_business(self)

func _business_changed() -> void:
    EnterpriseController.run_business_changed(self)

func _work(action: String,choice := -1) -> void:
    EnterpriseController.run_work(self, action,choice)

func _next_slot() -> int:
    return Tutorial.next_slot(story)

func _install_next() -> void:
    VehicleController.run_install_next(self)

func _first_trip() -> void:
    VehicleController.run_first_trip(self)

func _goal() -> Array:
    var step: Array=Tutorial.goal(story)
    return [step[0],Callable(self,step[1]).bindv(step[2])]

func _objective() -> String:
    return _goal()[0]

func _do_goal() -> void:
    _goal()[1].call()

func _toggle_guide() -> void:
    TownActivities.run_toggle_guide(self)

func _tasks() -> void:
    QuestView.show(self)

func _quest_row(id: String,title: String,description: String) -> void:
    QuestView.quest_row(self, id,title,description)

func _claim(id: String) -> void:
    QuestView.claim(self, id)

func _request_drive() -> void:
    VehicleController.run_request_drive(self)

func _radiator_slot() -> void:
    VehicleController.run_radiator_slot(self)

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
    MarketController.run_market(self)

func _stall(index: int) -> void:
    MarketController.run_stall(self, index)

func _trade_mode(sell: bool) -> void:
    MarketController.run_trade_mode(self, sell)

func _trade(key: String, price: int) -> void:
    MarketController.run_trade(self, key,price)

# Shared navigation: one production screen for every feature, regardless of entry point.
func open_shared_menu(title: String) -> void:
    TownNavigation.run_open_shared_menu(self, title)

func _shared_screen() -> void:
    SharedView.show(self)

func _shared_speed(value: int) -> void:
    SharedView.speed(self, value)

func _shared_sound() -> void:
    SharedView.sound(self)

func _shared_reset() -> void:
    SharedView.reset(self)

func _open_external(title: String, place: String, return_to: String) -> void:
    TownNavigation.run_open_external(self, title,place,return_to)

func _overlay_changed() -> void:
    TownNavigation.run_overlay_changed(self)

func _drive() -> void:
    ArrivalController.drive(self)

func _drive_changed() -> void:
    ArrivalController.drive_changed(self)

func _unhandled_key_input(event: InputEvent) -> void:
    TownNavigation.run_unhandled_key_input(self, event)

var bay_timer := 0.0
var serviced := ""

func _check_bay(delta: float) -> void:
    ArrivalController.check_bay(self, delta)

func _leave_bay() -> void:
    ArrivalController.leave_bay(self)

func _food_updated(site: String) -> void:
    EnterpriseController.run_food_updated(self, site)

func _district_action(row: Array) -> void:
    EnterpriseController.run_district_action(self, row)

func _collection() -> void:
    CollectionView.show(self)

func _service_fx() -> void:
    EnterpriseController.run_service_fx(self)

func _manage(id: String) -> void:
    EnterpriseController.run_manage(self, id)

func _operate(kind: String,name_value := "",to := "",price := -1) -> void:
    EnterpriseController.run_operate(self, kind,name_value,to,price)

func _daily_claim(id: String) -> void:
    TownActivities.run_daily_claim(self, id)

func _delivery(target:String) -> void:
    MarketController.run_delivery(self, target)

func _parts_market() -> void:
    MarketController.run_parts_market(self)

func _basket(offer: Dictionary) -> void:
    MarketController.run_basket(self, offer)

func _registry(action:String,arg:Variant=0):
    TownActivities.run_registry(self, action,arg)

func _locate(pos:Vector3):
    TownNavigation.run_locate(self, pos)

func _choose_roll(mode:String) -> void:
    TownActivities.run_choose_roll(self, mode)

func _pay_mode(k:String):
    TownActivities.run_pay_mode(self, k)

func _expand(i:int):
    TownActivities.run_expand(self, i)

func _guide(k:String):
    TownActivities.run_guide(self, k)

func _skip_club():
    TownActivities.run_skip_club(self)

func _profile_vehicle(row:Dictionary) -> void:
    VehicleController.run_profile_vehicle(self, row)

func _service_details(title:String) -> void:
    VehicleController.run_service_details(self, title)

func _details_page() -> void:
    VehicleController.run_details_page(self)

func _clear_guide() -> void:
    RouteView.clear(self)

func _arrival_point(target:String) -> Vector3:
    return RouteView.point(self, target)

func _route(target:String) -> void:
    RouteView.route(self, target)

func _draw_route(target:String,show_map:bool) -> void:
    RouteView.draw(self, target,show_map)

func _keep_shopping() -> void:
    MarketController.run_keep_shopping(self)

func _purchased_part() -> void:
    MarketController.run_purchased_part(self)

