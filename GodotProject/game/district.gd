extends RefCounted
const BEDS = [0,2,4,8,12,20]
const ROLES = ["Разборщик","Сборщик","Механик","Водитель","Продавец","Закупщик","Управляющий"]
const PEOPLE = ["Семён","Катя","Борис","Роман","Лера","Максим","Дарья"]
const SUMMARY = ["разбирает кузов","ставит деталь со склада","ремонтирует детали на 5%","везёт металл на завод","продаёт лишний металл","покупает 3 кузова за 450 ₽","приносит 100 ₽ за смену"]
# Product, price per serving, purchase price. These venues are independent of story unlocks.
const FOOD := {
    "Без комплексов":["Коктейль",95,5200],"Заверните меня":["Шаурма",110,3400],
    "Горячий пёс":["Хот-дог",75,2600],"Холодок":["Мороженое",50,1800],
    "У моря":["Обед",140,6200],"Жажда":["Лимонад",40,1600],
    "На районе":["Квас",65,4600],"У Михалыча":["Обед",115,5400],
    "Тесто и точка":["Пицца",130,5900],"Бодрячком":["Кофе",60,2300],
    "После третьей":["Караоке",150,7000]
}
signal food_changed(site: String)
var state := {"orders":{},"food":{},"fuel":100.0,"loan":0,"hostel":0,"workers":[],"cargo":0,"shipped":0,"shelf":[],"home":false,"shift":0.0,"payroll":0,"shifts":{}}

func restore(data: Dictionary) -> void:
    for key in state:
        if data.has(key):state[key] = data[key]

const METAL_PRICE:=145

func metal_count(story) -> int:
    var count:=0
    for item in story.items:
        if item.id=="metal":count+=1
    return count

func metal_quote(story) -> Dictionary:
    var items:=metal_count(story)
    var stock:int=story.business.scrap
    var queued:int=state.cargo
    return {"items":items,"stock":stock,"total":items+stock,"queued":queued,"price":METAL_PRICE,"payout":(items+stock)*METAL_PRICE,"pending":queued*METAL_PRICE}

var paying_cargo:=false

func dispatch(story) -> void:
    if state.cargo<=0 or story.save_blocked or story.location=="title":return
    var money := int(state.cargo)*METAL_PRICE
    var before:=state.duplicate(true)
    var economy:Dictionary=story.economy.snapshot()
    var cash:int=story.player.rubles
    state.shipped += state.cargo
    state.cargo = 0
    story.player.rubles += money
    story.economy.record("sell",{"name":"Отправка металла поездом"},money)
    if not story._save():
        restore(before)
        story.player.rubles=cash
        story.economy.restore(economy)
        return
    paying_cargo=true
    story.sound_requested.emit("sell")
    paying_cargo=false

