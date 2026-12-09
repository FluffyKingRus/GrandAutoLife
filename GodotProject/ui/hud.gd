extends Control
const TouchButton=preload("res://ui/touch_button.gd")
const Stick=preload("res://ui/joystick.gd")
const GOLD=Color("#e8b83d")
const INK=Color("#202223")
const LIGHT=Color("#f3f0e7")
const MUTED=Color("#b9b7b0")
const NAV=["Карта","Инвентарь","Авто","Задания","Магазин","Ещё"]
const ICONS={
 "map":"<path d='M4 5l5-2 6 3 5-2v15l-5 2-6-3-5 2zM9 3v15M15 6v15'/>",
 "bag":"<rect x='5' y='7' width='14' height='14' rx='2'/><path d='M9 7V5a3 3 0 016 0v2M5 12h14M10 15h4'/>",
 "car":"<path d='M4 12l2-6h12l2 6v7H4zM4 13h16M7 16h2M15 16h2M5 19v2M19 19v2'/>",
 "quest":"<rect x='6' y='4' width='12' height='17' rx='2'/><path d='M9 3h6v4H9zM9 11h6M9 15h6M9 18h4'/>",
 "shop":"<path d='M3 4h3l3 11h10l2-8H7'/><circle cx='10' cy='19' r='1.5'/><circle cx='18' cy='19' r='1.5'/>",
 "more":"<circle cx='6' cy='7' r='1.6'/><circle cx='12' cy='7' r='1.6'/><circle cx='18' cy='7' r='1.6'/><circle cx='6' cy='16' r='1.6'/><circle cx='12' cy='16' r='1.6'/><circle cx='18' cy='16' r='1.6'/>",
 "bell":"<path d='M5 17h14l-2-4V9a5 5 0 00-10 0v4zM10 20h4'/>",
 "settings":"<path d='M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2'/><circle cx='12' cy='12' r='7'/><circle cx='12' cy='12' r='2.5'/>",
 "person":"<circle cx='12' cy='7' r='4'/><path d='M4 21v-3a8 8 0 0116 0v3z'/>",
 "money":"<path d='M3 8l13-4 5 4-13 5zM3 8v7l5 4 13-5V8M8 13v6M12 6l5 5'/>",
 "gem":"<path d='M3 8l4-5h10l4 5-9 13zM3 8h18M7 3l5 18 5-18'/>",
 "compass":"<circle cx='12' cy='12' r='10'/><path d='M15 6l-2 8-7 4 4-8z'/>"
}
var world: Node3D
var player: CharacterBody3D
var top: HBoxContainer
var nav: HBoxContainer
var quest: PanelContainer
var camera_tools: VBoxContainer
var stick: Control
var overlay: PanelContainer
var overlay_body: VBoxContainer
var heading: Label
var tabs: Array[Button]=[]
var active:=0
var menu_open:=false
var compact:=false
var modal_shade: ColorRect
var main_group: Control
var close_button: Button
var current_page: String=""
var balance_label: Label
var premium_label: Label
func _ready() -> void:
    world=get_parent().get_parent() as Node3D
    player=world.get_node("Player") as CharacterBody3D
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme=_theme()
    main_group=Control.new()
    add_child(main_group)
    main_group.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _make_top()
    _make_quest()
    _make_nav()
    _make_tools()
    _make_overlay()
    resized.connect(_layout)
    _layout()
    _select(0)
    var args:=OS.get_cmdline_user_args()
    if not args.is_empty() and not ("--hud-view" in args or "--hud-menu-view" in args or "--character-view" in args):
        visible=false
    if "--hud-menu-view" in args:
        _select(1)
    if "--character-view" in args:
        world.set("_focus",Vector2(player.position.x,player.position.z))
        world.set("_distance",28.0)
        world.call("_apply_camera")
    print("HUD_READY tabs=6")
func _box(fill: Color,border: Color,thickness: int=2,radius: int=13) -> StyleBoxFlat:
    var s:=StyleBoxFlat.new()
    s.bg_color=fill
    s.border_color=border
    s.set_border_width_all(thickness)
    s.set_corner_radius_all(radius)
    s.content_margin_left=15
    s.content_margin_right=15
    s.content_margin_top=10
    s.content_margin_bottom=10
    s.shadow_color=Color(0,0,0,.32)
    s.shadow_size=4
    s.shadow_offset=Vector2(0,3)
    return s
