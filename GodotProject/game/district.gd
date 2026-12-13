extends RefCounted
const BEDS = [0,2,4,8,12,20]
const ROLES = ["Разборщик","Сборщик","Механик","Водитель","Продавец","Закупщик","Управляющий"]
const PEOPLE = ["Семён","Катя","Борис","Роман","Лера","Максим","Дарья"]
const SUMMARY = ["разбирает кузов","ставит деталь со склада","ремонтирует детали на 5%","везёт металл на завод","продаёт лишний металл","покупает 3 кузова за 450 ₽","приносит 100 ₽ за смену"]
var state := {"fuel":100.0,"loan":0,"hostel":0,"workers":[],"cargo":0,"shipped":0,"shelf":[],"home":false,"shift":0.0,"payroll":0,"shifts":{}}

func restore(data: Dictionary) -> void:
    for key in state:
        if data.has(key):state[key] = data[key]

func tick(story,delta: float) -> void:
    if story.save_blocked or state.workers.is_empty():return
    state.shift += delta*story.economy.speed
    if state.shift<60:return
    state.shift -= 60
    var wage: int = state.workers.size()*12
    if story.player.rubles<wage:return
    story.player.rubles -= wage
    state.payroll += wage
    var amount := 0
    for role in state.workers:
        var key := str(int(role))
        state.shifts[key] = int(state.shifts.get(key,0))+1
        var skill := mini(4,int(state.shifts[key])/10)
        match int(role):
            0:amount += story.business.dismantle()
            1:
                if story.location=="yard" and not story.business.needs_shell:
                    for part in story.assembly_slots():
                        if part.current.is_empty() and part.actionable:
                            story.fit_from_inventory(part.id,part.slot)
                            break
            2:
                for part in story.installed:part.condition = mini(100,int(part.condition)+5+skill)
            3:
                state.cargo += story.business.scrap
                story.business.scrap = 0
            4:
                amount += story.business.scrap*story.business.SCRAP_VALUE
                story.business.scrap = 0
            5:
                if story.business.stock==0 and story.player.rubles>=450:
                    story.business.stock += 3
                    amount -= 450
            6:amount += 100+skill*10
    story.player.rubles += amount
    story.economy.record("sell" if amount>=wage else "buy",{"name":"Смена с учётом зарплаты"},amount-wage)
    story.business_changed.emit()
    story._save()

func dispatch(story) -> void:
    if state.cargo<=0 or story.save_blocked or story.location=="title":return
    var money := int(state.cargo)*145
    state.shipped += state.cargo
    state.cargo = 0
    story.player.rubles += money
    story.economy.record("sell",{"name":"Отправка металла поездом"},money)
    story.sound_requested.emit("sell")
    story._save()

func offers(story,site: String) -> Array:
    var b = story.business
    var rows := []
    match site:
        "Хостел":
            var level := int(state.hostel)
            if level<5:rows.append(["beds","Мест в хостеле · %d → %d" % [BEDS[level],BEDS[level+1]],-800*(level+1)])
        "Банк":
            if state.loan>0:rows.append(["repay","Погасить кредит",-int(state.loan)])
            else:rows.append(["loan","Кредит · вернуть 2 200 ₽",2000])
        "АЗС":
            if state.fuel<99.99:rows.append(["fuel","Полный бак",-ceili(100-state.fuel)])
        "Центр занятости":
            if state.workers.size()<BEDS[int(state.hostel)]:
                for i in ROLES.size():
                    if not state.workers.has(i):rows.append(["job"+str(i),PEOPLE[i]+" · "+ROLES[i],-650])
        "Прокат":
            if not b.needs_shell and story.stage>0:rows.append(["tow","Эвакуатор во двор",-120])
            if b.first_sale and b.level>0:
                if b.level<5:rows.append(["build","Стройтехника · свалка ур. %d" % (b.level+1),-b.PRICES[b.level]])
                rows.append(["haul","Доставить 3 кузова",-450])
        "Переработка":
            if b.scrap>0:rows.append(["ship","Сдать на поезд · %d шт." % b.scrap,0])
            for item in story.items:
                if item.id=="metal":
                    rows.append(["metal","Переработать лом со склада",0])
                    break
        "Гаражи":
            if story.trade.ready(story) and not story.fleet.tune:rows.append(["tune","Тюнинг · мощность +12%",-450])
        "Дом игрока":
            if not state.home:rows.append(["home","Купить дом",-8000])
        "Склад":
            if b.level>0:
                if b.stock>0:rows.append(["store","На хранение · 1 кузов",0])
                if not state.shelf.is_empty():rows.append(["fetch","Забрать кузов",0])
        "Шиномонтаж","Автосервис":
            if story.trade.near(story,site):
                var damage := 0
                for part in story.installed:
                    if (part.id=="wheel")==(site=="Шиномонтаж"):damage += 100-int(part.condition)
                if damage>0:rows.append(["repair","Восстановить "+("колёса" if site=="Шиномонтаж" else "агрегаты"),-damage])
    return rows

