extends Control
const TouchButton=preload("res://ui/touch_button.gd")
const TouchName=preload("res://ui/touch_name.gd")
const RegionWheel=preload("res://ui/region_wheel.gd")
const HeroPreview=preload("res://ui/hero_preview.gd")
const Regions=preload("res://game/regions.gd")
const Metal=preload("res://ui/metal.gd")
const GOLD=Color("#ffcb53")
const INK=Color("#202223")
const LIGHT=Color("#f3f0e7")
const MUTED=Color("#b9b7b0")
const NAV=["Карта","Инвентарь","Авто","Задания","Магазин","Ещё"]
const ICONS={
 "phone":"<rect x='6' y='2' width='12' height='20' rx='2' transform='rotate(12 12 12)'/><path d='M9 18h2'/>",
 "exit":"<path d='M2 14v-4l2-5h10l2 5M3 10h13l2 2M2 15h7M3 15v2M5 12h2M11 17h11m-4-4 4 4-4 4'/>",
 "arrows":"<path d='M1 12l5-5v3.5h5v3H6V17zm22 0-5-5v3.5h-5v3h5V17z' fill='#ffcc52' stroke='none'/>",
 "left_drive":"<path d='M2 12l9-8v6h11v4H11v6z' fill='#ffbc30' stroke='none'/>",
 "right_drive":"<path d='M22 12l-9-8v6H2v4h11v6z' fill='#ffbc30' stroke='none'/>",
 "lamp":"<path d='M12 5Q22 4 22 12T12 19ZM2 6h7M1 10h8M1 14h8M2 18h7'/>",
 "steer":"<circle cx='12' cy='12' r='10'/><circle cx='12' cy='12' r='2'/><path d='M2 10q10 -4 20 0M3 11q8 1 8 11m10-11q-8 1-8 11'/>",
 "city":"<path d='M2 21h20M4 20V9h5m0 11V3h7v17m0-9h4v9M12 7h1m-1 4h1m-1 4h1'/>",
 "shield":"<path d='M12 2l9 4v7q0 6-9 9-9-3-9-9V6zM8 11l3 3 5-6'/>",
 "drop":"<path d='M12 2C10 6 5 11 5 15a7 7 0 0 0 14 0C19 11 14 6 12 2ZM8 15q0 3 3 3'/>",
 "tool":"<path d='M21 7a6 6 0 0 1-8 7l-7 7a3 3 0 0 1-4-4l7-7a6 6 0 0 1 7-8l-4 4 5 5z'/>",
 "up":"<path d='M4 20v-6h3v6zm6 0V9h3v11zm6 0V3h3v17z'/>",
 "case":"<rect x='2' y='7' width='20' height='14' rx='2'/><path d='M8 7V3h8v4M2 12h20m-10 0v3'/>",
 "coins":"<ellipse cx='11' cy='6' rx='8' ry='3'/><path d='M3 6v11c0 5 16 5 16 0V6M3 10c0 5 16 5 16 0M3 14c0 5 16 5 16 0'/>",
 "store":"<path d='M3 9l2-6h14l2 6q0 5-6 2-3 3-6 0-6 3-6-2ZM5 13v8h14v-8M9 21v-6h6v6M9 4v6m6-6v6'/>",
 "hook":"<path d='M8 2h8v7H8zM12 9v4a4 4 0 1 1-4 4'/>",
 "house":"<path d='M2 11L12 3l10 8M5 10v11h14V10M10 21v-7h4v7'/>",
 "horn":"<g transform='rotate(-25 12 12)'><circle cx='5' cy='12' r='3.7'/><path d='M9 11h3q4 0 7-5v12q-3-5-7-5H9M22 9v6'/></g>",
 "handbrake":"<circle cx='12' cy='12' r='7.4'/><path d='M4 5a10.7 10.7 0 0 0 0 14M20 5a10.7 10.7 0 0 1 0 14M10 16V8h2.5a2.4 2.4 0 0 1 0 4.8H10'/>",
 "search":"<circle cx='10' cy='10' r='7'/><path d='M15 15l6 6'/>",
 "map":"<path d='M4 5l5-2 6 3 5-2v15l-5 2-6-3-5 2zM9 3v15M15 6v15'/>",
 "bag":"<rect x='5' y='7' width='14' height='14' rx='2'/><path d='M9 7V5a3 3 0 016 0v2M5 12h14M10 15h4'/>",
 "car":"<path d='M4 12l2-6h12l2 6v7H4zM4 13h16M7 16h2M15 16h2M5 19v2M19 19v2'/>",
 "tags":"<path d='M3 4h9l9 9-8 8-10-10z'/><circle cx='8' cy='9' r='1'/>",
 "smart":"<path d='M2 5h8l10 10-7 7L2 11zM17 2v8M13 6h8'/><circle cx='7' cy='10' r='1'/>",
 "hidden":"<path d='M3 3l18 18M8 4h4l9 9-2 2M4 8v4l9 9 2-2'/>",
 "quest":"<rect x='6' y='4' width='12' height='17' rx='2'/><path d='M9 3h6v4H9zM9 11h6M9 15h6M9 18h4'/>",
 "shop":"<path d='M3 4h3l3 11h10l2-8H7'/><circle cx='10' cy='19' r='1.5'/><circle cx='18' cy='19' r='1.5'/>",
 "more":"<circle cx='6' cy='7' r='1.6'/><circle cx='12' cy='7' r='1.6'/><circle cx='18' cy='7' r='1.6'/><circle cx='6' cy='16' r='1.6'/><circle cx='12' cy='16' r='1.6'/><circle cx='18' cy='16' r='1.6'/>",
 "bell":"<path d='M5 17h14l-2-4V9a5 5 0 00-10 0v4zM10 20h4'/>",
 "settings":"<path d='M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2'/><circle cx='12' cy='12' r='7'/><circle cx='12' cy='12' r='2.5'/>",
 "person":"<circle cx='12' cy='7' r='4'/><path d='M4 21v-3a8 8 0 0116 0v3z'/>",
 "money":"<path d='M3 8l13-4 5 4-13 5zM3 8v7l5 4 13-5V8M8 13v6M12 6l5 5'/>",
 "vossen":"<circle cx='12' cy='12' r='10.2' fill='#252728' stroke='#888b90' stroke-width='2.1'/><circle cx='12' cy='12' r='7.3' fill='#333537' stroke-width='1.3'/><circle cx='12' cy='12' r='2.1' fill='#e8b83d'/><path d='M12 9.8L10.8 5.2M14.1 11.3l4.8-1.6M13.3 13.8l2.8 4.1M10.7 13.8l-3 4.1M9.9 11.3L5.2 9.7' stroke-width='2.1'/>",
 "engine":"<path d='M3 9h3l3-3h6l3 3h3v9h-3l-2 2H7l-4-4zM10 3h5M12 3v3M2 12H1M23 12h-2M9 10v6m4-6v6'/>",
 "suspension":"<path d='M9 2h6v3H9zM8 5h8l-8 3 8 3-8 3 8 3H8M10 17v5h4v-5'/>",
 "seat":"<path d='M6 3h5l2 10h6a2 2 0 012 2v3H8L4 7zM8 18v3m10-3v3'/>",
 "battery":"<rect x='3' y='7' width='18' height='14' rx='2'/><path d='M6 7V4h4v3m4 0V4h4v3M6 13h4m-2-2v4m6-2h4'/>",
 "metal":"<path d='M3 17l5-8 5 4 4-9 5 13-7 4H5zM8 9l2 8m5-4 3 4'/>",
 "starter":"<rect x='5' y='6' width='12' height='12' rx='4'/><path d='M2 10h3m12 0h5v4h-5M9 6V3h5v3M9 18v3h5v-3'/>",
 "radiator":"<rect x='3' y='4' width='18' height='16' rx='2'/><path d='M7 7v10m3-10v10m4-10v10m3-10v10M8 4V2m8 18v2'/>",
 "doors":"<path d='M3 21V12L8 3h11l2 9v9zM4 12h17M8 6l-3 6m5 3h4'/>",
 "clock":"<circle cx='12' cy='12' r='9'/><path d='M12 6v6l4 2'/>",
 "compass":"<circle cx='12' cy='12' r='10'/><path d='M15 6l-2 8-7 4 4-8z'/>"
}
var world: Node3D
var player: CharacterBody3D
var top: HBoxContainer
var status: PanelContainer
var nav: HBoxContainer
var quest: Button
var camera_tools: VBoxContainer
var overlay_scroll: ScrollContainer
var nav_shell: PanelContainer
var overlay: PanelContainer
var drive_group: Control
var cockpit
var prologue_car: Node3D

