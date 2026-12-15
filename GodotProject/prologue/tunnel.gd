extends CanvasLayer

const END := 17.5
const LINES := [
    "Машина — всего лишь железяка.\nГлавное, ты цел и невредим.",
    "Ты потерял всё. Своё место в этом мире придётся завоевать с нуля.",
    "Начни там, где ты есть.\nОглянись. Что вокруг тебя может пригодиться?",
    "Знакомься. Это твоя новая жизнь\nв Заколдобино."
]
var sky:=ShaderMaterial.new()
var figure:TextureRect
var caption:Label
var flash:ColorRect


func setup() -> void:
    layer=51
    figure=TextureRect.new()
    caption=Label.new()
    flash=ColorRect.new()
    var field:=ColorRect.new()
    add_child(field)
    field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sky.shader=preload("res://prologue/tunnel.gdshader")
    field.material=sky
    add_child(figure)
    figure.texture=preload("res://prologue/traveller.png")
    figure.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    figure.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    figure.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(caption)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    caption.add_theme_font_override("font",preload("res://ui/studio/atlas.gd").TYPE)
    caption.add_theme_color_override("font_color",Color("#fff5de"))
    caption.add_theme_constant_override("line_spacing",9)
    add_child(flash)
    flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    update_time(0.)

func update_time(t:float) -> void:
    var area:=get_viewport().get_visible_rect().size
    sky.set_shader_parameter("elapsed",t)
    sky.set_shader_parameter("ratio",area.aspect())
    var travel:=smoothstep(.55,16.9,t)
    var height:=minf(area.y*.65,area.x*1.52)*lerpf(1.,.04,travel)
    figure.size=Vector2(height*.563,height)
    figure.pivot_offset=figure.size*.5
    figure.position=area*Vector2(.5+.037*sin(t*.71),lerpf(.402,.32,travel))-figure.pivot_offset
    figure.rotation=.085*cos(t*.46)
    figure.modulate.a=1.-smoothstep(14.,16.6,t)
    var index:=mini(3,int(t/4.15))
    var age:=t-4.15*index
    caption.text=LINES[index]
    caption.size=Vector2(minf(area.x*.9,900.),area.y*.26)
    caption.position=Vector2((area.x-caption.size.x)*.5,area.y*.715)
    caption.add_theme_font_size_override("font_size",int(minf(area.x*.043,area.y*.038)))
    caption.modulate.a=smoothstep(.0,.4,age)*(1.-smoothstep(3.62,4.14,age))
    flash.color=Color(0,0,0,1.-smoothstep(0.,.9,t)) if t<1. else Color(1.,1.,1.,smoothstep(15.96,END,t))