func offers(story,site: String) -> Array:
    var b = story.business
    var rows := []
    if FOOD.has(site):
        var menu: Array=FOOD[site]
        var shop: Dictionary=state.food.get(site,{})
        if shop.is_empty():
            return [["order",menu[0],-menu[1]],["open","Купить заведение",-menu[2]]]
        if shop.level<5:rows.append(["expand","Улучшить до ур. %d" % (shop.level+1),-400*int(shop.level)])
        if not shop.staff:rows.append(["hire","Нанять продавца", -650])
        rows.append(["stock","Закупить 10 порций",-4*int(menu[1])])
        if shop.stock>0 and shop.queue>0:rows.append(["serve","Обслужить гостя",int(menu[1])])
        if shop.cash>0:rows.append(["collect","Забрать выручку",int(shop.cash)])
        return rows
    match site:
        "Банк":
            if state.loan>0:rows.append(["repay","Погасить кредит",-int(state.loan)])
            else:rows.append(["loan","Кредит · вернуть 2 200 ₽",2000])
        "АЗС":
            if state.fuel<99.99:rows.append(["fuel","Полный бак",-ceili(100-state.fuel)])
        "Прокат":
            if not b.needs_shell and story.stage>0:rows.append(["tow","Эвакуатор во двор",-120])
            if b.first_sale and b.level>0:
                rows.append(["haul","Доставить 3 кузова",-450])
        "Переработка":
            var quote:=metal_quote(story)
            if quote.total>0:rows.append(["metal_batch","Сдать всю партию · %d ед. · %d ₽" % [quote.total,quote.payout],0,quote.items,quote.stock])
        "Гаражи":
            if story.trade.ready(story) and not story.fleet.tune:rows.append(["tune","Тюнинг · мощность +20%" if story.career.rank(story)>=3 else "Тюнинг · мощность +12%",-450])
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
    if row[0]=="metal_batch" and not story.car_at_delivery("Переработка"):return "Привези металл на машине к заводу"
    if story.player.rubles+row[2]<0:return "Не хватает рублей"
    var before: Dictionary = story.capture().duplicate(true)
    var b = story.business
    var id: String = row[0]
    var shop: Dictionary=state.food.get(site,{})
    match id:
        "order":state.orders[site]=int(state.orders.get(site,0))+1
        "open":state.food[site]={"level":1,"stock":10,"queue":1,"staff":false,"cash":0,"elapsed":0.,"sold":0}
        "expand":shop.level+=1
        "hire":shop.staff=true
        "stock":shop.stock+=10
        "collect":shop.cash=0
        "serve":
            shop.queue-=1
            shop.stock-=1
            shop.sold+=1
        "loan":state.loan = 2200
        "repay":state.loan = 0
        "fuel":state.fuel = 100.0
        "tow":
            story.chassis.reset_car()
            story.player.hide()
        "haul":b.stock += 3
        "metal_batch":
            var quote:=metal_quote(story)
            if quote.items!=int(row[3]) or quote.stock!=int(row[4]):return "Количество изменилось. Проверь расчёт."
            story.items=story.items.filter(func(item):return item.id!="metal")
            b.scrap=0
            state.cargo+=quote.total
        "home":state.home = true
        "tune":story.fleet.tune = true
        "store":
            b.stock -= 1
            state.shelf.append(1)
        "fetch":
            b.stock += 1
            state.shelf.pop_back()
        "repair":
            if site=="Автосервис":story.trade.prepared[site]=true
            for part in story.installed:
                if (part.id=="wheel")==(site=="Шиномонтаж"):part.condition = 100
        _:return "Недоступно"
    story.player.rubles += row[2]
    if id!="metal_batch":story.economy.record("sell" if row[2]>0 else "buy",{"name":row[1]},row[2])
    if not story._save():
        story.trade.restore(before.auto_trade)
        restore(before.district)
        story.fleet.restore(before.fleet)
        story.installed = before.installed
        story.items = before.items
        story.chassis.restore(before.car)
        b.restore(before.business)
        story.player.rubles = before.stats.rubles
        story.economy.restore(before.economy)
        return story.save_status
    if id=="repair":story.sound_requested.emit("tyres" if site=="Шиномонтаж" else "service")
    elif id=="metal_batch":story.sound_requested.emit("scrap")
    else:story.sound_requested.emit("fit" if row[2]==0 else ("sell" if row[2]>0 else "buy"))
    if id=="metal_batch":return "Принято %d ед. · к выплате %d ₽ при отправлении поезда." % [int(row[3])+int(row[4]),(int(row[3])+int(row[4]))*METAL_PRICE]
    return "Готово · "+str(row[1])

func food_tick(seconds: float) -> void:
    for id in state.food:
        var shop: Dictionary=state.food[id]
        shop.elapsed+=seconds
        var interval := 33.-4.*int(shop.level)
        if shop.elapsed<interval:continue
        shop.elapsed=fmod(shop.elapsed,interval)
        shop.queue=mini(5,int(shop.queue)+1)
        if shop.staff and shop.stock>0:
            shop.queue-=1
            shop.stock-=1
            shop.sold+=1
            shop.cash+=roundi(FOOD[id][1]*.8)
        food_changed.emit(id)

func describe(story,site: String) -> String:
    if FOOD.has(site):
        var shop: Dictionary=state.food.get(site,{})
        if shop.is_empty():return "Твоих заказов здесь · %d\nПри покупке в запасе 10 порций. Улучшения привлекают гостей быстрее." % int(state.orders.get(site,0))
        return "Ур. %d · %s · %d ₽\nЗапас %d · Ждут %d · Продано %d · Касса %d ₽\n%s" % [shop.level,FOOD[site][0],FOOD[site][1],shop.stock,shop.queue,shop.sold,shop.cash,"Продавец получает 20% с продажи" if shop.staff else "Обслуживай гостей или найми продавца"]
    match site:
        "Хостел":return "Места · %d из %d. Нанимай в центре занятости с уровня 3." % [story.firms.workers.size(),story.firms.beds(story)]
        "Центр занятости":return "Выбери своё предприятие. Нужен уровень 3 и место в хостеле."
        "Прокат":return "Грузовой парк · эвакуация, стройка и поставки. Для стройки нужен выкупленный участок."
        "Дом игрока":return "Мой дом · собрано моделей %d из 12" % story.fleet.counts.size() if state.home else "Личная недвижимость"
        "Склад":return "Запас кузовов · %d. На разборке · %d. Для хранения нужен выкупленный участок." % [state.shelf.size(),story.business.stock]
        "Переработка":return "" # A dedicated intake card shows the full quote.
        "Банк":return "Задолженность · %d ₽" % state.loan
        "АЗС":return "Бак · %d%%. При пустом баке включается резервный медленный ход." % state.fuel
        "Гаражи":return "Спортивная настройка установлена" if story.fleet.tune else "Для тюнинга нужна машина на ходу."
    return ""