func drive_target() -> Node3D:
    return prologue_car if is_instance_valid(prologue_car) else story.get("chassis")

var drive_info: PanelContainer
var drive_speed: Label
var drive_temp: Label
var drive_notice: Label
var drive_exit: Button
var drive_left: HBoxContainer
var drive_right: VBoxContainer
var drive_buttons: Dictionary={}
var drive_fingers: Dictionary={}
var drive_refresh:=0.0
var market_tab:=0
var bag_selected:=""
var sheet_finger:=-1
var sheet_origin:=Vector2.ZERO
var sheet_scroll_start:=0
var sheet_drag:=false
var sheet_dismiss:=false
var elapsed_panel: PanelContainer
var elapsed_label: Label
var identity:Control
var sheet_style:StyleBox
var overlay_body: VBoxContainer
var overlay_header: HBoxContainer
var overlay_footer: VBoxContainer
var overlay_stack: VBoxContainer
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
var story: Node
var profile_outfit:=0
var profile_hair:=0
var profile_preview: SubViewportContainer
func _ready() -> void:
    world=get_parent().get_parent() as Node3D
    player=world.get_node("Player") as CharacterBody3D
    story=world.get_node("Story")
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme=_theme()
    main_group=Control.new()
    add_child(main_group)
    main_group.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _make_top()
    _make_elapsed()
    _make_quest()
    _make_nav()
    _make_tools()
    _make_overlay()
    _make_drive()
    overlay.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
    resized.connect(_layout)
    _layout()
    _select(0)
    var args:=OS.get_cmdline_user_args()
    if not args.is_empty() and not ("--hud-view" in args or "--hud-menu-view" in args or "--character-view" in args or "--profile-view" in args):
        visible=false
    if "--hud-menu-view" in args:
        _select(3)
    if "--profile-view" in args or (not get_parent().has_node("Locations") and OS.has_feature("web") and str(story.get("profile").get("name","")).is_empty()):
        _open.call_deferred("Создание персонажа")
    print("HUD_READY tabs=6")
func _box(fill: Color,border: Color,thickness: int=2,radius: int=13) -> StyleBoxFlat:
    var s:=StyleBoxFlat.new()
    s.corner_detail=16
    s.anti_aliasing=true
    s.bg_color=fill
    s.border_color=border
    s.set_border_width_all(thickness)
    s.set_corner_radius_all(radius)
    s.content_margin_left=8
    s.content_margin_right=8
    s.content_margin_top=6
    s.content_margin_bottom=6
    s.shadow_color=Color(0,0,0,.32)
    s.shadow_size=4
    s.shadow_offset=Vector2(0,3)
    return s
func _theme() -> Theme:
    var t:=Theme.new()
    t.default_font = preload("res://ui/fonts/DejaVuSansCondensed.ttf")
    t.default_font_size=24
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
    t.set_type_variation("SelectedNav","Button")
    for state in ["normal","hover","pressed","hover_pressed"]:
        t.set_stylebox(state,"SelectedNav",_box(Color("#44391e"),GOLD,2,13))
    t.set_constant("separation","HBoxContainer",8)
    t.set_constant("separation","VBoxContainer",12)
    var field:=_box(Color("#141211"),Color("#987c55"),1,12)
    field.set_content_margin_all(12)
    t.set_stylebox("normal","LineEdit",field)
    var field_focus:=field.duplicate() as StyleBoxFlat
    field_focus.border_color=GOLD
    field_focus.set_border_width_all(2)
    t.set_stylebox("focus","LineEdit",field_focus)
    t.set_color("font_color","LineEdit",LIGHT)
    t.set_color("font_placeholder_color","LineEdit",Color("#929fa5"))
    t.set_font_size("font_size","LineEdit",24)
    t.set_type_variation("SheetAction","Button")
    t.set_stylebox("normal","SheetAction",_box(Color("#303b40"),Color("#526168"),1,12))
    t.set_stylebox("hover","SheetAction",_box(Color("#39474c"),GOLD,1,12))
    Metal.apply(t)
    return t
var icon_cache := {}
func _icon(id: String,c: Color=LIGHT) -> Texture2D:
    var key := id + c.to_html()
    if icon_cache.has(key):return icon_cache[key]
    var s: String=ICONS.get(id.trim_prefix("pin_"),ICONS["more"])
    if id.begins_with("pin_"):
        s="<path d='M12 23L6 18A10 10 0 1 1 18 18Z' fill='#161311' stroke='#ffcf70' stroke-width='1.1'/><g transform='translate(5.5 4) scale(.54)'>"+s+"</g>"
    var svg: String="<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 24 24' fill='none' stroke='#"+c.to_html(false)+"' stroke-width='1.8' stroke-linejoin='round' stroke-linecap='round'>"+s+"</svg>"
    var img:=Image.new()
    img.load_svg_from_string(svg)
    icon_cache[key] = ImageTexture.create_from_image(img)
    return icon_cache[key]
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
    b.custom_minimum_size=Vector2(64,58)
    if id!="":
        b.icon=_icon(id,INK if gold else LIGHT)
        b.expand_icon=true
        b.add_theme_constant_override("icon_max_width",42)
    if gold:
        b.theme_type_variation="GoldButton"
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
func _square(text: String, action: Callable, id: String="") -> Button:
    var b:=_button(text,action,id)
    b.custom_minimum_size=Vector2(64,64)
    return b