func act(story,site: String,row: Array) -> String:
    if story.save_blocked or not offers(story,site).has(row):return "Условия изменились"
    if story.player.rubles+row[2]<0:return "Не хватает рублей"
    var before: Dictionary = story.capture().duplicate(true)
    var b = story.business
    var id: String = row[0]
    match id:
        "beds":state.hostel += 1
        "loan":state.loan = 2200
        "repay":state.loan = 0
        "fuel":state.fuel = 100.0
        "tow":
            story.chassis.reset_car()
            story.player.hide()
        "haul":b.stock += 3
        "build":b.level += 1
        "ship":
            state.cargo += b.scrap
            b.scrap = 0
        "metal":
            for item in story.items:
                if item.id=="metal":
                    story.items.erase(item)
                    state.cargo += 1
                    break
        "home":state.home = true
        "tune":story.fleet.tune = true
        "store":
            b.stock -= 1
            state.shelf.append(1)
        "fetch":
            b.stock += 1
            state.shelf.pop_back()
        "repair":
            for part in story.installed:
                if (part.id=="wheel")==(site=="Шиномонтаж"):part.condition = 100
        _:state.workers.append(int(id.substr(3)))
    story.player.rubles += row[2]
    story.economy.record("sell" if row[2]>0 else "buy",{"name":row[1]},row[2])
    if not story._save():
        restore(before.district)
        story.fleet.restore(before.fleet)
        story.installed = before.installed
        story.items = before.items
        story.chassis.restore(before.car)
        b.restore(before.business)
        story.player.rubles = before.stats.rubles
        story.economy.restore(before.economy)
        return story.save_status
    story.sound_requested.emit("fit" if row[2]==0 else "buy")
    return "Готово · "+str(row[1])

func describe(story,site: String) -> String:
    match site:
        "Хостел":
            var names := PackedStringArray()
            for role in state.workers:names.append(PEOPLE[int(role)]+" · "+ROLES[int(role)])
            return "Уровень %d / 5 · заселено %d из %d. Нанимай людей в центре занятости.\n" % [state.hostel,state.workers.size(),BEDS[int(state.hostel)]]+"\n".join(names)
        "Центр занятости":
            var lines := PackedStringArray(["Занято %d из %d мест. Нужен хостел. Смена — 6 игровых часов, зарплата 12 ₽ каждому. При нехватке денег работа встанет." % [state.workers.size(),BEDS[int(state.hostel)]]])
            for i in ROLES.size():
                var shifts := int(state.shifts.get(str(i),0))
                var name: String = (PEOPLE[i]+" · "+str(shifts)+" смен · ") if state.workers.has(i) else ""
                lines.append(name+ROLES[i]+" · "+SUMMARY[i])
            return "\n".join(lines)
        "Прокат":return "Грузовой парк · эвакуация, стройка и поставки. Для стройки нужен выкупленный участок."
        "Дом игрока":return "Мой дом · собрано моделей %d из 12" % story.fleet.counts.size() if state.home else "Личная недвижимость"
        "Склад":return "Запас кузовов · %d. На разборке · %d. Для хранения нужен выкупленный участок." % [state.shelf.size(),story.business.stock]
        "Переработка":return "Логистический центр · металл на поезд\nК отправке %d · доставлено %d\nСледующий рейс оплатит по 145 ₽ за партию." % [state.cargo,state.shipped]
        "Банк":return "Задолженность · %d ₽" % state.loan
        "АЗС":return "Бак · %d%%. При пустом баке включается резервный медленный ход." % state.fuel
        "Гаражи":return "Спортивная настройка установлена" if story.fleet.tune else "Для тюнинга нужна машина на ходу."
    return ""
