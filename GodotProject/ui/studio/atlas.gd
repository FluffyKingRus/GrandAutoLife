extends RefCounted
## Pixel coordinates in the two approved 992px masters. Never use a whole
## screen as a backdrop. Static ornaments, variable data and hit areas are separate.
const CAR=preload("res://ui/studio/car.png")
const PROFILE=preload("res://ui/studio/profile.png")
const SHEETS=[preload("res://ui/studio/domestic.png"),preload("res://ui/studio/imported.png")]
const TYPE=preload("res://ui/fonts/RussoOne-Regular.ttf")
const INK=Color("#100d09")
const IVORY=Color("#ffeed9")
const GOLD=Color("#ffca59")
const Touch=preload("res://ui/touch_button.gd")

static func crop(tex:Texture2D,source:Rect2) -> AtlasTexture:
    var tile:=AtlasTexture.new()
    tile.atlas=tex
    tile.region=source
    tile.filter_clip=true
    return tile

static func car(model:int) -> Texture2D:
    var cell:=model%6
    return crop(SHEETS[model/6],Rect2(3+627*(cell%2),3+418*(cell/2),621,412))

static func pic(parent:Control,tex:Texture2D,r:Rect2) -> TextureRect:
    var image:=TextureRect.new()
    image.texture=tex
    image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    image.mouse_filter=Control.MOUSE_FILTER_IGNORE
    image.position=r.position
    image.size=r.size
    parent.add_child(image)
    return image

static func region(parent:Control,tex:Texture2D,r:Rect2) -> TextureRect:
    return pic(parent,crop(tex,r),r)

static func hit(parent:Control,r:Rect2,caption:String,action:Callable) -> Button:
    var b:=Touch.new()
    parent.add_child(b)
    b.position=r.position
    b.size=r.size
    b.accessibility_name=caption
    b.flat=true
    for state in ["normal","hover","disabled"]:
        b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    var shade:=StyleBoxFlat.new()
    shade.bg_color=Color(1,.75,.32,.22)
    shade.set_corner_radius_all(20)
    b.add_theme_stylebox_override("pressed",shade)
    b.pressed.connect(action)
    return b

static func caption(parent:Control,content:String,r:Rect2,pt:int,color:=IVORY,center:=false) -> Label:
    var l:=Label.new()
    parent.add_child(l)
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_override("font",preload("res://ui/fonts/DejaVuSansCondensed-Bold.ttf") if "₽" in content else TYPE)
    l.add_theme_font_size_override("font_size",pt)
    l.add_theme_color_override("font_color",color)
    l.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
    l.add_theme_constant_override("shadow_offset_y",3)
    l.add_theme_constant_override("shadow_outline_size",4)
    l.text=content
    var w:=maxf(1,TYPE.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x)
    l.scale.x=minf(.84,r.size.x/w)
    l.position=r.position+Vector2((r.size.x-w*l.scale.x)*.5 if center else 0,(r.size.y-l.get_minimum_size().y)*.5)
    return l

static func fade(parent:Control,r:Rect2,from:Color,to:Color,vertical:=true) -> void:
    var g:=GradientTexture2D.new()
    g.gradient=Gradient.new()
    g.gradient.colors=PackedColorArray([from,to])
    g.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
    pic(parent,g,r)

static func surface(parent:Control) -> Control:
    var node:=Control.new()
    node.mouse_filter=Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    return node

static func navigation(ui,selected:String) -> void:
    var nav:=surface(ui.frame)
    nav.set_meta("dock",true)
    var entries:=[["town","Город"],["garage","Машина"],["storage","Инвентарь"],["business","Бизнес"],["profile","Профиль"]]
    for i in 5:
        var entry:Array=entries[i]
        var active:bool=entry[0]==selected
        var tex:=CAR if (i==1 and active) or (i==4 and not active) else PROFILE
        var x:=roundi(992.*i/5)
        var w:=roundi(992.*(i+1)/5)-x
        var button:=hit(nav,Rect2(x,0,w,157),entry[1],ui._navigate.bind(entry[0]))
        button.name="Tab_"+entry[0]
        var art:=pic(button,crop(tex,Rect2(x,1428,w,157)),Rect2(0,0,w,157))
        art.show_behind_parent=true
        if active and i not in [1,4]:
            var tint:=ShaderMaterial.new()
            tint.shader=preload("res://ui/studio/gild.gdshader")
            art.material=tint
            pic(button,crop(CAR,Rect2(208,1552,181,23)),Rect2(8,124,181,23))
        button.clip_contents=true

