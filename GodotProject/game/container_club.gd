extends RefCounted
## One shuffled pool per paid event. Both the turn order and the cars survive reload.
const FEE := 10444
const GRADES := [13,25,36,49,58,65,76,84,93,100]
const VALUES=[1800,3200,4500,5500,7000,8500,10500,13000,17000,29000]
const RIVALS := ["Михалыч","Лера","Санёк","Димон","Кира","Борис","Игорь","Ася","Павел"]
var tickets:=[]
var history:=[]
var spectator:=false
var next_day := 1
var lots := []
var order := []
var turn := -1
var opened := 0
var reserve := []
var models := []
var parked := []

func snapshot() -> Dictionary:
    return {"tickets":tickets.duplicate(),"history":history.duplicate(),"spectator":spectator,"models":models.duplicate(),"parked":parked.duplicate(),"next_day":next_day,"lots":lots.duplicate(),"order":order.duplicate(),"turn":turn,"opened":opened,"reserve":reserve.duplicate()}

func restore(data: Dictionary) -> void:
    next_day = maxi(1,int(data.get("next_day",1)))
    lots = data.get("lots",[]).duplicate()
    order = data.get("order",[]).duplicate()
    history=data.get("history",[]).duplicate()
    spectator=data.get("spectator",false)
    tickets=data.get("tickets",range(lots.size())).duplicate()
    turn = clampi(int(data.get("turn",-1)),-1,lots.size()-1)
    opened = clampi(int(data.get("opened",0)),0,lots.size())
    reserve = data.get("reserve",[]).duplicate()
    models = data.get("models",[]).duplicate()
    parked = data.get("parked",[]).duplicate()
    while parked.size()<reserve.size():parked.append(0)
    while models.size()<5:models.append(0)
    if not lots.size() in [5,10] or order.size()!=lots.size() or tickets.size()!=lots.size():
        lots.clear()
        order.clear()
        turn = -1
        opened = 0

func value(quality: int) -> int:
    if quality in GRADES:return VALUES[GRADES.find(quality)]
    return 500+11*175+quality*28

func play(story, action: String, slot := -1) -> bool:
    if story.location!="club" or story.save_blocked or story.is_driving():return false
    var old := snapshot()
    var registry: Dictionary=story.registry.data.duplicate(true)
    var previous: Dictionary = story.fleet.snapshot()
    var wallet: int = story.player.rubles
    var ledger: Dictionary = story.economy.snapshot()
    var uid: int = story.next_item_id
    var old_car: Dictionary = story.chassis.snapshot()
    var amount := 0
    var cue := "fit"
    match action:
        "join","watch":
            if not lots.is_empty() and opened<lots.size():return false
            if action=="join" and (story.economy.day()<next_day or wallet<FEE):return false
            spectator=action=="watch"
            tickets=range(10)
            amount=0 if spectator else -FEE
            lots = GRADES.duplicate()
            lots.shuffle()
            models.clear()
            for grade in lots:
                var tier := 0 if grade<60 else (1 if grade<90 else 2)
                models.append(story.Fleet.TIERS[tier].pick_random())
            order = RIVALS.duplicate()
            order.shuffle()
            order.insert(randi_range(0,9),"Гость" if spectator else "Вы")
            turn = 0 if spectator else -1
            opened = 0
            if not spectator:next_day = story.economy.day()+5
            cue = "buy"
        "draw":
            if turn!=-1 or order.is_empty() or slot<0 or slot>=lots.size():return false
            # A circular cut by the chosen ticket keeps all five places equiprobable.
            for i in slot:order.push_back(order.pop_front())
            turn = order.find("Вы")
        "open":
            if turn<0 or opened>=lots.size() or slot<opened or slot>=lots.size():return false
            for pool in [lots,models,tickets]:
                var swap=pool[opened]
                pool[opened]=pool[slot]
                pool[slot]=swap
            cue="container"
            if opened==turn and not spectator:
                parked.append(models[turn])
                reserve.append(int(lots[turn]))
                cue = "sell"
            opened += 1
            if opened==lots.size() and not spectator:
                history.push_front("%s · %+d ₽"%[story.Fleet.NAMES[models[turn]],value(lots[turn])-(4000 if lots.size()==5 else FEE)])
                if history.size()>20:history.pop_back()
        "sell","take":
            if slot<0 or slot>=reserve.size() or (not lots.is_empty() and opened<lots.size()):return false
            var quality := int(reserve[slot])
            if action=="take":
                if not story.business.needs_shell or not story.installed.is_empty():return false
                story.registry.new_car("Контейнеры")
                story.fleet.choose(int(parked[slot]),true)
                story.install_used_car(quality,"club")
                story.chassis.reset_car()
            else:
                amount = value(quality)
                cue = "sell"
            parked.remove_at(slot)
            reserve.remove_at(slot)
        _:return false
    if amount!=0:
        story.player.rubles = wallet+amount
        story.economy.record("buy" if amount<0 else "sell",{"name":"Контейнеры · взнос" if amount<0 else "Продажа приза"},amount)
    if not story._save():
        story.registry.data=registry
        story.fleet.restore(previous)
        restore(old)
        story.player.rubles = wallet
        story.economy.restore(ledger)
        if action=="take":
            story.installed.clear()
            story.business.needs_shell = true
            story.next_item_id = uid
            story.chassis.restore(old_car)
        return false
    if action=="take":
        story.player.hide()
        story._rebuild_car()
    story.sound_requested.emit(cue)
    return true
