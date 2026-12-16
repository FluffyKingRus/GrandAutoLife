extends RefCounted
const Yard=preload("res://locations/scrapyard/yard_view.gd")
const Metal=preload("res://ui/metal.gd")

static func show(ui) -> void:
    var shade := ColorRect.new()
    shade.color = Color("#100e0cd0")
    shade.size = Vector2(640,960)
    shade.set_meta("stretch",960)
    ui.frame.add_child(shade)
    ui._head("‹ Во двор","yard")
    if ui.story.business.needs_shell:
        ui._card(Rect2(16,255,608,510),"Следующий автомобиль")
        ui._text(ui.list,"Место для машины свободно.")
        ui._button(ui.list,"Купить в автосалоне",ui._visit.bind("Автосалон"))
        ui._button(ui.list,"Частники в гаражах",ui._visit.bind("Гаражи"))
        if not ui.result.is_empty():ui._text(ui.list,ui.result)
        for i in 3:
            var names := PackedStringArray()
            for id in ui.story.fleet.shell_pool(i):names.append(ui.story.Fleet.NAMES[id])
            var unlocked:bool=ui.story.fleet.unlocked(i)
            var choice: Button=ui._button(ui.list,"%s · %s" % [["Бюджетный","Стандарт","Премиум"][i],Metal.amount(ui.story.Fleet.PRICES[i])],ui._work.bind(["shell","shell1","shell2"][i]),unlocked)
            choice.name="ShellTier%d"%i
            choice.disabled=not unlocked or ui.player.rubles<ui.story.Fleet.PRICES[i]
            if not unlocked:
                choice.modulate=Color(.62,.62,.62,1.)
                ui._text(ui.list,"Откроется после сборки 10 авто класса «%s» · %d/10" % [["Бюджетный","Стандарт"][i-1],ui.story.fleet.built(i-1)],20)
            else:ui._text(ui.list,"Случайный кузов · "+", ".join(names),19)
        if ui.story.career.rank(ui.story)>=5 and ui.story.fleet.unlocked(2):
            for id in ui.story.fleet.shell_pool(2):ui._button(ui.list,ui.story.Fleet.NAMES[id]+" · 3 200 ₽",ui._work.bind("shell2",id))
        ui._button(ui.list,"К участку",ui.go.bind("business"))
        return
    var model_label: Label = ui._text(ui.frame,ui.story.Fleet.NAMES[ui.story.fleet.model],21)
    model_label.position = Vector2(30,184)
    model_label.size = Vector2(580,32)
    model_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ui.car_preview = Yard.car(ui.frame,ui.story,Rect2(42,205,556,258) if ui.story.fleet.model==0 else Rect2(62,183,516,238))
    var slots: Array = ui.story.assembly_slots()
    var top := {"engine":0,"battery":1,"starter":2,"radiator":3}
    var bottom := {"suspension":0,"seat":1,"doors":2}
    var need: Dictionary = ui.story.career.needs(ui.story)
    var free := {}
    for i in slots.size():
        var slot: Dictionary = slots[i]
        var rect: Rect2
        if slot.id=="wheel":
            rect = Rect2(14+int(slot.slot)*154,435,148,72)
        elif top.has(slot.id):
            rect = Rect2(14+int(top[slot.id])*154,105,148,76)
        else:
            rect = Rect2(14+int(bottom[slot.id])*205,516,198,70)
        var label: String = {"battery":"АКБ","doors":"Двери","wheel":"Колесо %d" % (slot.slot+1)}.get(slot.id,slot.name)
        var color := Color("#e66b52") if slot.current.is_empty() else Color("#f0eee3")
        var detail := "Нет" if slot.current.is_empty() else "%d%%" % slot.current.condition
        if slot.actionable:
            color = Color("#65e1a3") if slot.current.is_empty() else Color("#ffd15f")
            detail = "+ %d%%" % slot.candidate.condition if slot.current.is_empty() else "%d → %d%%" % [slot.current.condition,slot.candidate.condition]
        if slot.current.is_empty() or slot.current.condition<=0:
            var count := int(free.get(slot.id,0))
            free[slot.id]=count+1
            var stock: int = (ui.story.items+[ui.story.carried]).filter(func(part):return part.get("id","")==slot.id and part.condition>0).size()
            if count<stock:
                detail = "На складе"
                color=Color("#ffcc61")
            elif not slot.current.is_empty():detail = "Сломано"
            elif ui.story.career.in_yard(ui.story,slot.id):
                detail="Свалка"
                color=Color("#8ecfff")
            else:detail="Рынок"
        else:color=Color("#76dfae")
        var button: Button = ui._at(label+"\n"+detail,rect,ui._choose_slot.bind(i))
        button.add_theme_font_size_override("font_size",19)
        button.add_theme_stylebox_override("normal",ui.hud._box(Color("#61431f") if ui.selected_slot==i else Color("#24201d"),color,4 if ui.selected_slot==i else 2,16))
        button.add_theme_color_override("font_color",color)
    if ui.selected_slot>=0:
        var slot: Dictionary = slots[ui.selected_slot]
        ui._card(Rect2(14,598,612,156),slot.name)
        ui.sheet.get_parent().set_meta("stretch",156)
        if slot.actionable:
            for part in ui.story.items+[ui.story.carried]:
                if part.get("id","")!=slot.id:continue
                if not slot.current.is_empty() and part.condition<=slot.current.condition:continue
                var caption := "Установить · %d%%" % part.condition if slot.current.is_empty() else "Заменить · %d%% → %d%%" % [slot.current.condition,part.condition]
                ui._button(ui.list,caption,ui._fit.bind(slot.id,slot.slot,str(part.uid)),true)
        else:
            if ui.story.career.in_yard(ui.story,slot.id):ui._button(ui.list,"Искать в кучах",ui.enter_yard)
            ui._button(ui.list,"На рынке · %d ₽" % ui.story.career.price(ui.story,slot.id),ui._parts_market,true)
    else:
        ui._card(Rect2(14,598,612,156),"%d / 11  ·  %s" % [ui.story.installed_total(),"Готово к продаже" if ui.story.trade.sellable(ui.story) else ("На ходу" if ui.story.trade.ready(ui.story) else "Не на ходу")])
        ui.sheet.get_parent().set_meta("stretch",156)
        if not need.is_empty():
            var offer: Dictionary = ui.story.career.basket(ui.story)
            ui._button(ui.list,"На рынок · комплект за %d ₽" % offer.total,ui._parts_market,true)
            ui._text(ui.list,"Наставник · Двери и радиатор только на рынке. Продай лишнее, если не хватает денег.",20)
            ui._text(ui.list,"Нужно купить или найти · "+offer.names,20)
        elif not ui.story.trade.sellable(ui.story):ui._button(ui.list,"Установить со склада",ui._install_next,true)
        else:ui._button(ui.list,"Мой автопарк · состояние %d%%"%ui.story.car_condition(),ui.go.bind("park"))
        if ui.result!="":ui._text(ui.list,ui.result,20)
    var drive: Button = ui._at("За руль",Rect2(14,766,300,72),ui._request_drive,true)
    var sell: Button = ui._at("Продать" if ui.story.business.first_sale else ui.story.quest_title(),Rect2(326,766,300,72),ui._visit.bind("Автосалон") if ui.story.business.first_sale else ui._first_trip)
    sell.disabled = not ui.story.trade.sellable(ui.story)
    if sell.disabled:sell.text="Продажа · нужно 11/11"
    sell.add_theme_font_size_override("font_size",20)
    drive.set_meta("anchor",1.0)
    sell.set_meta("anchor",1.0)

static func choose_slot(ui, index: int) -> void:
    ui.selected_slot = -1 if ui.selected_slot==index else index
    ui.result = ""
    ui._render()

static func fit(ui, id: String, slot: int,uid := "") -> void:
    var was_ready: bool = ui.story.trade.sellable(ui.story)
    var rep: int = ui.story.reputation
    var success := bool(ui.story.fit_from_inventory(id,slot,uid))
    ui.result = ("Установлено: "+str(ui.story.PARTS[id])+" · %d/%d" % [ui.story.installed_total(),ui.story.total_slots()]) if success else "Установка недоступна."
    ui.selected_slot = -1
    ui._render()
    if success and ui.story.trade.sellable(ui.story) and not was_ready:
        ui.go("complete")
        if ui.story.reputation>rep:
            ui.result = "Новая модель · +100 репутации"
            ui._render()
        ui.story.sound_requested.emit("start")
        return
    if success and is_instance_valid(ui.car_preview):
        var resting_y: float = ui.car_preview.position.y
        ui.car_preview.position.y += 8
        ui.car_preview.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(ui.car_preview,"position:y",resting_y,0.28)