static func bar(parent:Control,progress:float,r:Rect2) -> void:
    for i in 8:
        var width:=r.size.x/8.
        var box:=Rect2(r.position+Vector2(width*i,0),Vector2(width+1,r.size.y))
        pic(parent,crop(CAR,Rect2(431 if i<roundi(progress*8) else 559,745,42,21)),box)

static func header(ui,parent:Control,tex:Texture2D,back:Callable) -> void:
    region(parent,tex,Rect2(0,0,660,79))
    pic(parent,crop(tex,Rect2(351,0,285,79)),Rect2(660,0,234,79))
    region(parent,tex,Rect2(894,0,98,79))
    hit(parent,Rect2(0,0,124,86),"Назад",back)
    hit(parent,Rect2(888,0,104,86),"Пополнить баланс",ui._notice.bind("Пополнение за просмотр рекламы пока недоступно"))
    var value:String=ui.Metal.amount(ui.player.rubles)
    var width:=minf(305,TYPE.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x*.84)
    pic(parent,crop(tex,Rect2(672,13,48,53)),Rect2(823-width,13,48,53))
    caption(parent,value,Rect2(880-width,0,width,77),48)

static func bottom(ui,parent:Control,profile:bool) -> void:
    var data:Array
    var tex:Texture2D
    var top:int
    if profile:
        tex=PROFILE
        top=1120
        data=[["Задания",ui.go.bind("tasks")],["Достижения",ui.go.bind("daily")],["Имущество",ui.go.bind("property")],["Настройки",ui._open_external.bind("Настройки","profile","profile")]]
    else:
        tex=CAR
        top=1136
        data=[]
        for name in ["Диагностика","Внешний вид","Документы","Продать"]:
            data.append([name,ui._service_details.bind(name)])
    for i in 4:
        var r:=Rect2(10+486*(i%2),top+134*(i/2),486,134)
        var dest:=r
        if not profile:
            dest.position.y=1060+162*(i/2)
        pic(parent,crop(tex,r),dest)
        hit(parent,dest,data[i][0],data[i][1])

