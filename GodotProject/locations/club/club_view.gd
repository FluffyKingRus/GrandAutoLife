extends RefCounted
const Doors = preload("res://locations/club/container.gd")

static func show(ui) -> void:
    var story = ui.story
    var game = story.club
    var day: int = story.economy.day()
    ui._head("‹ Гаражи","",ui._visit.bind("Гаражи"))
    var title: Label = ui._text(ui._panel(Rect2(18,96,604,64)),"КОНТЕЙНЕРЫ   /   ГСК",27)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.modulate = Color("#ffcd68")
    var doors := Doors.new()
    doors.name = "Doors"
    doors.position = Vector2(28,178)
    doors.size = Vector2(584,238)
    ui.frame.add_child(doors)
    if game.opened>0:
        doors.number = game.opened
        doors.quality = game.lots[game.opened-1]
        doors.opening = 1.0
    var active: bool = not game.lots.is_empty() and game.opened<5
    var heading := "Клуб в гаражах"
    if active:
        heading = "Тяни жребий" if game.turn<0 else "Твоя очередь — № %d" % (game.turn+1)
    elif game.opened==5:heading = "Итоги розыгрыша"
    ui._card(Rect2(14,434,612,501),heading)
    ui.sheet.get_parent().set_meta("stretch",501)
    if not ui.result.is_empty():ui._text(ui.list,ui.result,21)
    if active and game.turn<0:
        ui._text(ui.list,"Выбери жетон. Он определит, каким по счёту ты откроешь контейнер.",23)
        var row := HBoxContainer.new()
        ui.list.add_child(row)
        for i in 5:
            var ticket: Button = ui._button(row,str(i+1),ui._club_action.bind("draw",i),true)
            ticket.custom_minimum_size.y = 96
            ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        return
    if active:
        var current: int = game.opened
        var mine: bool = current==game.turn
        var text := "Открыть свой контейнер" if mine else "Смотреть открытие · "+str(game.order[current])
        var button: Button = ui._button(ui.list,text,ui._club_action.bind("open",current),true)
        button.name = "OpenLot"
    if not active:
        if game.opened==5:
            var q := int(game.lots[game.turn])
            ui._text(ui.list,"Твой приз · Классика %d%% · %d ₽  (%+d ₽)" % [q,game.value(q),game.value(q)-game.FEE],22)
        if not game.reserve.is_empty():
            ui._text(ui.list,"Хранение в ГСК · %d" % game.reserve.size(),23)
            if not story.business.needs_shell:ui._text(ui.list,"Во дворе занято. Приз можно оставить здесь или продать.",20)
            for i in game.reserve.size():
                var q := int(game.reserve[i])
                var row := HBoxContainer.new()
                ui.list.add_child(row)
                var label: Label = ui._text(row,"Классика · %d%%" % q,20)
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                if story.business.needs_shell:ui._button(row,"Во двор",ui._club_action.bind("take",i),true)
                ui._button(row,"Продать · %d ₽" % game.value(q),ui._club_action.bind("sell",i))
        if day>=game.next_day:
            ui._text(ui.list,"Пять участников, пять машин. У каждого равный шанс получить любую из них. Следующий взнос через 5 игровых дней.",22)
            var amounts := PackedStringArray()
            for q in game.GRADES:amounts.append(str(game.value(q)))
            ui._text(ui.list,"Оценки в ₽  ·  "+", ".join(amounts)+"\n40% — дороже взноса, 60% — дешевле.",22)
            var join: Button = ui._button(ui.list,"Внести 4 000 ₽",ui._club_action.bind("join",-1),true)
            join.name = "Join"
            join.disabled = story.player.rubles<game.FEE
            if join.disabled:ui._text(ui.list,"Не хватает %d ₽" % (game.FEE-story.player.rubles),21)
        else:ui._text(ui.list,"Следующий розыгрыш · день %d" % game.next_day,22)
    if game.turn>=0:
        for i in 5:
            var status := "ждёт" if i!=game.opened else "открывает"
            if i<game.opened:
                var q := int(game.lots[i])
                status = "Классика %d%% · %d ₽" % [q,game.value(q)]
            var line: Label = ui._text(ui.list,"%d.  %s   ·   %s" % [i+1,game.order[i],status],22)
            if i==game.turn:line.modulate = Color("#ffcd68")
