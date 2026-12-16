extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.
const Metal=preload("res://ui/metal.gd")
const Yard=preload("res://locations/scrapyard/yard_view.gd")

static func run_start(ui) -> void:
    if ui.start_with_prologue and str(ui.story.profile.name).is_empty() and not ui.story.save_blocked and not ui.story.prologue_complete:
        ui._start_prologue()
        return
    if ui.start_with_prologue and ui.story.prologue_complete and str(ui.story.profile.name).is_empty():
        ui.go("intro")
        return
    ui.go("town")
    if str(ui.story.profile.name).is_empty():
        ui.new_profile = true
        ui._open_external("Создание персонажа","profile","town")

static func run_start_prologue(ui) -> void:
    ui.page = "prologue"
    ui.story.location = ui.page
    ui.external = false
    ui.hide()
    ui.world.hide()
    ui.world.get_node("GameAudio").silence()
    ui.world.process_mode = Node.PROCESS_MODE_DISABLED
    var ride = load("res://prologue/ride.gd").new()
    ride.name = "Prologue"
    ride.process_mode = Node.PROCESS_MODE_ALWAYS
    ride.finished.connect(ui._arrive_in_town, Object.CONNECT_ONE_SHOT)
    ui.get_parent().add_child(ride)
    ui.hud.process_mode = Node.PROCESS_MODE_ALWAYS
    ui.hud.prologue_car = ride
    ui.hud.set_driving(true)
    ui.hud.cockpit.setup_ride(true)
    ui.hud.show()

static func run_arrive_in_town(ui) -> void:
    ui.hud.hide()
    ui.hud.set_driving(false)
    ui.hud.cockpit.setup_ride(false)
    ui.hud.prologue_car = null
    ui.hud.process_mode = Node.PROCESS_MODE_INHERIT
    ui.world.process_mode = Node.PROCESS_MODE_INHERIT
    ui.world.camera.make_current()
    ui.player.vossens = 0
    ui.story.prologue_complete = true
    ui.story._save()
    ui.show()
    ui._start()

static func run_speak(ui, line: String) -> void:
    if not ui.story.sound_enabled or DisplayServer.get_name()=="headless":return
    var voices = DisplayServer.tts_get_voices_for_language("ru")
    if not voices.is_empty():
        ui.speaking_intro = ui.page=="intro"
        DisplayServer.tts_speak(line,voices[0],85,1.0,1.0,0,true)

static func run_intro(ui) -> void:
    var subtitle = ui._text(ui._panel(Rect2(24,714,592,154)),"",24)
    ui._at("Пропустить",Rect2(418,24,198,62),ui._finish_intro)
    var stops = [ui.places[0].center,ui.places[1].center,ui.places[3].center,ui.places[4].center,
        ui.places[5].center,ui.story.trade.sites["АЗС"],ui.market_site.global_position,ui._yard_center()]
    var lines = ["В Заколдобино полно предприятий. Только взгляни, до чего их довели!",
        "У сервиса краска облезла, станки еле дышат. Хозяина бы сюда…",
        "А что, если ты возьмёшься за дело? Накопишь денег и купишь свой первый бизнес.",
        "Обновляй оборудование, нанимай людей, налаживай поставки. Сюда на завод вези металлолом.",
        "Приведи фасады в порядок, смени вывески. Глядишь, и город преобразится!",
        "А пока у тебя ни машины, ни денег даже на бензин.",
        "На рынке найдутся запчасти. А где взять первый кузов?",
        "Знакомься — местная свалка. Хозяину как раз нужен помощник."]
    var mixer=ui.world.get_node("GameAudio")
    mixer.tour_sources={"market":Vector2(stops[6].x,stops[6].z),"yard":Vector2(stops[7].x,stops[7].z)}
    var cues=["splash","fit","bump","container","counter","fit","counter","search"]
    ui.tour = ui.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    for i in stops.size():
        ui.tour.tween_callback(subtitle.set_text.bind(lines[i]))
        ui.tour.tween_callback(ui._speak.bind(lines[i]))
        var stop: Vector3 = stops[i]
        ui.tour.tween_method(ui._tour_focus,ui.world._focus if i==0 else Vector2(stops[i-1].x,stops[i-1].z),Vector2(stop.x,stop.z),4.3)
        ui.tour.parallel().tween_method(ui._zoom_tour,ui.world._distance if i==0 else 89.,ui._yard_zoom() if i==stops.size()-1 else 89.,4.3)
        ui.tour.tween_callback(mixer.visit.bind(cues[i]))
        ui.tour.tween_interval(1.7)
    ui.tour.tween_callback(ui._finish_intro)

