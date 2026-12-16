extends Control
const TouchButton=preload("res://ui/touch_button.gd")
const Metal=preload("res://ui/metal.gd")
const GOLD=Color("#ffcb53")
const INK=Color("#202223")
const LIGHT=Color("#f3f0e7")
const MUTED=Color("#b9b7b0")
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
# Only the shared widgets, current driving controls and studio identity remain.
var world: Node3D
var player: CharacterBody3D
var story: Node
var overlay: PanelContainer
var modal_shade: ColorRect
var identity: Control
var menu_open := false
var current_page := ""
var drive_group: Control
var cockpit
var prologue_car: Node3D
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

func drive_target() -> Node3D:
    return prologue_car if is_instance_valid(prologue_car) else story.get("chassis")

func _ready() -> void:
    world=get_parent().get_parent() as Node3D
    player=world.get_node("Player") as CharacterBody3D
    story=world.get_node("Story")
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme=_theme()
    _make_drive()
    _make_identity_layer()
    resized.connect(_layout)
    _layout()
    print("HUD_READY unified")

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
    drive_notice=_label("",18,MUTED)
    stack.add_child(drive_notice)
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
        drive_group.show()
        drive_refresh=0.0
    else:
        drive_group.hide()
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

func _part_icon(id: String) -> String:
    return "vossen" if id=="wheel" else id

func _make_identity_layer() -> void:
    modal_shade=ColorRect.new()
    modal_shade.name="IdentityShade"
    modal_shade.color=Color("#141211")
    modal_shade.mouse_filter=Control.MOUSE_FILTER_STOP
    add_child(modal_shade)
    modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay=_panel(self,"IdentityPanel")
    overlay.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.hide()
    modal_shade.hide()

func _open(page: String) -> void:
    var locations:=get_parent().get_node_or_null("Locations")
    # Bare main.tscn is a world/physics diagnostic scene, not a second game UI.
    if not locations:return
    if page not in ["Создание персонажа","Настройка персонажа"]:
        locations.call("open_shared_menu",page)
        return
    if is_instance_valid(identity):
        overlay.remove_child(identity)
        identity.queue_free()
    current_page=page
    menu_open=true
    player.set("controls_enabled",false)
    player.call("cancel_destination")
    identity=preload("res://ui/studio/identity.gd").new()
    overlay.add_child(identity)
    identity.call("build",self)
    modal_shade.show()
    overlay.show()
    _layout()

func _close() -> void:
    if current_page=="Создание персонажа" and str(story.get("profile").get("name","")).is_empty():return
    if current_page in ["Создание персонажа","Настройка персонажа"]:
        var data: Dictionary=story.get("profile")
        player.call("apply_appearance",int(data.get("outfit",0)),int(data.get("hair",0)))
    menu_open=false
    current_page=""
    modal_shade.hide()
    player.set("controls_enabled",true)
    if is_instance_valid(identity):
        overlay.remove_child(identity)
        identity.queue_free()
        identity=null
    overlay.hide()

func _layout() -> void:
    if size.x<10 or size.y<10:return
    if is_instance_valid(cockpit):cockpit.layout(size.x,size.y)
    if is_instance_valid(overlay):
        overlay.position=Vector2.ZERO
        overlay.size=size

func _input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if is_instance_valid(drive_group) and drive_group.is_visible_in_tree() and not menu_open:
        _drive_input(event)

func _unhandled_input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and menu_open:
        _close()
        get_viewport().set_input_as_handled()
