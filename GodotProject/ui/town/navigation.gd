extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.
const Studio=preload("res://ui/studio/atlas.gd")
const Park=preload("res://locations/market/park_view.gd")

static func run_go(ui, next: String) -> void:
    if ui.busy:return
    if next!="bay":ui._park_for_menu()
    if next=="site" and ui.site_id=="МРЭО" and ui.story.registry.data.active.issued:next="registry"
    if next!=ui.page:
        ui.selected_slot = -1
        ui.selected_items.clear()
        if next in ["tasks","storage","profile"]:ui.previous = ui.page if ui.page in ["town","yard","garage","business"] else ui.previous
        ui.result = ""
    if next!=ui.page:
        ui.story.market_stall = -1
        ui.purchase.clear()
    ui.page = next
    # Locations owns every non-driving screen. Never reveal the fallback HUD here.
    if not ui.external and ui.page!="drive":
        ui.hud.hide()
        ui.show()
    ui.player.hide()
    ui.player.collision_layer = 0
    ui.player.collision_mask = 0
    ui.story.location = "yard" if next in ["yard","dialog","garage","business","sale","mentor"] else next
    if next=="site" and ui.site_id=="Дом бабушки":ui.story.location="yard"
    if next=="town" and ui.story.business.sentence_pending:
        ui.story.business.sentence_pending=false
        ui.story.registry.data.jail="Присвоение переплаты"
        ui.story._save()
    if next!="title" and ui.story.registry.data.jail!="":
        ui.page="jail"
        ui.story.location="jail"
    if ui.page=="town" and ui.story.registry.data.done.has("first_sale_lesson") and not ui.story.registry.data.done.has("first_sale_lesson_seen"):
        ui.result="Ну вот, первая машина продана! Теперь можешь снова собирать автомобили на свалке и продавать их в автосалоне или гаражах. Покупай запчасти дешевле, продавай дороже — занимайся перекупством. Развивайся, выкупай предприятия города, а когда накопишь 500 000 ₽, сможешь уехать из Заколдобино. Начни с нового кузова на свалке."
        ui._initial_view()
    if ui.page=="inspect":ui.story.registry.mark("inspect")
    if ui.page=="registry":ui.story.registry.mark("visitМРЭО")
    ui._render()

static func run_park_for_menu(ui) -> void:
    if ui.page!="bay" or not ui.story.chassis.driving:return
    ui._leave_bay()
    ui.story.chassis._leave()

static func run_navigation(ui) -> void:
    var selected=ui.page
    if ui.page in ["vehicle","heat","park","registry","inspect","bay","plates","details"]:selected="garage"
    elif ui.page in ["firm","complete"]:selected="business"
    elif ui.page in ["property","tasks","daily","collection","messages"]:selected="profile"
    elif ui.page in ["site","market","yard"]:selected="town"
    Studio.navigation(ui,selected)

static func run_navigate(ui, destination: String) -> void:
    if ui.busy:return
    ui._park_for_menu()
    if ui.external:
        ui.hud._close()
        if ui.page==destination:return
    if destination=="town" and ui.page=="town":
        if ui.story.business.needs_shell or ui.story.stage==0:ui._initial_view()
        else:
            var pos: Vector3 = ui.story.chassis.global_position
            ui.world._focus = Vector2(pos.x,pos.z)
            ui.world._distance = 36.0
        return
    if destination in ["garage","business"] and ui.story.stage==0:
        ui.enter_yard()
        return
    if destination=="garage" and not ui.story.business.needs_shell:destination="vehicle"
    if destination!=ui.page:
        ui.result = ""
        ui.go(destination)

static func run_open_shared_menu(ui, title: String) -> void:
    if ui.busy or ui.external or ui.page=="prologue" or ui.story.registry.data.jail!="":return
    if ui.story.is_driving():
        # Keep the existing profile rule for all full-screen menus: stop before parking.
        if absf(ui.story.chassis.speed)>.3 or ui.story.chassis.water.active:
            ui.story.chassis.status_text="Остановись, чтобы открыть меню"
            return
        if ui.page in ["bay","move","races"]:ui._leave_bay()
        if ui.page!="drive":return
        ui.story.chassis.clear_input()
        ui.story.chassis._leave()
        if ui.story.is_driving():return
        # The drive visibility signal normally restores the town synchronously.
        if ui.page=="drive":ui._drive_changed()
        if ui.page!="town":ui.go("town")
    if ui.page=="jail":return
    match title:
        "Инвентарь":ui.go("storage")
        "Задания":ui.go("tasks")
        "Уведомления":ui.go("messages")
        "Профиль","Ещё":ui.go("profile")
        "Авто","Сборка автомобиля":ui._open_garage()
        "Рынок запчастей":ui._market()
        "Разговор","Свалка":ui.enter_yard()
        "Настройки","Финансы":
            if ui.page not in ["settings","finance","reset"]:ui.shared_return=ui.page
            ui.go("settings" if title=="Настройки" else "finance")
        "Сброс прогресса":
            if ui.page!="settings":ui.shared_return=ui.page
            ui.go("reset")
        "Магазин":
            ui.go("town")
            if ui.page=="town":ui._show_reward_info()

