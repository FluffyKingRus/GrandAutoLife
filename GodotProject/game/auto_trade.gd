extends RefCounted
const COST := {"Автомойка":24000,"Шиномонтаж":26500,"Автосервис":36000,"Гаражи":40000,"Переработка":54000,"Рынок":45000,"Хостел":25000,"АЗС":32000,"Прокат":38000,"Склад":28000,"Автосалон":125000}
const PREP := {"Автомойка":[100,270,"Мойка"],"Автосервис":[290,620,"Обслуживание"],"Шиномонтаж":[150,350,"Балансировка"]}
const DEALER := "Автосалон"
const PRIVATE := "Гаражи"
const HOUSE := "Дом бабушки"
var owned := {}
var staff := {}
var prepared := {}
var last_private := 0
var elapsed := 0.0
var sites := {}

func snapshot() -> Dictionary:
    return {"owned":owned.duplicate(),"staff":staff.duplicate(),"prepared":prepared.duplicate(),"last_private":last_private,"elapsed":elapsed}

func restore(data: Dictionary) -> void:
    owned = data.get("owned",{}).duplicate()
    staff = data.get("staff",{}).duplicate()
    prepared = data.get("prepared",{}).duplicate()
    for entries in [owned,staff]:
        if entries.has("Авторынок"):
            entries[DEALER] = entries["Авторынок"]
            entries.erase("Авторынок")
    last_private = int(data.get("last_private",0))
    elapsed = float(data.get("elapsed",0))

func advance(seconds: float) -> int:
    if staff.is_empty():return 0
    elapsed += seconds
    var ticks := floori(elapsed/60.0)
    elapsed -= ticks*60
    var earnings := 0
    for id in staff:
        if owned.has(id):earnings += ticks*roundi(COST[id]*.0125)
    return earnings

func missing(story) -> PackedStringArray:
    var names := PackedStringArray()
    if story.business.level<1:names.append("Свалка")
    for id in COST:
        if id!=DEALER and not owned.has(id):names.append(id)
    return names

func ready(story) -> bool:
    return not story.business.needs_shell and story.can_roll() and story.component_condition("engine")>0

func sellable(story) -> bool:
    if not ready(story) or story.installed_total()!=story.total_slots():return false
    for part in story.assembly_slots():
        if part.current.is_empty() or part.current.condition<=0:return false
    return true

func near(story, id: String) -> bool:
    return sites.has(id) and story.chassis.global_position.distance_to(sites[id])<=11.0

func wait_days(day: int,story=null) -> int:
    var interval := 2 if story and story.career.rank(story)>=2 else 3
    var next := day+posmod(1-day,interval)
    if next==last_private:next+=interval
    return next-day

func price(story, id: String) -> int:
    var value: int = 500+story.installed_total()*175+story.car_condition()*28
    value += story.Fleet.VALUES[story.fleet.model]+(650 if story.fleet.tune else 0)
    var premium:=preload("res://game/paint.gd").bonus(story.fleet.model,story.fleet.paint,value)
    for shop in prepared:value += PREP[shop][1]
    if id==DEALER and story.registry.data.offer=="Авто":value=roundi(value*1.25)
    if id==PRIVATE:value=roundi(value*1.22)
    return value+premium

func offer(story,id: String) -> int:
    return posmod(story.economy.day(),story.Fleet.IDS.size())

func purchase_price(story, id: String) -> int:
    var base: int = 3250+quality(story)*30+story.Fleet.VALUES[offer(story,id)]
    return roundi(base*.70) if id==PRIVATE else base

func quality(story) -> int:
    return 40+posmod(story.economy.day()*13,36)

func quote(story, id: String, action: String) -> int:
    match action:
        "acquire":return -int(COST[id])
        "hire":return -900
        "prepare":return -int(PREP[id][0])
        "sell":return price(story,id)
        "buy":return -purchase_price(story,id)
    return 0