func _make_top() -> void:
    top=HBoxContainer.new()
    top.name="TopHUD"
    top.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.add_child(top)
    status=_panel(top,"PlayerStatus")
    status.custom_minimum_size.x=344
    status.add_theme_stylebox_override("panel",_box(Color(.09,.10,.11,.96),GOLD,2,16))
    var line:=HBoxContainer.new()
    status.add_child(line)
    var profile:=_square("",func():_toggle_page("Профиль"),"person")
    profile.tooltip_text="Профиль"
    line.add_child(profile)
    var stats:=VBoxContainer.new()
    stats.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    stats.add_theme_constant_override("separation",3)
    line.add_child(stats)
    var name_label:=_label("Ур. "+str(player.get("level"))+" · "+str(player.get("age"))+" лет",20)
    stats.add_child(name_label)
    var xp_bar:=_progress(float(player.get("xp")),float(player.get("xp_goal")))
    stats.add_child(xp_bar)
    var bottom:=HBoxContainer.new()
    bottom.add_theme_constant_override("separation",4)
    stats.add_child(bottom)
    var xp_label:=_label(str(player.get("xp"))+" / "+str(player.get("xp_goal"))+" XP",14,MUTED)
    xp_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    bottom.add_child(xp_label)
    var m:=_button("",func():_toggle_page("Магазин"),"money")
    m.icon=_icon("money",Color("#79b46a"))
    m.custom_minimum_size=Vector2(0,30)
    m.add_theme_constant_override("icon_max_width",21)
    m.add_theme_font_size_override("font_size",16)
    m.expand_icon=false
    m.tooltip_text="Рубли · магазин"
    bottom.add_child(m)
    var v:=_button("",func():_toggle_page("Магазин"),"vossen")
    v.icon=_icon("vossen",GOLD)
    v.custom_minimum_size=Vector2(0,30)
    v.add_theme_constant_override("icon_max_width",21)
    v.add_theme_font_size_override("font_size",16)
    v.expand_icon=false
    v.tooltip_text="Воссены · магазин"
    bottom.add_child(v)
    # Currency text uses Cyrillic fallback instead of the missing ruble glyph.
    m.text=_money_text(int(player.get("rubles")))
    v.text=str(player.get("vossens"))
    for currency in [m,v]:
        var flat:=_box(Color(0,0,0,0),Color(0,0,0,0),0,0)
        flat.set_content_margin_all(2)
        currency.add_theme_stylebox_override("normal",flat)
        currency.add_theme_stylebox_override("hover",flat)
        currency.add_theme_stylebox_override("pressed",flat)
        currency.add_theme_color_override("font_pressed_color",LIGHT)
    var space:=Control.new()
    space.mouse_filter=Control.MOUSE_FILTER_IGNORE
    space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    top.add_child(space)
    top.add_child(_square("",func():_toggle_page("Настройки"),"settings"))
    top.add_child(_square("",func():_toggle_page("Уведомления"),"bell"))
    player.connect("stats_changed",func():
        m.text=_money_text(int(player.get("rubles")))
        v.text=str(player.get("vossens"))
        name_label.text="Ур. "+str(player.get("level"))+" · "+str(player.get("age"))+" лет"
        xp_label.text=str(player.get("xp"))+" / "+str(player.get("xp_goal"))+" XP"
        xp_bar.max_value=float(player.get("xp_goal"))
        xp_bar.value=float(player.get("xp"))
        _layout.call_deferred())

func _make_elapsed() -> void:
    elapsed_panel=_panel(main_group,"ElapsedTime")
    var bg:=_box(Color(.09,.10,.11,.96),Color("#987c55"),1,12)
    elapsed_panel.add_theme_stylebox_override("panel",bg)
    var line:=HBoxContainer.new()
    elapsed_panel.add_child(line)
    _icon_tile(line,"clock",GOLD)
    elapsed_label=_label("",19)
    line.add_child(elapsed_label)
    story.connect("calendar_changed",_sync_elapsed)
    _sync_elapsed()
func _sync_elapsed() -> void:
    var econ: RefCounted=story.get("economy")
    elapsed_label.text=str(econ.call("elapsed_text"))
    _layout.call_deferred()
func _money_text(value: int) -> String:
    if abs(value)>=1000000000:return "%.1f млрд руб." % (float(value)/1000000000.0)
    if abs(value)>=1000000:return "%.1f млн руб." % (float(value)/1000000.0)
    var s:=str(value)
    var result:=""
    for i in range(s.length()):
        if i>0 and (s.length()-i)%3==0 and s[i-1]!="-":result+=" "
        result+=s[i]
    return result+" руб."
func _make_quest() -> void:
    quest=_square("",func():_select(3),"quest")
    quest.name="QuestCard"
    quest.tooltip_text="Задания"
    main_group.add_child(quest)
func _make_nav() -> void:
    nav=HBoxContainer.new()
    nav.name="BottomMenu"
    nav.mouse_filter=Control.MOUSE_FILTER_IGNORE
    nav_shell=_panel(main_group,"NavigationBar")
    nav_shell.add_theme_stylebox_override("panel",_box(Color(.08,.09,.10,.96),Color("#817b69"),2,18))
    nav_shell.add_child(nav)
    for i in range(NAV.size()):
        var id: String=["map","bag","car","quest","shop","more"][i]
        var b:=_button("",_select.bind(i))
        b.name="Tab"+str(i)
        b.custom_minimum_size=Vector2(90,102)
        b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        b.toggle_mode=false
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
        icon.custom_minimum_size=Vector2(44,44)
        icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
        col.add_child(icon)
        var name_label:=_label(NAV[i],22 if i!=1 else 19)
        name_label.name="Caption"
        name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        col.add_child(name_label)
        nav.add_child(b)
        tabs.append(b)
func _make_tools() -> void:
    camera_tools=VBoxContainer.new()
    camera_tools.name="CameraTools"
    camera_tools.mouse_filter=Control.MOUSE_FILTER_IGNORE
    main_group.add_child(camera_tools)
    var compass:=_square("",Callable(world,"_reset_yaw"),"compass")
    compass.name="Compass"
    compass.tooltip_text="Вернуть исходный ракурс"
    camera_tools.add_child(compass)
    world.set("_compass",compass)
    camera_tools.add_child(_square("+",func():world.call("_zoom",.87)))
    camera_tools.add_child(_square("−",func():world.call("_zoom",1.15)))
    camera_tools.add_child(_square("",_locate_player,"person"))
func _locate_player() -> void:
    world.set("_focus",Vector2(player.position.x,player.position.z))
    world.set("_distance",38.0)
func _make_drive() -> void:
    drive_group=Control.new()
    drive_group.name="DrivingHUD"
    drive_group.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(drive_group)
    drive_group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    drive_info=_panel(drive_group,"DriveStatus")
    drive_info.add_theme_stylebox_override("panel",Metal.skin("panel"))
    var stack:=VBoxContainer.new()
    drive_info.add_child(stack)
    drive_speed=_label("0 км/ч",36,GOLD)
    stack.add_child(drive_speed)
    drive_temp=_label("Мотор 25°",20)
    stack.add_child(drive_temp)
    drive_notice=_copy(stack,"",18,MUTED)
    drive_notice.custom_minimum_size.x=240
    drive_exit=_button("Выйти",func():story.get("chassis").call("request_exit"),"person")
    drive_group.add_child(drive_exit)
    drive_left=HBoxContainer.new()
    drive_left.add_theme_constant_override("separation",10)
    drive_group.add_child(drive_left)
    drive_right=VBoxContainer.new()
    drive_right.add_theme_constant_override("separation",10)
    drive_group.add_child(drive_right)
    for spec in [["car_left","←",drive_left],["car_right","→",drive_left],["car_gas","ГАЗ",drive_right],["car_brake","НАЗАД",drive_right]]:
        var b:=Button.new()
        b.name=spec[0]
        b.text=spec[1]
        b.focus_mode=Control.FOCUS_NONE
        b.custom_minimum_size=Vector2(94,105)
        b.add_theme_font_size_override("font_size",22 if spec[0] in ["car_gas","car_brake"] else 36)
        if spec[0]=="car_gas":b.add_theme_stylebox_override("normal",Metal.skin("gold"))
        elif spec[0]=="car_brake":b.add_theme_stylebox_override("normal",Metal.skin("key"))
        b.add_theme_color_override("font_color",INK if spec[0]=="car_gas" else GOLD)
        var container: BoxContainer=spec[2]
        container.add_child(b)
        drive_buttons[spec[0]]=b
    for spec in [["horn","Клаксон",GOLD],["handbrake","Ручник",Color("#ff976b")]]:
        var control := Button.new()
        control.name = "car_"+spec[0]
        control.icon = _icon(spec[0],spec[2])
        control.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        control.focus_mode = Control.FOCUS_NONE
        control.accessibility_name = spec[1]
        control.size = Vector2(94,90)
        control.add_theme_stylebox_override("normal",Metal.skin("key"))
        control.add_theme_stylebox_override("pressed",_box(Color("#694931"),spec[2],4,28))
        drive_group.add_child(control)
        drive_buttons[String(control.name)] = control
    cockpit=preload("res://ui/studio/cockpit.gd").new()
    cockpit.attach(self)
    drive_group.hide()