func _theme() -> Theme:
    var t:=Theme.new()
    t.default_font_size=29
    t.set_color("font_color","Label",LIGHT)
    t.set_stylebox("panel","PanelContainer",_box(Color(.115,.12,.125,.94),Color("#817b69")))
    t.set_stylebox("normal","Button",_box(Color("#292b2d"),Color("#727067")))
    t.set_stylebox("hover","Button",_box(Color("#3a3831"),GOLD,3))
    t.set_stylebox("pressed","Button",_box(GOLD,Color("#f9dc85"),2))
    t.set_stylebox("disabled","Button",_box(Color("#404244"),Color("#66686a")))
    t.set_stylebox("focus","Button",_box(Color(0,0,0,0),GOLD,3))
    t.set_color("font_color","Button",LIGHT)
    t.set_color("font_hover_color","Button",LIGHT)
    t.set_color("font_pressed_color","Button",INK)
    t.set_color("font_disabled_color","Button",MUTED)
    t.set_stylebox("background","ProgressBar",_box(Color("#151718"),Color("#55564e"),1,7))
    t.set_stylebox("fill","ProgressBar",_box(GOLD,GOLD,0,7))
    t.set_constant("separation","HBoxContainer",8)
    t.set_constant("separation","VBoxContainer",8)
    return t
func _icon(id: String,c: Color=LIGHT) -> Texture2D:
    var s: String=ICONS.get(id,ICONS["more"])
    var svg: String="<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 24 24' fill='none' stroke='#"+c.to_html(false)+"' stroke-width='1.8' stroke-linejoin='round' stroke-linecap='round'>"+s+"</svg>"
    var img:=Image.new()
    img.load_svg_from_string(svg)
    return ImageTexture.create_from_image(img)
func _label(text: String,font_size: int=29,c: Color=LIGHT) -> Label:
    var l:=Label.new()
    l.text=text
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",c)
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return l
func _button(text: String,action: Callable,id: String="",gold: bool=false) -> Button:
    var b:=TouchButton.new() as Button
    b.text=text
    b.custom_minimum_size=Vector2(76,64)
    if id!="":
        b.icon=_icon(id,INK if gold else LIGHT)
        b.expand_icon=true
        b.add_theme_constant_override("icon_max_width",42)
    if gold:
        b.theme_type_variation="GoldButton"
        theme.set_type_variation("GoldButton","Button")
        theme.set_stylebox("normal","GoldButton",_box(GOLD,Color("#f4d681")))
        theme.set_stylebox("hover","GoldButton",_box(Color("#f4cf67"),Color("#fff0b0"),3))
        theme.set_stylebox("pressed","GoldButton",_box(Color("#ba8d26"),Color("#c79c3e")))
        for key in ["font_color","font_hover_color","font_pressed_color"]:
            theme.set_color(key,"GoldButton",INK)
    b.pressed.connect(action)
    return b
func _panel(parent: Node,id: String) -> PanelContainer:
    var p:=PanelContainer.new()
    p.name=id
    parent.add_child(p)
    return p
func _progress(value: float,total: float) -> ProgressBar:
    var p:=ProgressBar.new()
    p.max_value=total
    p.value=value
    p.show_percentage=false
    p.custom_minimum_size=Vector2(0,14)
    p.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return p
