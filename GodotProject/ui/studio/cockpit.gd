extends Control
const Atlas=preload("res://ui/studio/atlas.gd")
const ART=preload("res://ui/studio/controls.png")
const WHEEL=preload("res://ui/studio/steering.png")
const HINTS=["Температура двигателя","Остаток топлива","Состояние автомобиля","Рыночная стоимость авто"]
var wheel_mode:=true
var strip:=Rect2()
var travel:={"car_gas":0.,"car_brake":0.}
var beams:Array[SpotLight3D]=[]
var lenses:Array[StandardMaterial3D]=[]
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
    wheel_mode=prefs.get_value("drive","wheel",true)
    mouse_filter=MOUSE_FILTER_IGNORE
    host.drive_group.add_child(self)
    host.drive_group.move_child(self,0)
    # Build only the current hit targets; the cockpit draws the visible controls.
    var names={"car_horn":"Сигнал","car_handbrake":"Ручник","car_left":"Влево","car_right":"Вправо","car_gas":"Газ","car_brake":"Тормоз / задний ход"}
    for key in names:
        var b:=Button.new()
        b.name=key
        b.focus_mode=Control.FOCUS_NONE
        b.flat=true
        b.accessibility_name=names[key]
        b.clip_text=true
        for state in ["normal","hover","pressed","hover_pressed","focus"]:
            b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
        host.drive_group.add_child(b)
        host.drive_buttons[key]=b
    host.drive_right=Control.new()
    host.drive_right.mouse_filter=MOUSE_FILTER_IGNORE
    host.drive_group.add_child(host.drive_right)
    host.drive_exit=host._button("",func():host.story.get("chassis").call("request_exit"))
    host.drive_exit.accessibility_name="Выйти из машины"
    host.drive_exit.custom_minimum_size=Vector2.ZERO
    host.drive_exit.flat=true
    host.drive_group.add_child(host.drive_exit)
    for name in ["Настройки","Уведомления","Задания","Магазин","Профиль","Фары"]:
        buttons[name]=Atlas.hit(self,Rect2(),name,action.bind(name))
    buttons["Руль"]=Atlas.hit(self,Rect2(),"Руль или стрелки",toggle_mode)
    buttons["МагазинV"]=Atlas.hit(self,Rect2(),"Воссены",action.bind("Магазин"))

func setup_ride(prologue:bool) -> void:
    for key in buttons:
        buttons[key].visible = not prologue or key in ["Фары","Руль"]
    hud.drive_exit.visible = not prologue
    lights_off()
    if is_instance_valid(hud):hud._layout()
    queue_redraw()

func lights_off() -> void:
    for light in beams:
        if is_instance_valid(light):
            light.hide()
            light.queue_free()
    for lens in lenses:lens.emission_energy_multiplier=0.
    lenses.clear()
    beams.clear()
    beam=null
    active=false

func lights_on() -> void:
    var car:Node3D=hud.drive_target()
    var prologue:=is_instance_valid(hud.prologue_car)
    var source:=Vector3(.621,.646,-2.25)
    if not prologue:
        var classic:bool=hud.story.fleet.model==0
        var body:=car.get_node("SalvageSedan" if classic else "FleetCar")
        for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
            for i in part.mesh.get_surface_count():
                var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
                if not mat or mat.resource_name not in ["LensWhite","Headlights"]:continue
                var lit:=mat.duplicate() as StandardMaterial3D
                lit.emission_enabled=true
                lit.emission=Color("#ffefd1")
                lit.emission_energy_multiplier=2.4
                part.set_surface_override_material(i,lit)
                lenses.append(lit)
                if classic:source=Vector3(.574,.682,-2.08)
                else:
                    var bounds:=part.mesh.get_aabb()
                    var vertices:PackedVector3Array=part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
                    if vertices.size()>0:
                        bounds=AABB(vertices[0],Vector3.ZERO)
                        for v in vertices:bounds=bounds.expand(v)
                    source=car.to_local(part.to_global(Vector3(bounds.end.x*.78,bounds.end.y-.08,bounds.position.z-.05)))
    for side in [-1,1]:
        var light:=SpotLight3D.new()
        car.add_child(light)
        light.position=Vector3(side*absf(source.x),source.y,source.z)
        light.rotation_degrees.x=-6
        light.spot_range=24
        light.spot_angle=26
        light.light_color=Color("#ffeaca")
        light.light_energy=3.1
        beams.append(light)
    beam=beams[0]
    active=true

func action(page:String) -> void:
    if page=="Фары":
        if active:lights_off()
        else:lights_on()
        queue_redraw()
        return
    var locations=hud.get_node_or_null("../Locations")
    if locations:
        locations.open_shared_menu(page)
        return
    # The standalone world scene has no menus; it is only a driving diagnostic.
    hud.story.chassis.clear_input()

func rect(control:Control,r:Rect2) -> void:
    control.position=r.position
    control.size=r.size