func set_driving(value: bool) -> void:
    if not value:cockpit.lights_off()
    cockpit.parked=false
    cockpit.hint=-1
    cockpit.last_fine=story.registry.data.fine
    for id in drive_fingers.keys():_drive_release(id)
    if value:
        _close()
        main_group.hide()
        drive_group.show()
        drive_refresh=0.0
    else:
        drive_group.hide()
        main_group.visible=not get_parent().has_node("Locations")
        _close()
    _layout()
func _process(delta: float) -> void:
    if not is_instance_valid(drive_group) or not drive_group.is_visible_in_tree():return
    drive_refresh+=delta
    if drive_refresh<.12:return
    drive_refresh=0.0
    if is_instance_valid(prologue_car):
        cockpit.queue_redraw()
        return
    var car: Node=story.get("chassis")
    var speed:=float(car.get("speed"))
    cockpit.queue_redraw()
    drive_speed.text=str(roundi(absf(speed)*3.6))+" км/ч"+(" · R" if speed<-.1 else "")
    drive_temp.text="Мотор %d° · Авто %d%% · Бак %d%%" % [roundi(car.temperature),story.car_condition(),story.district.state.fuel]
    drive_temp.add_theme_color_override("font_color",Color("#efad95") if float(car.get("temperature"))>=100.0 else LIGHT)
    drive_exit.disabled = car.water.active
    drive_notice.text = "Дрифт  %d ★   ×%d\nРепутация  %d ★" % [floori(car.chain),car.multiplier,story.reputation] if car.grace>0 else str(car.get("status_text"))
    if story.location=="drive" and car.assembly_ready and not story.claimed.has("trial"):
        drive_notice.text += "\nОбкатка · %d / 50 м" % story.trial_meters
func _drive_press(id: int, action: String) -> void:
    if action=="car_handbrake" and absf(drive_target().get("speed"))<.2:
        cockpit.parked=not cockpit.parked
    if action in ["car_gas","car_brake"] and cockpit.parked:
        cockpit.parked=false
        drive_target().call("set_hold","car_handbrake",false)
    cockpit.queue_redraw()
    drive_fingers[id]=action
    drive_target().call("set_hold",action,true)
    (drive_buttons[action] as Button).set_pressed_no_signal(true)
func _drive_release(id: int) -> void:
    if not drive_fingers.has(id):return
    var action:=str(drive_fingers[id])
    drive_fingers.erase(id)
    if action=="steer_idle":return
    if action=="wheel":
        cockpit.steering_id=-999
        cockpit.wheel_angle=0.
        drive_target().set("wheel_input",0.)
        cockpit.queue_redraw()
        return
    var held:bool=action in drive_fingers.values() or (action=="car_handbrake" and cockpit.parked)
    drive_target().call("set_hold",action,held)
    (drive_buttons[action] as Button).set_pressed_no_signal(action in drive_fingers.values())
    cockpit.queue_redraw()
func _drive_input(event: InputEvent) -> void:
    var id:=-999
    var point:=Vector2.ZERO
    var pressed:=false
    if event is InputEventScreenTouch:
        id=event.index
        point=event.position
        pressed=event.pressed
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        id=-1
        point=event.position
        pressed=event.pressed
    elif (event is InputEventScreenDrag and drive_fingers.has(event.index)) or (event is InputEventMouseMotion and drive_fingers.has(-1)):
        id=event.index if event is InputEventScreenDrag else -1
        point=event.position
        var action:=str(drive_fingers[id])
        if action=="wheel":
            cockpit.steer_at(point,false)
        elif action in ["car_left","car_right","steer_idle"]:
            var next_arrow := "steer_idle"
            if not cockpit.wheel_mode:
                for arrow in ["car_left","car_right"]:
                    if drive_buttons[arrow].get_global_rect().has_point(point):
                        next_arrow=arrow
                        break
            if next_arrow!=action:
                _drive_release(id)
                if next_arrow=="steer_idle":drive_fingers[id]=next_arrow
                else:_drive_press(id,next_arrow)
        elif action in ["car_gas","car_brake","car_handbrake"]:
            for next in ["car_handbrake","car_gas","car_brake"]:
                if drive_buttons[next].get_global_rect().has_point(point):
                    if next!=action:
                        _drive_release(id)
                        _drive_press(id,next)
                    break
            if not drive_right.get_global_rect().grow(16).has_point(point):_drive_release(id)
        elif not drive_buttons[action].get_global_rect().grow(12).has_point(point):
            _drive_release(id)
        get_viewport().set_input_as_handled()
        return
    else:return
    if not pressed:
        if drive_fingers.has(id):
            _drive_release(id)
            get_viewport().set_input_as_handled()
        return
    if cockpit.status_at(point):
        get_viewport().set_input_as_handled()
        return
    if drive_buttons.car_horn.get_global_rect().has_point(point):
        _drive_press(id,"car_horn")
        get_viewport().set_input_as_handled()
        return
    if cockpit.wheel_mode and cockpit.wheel_touch.has_point(point):
        if cockpit.steering_id==-999:
            cockpit.steering_id=id
            drive_fingers[id]="wheel"
            cockpit.steer_at(point,true)
        get_viewport().set_input_as_handled()
        return
    for action in drive_buttons:
        if cockpit.wheel_mode and action in ["car_left","car_right"]:continue
        var b: Button=drive_buttons[action]
        if b.get_global_rect().has_point(point):
            _drive_press(id,action)
            get_viewport().set_input_as_handled()
            return
func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(drive_group):
        for id in drive_fingers.keys():_drive_release(int(id))
        if is_instance_valid(prologue_car):prologue_car.clear_input()
        elif is_instance_valid(story) and bool(story.call("is_driving")):story.get("chassis").call("clear_input")
func _enter_car() -> void:
    if bool(story.call("enter_car")):return
    _refresh_sheet(current_page)
func _make_overlay() -> void:
    modal_shade=ColorRect.new()
    modal_shade.name="ModalShade"
    modal_shade.color=Color(.03,.05,.06,.52)
    modal_shade.mouse_filter=Control.MOUSE_FILTER_STOP
    add_child(modal_shade)
    move_child(modal_shade,0)
    modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay=_panel(self,"MenuPanel")
    var shell:=_box(Color("#201d1b"),Color("#9e8155"),1,22)
    shell.set_content_margin_all(18)
    shell.shadow_size=10
    sheet_style=shell
    overlay.add_theme_stylebox_override("panel",shell)
    overlay_stack=VBoxContainer.new()
    overlay_stack.add_theme_constant_override("separation",12)
    overlay.add_child(overlay_stack)
    var handle:=PanelContainer.new()
    handle.name="SheetGrabHandle"
    handle.custom_minimum_size=Vector2(70,5)
    handle.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
    handle.add_theme_stylebox_override("panel",_box(Color("#86959a"),Color("#86959a"),0,3))
    overlay_stack.add_child(handle)
    overlay_header=HBoxContainer.new()
    overlay_header.name="SheetHeader"
    overlay_stack.add_child(overlay_header)
    overlay_stack.add_child(HSeparator.new())
    overlay_scroll=ScrollContainer.new()
    overlay_scroll.name="SheetScroll"
    overlay_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    overlay_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
    overlay_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    overlay_stack.add_child(overlay_scroll)
    overlay_body=VBoxContainer.new()
    overlay_body.add_theme_constant_override("separation",12)
    overlay_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    overlay_scroll.add_child(overlay_body)
    overlay_footer=VBoxContainer.new()
    overlay_footer.name="SheetActions"
    overlay_stack.add_child(overlay_footer)
    overlay.hide()
    modal_shade.hide()
func _clear_ui(node: Node) -> void:
    for child in node.get_children():
        node.remove_child(child)
        child.queue_free()
