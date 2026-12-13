extends RefCounted
const JOBS = {"Свалка":"Разобрать заказ","Рынок":"Обслужить покупателя","Автосервис":"Заменить масло","Автомойка":"Вымыть машину","Шиномонтаж":"Сменить шины","Гаражи":"Настроить мотор","Переработка":"Отсортировать лом","АЗС":"Заправить авто","Прокат":"Выполнить доставку","Склад":"Отгрузить товар","Хостел":"Заселить гостя","Автосалон":"Заключить сделку"}
const ROLES = ["Разборщик","Продавец","Механик","Мойщик","Шиномонтажник","Мастер","Оператор","Заправщик","Водитель","Кладовщик","Администратор","Дилер"]
const NAMES = ["Алексей","Ирина","Стас","Вадим","Марина","Данил","Лена","Максим","Дарья","Никита","Глеб","Полина","Егор","Анна","Олег","Павел","Вера","Артём","Фёдор","Алёна","Марк","София","Виктор","Лев"]
const YARD = "Свалка"
const HOSTEL = "Хостел"
var workers := []
var sites := {}
var hired := []
var day := -1
var first_hire:=false

func unlocked(story) -> bool:
    return story.business.level>=3 and first_hire

func housing(story,id: String) -> bool:
    var local:=int(not staff(YARD).is_empty())
    return (id==YARD and local==0) or workers.size()-local<beds(story)


func snapshot() -> Dictionary:
    return {"first_hire":first_hire,"workers":workers.duplicate(true),"sites":sites.duplicate(true),"hired":hired.duplicate(),"day":day}

func restore(data: Dictionary) -> void:
    sites = data.get("sites",{}).duplicate(true)
    workers = data.get("workers",[]).duplicate(true)
    first_hire=data.get("first_hire",not staff(YARD).is_empty())
    day = int(data.get("day",-1))
    hired = data.get("hired",[]).duplicate()

func site(id: String) -> Dictionary:
    if not sites.has(id):
        sites[id] = {"level":1,"remaining":0.0,"duration":0.0,"queue":1,"lost":0,"clock":0.0,"work":0.0,"income":0,"cost":0,"completed":0}
    return sites[id]

func owned(story,id: String) -> bool:
    return story.business.level>0 if id==YARD else story.trade.owned.has(id)

func level(story,id: String) -> int:
    if id==YARD:return maxi(1,story.business.level)
    if id==HOSTEL:return maxi(1,int(story.district.state.hostel))
    return int(site(id).level)

func set_level(story,id: String,n: int) -> void:
    if id==YARD:story.business.level=n
    elif id==HOSTEL:story.district.state.hostel=n
    site(id).level=n

func staff(id: String) -> Array:
    return workers.filter(func(w):return w.site==id)

func beds(story) -> int:
    return story.District.BEDS[int(story.district.state.hostel)]

func can_staff(story,id: String,transfer:=false) -> bool:
    return owned(story,id) and staff(id).size()<level(story,id)-2 and (housing(story,id) or transfer)

func migrate(story) -> void:
    if story.district.state.hostel>0:story.trade.owned[HOSTEL]=true
    var assignments: Array = story.trade.staff.keys()
    if story.business.crew:assignments.append(YARD)
    for role in story.district.state.workers:
        if story.business.level==0:story.business.level=1
        assignments.append(YARD)
    for id in assignments:
        if not JOBS.has(id):continue
        var target: String = id
        if staff(target).size()>=3:
            for other in JOBS:
                if owned(story,other) and staff(other).size()<3:
                    target = other
                    break
        set_level(story,target,mini(5,maxi(level(story,target),3+staff(target).size())))
        workers.append({"name":NAMES[workers.size()],"site":target,"skill":1,"wage":0,"xp":0,"manager":false})
    if workers.size()>0:
        story.trade.owned[HOSTEL]=true
        while beds(story)<workers.size():set_level(story,HOSTEL,int(story.district.state.hostel)+1)
    first_hire=not staff(YARD).is_empty()
    story.business.crew=false
    story.trade.staff.clear()
    story.district.state.workers.clear()

func rollover(story) -> void:
    if day==story.economy.day():return
    day=story.economy.day()
    hired.clear()
    for entry in sites.values():
        entry.cost=0
        entry.income=0
        entry.lost=0

func candidates(story) -> Array:
    rollover(story)
    var rows := []
    for i in NAMES.size():
        var name: String = NAMES[posmod(i+day*5,NAMES.size())]
        if hired.has(name) or workers.any(func(w):return w.name==name):continue
        var skill := 1+posmod(day+i,3)
        rows.append({"name":name,"skill":skill,"wage":100+skill*40,"price":450+skill*200,"age":21+posmod(day+7*i,27)})
        if rows.size()==4:break
    return rows

func estimate(story,id: String) -> Array:
    var n := level(story,id)
    if n>=5:return [0,0,0]
    var cost := int(story.Business.PRICES[n]) if id==YARD else roundi(story.trade.COST[id]*(.22+.12*n))
    var material := roundi(cost*.5)
    var rent := roundi(cost*.25)
    var labour := cost-material-rent
    if owned(story,"Прокат"):rent=roundi(rent*.5)
    if story.career.rank(story)>=4:material-=roundi(cost*.1)
    return [material,rent,labour]

