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
    coins.texture=ui.hud._icon("coins",Metal.AMBER)
    coins.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    coins.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    coins.custom_minimum_size.x=36
    row.add_child(coins)
    ui.money=ui._text(row,"",22)
    ui.money.autowrap_mode=TextServer.AUTOWRAP_OFF
    ui.money.add_theme_font_override("font",Metal.BOLD)
    ui.money.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ui._button(row,"+",ui._show_reward_info,true).custom_minimum_size=Vector2(58,58)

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

static func tile(ui,parent,text:String,icon:String,action:Callable) -> Button:
    var b=ui._button(parent,text,action)
    b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    b.icon=ui.hud._icon(icon,Metal.AMBER)
    b.expand_icon=true
    b.add_theme_constant_override("icon_max_width",34)
    b.add_theme_font_size_override("font_size",20)
    b.custom_minimum_size.y=66
    return b

static func row(ui) -> HBoxContainer:
    var box:=HBoxContainer.new()
    ui.list.add_child(box)
    return box

static func profile(ui) -> void:
    var s=ui.story
    var p=ui.player
    hero(ui,false,false)
    title(ui,"Профиль",ui.go.bind(ui.previous))
    var info=ui._panel(Rect2(14,101,329,246))
    info.set_meta("anchor",.16)
    var stats:=VBoxContainer.new()
    info.add_child(stats)
    var name_label=ui._text(stats,s.profile.name,30)
    name_label.max_lines_visible=1
    name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    name_label.add_theme_font_override("font",Metal.BOLD)
    ui._text(stats,"Заколдобино  ·  День %d" % s.economy.day(),20)
    ui._text(stats,"Уровень %d   ·   %d / %d XP" % [p.level,p.xp,p.xp_goal],20).modulate=Metal.AMBER
    stats.add_child(ui.hud._progress(p.xp,p.xp_goal))
    ui._text(stats,"Репутация %d   ·   %d V" % [s.reputation,p.vossens],20)
    var preview=preload("res://ui/hero_preview.gd").new()
    ui.frame.add_child(preview)
    preview.setup(p.visual)
    preview.apply(s.profile.outfit,s.profile.hair)
    preview.viewport.transparent_bg=true
    preview.position=Vector2(347,83)
    preview.size=Vector2(281,300)
    preview.set_meta("anchor",.33)
    preview.viewport.get_camera_3d().size=1.27
    preview.viewport.get_camera_3d().position.y=1.36
    body(ui)
    ui._button(ui.list,"Изменить внешность",ui._open_external.bind("Настройка персонажа","profile","profile"),true)
    tile(ui,ui.list,"Моё авто  ·  "+("Выбрать" if s.business.needs_shell else str(s.Fleet.NAMES[s.fleet.model])),"car",ui._navigate.bind("garage"))
    for pair in [[["Задания","quest","tasks"],["Достижения","shield","daily"]],[["Автопарк","case","park"],["Коллекция","car","collection"]]]:
        var line=row(ui)
        for e in pair:tile(ui,line,e[0],e[1],ui.go.bind(e[2]))
    var links=row(ui)
    tile(ui,links,"События","bell",ui.go.bind("messages"))
    tile(ui,links,"Настройки","settings",ui._open_external.bind("Настройки","profile","profile"))
    ui._button(ui.list,"История операций",ui._open_external.bind("Финансы","profile","profile"))
    ui._button(ui.list,"Подсказки во дворе · "+("вкл" if s.guided else "выкл"),ui._toggle_guide)
    ui._text(ui.list,"Рекорд дрифта %d · До уровня %d XP" % [s.drift_record,maxi(0,p.xp_goal-p.xp)],20)

static func vehicle_menu(ui) -> void:
    var s=ui.story
    hero(ui,false,true)
    title(ui,"Моё авто",ui.go.bind("town"))
    body(ui)
    var line=row(ui)
    var details:=VBoxContainer.new()
    line.add_child(details)
    details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    var model=ui._text(details,s.Fleet.NAMES[s.fleet.model],29)
    model.add_theme_font_override("font",Metal.BOLD)
    ui._text(details,"Состояние %d%%  ·  Детали %d / %d" % [s.car_condition(),s.installed_total(),s.total_slots()],19)
    var wheel=tile(ui,line,"Сесть за руль","steer",ui._request_drive)
    wheel.size_flags_horizontal=Control.SIZE_SHRINK_END
    wheel.custom_minimum_size=Vector2(187,103)
    wheel.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
    wheel.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
    wheel.add_theme_constant_override("icon_max_width",54)
    if not s.trade.ready(s):
        wheel.disabled=true
        ui._text(ui.list,"Для поездки собери ходовую часть и проверь двигатель.",20).modulate=Metal.AMBER
    elif s.component_condition("radiator")<=0:
        ui._text(ui.list,"Нет исправного радиатора. Двигатель быстро перегреется.",21).modulate=Metal.AMBER
    var count=0
    for part in s.items+[s.carried]:
        if s.COMPLETE.has(part.get("id","")) and part.condition>0:count+=1
    ui._button(ui.list,"Установить / заменить запчасти  ·  %d"%count,ui._open_garage,true)
    var options=row(ui)
    tile(ui,options,"Диагностика","engine",ui._open_garage)
    tile(ui,options,"Документы","quest",ui.go.bind("park"))
    var actions=row(ui)
    tile(ui,actions,"На рынок","store",ui._market)
    tile(ui,actions,"Продать","coins",ui._visit.bind("Автосалон" if s.business.first_sale else "Дом бабушки"))
    ui._button(ui.list,"Мой автопарк",ui.go.bind("park"))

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
    if done:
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
