extends RefCounted

static func show(ui) -> void:
    var s = ui.story
    var id: String = ui.company
    var firms = s.firms
    var entry: Dictionary = firms.site(id)
    var level: int = firms.level(s,id)
    var team: Array = firms.staff(id)
    ui._head("‹ Бизнес","business")
    ui._card(Rect2(14,101,612,733),"%s  ·  ур. %d / 5" % [id,level])
    ui.sheet.get_parent().set_meta("stretch",733)
    var list = ui.list
    if ui.result!="":ui._text(list,ui.result,21).modulate=Color("#ffcf66")
    var status: Label = ui._text(list,"",22)
    var update := func():
        if entry.remaining>0:
            status.text="Строительство · осталось %d с" % ceili(entry.remaining)
        else:
            status.text="Сегодня   +%d ₽   −%d ₽   ·   итог %+d ₽\nВ очереди %d / %d   ·   ушли %d" % [entry.income,entry.cost,entry.income-entry.cost,entry.queue,level+1,entry.lost]
    update.call()
    var timer := Timer.new()
    status.add_child(timer)
    timer.wait_time=.5
    timer.timeout.connect(func():
        if not is_instance_valid(status):return
        if firms.level(s,id)!=level:ui._render()
        else:update.call())
    timer.start()
    if entry.remaining<=0:
        ui._button(list,firms.JOBS[id]+" · +%d ₽" % firms.rate(s,id),ui._operate.bind("serve"),true)
    if level<5 and entry.remaining<=0:
        var bill: Array = firms.estimate(s,id)
        var price: int = bill[0]+bill[1]+bill[2]
        ui._text(list,"Уровень %d   ·   очередь +1   ·   к заказу +16 ₽" % (level+1),22)
        ui._text(list,"Материалы %d ₽ · техника %d ₽ · работа %d ₽" % bill,19)
        ui._button(list,"Заказать стройку · %d ₽ · %d с" % [price,level*20],ui._operate.bind("build","","",price))
    ui._text(list,"Штат %d / %d   ·   Хостел %d / %d" % [team.size(),maxi(0,level-2),firms.workers.size()-int(not firms.staff("Свалка").is_empty()),firms.beds(s)],24).modulate=Color("#ffce64")
    if id=="Свалка":ui._text(list,"У первого разборщика есть служебная комната. Остальным нужен хостел.",20)
    if level<3:ui._text(list,"Найм с уровня 3. На уровнях 3, 4 и 5 доступно одно, два и три рабочих места.",21)
    elif not firms.housing(s,id) and team.size()<level-2:
        ui._button(list,"Нужны места · Хостел",ui._visit.bind("Хостел"))
    for w in team:
        ui._text(list,"%s · %s · ур. %d · %d ₽/день" % [w.name,"Управляющий" if w.manager else firms.ROLES[firms.JOBS.keys().find(id)],w.skill,w.wage],22)
        ui._text(list,"Смен %d · заказов за смену %d" % [w.xp,1+int(w.skill>=3)+int(w.manager)+int(w.wage>220)],20)
        if w.skill<5:ui._button(list,"Обучить · 300 ₽",ui._operate.bind("train",w.name))
        ui._button(list,"Повысить зарплату на 40 ₽",ui._operate.bind("raise",w.name))
        if level==5 and not w.manager:ui._button(list,"Назначить управляющим",ui._operate.bind("promote",w.name))
        for dest in firms.JOBS:
            if dest!=id and firms.can_staff(s,dest,true):
                ui._button(list,"Перевести · "+dest,ui._operate.bind("transfer",w.name,dest))
        ui._button(list,"Уволить · "+w.name,ui._operate.bind("fire",w.name))
    if firms.can_staff(s,id):
        ui._text(list,"Центр занятости · день %d" % s.economy.day(),24)
        ui._text(list,"Четыре смены в день. Если денег на зарплату мало, сотрудник пропустит смену.",20)
        for c in firms.candidates(s):
            ui._text(list,"%s · %d г. · ур. %d · %d ₽/день" % [c.name,c.age,c.skill,c.wage],21)
            ui._button(list,"Нанять · %d ₽" % c.price,ui._operate.bind("hire",c.name,"",c.price),true)

static func daily(ui) -> void:
    var s = ui.story
    var c = s.career
    c.daily(s)
    ui._head("‹ Задания","tasks")
    ui._card(Rect2(14,101,612,733),"День %d  ·  задания" % c.data.day)
    ui.sheet.get_parent().set_meta("stretch",733)
    ui._text(ui.list,"+10 репутации за каждое. За все три — ещё 3 V.",21)
    for id in c.data.tasks:
        var spec: Array = c.GOALS[id]
        var done := int(c.data.progress.get(id,0))
        var reward := "%d ₽" % spec[2] if spec[2] else ("%d V" % spec[4] if spec[4] else "%d реп." % spec[3])
        ui._text(ui.list,"%s · %d / %d" % [spec[0],done,spec[1]],22)
        ui.list.add_child(ui.hud._progress(done,spec[1]))
        var button: Button = ui._button(ui.list,"Получено" if id in c.data.claimed else "Получить · "+reward,ui._daily_claim.bind(id),true)
        button.disabled = done<spec[1] or id in c.data.claimed
    ui._text(ui.list,"Репутация · %d" % s.reputation,27)
    for i in c.RANKS.size():
        var line: Label = ui._text(ui.list,"%d · %s — %s" % [c.LIMIT[i],c.RANKS[i],c.BONUS[i]],21)
        if c.rank(s)>=i:line.modulate=Color("#69edba")
    ui._text(ui.list,"Достижения бизнеса",24)
    for name in c.data.badges:ui._text(ui.list,"%s · +%d" % [name,c.data.badges[name]],21)

static func complete(ui) -> void:
    var s = ui.story
    ui._head("‹ Авто","garage")
    var name: String = s.Fleet.NAMES[s.fleet.model]
    var title: Label = ui._text(ui._panel(Rect2(20,103,600,74)),name+"  ·  11 / 11",30)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.modulate = Color("#ffcf66")
    var host := Control.new()
    host.position=Vector2(40,190)
    host.set_meta("anchor",.28)
    ui.frame.add_child(host)
    s.Fleet.preview(host,s.fleet.model,s,true)
    ui._card(Rect2(14,460,612,375),"Машина собрана!")
    ui.sheet.get_parent().set_meta("anchor",1.0)
    var quote: int = s.trade.price(s,s.trade.DEALER) if s.business.first_sale else 2500
    ui._text(ui.list,"Состояние %d%%  ·  %d кг  ·  оценка %d ₽" % [s.car_condition(),s.Fleet.MASS[s.fleet.model],quote],21)
    if ui.result!="":ui._text(ui.list,ui.result,21)
    if s.first_trip()!="":
        ui._button(ui.list,s.quest_title(),ui._first_trip,true)
        ui._button(ui.list,"Обкатать",ui._request_drive)
        return
    ui._button(ui.list,"Обкатать",ui._request_drive,true)
    ui._button(ui.list,"Подготовить · автомойка",ui._visit.bind("Автомойка"))
    ui._button(ui.list,"Продать",ui._visit.bind("Автосалон"))
