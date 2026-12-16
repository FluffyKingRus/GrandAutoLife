extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.
const Metal=preload("res://ui/metal.gd")
const Studio=preload("res://ui/studio/atlas.gd")
const TouchScroll=preload("res://ui/touch_scroll.gd")
const Market=preload("res://locations/market/market_view.gd")

static func run_layout(ui) -> void:
    var factor = minf(ui.size.x / ui.FRAME.x, ui.size.y / ui.FRAME.y)
    ui.frame.scale = Vector2.ONE * factor
    if factor <= 0:return
    var extra = maxf(0.0, ui.size.y / factor - ui.FRAME.y)
    ui.frame.size = Vector2(ui.FRAME.x,ui.FRAME.y+extra)
    ui.frame.position = Vector2((ui.size.x-ui.FRAME.x*factor)*0.5,0)
    for child: Control in ui.frame.get_children():
        if child.has_meta("master"):
            Studio.arrange(child,ui.frame.size.y-101.)
            continue
        if child.has_meta("dock"):
            child.position=Vector2(0,ui.frame.size.y-101.)
            child.scale=Vector2.ONE*(640./992.)
            continue
        if not child.has_meta("layout_y"):child.set_meta("layout_y",child.position.y)
        var y = float(child.get_meta("layout_y"))
        if child.has_meta("hero"):
            child.size.y=314.+extra*.33
        elif child.has_meta("body"):
            child.position.y=384.+extra*.33
            child.size.y=458.+extra*.67
        elif child.has_meta("stretch"):
            child.size.y = float(child.get_meta("stretch"))+extra
        elif child.has_meta("anchor"):
            child.position.y = y + extra * float(child.get_meta("anchor"))
        elif child.name == "Foreground":
            child.size.y = 392.0+extra
        elif y >= 568.0:
            child.position.y = y + extra * clampf((y-450.0)/360.0,0,1)

    if ui.page == "town":ui._place_markers()
    elif ui.page == "market":Market.layout(ui,extra)

static func run_button(ui, parent: Control, caption: String, action: Callable, primary := false) -> Button:
    var button: Button = ui.hud._button(caption, action, "", primary)
    button.custom_minimum_size = Vector2(0,60)
    button.add_theme_font_size_override("font_size",24)
    if parent is VBoxContainer and not caption.is_empty():
        button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        button.add_theme_font_size_override("font_size",22)
        var icon_id = Metal.icon_for(caption)
        if icon_id!="":
            button.icon=ui.hud._icon(icon_id,ui.hud.INK if primary else Metal.AMBER)
            button.expand_icon=true
            button.add_theme_constant_override("icon_max_width",32)
    parent.add_child(button)
    return button

static func run_at(ui, caption: String, rect: Rect2, action: Callable, primary := false) -> Button:
    var button = ui._button(ui.frame,caption,action,primary)
    button.position = rect.position
    button.size = rect.size
    return button

static func run_text(ui, parent: Control, caption: String, points := 25) -> Label:
    var node: Label = ui.hud._label(caption,points)
    node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(node)
    return node

static func run_panel(ui, rect: Rect2) -> PanelContainer:
    var panel = PanelContainer.new()
    panel.add_theme_stylebox_override("panel",Metal.skin("panel"))
    ui.frame.add_child(panel)
    panel.position = rect.position
    panel.size = rect.size
    return panel

static func run_card(ui, rect: Rect2, title: String) -> void:
    var panel = ui._panel(rect)
    ui.sheet = TouchScroll.new()
    panel.add_child(ui.sheet)
    ui.sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    ui.list = VBoxContainer.new()
    ui.list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ui.list.add_theme_constant_override("separation",10)
    ui.sheet.add_child(ui.list)
    var title_label = ui._text(ui.list,title,29)
    title_label.add_theme_font_override("font",Metal.BOLD)
    title_label.modulate=Metal.AMBER

