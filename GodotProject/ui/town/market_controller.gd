extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.


static func run_market(ui) -> void:
    if ui.story.location=="yard" and not ui.story.car_at_delivery("Рынок"):
        ui._delivery("Рынок")
        return
    ui.market_return = ui.page
    ui.go("market")

static func run_stall(ui, index: int) -> void:
    if index==5:
        if not ui.story.registry.special(ui.story):
            ui._notice("Лавка откроется после улучшения рынка до 2 уровня")
            return
        ui.go("special")
        return
    ui.story.market_stall = index
    ui._trade_mode(false)

static func run_trade_mode(ui, sell: bool) -> void:
    ui.purchase.clear()
    ui.selling = sell
    ui.story.trade_feedback = ""
    ui._render()

static func run_trade(ui, key: String, price: int) -> void:
    var offset = ui.sheet.scroll_vertical
    ui.purchase.clear()
    if ui.selling:ui.story.sell_part(key,price)
    elif ui.story.buy_part(key,price) and ui.story.market_stall==0:
        ui.purchase=ui.story.items.back().duplicate()
    ui._render()
    ui.sheet.set_deferred("scroll_vertical",offset)

static func run_delivery(ui, target:String) -> void:
    if not ui.story.trade.ready(ui.story):
        ui._notice("Сначала собери машину на свалке.")
        return
    var warned=ui.page=="heat"
    ui._route(target)
    if ui.destination!=target:return
    if warned:ui._drive()
    else:ui._request_drive()

static func run_parts_market(ui) -> void:
    if not ui.story.car_at_delivery("Рынок"):
        ui._delivery("Рынок")
        return
    if ui.page!="market":ui._market()
    ui._stall(0)

static func run_basket(ui, offer: Dictionary) -> void:
    ui.story.trade_feedback=ui.story.career.buy_all(ui.story,offer)
    ui._render()

static func run_keep_shopping(ui) -> void:
    var offset=ui.sheet.scroll_vertical
    ui.purchase.clear()
    ui._render()
    ui.sheet.set_deferred("scroll_vertical",offset)

static func run_purchased_part(ui) -> void:
    var part=ui.purchase.duplicate()
    if ui.story.stage==0 or ui.story.business.needs_shell:
        ui._notice("Сначала выбери кузов на свалке")
        return
    var slots:Array=ui.story.assembly_slots()
    var index=-1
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
        ui._notice("Такая деталь уже установлена и не хуже купленной" if ui.story.COMPLETE.has(part.id) else "Деталь не подходит к этой машине")
        return
    ui.go("garage")
    ui.selected_slot=index
    ui._render()
    var use=ui._button(ui.list,"Установить · "+part.name,ui._fit.bind(part.id,slots[index].slot,part.uid),true)
    ui.list.move_child(use,1)