func _surface(parent: Node,id: String="Section") -> VBoxContainer:
    var card:=_panel(parent,id)
    var bg:=_box(Color("#282521"),Color("#907850"),1,14)
    bg.set_content_margin_all(14)
    bg.shadow_size=0
    card.add_theme_stylebox_override("panel",bg)
    var stack:=VBoxContainer.new()
    stack.add_theme_constant_override("separation",6)
    card.add_child(stack)
    return stack
func _copy(parent: Node,value: String,font_size: int=23,color_value: Color=LIGHT) -> Label:
    var label:=_label(value,font_size,color_value)
    label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(label)
    return label
func _action(value: String,cb: Callable,primary: bool=true) -> Button:
    var button:=_button(value,cb,"",primary)
    button.custom_minimum_size.y=64
    if not primary:button.theme_type_variation="SheetAction"
    overlay_footer.add_child(button)
    return button
func _icon_tile(parent: Node,id: String,tint: Color=GOLD) -> void:
    var icon:=TextureRect.new()
    icon.texture=_icon(id,tint)
    icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.custom_minimum_size=Vector2(42,42)
    icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
    parent.add_child(icon)
func _stat(parent: Node,key: String,value: String,tint: Color=LIGHT) -> void:
    var row:=HBoxContainer.new()
    parent.add_child(row)
    var label:=_copy(row,key,21,MUTED)
    label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    row.add_child(_label(value,24,tint))

func _select(index: int) -> void:
    var next:=clampi(index,0,NAV.size()-1)
    if next==0 or (menu_open and current_page==NAV[next]):
        _close()
    else:
        _open(NAV[next])
func _toggle_page(page: String) -> void:
    if menu_open and current_page==page:
        _close()
    else:
        _open(page)
func _sync_tabs() -> void:
    active=NAV.find(current_page) if menu_open else 0
    for i in range(tabs.size()):
        var b:=tabs[i]
        b.theme_type_variation="SelectedNav" if i==active else &"Button"
        var col:=b.get_child(0)
        var icon:=col.get_node("Icon") as TextureRect
        var caption:=col.get_node("Caption") as Label
        var tint:=GOLD if i==active else LIGHT
        icon.texture=_icon(["map","bag","car","quest","shop","more"][i],tint)
        caption.add_theme_color_override("font_color",tint)

func _open(page: String) -> void:
    var locations:=get_parent().get_node_or_null("Locations")
    if locations and page not in ["Создание персонажа","Настройка персонажа"]:
        locations.call("open_shared_menu",page)
        return
    sheet_finger=-1
    sheet_drag=false
    menu_open=true
    if drive_group.visible:
        for finger in drive_fingers.keys():_drive_release(finger)
        move_child(modal_shade,get_child_count()-1)
        move_child(overlay,get_child_count()-1)
    current_page=page
    player.set("controls_enabled",false)
    player.call("cancel_destination")
    _sync_tabs()
    _clear_ui(overlay_body)
    _clear_ui(overlay_header)
    _clear_ui(overlay_footer)
    overlay_footer.show()
    overlay_scroll.scroll_vertical=0
    if is_instance_valid(identity):
        overlay.remove_child(identity)
        identity.queue_free()
        identity=null
    if _is_character_page() and get_parent().has_node("Locations"):
        overlay_stack.hide()
        overlay.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
        identity=preload("res://ui/studio/identity.gd").new()
        overlay.add_child(identity)
        identity.build(self)
        main_group.hide()
        camera_tools.hide()
        quest.hide()
        modal_shade.show()
        overlay.show()
        _layout()
        return
    overlay_stack.show()
    overlay.add_theme_stylebox_override("panel",sheet_style)
    var titles:=VBoxContainer.new()
    titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    titles.add_theme_constant_override("separation",2)
    overlay_header.add_child(titles)
    _copy(titles,"GRAND AUTO LIFE  /  ГЛАВА 01",16,MUTED)
    var title := "Профиль игрока" if page=="Создание персонажа" and get_parent().has_node("Locations") else page
    heading=_copy(titles,title,32,LIGHT)
    close_button=_button("×",func():_select(0))
    close_button.custom_minimum_size=Vector2(54,54)
    overlay_header.add_child(close_button)
    close_button.visible=page!="Создание персонажа"
    main_group.visible=not _is_character_page() and not get_parent().has_node("Locations")
    main_group.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
    modal_shade.color=Color("#141211") if _is_character_page() else Color(.03,.05,.06,.40)
    var lines: Array[String]=[]
    match page:
        "Инвентарь":
            _inventory_form()

        "Разговор":
            var script: Script=story.get_script()
            var dialogue: Array=script.get_script_constant_map()["DIALOGUE"]
            var index:=int(story.get("dialogue_index"))
            if index>=0 and index<dialogue.size():
                var line: Dictionary=dialogue[index]
                var card:=_surface(overlay_body,"Dialogue")
                var actor:=HBoxContainer.new()
                card.add_child(actor)
                _icon_tile(actor,"person")
                var identity:=VBoxContainer.new()
                identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
                actor.add_child(identity)
                _copy(identity,str(line["speaker"]),27,GOLD)
                _copy(identity,"Реплика "+str(index+1)+" из "+str(dialogue.size()),19,MUTED)
                card.add_child(_progress(float(index+1),float(dialogue.size())))
                _copy(card,str(line["text"]),27)
                _action("Далее  ›" if index<dialogue.size()-1 else "Начать обучение",func():story.call("advance_dialogue"))
        "Свалка":
            var card:=_surface(overlay_body,"LootResult")
            _copy(card,str(story.get("message")),25)
            _copy(card,str(story.call("quest_text")),21,MUTED)
            _action("Инвентарь",func():_open("Инвентарь"))
            _action("Продолжить поиск",_close,false)

        "Создание персонажа","Настройка персонажа":
            _profile_form()
        "Авто","Сборка автомобиля":
            _assembly_form()

        "Задания":
            var chapter:=_surface(overlay_body,"Chapter")
            _copy(chapter,"01  /  Заколдобино",28,GOLD)
            _copy(chapter,"Начало истории на свалке",21,MUTED)
            var task:=_surface(overlay_body,"QuestEntry")
            _copy(task,story.quest_title(),26)
            _copy(task,str(story.call("quest_text")),23,MUTED)
            if int(story.get("stage"))>0:
                task.add_child(_progress(float(story.call("installed_total")),float(story.call("total_slots"))))
            _action("Вернуться к игре",_close)
        "Рынок запчастей":
            _market_form()
        "Финансы":
            _finance_form()
        "Магазин":
            var balance:=_surface(overlay_body,"Balance")
            _stat(balance,"Рубли",_money_text(int(player.get("rubles"))))
            _stat(balance,"Воссены",str(player.get("vossens")),GOLD)
            _copy(balance,"Рынок Заколдобино · запчасти и скупка находок",22,MUTED)
            _action("Идти на рынок",_go_to_market)
            _action("История операций",func():_open("Финансы"),false)
            _copy(balance,"Пополнение Воссенов пока недоступно.",19,MUTED)
        "Уведомления":
            var empty:=_surface(overlay_body)
            _copy(empty,"Всё прочитано",26)
            _copy(empty,"Новых уведомлений нет.",22,MUTED)
        "Профиль":
            var profile_data: Dictionary=story.get("profile")
            var info:=_surface(overlay_body,"ProfileSummary")
            _copy(info,str(profile_data.get("name","")) if not str(profile_data.get("name","")).is_empty() else "Главный герой",29)
            _copy(info,Regions.title(str(profile_data.get("region",""))),21,MUTED)
            _stat(info,"Возраст",str(player.get("age"))+" лет")
            _stat(info,"Уровень",str(player.get("level")))
            info.add_child(_progress(float(player.get("xp")),float(player.get("xp_goal"))))
            var wallet:=_surface(overlay_body,"Wallet")
            _stat(wallet,"Рубли",_money_text(int(player.get("rubles"))))
            _stat(wallet,"Воссены",str(player.get("vossens")),GOLD)
            _copy(wallet,str(story.get("save_status")),18,MUTED)
            wallet.add_child(_button("История операций",func():_open("Финансы")))
            overlay_body.add_child(_button("Сбросить прогресс (тест)",func():_open("Сброс прогресса")))
            _action("Настроить персонажа",func():_open("Настройка персонажа"))

        "Сброс прогресса":
            var warning:=_label("Удалить персонажа, деньги, детали, автомобиль и задания на этом устройстве?",26,Color("#ef917b"))
            warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
            overlay_body.add_child(warning)
            _action("Отмена",func():_open("Настройки"),false)
            var error:=_label("",22,Color("#ef917b"))
            error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
            overlay_body.add_child(error)
            var danger:=_action("Удалить и начать заново",func():
                if bool(story.call("reset_progress")):
                    get_tree().reload_current_scene.call_deferred()
                else:error.text=str(story.get("save_status")),false)
            danger.add_theme_color_override("font_color",Color("#ffb3a5"))
        "Ещё":
            overlay_body.add_child(_button("Профиль",func():_open("Профиль"),"person"))
            overlay_body.add_child(_button("Уведомления",func():_open("Уведомления"),"bell"))
            overlay_body.add_child(_button("Настройки",func():_open("Настройки"),"settings"))
        "Настройки":
            var clock:=_surface(overlay_body,"Clock")
            var econ: RefCounted=story.get("economy")
            _copy(clock,str(econ.call("clock_text")),24,GOLD)
            var speeds:=HBoxContainer.new()
            clock.add_child(speeds)
            for speed in [1,2,4]:
                var b:=_button("×"+str(speed),_time_speed.bind(speed),"",int(econ.get("speed"))==speed)
                b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
                speeds.add_child(b)
            overlay_body.add_child(_button("Звук включён" if story.sound_enabled else "Звук выключен",_toggle_sound))
            if get_parent().has_node("Locations"):
                lines=["Касание — открыть участок. Два пальца — поворот и зум карты."]
            else:
                var follow:=_button("Камера следует за героем: "+("да" if bool(player.get("follow_camera")) else "нет"),func():
                    player.set("follow_camera",not bool(player.get("follow_camera")))
                    _open("Настройки"))
                overlay_body.add_child(follow)
                overlay_body.add_child(_button("Исходный ракурс",func():world.call("_reset_yaw"),"compass"))
                overlay_body.add_child(_button("Найти героя",_locate_player,"person"))
                lines=["ПК: WASD / стрелки — ходьба; Q/E — поворот.","Телефон: касание — идти, перетаскивание — камера, два пальца — зум и поворот."]
    if not lines.is_empty():
        var card:=_surface(overlay_body)
        for value in lines:_copy(card,value,23,MUTED)
    if page=="Настройки" and not drive_group.visible:
        var reset:=_button("Сбросить тестовый прогресс",func():_open("Сброс прогресса"))
        reset.modulate=Color("#ff7468")
        overlay_body.add_child(reset)
    overlay_footer.visible=overlay_footer.get_child_count()>0
    camera_tools.hide()
    quest.hide()
    modal_shade.show()
    overlay.show()
    _layout()
    _layout.call_deferred()
    if close_button.visible:close_button.grab_focus()
