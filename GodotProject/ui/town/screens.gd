extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.
const Metal=preload("res://ui/metal.gd")
const Studio=preload("res://ui/studio/atlas.gd")
const Yard=preload("res://locations/scrapyard/yard_view.gd")
const Park=preload("res://locations/market/park_view.gd")
const AutoView=preload("res://locations/market/auto_view.gd")
const Showcase=preload("res://locations/market/showcase.gd")
const Market=preload("res://locations/market/market_view.gd")
const Management=preload("res://locations/market/management.gd")
const ClubView=preload("res://locations/club/club_view.gd")

static func run_render(ui) -> void:
    ui._clear()
    ui.background.visible = not ui.page in ["town","site","bay","intro","sand"]
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE if ui.page == "town" else Control.MOUSE_FILTER_STOP
    # The town stays resident to preserve its camera, without rendering it behind the yard.
    ui.world.visible = ui.page in ["town","site","bay","intro","sand","move","races"]
    ui.world.get_node("Traffic").set_physics_process(ui.world.visible)
    ui.world.get_node("Railway").set_physics_process(ui.world.visible)

    match ui.page:
        "yard","dialog","garage","business","sale","mentor":
            Yard.backdrop(ui.frame)
            for index in Yard.PILES.size():
                var remaining: int = ui.story.remaining["Pile%d" % (index+1)].size()
                var heap = Yard.heap(ui.frame,index,remaining,ui.story.YARD_LOOT[index].size())
                heap.set_meta("anchor",.08+.23*(index%3))
                ui.heaps.append(heap)
            Yard.equipment(ui.frame,ui.story.business.level)
            if not ui.story.business.needs_shell and ui.page != "garage":
                var body = Yard.car(ui.frame,ui.story,Rect2(95,602,450,209))
                body.set_meta("anchor",.78)
                if ui.page == "yard":
                    var target = ui._button(body,"",ui.go.bind("garage"))
                    target.flat = true
                    target.focus_mode = Control.FOCUS_NONE
                    target.tooltip_text = "Осмотреть автомобиль"
                    target.accessibility_name = "Осмотреть автомобиль"
                    target.size = Vector2(560,260)

    match ui.page:
        "sand":ui.waterfront.prompt()
        "intro":ui._intro()
        "races":ui._race_preview()
        "move":ui._move_preview()
        "town":ui._town()
        "market":Market.build(ui)
        "club":ClubView.show(ui)
        "yard":ui._yard()
        "dialog":ui._dialog()
        "storage":ui._storage()
        "profile":Studio.build(ui,true)
        "property":
            ui._head("‹ Профиль","profile")
            ui._card(Rect2(15,100,610,732),"Имущество")
            for item in [["Мой автопарк","park"],["Бизнес","business"],["Коллекция","collection"],["События","messages"]]:
                ui._button(ui.list,item[0],ui.go.bind(item[1]))
            ui._button(ui.list,"История операций",ui._open_external.bind("Финансы","profile","property"))
            ui._button(ui.list,"Подсказки во дворе · "+("вкл" if ui.story.guided else "выкл"),ui._toggle_guide)
        "settings","finance","reset":ui._shared_screen()
        "details":ui._details_page()
        "vehicle":Studio.build(ui,false)
        "heat":
            Showcase.hero(ui,false,true)
            Showcase.title(ui,"Перед поездкой",ui.go.bind("vehicle"))
            Showcase.body(ui)
            ui._text(ui.list,"Нет исправного радиатора",28).modulate=Metal.AMBER
            ui._text(ui.list,"Ехать можно, но двигатель быстро перегреется. Остановись, если температура растёт.",23)
            if ui.story.items.any(func(part):return part.id=="radiator" and part.condition>0):
                ui._button(ui.list,"Установить радиатор",ui._radiator_slot,true)
            elif ui.destination not in ui.story.DELIVERY:ui._button(ui.list,"На рынок за радиатором",ui._parts_market,true)
            ui._button(ui.list,"Ехать · "+ui.destination if ui.destination in ui.story.DELIVERY else "Всё равно ехать",ui._drive,ui.destination in ui.story.DELIVERY)
        "mentor":ui._mentor()
        "garage":ui._garage()
        "business":ui._business()
        "site","bay":AutoView.show_site(ui)
        "firm":Management.show(ui)
        "daily":Management.daily(ui)
        "complete":Management.complete(ui)
        "collection":ui._collection()
        "tasks":ui._tasks()
        _:if Park.TITLES.has(ui.page):Park.show(ui)
    if (Park.TITLES.has(ui.page) and ui.page!="jail") or ui.page in ["property","details","town","profile","vehicle","heat","bay","garage","business","storage","tasks","yard","market","site","firm","daily","complete"]:ui._navigation()
    ui._layout()
    ui._wallet()

static func run_refresh_daily_stock(ui) -> void:
    if not ui.visible or ui.external or ui.busy:return
    if ui.page in ["site","club","collection","daily","impound","messages","park","special"]:ui._render()
    elif ui.page=="market" and ui.story.market_stall>=0:
        ui.story.trade_feedback = "Наступил новый день. Цены и запасы обновились."
        ui._render()
    elif ui.page=="yard":ui._render()
    elif ui.page=="storage":
        ui.selected_items.clear()
        ui._render()

