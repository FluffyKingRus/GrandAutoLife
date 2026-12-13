extends RefCounted
## One shuffled pool per paid event. Both the turn order and the cars survive reload.
const FEE := 4000
const GRADES := [22,42,55,78,97]
const RIVALS := ["Михалыч","Лера","Санёк","Димон"]
var next_day := 1
var lots := []
var order := []
var turn := -1
var opened := 0
var reserve := []

func snapshot() -> Dictionary:
    return {"next_day":next_day,"lots":lots.duplicate(),"order":order.duplicate(),"turn":turn,"opened":opened,"reserve":reserve.duplicate()}

func restore(data: Dictionary) -> void:
    next_day = maxi(1,int(data.get("next_day",1)))
    lots = data.get("lots",[]).duplicate()
    order = data.get("order",[]).duplicate()
    turn = clampi(int(data.get("turn",-1)),-1,4)
    opened = clampi(int(data.get("opened",0)),0,5)
    reserve = data.get("reserve",[]).duplicate()
    if lots.size()!=5 or order.size()!=5:
        lots.clear()
        order.clear()
        turn = -1
        opened = 0

func value(quality: int) -> int:
    return 500+11*175+quality*28

func play(story, action: String, slot := -1) -> bool:
    if story.location!="club" or story.save_blocked or story.is_driving():return false
    var old := snapshot()
    var wallet: int = story.player.rubles
    var ledger: Dictionary = story.economy.snapshot()
    var uid: int = story.next_item_id
    var old_car: Dictionary = story.chassis.snapshot()
    var amount := 0
    var cue := "fit"
    match action:
        "join":
            if story.economy.day()<next_day or wallet<FEE or (not lots.is_empty() and opened<5):return false
            amount = -FEE
            lots = GRADES.duplicate()
            lots.shuffle()
            order = RIVALS.duplicate()
            order.shuffle()
            order.insert(randi_range(0,4),"Вы")
            turn = -1
            opened = 0
            next_day = story.economy.day()+5
            cue = "buy"
        "draw":
            if turn!=-1 or order.is_empty() or slot<0 or slot>=5:return false
            # A circular cut by the chosen ticket keeps all five places equiprobable.
            for i in slot:order.push_back(order.pop_front())
            turn = order.find("Вы")
        "open":
            if turn<0 or opened>=5 or slot!=opened:return false
            if opened==turn:
                reserve.append(int(lots[turn]))
                cue = "sell"
            opened += 1
        "sell","take":
            if slot<0 or slot>=reserve.size() or (not lots.is_empty() and opened<5):return false
            var quality := int(reserve[slot])
            if action=="take":
                if not story.business.needs_shell or not story.installed.is_empty():return false
                story.install_used_car(quality,"club")
                story.chassis.reset_car()
            else:
                amount = value(quality)
                cue = "sell"
            reserve.remove_at(slot)
        _:return false
    if amount!=0:
        story.player.rubles = wallet+amount
        story.economy.record("buy" if amount<0 else "sell",{"name":"Контейнеры · взнос" if amount<0 else "Продажа приза"},amount)
    if not story._save():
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
