extends RefCounted
## Quest panel; rewards and progression are still owned by Story.
const Park=preload("res://locations/market/park_view.gd")

static func show(ui) -> void:
    ui._head("‹ Назад",ui.previous)
    ui._card(Rect2(16,105,608,724),"Задания · 12 глав")
    ui.sheet.get_parent().set_meta("stretch",724)
    ui._button(ui.list,"Задания дня · %d / 3" % ui.story.career.data.claimed.size(),ui.go.bind("daily"))
    if ui.result!="":ui._text(ui.list,ui.result,20)
    ui._button(ui.list,ui._objective(),ui._do_goal,true)
    if ui.story.business.first_sale:ui._button(ui.list,"Управлять бизнесом",ui.go.bind("business"))
    if ui.story.can_roll() or ui.story.business.first_sale:
        ui._quest_row("trial","Обкатка","Проедь 50 м за рулём собранной машины. Пробег складывается из всех поездок.")
        ui._quest_row("deal","Первая сделка","Продай первую машину покупательнице. Откроется выкуп участка.")
    Park.tasks(ui)
    ui._button(ui.list,"Рынок запчастей",ui._market)
    ui._button(ui.list,"На свалку",ui.enter_yard)

static func quest_row(ui, id: String,title: String,description: String) -> void:
    var reward: int = ui.story.QUEST_REWARDS[id]
    ui._text(ui.list,title+"   +%d ₽" % reward,27).modulate = Color("#ffcf66")
    ui._text(ui.list,description,21)
    if ui.story.claimed.has(id):
        ui._text(ui.list,"Выполнено · награда получена",21).modulate = Color("#65e1a3")
    elif ui.story.quest_done(id):
        ui._button(ui.list,"Забрать %d ₽" % reward,ui._claim.bind(id),true)
    elif id=="trial":
        ui.list.add_child(ui.hud._progress(ui.story.trial_meters,ui.story.TRIAL_METERS))
        ui._button(ui.list,"К машине · %d / 50 м" % ui.story.trial_meters,ui._open_garage)
    else:
        ui._button(ui.list,"Осмотреть авто",ui._open_garage)

static func claim(ui, id: String) -> void:
    if ui.story.claim_quest(id):
        ui._render()
        ui._notice("Получено %d ₽" % ui.story.QUEST_REWARDS[id])
    else:ui._notice(ui.story.save_status)

