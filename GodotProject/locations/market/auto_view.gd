extends RefCounted
const Trade = preload("res://game/auto_trade.gd")

static func show_site(ui) -> void:
    var story = ui.story
    var trade = story.trade
    var id: String = ui.site_id
    ui._head("‹ Город","town")
    var panel: PanelContainer = ui._panel(Rect2(12,420,616,422))
    panel.set_meta("anchor",1.0)
    ui.sheet = ui.TouchScroll.new()
    panel.add_child(ui.sheet)
    ui.sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    ui.list = VBoxContainer.new()
    ui.list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ui.list.add_theme_constant_override("separation",10)
    ui.sheet.add_child(ui.list)
    ui._text(ui.list,id,30).modulate = Color("#ffcd68")
    if not ui.result.is_empty():ui._text(ui.list,ui.result,22)
    if id==Trade.PRIVATE:
        ui._button(ui.list,"Контейнеры · клуб ГСК",ui.go.bind("club"),true)
    if id==Trade.HOUSE:
        if story.business.first_sale:
            ui._text(ui.list,"«Нашу с дедом машину я теперь сразу узнаю. Спасибо, что привёз!»",24)
        elif trade.ready(story):
            ui._text(ui.list,"«У нас с дедом такая была. Давно на неё коплю». Договорились на 2 500 ₽. Бабушка по ошибке передаёт 25 000 ₽.",22)
            ui._button(ui.list,"Вернуть лишнее · получить 2 500 ₽",ui._sell.bind(true),true)
            ui._button(ui.list,"Оставить 25 000 ₽",ui._sell.bind(false))
        else:
            ui._text(ui.list,"Бабушка ищет старую «копейку» на ходу.",24)
            ui._button(ui.list,"К машине",ui._open_garage)
        return
    if not story.business.first_sale:
        ui._text(ui.list,"Первая покупательница ждёт тебя дома. После сделки откроются предприятия.",23)
        ui._button(ui.list,"К дому бабушки",ui._visit.bind(Trade.HOUSE),true)
        return
    if id in [Trade.PRIVATE,Trade.DEALER]:
        var wait: int = trade.wait_days(story.economy.day()) if id==Trade.PRIVATE else 0
        if id==Trade.PRIVATE:ui._text(ui.list,"Частники · одна сделка раз в три дня. Покупают на 22% дороже, продают на 30% дешевле.",20)
        if wait>0:
            ui._text(ui.list,"Следующая встреча · день %d" % (story.economy.day()+wait),23)
            ui._button(ui.list,"На авторынок",ui._visit.bind(Trade.DEALER))
        elif story.business.needs_shell:
            ui._text(ui.list,"Классика · с пробегом · состояние %d%%" % trade.quality(story),22)
            _offer(ui,id,"buy","Купить машину")
            if id==Trade.DEALER:ui._button(ui.list,"Предложения в гаражах",ui._visit.bind(Trade.PRIVATE))
            ui._button(ui.list,"Взять кузов на свалке",ui.go.bind("garage"))
        elif trade.ready(story):
            ui._text(ui.list,"Классика · %d%% · %d из %d деталей" % [story.car_condition(),story.installed_total(),story.total_slots()],22)
            _offer(ui,id,"sell","Продать машину")
            if id==Trade.DEALER:
                var days: int = trade.wait_days(story.economy.day())
                var offer := "Гаражи · %d ₽" % trade.price(story,Trade.PRIVATE) if days==0 else "Гаражи · через %d дн." % days
                ui._button(ui.list,offer,ui._visit.bind(Trade.PRIVATE))
            ui._text(ui.list,"Подготовка повышает оценку. Подъедь к зданию и выйди из машины.",20)
            for shop in Trade.PREP:
                var detail := "готово" if trade.prepared.has(shop) else "+%d ₽" % Trade.PREP[shop][1]
                ui._button(ui.list,shop+" · "+detail,ui._visit.bind(shop))
        else:
            ui._text(ui.list,story.drive_issue(),22)
            ui._button(ui.list,"К сборке",ui._open_garage)
    elif Trade.PREP.has(id):
        var service: Array = Trade.PREP[id]
        if trade.prepared.has(id):
            ui._text(ui.list,"%s выполнена · к цене +%d ₽" % [service[2],service[1]],22)
        elif not trade.ready(story):
            ui._text(ui.list,"Для подготовки нужна машина на ходу.",22)
        elif trade.near(story,id):
            ui._text(ui.list,"Прибавка к цене на авторынке +%d ₽" % service[1],22)
            _offer(ui,id,"prepare",service[2])
        else:
            ui._text(ui.list,"Подъедь к зданию на 11 м или ближе и выйди. %s за %d ₽ добавит %d ₽ к оценке." % [service[2],service[0],service[1]],22)
            ui._button(ui.list,"За руль",ui._drive,true)
        ui._button(ui.list,"На авторынок",ui._visit.bind(Trade.DEALER))
    ownership(ui,id)

static func ownership(ui,id: String) -> void:
    var trade = ui.story.trade
    if not ui.story.business.first_sale:return
    if id=="Рынок" and trade.owned.has(id):ui._text(ui.list,"Рынок",23)
    if trade.owned.has(id):
        if trade.staff.has(id):
            ui._text(ui.list,"Сотрудник работает · +%d ₽ за 6 игровых часов" % roundi(Trade.COST[id]*.0125),22)
        else:_offer(ui,id,"hire","Нанять сотрудника")
    elif id==Trade.DEALER and not trade.missing(ui.story).is_empty():
        ui._text(ui.list,"Для выкупа ещё нужны предприятия — "+", ".join(trade.missing(ui.story)),21)
    else:_offer(ui,id,"acquire","Выкупить · "+id)

static func _offer(ui,id: String,action: String,caption: String) -> void:
    var amount: int = ui.story.trade.quote(ui.story,id,action)
    var button: Button = ui._button(ui.list,caption+" · %d ₽" % absi(amount),ui._deal.bind(id,action,amount),action in ["buy","sell","prepare"])
    button.add_theme_font_size_override("font_size",22)
    button.name = action
