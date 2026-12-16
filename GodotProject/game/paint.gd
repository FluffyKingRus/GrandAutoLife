extends RefCounted

const PRICE=250
const RANDOM_PRICE=150
const CAP=150
const DEMAND=[3,2,1,4,6,7,2,5,1,6,4,1]
const COLORS=["Случайный","Красный","Голубой","Золотой","Зелёный","Фиолетовый","Белый","Графит"]
const STOP=Vector3(-5.95,.1,-9.5)

static func bonus(model:int,color:int,value:int) -> int:
    return mini(CAP,floori(value*.02)) if DEMAND[model]==color else 0

static func available(s) -> bool:
    var yard:Node3D=s.world.get_node("GarageBlockout")
    return s.stage>0 and not s.chassis.water.active and not s.save_blocked and s.trade.ready(s) and absf(s.chassis.speed)<.3 and s.chassis.global_position.distance_to(yard.to_global(STOP))<2.8

static func apply(s,choice:int,vehicle:int) -> String:
    if not available(s) or vehicle!=int(s.registry.data.active.id):return "Подгоните свою машину к покрасочной"
    var before:int=s.fleet.paint
    if choice<0 or choice>=COLORS.size() or (choice>0 and choice==before):return "Выберите другой цвет"
    var fee:=PRICE if choice else RANDOM_PRICE
    if s.player.rubles<fee:return "Недостаточно денег"
    var palette:=range(1,COLORS.size())
    palette.erase(before)
    var ledger:Dictionary=s.economy.snapshot()
    var registry:Dictionary=s.registry.data.duplicate(true)
    s.fleet.paint=choice if choice else palette.pick_random()
    s.player.rubles-=fee
    s.economy.record("buy",{"name":"Покраска"},-fee)
    if not s._save():
        s.fleet.paint=before
        s.player.rubles+=fee
        s.economy.restore(ledger)
        s.registry.data=registry
        return s.save_status
    s.fleet.refresh(s)
    s.sound_requested.emit("spray")
    return "Новый цвет · "+COLORS[s.fleet.paint]