static func run_head(ui, back: String, next: String, override_back := Callable()) -> void:
    var action = override_back if override_back.is_valid() else ui.go.bind(next)
    if ui.page=="town":
        back = "Ур. %d" % ui.player.level
        action = ui.go.bind("profile")
    var left = ui._at(back,Rect2(14,8,174,88) if ui.page=="town" else Rect2(14,14,174,66),action)
    if ui.page=="town":
        left.text=""
        left.accessibility_name="Уровень, опыт и репутация · Профиль"
        var badge_icon = TextureRect.new()
        badge_icon.texture=preload("res://ui/studio/badge.svg")
        badge_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        badge_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        badge_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
        left.add_child(badge_icon)
        badge_icon.position=Vector2(9,5)
        badge_icon.size=Vector2(42,40)
        var xp_label: Label = ui.hud._label("",18)
        xp_label.name="XPValue"
        xp_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
        xp_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        left.add_child(xp_label)
        xp_label.position=Vector2(53,8)
        xp_label.size=Vector2(112,32)
        var bar = ProgressBar.new()
        bar.name = "Experience"
        bar.show_percentage = false
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        bar.add_theme_stylebox_override("background",ui.hud._box(Color("#161311"),Color.TRANSPARENT,0,3))
        bar.add_theme_stylebox_override("fill",ui.hud._box(Color("#ffce64"),Color.TRANSPARENT,0,3))
        for style in ["background","fill"]:
            bar.get_theme_stylebox(style).set_content_margin_all(0)
        left.add_child(bar)
        bar.position = Vector2(16,46)
        bar.size = Vector2(142,5)
        ui.progress_button = left
        Studio.caption(left,str(ui.player.level),Rect2(9,5,42,40),22,Metal.AMBER,true).name="Rank"
        var rep_label: Label = ui.hud._label("",14,Color("#9bcdb1"))
        rep_label.name="ReputationValue"
        rep_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
        rep_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        left.add_child(rep_label)
        rep_label.position=Vector2(8,53)
        rep_label.size=Vector2(158,20)
        var rep_bar = ProgressBar.new()
        rep_bar.name="Reputation"
        rep_bar.show_percentage=false
        rep_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
        rep_bar.add_theme_stylebox_override("background",ui.hud._box(Color("#161311"),Color.TRANSPARENT,0,3))
        rep_bar.add_theme_stylebox_override("fill",ui.hud._box(Color("#83bd9c"),Color.TRANSPARENT,0,3))
        for style in ["background","fill"]:
            rep_bar.get_theme_stylebox(style).set_content_margin_all(0)
        left.add_child(rep_bar)
        rep_bar.position=Vector2(16,76)
        rep_bar.size=Vector2(142,5)
    ui.clock_label = ui._text(ui._panel(Rect2(197,8,196,88) if ui.page=="town" else Rect2(197,14,196,66)),"",20)
    ui.clock_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ui.clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ui._update_clock()
    if ui.page=="town":
        ui.money = ui._currency(8,"coins","Пополнить баланс")
        ui.v_balance = ui._currency(52,"vossen","Пополнить V")
        return
    ui.money = ui._text(ui._panel(Rect2(402,14,224,66)),"",26)
    ui.money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func run_currency(ui, y:int,id:String,caption:String) -> Label:
    var row=HBoxContainer.new()
    ui._panel(Rect2(401,y,225,44)).add_child(row)
    var icon=TextureRect.new()
    icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.custom_minimum_size.x=30
    icon.texture=Studio.crop(Studio.CAR,Rect2(673,15,45,46)) if id=="coins" else ui.hud._icon(id,Metal.AMBER)
    row.add_child(icon)
    var value=ui._text(row,"",20)
    value.autowrap_mode=TextServer.AUTOWRAP_OFF
    value.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    value.add_theme_font_override("font",Metal.BOLD)
    var plus=ui._button(row,"+",ui._show_reward_info,true)
    plus.add_theme_font_size_override("font_size",18)
    plus.custom_minimum_size=Vector2(36,32)
    plus.accessibility_name=caption
    return value