func layout(w:float,h:float) -> void:
    var factor:=minf(w/590.,h/1030.)
    position=Vector2((w-590*factor)/2.,0)
    scale=Vector2.ONE*factor
    size=Vector2(590,h/factor)
    strip=Rect2(-position.x/factor,size.y-46,w/factor,46)
    cluster=size.y-274.
    wheel_center=Vector2(105,cluster+102)
    wheel_touch=Rect2(position+Vector2(8,cluster+6)*factor,Vector2(196,194)*factor)
    var row:=12 if is_instance_valid(hud.prologue_car) else 200
    var areas:={"Профиль":Rect2(10,12,204,101),"Настройки":Rect2(453,133,60,60),"Уведомления":Rect2(16,213,62,63),"Задания":Rect2(16,287,62,63),"Инвентарь":Rect2(16,361,62,63),"Магазин":Rect2(393,23,186,48),"МагазинV":Rect2(427,73,152,48),"Руль":Rect2(518,row,60,60),"Фары":Rect2(453,row,60,60)}
    for key in buttons:rect(buttons[key],areas[key])
    var horn:=Rect2(wheel_center-Vector2(33,33),Vector2(66,66)) if wheel_mode else Rect2(14,cluster+2,61,59)
    for pair in [[hud.drive_exit,Rect2(518,133,60,60)],[hud.drive_buttons.car_horn,horn],
            [hud.drive_buttons.car_handbrake,Rect2(379,cluster+2,62,59)],
            [hud.drive_buttons.car_left,Rect2(14,cluster+66,123,122)],
            [hud.drive_buttons.car_right,Rect2(141,cluster+66,123,122)],
            [hud.drive_buttons.car_brake,Rect2(277,cluster+68,148,121)],
            [hud.drive_buttons.car_gas,Rect2(445,cluster+24,123,166)],
            [hud.drive_right,Rect2(270,cluster,308,200)]]:
        rect(pair[0],Rect2(position+pair[1].position*factor,pair[1].size*factor))
    queue_redraw()

func txt(value:String,x:float,y:float,pt:int,col:=Color.WHITE,max_w:=200.) -> void:
    var font:Font=hud.Metal.BOLD if "₽" in value else Atlas.TYPE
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

func down(key:String) -> bool:
    return key in hud.drive_fingers.values() or Input.is_action_pressed(key)

func _process(delta:float) -> void:
    if not is_visible_in_tree():return
    for key in travel:
        var depth:float=move_toward(travel[key],1. if down(key) else 0.,delta*12.)
        if depth!=travel[key]:
            travel[key]=depth
            queue_redraw()

func pedal(key:String,r:Rect2,src:Rect2) -> void:
    var depth:float=travel[key]
    var well=hud._box(Color("#0c0b09ad"),Color("#605548").lerp(Gold,depth),2,15)
    draw_style_box(well,r.grow(2))
    r.position.y+=r.size.y*.23*depth
    r.size.y*=1.-.23*depth
    r=r.grow(-3*depth)
    # Trim the atlas background to the rounded metal face.
    var points:=PackedVector2Array()
    var uv:=PackedVector2Array()
    var radius:=13.
    var inner:=r.grow(-radius)
    var corners:=[inner.position,Vector2(inner.end.x,inner.position.y),inner.end,Vector2(inner.position.x,inner.end.y)]
    for i in 4:
        for j in 9:
            var point:Vector2=corners[i]+Vector2.from_angle(PI+(i+j/8.)*PI*.5)*radius
            points.append(point)
            uv.append((src.position+(point-r.position)/r.size*src.size)/ART.get_size())
    draw_polygon(points,PackedColorArray([Color.WHITE.lerp(Color("#ffdb91"),depth)]),uv,ART)

func round_key(center:Vector2,key:String,pressed:bool) -> void:
    draw_circle(center,22,Color("#101012"),true,-1,true)
    draw_arc(center,20,0,TAU,64,Color("#f6dcb4"),1.7,true)
    icon(key,center.x,center.y,32,Color("#ff6548") if pressed else (Gold if key=="horn" else Color("#fff1df")))

