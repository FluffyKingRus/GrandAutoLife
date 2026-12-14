extends Node3D
const CROSSINGS=[
    [-50.291,-21.074,-0.7675,-0.6410],
    [-22.193,-8.704,-0.7892,-0.6142],
    [-14.205,-17.136,0.8838,0.4679],
    [-62.523,1.326,-0.4528,0.8916],
    [-31.249,16.448,0.5120,-0.8590],
    [-62.807,34.268,-0.4528,0.8916],
    [48.664,-6.204,-0.0113,0.9999],
    [47.391,-20.200,0.9833,0.1820],
    [67.817,-24.873,0.0000,1.0000],
    [73.507,-42.582,-0.9988,-0.0498],
    [90.930,-27.290,-0.0273,0.9996],
    [71.488,-10.530,-0.9969,-0.0790],
    [71.062,0.381,-1.0000,-0.0099],
    [42.485,24.568,0.0000,1.0000],
    [60.383,20.095,0.9930,0.1179],
    [79.125,28.993,-0.9142,0.4053],
]
const INK="#233748"
const BLUE="#2269a2"
const IVORY="#f4ead1"
const GOLD="#ffb043"
const DRIVE=Vector3(103,.1,-33)
var ui
var s
var east
var walkers:=[]
var garage_doors:=[]
var fleet:=Node3D.new()
var tracked
var revision:=-1
var pending:=false
var delay:=0.
var damage:Label
var tagged:=""
var sold_count:=-1

func setup(view) -> void:
    ui=view
    s=view.story
    east=view.world.get_node("East")
    name="Civic"
    view.world.add_child(self)
    add_child(fleet)
    _office("МРЭО",Vector3(105,0,-38),false)
    _office("Тюрьма",Vector3(103,0,-47.6),true)
    _garages()
    _lot()
    for i in CROSSINGS.size():_walker(i)
    for i in 6:_walker(i+CROSSINGS.size())
    damage=Label.new()
    damage.add_theme_color_override("font_color",Color("#ffce56"))
    damage.add_theme_constant_override("outline_size",6)
    damage.add_theme_font_size_override("font_size",22)
    damage.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.hud.drive_group.add_child(damage)
    damage.set_anchors_preset(Control.PRESET_CENTER_TOP)
    damage.offset_left=-220
    damage.offset_right=220
    damage.offset_top=135
    damage.mouse_filter=Control.MOUSE_FILTER_IGNORE
    sync()

func block(parent,xyz,size,tint):
    return east._box(parent,xyz,size,tint)

func signboard(parent,at,value,scale_value=.009):
    var label:=Label3D.new()
    label.text=value
    label.font_size=56
    label.pixel_size=scale_value
    label.outline_size=3
    label.position=at
    parent.add_child(label)
    return label

func site(id,pos,w,d,h):
    var node:=Node3D.new()
    node.name=id
    add_child(node)
    node.position=pos
    node.rotation.y=-PI/2
    var top=block(node,Vector3(0,h,0),Vector3(w+.35,.24,d+.35),INK)
    top.name="Roof"
    var center=node.to_global(Vector3(0,h,0))
    s.trade.sites[id]=center
    ui.places.append({"caption":id,"target":node,"corners":ui._roof_corners(node,["Roof"]),"center":center})
    return node

