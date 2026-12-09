extends PanelContainer
signal changed(code: String)
const Regions=preload("res://game/regions.gd")
var codes: Array[String]=[]
var index:=0
var prev: Label
var center: Label
var next: Label
var title_label: Label
var finger:=-1
var drag_y:=0.0
var moved:=0.0
var prev2: Label
var next2: Label
func _ready() -> void:
    codes=Regions.codes()
    mouse_filter=Control.MOUSE_FILTER_STOP
    focus_mode=Control.FOCUS_ALL
    custom_minimum_size=Vector2(0,270)
    var style:=StyleBoxFlat.new()
    style.bg_color=Color("#11191d")
    style.border_color=Color("#817b69")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(5)
    add_theme_stylebox_override("panel",style)
    var v:=VBoxContainer.new()
    v.mouse_filter=Control.MOUSE_FILTER_IGNORE
    v.add_theme_constant_override("separation",1)
    add_child(v)
    prev2=_label(20,Color("#7e8d94"))
    prev=_label(28,Color("#b0bbc0"))
    center=_label(46,Color("#e8b83d"))
    next=_label(28,Color("#b0bbc0"))
    next2=_label(20,Color("#7e8d94"))
    title_label=_label(22,Color("#f3f0e7"))
    title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    for label in [prev2,prev,center,next,next2,title_label]:
        label.size_flags_vertical=Control.SIZE_EXPAND_FILL
        label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        v.add_child(label)
    _refresh()
func _label(font_size: int,color_value: Color) -> Label:
    var label:=Label.new()
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size",font_size)
    label.add_theme_color_override("font_color",color_value)
    return label
func select_code(code: String) -> void:
    var found:=codes.find(Regions.canonical(code))
    index=found if found>=0 else 0
    _refresh()
func selected() -> String:
    return codes[index]
func step(amount: int) -> void:
    index=posmod(index+amount,codes.size())
    _refresh()
    changed.emit(selected())
func _refresh() -> void:
    prev2.text=codes[posmod(index-2,codes.size())]
    prev.text=codes[posmod(index-1,codes.size())]
    center.text=codes[index]
    next.text=codes[posmod(index+1,codes.size())]
    next2.text=codes[posmod(index+2,codes.size())]
    title_label.text=Regions.title(selected())
func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and finger<0:
            finger=event.index
            drag_y=0
            moved=0
            grab_focus()
            accept_event()
        elif not event.pressed and event.index==finger:
            finger=-1
            if moved<8:
                if event.position.y<size.y*.28:step(-1)
                elif event.position.y>size.y*.58:step(1)
            accept_event()
    elif event is InputEventScreenDrag and event.index==finger:
        moved+=absf(event.relative.y)
        drag_y+=event.relative.y
        while drag_y>=33:
            step(-1)
            drag_y-=33
        while drag_y<=-33:
            step(1)
            drag_y+=33
        accept_event()
    elif event is InputEventMouseButton and event.pressed:
        match event.button_index:
            MOUSE_BUTTON_WHEEL_UP:step(-1)
            MOUSE_BUTTON_WHEEL_DOWN:step(1)
            MOUSE_BUTTON_LEFT:
                if event.position.y<size.y*.28:step(-1)
                elif event.position.y>size.y*.58:step(1)
        accept_event()
    elif event is InputEventKey and event.pressed:
        if event.keycode==KEY_UP:step(-1);accept_event()
        elif event.keycode==KEY_DOWN:step(1);accept_event()
