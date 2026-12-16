extends RefCounted
const DAMAGE_LIMIT := 10_000
const PROPERTY_COST := [50,100,200,500,500,1000,350,500,1000,200,150,250,500,350]

func charge_damage(kind:int) -> bool:
    data.fine+=PROPERTY_COST[kind]
    return data.fine>=DAMAGE_LIMIT

const LETTERS="АВЕКМНОРСТУХ"
const BOXES=[7500,15000,30000,60000]
const CLASSES=["Обычный","Необычный","Редкий","Эпический","Легендарный","Эксклюзивный"]
const PRICE=[100,650,3300,13500,45000,150000]
var data:={"active":{"id":1,"origin":"Свалка","meters":0.0,"issued":false,"plate":"","candidate":""},
    "serial":1,"cars":[],"plates":[],"sold":[],"boxes":0,"keep":true,"spin":0,"earned":0,"fine":0,
    "years":0,"lost":0,"jail":"","mail":[],"done":{},"claimed":[],"free":0,"sales":0,"spending":0,"tokens":0,"region":"","offer":""}
var revision:=0

func mark(key:String) -> void:
    data.done[key]=true

func message(text:String) -> void:
    data.mail.push_front(text)
    if data.mail.size()>32:data.mail.pop_back()

func progress(s) -> void:
    if data.region=="":data.region=s.Regions.canonical(s.profile.get("region",""))
    if s.stage>0:mark("intro")
    if s.searched.size()>0 or s.items.size()>0:mark("find")
    if s.installed.size()>0:mark("fit")
    if s.trade.sellable(s) or s.business.first_sale:mark("built")
    if s.business.first_sale:mark("first")
    if s.trial_meters>=50:mark("drive")
    if s.business.level>=1:mark("yard")
    if s.business.level>=2:mark("workbench")
    if s.business.level>=3:mark("lift")
    if s.firms.first_hire:mark("hire")
    if s.trade.owned.size()>0:mark("expand")
    if s.fleet.built(0)+s.fleet.built(1)+s.fleet.built(2)>=2:mark("second")
    if s.firms.workers.any(func(w):return w.xp>0):mark("shift")
    if s.district.state.home:mark("home")
    if s.fleet.tune:mark("tune")
    if data.boxes>=4:mark("four")
    if data.plates.size()>0:mark("saveplate")
    if data.active.plate!="" and rarity(data.active.plate)>=3:mark("gold")
    if s.fleet.built(0)>=10:mark("ten")
    if s.fleet.built(1)>=10:mark("twenty")
    if s.fleet.built(2)>0:mark("premium")
    if s.district.state.shipped>0:mark("rail")
    if s.district.state.shipped+s.district.state.cargo>0:
        mark("ship")
        mark("scrap")
    if s.firms.workers.any(func(w):return w.skill>1 and w.get("trained",false)):mark("train")
    if special(s):mark("special")
    if s.trade.owned.has("Автосалон"):mark("empire")
    if s.firms.workers.any(func(w):return w.manager):mark("manager")
    if data.cars.size()+int(not s.business.needs_shell)>=2:mark("pair")
    if data.boxes>0:mark("box")
    if s.club.spectator:mark("watch")
    elif not s.club.lots.is_empty():mark("join")
    if s.club.turn>=0 and not s.club.spectator:mark("draw")
    if s.club.opened>0 and not s.club.spectator:mark("open")
    if s.club.opened==10 and not s.club.spectator:mark("show")
    for id in s.trade.owned:mark("own"+id)

func new_car(source:String) -> void:
    data.serial+=1
    data.active={"id":data.serial,"origin":source,"meters":0.0,"issued":false,"plate":"","candidate":""}
    data.keep=true
    revision+=1

func record(s) -> Dictionary:
    var row:Dictionary=data.active.duplicate(true)
    row.merge({"model":s.fleet.model,"paint":s.fleet.paint,"tune":s.fleet.tune,"credited":s.fleet.credited,
        "parts":s.installed.duplicate(true),"state":s.chassis.snapshot(),"prep":s.trade.prepared.duplicate(),"box":0,"deadline":0,"fee":0,"reason":""},true)
    return row

