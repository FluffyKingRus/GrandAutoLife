extends Control
const Atlas=preload("res://ui/studio/atlas.gd")
const ART=preload("res://ui/studio/controls.png")
const WHEEL=preload("res://ui/studio/steering.png")
const HINTS=["Температура двигателя","Остаток топлива","Состояние автомобиля","Рыночная стоимость авто"]
var wheel_mode:=false
var prefs:=ConfigFile.new()
var hint:=-1
var hint_until:=0
var last_fine:=-1
var damage_until:=0
var parked:=false
var wheel_center:=Vector2.ZERO
var wheel_angle:=0.
var steering_id:=-999
var last_angle:=0.
var wheel_touch:=Rect2()

const Gold=Color("#ffcc52")
var hud
var beam:SpotLight3D
var cluster:=0.
var meter_scale:=1.
var buttons:={}
var active:=false

func attach(host) -> void:
    hud=host
    prefs.load("user://controls.cfg")
    wheel_mode=prefs.get_value("drive","wheel",false)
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
    buttons["Руль"]=Atlas.hit(self,Rect2(),"Руль или стрелки",toggle_mode)
    buttons["МагазинV"]=Atlas.hit(self,Rect2(),"Воссены",action.bind("Магазин"))

func setup_ride(prologue:bool) -> void:
    for key in buttons:
        buttons[key].visible = not prologue or key in ["Фары","Руль"]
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
    cluster=size.y-378.
    wheel_center=Vector2(123,cluster+180)
    wheel_touch=Rect2(position+Vector2(5,cluster+72)*factor,Vector2(239,222)*factor)
    var areas:={"Профиль":Rect2(10,12,204,101),"Настройки":Rect2(453,133,59,61),"Уведомления":Rect2(16,213,62,63),"Задания":Rect2(16,287,62,63),"Инвентарь":Rect2(16,361,62,63),"Магазин":Rect2(393,23,186,48),"МагазинV":Rect2(427,73,152,48),"Руль":Rect2(497,cluster-232,80,61),"Фары":Rect2(497,cluster-163,80,61)}
    for key in buttons:rect(buttons[key],areas[key])
    for pair in [[hud.drive_exit,Rect2(518,133,60,61)],[hud.drive_buttons.car_horn,Rect2(497,cluster-94,80,61)],[hud.drive_buttons.car_handbrake,Rect2(384,cluster+11,72,72)],[hud.drive_buttons.car_left,Rect2(10,cluster+96,116,146)],[hud.drive_buttons.car_right,Rect2(126,cluster+96,117,146)],[hud.drive_buttons.car_brake,Rect2(255,cluster+104,166,142)],[hud.drive_buttons.car_gas,Rect2(456,cluster+56,123,195)],[hud.drive_right,Rect2(250,cluster+9,334,254)]]:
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
    var y:=cluster
    var speed:float=absf(car.speed)*3.6
    var gear:String="N" if speed<.4 else ("R" if car.speed<0 else str(car.gear+1))
    var rim=hud._box(Color("#211d1a"),Color("#bc853a"),3,49)
    draw_style_box(rim,Rect2(0,y,590,294))
    draw_texture_rect_region(ART,Rect2(253,y+102,172,146),Rect2(376,1489,235,160))
    draw_texture_rect_region(ART,Rect2(452,y+43,117,208),Rect2(660,1389,146,260))
    if not wheel_mode:
        draw_texture_rect_region(ART,Rect2(10,y+96,234,147),Rect2(14,1442,340,207))
    plate(Rect2(201,y-24,188,55))
    txt("%d км/ч"%roundi(speed),271,y+14,21,Atlas.IVORY,118)
    draw_line(Vector2(335,y-11),Vector2(335,y+22),Gold,1.)
    txt(gear,360,y+15,24,Gold)
    if wheel_mode:
        var vertices:=PackedVector2Array()
        var uv:=PackedVector2Array()
        for i in 64:
            var v:=Vector2.from_angle(TAU*i/64.)
            vertices.append(wheel_center+v.rotated(wheel_angle)*112.)
            uv.append((Vector2(182,1520)+v*159.)/WHEEL.get_size())
        draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,WHEEL)
    for id in ["car_left","car_right","car_brake","car_gas"]:
        if wheel_mode and id in ["car_left","car_right"]:continue
        if hud.drive_buttons[id].button_pressed:
            var r:Rect2=hud.drive_buttons[id].get_global_rect()
            draw_style_box(hud._box(Color("#ffab3530"),Gold,2,18),Rect2((r.position-position)/scale,r.size/scale).grow(-4))
    draw_circle(Vector2(421,y+46),27,Color("#af9e8e"))
    draw_circle(Vector2(421,y+46),25,Color("#191817"))
    icon("handbrake",421,y+46,38,Color("#decfc0"))
    if parked or hud.drive_buttons.car_handbrake.button_pressed:
        draw_circle(Vector2(421,y+46),26,Color("#4f1515"))
        icon("handbrake",421,y+46,41,Color("#ff6448"))
    var count:=3 if prologue else 4
    var w:=568./count
    var values:=["%d°C"%roundi(car.temperature),"%d%%"%(100 if prologue else s.district.state.fuel),"%d%%"%(car.condition if prologue else s.car_condition())]
    if not prologue:values.append(hud.Metal.amount(s.trade.price(s,"Автосалон")))
    plate(Rect2(8,size.y-82,574,70))
    for i in count:
        var x:=11.+w*i
        if i:draw_line(Vector2(x,size.y-64),Vector2(x,size.y-23),Gold,1.)
        var src:Rect2=[Rect2(58,1746,50,51),Rect2(263,1746,48,51),Rect2(449,1746,53,51),Rect2(640,1746,54,51)][i]
        draw_texture_rect_region(ART,Rect2(x+6,size.y-60,32,33),src)
        txt(values[i],x+w*.5+16,size.y-35,20,Atlas.IVORY,w-44)
    if hint>=0 and hint<count and Time.get_ticks_msec()<hint_until:
        var hx:=clampf(11.+w*(hint+.5),144,446)
        plate(Rect2(hx-140,size.y-134,280,45))
        txt(HINTS[hint],hx,size.y-100,18,Gold,259)
    for i in 3:
        var off:=y-236+69*i
        plate(Rect2(497,off,80,61),false,active if i==1 else (i==2 and hud.drive_buttons.car_horn.button_pressed))
        if i==0 and wheel_mode:txt("← →",537,off+42,28,Gold)
        else:icon(["steer","lamp","horn"][i],537,off+34,44,Color.WHITE if i==1 and active else Gold)
    if prologue:return
    top(s,p)
    var msg:String=hud.drive_notice.text.get_slice("\n",0)
    if not msg.is_empty() and not msg.begins_with("Обзор"):
        plate(Rect2(94,211,382,44))
        txt(msg,285,243,17,Gold,366)