func transact(story, id: String, action: String, expected: int) -> String:
    if story.save_blocked or (story.is_driving() and (action!="prepare" or story.location!="bay")) or (not story.business.first_sale and action!="prepare"):return "Действие пока недоступно."
    if not COST.has(id):return "Точка недоступна."
    var day: int = story.economy.day()
    var vehicle := action in ["sell","buy"]
    if vehicle and (not id in [DEALER,PRIVATE] or (id==PRIVATE and wait_days(day,story)>0)):return "Сейчас предложений нет."
    if action=="prepare" and not PREP.has(id):return "Услуга недоступна."
    var amount := quote(story,id,action)
    if amount!=expected:return "Цена изменилась. Проверь предложение."
    var balance: int = story.player.rubles
    if balance+amount<0:return "Не хватает %d ₽" % (-amount-balance)
    var rep: int = story.reputation
    var daily: Dictionary = story.career.data.duplicate(true)
    var hostel: int = story.district.state.hostel
    var registry: Dictionary=story.registry.data.duplicate(true)
    var prior_fleet: Dictionary = story.fleet.snapshot()
    var old := snapshot()
    var economy: Dictionary = story.economy.snapshot()
    var car: Dictionary = story.chassis.snapshot()
    var parts: Array = story.installed.duplicate(true)
    var uid: int = story.next_item_id
    var empty: bool = story.business.needs_shell
    var label := ""
    match action:
        "acquire":
            if owned.has(id):return "Уже куплено."
            if not story.firms.unlocked(story):return "Свалка ур. 3 → найми первого сотрудника на свалку."
            if id==DEALER and not missing(story).is_empty():return "Сначала купи остальные предприятия."
            owned[id] = true
            if id=="Хостел":story.district.state.hostel=1
            story.reputation+=50
            label = "Куплено предприятие"
        "hire":return "Найм в управлении с уровня 3."
        "prepare":
            if prepared.has(id) or not ready(story):return "Подготовка недоступна."
            if not near(story,id):return "Сначала припаркуй машину у здания."
            prepared[id] = true
            story.registry.mark(id)
            story.career.event(story,"service")
            label = PREP[id][2]
        "sell":
            if not sellable(story):return "Для продажи нужны все 11 исправных деталей."
            if id==DEALER and story.registry.data.active.plate=="":return "Сначала зарегистрируй автомобиль в МРЭО."
            story.registry.sold(story,id)
            story.reputation+=40
            if amount>6000:story.career.event(story,"sale")
            story.installed.clear()
            story.business.needs_shell = true
            label = "Автомобиль продан"
        "buy":
            if not empty:return "Сначала освободи место во дворе."
            story.registry.new_car("Покупка")
            story.fleet.choose(offer(story,id),true)
            story.install_used_car(quality(story),"used")
            label = "Машина доставлена во двор"
        _:return "Сделка недоступна."
    if vehicle:
        if id==PRIVATE:last_private = day
        prepared.clear()
        story.chassis.reset_car()
    story.player.rubles = balance+amount
    story.economy.record("buy" if amount<0 else "sell",{"name":id+" · "+label},amount)
    if not story._save():
        story.registry.data=registry
        story.fleet.restore(prior_fleet)
        story.reputation=rep
        story.career.data=daily
        story.district.state.hostel=hostel
        restore(old)
        story.economy.restore(economy)
        story.installed = parts
        story.business.needs_shell = empty
        story.next_item_id = uid
        story.player.rubles = balance
        if vehicle:story.chassis.restore(car)
        return story.save_status
    if vehicle:story._rebuild_car()
    if action=="prepare":
        story.sound_requested.emit({"Автомойка":"wash","Шиномонтаж":"tyres","Автосервис":"service"}[id])
    else:story.sound_requested.emit("sell" if amount>0 else "buy")
    return "%s · %+d ₽" % [label,amount]