func sold(s,buyer:String) -> void:
    var row:=record(s)
    if data.keep and row.plate!="":
        data.plates.append(row.plate)
        row.plate=""
    if row.candidate!="":
        data.plates.append(row.candidate)
        row.candidate=""
    row.buyer=buyer
    row.date=s.economy.day()
    data.sold.push_front(row)
    data.sales+=1
    if buyer=="Автосалон":mark("dealer")
    new_car("Свалка")

func parked(box:int) -> bool:
    return data.cars.any(func(row):return row.box==box)

func parking_available(pos:Array,exclude_id:int=-1) -> bool:
    return not data.cars.any(func(other):return int(other.id)!=exclude_id and other.box==0 and other.deadline==0 and absf(float(other.state.position[0])-float(pos[0]))<2.4 and absf(float(other.state.position[2])-float(pos[2]))<4.6)

func free_parking_position(exclude_id:int=-1) -> Array:
    var k:=0
    while true:
        var pos:Array=[-10+(k%8)*3,.14,18+floori(k/8.)*5]
        if parking_available(pos,exclude_id):return pos
        k+=1
    return []

func store(s,box:int=0) -> void:
    var row:=record(s)
    row.box=box
    if box==0:mark("park")
    if box>0:mark("stored")
    if box==0 and s.chassis.global_position.distance_to(s.chassis.initial_transform.origin)<4:
        row.state.yaw=0
        row.state.position=free_parking_position()
    data.cars.append(row)
    s.installed=[]
    s.trade.prepared={}
    s.business.needs_shell=true
    s.chassis.reset_car()
    new_car("Свалка")

func activate(s,row:Dictionary) -> void:
    data.active=row.duplicate(true)
    for k in ["model","paint","parts","prep","state","box","deadline","fee","reason","tune","credited"]:data.active.erase(k)
    s.fleet.model=int(row.model)
    s.fleet.paint=int(row.paint)
    s.fleet.tune=row.tune
    s.fleet.credited=row.credited
    s.installed=row.parts.duplicate(true)
    s.trade.prepared=row.prep.duplicate()
    s.business.needs_shell=false
    s.chassis.reset_car()
    s.chassis.restore(row.state)
    data.keep=true
    revision+=1

func penalty(s,pedestrian:bool) -> void:
    if s.business.needs_shell or (pedestrian and not s.business.first_sale):return
    var backup:=record(s)
    var prior:=data.duplicate(true)
    store(s)
    var row:Dictionary=data.cars.back()
    row.fee=5000 if pedestrian else data.fine
    row.reason="Наезд на пешехода" if pedestrian else "Городское имущество"
    if not pedestrian:data.fine=0
    row.deadline=-1 if pedestrian else s.economy.day()+15
    if pedestrian:data.jail=row.reason
    message(row.reason+" · автомобиль на штрафстоянке МРЭО. На выкуп 15 суток.")
    if not s._save():
        activate(s,backup)
        data=prior
    s.player.hide()
    s._rebuild_car()

func day(s) -> void:
    if not data.jail.is_empty():return
    if s.economy.day()==s.club.next_day:message("В ГСК началось новое шоу «Контейнеры».")
    data.offer=["","Номер","Авто",""][s.economy.day()%4]
    if data.offer=="Номер":message("Коллекционер платит вдвое за тройные цифры сегодня.")
    if data.offer=="Авто":message("Автосалон сегодня платит на 25% больше.")
    for row in data.cars.duplicate():
        if row.deadline<=0:continue
        var left:int=int(row.deadline)-s.economy.day()
        var name:String=s.Fleet.NAMES[row.model]+" №"+str(row.id)
        if left in [1,3,5]:message(name+" · до утилизации %d сут."%left)
        if left<=0:
            if row.plate!="":data.plates.append(row.plate)
            if row.candidate!="":data.plates.append(row.candidate)
            data.cars.erase(row)
            data.lost+=1
            message(name+" · утилизирован. Установленный номер возвращён.")
            revision+=1

func cost(s,row:Dictionary) -> int:
    return int(row.fee)+500+100*clampi(s.economy.day()+15-int(row.deadline),0,15)

func special(s) -> bool:
    return s.trade.owned.has("Рынок") and s.firms.level(s,"Рынок")>=2

func rarity(p:String) -> int:
    var d:=p.substr(1,3)
    var same:=p[0]==p[4] and p[0]==p[5]
    if d[0]==d[1] and d[1]==d[2]:return (5 if d==p.substr(6) else 4) if same else 3
    if same or d in ["001","007","010","100","123","321","789"]:return 2
    return int(d[0]==d[2] or d==p.substr(6))