func _draw() -> void:
    if not is_instance_valid(hud):return
    var s=hud.story
    var p=hud.player
    var car=hud.drive_target()
    var prologue:bool=is_instance_valid(hud.prologue_car)
    var y:=cluster
    var speed:float=absf(car.speed)*3.6
    var gear:String="N" if speed<.4 else ("R" if car.speed<0 else str(car.gear+1))
    var rim=hud._box(Color("#191d2444"),Color("#e2af55"),2,36)
    rim.shadow_size=0
    draw_style_box(rim,Rect2(9,y,572,202))
    pedal("car_brake",Rect2(282,y+75,139,105),Rect2(386,1497,215,143))
    pedal("car_gas",Rect2(461,y+28,89,152),Rect2(674,1399,124,239))
    if not wheel_mode:
        for i in 2:
            var x:=18.+127*i
            var held:=down("car_left" if i==0 else "car_right")
            plate(Rect2(x,y+64,115,113),false,held)
            icon("left_drive" if i==0 else "right_drive",x+57,y+125+(4 if held else 0),79)
        round_key(Vector2(44,y+32),"horn",down("car_horn"))
    plate(Rect2(201,y-24,188,55))
    txt("%d км/ч"%roundi(speed),271,y+14,21,Atlas.IVORY,118)
    draw_line(Vector2(335,y-11),Vector2(335,y+22),Gold,1.)
    txt(gear,360,y+15,24,Gold)
    if wheel_mode:
        var vertices:=PackedVector2Array()
        var uv:=PackedVector2Array()
        for i in 64:
            var v:=Vector2.from_angle(TAU*i/64.)
            vertices.append(wheel_center+v.rotated(wheel_angle)*91.)
            uv.append((Vector2(182,1520)+v*159.)/WHEEL.get_size())
        draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,WHEEL)
        if down("car_horn"):draw_arc(wheel_center,24,0,TAU,48,Gold,3,true)
    round_key(Vector2(410,y+32),"handbrake",parked or down("car_handbrake"))
    var count:=3 if prologue else 4
    var w:=strip.size.x/count
    var values:=["%d°C"%roundi(car.temperature),"%d%%"%(100 if prologue else s.district.state.fuel),"%d%%"%(car.condition if prologue else s.car_condition())]
    if not prologue:values.append(hud.Metal.amount(s.trade.price(s,"Автосалон")))
    draw_rect(strip,Color("#15171bf5"))
    draw_line(strip.position,Vector2(strip.end.x,strip.position.y),Color("#8d826e"),1.5)
    for i in count:
        var x:=strip.position.x+w*i
        if i:draw_line(Vector2(x,size.y-40),Vector2(x,size.y-6),Gold,1.)
        var src:Rect2=[Rect2(58,1746,50,51),Rect2(263,1746,48,51),Rect2(449,1746,53,51),Rect2(640,1746,54,51)][i]
        draw_texture_rect_region(ART,Rect2(x+8,size.y-37,28,29),src)
        txt(values[i],x+w*.5+16,size.y-15,19,Atlas.IVORY,w-44)
    if hint>=0 and hint<count and Time.get_ticks_msec()<hint_until:
        var hx:=clampf(strip.position.x+w*(hint+.5),144,446)
        plate(Rect2(hx-140,size.y-100,280,45))
        txt(HINTS[hint],hx,size.y-67,18,Gold,259)
    var row:=12 if prologue else 200
    plate(Rect2(453,row-4,60,60),false,active)
    icon("lamp",483,row+30,39,Color.WHITE if active else Gold)
    plate(Rect2(518,row-4,60,60))
    icon("arrows" if wheel_mode else "steer",548,row+30,41)
    if prologue:return
    top(s,p)
    var msg:String=hud.drive_notice.get_slice("\n",0)
    if not msg.is_empty() and not msg.begins_with("Обзор"):notice(msg)

func notice(msg:String) -> void:
    var missing:=msg.begins_with("Не установлено")
    if missing:
        msg="Нужны для поездки: "+msg.trim_prefix("Не установлено: ").get_slice(" Открой гараж",0)
        msg=msg.replace("колёса (0/4)","4 колеса").replace("колёса (1/4)","3 колеса").replace("колёса (2/4)","2 колеса").replace("колёса (3/4)","1 колесо")
    var lines:PackedStringArray=[]
    var line:=""
    var font:Font=Atlas.TYPE
    for word in msg.split(" ",false):
        var next:=(line+" "+word).strip_edges()
        if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x>334 and not line.is_empty():
            lines.append(line)
            line=word
        else:line=next
    lines.append(line)
    var height:=24+lines.size()*26+(29 if missing else 0)
    draw_style_box(hud._box(Color("#101319e8"),Color("#736e62"),2,18),Rect2(87,208,358,height))
    var baseline:=239
    if missing:
        txt("Машина не собрана",266,baseline,24,Gold,334)
        baseline+=29
    for row in lines:
        txt(row,266,baseline,20,Atlas.IVORY,334)
        baseline+=26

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
    for i in 2:
        plate(Rect2(16,209+74*i,62,63))
        icon(["phone","quest"][i],47,244+74*i,42)
        if (i==0 and not s.registry.data.mail.is_empty()) or (i==1 and not s.claimed.has("trial")):
            draw_circle(Vector2(69,221+74*i),9,Color.ORANGE_RED)


func toggle_mode() -> void:
    for finger in hud.drive_fingers.keys():
        if hud.drive_fingers[finger] in ["car_left","car_right","steer_idle","wheel","car_horn"]:hud._drive_release(finger)
    wheel_mode=not wheel_mode
    hud._layout()
    prefs.set_value("drive","wheel",wheel_mode)
    prefs.save("user://controls.cfg")
    queue_redraw()

func status_at(point:Vector2) -> bool:
    var local:Vector2=(point-position)/scale
    if not strip.has_point(local):return false
    var count:=3 if is_instance_valid(hud.prologue_car) else 4
    hint=clampi(int((local.x-strip.position.x)*count/strip.size.x),0,count-1)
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