static func run_update_clock(ui) -> void:
    if is_instance_valid(ui.clock_label):
        ui.last_minute = floori(ui.story.economy.seconds*6.0)
        ui.clock_label.text = ("Возраст · %d лет\n" % ui.player.age if ui.page=="town" else "") + ui.story.economy.clock_text()

static func run_update_reputation(ui) -> void:
    if not is_instance_valid(ui.progress_button):return
    var rank: int = ui.story.career.rank(ui.story)
    var limits: Array = ui.story.Career.LIMIT
    var rep: int = ui.story.reputation
    var rep_bar = ui.progress_button.get_node("Reputation") as ProgressBar
    var rep_label = ui.progress_button.get_node("ReputationValue") as Label
    var goal: int = limits[mini(rank+1,limits.size()-1)]
    var floor_value: int = limits[rank] if rank<limits.size()-1 else 0
    rep_bar.max_value=maxi(1,goal-floor_value)
    rep_bar.value=clampi(rep-floor_value,0,int(rep_bar.max_value))
    var caption = "Репутация %d" % rep
    if rep_label.text!=caption:rep_label.text=caption
    ui.progress_button.tooltip_text="%s · %d / %d" % [ui.story.Career.RANKS[rank],rep,goal]

static func run_wallet(ui) -> void:
    if is_instance_valid(ui.progress_button):
        var bar = ui.progress_button.get_node("Experience") as ProgressBar
        bar.max_value = ui.player.xp_goal
        bar.value = ui.player.xp
        ui.progress_button.get_node("Rank").text=str(ui.player.level)
        ui.progress_button.get_node("XPValue").text = "%d/%d XP" % [ui.player.xp,ui.player.xp_goal]
        ui._update_reputation()
    if ui.observed_level > 0 and ui.player.level > ui.observed_level:
        if ui.LEVEL_LINES.has(ui.player.level):ui._speak(ui.LEVEL_LINES[ui.player.level])
        var notice = ui.hud._label("НОВЫЙ УРОВЕНЬ  ·  %d" % ui.player.level,30) as Label
        ui.get_parent().add_child(notice)
        notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
        notice.position.y = 96
        notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var fade = notice.create_tween()
        fade.tween_interval(2.4)
        fade.tween_property(notice,"modulate:a",0.0,0.5)
        fade.tween_callback(notice.queue_free)
    ui.observed_level = ui.player.level
    if is_instance_valid(ui.money):
        if is_instance_valid(ui.v_balance):
            ui.v_balance.text=str(ui.player.vossens)+" V"
            ui.money.text=Metal.amount(ui.player.rubles)
            ui.money.add_theme_font_size_override("font_size",15 if ui.money.text.length()>9 else 20)
            return
        if ui.page in ["details","profile","vehicle","heat","site","bay"]:
            ui.money.text=Metal.amount(ui.player.rubles)
            ui.money.add_theme_font_size_override("font_size",19 if ui.money.text.length()>9 else 23)
            return
        ui.money.add_theme_font_size_override("font_size",15 if ui.player.rubles >= 100000 else 18)
        ui.money.text = "%s ₽  ·  %d V\nРепутация %d" % [ui.player.rubles,ui.player.vossens,ui.story.reputation]

static func run_icon_button(ui, button: Button,id: String,caption: String) -> void:
    button.icon = ui.hud._icon(id,Color("#ffcb61"))
    button.expand_icon = true
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.add_theme_constant_override("icon_max_width",38)
    button.accessibility_name = caption

static func run_notice(ui, message: String) -> void:
    if is_instance_valid(ui.last_notice):ui.last_notice.queue_free()
    var panel = ui._panel(Rect2(50,90,540,70))
    ui.last_notice = panel
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var label = ui._text(panel,message,22)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var tween = panel.create_tween()
    tween.tween_interval(1.5)
    tween.tween_property(panel,"modulate:a",0,.25)
    tween.tween_callback(panel.queue_free)

static func run_show_reward_info(ui) -> void:
    ui.result = "Скоро можно будет заработать денежек всего лишь за просмотр рекламы"
    ui._render()

