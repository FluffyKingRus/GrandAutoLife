extends Control
const A=preload("res://ui/studio/atlas.gd")
const ART=preload("res://ui/studio/character.png")
const Regions=preload("res://game/regions.gd")
const Edit=preload("res://ui/touch_name.gd")
var hud
var codes:=Regions.codes()
var index:=0
var editor:=Edit.new()
var manual:=Edit.new()
var title:=Label.new()
var plate:=Label.new()
var hint:=Label.new()
var hero:TextureRect
var rows:Array[Control]=[]
var creating:bool

func build(owner_hud) -> void:
    hud=owner_hud
    creating=hud.current_page=="Создание персонажа"
    var data:Dictionary=hud.story.profile
    index=maxi(0,codes.find(Regions.canonical(data.region)))
    var bg:=ColorRect.new()
    bg.color=Color("#15191c")
    add_child(bg)
    bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    hero=A.pic(self,A.crop(ART,Rect2(0,0,992,784)),Rect2())
    var row:=_row()
    _piece(row,Rect2(0,785,992,230),0)
    _patch(row,Rect2(512,916,280,73),Rect2(199,131,606,73))
    _editor(row,editor,"CharacterName",Rect2(205,121,600,94),48)
    editor.placeholder_text="Введи имя"
    editor.max_length=32
    editor.text=data.name
    A.hit(row,Rect2(820,111,125,110),"Изменить имя",_focus.bind(editor))
    _label(row,hint,Rect2(66,228,864,44),27,Color("#d3c6b3"))
    hint.text="От 2 до 32 символов"
    row=_row()
    _piece(row,Rect2(0,1070,992,225),0)
    _patch(row,Rect2(654,1171,130,86),Rect2(425,101,371,86))
    var white:=ColorRect.new()
    white.position=Vector2(268,109)
    white.size=Vector2(86,50)
    white.color=Color("#f7f4ed")
    row.add_child(white)
    _label(row,plate,Rect2(252,101,116,61),47,Color("#181513"))
    plate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _label(row,title,Rect2(431,88,356,102),45,A.IVORY)
    title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    title.clip_text=true
    var selector:=A.hit(row,Rect2(45,76,148,139),"Предыдущий регион",step.bind(-1))
    selector.name="RegionWheel"
    A.hit(row,Rect2(798,76,149,139),"Следующий регион",step.bind(1))
    A.hit(row,Rect2(192,76,605,139),"Ввести регион",_edit_code)
    _editor(row,manual,"RegionCode",Rect2(246,99,130,65),42)
    manual.alignment=HORIZONTAL_ALIGNMENT_CENTER
    manual.max_length=3
    manual.theme_type_variation="RegionInput"
    manual.add_theme_constant_override("minimum_character_width",1)
    manual.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
    manual.add_theme_stylebox_override("normal",hud._box(Color("#171a1d"),A.GOLD,2,12))
    manual.size=Vector2(130,65)
    manual.text_changed.connect(_typed)
    manual.focus_exited.connect(func():
        manual.hide()
        if manual.text.is_empty():manual.text=codes[index])
    manual.text_submitted.connect(func(_value):manual.hide())
    manual.hide()
    manual.add_theme_color_override("font_color",A.GOLD)
    row=_row()
    _piece(row,Rect2(0,1297,992,83),0)
    A.hit(row,Rect2(64,0,864,86),"Ввести код вручную",_edit_code)
    row=_row()
    _piece(row,Rect2(0,1383,992,203),0)
    if not creating:
        _patch(row,Rect2(135,1430,105,87),Rect2(244,47,520,87))
        A.caption(row,"Сохранить",Rect2(230,40,532,95),65,A.INK,true)
        var cancel:=A.hit(row,Rect2(38,25,132,132),"Отменить",hud._close)
        A.caption(cancel,"×",Rect2(0,0,132,132),66,A.INK,true)
    var save:=A.hit(row,Rect2(45 if creating else 171,14,775 if not creating else 902,145),"Начать игру" if creating else "Сохранить",_save)
    save.name="ConfirmIdentity"
    resized.connect(_arrange)
    step(0)
    _arrange()