func _part_icon(id: String) -> String:
    return "vossen" if id=="wheel" else id
func _grid_cell(grid: GridContainer,caption: String,icon_id: String,detail: String,tag: String,tint: Color,cb: Callable,enabled: bool) -> Button:
    var b:=_button("",cb)
    b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    b.custom_minimum_size=Vector2(0,142)
    b.disabled=not enabled
    var bg:=_box(Color("#282521"),tint,2,12)
    bg.set_content_margin_all(7)
    bg.shadow_size=0
    b.add_theme_stylebox_override("normal",bg)
    b.add_theme_stylebox_override("disabled",bg)
    var stack:=VBoxContainer.new()
    stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
    stack.add_theme_constant_override("separation",3)
    b.add_child(stack)
    stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    stack.offset_left=7
    stack.offset_right=-7
    stack.offset_top=8
    stack.offset_bottom=-8
    stack.alignment=BoxContainer.ALIGNMENT_CENTER
    var icon:=TextureRect.new()
    icon.texture=_icon(icon_id,tint)
    icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.custom_minimum_size=Vector2(0,44)
    icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
    stack.add_child(icon)
    var name_label:=_copy(stack,caption,18,LIGHT)
    name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var detail_label:=_copy(stack,detail,17,MUTED)
    detail_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    if not tag.is_empty():
        var tag_label:=_copy(stack,tag,16,tint)
        tag_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    grid.add_child(b)
    return b
func _item_grid(columns: int=4) -> GridContainer:
    var grid:=GridContainer.new()
    grid.columns=columns
    grid.add_theme_constant_override("h_separation",8)
    grid.add_theme_constant_override("v_separation",8)
    overlay_body.add_child(grid)
    return grid
func _restore_sheet_scroll(page: String,offset: int) -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    if menu_open and current_page==page:overlay_scroll.scroll_vertical=offset
func _refresh_sheet(page: String) -> void:
    var offset:=overlay_scroll.scroll_vertical
    _open(page)
    _restore_sheet_scroll(page,offset)
func _inventory_select(uid: String) -> void:
    bag_selected=uid
    _refresh_sheet("Инвентарь")
func _inventory_form() -> void:
    var items: Array=story.get("items")
    var summary:=_surface(overlay_body,"BagSummary")
    _stat(summary,"Рюкзак",str(items.size())+" предм.")
    _copy(summary,"Нажми на предмет, чтобы посмотреть его состояние.",19,MUTED)
    var hand: Dictionary=story.get("carried")
    if not hand.is_empty():
        _copy(summary,"В руках: "+str(hand["name"]),21,GOLD)
        summary.add_child(_button("Убрать в рюкзак",func():
            story.call("put_away")
            _open("Инвентарь")))
    var grid:=_item_grid()
    grid.name="InventoryGrid"
    var selected: Dictionary={}
    for item: Dictionary in items:
        var uid:=str(item["uid"])
        if uid==bag_selected:selected=item
        _grid_cell(grid,str(item["name"]),_part_icon(str(item["id"])),str(item["condition"])+"%","",GOLD if uid==bag_selected else Color("#50636b"),_inventory_select.bind(uid),true)
    var count:=maxi(12,ceili(float(items.size())/4.0)*4)
    for i in range(items.size(),count):
        _grid_cell(grid,"","bag","Пусто","",Color("#907850"),func():pass,false)
    if not selected.is_empty():
        var info:=_surface(overlay_footer,"SelectedItem")
        _stat(info,str(selected["name"])+" · "+str(selected["condition"])+"%",_money_text(int(story.call("market_sale_price",selected))),GOLD)
    _action("К автомобилю",_go_to_chassis)
    _action("На рынок",_go_to_market,false)
func _fit_slot(id: String,slot: int) -> void:
    story.call("fit_from_inventory",id,slot)
    _refresh_sheet(current_page)
