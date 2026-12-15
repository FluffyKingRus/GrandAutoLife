extends CanvasLayer

const END := 17.5
const LINES := [
    "Машина — всего лишь железяка.\nГлавное, ты цел и невредим.",
    "Ты потерял всё. Своё место в этом мире придётся завоевать с нуля.",
    "Начни там, где ты есть.\nОглянись. Что вокруг тебя может пригодиться?",
    "Знакомься. Это твоя новая жизнь\nв Заколдобино."
]
var sky:=ShaderMaterial.new()
const Preview = preload("res://ui/hero_preview.gd")
var figure:Preview
var caption:Label
var flash:ColorRect
var model:Node3D

func setup(hero:Node3D) -> void:
    layer=51
    figure=Preview.new()
    caption=Label.new()
    flash=ColorRect.new()
    var field:=ColorRect.new()
    add_child(field)
    field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sky.shader=preload("res://prologue/tunnel.gdshader")
    field.material=sky
    add_child(figure)
    figure.setup(hero)
    figure.custom_minimum_size=Vector2.ZERO
    figure.viewport.transparent_bg=true
    figure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var eye:=figure.viewport.get_camera_3d()
    eye.position=Vector3(0,2.4,-2.8)
    eye.look_at(Vector3.ZERO,Vector3.UP)
    eye.size=3.45
    model=figure.model
    for side in ["L","R"]:
        model.get_node("Eye"+side).hide()
        var lid:=model.get_node("Iris"+side) as MeshInstance3D
        lid.scale=Vector3(.034,.004,.007)
    model.get_node("ArmL").rotation.z=-.42
    model.get_node("ArmR").rotation.z=.34
    model.get_node("HipL/KneeL").rotation.x=-.19
    model.get_node("HipL").rotation.x=.16
    var rim:=DirectionalLight3D.new()
    eye.get_parent().add_child(rim)
    rim.light_color=Color("#ffdfac")
    rim.light_energy=1.65
    rim.rotation_degrees=Vector3(-19,0,0)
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
    var size3:=lerpf(1.,.05,travel)
    model.rotation=Vector3(1.34+.16*travel,.25*sin(.32*t),.15*cos(t*.46))
    model.scale=Vector3.ONE*size3
    var center:=Vector3(.09*sin(t*.71),0.,lerpf(-.39,.96,travel))
    model.position=center-model.basis.y*.92
    figure.modulate.a=1.-smoothstep(14.,16.6,t)
    var index:=mini(3,int(t/4.15))
    var age:=t-4.15*index
    caption.text=LINES[index]
    caption.size=Vector2(minf(area.x*.9,900.),area.y*.26)
    caption.position=Vector2((area.x-caption.size.x)*.5,area.y*.715)
    caption.add_theme_font_size_override("font_size",int(minf(area.x*.043,area.y*.038)))
    caption.modulate.a=smoothstep(.0,.4,age)*(1.-smoothstep(3.62,4.14,age))
    flash.color=Color(0,0,0,1.-smoothstep(0.,.9,t)) if t<1. else Color(1.,1.,1.,smoothstep(15.96,END,t))