static func vehicle(ui,parent:Control) -> void:
    var s=ui.story
    var model:int=s.fleet.model
    pic(parent,car(model),Rect2(0,72,992,672))
    fade(parent,Rect2(0,567,992,222),Color("#08090b00"),Color("#08090b"))
    header(ui,parent,CAR,ui.go.bind("town"))
    caption(parent,s.Fleet.NAMES[model],Rect2(40,651,647,83),75)
    caption(parent,"Состояние  %d%%"%s.car_condition(),Rect2(43,726,242,49),35,Color("#decebd"))
    bar(parent,s.car_condition()*.01,Rect2(305,745,336,21))
    var wheel:=pic(parent,crop(CAR,Rect2(74,1044,77,73)),Rect2(781,625,109,103))
    wheel.material=ShaderMaterial.new()
    wheel.material.shader=preload("res://ui/studio/round.gdshader")
    caption(parent,"Сесть за руль",Rect2(693,724,285,48),35,IVORY,true)
    var ready:bool=s.trade.ready(s)
    hit(parent,Rect2(683,617,302,163),"Сесть за руль",ui._request_drive if ready else ui._notice.bind(s.drive_issue()))
    if s.component_condition("radiator")<=0:
        region(parent,CAR,Rect2(0,788,992,116))
    else:
        pic(parent,crop(CAR,Rect2(0,1025,992,110)),Rect2(0,789,992,112))
        pic(parent,crop(CAR,Rect2(540,1036,342,83)),Rect2(198,800,643,83))
        pic(parent,crop(CAR,Rect2(575,1039,85,80)),Rect2(69,802,85,80))
        pic(parent,ui.hud._icon("car",GOLD),Rect2(74,805,75,75))
        caption(parent,"Детали  %d / %d  ·  %s"%[s.installed_total(),s.total_slots(),"На ходу" if ready else "Нужна сборка"],Rect2(212,799,690,86),39)
        hit(parent,Rect2(24,790,946,112),"Автопарк",ui.go.bind("park"))
    region(parent,CAR,Rect2(0,908,992,114))
    var count:=0
    for item in s.items+[s.carried]:
        if s.COMPLETE.has(item.get("id","")) and item.condition>0:
            for slot in s.assembly_slots():
                if slot.id==item.id and (slot.current.is_empty() or slot.current.condition<item.condition):
                    count+=1
                    break
    var circle:=StyleBoxFlat.new()
    circle.bg_color=Color("#251907")
    circle.set_corner_radius_all(32)
    var chip:=Panel.new()
    parent.add_child(chip)
    chip.add_theme_stylebox_override("panel",circle)
    chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
    chip.position=Vector2(878,942)
    chip.size=Vector2(48,48)
    caption(parent,str(count),Rect2(879,940,46,54),39,GOLD,true)
    hit(parent,Rect2(19,908,955,115),"Установить / заменить запчасти",ui._open_garage)
    bottom(ui,parent,false)

static func best(s) -> Dictionary:
    var rows:Array=s.registry.data.cars.duplicate()
    if s.stage>0 and not s.business.needs_shell:rows.push_front(s.registry.record(s))
    var best_row:={}
    var highest:=-1
    for row in rows:
        var health:=0
        for part in row.parts:health+=int(part.condition)
        var value:int=500+row.parts.size()*175+roundi(float(health)/maxi(1,row.parts.size()))*28+s.Fleet.VALUES[row.model]+(650 if row.tune else 0)
        for shop in row.prep:value+=s.trade.PREP[shop][1]
        if value>highest:
            highest=value
            best_row=row
    return best_row