func _office(id,pos,prison):
    var w:=9.6 if prison else 8.
    var n=site(id,pos,w,5.4,6.35)
    var paint:="#936a54" if prison else IVORY
    var trim:=INK if prison else BLUE
    block(n,Vector3(0,3.1,0),Vector3(w,6.2,5.4),paint)
    east._solid(n,Vector3(0,3,0),Vector3(w,6,5.4))
    block(n,Vector3(0,.1,3.35),Vector3(3.2,.12,1.8),"#b9b29f")
    for h in [1.7,4.7]:
        for x in [-3,-1,1,3]:
            if abs(x)==1 and h<2:continue
            block(n,Vector3(x,h,2.73),Vector3(1.47,1.66,.15),trim)
            block(n,Vector3(x,h,2.83),Vector3(1.28,1.43,.08),"#528ca6" if not prison else "#314352")
            for k in range(-2,3) if prison else [0]:
                block(n,Vector3(x+.26*k,h,2.91),Vector3(.067,1.51,.06),INK if prison else IVORY)
        for side in [-1,1]:
            for z in [-1.4,1.4]:block(n,Vector3(side*w*.5,h,z),Vector3(.08,1.38,1.73),"#3b627b")
    block(n,Vector3(0,1.44,2.79),Vector3(2.4,2.88,.18),INK)
    block(n,Vector3(0,3.27,2.83),Vector3(w+.13,.93,.35),trim)
    signboard(n,Vector3(0,3.27,3.04),"ТЮРЬМА" if prison else "МРЭО ГИБДД",.013)
    block(n,Vector3(0,2.83,3.42),Vector3(3.35,.17,1.56),trim)
    block(n,Vector3(0,6.15,0),Vector3(w+.24,.29,5.55),trim)
    if prison:
        for x in [-4,4]:
            block(n,Vector3(x,7,1.6),Vector3(1.45,1.44,1.5),INK)
            block(n,Vector3(x,7.44,1.6),Vector3(1.62,.62,1.63),GOLD)
            block(n,Vector3(x,7.85,1.6),Vector3(1.9,.2,1.95),INK)
        var lots = JSON.parse_string(FileAccess.get_file_as_string("res://world/east_lots.json"))
        var rim: Array = lots[8]
        for j in range(2,rim.size()-1):
            var a := Vector3(rim[j][0]+.28,0,rim[j][1])
            var b := Vector3(rim[j+1][0]+.28,0,rim[j+1][1])
            if absf((a.z+b.z)*.5-pos.z)<1.55:continue
            var rail := Node3D.new()
            add_child(rail)
            rail.position=(a+b)*.5
            rail.rotation.y=-atan2(b.z-a.z,b.x-a.x)
            var length := a.distance_to(b)
            for k in 4:block(rail,Vector3(length*(k*.25-.5),1.26,0),Vector3(.09,2.52,.1),INK)
            block(rail,Vector3(0,2.22,0),Vector3(length,.12,.1),INK)
            east._solid(rail,Vector3(0,1,0),Vector3(length,2,.1))
    else:
        for z in [-1.45,1.45]:
            for x in [-2,2]:block(self,DRIVE+Vector3(x,1.65,z),Vector3(.14,3.3,.14),BLUE)
        block(self,DRIVE+Vector3(0,3.37,0),Vector3(5.5,.25,3.6),BLUE)

func _garages():
    var n=site("Мои гаражи",Vector3(104,0,6.85),15.6,5.7,3.37)
    block(n,Vector3(0,.055,1),Vector3(15.7,.1,7.8),"#747d82")
    block(n,Vector3(0,1.62,-2.8),Vector3(15.6,3.24,.2),"#ae6a4a")
    east._solid(n,Vector3(0,1.62,-2.8),Vector3(15.6,3.24,.2))
    for i in 5:
        var x:float=i*3.9-7.8
        block(n,Vector3(x,1.64,0),Vector3(.23,3.28,5.6),"#c77d52")
        east._solid(n,Vector3(x,1.64,0),Vector3(.23,3.28,5.6))
        if i==4:continue
        var door:=Node3D.new()
        n.add_child(door)
        door.position=Vector3(x+1.95,0,2.64)
        for k in 9:block(door,Vector3(0,.22+.33*k,0),Vector3(3.65,.31,.11),"#50798b" if i%2 else "#3d6374")
        signboard(door,Vector3(0,1.55,.085),"ПРОДАЁТСЯ",.006)
        signboard(n,Vector3(x+1.95,3.14,3.05),"№ "+str(i+1))
        east._solid(door,Vector3(0,1.52,0),Vector3(3.65,3,.14))
        garage_doors.append(door)

func _lot():
    var n=site("Штрафстоянка",Vector3(104,0,-24.3),12,5,3.4)
    n.get_node("Roof").hide()
    east._solid(n,Vector3(0,.1,0),Vector3(12,.1,6))
    n.get_child(-1).collision_layer=128

    for i in 5:block(n,Vector3(-6+i*3,.095,0),Vector3(.1,.02,5),IVORY)
    for x in [-6.1,6.1]:
        block(n,Vector3(x,1,0),Vector3(.12,2,6),INK)
        east._solid(n,Vector3(x,1,0),Vector3(.12,2,6))
    for i in 18:block(n,Vector3(-6+i*.7,1,-2.92),Vector3(.09,2,.1),INK)
    block(n,Vector3(0,2,-2.92),Vector3(12,.11,.14),GOLD)
    block(n,Vector3(0,3.1,2.73),Vector3(7,.77,.15),INK)
    signboard(n,Vector3(0,3.1,2.84),"ШТРАФСТОЯНКА")
    for x in [-3.4,3.4]:block(n,Vector3(x,1.57,2.73),Vector3(.15,3.14,.15),GOLD)
    for i in 10:block(n,Vector3(i*.65-3,.98,2.76),Vector3(.65,.14,.12),IVORY if i%2 else "#d8402d")
    east._solid(n,Vector3(0,1,2.76),Vector3(12,2,.14))