func price(p:String) -> int:
    return PRICE[rarity(p)]*(2 if data.offer=="Номер" and rarity(p)>=3 else 1)

func generate(old:String,mode:String) -> String:
    if not Regions.NAMES.has(data.region):return ""
    if mode in ["digits","letters"] and not valid_plate(old):return ""
    var taken:Array=data.plates.duplicate()
    for row in data.cars+data.sold+[data.active]:
        taken.append(row.plate)
        taken.append(row.candidate)
    for i in 200:
        var letters:=LETTERS[randi()%LETTERS.length()]+LETTERS[randi()%LETTERS.length()]+LETTERS[randi()%LETTERS.length()]
        var digits:="%03d"%randi_range(1,999)
        if mode=="digits":letters=old[0]+old.substr(4,2)
        if mode=="letters":digits=old.substr(1,3)
        var p:String=letters[0]+digits+letters.substr(1)+data.region
        if not taken.has(p) and not p.begins_with("Т0"):return p
    return ""

func act(s,action:String,arg:Variant=0) -> String:
    if s.is_driving() or s.save_blocked:return "Действие недоступно"
    var before:=data.duplicate(true)
    var old:=record(s)
    var empty:bool=s.business.needs_shell
    var wallet:int=s.player.rubles
    var tokens:int=s.player.vossens
    var age:int=s.player.age
    var rep:int=s.reputation
    var ledger=s.economy.snapshot()
    var cash:=0
    var msg:="Готово"
    var a:Dictionary=data.active
    var rebuild:=false
    if action in ["park","store","issue","install","remove","all","digits","letters","keep","accept","save"]:
        if empty:return "Нет активной машины"
    match action:
        "claim":
            if data.claimed.has(arg) or not data.done.has(arg):return "Уже получено"
            data.claimed.append(arg)
            s.reputation+=10
            if arg=="issue":data.free+=1
            else:cash=75
        "release":
            if data.jail=="":return "Нет приговора"
            data.jail=""
            s.player.age+=1
            data.years+=1
            for row in data.cars:
                if row.deadline==-1:row.deadline=s.economy.day()+15
            mark("release")
        "pay":
            if data.fine<=0 or data.fine>wallet:return "Проверь баланс"
            cash=-int(data.fine)
            data.fine=0
        "box":
            if data.boxes>=4 or arg!=data.boxes:return "Бокс недоступен"
            cash=-BOXES[int(data.boxes)]
            if wallet+cash<0:return "Не хватает рублей"
            data.boxes+=1
        "park","store":
            if not s.fleet.credited and not s.trade.sellable(s):return "Заверши сборку перед парковкой"
            if action=="store" and (arg<1 or arg>data.boxes or parked(arg)):return "Бокс занят"
            store(s,arg if action=="store" else 0)
            rebuild=true
        "select","redeem":
            var idx:int=data.cars.find_custom(func(r):return r.id==arg)
            if idx<0:return "Нет машины"
            var row:Dictionary=data.cars[idx]
            if action=="redeem":
                if row.deadline<=s.economy.day():return "Недоступно"
                cash=-cost(s,row)
                if cash+wallet<0:return "Не хватает рублей"
                data.cars.remove_at(idx)
                var handover:Array=[100,.15,-35]
                if not empty:
                    # Preserve the other active vehicle, even an unfinished build.
                    store(s)
                    var other:Dictionary=data.cars.back()
                    var pos:Array=other.state.position
                    if absf(float(pos[0])-float(handover[0]))<2.4 and absf(float(pos[2])-float(handover[2]))<4.6:
                        other.state.position=free_parking_position(int(other.id))
                        other.state.yaw=0
                row.deadline=0
                row.fee=0
                row.reason=""
                row.box=0
                row.state.position=handover if parking_available(handover) else free_parking_position()
                row.state.yaw=0
                activate(s,row)
                rebuild=true
                mark("redeem")
                mark("select")
            else:
                if row.deadline!=0:return "Сначала оплати штраф"
                if not empty and not s.fleet.credited:return "Заверши текущую сборку"
                data.cars.remove_at(idx)
                if not empty:store(s)
                if row.box>0:
                    row.state.position=[99,.15,1+(row.box-1)*3.9]
                    row.state.yaw=PI/2
                activate(s,row)
                rebuild=true
                mark("select")
        "issue":
            if not s.trade.sellable(s) or a.issued or data.region=="":return "Нужны исправный автомобиль, регион и первая выдача"
            a.plate=generate("","all")
            if a.plate=="":return "Нет свободного номера"
            a.issued=true
            mark("issue")
        "all","letters","digits":
            if not a.issued:return "Сначала поставь авто на учёт"
            var base:String=a.candidate if a.candidate!="" else a.plate
            if base=="" and action!="all":return "Выбери полную комбинацию"
            var p:=generate(base,action)
            if p=="":return "Нет свободных комбинаций"
            if data.free>0:data.free-=1
            elif arg=="V" and tokens>0:
                s.player.vossens-=1
                data.tokens+=1
            elif arg=="R" and wallet>=3000:
                cash=-3000
                data.spending+=3000
            else:return "Не хватает выбранной валюты"
            a.candidate=p
            data.spin+=1
            msg=CLASSES[rarity(p)]+" · "+p
            mark("spin")
        "accept","save":
            if a.candidate=="":return "Нет результата"
            if action=="save":data.plates.append(a.candidate)
            else:
                if a.plate!="":data.plates.append(a.plate)
                a.plate=a.candidate
            a.candidate=""
        "remove":
            if a.plate=="":return "Номер уже снят"
            data.plates.append(a.plate)
            a.plate=""
        "install","sell_plate":
            if not data.plates.has(arg):return "Номер недоступен"
            if action=="sell_plate":
                if not special(s):return "Нужен рынок ур. 2"
                cash=price(arg)
                data.earned+=cash
                mark("sellplate")
            else:
                if not a.issued:return "Сначала зарегистрируй машину"
                if a.plate!="":data.plates.append(a.plate)
                a.plate=arg
            data.plates.erase(arg)
        "keep":data.keep=not data.keep
        _:return "Недоступно"
    if cash!=0:
        s.player.rubles+=cash
        s.economy.record("buy" if cash<0 else "sell",{"name":"Автопарк · "+msg},cash)
        msg+=" · %+d ₽"%cash
    if not s._save():
        s.player.rubles=wallet
        s.player.vossens=tokens
        s.player.age=age
        s.reputation=rep
        s.economy.restore(ledger)
        if rebuild:
            activate(s,old)
            s.business.needs_shell=empty
        data=before
        msg=s.save_status
    if rebuild:
        s.player.hide()
        s._rebuild_car()
    revision+=1
    s.sound_requested.emit("reel" if action in ["digits","letters","all"] else "fit")
    return msg