func _assembly_form() -> void:
    var summary:=_surface(overlay_body,"AssemblySummary")
    _stat(summary,"Первая машина",str(story.call("installed_total"))+" / "+str(story.call("total_slots")),GOLD)
    summary.add_child(_progress(float(story.call("installed_total")),float(story.call("total_slots"))))
    _stat(summary,"Состояние",str(story.call("car_condition"))+"%")
    var near:=bool(story.call("at_chassis"))
    _copy(summary,"Нажми на выделенную ячейку, чтобы установить или заменить деталь." if near else "Подойди к кузову, чтобы установить детали.",20,MUTED)
    var grid:=_item_grid(3)
    grid.name="AssemblyGrid"
    var slots: Array=story.call("assembly_slots")
    for slot: Dictionary in slots:
        var current: Dictionary=slot["current"]
        var candidate: Dictionary=slot["candidate"]
        var enabled:=bool(slot["actionable"])
        var detail: String="Не установлено" if current.is_empty() else str(current["condition"])+"%"
        var tag: String=""
        var tint:=Color("#50636b") if current.is_empty() else Color("#8ab58a")
        if not candidate.is_empty():
            tag=("Установить " if current.is_empty() else "Заменить на ")+str(candidate["condition"])+"%"
            tint=GOLD if current.is_empty() else Color("#77d69b")
            if not near:tag="В рюкзаке "+str(candidate["condition"])+"%"
        _grid_cell(grid,str(slot["name"]),_part_icon(str(slot["id"])),detail,tag,tint,_fit_slot.bind(str(slot["id"]),int(slot["slot"])),enabled)
    if not near:_action("Подойти к автомобилю",_go_to_chassis)
    else:
        _action("Сесть за руль",_enter_car)
        _copy(summary,"Без радиатора мотор перегревается. Без дверей скорость ограничена.",19,MUTED)
func _toggle_sound() -> void:
    story.sound_enabled = not story.sound_enabled
    if not story.sound_enabled:world.get_node("GameAudio").silence()
    story._save()
    _open("Настройки")

func _time_speed(value: int) -> void:
    story.call("set_time_speed",value)
    _open("Настройки")
func _go_to_market() -> void:
    _close()
    if get_parent().has_node("Locations"):
        get_parent().get_node("Locations")._market()
        return
    story.call("request","Market")
func _market_switch(index: int) -> void:
    market_tab=index
    _open("Рынок запчастей")
func _market_buy(id: String,price: int) -> void:
    story.call("buy_part",id,price)
    _open("Рынок запчастей")
func _market_sell(uid: String,price: int) -> void:
    story.call("sell_part",uid,price)
    _open("Рынок запчастей")
func _market_form() -> void:
    var econ: RefCounted=story.get("economy")
    var balance:=_surface(overlay_body,"MarketBalance")
    _copy(balance,str(econ.call("clock_text"))+"  /  Рынок",20,MUTED)
    _stat(balance,"На руках",_money_text(int(player.get("rubles"))),GOLD)
    _copy(balance,"Цены и ассортимент обновляются каждый игровой день.",20,MUTED)
    if not str(story.get("trade_feedback")).is_empty():
        _copy(balance,str(story.get("trade_feedback")),21)
    if not bool(story.call("at_market")):
        _copy(balance,"Для сделки нужно находиться у прилавка.",22,MUTED)
        _action("Идти на рынок",_go_to_market)
        return
    if int(story.get("stage"))==0:
        _copy(balance,"Сначала познакомься с владельцем свалки.",22,MUTED)
        return
    var tabs_row:=HBoxContainer.new()
    overlay_body.add_child(tabs_row)
    for i in range(2):
        var tab:=_button(["Купить","Продать"][i],_market_switch.bind(i),"",i==market_tab)
        tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        tabs_row.add_child(tab)
    if market_tab==0:
        var rows: Array=story.call("market_catalog")
        for item: Dictionary in rows:
            var card:=_surface(overlay_body,"MarketOffer")
            var line:=HBoxContainer.new()
            card.add_child(line)
            _icon_tile(line,"vossen" if item["id"]=="wheel" else "car")
            var info:=VBoxContainer.new()
            info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
            line.add_child(info)
            _copy(info,str(item["name"]),24)
            _copy(info,"Состояние "+str(item["condition"])+"% · в наличии "+str(item["stock"]),19,MUTED)
            var price:=int(item["price"])
            var button:=_button(_money_text(price),_market_buy.bind(str(item["id"]),price),"",true)
            button.disabled=int(item["stock"])<=0 or int(player.get("rubles"))<price
            line.add_child(button)
    else:
        var items: Array=story.get("items")
        if items.is_empty():_copy(_surface(overlay_body),"Нет предметов для продажи. Обыщи свалку.",23,MUTED)
        for item: Dictionary in items:
            var price:=int(story.call("market_sale_price",item))
            if price<=0:continue
            var card:=_surface(overlay_body,"SaleOffer")
            var line:=HBoxContainer.new()
            card.add_child(line)
            _icon_tile(line,"bag")
            var info:=VBoxContainer.new()
            info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
            line.add_child(info)
            _copy(info,str(item["name"]),24)
            _copy(info,"Состояние "+str(item["condition"])+"%",19,MUTED)
            if str(item["id"])!="metal" and bool(story.call("can_install",str(item["id"]))):
                _copy(info,"Подходит для сборки",18,Color("#edc982"))
            line.add_child(_button("+"+_money_text(price),_market_sell.bind(str(item["uid"]),price),"",true))
    _action("История операций",func():_open("Финансы"),false)
func _finance_form() -> void:
    var econ: RefCounted=story.get("economy")
    var summary:=_surface(overlay_body,"FinanceSummary")
    _stat(summary,"Баланс",_money_text(int(player.get("rubles"))),GOLD)
    _copy(summary,str(econ.call("clock_text")),20,MUTED)
    var journal: Array=econ.get("journal")
    if journal.is_empty():_copy(summary,"Пока нет операций.",22,MUTED)
    for entry: Dictionary in journal:
        var row:=_surface(overlay_body,"Transaction")
        var amount:=int(entry["amount"])
        _stat(row,str(entry["name"]),("+" if amount>0 else "−")+_money_text(absi(amount)),Color("#a1d6a0") if amount>0 else Color("#efad95"))
        _copy(row,("Продажа" if amount>0 else "Покупка")+" · "+str(entry["time"]),19,MUTED)
    _action("Назад",func():_open("Магазин"),false)
func _carry_part(uid: String) -> void:
    if bool(story.call("pick_up",uid)):_go_to_chassis()
func _go_to_chassis() -> void:
    _close()
    if get_parent().has_node("Locations"):
        get_parent().get_node("Locations")._open_garage()
        return
    story.call("request","BareChassis")
func _is_character_page() -> bool:
    return current_page in ["Создание персонажа","Настройка персонажа"]
