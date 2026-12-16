extends RefCounted

const RANKS = ["Новичок","Гаражный мастер","Перекуп","Автомеханик","Предприниматель","Автомагнат","Легенда города"]
const LIMIT = [0,250,750,1500,3000,6000,10000]
const BONUS = ["Старт","Скидка 5% на детали","Сделки в ГСК каждые 2 дня","Спорт-настройка +20%","Строительство −10%","Выбор премиум-кузова","Премия 100 V"]
const GOALS = {
    "find":["Найти детали",5,150,0,0],
    "fit":["Установить детали",2,120,0,0],
    "scrap":["Продать вещи с рынка или склада",1,100,0,0],
    "trip":["Без аварий, м",500,0,50,0],
    "drift":["Очки дрифта",100,0,0,2],
    "service":["Обслужить машину",1,200,0,0],
    "order":["Выполнить заказ",1,250,0,0],
    "sale":["Продать авто дороже 6 000 ₽",1,500,0,0]
}
var data := {"day":0,"tasks":[],"progress":{},"claimed":[],"badges":{},"legend":false}

func rank(story) -> int:
    var n := 0
    while n<6 and story.reputation>=LIMIT[n+1]:n+=1
    return n

func daily(story) -> void:
    if data.day==story.economy.day():return
    var pool := ["find","fit","scrap"]
    if story.trade.ready(story):pool = ["trip","drift","service","find","scrap"]
    if story.business.first_sale and story.trade.sellable(story) and story.trade.price(story,"Автосалон")>6000:pool.append("sale")
    if story.business.level>0 or not story.trade.owned.is_empty():pool.append("order")
    pool.shuffle()
    data.day = story.economy.day()
    data.tasks = pool.slice(0,3)
    data.progress = {}
    data.claimed = []

func event(story,id: String,value := 1.0) -> void:
    daily(story)
    if not id in data.tasks:return
    var goal: int = GOALS[id][1]
    var current := float(data.progress.get(id,0))
    if current>=goal:return
    data.progress[id] = 0.0 if value<0 else minf(current+value,goal)

func badge(story,id: String,points: int) -> void:
    if data.badges.has(id):return
    data.badges[id] = points
    story.reputation += points

func claim(story,id: String) -> bool:
    daily(story)
    if story.save_blocked or id not in data.tasks or id in data.claimed:return false
    var spec: Array = GOALS[id]
    if data.progress.get(id,0)<spec[1]:return false
    data.claimed.append(id)
    var bonus := 3 if data.claimed.size()==3 else 0
    story.player.rubles += spec[2]
    story.reputation += spec[3]+10
    story.player.vossens += spec[4]+bonus
    if story._save():
        story.sound_requested.emit("sell")
        return true
    data.claimed.erase(id)
    story.player.rubles -= spec[2]
    story.reputation -= spec[3]+10
    story.player.vossens -= spec[4]+bonus
    return false

func needs(story) -> Dictionary:
    var missing := {}
    if story.business.needs_shell:return missing
    for id in story.COMPLETE:
        var qty: int = story.COMPLETE[id]
        for part in story.installed+story.items+[story.carried]:
            if part.get("id","")==id and part.condition>0:qty-=1
        if qty>0:missing[id]=qty
    return missing

func in_yard(story,id: String) -> bool:
    for pile in story.remaining.values():
        if pile.has(id):return true
    return false

func price(story,id: String) -> int:
    return roundi(story.economy.buy_price(id)*(.95 if rank(story)>=1 else 1.0))

func basket(story) -> Dictionary:
    var missing := needs(story)
    var total := 0
    var names := PackedStringArray()
    var available := true
    for id in missing:
        var n: int = missing[id]
        if story.economy.available(id)<n:available=false
        total += price(story,id)*n
        names.append(str(story.PARTS[id])+(" ×%d" % n if n>1 else ""))
    return {"missing":missing,"total":total,"available":available,"names":", ".join(names)}

func buy_all(story,offer: Dictionary) -> String:
    if story.location!="market" or story.market_stall!=0 or not story._trade_allowed():return "Открой прилавок запчастей"
    if not story.car_at_delivery("Рынок"):return "За запчастями нужно приехать на машине"
    if offer!=basket(story) or not offer.available or offer.total==0:return "Проверь список и остатки"
    if story.player.rubles<offer.total:return "Не хватает %d ₽. Продай лишние детали." % (offer.total-story.player.rubles)
    var old: Dictionary = story.economy.snapshot()
    var start: int = story.items.size()
    var uid: int = story.next_item_id
    for id in offer.missing:
        for i in offer.missing[id]:
            story.items.append({"id":id,"name":story.PARTS[id],"condition":story.economy.condition(id),"source":"market","uid":str(story.next_item_id)})
            story.next_item_id+=1
            story.economy.bought[id]=int(story.economy.bought.get(id,0))+1
    story.player.rubles -= offer.total
    story.economy.record("buy",{"name":"Комплект деталей"},-offer.total)
    if story._save():
        story.sound_requested.emit("buy")
        return "Детали на складе. Вернись к сборке."
    story.economy.restore(old)
    story.items.resize(start)
    story.next_item_id = uid
    story.player.rubles += offer.total
    return story.save_status
