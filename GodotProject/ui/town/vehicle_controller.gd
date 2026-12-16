extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.
const Metal=preload("res://ui/metal.gd")
const Studio=preload("res://ui/studio/atlas.gd")
const Showcase=preload("res://locations/market/showcase.gd")

static func run_sell(ui, honest: bool) -> void:
    if ui.story.sell_first_car(honest):
        ui.waterfront.refresh_buyer()
        ui._clear_guide()
        ui.go("town")
    else:ui._notice("Для сделки привези машину к дому покупательницы." if not ui.story.first_buyer_near() else ui.story.save_status)

static func run_request_drive(ui) -> void:
    if ui.story.trade.ready(ui.story) and ui.story.component_condition("radiator")<=0:ui.go("heat")
    else:ui._drive()

static func run_radiator_slot(ui) -> void:
    ui.go("garage")
    var slots: Array=ui.story.assembly_slots()
    for i in slots.size():
        if slots[i].id=="radiator":
            ui._choose_slot(i)
            return

static func run_install_next(ui) -> void:
    var index = ui._next_slot()
    ui.go("garage")
    if index>=0:ui._choose_slot(index)

static func run_first_trip(ui) -> void:
    var target:String=ui.story.first_trip()
    if target=="":return
    ui._park_for_menu()
    ui._route(target)
    if ui.destination==target:ui._request_drive()

static func run_profile_vehicle(ui, row:Dictionary) -> void:
    if row.is_empty():
        ui._open_garage()
        return
    if row.id!=ui.story.registry.data.active.id:
        var message:String=ui.story.registry.act(ui.story,"select",row.id)
        if not message.begins_with("Готово"):
            ui._notice(message)
            return
    ui.go("vehicle")

static func run_service_details(ui, title:String) -> void:
    ui.service_detail=title
    ui.go("details")

static func run_details_page(ui) -> void:
    var targets={"Документы":"МРЭО","Диагностика":"Автосервис","Внешний вид":"Гаражи","Продать":"Автосалон" if ui.story.business.first_sale else "Дом бабушки"}
    var target:String=targets[ui.service_detail]
    var pic=Studio.pic(ui.frame,Studio.car(ui.story.fleet.model),Rect2(0,18,640,384))
    pic.set_meta("hero",true)
    pic.position.y=72
    Showcase.title(ui,ui.service_detail,ui.go.bind("vehicle"))
    Showcase.body(ui)
    ui._text(ui.list,ui.story.Fleet.NAMES[ui.story.fleet.model]+"   ·   "+target,28).modulate=Metal.AMBER
    match ui.service_detail:
        "Документы":
            var doc:Dictionary=ui.story.registry.data.active
            ui._text(ui.list,("ПТС выдан" if doc.issued else "Нужно оформить ПТС")+" · "+("Нет номера" if doc.plate=="" else str(doc.plate)))
        "Диагностика":
            ui._text(ui.list,"Состояние %d%%"%ui.story.car_condition())
            for slot in ui.story.assembly_slots():
                ui._text(ui.list,slot.name+"  ·  "+("нет детали" if slot.current.is_empty() else str(slot.current.condition)+"%"),21)
        "Внешний вид":
            ui._text(ui.list,"Тюнинг установлен" if ui.story.fleet.tune else "Тюнинг доступен в гаражах ГСК")
        "Продать":
            ui._text(ui.list,("Оценка  "+Metal.amount(ui.story.trade.price(ui.story,target) if ui.story.business.first_sale else 2500)) if ui.story.trade.sellable(ui.story) else "Собери 11 исправных деталей для продажи")
    if ui.arrivals.entries.has(target) and ui.story.chassis.global_position.distance_to(ui._arrival_point(target))<5.5:ui._button(ui.list,"Войти",ui._visit.bind(target),true)
    else:ui._button(ui.list,"Проложить маршрут",ui._route.bind(target),true)
    ui._button(ui.list,"К машине",ui.go.bind("vehicle"))