const Regions = preload("res://game/regions.gd")

static func valid_plate(p:String) -> bool:
    if p.length() not in [8,9] or not Regions.NAMES.has(p.substr(6)):return false
    for i in [0,4,5]:
        if not LETTERS.contains(p[i]):return false
    for i in [1,2,3]:
        if not "0123456789".contains(p[i]):return false
    return p.substr(1,3)!="000"

func migrate_plates() -> void:
    var slots: Array=[]
    for row in [data.active]+data.cars+data.sold:
        for key in ["plate","candidate"]:
            if row.get(key,"")!="":slots.append([row,key])
    for i in data.plates.size():slots.append([data.plates,i])
    var used:Dictionary={}
    var repair:Array=[]
    for slot in slots:
        var p:String=slot[0][slot[1]]
        if valid_plate(p) and not used.has(p):used[p]=true
        else:repair.append(slot)
    for slot in repair:
        var p:String=slot[0][slot[1]]
        var region:=p.substr(6)
        if not Regions.NAMES.has(region):region=data.region if Regions.NAMES.has(data.region) else "77"
        var raw:=p.rpad(6," ")
        var digits:=""
        for i in [1,2,3]:digits+=raw[i] if "0123456789".contains(raw[i]) else "0"
        if digits=="000":digits="001"
        var seed_letters:=0
        for i in [0,4,5]:seed_letters=seed_letters*12+maxi(0,LETTERS.find(raw[i]))
        for offset in 1728*999:
            var n: int=(seed_letters+offset)%1728
            var number:="%03d"%(1+(int(digits)-1+floori(offset/1728.))%999)
            var fixed:=LETTERS[floori(n/144.)]+number+LETTERS[floori(n/12.)%12]+LETTERS[n%12]+region
            if used.has(fixed):continue
            slot[0][slot[1]]=fixed
            used[fixed]=true
            break