func _row() -> Control:
    var row:=A.surface(self)
    rows.append(row)
    return row

func _piece(row:Control,r:Rect2,y:float) -> void:
    _patch(row,r,Rect2(Vector2(0,y),r.size))

func _patch(row:Control,r:Rect2,to:Rect2) -> void:
    A.pic(row,A.crop(ART,r),to)

func _arrange() -> void:
    if size.x<1 or rows.size()!=4:return
    lift=0.
    var zoom:=minf(size.x/992.,size.y/1210.)
    var h:=size.y/zoom
    var top:=minf(784.,h-801.)
    var gap:float=(h-top-801.)/3.5
    var x:float=(size.x-992*zoom)*.5
    hero.position=Vector2(x,0.)
    hero.size=Vector2(992,top)*zoom
    hero.texture=A.crop(ART,Rect2(0,0,992,top))
    for i in rows.size():
        rows[i].position=Vector2(x,(top+[0,285,512,598][i]+gap*i)*zoom)
        rows[i].scale=Vector2.ONE*zoom

func _editor(row:Control,field:LineEdit,id:String,r:Rect2,pt:int) -> void:
    row.add_child(field)
    field.name=id
    field.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
    field.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    field.add_theme_font_override("font",A.TYPE)
    field.add_theme_font_size_override("font_size",pt)
    field.add_theme_color_override("font_color",A.IVORY)
    field.position=r.position
    field.size=r.size

func _label(row:Control,l:Label,r:Rect2,pt:int,color:Color) -> void:
    row.add_child(l)
    l.mouse_filter=MOUSE_FILTER_IGNORE
    l.add_theme_font_override("font",A.TYPE)
    l.add_theme_font_size_override("font_size",pt)
    l.add_theme_color_override("font_color",color)
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.position=r.position
    l.size=r.size

func _focus(field:LineEdit) -> void:
    field.show()
    field.grab_focus()
    field.edit()
    field.select_all()

func _edit_code() -> void:
    manual.text=""
    _focus(manual)

func _typed(value:String) -> void:
    var idx:=codes.find(Regions.canonical(value))
    if idx>=0:
        index=idx
        _refresh()
    else:
        hint.text="Проверь код региона"

func step(amount:int) -> void:
    index=posmod(index+amount,codes.size())
    manual.text=codes[index]
    manual.hide()
    _refresh()

func _refresh() -> void:
    plate.text=codes[index]
    title.text=Regions.title(plate.text)
    title.add_theme_font_size_override("font_size",clampi(int(490./title.text.length()),19,44))
    hint.text="От 2 до 32 символов"

func _save() -> void:
    if Regions.canonical(manual.text)=="":
        hint.text="Проверь код региона"
        return
    var data:Dictionary=hud.story.profile
    if hud.story.set_profile(editor.text,codes[index],data.outfit,data.hair):
        hud._close()
    else:
        hint.text="Укажи имя от 2 до 32 символов"

var lift:=0.
func _process(_delta:float) -> void:
    if rows.size()!=4:return
    var field:=manual if manual.visible else editor
    var target:=0.
    if field.has_focus() and field.is_editing():
        var viewport_h:=get_viewport_rect().size.y
        var fraction:=1.
        if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and not OS.has_feature("web"):
            fraction-=float(DisplayServer.virtual_keyboard_get_height())/maxf(1.,DisplayServer.window_get_size().y)
        if OS.has_feature("web"):
            fraction=JavaScriptBridge.eval("Math.min(window.visualViewport ? window.visualViewport.height / window.innerHeight : 1, matchMedia('(pointer:coarse)').matches ? 0.43 : 1)",true)
        target=maxf(0.,field.get_global_rect().end.y+lift+32.-viewport_h*fraction)
    if absf(target-lift)<.1:return
    hero.position.y+=lift-target
    for row in rows:row.position.y+=lift-target
    lift=target