func track_damage(fine:int,now:int) -> void:
    if last_fine==fine:return
    if last_fine>=0:damage_until=now+10000
    last_fine=fine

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
    track_damage(s.registry.data.fine,Time.get_ticks_msec())
    if Time.get_ticks_msec()<damage_until:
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


func toggle_mode() -> void:
    for finger in hud.drive_fingers.keys():
        if hud.drive_fingers[finger] in ["car_left","car_right","wheel"]:hud._drive_release(finger)
    wheel_mode=not wheel_mode
    prefs.set_value("drive","wheel",wheel_mode)
    prefs.save("user://controls.cfg")
    queue_redraw()

func status_at(point:Vector2) -> bool:
    var local:Vector2=(point-position)/scale
    if not Rect2(8,size.y-82,574,70).has_point(local):return false
    var count:=3 if is_instance_valid(hud.prologue_car) else 4
    hint=clampi(int((local.x-11)*count/568.),0,count-1)
    hint_until=Time.get_ticks_msec()+3000
    queue_redraw()
    return true

func steer_at(point:Vector2,first:bool) -> void:
    var offset:Vector2=(point-position)/scale-wheel_center
    if offset.length()<20:return
    var angle:=offset.angle()
    if not first:
        wheel_angle=clampf(wheel_angle+angle_difference(last_angle,angle),-2.2,2.2)
        hud.drive_target().wheel_input=-wheel_angle/2.2
    last_angle=angle
    queue_redraw()
