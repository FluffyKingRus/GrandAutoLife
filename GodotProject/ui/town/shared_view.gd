extends RefCounted
## Single settings, finance and reset screens. Reuses the existing component factory.
const Metal=preload("res://ui/metal.gd")

static func show(ui) -> void:
    ui._head("‹ Назад","settings" if ui.page=="reset" else ui.shared_return)
    ui._card(Rect2(15,100,610,735),{"settings":"Настройки","finance":"Доходы и расходы","reset":"Сброс прогресса"}[ui.page])
    ui.sheet.get_parent().set_meta("stretch",735)
    match ui.page:
        "settings":
            ui._text(ui.list,"Игровое время",25)
            var row:=HBoxContainer.new()
            ui.list.add_child(row)
            for value in [1,2,4]:
                var option: Button=ui._button(row,"×%d"%value,ui._shared_speed.bind(value),ui.story.economy.speed==value)
                option.size_flags_horizontal=Control.SIZE_EXPAND_FILL
            ui._button(ui.list,"Звук · "+("включён" if ui.story.sound_enabled else "выключен"),ui._shared_sound)
            ui._text(ui.list,"Касание — открыть участок. Два пальца — поворот и масштаб карты.",20)
            ui._button(ui.list,"Сбросить тестовый прогресс",ui.go.bind("reset")).modulate=Color("#ff7468")
        "finance":
            ui._text(ui.list,"Баланс · "+Metal.amount(ui.player.rubles),24)
            ui._text(ui.list,ui.story.economy.clock_text(),20)
            if ui.story.economy.journal.is_empty():ui._text(ui.list,"Пока нет операций.",22)
            for entry in ui.story.economy.journal:
                var amount:=int(entry["amount"])
                ui._text(ui.list,str(entry["name"])+" · "+("+" if amount>=0 else "−")+Metal.amount(absi(amount)),22).modulate=Color("#a1d6a0") if amount>=0 else Color("#efad95")
                ui._text(ui.list,str(entry["time"]),18)
        "reset":
            ui._text(ui.list,"Удалить персонажа, деньги, детали, автомобили и задания на этом устройстве?",24).modulate=Color("#efad95")
            if not ui.result.is_empty():ui._text(ui.list,ui.result,20)
            ui._button(ui.list,"Отмена",ui.go.bind("settings"),true)
            ui._button(ui.list,"Удалить и начать заново",ui._shared_reset).modulate=Color("#ff7468")

static func speed(ui, value: int) -> void:
    ui.story.set_time_speed(value)
    ui._render()

static func sound(ui) -> void:
    ui.story.sound_enabled=not ui.story.sound_enabled
    if not ui.story.sound_enabled:ui.world.get_node("GameAudio").silence()
    ui.story._save()
    ui._render()

static func reset(ui) -> void:
    if ui.page!="reset":return
    if ui.story.reset_progress():
        ui.get_tree().reload_current_scene.call_deferred()
    else:
        ui.result=ui.story.save_status
        ui._render()

