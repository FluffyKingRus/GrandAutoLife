extends RefCounted
const Yard=preload("res://locations/scrapyard/yard_view.gd")

static func show(ui) -> void:
    ui._head("‹ Город","town")
    var caption := "Ангар  ·  ур. %d" % ui.story.business.level if ui.story.business.first_sale else "Наставник"
    var hangar: Button = ui._at(caption,Rect2(187,89,266,96),ui.go.bind("business" if ui.story.business.first_sale else "mentor"))
    hangar.flat = true
    hangar.add_theme_color_override("font_outline_color",Color("#14100d"))
    hangar.add_theme_constant_override("outline_size",10)
    for i in Yard.PILES.size():
        var rect: Rect2 = Yard.PILES[i]
        var left: int = ui.story.remaining["Pile%d" % (i+1)].size()
        var target: Button = ui._at("",rect,ui._search.bind(i))
        target.set_meta("anchor",ui.heaps[i].get_meta("anchor"))
        target.disabled = left == 0
        target.flat = true
        target.focus_mode = Control.FOCUS_NONE
        target.accessibility_name = "Поиск · осталось %d" % left
        var badge := PanelContainer.new()
        badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        target.add_child(badge)
        badge.position = Vector2(54,91)
        var color := Color("#332d25") if left>0 else Color("#494b4e")
        badge.add_theme_stylebox_override("panel",ui.hud._box(color,Color("#ffe09a") if left else Color("#aaaaaa"),2,20))
        var count: Label = ui.hud._label("%d / %d" % [left,ui.story.YARD_LOOT[i].size()] if left else "Завтра",22)
        var stats := HBoxContainer.new()
        stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
        badge.add_child(stats)
        if left:
            var glass := TextureRect.new()
            glass.texture = ui.hud._icon("search",Color("#ffcc5e"))
            glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            glass.custom_minimum_size = Vector2(25,25)
            glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
            stats.add_child(glass)
        count.custom_minimum_size.x = 57 if left else 95
        count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        stats.add_child(count)
    if ui.story.guided and ui.story.stage==1:
        var hint: Button = ui._at("Искать",Rect2(236,215,166,64),ui._search.bind(0),true)
        hint.set_meta("anchor",.08)
        hint.accessibility_name = "Искать в первой куче"
    if ui.story.business.stock > 0:Yard.sprite(ui.frame,"delivery",Rect2(239,217,150,96))
    if ui.story.business.needs_shell:
        ui._at("Выбрать новый кузов",Rect2(123,696,394,80),ui.go.bind("garage"),true)
    else:
        var install: bool = ui.story.guided and ui._next_slot()>=0 and not ui.story.can_roll()
        var progress: Button = ui._at("Сборка  %d / %d" % [ui.story.installed_total(),ui.story.total_slots()],Rect2(185,778,270,60),ui._install_next if install else ui.go.bind("garage"))
        if install:
            progress.text = "Установить деталь"
            progress.add_theme_color_override("font_color",Color("#ffce64"))
        progress.add_theme_font_size_override("font_size",22)

static func mentor(ui) -> void:
    ui._head("‹ Во двор","yard")
    ui._card(Rect2(16,525,608,415),"Владелец свалки")
    ui.sheet.get_parent().set_meta("anchor",1.)
    var face := Yard.sprite(ui.frame,"owner",Rect2(28,366,168,168))
    face.set_meta("anchor",1.)
    face.custom_minimum_size.y=125
    face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    if not ui.story.trade.sellable(ui.story):
        ui._text(ui.list,"«Двери и радиатор в кучах не найдёшь. Загляни на рынок, а лишние детали продай. Покупатель возьмёт только машину со всеми 11 исправными деталями».",21)
        ui._button(ui.list,"За запчастями",ui._parts_market,true)
    else:ui._text(ui.list,"«Проверь, как машина держит дорогу. Потом познакомлю тебя с покупательницей»." if ui.story.can_roll() else "«Ищи детали в любой куче. Всё, что найдёшь, я сложу на склад. Нажми на машину, чтобы начать сборку».")
    ui._button(ui.list,"К машине",ui.go.bind("garage"),true)
    ui._button(ui.list,"Условия выкупа",ui.go.bind("business"))

