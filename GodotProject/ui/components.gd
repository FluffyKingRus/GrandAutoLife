extends RefCounted
const TouchButton=preload("res://ui/touch_button.gd")
const Palette=preload("res://ui/theme.gd")
const Icons=preload("res://ui/icons.gd")
const LIGHT=Palette.LIGHT
const INK=Palette.INK

static func label(text: String,font_size: int=29,c: Color=LIGHT) -> Label:
    var l:=Label.new()
    l.text=text
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",c)
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return l
static func button(text: String,action: Callable,id: String="",gold: bool=false) -> Button:
    var b:=TouchButton.new() as Button
    b.text=text
    b.custom_minimum_size=Vector2(64,58)
    if id!="":
        b.icon=Icons.texture(id,INK if gold else LIGHT)
        b.expand_icon=true
        b.add_theme_constant_override("icon_max_width",42)
    if gold:
        b.theme_type_variation="GoldButton"
    b.pressed.connect(action)
    return b
static func panel(parent: Node,id: String) -> PanelContainer:
    var p:=PanelContainer.new()
    p.name=id
    parent.add_child(p)
    return p
static func progress(value: float,total: float) -> ProgressBar:
    var p:=ProgressBar.new()
    p.max_value=total
    p.value=value
    p.show_percentage=false
    p.custom_minimum_size=Vector2(0,14)
    p.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return p

static func part_icon(id: String) -> String:
    return "vossen" if id=="wheel" else id

