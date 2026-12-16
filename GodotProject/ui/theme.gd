extends RefCounted
const Metal=preload("res://ui/metal.gd")
const GOLD=Color("#ffcb53")
const INK=Color("#202223")
const LIGHT=Color("#f3f0e7")
const MUTED=Color("#b9b7b0")

static func box(fill: Color,border: Color,thickness: int=2,radius: int=13) -> StyleBoxFlat:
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
static func build() -> Theme:
    var t:=Theme.new()
    t.default_font = preload("res://ui/fonts/DejaVuSansCondensed.ttf")
    t.default_font_size=24
    t.set_color("font_color","Label",LIGHT)
    t.set_stylebox("panel","PanelContainer",box(Color(.115,.12,.125,.94),Color("#817b69")))
    t.set_stylebox("normal","Button",box(Color("#292b2d"),Color("#727067")))
    t.set_stylebox("hover","Button",box(Color("#3a3831"),GOLD,3))
    t.set_stylebox("pressed","Button",box(GOLD,Color("#f9dc85"),2))
    t.set_stylebox("disabled","Button",box(Color("#404244"),Color("#66686a")))
    t.set_stylebox("focus","Button",box(Color(0,0,0,0),GOLD,3))
    t.set_color("font_color","Button",LIGHT)
    t.set_color("font_hover_color","Button",LIGHT)
    t.set_color("font_pressed_color","Button",INK)
    t.set_color("font_disabled_color","Button",MUTED)
    t.set_stylebox("background","ProgressBar",box(Color("#151718"),Color("#55564e"),1,7))
    t.set_stylebox("fill","ProgressBar",box(GOLD,GOLD,0,7))
    t.set_constant("separation","HBoxContainer",8)
    t.set_constant("separation","VBoxContainer",12)
    var field:=box(Color("#141211"),Color("#987c55"),1,12)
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
    t.set_stylebox("normal","SheetAction",box(Color("#303b40"),Color("#526168"),1,12))
    t.set_stylebox("hover","SheetAction",box(Color("#39474c"),GOLD,1,12))
    Metal.apply(t)
    return t