static func run_open_external(ui, title: String, place: String, return_to: String) -> void:
    # The identity editor is the approved studio component. Other shared pages use Locations.
    if title in ["Настройки","Финансы"]:
        ui.shared_return=return_to
        ui.go("settings" if title=="Настройки" else "finance")
        return
    ui.market_return = return_to
    ui.story.location = place
    ui.external = true
    ui.hide()
    ui.hud.show()
    ui.hud._open(title)
    ui.hud._layout()

static func run_overlay_changed(ui) -> void:
    if ui.external and not ui.hud.overlay.visible:
        ui.external = false
        ui.hud.hide()
        ui.show()
        ui.result = ""
        if ui.new_profile and not str(ui.story.profile.name).is_empty():
            ui.new_profile = false
            ui.go("intro")
        else:
            ui.new_profile = false
            ui.go(ui.market_return)

static func run_unhandled_key_input(ui, event: InputEvent) -> void:
    if ui.external or not ui.is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):return
    match ui.page:
        "races","move":ui._leave_bay()
        "intro":ui._finish_intro()
        "town":ui.go("profile")
        "market":
            if ui.story.market_stall>=0:ui._stall(-1)
            else:ui.go(ui.market_return)
        "yard","dialog":ui.go("town")
        "storage","tasks","profile":ui.go(ui.previous)
        "details":ui.go("vehicle")
        "property":ui.go("profile")
        "settings","finance":ui.go(ui.shared_return)
        "reset":ui.go("settings")
        "mentor","business","garage":ui.go("yard")
        "site":ui.go("town")
        "bay":ui._leave_bay()
        "collection":ui.go("profile")
        "complete":ui.go("garage")
        "daily":ui.go("tasks")
        "firm":ui.go("business")
        "club":ui._visit("Гаражи")
        _:if Park.TITLES.has(ui.page) and ui.page!="jail":ui.go("town")
    ui.get_viewport().set_input_as_handled()

static func run_enter_yard(ui) -> void:
    if ui.page=="intro" and str(ui.story.profile.name).is_empty():
        ui.dialog_line=0
        ui._open_external("Создание персонажа","profile","dialog")
        return
    ui.result = ""
    if ui.story.stage == 0:
        ui.dialog_line = 0
        ui.go("dialog")
    else:ui.go("yard")

static func run_open_garage(ui) -> void:
    if ui.story.stage == 0:ui.enter_yard()
    else:ui.go("garage")

static func run_visit(ui, id: String) -> void:
    ui._park_for_menu()
    ui.site_id = id
    ui.story.registry.mark("visit"+id)
    ui.result = ""
    var center: Vector3 = ui.story.trade.sites[id]
    if id=="Дом бабушки" and ui.waterfront.buyer.visible:center=ui.waterfront.BUYER
    ui.world._yaw = .12 if id in ["Автосалон","Дом бабушки"] else ui.world.INITIAL_YAW
    ui.world._distance = 29.0 if id=="Дом бабушки" else (42.0 if id=="Автосалон" else 60.0)
    var back = Vector2(sin(ui.world._yaw),cos(ui.world._yaw))
    ui.world._focus = Vector2(center.x,center.z)+back*ui.world._distance*.22
    ui.world._apply_camera()
    ui.go("site")

static func run_site_title(ui, id: String) -> String:
    return "Мой дом" if id=="Дом игрока" and ui.story.district.state.home else id

static func run_locate(ui, pos:Vector3):
    ui.go("town")
    ui.world._focus=Vector2(pos.x,pos.z)
    ui.world._distance=16
    ui.world._apply_camera()

static func run_dismiss_town_message(ui) -> void:
    if ui.story.registry.data.done.has("first_sale_lesson") and not ui.story.registry.data.done.has("first_sale_lesson_seen"):
        ui.story.registry.mark("first_sale_lesson_seen")
        if not ui.story._save():ui.story.registry.data.done.erase("first_sale_lesson_seen");return
    ui.result=""
    ui.go("town")