static func dialog(ui) -> void:
    ui._head("‹ В город","town")
    var line: Dictionary = ui.story.DIALOGUE[ui.dialog_line]
    var hero: bool = line.speaker=="Герой"
    ui._card(Rect2(16,651,608,202),str(ui.story.profile.name) if hero else str(line.speaker))
    ui.sheet.get_parent().set_meta("anchor",1.)
    ui._text(ui.list,str(line.text),24)
    var face: Control
    if hero:
        var portrait:=TextureRect.new()
        portrait.texture=preload("res://ui/hero.png")
        portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        portrait.position=Vector2(385,433)
        portrait.size=Vector2(224,224)
        portrait.mouse_filter=Control.Control.MOUSE_FILTER_IGNORE
        ui.frame.add_child(portrait)
        face=portrait
    else:
        face=Yard.sprite(ui.frame,"owner",Rect2(28,492,168,168))
        face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    face.set_meta("anchor",1.)
    face.modulate.a=0.
    face.create_tween().tween_property(face,"modulate:a",1.,.16)
    ui._at("Далее" if ui.dialog_line < ui.story.DIALOGUE.size()-1 else "Осмотреть двор",Rect2(16,864,608,76),ui._advance_dialog,true).set_meta("anchor",1.)
    ui._at("Пропустить",Rect2(396,99,228,60),ui._skip_dialog)

static func skip_dialog(ui) -> void:
    ui.dialog_line = ui.story.DIALOGUE.size()-1
    ui._advance_dialog()

static func advance_dialog(ui) -> void:
    if ui.dialog_line + 1 < ui.story.DIALOGUE.size():
        ui.dialog_line += 1
        ui._render()
    else:
        ui.story.stage = 1
        if ui.story._save():ui.go("yard")
        else:
            ui.story.stage = 0
            ui._text(ui.list,ui.story.save_status)

static func search(ui, index: int) -> void:
    if ui.busy or ui.page!="yard":return
    var pile := "Pile%d" % (index+1)
    if ui.story.remaining[pile].is_empty():return
    var before: int = ui.story.items.size()
    var feedback: String = ui.story.search(pile)
    if ui.story.items.size()==before:
        ui._notice(feedback)
        return
    var part: Dictionary = ui.story.items.back()
    ui.busy = true
    var heap: TextureRect = ui.heaps[index]
    var x := heap.position.x
    var tween := heap.create_tween()
    for shift in [8,-6,4,0]:tween.tween_property(heap,"position:x",x+shift,.055)
    tween.tween_callback(ui._found.bind(index,part))

static func found(ui, index: int,part: Dictionary) -> void:
    ui.busy = false
    ui._render()
    var origin: Vector2 = ui.heaps[index].position + Vector2(70,0)
    var dust := CPUParticles2D.new()
    ui.frame.add_child(dust)
    dust.position = origin+Vector2(45,76)
    dust.one_shot = true
    dust.amount = 16
    dust.explosiveness = 1.0
    dust.lifetime = .42
    dust.direction = Vector2.UP
    dust.spread = 81
    dust.gravity = Vector2(0,125)
    dust.initial_velocity_min = 75
    dust.initial_velocity_max = 180
    dust.scale_amount_min = 3
    dust.scale_amount_max = 7
    dust.color = Color("#eaca8dab")
    dust.finished.connect(dust.queue_free)
    dust.emitting = true
    var icon := TextureRect.new()
    icon.texture = Yard.TEXTURES.get(part.id,ui.hud._icon(ui.hud._part_icon(part.id),Color("#ffe294")))
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.frame.add_child(icon)
    icon.size = Vector2(86,86)
    icon.position = origin
    var fly := icon.create_tween()
    fly.tween_property(icon,"position",origin-Vector2(0,60),.16)
    fly.tween_property(icon,"position",Vector2(124,ui.frame.size.y-105),.47).set_trans(Tween.TRANS_QUAD)
    fly.parallel().tween_property(icon,"scale",Vector2.ONE*.45,.47)
    fly.tween_callback(icon.queue_free)
    if part.id=="metal":
        ui._notice("Металлолом принимают на заводе переработки")
        return
    var value: int = ui.story.market_sale_price(part)
    var quality := "%d%%" % part.condition
    var best: int = ui.story.component_condition(part.id)
    if best>0 and part.condition>best:quality = "%d → %d%%" % [best,part.condition]
    ui._notice("%s · %s · %d ₽" % [part.name,quality,value])

