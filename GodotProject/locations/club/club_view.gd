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
        doors.number = int(game.tickets[game.opened-1])+1
        doors.quality = game.lots[game.opened-1]
        doors.opening = 1.0
        var model := int(game.models[game.opened-1])
        if model>0:
            doors.quality = 0
            story.Fleet.preview(doors,model)
            doors.get_child(0).show_behind_parent = false
            doors.get_child(0).scale = Vector2(.95,.88)
            doors.get_child(0).position = Vector2(26,4)
            doors.get_child(0).modulate.a = .0
            doors.create_tween().tween_property(doors.get_child(0),"modulate:a",1.0,.38).set_delay(.35)
    var active: bool = not game.lots.is_empty() and game.opened<game.lots.size()
    var heading := "Клуб в гаражах"
    if active:
        heading = "Тяни жребий" if game.turn<0 else "Твоя очередь — № %d" % (game.turn+1)
    elif game.opened==game.lots.size() and game.turn>=0 and not game.spectator:heading = "Итоги розыгрыша"
    ui._card(Rect2(14,434,612,501),heading)
    ui.sheet.get_parent().set_meta("stretch",501)
    if not ui.result.is_empty():ui._text(ui.list,ui.result,21)
    if active and game.turn<0:
        ui._text(ui.list,"Выбери жетон. Он определит, каким по счёту ты откроешь контейнер.",23)
        var row := GridContainer.new()
        row.columns=5
        ui.list.add_child(row)
        for i in game.lots.size():
            var ticket: Button = ui._button(row,str(i+1),ui._club_action.bind("draw",i),true)
            ticket.custom_minimum_size.y = 96
            ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        return
    if active:
        var current: int = game.opened
        var mine: bool = current==game.turn and not game.spectator
        if mine:
            ui._text(ui.list,"Ведущий · Выбирай любой свободный контейнер!",22)
            var grid:=GridContainer.new()
            grid.columns=5
            ui.list.add_child(grid)
            for i in range(current,game.lots.size()):
                var pick:Button=ui._button(grid,"№%d"%(game.tickets[i]+1),ui._club_action.bind("open",i),true)
                pick.custom_minimum_size=Vector2(103,64)
                if i==current:pick.name="OpenLot"
        else:
            ui._button(ui.list,"Смотреть · "+str(game.order[current]),ui._club_action.bind("open",current),true).name="OpenLot"
            ui._button(ui.list,"До моей очереди или итогов",ui._skip_club)
        if current>0:ui._text(ui.list,"№%d · %s · %d ₽"%[game.tickets[current-1]+1,story.Fleet.NAMES[game.models[current-1]],game.value(game.lots[current-1])],21)

    if not active:
        if game.opened==game.lots.size() and game.turn>=0 and not game.spectator:
            var q := int(game.lots[game.turn])
            ui._text(ui.list,"Твой приз · %s %d%% · %d ₽  (%+d ₽)" % [story.Fleet.NAMES[int(game.models[game.turn])],q,game.value(q),game.value(q)-game.FEE],22)
        if not game.reserve.is_empty():
            ui._text(ui.list,"Хранение в ГСК · %d" % game.reserve.size(),23)
            if not story.business.needs_shell:ui._text(ui.list,"Во дворе занято. Приз можно оставить здесь или продать.",20)
            for i in game.reserve.size():
                var q := int(game.reserve[i])
                var row := HBoxContainer.new()
                ui.list.add_child(row)
                var label: Label = ui._text(row,"%s · %d%%" % [story.Fleet.NAMES[int(game.parked[i])],q],20)
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                if story.business.needs_shell:ui._button(row,"Во двор",ui._club_action.bind("take",i),true)
                ui._button(row,"Продать · %d ₽" % game.value(q),ui._club_action.bind("sell",i))
        ui._button(ui.list,"Зритель · бесплатно, без приза",ui._club_action.bind("watch",-1))
        if day>=game.next_day:
            ui._text(ui.list,"Ведущий · Десять участников, десять машин. У каждого равный шанс получить любую из них. Следующий взнос через 5 игровых дней.",22)
            var amounts := PackedStringArray()
            for q in game.GRADES:amounts.append(str(game.value(q)))
            ui._text(ui.list,"Оценки в ₽  ·  "+", ".join(amounts)+"\n40% — дороже взноса, 60% — дешевле.",22)
            var join: Button = ui._button(ui.list,"Внести 10 444 ₽",ui._club_action.bind("join",-1),true)
            join.name = "Join"
            join.disabled = story.player.rubles<game.FEE
            if join.disabled:ui._text(ui.list,"Не хватает %d ₽" % (game.FEE-story.player.rubles),21)
        else:ui._text(ui.list,"Следующий розыгрыш · день %d" % game.next_day,22)
    if game.turn>=0:
        for i in game.lots.size():
            var status := "ждёт" if i!=game.opened else "открывает"
            if i<game.opened:
                var q := int(game.lots[i])
                status = "№%d %s · %d ₽ (%+d)" % [game.tickets[i]+1,story.Fleet.NAMES[int(game.models[i])],game.value(q),game.value(q)-(4000 if game.lots.size()==5 else game.FEE)]
            var line: Label = ui._text(ui.list,"%d.  %s   ·   %s" % [i+1,game.order[i],status],22)
            if i==game.turn:line.modulate = Color("#ffcd68")
    if not active and not game.history.is_empty():
        ui._text(ui.list,"История · последние шоу",23)
        for line in game.history:ui._text(ui.list,line,20)