func _make_top() -> void:
    top=HBoxContainer.new()
    top.name="TopHUD"
    top.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.add_child(top)
    var logo:=_panel(top,"Logo")
    var rich:=RichTextLabel.new()
    rich.bbcode_enabled=true
    rich.text="[b][i]Grand[color=#e8b83d]Auto[/color]Life[/i][/b]"
    rich.fit_content=true
    rich.scroll_active=false
    rich.custom_minimum_size=Vector2(228,0)
    rich.mouse_filter=Control.MOUSE_FILTER_IGNORE
    rich.add_theme_font_size_override("normal_font_size",30)
    rich.add_theme_font_size_override("bold_italics_font_size",30)
    logo.add_child(rich)
    var profile:=_panel(top,"Profile")
    var line:=HBoxContainer.new()
    profile.add_child(line)
    line.add_child(_button("",func():_open("Профиль"),"person"))
    var stats:=VBoxContainer.new()
    stats.custom_minimum_size.x=208
    line.add_child(stats)
    stats.add_child(_label("Ур. 1  •  18 лет",28))
    stats.add_child(_progress(float(player.get("xp")),float(player.get("xp_goal"))))
    stats.add_child(_label("0 / 100 XP",21,MUTED))
    var money:=_panel(top,"Rubles")
    var m:=HBoxContainer.new()
    money.add_child(m)
    var mi:=TextureRect.new()
    mi.texture=_icon("money",Color("#79b46a"))
    mi.custom_minimum_size=Vector2(44,44)
    mi.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    mi.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    mi.mouse_filter=Control.MOUSE_FILTER_IGNORE
    m.add_child(mi)
    balance_label=_label(str(player.get("rubles"))+" ₽",32)
    m.add_child(balance_label)
    m.add_child(_button("+",func():_open("Магазин"),"",true))
    var premium:=_panel(top,"Vossens")
    var v:=HBoxContainer.new()
    premium.add_child(v)
    var gem:=TextureRect.new()
    gem.texture=_icon("gem",Color("#42b8e5"))
    gem.custom_minimum_size=Vector2(44,44)
    gem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    gem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    gem.mouse_filter=Control.MOUSE_FILTER_IGNORE
    v.add_child(gem)
    premium_label=_label(str(player.get("vossens")),32)
    v.add_child(premium_label)
    v.add_child(_button("+",func():_open("Магазин"),"",true))
    top.add_child(_button("",func():_open("Уведомления"),"bell"))
    top.add_child(_button("",func():_open("Настройки"),"settings"))
func _make_quest() -> void:
    quest=_panel(main_group,"QuestCard")
    var v:=VBoxContainer.new()
    quest.add_child(v)
    var title:=_button("Первые детали  ›",func():_select(3),"quest")
    v.add_child(title)
    var l:=_label("Начало истории на свалке",24,MUTED)
    v.add_child(l)
    v.add_child(_label("Задание ещё не активировано",21,MUTED))
func _make_nav() -> void:
    nav=HBoxContainer.new()
    nav.name="BottomMenu"
    nav.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.add_child(nav)
    for i in range(NAV.size()):
        var id: String=["map","bag","car","quest","shop","more"][i]
        var b:=_button("",_select.bind(i))
        b.name="Tab"+str(i)
        b.custom_minimum_size=Vector2(164,112)
        b.toggle_mode=true
        var col:=VBoxContainer.new()
        col.mouse_filter=Control.MOUSE_FILTER_IGNORE
        b.add_child(col)
        col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        col.offset_top=10
        col.offset_bottom=-8
        col.alignment=BoxContainer.ALIGNMENT_CENTER
        var icon:=TextureRect.new()
        icon.name="Icon"
        icon.texture=_icon(id)
        icon.custom_minimum_size=Vector2(48,48)
        icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
        col.add_child(icon)
        var name_label:=_label(NAV[i],25)
        name_label.name="Caption"
        name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        col.add_child(name_label)
        nav.add_child(b)
        tabs.append(b)
func _make_tools() -> void:
    stick=Stick.new()
    stick.name="Joystick"
    main_group.add_child(stick)
    stick.connect("direction_changed",Callable(player,"set_joystick"))
    camera_tools=VBoxContainer.new()
    camera_tools.name="CameraTools"
    camera_tools.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.add_child(camera_tools)
    var compass:=_button("N 035°",Callable(world,"_reset_yaw"),"compass")
    compass.add_theme_font_size_override("font_size",26)
    compass.custom_minimum_size=Vector2(224,64)
    compass.name="Compass"
    camera_tools.add_child(compass)
    world.set("_compass",compass)
    camera_tools.add_child(_button("+",func():world.call("_zoom",.87)))
    camera_tools.add_child(_button("−",func():world.call("_zoom",1.15)))
    camera_tools.add_child(_button("",_locate_player,"person"))
func _locate_player() -> void:
    world.set("_focus",Vector2(player.position.x,player.position.z))
    world.set("_distance",38.0)
func _make_overlay() -> void:
    modal_shade=ColorRect.new()
    modal_shade.name="ModalShade"
    modal_shade.color=Color(0,0,0,.46)
    modal_shade.mouse_filter=Control.MOUSE_FILTER_STOP
    add_child(modal_shade)
    modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay=_panel(self,"MenuPanel")
    overlay_body=VBoxContainer.new()
    overlay.add_child(overlay_body)
    overlay.hide()
    modal_shade.hide()
