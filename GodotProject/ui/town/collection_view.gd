extends RefCounted
## Collection display, using the existing fleet statistics.

static func show(ui) -> void:
    ui._head("‹ Профиль","profile")
    ui._card(Rect2(15,100,610,830),"Коллекция · %d / 12" % ui.story.fleet.counts.size())
    ui.sheet.get_parent().set_meta("stretch",830)
    ui._text(ui.list,"Собери все 11 деталей. Первая сборка модели даёт 100 репутации. За все 12 моделей — 50 V. Покупки и призы не засчитываются.",21)
    for i in ui.story.Fleet.IDS.size():
        var count := int(ui.story.fleet.counts.get(ui.story.Fleet.IDS[i],0))
        var day: int = ui.story.economy.day()
        var next := day+posmod(i-day,12)
        var row: Label = ui._text(ui.list,ui.story.Fleet.NAMES[i]+"   ·   "+("Собрано %d" % count if count else "Не собрано"),24)
        row.modulate = Color("#74e1bc" if count else "#ffd083")
        ui._text(ui.list,"Автосалон · день %d   /   +%d ₽ к оценке" % [next,ui.story.Fleet.VALUES[i]],19)