static func profile(ui,parent:Control) -> void:
    var s=ui.story
    var p=ui.player
    var tex:=PROFILE
    var portrait:=region(parent,tex,Rect2(0,78,992,624))
    var look:=ShaderMaterial.new()
    look.shader=preload("res://ui/studio/look.gdshader")
    look.set_shader_parameter("hair",s.profile.hair)
    look.set_shader_parameter("outfit",s.profile.outfit)
    portrait.material=look
    header(ui,parent,tex,ui.go.bind(ui.previous))
    var rename=ui._open_external.bind("Настройка персонажа","profile","profile")
    var label:=caption(parent,s.profile.name,Rect2(39,184,394,89),80)
    var x:=minf(453,55+label.get_minimum_size().x*label.scale.x)
    pic(parent,crop(tex,Rect2(287,200,69,66)),Rect2(x,200,69,66))
    hit(parent,Rect2(26,176,508,100),"Изменить имя",rename)
    region(parent,tex,Rect2(42,280,34,41))
    caption(parent,"Заколдобино",Rect2(86,277,191,46),31,Color("#edcfaa"))
    region(parent,tex,Rect2(25,356,141,111))
    pic(parent,crop(tex,Rect2(69,383,5,55)),Rect2(74,382,42,58))
    caption(parent,str(p.level),Rect2(65,383,62,54),49,GOLD,true)
    caption(parent,"Уровень %d"%p.level,Rect2(175,361,240,59),45)
    var xp:float=float(p.xp)/maxi(1,p.xp_goal)
    bar(parent,xp,Rect2(40,476,212,21))
    caption(parent,"%d%%"%roundi(100*xp),Rect2(264,465,65,41),29)
    caption(parent,"%d / %d XP"%[p.xp,p.xp_goal],Rect2(45,500,266,35),27)
    region(parent,tex,Rect2(34,564,63,64))
    caption(parent,"Репутация %d"%s.reputation,Rect2(106,560,317,65),37)
    var owned:int=s.registry.data.cars.size()+int(s.stage>0 and not s.business.needs_shell)
    var stats:=[str(s.economy.day()),"%d (%d)"%[owned,owned+s.registry.data.sales],str(s.trade.owned.size()+int(s.business.level>0))]
    region(parent,tex,Rect2(0,701,992,148))
    for i in 3:
        var left:=26+318*i
        pic(parent,crop(tex,Rect2(239,711,53,71)),Rect2(left+72,711,168,71))
        caption(parent,stats[i],Rect2(left,699,305,94),67,GOLD,true)
    region(parent,tex,Rect2(0,850,992,120))
    hit(parent,Rect2(16,850,960,120),"Изменить внешность",rename)
    var row:=best(s)
    region(parent,tex,Rect2(0,972,992,146))
    pic(parent,crop(tex,Rect2(699,987,120,112)),Rect2(54,987,280,112))
    pic(parent,crop(tex,Rect2(699,1047,160,40)),Rect2(370,1047,520,40))
    if not row.is_empty():
        var thumb:=pic(parent,car(row.model),Rect2(56,976,280,141))
        var vignette:=ShaderMaterial.new()
        vignette.shader=preload("res://ui/studio/thumb.gdshader")
        vignette.set_shader_parameter("cell",Vector2(int(row.model)%2,int(row.model%6)/2))
        thumb.material=vignette
    caption(parent,"Нет машины" if row.is_empty() else s.Fleet.NAMES[row.model],Rect2(384,1045,484,42),35,Color("#dfceba"))
    hit(parent,Rect2(15,972,960,146),"Моё авто",ui._profile_vehicle.bind(row))
    bottom(ui,parent,true)

static func build(ui,show_profile:bool) -> void:
    var board:=surface(ui.frame)
    board.set_meta("master",true)
    board.set_meta("portrait",show_profile)
    board.size=Vector2(992,1428)
    fade(board,Rect2(0,0,992,1428),Color("#090a0d"),Color("#08090a"))
    if show_profile:profile(ui,board)
    else:vehicle(ui,board)

# Preserve face, car and glyph aspect ratios. Distribute extra phone height
# between the rows, reserving a little overscan for the header photograph.
static func arrange(board:Control,height:float) -> void:
    var factor:=640./992.
    var logical:=height/factor
    var extra:=maxf(0.,logical-1428.)
    board.scale=Vector2.ONE*minf(factor,height/1428.)
    board.position.x=(640.-992.*board.scale.x)*.5
    board.size.y=maxf(1428.,logical)
    board.clip_contents=true
    var profile_page:bool=board.get_meta("portrait")
    var zoom:=1.+minf(.18 if profile_page else .10,extra/2300.)
    for child:Control in board.get_children():
        if not child.has_meta("origin"):
            child.set_meta("origin",child.position)
            child.set_meta("basis",child.scale)
        var at:Vector2=child.get_meta("origin")
        var y:=at.y
        child.position=at
        child.scale=child.get_meta("basis")
        if child.get_index()==0:
            child.size.y=board.size.y
            continue
        if child.get_index()==1:
            child.scale=Vector2.ONE*zoom
            child.position.x=-496.*(zoom-1.)
            continue
        if y<70.:continue
        var shift:=0.
        if profile_page:
            if y>=1240:shift=.95
            elif y>=1100:shift=.80
            elif y>=970:shift=.61
            elif y>=850:shift=.43
            elif y>=695:shift=.24
            else:shift=.09
        else:
            if y>=1200:shift=.95
            elif y>=1030:shift=.78
            elif y>=905:shift=.6
            elif y>=785:shift=.38
            elif y>=610:shift=.24
            else:
                child.size.y=222.+extra*.24
                continue
        child.position.y+=extra*shift