func _select(index: int) -> void:
    active=clampi(index,0,NAV.size()-1)
    for i in range(tabs.size()):
        var b:=tabs[i]
        b.set_pressed_no_signal(i==active)
        var col:=b.get_child(0)
        var icon:=col.get_node("Icon") as TextureRect
        var caption:=col.get_node("Caption") as Label
        var tint:=INK if i==active else LIGHT
        icon.texture=_icon(["map","bag","car","quest","shop","more"][i],tint)
        caption.add_theme_color_override("font_color",tint)
    if active==0:
        _close()
    else:
        _open(NAV[active])
func _open(page: String) -> void:
    menu_open=true
    current_page=page
    player.set("controls_enabled",false)
    stick.call("cancel")
    for child in overlay_body.get_children():
        overlay_body.remove_child(child)
        child.queue_free()
    var row:=HBoxContainer.new()
    overlay_body.add_child(row)
    heading=_label(page,39,GOLD)
    heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    row.add_child(heading)
    close_button=_button("×",func():_select(0))
    row.add_child(close_button)
    var lines: Array[String]=[]
    match page:
        "Инвентарь": lines=["Инвентарь пуст.","Здесь будут найденные запчасти, ресурсы и вещи."]
        "Авто": lines=["У тебя пока нет автомобиля.","Первую машину предстоит собрать на свалке."]
        "Задания": lines=["Глава 01 · Заколдобино","Первые детали","Сюжетные задания пока не активированы."]
        "Магазин": lines=["0 ₽   •   20 Воссенов","Покупки и пополнение пока недоступны."]
        "Уведомления": lines=["Новых уведомлений нет."]
        "Профиль": lines=["Главный герой · 18 лет","Уровень 1 · 0 / 100 XP","0 ₽ · 20 Воссенов","Настройка внешности и имени — в следующем этапе."]
        "Ещё":
            overlay_body.add_child(_button("Профиль",func():_open("Профиль"),"person"))
            overlay_body.add_child(_button("Уведомления",func():_open("Уведомления"),"bell"))
            overlay_body.add_child(_button("Настройки",func():_open("Настройки"),"settings"))
        "Настройки":
            var follow:=_button("Камера следует за героем: "+("да" if bool(player.get("follow_camera")) else "нет"),func():
                player.set("follow_camera",not bool(player.get("follow_camera")))
                _open("Настройки"))
            overlay_body.add_child(follow)
            overlay_body.add_child(_button("Исходный ракурс",func():world.call("_reset_yaw"),"compass"))
            overlay_body.add_child(_button("Найти героя",_locate_player,"person"))
            lines=["ПК: WASD / стрелки — ходьба; Q/E — поворот.","Телефон: джойстик, поворот и зум двумя пальцами."]
    for value in lines:
        var l:=_label(value,27)
        l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        overlay_body.add_child(l)
    main_group.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
    modal_shade.show()
    overlay.show()
    _layout()
    close_button.grab_focus()
func _close() -> void:
    menu_open=false
    current_page=""
    modal_shade.hide()
    overlay.hide()
    main_group.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_ENABLED
    player.set("controls_enabled",true)
func _layout() -> void:
    if not is_instance_valid(top):return
    var w:=size.x
    var h:=size.y
    if w<10 or h<10:return
    var portrait:=w/h<1.0
    var margin:=32.0 if portrait else 24.0
    top.position=Vector2(margin,margin)
    top.size=Vector2.ZERO
    quest.position=Vector2(margin,top.position.y+top.get_combined_minimum_size().y+16)
    quest.size=Vector2.ZERO
    var n:=nav.get_combined_minimum_size()
    nav.position=Vector2((w-n.x)*.5,h-margin-n.y)
    nav.size=n
    var diameter:=244.0 if portrait else 196.0
    stick.size=Vector2(diameter,diameter)
    stick.position=Vector2(margin,h-margin-diameter-(n.y+20 if portrait else 0))
    var ct:=camera_tools.get_combined_minimum_size()
    camera_tools.size=ct
    camera_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
    camera_tools.offset_right=-margin
    camera_tools.offset_left=-margin-ct.x
    camera_tools.offset_bottom=-margin-(n.y+20 if portrait else 0)
    camera_tools.offset_top=camera_tools.offset_bottom-ct.y
    if is_instance_valid(overlay):
        var ow:=minf(w-2*margin,920)
        overlay.size=Vector2(ow,maxf(320,overlay.get_combined_minimum_size().y))
        overlay.position=(size-overlay.size)*.5
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and menu_open:
        _select(0)
        get_viewport().set_input_as_handled()