func arrive(story,id: String) -> void:
    if not owned(story,id):return
    var entry := site(id)
    if entry.queue<level(story,id)+1:entry.queue+=1
    else:entry.lost+=1

func rate(story,id: String) -> int:
    return 40+level(story,id)*16+JOBS.keys().find(id)*5

func serve(story,id: String) -> void:
    var entry := site(id)
    var cash := rate(story,id)
    entry.queue-=1
    entry.completed+=1
    entry.income+=cash
    story.player.rubles+=cash
    story.economy.record("sell",{"name":id+" · заказ"},cash)
    if entry.completed==10:story.career.badge(story,id+" · 10 заказов",50)

func tick(story,seconds: float) -> void:
    rollover(story)
    if story.save_blocked:return
    var changed := false
    for id in JOBS:
        if not owned(story,id):continue
        var entry := site(id)
        var n := level(story,id)
        if entry.remaining>0:
            entry.remaining=maxf(0,entry.remaining-seconds)
            if entry.remaining==0:
                set_level(story,id,n+1)
                story.career.badge(story,id+" · ур. "+str(n+1),25*(n+1))
                changed=true
            continue
        entry.clock+=seconds
        while entry.clock>=34-n*4:
            entry.clock-=34-n*4
            arrive(story,id)
        var team := staff(id)
        if team.is_empty():continue
        entry.work+=seconds
        while entry.work>=60:
            entry.work-=60
            for w in team:
                var wage := ceili(w.wage/4.0)
                if wage>story.player.rubles:continue
                story.player.rubles-=wage
                entry.cost+=wage
                story.economy.record("buy",{"name":id+" · зарплата"},-wage)
                w.xp+=1
                if int(w.xp)%5==0:w.skill=mini(5,int(w.skill)+1)
                if id==YARD and story.business.stock>0:
                    var cash: int = story.business.dismantle()
                    story.player.rubles+=cash
                    entry.income+=cash
                    story.economy.record("sell",{"name":"Разбор кузова"},cash)
                var output := 1+int(w.skill>=3)+int(w.manager)+int(w.wage>220)
                for k in output:
                    if entry.queue>0:serve(story,id)
            changed=true
    if changed:
        story.business_changed.emit()
        story._save()

func act(story,id: String,kind: String,subject: String="",to: String="",quoted: int=-1) -> String:
    if story.save_blocked or not JOBS.has(id) or not owned(story,id):return "Предприятие недоступно"
    rollover(story)
    var before := snapshot()
    var wallet: int = story.player.rubles
    var rep: int = story.reputation
    var career: Dictionary = story.career.data.duplicate(true)
    var ledger: Dictionary = story.economy.snapshot()
    var entry := site(id)
    var price := 0
    var message := "Готово"
    if kind=="build":
        if level(story,id)>=5 or entry.remaining>0:return "Стройка недоступна"
        var parts := estimate(story,id)
        price=parts[0]+parts[1]+parts[2]
        if quoted!=price:return "Смета изменилась"
        if wallet<price:return "Не хватает рублей"
        entry.duration=20*level(story,id)
        entry.remaining=entry.duration
        message="Техника заказана"
    elif kind=="serve":
        if entry.queue<1 or entry.remaining>0:return "Сейчас нет доступных заказов"
        serve(story,id)
        story.career.event(story,"order")
        message="Выполнено · +%d ₽" % rate(story,id)
    elif kind=="hire":
        if not can_staff(story,id):return "Нужны уровень 3 и свободные места"
        var pool := candidates(story)
        var idx := pool.find_custom(func(c):return c.name==subject)
        if idx<0:return "Кандидат недоступен"
        var person: Dictionary = pool[idx]
        price=person.price
        if quoted!=price or price>wallet:return "Проверь цену и баланс"
        person.merge({"site":id,"xp":0,"manager":false})
        workers.append(person)
        if id==YARD:first_hire=true
        hired.append(subject)
        message="Нанят сотрудник · "+subject
    else:
        var index := workers.find_custom(func(w):return w.site==id and w.name==subject)
        if index<0:return "Сотрудник недоступен"
        var w: Dictionary = workers[index]
        match kind:
            "fire":workers.remove_at(index)
            "transfer":
                if not can_staff(story,to,true) or id==to:return "Нет места"
                if id==YARD and staff(id).size()==1 and workers.size()>beds(story):return "Нужно место в хостеле"
                w.site=to
                w.manager=false
            "train":
                if w.skill>=5 or wallet<300:return "Нужны 300 ₽ и уровень ниже 5"
                price=300
                w.skill+=1
                w.trained=true
            "raise":w.wage+=40
            "promote":
                if level(story,id)<5 or staff(id).any(func(a):return a.manager):return "Управляющий недоступен"
                w.manager=true
            _:return "Неизвестная операция"
    if price>0:
        story.player.rubles-=price
        entry.cost+=price
        story.economy.record("buy",{"name":id+" · "+message},-price)
    if story._save():
        story.sound_requested.emit("sell" if kind=="serve" else "fit")
        return message
    restore(before)
    story.player.rubles=wallet
    story.reputation=rep
    story.career.data=career
    story.economy.restore(ledger)
    return story.save_status