static func plates(parent:Node3D,number:String) -> void:
    var prior:=parent.get_node_or_null("Plates")
    if prior:
        parent.remove_child(prior)
        prior.queue_free()
    if number=="":return
    var bounds:=AABB()
    for node in parent.find_children("*","MeshInstance3D",true,false):
        if not node.visible or node.name=="WheelTemplate":continue
        var t:Transform3D=node.transform
        var p=node.get_parent()
        var hidden:=false
        while p!=parent:
            if p is Node3D:
                t=p.transform*t
                if not p.visible:hidden=true
            p=p.get_parent()
        if not hidden:bounds=bounds.merge(t*node.get_aabb())
    var root:=Node3D.new()
    root.name="Plates"
    parent.add_child(root)
    for side in [-1,1]:
        var board:=MeshInstance3D.new()
        var mesh:=BoxMesh.new()
        mesh.size=Vector3(.79,.192,.03)
        board.mesh=mesh
        root.add_child(board)
        board.position=Vector3(0,.53,(bounds.end.z if side==1 else bounds.position.z)+side*.012)
        if side==-1:board.rotation.y=PI
        var text:=Label3D.new()
        board.add_child(text)
        text.text=number.substr(0,6)+"│"+number.substr(6)
        text.modulate=Color("#101619")
        text.font_size=54
        text.pixel_size=.0022
        text.outline_size=0
        text.position.z=.018
        text.visibility_range_end=24

func vehicle(row:Dictionary) -> Node3D:
    var model:=int(row.model)
    var car:Node3D
    if model==0:
        car=s.SedanScene.instantiate()
        for part in car.find_children("*","MeshInstance3D",true,false):
            var coat=s.SedanPaint.duplicate()
            if row.paint>0 and part.name!="WheelTemplate":coat.albedo_color=Color(s.Fleet.PAINT[row.paint]).lightened(.28)
            part.material_override=coat
        car.get_node("WheelTemplate").hide()
        for x in [-.74,.74]:
            for z in [-1.25,1.25]:
                var wheel=car.get_node("WheelTemplate").duplicate()
                car.add_child(wheel)
                wheel.show()
                wheel.position=Vector3(x,.32,z)
    else:car=s.Fleet.build(model)
    for mesh in car.find_children("*","MeshInstance3D",true,false):
        for i in mesh.mesh.get_surface_count():
            var mat=mesh.mesh.surface_get_material(i)
            if row.paint>0 and mat and mat.resource_name.begins_with("Paint"):
                var coat=mat.duplicate()
                coat.albedo_color=Color(s.Fleet.PAINT[row.paint])
                mesh.set_surface_override_material(i,coat)
    plates(car,row.plate)
    return car

func sync():
    var reg=s.registry
    var d:Dictionary=reg.data
    var traffic=ui.world.get_node("Traffic")
    if sold_count!=d.sold.size() or tracked!=reg:
        sold_count=d.sold.size()
        for i in traffic.cars.size():
            var car=traffic.cars[i]
            var prior=car.get_node_or_null("Resold")
            if prior:
                car.remove_child(prior)
                prior.queue_free()
            car.get_child(0).visible=i>=sold_count
            if i<sold_count:
                plates(car,"")
                var model=vehicle(d.sold[i])
                model.name="Resold"
                car.add_child(model)
                car.set_meta("sale_id",d.sold[i].id)
            else:
                if car.has_meta("sale_id"):car.remove_meta("sale_id")
                plates(car,"Т%03dГА77"%(i+1))
    tracked=reg
    revision=reg.revision
    tagged=d.active.plate
    plates(s.chassis,tagged)
    for node in fleet.get_children():
        fleet.remove_child(node)
        node.queue_free()
    var slot:=0
    for row in d.cars:
        var pos:Array=row.state.position
        var body:=StaticBody3D.new()
        fleet.add_child(body)
        body.set_meta("auto",row.id)
        body.position=Vector3(pos[0],pos[1],pos[2])
        body.rotation.y=row.state.yaw
        if row.box>0:
            body.position=Vector3(104,.12,1+(row.box-1)*3.9)
            body.rotation.y=PI/2
        elif row.deadline!=0:
            if slot>=4:
                body.queue_free()
                continue
            body.position=Vector3(104,.11,-28.8+3*slot)
            body.rotation.y=PI/2
            slot+=1
        var shape:=CollisionShape3D.new()
        var box:=BoxShape3D.new()
        box.size=Vector3(1.8,1.44,3.9)
        shape.shape=box
        shape.position.y=.79
        body.add_child(shape)
        body.add_child(vehicle(row))
        if row.deadline==0 and row.box==0:
            var marker=signboard(body,Vector3(0,2.2,0),"◆ "+str(row.id),.014)
            marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
            marker.modulate=Color("#60daff")
    for i in 4:
        var door=garage_doors[i]
        door.visible=i>=d.boxes
        door.get_child(-1).collision_layer=1 if door.visible else 0

