extends RefCounted
const Metal=preload("res://ui/metal.gd")
const GARAGE=preload("res://ui/garage.png")
const WASH=preload("res://ui/wash.png")

static func title(ui,caption:String,back:Callable) -> void:
    var bar=ui._panel(Rect2(0,0,640,78))
    var row:=HBoxContainer.new()
    bar.add_child(row)
    var arrow=ui._button(row,"‹",back)
    arrow.custom_minimum_size=Vector2(62,60)
    arrow.add_theme_font_size_override("font_size",34)
    var heading=ui._text(row,caption,28)
    heading.add_theme_font_override("font",Metal.BOLD)
    heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var coins:=TextureRect.new()
    coins.texture=ui.Studio.crop(ui.Studio.CAR,Rect2(673,15,45,46))
    coins.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    coins.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    coins.custom_minimum_size.x=36
    row.add_child(coins)
    ui.money=ui._text(row,"",22)
    ui.money.autowrap_mode=TextServer.AUTOWRAP_OFF
    ui.money.add_theme_font_override("font",Metal.BOLD)
    ui.money.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ui._button(row,"+",ui._notice.bind("Пополнение за просмотр рекламы пока недоступно"),true).custom_minimum_size=Vector2(58,58)

static func hero(ui,wash:bool,vehicle:bool) -> void:
    var pic:=TextureRect.new()
    pic.texture=WASH if wash else GARAGE
    pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    pic.position=Vector2(0,72)
    pic.size=Vector2(640,314)
    pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
    pic.set_meta("hero",true)
    ui.frame.add_child(pic)
    if vehicle and not ui.story.business.needs_shell:
        ui.car_preview=ui.Yard.car(ui.frame,ui.story,Rect2(64,148,512,238))
        ui.car_preview.set_meta("anchor",.33)
        if wash:
            ui.car_preview.modulate=Color(1.13,1.15,1.13) if ui.story.trade.prepared.has("Автомойка") else Color(.77,.69,.56)

static func body(ui) -> void:
    ui._card(Rect2(8,384,624,458),"")
    var panel=ui.sheet.get_parent()
    panel.set_meta("body",true)
    ui.list.get_child(0).hide()
    ui.list.add_theme_constant_override("separation",7)

static func row(ui) -> HBoxContainer:
    var box:=HBoxContainer.new()
    ui.list.add_child(box)
    return box

static func service(ui,id:String) -> void:
    var s=ui.story
    var bay:bool=ui.page=="bay"
    var spec:Array=s.trade.PREP[id]
    var done:bool=s.trade.prepared.has(id)
    var wash:=id=="Автомойка"
    hero(ui,wash,true)
    title(ui,id,ui._leave_bay if bay else ui.go.bind("town"))
    body(ui)
    var status=row(ui)
    var label=ui._text(status,("Мойка выполнена" if wash else "Готово") if done else ("Мойка кузова" if wash else spec[2]),26)
    label.add_theme_font_override("font",Metal.BOLD)
    label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    var bonus=ui._text(status,"К цене авто  +%d ₽" % spec[1],21)
    bonus.autowrap_mode=TextServer.AUTOWRAP_OFF
    bonus.modulate=Color("#9bec70")
    if ui.result!="":ui._text(ui.list,ui.result,19)
    if done and s.first_trip()=="Автосалон":
        ui._button(ui.list,"Продай машину · в автосалон",ui._first_trip,true)
    elif done:
        ui._button(ui.list,"В автосалон",ui._visit.bind("Автосалон"),true)
    elif not s.trade.ready(s):
        ui._text(ui.list,"Услуга стоит %d ₽. Сначала собери машину на ходу."%spec[0],20)
        ui._button(ui.list,"К сборке",ui._open_garage,true)
    elif s.trade.near(s,id):
        ui.AutoView._offer(ui,id,"prepare","Помыть авто" if wash else spec[2])
    else:
        ui._text(ui.list,"Заедь в бокс и остановись на секунду. Цена услуги — %d ₽."%spec[0],20)
        ui._button(ui.list,"За руль",ui._request_drive,true)
    if bay:ui._button(ui.list,"Продолжить поездку",ui._leave_bay)
    elif s.trade.ready(s) and (done or s.trade.near(s,id)):ui._button(ui.list,"Сесть за руль",ui._request_drive)
    ui.AutoView._district(ui,id)
    ui.AutoView.ownership(ui,id)
