extends RefCounted
const Trade = preload("res://game/auto_trade.gd")

static func show_site(ui) -> void:
    var story = ui.story
    var trade = story.trade
    var id: String = ui.site_id
    if Trade.PREP.has(id):
        ui.Showcase.service(ui,id)
        return
    ui.Showcase.title(ui,ui.site_title(id),ui.go.bind("town"))
    ui.Showcase.body(ui)
    var head=ui._text(ui.list,"Услуги и управление" if Trade.COST.has(id) else ui.site_title(id),25)
    head.modulate=ui.Metal.AMBER
    head.add_theme_font_override("font",ui.Metal.BOLD)
    if not ui.result.is_empty():ui._text(ui.list,ui.result,22)
    if id=="Покрасочная":
        preload("res://ui/town/paint_view.gd").show(ui)
        return
    if ui.arrivals.entries.has(id) and trade.ready(story) and story.chassis.global_position.distance_to(ui._arrival_point(id))>5.5 and id!="Переработка":
        ui._button(ui.list,"Проложить маршрут",ui._route.bind(id),true)
    if id in ["Тюрьма","МРЭО","Штрафстоянка","Мои гаражи"]:
        ui.Park.show(ui)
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
        elif trade.sellable(story) and story.first_trip()==Trade.HOUSE and story.first_buyer_near() and not story.is_driving():
            ui._text(ui.list,"«У нас с дедом такая была. Давно на неё коплю». Договорились на 2 500 ₽. Бабушка по ошибке передаёт 25 000 ₽.",22)
            ui._button(ui.list,"Вернуть лишнее · получить 2 500 ₽",ui._sell.bind(true),true)
            ui._button(ui.list,"Оставить 25 000 ₽",ui._sell.bind(false))
        elif story.first_trip()==Trade.HOUSE:
            ui._text(ui.list,"Привези автомобиль к дому. Покупательница осмотрит его на месте.",24)
            ui._button(ui.list,"Проложить маршрут к дому",ui._first_trip,true)
        else:
            ui._text(ui.list,"Пока нет договорённости о продаже. Выполни текущую цель.",24)
        return
    if not story.business.first_sale and id in [Trade.DEALER,Trade.PRIVATE]:
        if id==Trade.DEALER and story.first_trip()==Trade.HOUSE:
            ui._text(ui.list,"На твою машину уже есть покупательница. Она живёт неподалёку — съезди к ней домой.",23)
        else:
            ui._text(ui.list,"Сначала выполни задание: "+story.quest_title(),23)
        if trade.ready(story):ui._button(ui.list,"К машине",ui._request_drive,true)
        return
    if id in [Trade.PRIVATE,Trade.DEALER]:
        var wait: int = trade.wait_days(story.economy.day(),story) if id==Trade.PRIVATE else 0
        if id==Trade.PRIVATE:ui._text(ui.list,"Частники · одна сделка за встречу. Покупают на 22% дороже, продают на 30% дешевле.",20)
        if wait>0:
            ui._text(ui.list,"Следующая встреча · день %d" % (story.economy.day()+wait),23)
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
    ownership(ui,id)

static func ownership(ui,id: String) -> void:
    var s=ui.story
    var trade=s.trade
    if not trade.COST.has(id):return
    if trade.owned.has(id):
        ui._button(ui.list,"Управлять · %s · ур. %d"%[id,s.firms.level(s,id)],ui._manage.bind(id),true)
        return
    var card:=PanelContainer.new()
    ui.list.add_child(card)
    var box:=VBoxContainer.new()
    card.add_child(box)
    box.add_theme_constant_override("separation",4)
    var cost:int=trade.COST[id]
    var heading=ui._text(box,"Выкуп предприятия    ·    "+ui.Metal.amount(cost),23)
    heading.add_theme_font_override("font",ui.Metal.BOLD)
    heading.modulate=ui.Metal.AMBER
    if not s.business.first_sale:
        ui._text(box,"Выкуп предприятия откроется после завершения обучения.",20)
        return
    var missing:=maxi(0,cost-int(ui.player.rubles))
    for step in [[s.business.level>=3,"Свалка · уровень 3","Улучшить свалку до ур. 3"],[s.firms.first_hire,"Первый сотрудник нанят","Нанять сотрудника на свалку"],[missing==0,"Денег достаточно","Накопить ещё "+ui.Metal.amount(missing)]]:
        var label=ui._text(box,("✓  "+step[1]) if step[0] else ("›  "+step[2]),20)
        if step[0]:label.modulate=Color("#a3e48d")
    if not s.firms.unlocked(s):
        ui._button(box,"К свалке",ui.go.bind("business") if s.business.level==0 else ui._manage.bind("Свалка"))
    elif id==Trade.DEALER and not trade.missing(s).is_empty():
        ui._text(box,"Сначала выкупи предприятия · "+", ".join(trade.missing(s)),20)
        ui._button(box,"К предприятиям",ui.go.bind("business"))
    elif not missing:
        _offer(ui,id,"acquire","Выкупить")

static func _offer(ui,id: String,action: String,caption: String) -> void:
    var amount: int = ui.story.trade.quote(ui.story,id,action)
    var button: Button = ui._button(ui.list,caption+" · %d ₽" % absi(amount),ui._deal.bind(id,action,amount),action in ["buy","sell","prepare","acquire"])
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
    if id=="Переработка":
        _metal_intake(ui)
        return
    for row in area.offers(ui.story,id):
        var caption: String = row[1]+(" · %d ₽" % abs(int(row[2])) if row[2]!=0 else "")
        ui._button(ui.list,caption,ui._district_action.bind(row))

static func _metal_intake(ui) -> void:
    var s=ui.story
    var q:Dictionary=s.district.metal_quote(s)
    var card:=PanelContainer.new()
    ui.list.add_child(card)
    var box:=VBoxContainer.new()
    card.add_child(box)
    box.add_theme_constant_override("separation",8)
    ui._text(box,"Приём металлолома",29).modulate=ui.Metal.AMBER
    ui._text(box,"В рюкзаке · %d ед." % q.items,23)
    ui._text(box,"Запас свалки · %d ед." % q.stock,23)
    ui._text(box,"Всего к сдаче · %d ед." % q.total,25)
    ui._text(box,"Цена за единицу · "+ui.Metal.amount(q.price),22)
    ui._text(box,"К получению · "+ui.Metal.amount(q.payout),29).modulate=Color("#9bec70")
    if q.total>0:
        if s.car_at_delivery("Переработка"):
            for row in s.district.offers(s,"Переработка"):
                if row[0]=="metal_batch":
                    ui._button(box,"Сдать всё · "+ui.Metal.amount(q.payout),ui._district_action.bind(row),true)
        else:ui._button(box,"Привезти на приёмку",ui._delivery.bind("Переработка"),true)
    else:ui._text(box,"Нет металла для сдачи.",21)
    ui._text(ui.list,"Принято к отправке · %d ед." % q.queued,24)
    ui._text(ui.list,"Ожидается выплата · "+ui.Metal.amount(q.pending),26).modulate=ui.Metal.AMBER
    ui._text(ui.list,"Деньги поступят автоматически с ближайшим рейсом поезда. Повторно сдавать принятую партию не нужно.",20)
    ui._text(ui.list,"Отправлено всего · %d ед." % s.district.state.shipped,20)
