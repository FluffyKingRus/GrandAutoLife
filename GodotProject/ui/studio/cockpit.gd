extends Control
const Atlas=preload("res://ui/studio/atlas.gd")
const Dial=preload("res://ui/studio/instruments.svg")
const Gold=Color("#ffcc52")
var hud
var beam:SpotLight3D
var cluster:=0.
var meter_scale:=1.
var buttons:={}
var active:=false

func attach(host) -> void:
    hud=host
    mouse_filter=MOUSE_FILTER_IGNORE
    host.drive_group.add_child(self)
    host.drive_group.move_child(self,0)
    host.drive_info.hide()
    for b in [host.drive_left,host.drive_right]:
        b.mouse_filter=MOUSE_FILTER_IGNORE
    for key in host.drive_buttons:
        var b:Button=host.drive_buttons[key]
        b.reparent(host.drive_group,false)
        b.custom_minimum_size=Vector2.ZERO
        b.icon=null
        b.text=""
        b.flat=true
        b.accessibility_name={"car_horn":"Сигнал","car_handbrake":"Ручник","car_left":"Влево","car_right":"Вправо","car_gas":"Газ","car_brake":"Тормоз / задний ход"}[key]
        b.clip_text=true
        for state in ["normal","hover","pressed","hover_pressed","focus"]:
            b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    host.drive_exit.text=""
    host.drive_exit.icon=null
    host.drive_exit.accessibility_name="Выйти из машины"
    host.drive_exit.custom_minimum_size=Vector2.ZERO
    host.drive_exit.flat=true
    for name in ["Настройки","Уведомления","Задания","Инвентарь","Магазин","Профиль","Фары"]:
        buttons[name]=Atlas.hit(self,Rect2(),name,action.bind(name))
    buttons["МагазинV"]=Atlas.hit(self,Rect2(),"Воссены",action.bind("Магазин"))

func setup_ride(prologue:bool) -> void:
    for key in buttons:
        buttons[key].visible = not prologue or key == "Фары"
    hud.drive_exit.visible = not prologue
    if is_instance_valid(beam):beam.queue_free()
    beam = null
    active = false
    queue_redraw()

func action(page:String) -> void:
    if page=="Фары":
        if not is_instance_valid(beam):
            beam=SpotLight3D.new()
            hud.drive_target().add_child(beam)
            beam.position=Vector3(0,.8,-1.85)
            beam.rotation_degrees.x=-9
            beam.spot_range=23
            beam.spot_angle=32
            beam.light_color=Color("#ffe6a5")
            beam.light_energy=5
        active=not active
        beam.visible=active
        queue_redraw()
        return
    var locations=hud.get_node_or_null("../Locations")
    if page=="Профиль" and locations:
        if absf(hud.story.chassis.speed)>.3:
            hud.story.chassis.status_text="Остановись, чтобы открыть профиль"
            return
        hud.story.chassis._leave()
        if not hud.story.is_driving():locations.go("profile")
        return
    hud.story.chassis.clear_input()
    hud._open(page)

func rect(control:Control,r:Rect2) -> void:
    control.position=r.position
    control.size=r.size

func layout(w:float,h:float) -> void:
    var factor:=minf(w/590.,h/1030.)
    position=Vector2((w-590*factor)/2.,0)
    scale=Vector2.ONE*factor
    size=Vector2(590,h/factor)
    meter_scale=clampf(size.y/1280.,.77,1.)
    cluster=size.y-194-207*meter_scale
    var areas:={"Профиль":Rect2(10,12,204,101),"Настройки":Rect2(453,133,59,61),"Уведомления":Rect2(16,213,62,63),"Задания":Rect2(16,287,62,63),"Инвентарь":Rect2(16,361,62,63),"Магазин":Rect2(393,23,186,48),"МагазинV":Rect2(427,73,152,48),"Фары":Rect2(497,cluster-202,80,61)}
    for key in buttons:rect(buttons[key],areas[key])
    for pair in [[hud.drive_exit,Rect2(518,133,60,61)],[hud.drive_buttons.car_horn,Rect2(497,cluster-130,80,61)],[hud.drive_buttons.car_handbrake,Rect2(497,cluster-58,80,65)],[hud.drive_buttons.car_left,Rect2(26,size.y-147,105,92)],[hud.drive_buttons.car_right,Rect2(146,size.y-147,105,92)],[hud.drive_buttons.car_brake,Rect2(375,size.y-127,90,81)],[hud.drive_buttons.car_gas,Rect2(482,size.y-181,79,137)],[hud.drive_right,Rect2(375,size.y-184,190,154)]]:
        rect(pair[0],Rect2(position+pair[1].position*factor,pair[1].size*factor))
    queue_redraw()

