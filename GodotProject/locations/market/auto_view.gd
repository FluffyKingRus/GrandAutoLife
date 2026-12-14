extends RefCounted
const Trade = preload("res://game/auto_trade.gd")

static func show_site(ui) -> void:
    var story = ui.story
    var trade = story.trade
    var id: String = ui.site_id
    if ui.page=="bay":ui._head("‹ Ехать","",ui._leave_bay)
    else:ui._head("‹ Город","town")
    var panel: PanelContainer = ui._panel(Rect2(12,420,616,422))
    panel.set_meta("anchor",1.0)
    ui.sheet = ui.TouchScroll.new()
    panel.add_child(ui.sheet)
    ui.sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    ui.list = VBoxContainer.new()
    ui.list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ui.list.add_theme_constant_override("separation",10)
    ui.sheet.add_child(ui.list)
    ui._text(ui.list,ui.site_title(id),30).modulate = Color("#ffcd68")
    if not ui.result.is_empty():ui._text(ui.list,ui.result,22)
    if id in ["Тюрьма","МРЭО","Штрафстоянка","Мои гаражи"]:
        ui.Park.show(ui)
        return
    if ui.page=="bay":
        _services(ui,id)
        return
    if id==Trade.PRIVATE:
        ui._button(ui.list,"Контейнеры · клуб ГСК",ui.go.bind("club"),true)
    if not id in [Trade.HOUSE,Trade.DEALER]:
        _district(ui,id)
        if id=="Дом игрока" and story.district.state.home:ui._button(ui.list,"Моя коллекция",ui.go.bind("collection"))
        if not Trade.COST.has(id):return
    if id==Trade.HOUSE:
        if story.business.first_sale:
            ui._text(ui.list,"«Нашу с дедом машину я теперь сразу узнаю. Спасибо, что привёз!»",24)
        elif trade.sellable(story):
            ui._text(ui.list,"«У нас с дедом такая была. Давно на неё коплю». Договорились на 2 500 ₽. Бабушка по ошибке передаёт 25 000 ₽.",22)
            ui._button(ui.list,"Вернуть лишнее · получить 2 500 ₽",ui._sell.bind(true),true)
            ui._button(ui.list,"Оставить 25 000 ₽",ui._sell.bind(false))
        else:
            ui._text(ui.list,"Покупателю нужны 11 исправных деталей. Двери и радиатор ищи на рынке.",24)
            ui._button(ui.list,"К машине",ui._open_garage)
        return
    if not story.business.first_sale and not Trade.PREP.has(id):
        ui._text(ui.list,"Первая покупательница ждёт тебя дома. После сделки хозяин предложит выкупить свалку.",23)
        ui._button(ui.list,"К дому бабушки",ui._visit.bind(Trade.HOUSE),true)
        return
    if id in [Trade.PRIVATE,Trade.DEALER]:
        var wait: int = trade.wait_days(story.economy.day(),story) if id==Trade.PRIVATE else 0
        if id==Trade.PRIVATE:ui._text(ui.list,"Частники · одна сделка за встречу. Покупают на 22% дороже, продают на 30% дешевле.",20)
        if wait>0:
            ui._text(ui.list,"Следующая встреча · день %d" % (story.economy.day()+wait),23)
            ui._button(ui.list,"В автосалон",ui._visit.bind(Trade.DEALER))
        elif story.business.needs_shell:
            ui._text(ui.list,"%s · с пробегом · состояние %d%%" % [story.Fleet.NAMES[trade.offer(story,id)],trade.quality(story)],22)
            _offer(ui,id,"buy","Купить машину")
            if id==Trade.DEALER:ui._button(ui.list,"Предложения в гаражах",ui._visit.bind(Trade.PRIVATE))
            ui._button(ui.list,"Взять кузов на свалке",ui.go.bind("garage"))
        elif trade.sellable(story):
            ui._text(ui.list,"%s · %d%% · %d из %d деталей" % [story.Fleet.NAMES[story.fleet.model],story.car_condition(),story.installed_total(),story.total_slots()],22)
            if id==Trade.DEALER and story.registry.data.active.plate=="":
                ui._button(ui.list,"Сначала на учёт · МРЭО",ui.go.bind("registry"),true)
            else:
                if story.registry.data.active.plate!="":
                    ui._button(ui.list,"Номер · "+("оставить себе" if story.registry.data.keep else "отдать с машиной"),ui._registry.bind("keep"))
                _offer(ui,id,"sell","Продать машину")
            if id==Trade.DEALER:
                var days: int = trade.wait_days(story.economy.day(),story)
                var offer := "Гаражи · %d ₽" % trade.price(story,Trade.PRIVATE) if days==0 else "Гаражи · через %d дн." % days
                ui._button(ui.list,offer,ui._visit.bind(Trade.PRIVATE))
            ui._text(ui.list,"Подготовка повышает оценку. Остановись в боксе на секунду.",20)
            for shop in Trade.PREP:
                var detail := "готово" if trade.prepared.has(shop) else "+%d ₽" % Trade.PREP[shop][1]
                ui._button(ui.list,shop+" · "+detail,ui._visit.bind(shop))
        else:
            ui._text(ui.list,"Нужны все 11 исправных деталей. Двери и радиатор продают на рынке.",22)
            ui._button(ui.list,"К сборке",ui._open_garage)
    elif Trade.PREP.has(id):
        var service: Array = Trade.PREP[id]
        if trade.prepared.has(id):
            ui._text(ui.list,"%s выполнена · к цене +%d ₽" % [service[2],service[1]],22)
        elif not trade.ready(story):
            ui._text(ui.list,"Для подготовки нужна машина на ходу.",22)
        elif trade.near(story,id):
            ui._text(ui.list,"Прибавка к цене в автосалоне +%d ₽" % service[1],22)
            _offer(ui,id,"prepare",service[2])
        else:
            ui._text(ui.list,"Заедь в бокс и остановись. %s за %d ₽ добавит %d ₽ к оценке." % [service[2],service[0],service[1]],22)
            ui._button(ui.list,"За руль",ui._drive,true)
        ui._button(ui.list,"В автосалон",ui._visit.bind(Trade.DEALER))
    ownership(ui,id)