func _walker(index:int):
    var root:=Node3D.new()
    add_child(root)
    var a:Vector3
    var b:Vector3
    if index<CROSSINGS.size():
        var c:Array=CROSSINGS[index]
        var offset:=Vector3(c[2],0,c[3])*4.25
        a=Vector3(c[0],.115,c[1])-offset
        b=a+offset*2
    else:
        var lot=ui.world.get_node("Districts/parts_market_lv5")
        var z:=7.+(index%3)*.65
        a=lot.to_global(Vector3(-5,.07,z))
        b=lot.to_global(Vector3(5,.07,z))
    var tint:String=["#eb7446","#3285b3","#e6af36","#4fa887","#923e64"][index%5]
    block(root,Vector3(0,1,0),Vector3(.47,.68,.31),tint)
    block(root,Vector3(0,1.52,0),Vector3(.36,.4,.36),"#edb488")
    block(root,Vector3(0,1.73,0),Vector3(.4,.14,.42),INK if index%2 else tint)
    for side in [-1,1]:
        block(root,Vector3(side*.13,.36,0),Vector3(.17,.69,.22),INK)
        block(root,Vector3(side*.3,1,0),Vector3(.12,.57,.17),tint)
    root.position=a
    walkers.append({"node":root,"a":a,"b":b,"wait":index%7+1.,"moving":false})

func stop_for(car) -> bool:
    if not is_visible_in_tree():return false
    for w in walkers:
        if w.moving and car.position.distance_squared_to(w.node.position)<64:
            var local:Vector3=car.to_local(w.node.position)
            if local.z<0 and absf(local.x)<2.9:return true
    for parked in fleet.get_children():
        if parked.position.distance_squared_to(car.position)<34:
            var local:Vector3=car.to_local(parked.position)
            if local.z<0 and absf(local.x)<1.9:return true
    return false

func _physics_process(delta:float):
    if not is_visible_in_tree() or pending:return
    var car=s.chassis
    for w in walkers:
        var body:Node3D=w.node
        if w.wait>0:
            w.wait-=delta
            if w.wait<=0:
                for other in ui.world.get_node("Traffic").cars+[car]:
                    if other.position.distance_squared_to((w.a+w.b)*.5)<49:w.wait=.7
        else:
            w.moving=true
            body.look_at(w.b)
            body.position=body.position.move_toward(w.b,delta*1.52)
            var stride:=sin(body.position.distance_to(w.a)*5)*.49
            for i in 4:body.get_child(i+3).rotation.x=stride*(1 if i in [0,3] else -1)
            if body.position==w.b:
                var temp=w.a
                w.a=w.b
                w.b=temp
                w.wait=randf_range(3,10)
                w.moving=false
        if car.driving and absf(car.speed)>2.8 and car.global_position.distance_squared_to(body.position)<6:
            var p:Vector3=car.to_local(body.position)
            if absf(p.x)<1.02 and absf(p.z)<2.04 and absf(p.y)<1.:
                body.create_tween().tween_property(body,"rotation:x",1.48,.3)
                s.sound_requested.emit("bump")
                seize(true)
                return

func seize(pedestrian:bool):
    if pending:return
    pending=true
    s.chassis.clear_input()
    s.chassis.speed=0
    s.chassis.set_physics_process(false)
    s.sound_requested.emit("siren")
    await get_tree().create_timer(1.2).timeout
    s.chassis._leave()
    s.registry.penalty(s,pedestrian)
    s.chassis.set_physics_process(true)
    for w in walkers:w.node.rotation.x=0.
    pending=false
    ui.go("jail" if pedestrian else "impound")

func _process(delta:float):
    if not is_visible_in_tree():return
    delay-=delta
    if delay>0:return
    delay=.16
    if tracked!=s.registry or revision!=s.registry.revision or tagged!=s.registry.data.active.plate:sync()
    damage.visible=false # Drawn by the cockpit together with the penalty limit.
    damage.text="Ущерб · %d / 3 000 ₽"%s.registry.data.fine
    damage.modulate=Color.ORANGE_RED if s.registry.data.fine>=2400 else Color.WHITE