func txt(value:String,x:float,y:float,pt:int,col:=Color.WHITE,max_w:=200.) -> void:
    var font:Font=Atlas.TYPE
    var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
    var origin:=Vector2(295.*(1.-meter_scale),cluster) if drawing_meter else Vector2.ZERO
    var factor:=meter_scale if drawing_meter else 1.
    draw_set_transform(origin+Vector2(x,y)*factor,0,Vector2(minf(1.,max_w/maxf(1.,width)),1)*factor)
    draw_string(font,Vector2(-width*.5,1),value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color.BLACK)
    draw_string(font,Vector2(-width*.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)
    draw_set_transform(origin,0,Vector2.ONE*factor)

var drawing_meter:=false
func plate(r:Rect2,red:=false,pressed:=false) -> void:
    var box=hud.Metal.skin("hot" if pressed else "key")
    draw_style_box(box,Rect2(r.position+Vector2(0,4),r.size))
    if red:
        var hazard:=StyleBoxFlat.new()
        hazard.set_corner_radius_all(16)
        hazard.set_border_width_all(2)
        hazard.border_color=Color("#ff7459")
        hazard.bg_color=Color("#671915a0")
        hazard.shadow_color=Color("#ff2d116b")
        hazard.shadow_size=8
        draw_style_box(hazard,r)

func icon(key:String,x:float,y:float,d:float,col:=Gold) -> void:
    draw_texture_rect(hud._icon(key,col),Rect2(x-d*.5,y-d*.5,d,d),false)

func line_bar(x:float,y:float,w:float,v:float,col:Color) -> void:
    draw_line(Vector2(x,y),Vector2(x+w,y),Color("#56514a"),7,true)
    draw_line(Vector2(x,y),Vector2(x+w*clampf(v,0,1),y),col,7,true)

func _draw() -> void:
    if not is_instance_valid(hud):return
    var s=hud.story
    var p=hud.player
    var car=hud.drive_target()
    var prologue:bool=is_instance_valid(hud.prologue_car)
    drawing_meter=true
    var y:=0.
    draw_set_transform(Vector2(295.*(1.-meter_scale),cluster),0,Vector2.ONE*meter_scale)
    var speed:float=absf(car.speed)*3.6
    var angle:=deg_to_rad(145+clampf(speed,0,180)*250./180.)
    var c:=Vector2(295,y+116)
    draw_texture_rect(Dial,Rect2(0,y,590,210),false)
    for i in 37:
        var v:=Vector2.from_angle(deg_to_rad(145+i*250./36.))
        draw_line(c+v*89,c+v*(79 if i%4==0 else 85),Color("#fff6e2"),2 if i%4==0 else 1,true)
        if i%4==0:
            var q:=c+v*67
            txt(str(i*5),q.x,q.y+4,13)
    var tip:=Vector2.from_angle(angle)
    for w in [10,6,3,1]:
        draw_line(c+tip*43,c+tip*98,Color("#ff420637") if w>3 else (Color.ORANGE_RED if w==3 else Gold),w,true)
    txt(str(roundi(speed)),295,y+111,44)
    txt("км/ч",295,y+135,16)
    txt("N" if speed<.4 else ("R" if car.speed<0 else "D"),295,y+177,22,Gold)
    txt("%d°C"%roundi(car.temperature),137,y+99,19)
    line_bar(47,y+115,117,car.temperature/120.,Color.ORANGE_RED if car.temperature>=100 else Color.GREEN_YELLOW)
    if prologue:
        txt("%d"%roundi(car.rpm),107,y+151,19)
        txt("об/мин",107,y+173,14,Gold)
    else:
        draw_texture_rect_region(Atlas.CAR,Rect2(42,y+134,30,29),Rect2(673,16,45,46))
        txt(hud.Metal.amount(s.trade.price(s,"Автосалон")),125,y+151,17,Color.WHITE,103)
        txt("Рыночная стоимость",106,y+173,13,Gold,139)
    var fuel:float=100. if prologue else s.district.state.fuel
    txt("%d%%"%fuel,497,y+99,19)
    line_bar(426,y+115,116,fuel/100.,Color.GREEN_YELLOW)
    txt("%d%%"%(car.condition if prologue else s.car_condition()),508,y+151,19)
    txt("Состояние авто",487,y+173,13,Gold,127)
    draw_set_transform(Vector2.ZERO)
    drawing_meter=false
    y=cluster
    for i in 2:
        var key:String=["car_left","car_right"][i]
        var start:=26+120*i
        plate(Rect2(start,size.y-151,105,92),false,hud.drive_buttons[key].button_pressed)
        var a:=Vector2(start+52,size.y-100)
        var b:=Vector2(21 if i else -21,0)
        draw_multiline(PackedVector2Array([a-b,a+b,a+b,a+Vector2(0,18),a+b,a-Vector2(0,18)]),Gold,5,true)
        var ped:Button=hud.drive_buttons["car_gas" if i else "car_brake"]
        var r:=Rect2((ped.position-position)/scale,ped.size/scale)
        draw_texture_rect(gas if i else brake,r,false,Color("#ffca7a") if ped.button_pressed else Color.WHITE)
    for i in 3:
        var off:=y-206+72*i
        plate(Rect2(497,off,80,61),false,active if i==0 else hud.drive_buttons["car_horn" if i==1 else "car_handbrake"].button_pressed)
        icon(["lamp","horn","handbrake"][i],537,off+34,49,Color("#ff624e") if i==2 else (Color.WHITE if i==0 and active else Gold))
    if prologue:return
    top(s,p)
    var msg:String=hud.drive_notice.text.get_slice("\n",0)
    if not msg.is_empty() and not msg.begins_with("Обзор"):
        plate(Rect2(94,211,382,44))
        txt(msg,285,243,17,Gold,366)

func top(s,p) -> void:
    plate(Rect2(22,25,196,63))
    draw_texture_rect(preload("res://ui/studio/badge.svg"),Rect2(13,20,78,82),false)
    txt(str(p.level),53,61,30,Gold,31)
    txt("%d / %d XP"%[p.xp,p.xp_goal],149,54,16,Gold,126)
    line_bar(96,71,109,float(p.xp)/p.xp_goal,Gold)
    plate(Rect2(228,12,156,75))
    icon("person",249,36,19)
    icon("clock",249,69,20)
    txt("Возраст · %d лет"%p.age,320,43,15,Atlas.IVORY,114)
    txt(s.economy.clock_text(),319,74,15,Atlas.IVORY,114)
    for i in 2:
        var x:=431 if i else 393
        plate(Rect2(x,21+48*i,580-x,44))
        if i:icon("vossen",458,94,29)
        else:draw_texture_rect_region(Atlas.CAR,Rect2(405,32,34,32),Rect2(673,16,45,46))
        draw_texture_rect_region(Atlas.CAR,Rect2(538,30+48*i,36,34),Rect2(897,5,77,66))
        txt(str(p.vossens) if i else hud.Metal.amount(p.rubles),501 if i else 488,54+48*i,17,Color.WHITE,90)
    plate(Rect2(13,133,433,61),true)
    txt("⚠",54,177,30,Color.ORANGE_RED)
    txt("Ущерб · "+hud.Metal.amount(s.registry.data.fine).trim_suffix(" ₽")+" / "+hud.Metal.amount(s.registry.DAMAGE_LIMIT),173,158,16,Gold,211)
    icon("car",315,152,28)
    txt("Штрафстоянка",389,158,13,Atlas.IVORY,99)
    txt("При достижении лимита · 15 суток / Штрафстоянка",251,182,13,Atlas.IVORY,348)
    for i in 2:
        plate(Rect2(453+65*i,129,60,61))
        icon("exit" if i else "settings",483+65*i,164,39)
    for i in 3:
        plate(Rect2(16,209+74*i,62,63))
        icon(["phone","quest","bag"][i],47,244+74*i,42)
        if (i==0 and not s.registry.data.mail.is_empty()) or (i==1 and not s.claimed.has("trial")):
            draw_circle(Vector2(69,221+74*i),9,Color.ORANGE_RED)

const gas=preload("res://ui/studio/gas.svg")
const brake=preload("res://ui/studio/brake.svg")