static func run_zoom_tour(ui, distance: float) -> void:
    ui.world._distance=distance
    ui.world._apply_camera()

static func run_yard_zoom(ui) -> float:
    return clampf(40.*ui.size.y/maxf(1.,ui.size.x),46.,110.)

static func run_yard_center(ui) -> Vector3:
    var floor_mesh = ui.yard_site.find_child("Garage_Floor",true,false) as MeshInstance3D
    var yard = ui.yard_site.find_child("Yard",true,false) as MeshInstance3D
    return floor_mesh.to_global(floor_mesh.get_aabb().get_center()).lerp(yard.to_global(yard.get_aabb().get_center()),.65)

static func run_move_preview(ui) -> void:
    ui._head("‹ Назад","drive",ui._leave_bay)
    ui._card(Rect2(24,320,592,520),"Переезд из Заколдобино")
    ui.sheet.get_parent().set_meta("anchor",1.)
    ui._text(ui.list,"Требуется 500 000 ₽  ·  "+("Доступно" if ui.player.rubles>=500000 else "Ещё "+Metal.amount(500000-ui.player.rubles)),21).modulate=Metal.AMBER
    ui.list.add_child(ui.hud._progress(ui.player.rubles,500000))
    var line = "Переезд в другой город станет доступен, когда ты накопишь 500 тыс. руб., иначе ты там скукожишься на картонке через пару месяцев"
    if ui.player.rubles >= 500000:
        line = "Ну надо же. А я думал, ты здесь до пенсии останешься. Собирайся! Ты можешь ещё тут подкопить денежек, пока не уехал, а то при первой же проверке прочешут все твои бизнесы, поймут, как ты тут работал, и отожмут всё без тебя"
    ui._text(ui.list,line,24)
    ui._button(ui.list,"Вернуться к машине",ui._leave_bay,true)

static func run_race_preview(ui) -> void:
    ui._head("‹ Назад","drive",ui._leave_bay)
    ui._card(Rect2(24,214,592,618),"Территория гонок")
    ui.sheet.get_parent().set_meta("stretch",618)
    ui._button(ui.list,"Вернуться к машине",ui._leave_bay,true)
    ui._text(ui.list,"Уровень %d · Гонки станут доступны после 7 уровня" % ui.player.level if ui.player.level < 7 else "Уровень %d · Территория гонок открыта" % ui.player.level,22)
    for caption in ["Ретро · уклоняйся от потока","Кольцо · обойди соперников","Дрифт · набирай очки за заносы","Драг · вовремя переключай передачи","Горы · продержись до переворота","Парковка · маневрируй в тесноте","Ночные гонки · уличные заезды","Слалом · огибай препятствия"]:
        ui._text(ui.list,caption,22)

static func run_tour_focus(ui, point: Vector2) -> void:
    ui.world._focus = point
    ui.world._apply_camera()

static func run_finish_intro(ui) -> void:
    if ui.page != "intro":return
    ui.tour.kill()
    ui.world.get_node("GameAudio").tour_fx.stop()
    if ui.speaking_intro:
        DisplayServer.tts_stop()
        ui.speaking_intro = false
    ui._clear()
    var center = ui._yard_center()
    ui.world._focus=Vector2(center.x,center.z)
    ui._zoom_tour(ui._yard_zoom())
    var target = ui._at("",Rect2(64,290,512,380),ui.enter_yard)
    target.name="YardTarget"
    target.modulate.a=0.
    target.set_meta("anchor",.5)
    var sign = ui._at("Свалка  ↓",Rect2(215,230,210,60),ui.enter_yard,true)
    sign.set_meta("anchor",.5)
    var pulse = sign.create_tween().set_loops()
    pulse.tween_property(sign,"modulate:a",.68,.7)
    pulse.tween_property(sign,"modulate:a",1.,.7)
    ui._at("Нажми на свалку",Rect2(70,822,500,78),ui.enter_yard,true).set_meta("anchor",1.)
    ui._layout()

static func run_initial_view(ui) -> void:
    # Centre the first view on the town's service district, east of the market.
    ui.world._focus = Vector2(-33,13)
    ui.world._distance = 158.0
    ui.world.call("_apply_camera")