static func ownership(ui,id: String) -> void:
    var trade = ui.story.trade
    if not ui.story.business.first_sale:return
    if id=="Рынок" and trade.owned.has(id):ui._text(ui.list,"Рынок",23)
    if trade.owned.has(id):
        ui._button(ui.list,"Управлять · %s · ур. %d" % [id,ui.story.firms.level(ui.story,id)],ui._manage.bind(id),true)
    elif not ui.story.firms.unlocked(ui.story):
        ui._text(ui.list,"Выкуп · %d ₽. Нужна свалка ур. 3 и первый сотрудник на ней." % trade.COST[id],21)
    elif id==Trade.DEALER and not trade.missing(ui.story).is_empty():
        ui._text(ui.list,"Для выкупа ещё нужны предприятия — "+", ".join(trade.missing(ui.story)),21)
    else:_offer(ui,id,"acquire","Выкупить · "+id)

static func _offer(ui,id: String,action: String,caption: String) -> void:
    var amount: int = ui.story.trade.quote(ui.story,id,action)
    var button: Button = ui._button(ui.list,caption+" · %d ₽" % absi(amount),ui._deal.bind(id,action,amount),action in ["buy","sell","prepare"])
    button.add_theme_font_size_override("font_size",22)
    button.name = action

static func _district(ui,id: String) -> void:
    var area = ui.story.district
    var detail: String = area.describe(ui.story,id)
    if detail!="":ui._text(ui.list,detail,21)
    if id in ["Центр занятости","Прокат"]:
        for company in ui.story.firms.JOBS:
            if ui.story.firms.owned(ui.story,company):
                ui._button(ui.list,company+" · ур. %d" % ui.story.firms.level(ui.story,company),ui._manage.bind(company))
        if id=="Центр занятости":ui._button(ui.list,"Хостел",ui._visit.bind("Хостел"))
    for row in area.offers(ui.story,id):
        var caption: String = row[1]+(" · %d ₽" % abs(int(row[2])) if row[2]!=0 else "")
        ui._button(ui.list,caption,ui._district_action.bind(row))

static func _services(ui,id: String) -> void:
    var stage: PanelContainer = ui._panel(Rect2(18,112,604,290))
    stage.set_meta("anchor",.54)
    ui.car_preview = ui.Yard.car(ui.frame,ui.story,Rect2(40,123,560,260))
    ui.car_preview.set_meta("anchor",.54)
    _district(ui,id)
    var service: Array = Trade.PREP[id]
    if ui.story.trade.prepared.has(id):ui._text(ui.list,"Готово · к оценке +%d ₽" % service[1],23)
    elif ui.story.trade.ready(ui.story):_offer(ui,id,"prepare",service[2])
    ui._button(ui.list,"Продолжить поездку",ui._leave_bay,true)
