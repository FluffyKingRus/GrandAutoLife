extends RefCounted
const Paint=preload("res://game/paint.gd")

static func show(ui) -> void:
    var s=ui.story
    if not Paint.available(s):
        ui._text(ui.list,"Остановите исправную машину перед воротами покрасочной.",22)
        ui._button(ui.list,"Маршрут к покрасочной",ui._route.bind("Покрасочная"),true)
        return
    var preview:=Control.new()
    preview.custom_minimum_size=Vector2(560,260)
    ui.list.add_child(preview)
    s.Fleet.preview(preview,s.fleet.model,s)
    var current:int=s.fleet.paint
    var vehicle:=int(s.registry.data.active.id)
    ui._text(ui.list,"Востребован цвет «%s» · +2%% при продаже, до %d ₽" % [Paint.COLORS[Paint.DEMAND[s.fleet.model]],Paint.CAP],21)
    var confirm:Button=ui._button(ui.list,"Выберите цвет",accept.bind(ui,vehicle),true)
    confirm.disabled=true
    preview.set_meta("confirm",confirm)
    for i in Paint.COLORS.size():
        if i==current and i!=0:continue
        var fee:=Paint.PRICE if i else Paint.RANDOM_PRICE
        ui._button(ui.list,"%s · %d ₽" % [Paint.COLORS[i],fee],select.bind(ui,preview,i,vehicle,fee))

static func select(ui,preview,choice:int,vehicle:int,fee:int) -> void:
    if int(ui.story.registry.data.active.id)!=vehicle:return
    var confirm:Button=preview.get_meta("confirm")
    for child in preview.get_children():
        preview.remove_child(child)
        child.queue_free()
    ui.story.Fleet.preview(preview,ui.story.fleet.model,ui.story,false,choice)
    ui.list.set_meta("paint_choice",choice)
    confirm.disabled=false
    if ui.list.get_parent() is ScrollContainer:ui.list.get_parent().ensure_control_visible(preview)
    confirm.text="Подтвердить · %s · %d ₽" % [Paint.COLORS[choice],fee]

static func accept(ui,vehicle:int) -> void:
    if not ui.list.has_meta("paint_choice"):return
    var choice:int=ui.list.get_meta("paint_choice")
    ui.list.remove_meta("paint_choice")
    ui.result=Paint.apply(ui.story,choice,vehicle)
    ui._render()