func _profile_form() -> void:
    var data: Dictionary=story.get("profile")
    profile_outfit=int(data.get("outfit",0))
    profile_hair=int(data.get("hair",0))
    _copy(overlay_body,"Твоя история начинается в Заколдобино.",23,MUTED)
    if not get_parent().has_node("Locations"):
        profile_preview=HeroPreview.new()
        profile_preview.name="HeroPreview"
        overlay_body.add_child(profile_preview)
        profile_preview.call("setup",player.get("visual"))
        profile_preview.call("apply",profile_outfit,profile_hair)
        var appearance:=HBoxContainer.new()
        appearance.add_theme_constant_override("separation",12)
        overlay_body.add_child(appearance)
        var outfits:=["Хаки","Синий","Кирпичный","Графит"]
        var hairs:=["Каштановые","Чёрные","Русые","Рыжие"]
        var clothing:=_button("Одежда: "+outfits[profile_outfit],func():pass)
        clothing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        clothing.add_theme_font_size_override("font_size",22)
        clothing.pressed.connect(func():
            profile_outfit=(profile_outfit+1)%4
            clothing.text="Одежда: "+outfits[profile_outfit]
            profile_preview.call("apply",profile_outfit,profile_hair))
        appearance.add_child(clothing)
        var hair:=_button("Волосы: "+hairs[profile_hair],func():pass)
        hair.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        hair.add_theme_font_size_override("font_size",22)
        hair.pressed.connect(func():
            profile_hair=(profile_hair+1)%4
            hair.text="Волосы: "+hairs[profile_hair]
            profile_preview.call("apply",profile_outfit,profile_hair))
        appearance.add_child(hair)
    var form:=HBoxContainer.new()
    form.name="IdentityRow"
    form.add_theme_constant_override("separation",12)
    overlay_body.add_child(form)
    if get_parent().has_node("Locations"):
        var portrait:=TextureRect.new()
        portrait.texture=preload("res://ui/hero.png")
        portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        portrait.custom_minimum_size.y=310
        portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
        overlay_body.add_child(portrait)
    var left:=_surface(form,"NameCard")
    (left.get_parent() as Control).size_flags_horizontal=Control.SIZE_EXPAND_FILL
    var right:=_surface(form,"RegionCard")
    (right.get_parent() as Control).size_flags_horizontal=Control.SIZE_EXPAND_FILL
    _copy(left,"01 / Имя",22,GOLD)
    var name_input:=TouchName.new() as LineEdit
    name_input.name="CharacterName"
    name_input.placeholder_text="Введи имя"
    name_input.text=str(data.get("name",""))
    name_input.max_length=32
    name_input.custom_minimum_size=Vector2(0,72)
    name_input.expand_to_text_length=false
    left.add_child(name_input)
    _copy(left,"2–32 символа. Можно использовать имя и фамилию.",19,MUTED)
    _copy(right,"02 / Регион",22,GOLD)
    var wheel:=RegionWheel.new()
    wheel.name="RegionWheel"
    right.add_child(wheel)
    wheel.call("select_code",str(data.get("region","")))
    var code:=TouchName.new() as LineEdit
    code.name="RegionCode"
    code.placeholder_text="Код вручную"
    code.max_length=3
    code.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
    code.custom_minimum_size.y=54
    right.add_child(code)
    wheel.changed.connect(func(value):code.text=value)
    code.text_changed.connect(func(value):
        if Regions.canonical(value)!="":wheel.call("select_code",Regions.canonical(value)))

    var error:=_copy(overlay_footer,"",20,Color("#ef917b"))
    error.hide()
    _action("Начать игру" if current_page=="Создание персонажа" else "Сохранить",func():
        if code.text!="" and Regions.canonical(code.text)=="":
            error.text="Проверь код региона"
            error.show()
            return
        if bool(story.call("set_profile",name_input.text,str(wheel.call("selected")),profile_outfit,profile_hair)):
            _close()
        else:
            error.text="Укажи имя от 2 до 32 символов."
            error.show())

func _close() -> void:
    if current_page=="Создание персонажа" and str(story.get("profile").get("name","")).is_empty():return
    sheet_finger=-1
    sheet_drag=false
    main_group.visible=not get_parent().has_node("Locations")
    main_group.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_INHERITED
    if current_page in ["Создание персонажа","Настройка персонажа"]:
        var data: Dictionary=story.get("profile")
        player.call("apply_appearance",int(data.get("outfit",0)),int(data.get("hair",0)))
    menu_open=false
    current_page=""
    modal_shade.hide()
    overlay.hide()
    camera_tools.show()
    quest.show()
    _sync_tabs()
    if drive_group.visible:main_group.hide()
    move_child(modal_shade,0)
    player.set("controls_enabled",true)
func _layout() -> void:
    if not is_instance_valid(top):return
    var w:=size.x
    var h:=size.y
    if w<10 or h<10:return
    var margin:=16.0
    if is_instance_valid(cockpit):cockpit.layout(w,h)
    var top_width:=w-2*margin
    top.size=Vector2(top_width,0)
    top.position=Vector2(margin,margin)
    quest.position=Vector2(margin,top.position.y+top.size.y+10)
    quest.size=Vector2(64,64)
    if is_instance_valid(elapsed_panel):
        elapsed_panel.size=elapsed_panel.get_combined_minimum_size()
        elapsed_panel.position=Vector2(margin,top.position.y+top.size.y+10)
        quest.position.x=elapsed_panel.position.x+elapsed_panel.size.x+10
    var nw:=minf(w-2*margin,940.0)
    nav_shell.size=Vector2(nw,nav_shell.get_combined_minimum_size().y)
    nav_shell.position=Vector2((w-nav_shell.size.x)*.5,h-margin-nav_shell.size.y)
    var ct:=camera_tools.get_combined_minimum_size()
    camera_tools.size=ct
    camera_tools.position=Vector2(w-margin-ct.x,nav_shell.position.y-ct.y-14)
    if is_instance_valid(overlay):
        if is_instance_valid(identity) and _is_character_page():
            overlay.position=Vector2.ZERO
            overlay.size=size
            return
        if _is_character_page():
            var width_value:=minf(w-2*margin,950.0)
            overlay.size=Vector2(width_value,h-2*margin)
            overlay.position=Vector2((w-width_value)*.5,margin)
            if is_instance_valid(profile_preview):profile_preview.custom_minimum_size.y=clampf(h*.32,180,430)
            return
        var ow:=minf(w-2*margin,720.0)
        var available:=maxf(150.0,nav_shell.position.y-(top.position.y+top.size.y)-78)
        var desired:=overlay_body.get_combined_minimum_size().y+overlay_header.get_combined_minimum_size().y+overlay_footer.get_combined_minimum_size().y+82
        overlay.size=Vector2(ow,minf(available,maxf(200.0,desired)))
        overlay.position=Vector2((w-ow)*.5,nav_shell.position.y-overlay.size.y-12)

func _cancel_sheet_buttons() -> void:
    for node in overlay.find_children("*","Button",true,false):
        if node.has_method("cancel_touch"):node.call("cancel_touch")
func _input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if is_instance_valid(drive_group) and drive_group.is_visible_in_tree() and not menu_open:
        _drive_input(event)
        return
    if is_instance_valid(identity) or not menu_open or not is_instance_valid(overlay_scroll):return
    if event is InputEventScreenTouch:
        if event.pressed and sheet_finger<0:
            # Leave region wheel and name editor to their own gesture handlers.
            for id in ["RegionWheel","CharacterName","RegionCode"]:
                var c:=overlay.find_child(id,true,false) as Control
                if c and c.get_global_rect().has_point(event.position):return
            var header_area:=Rect2(overlay.global_position,Vector2(overlay.size.x,overlay_header.get_global_rect().end.y-overlay.global_position.y))
            var in_header:=header_area.has_point(event.position)
            if not in_header and not overlay_scroll.get_global_rect().has_point(event.position):return
            sheet_finger=event.index
            sheet_origin=event.position
            sheet_scroll_start=overlay_scroll.scroll_vertical
            sheet_drag=false
            sheet_dismiss=in_header
        elif not event.pressed and event.index==sheet_finger:
            var delta_y: float=event.position.y-sheet_origin.y
            var dragged:=sheet_drag
            var close:=dragged and delta_y>85.0 and sheet_dismiss and current_page!="Создание персонажа"
            sheet_finger=-1
            sheet_drag=false
            if dragged:
                _cancel_sheet_buttons()
                if close:_close()
                get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag and event.index==sheet_finger:
        var delta: Vector2=event.position-sheet_origin
        if not sheet_drag and absf(delta.y)>12.0 and absf(delta.y)>absf(delta.x):
            sheet_drag=true
            _cancel_sheet_buttons()
            # Downward drag from the top of a list also dismisses the sheet.
            if sheet_scroll_start<=0 and delta.y>0:sheet_dismiss=true
        if sheet_drag:
            if not sheet_dismiss or delta.y<0.0:
                overlay_scroll.scroll_vertical=maxi(0,roundi(sheet_scroll_start-delta.y))
            get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and menu_open:
        _select(0)
        get_viewport().set_input_as_handled()
