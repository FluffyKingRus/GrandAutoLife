extends StaticBody3D
const DAMAGE = [0,.28,.36,.48,.74,1.05,.4,.85,.8,.3,.22,.42,1.12,.52]
var kind := 0
var rest_yaw := 0.0
var animation: Tween
var day := -1
var start := Vector3.ZERO

func build(id: int,point: Vector3) -> void:
    kind = id
    start = point
    position = start
    collision_layer = 64
    collision_mask = 0
    var bounds := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.height = .72 if id==0 else 1.65
    shape.radius = .31 if id<3 else .145
    bounds.shape = shape
    bounds.position.y = shape.height*.5
    add_child(bounds)
    if id==7:
        var slab:=BoxShape3D.new()
        slab.size=Vector3(2.94,2.1,.22)
        bounds.shape=slab
        bounds.position.y=1.05
        _concrete()
    elif id==6:
        var rail := BoxShape3D.new()
        rail.size=Vector3(1.95,1.18,.15)
        bounds.shape=rail
        bounds.position.y=.6
        for y in [.28,1.05]:get_parent()._box(self,Vector3(0,y,0),Vector3(1.95,.09,.08),"#ffcc6a")
        get_parent()._box(self,Vector3(-.9,.61,0),Vector3(.1,1.22,.1),"#354554")
    elif id<=1:
        for i in 5:
            var piece := CylinderMesh.new()
            piece.radial_segments = 12
            piece.height = .15
            piece.top_radius = .29-.05*(i+1) if id==0 else .33
            piece.bottom_radius = .29-.05*i if id==0 else .33
            var band := MeshInstance3D.new()
            band.mesh = piece
            var paint := StandardMaterial3D.new()
            paint.albedo_color = Color("#ff7426" if id==0 else "#bd4834") if i%2==0 else Color("#ffedbd")
            band.material_override = paint
            add_child(band)
            band.position.y = .075+i*.15
    elif id==2:
        get_parent()._box(self,Vector3(0,.46,0),Vector3(.68,.92,.6),"#367361")
        get_parent()._box(self,Vector3(0,.95,0),Vector3(.75,.11,.68),"#183c3c")
    else:
        var h: float = [2.4,3.8,4.4][id-3]
        get_parent()._box(self,Vector3(0,h*.5,0),Vector3(.15,h,.15),"#986444" if id==4 else "#475161")
        if id==3:
            get_parent()._box(self,Vector3(0,2.1,0),Vector3(.86,.86,.08),"#2163b6")
            get_parent()._box(self,Vector3(0,2.1,0),Vector3(.64,.13,.11),"#fffee9")
        if id==5:
            get_parent()._box(self,Vector3(.44,h,0),Vector3(1.02,.16,.29),"#475161")
            get_parent()._box(self,Vector3(.7,h-.11,0),Vector3(.49,.08,.28),"#ffe394")

# Attach the same damage lifecycle to authored visual objects without rebuilding them.
func build_existing(id:int,point:Vector3,dimensions:Vector3,center:Vector3) -> void:
    kind=id
    start=point
    position=point
    collision_layer=64
    collision_mask=0
    var collider:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=dimensions
    collider.shape=shape
    collider.position=center
    add_child(collider)

func knock(direction: Vector3,today: int,speed: float) -> int:
    if day>=0:return 0
    day = today
    collision_layer = 0
    var axis := direction.normalized()
    rotation.y = atan2(axis.x,axis.z)
    if kind in [6,7,13]:rotation.y=rest_yaw
    if animation:animation.kill()
    animation=create_tween().set_parallel()
    var tween := animation
    if kind in [4,5] and speed<8.33:
        tween.tween_property(self,"rotation:x",.35 if speed>2.78 else .07,.27)
        day=-1
        collision_layer=64
        return 1
    if kind==5:
        get_child(-1).hide()
        if speed>=13.88:
            var spark := CPUParticles3D.new()
            get_parent().add_child(spark)
            spark.position=position+Vector3.UP*1.6
            spark.one_shot=true
            spark.amount=24
            spark.explosiveness=.95
            spark.lifetime=.55
            spark.initial_velocity_min=2
            spark.initial_velocity_max=5
            spark.spread=95
            var cube := BoxMesh.new()
            cube.size=Vector3(.07,.1,.07)
            var mat := StandardMaterial3D.new()
            mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
            mat.albedo_color=Color("#ffd657")
            cube.material=mat
            spark.mesh=cube
            spark.finished.connect(spark.queue_free)
            spark.emitting=true
    if kind>=8:
        tween.tween_property(self,"rotation:x",PI*.5,.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        tween.tween_property(self,"position",start+axis*minf(speed*(.025 if kind==12 else .18),2.)+Vector3.UP*.1,.5)
        return roundi(clampf(speed*DAMAGE[kind],1,15))
    if kind==7:
        var side:=1. if axis.dot(basis.z)>0 else -1.
        tween.tween_property(self,"rotation:x",side*1.57,.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        tween.tween_property(self,"position",start+Vector3.UP*.13,.47)
        return roundi(clampf(speed*DAMAGE[kind],1,15))
    tween.tween_property(self,"rotation:x",PI*.5 if kind>=2 else PI*2.5,.57).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tween.tween_property(self,"position",start+axis*(minf(speed*.46,5.0) if kind<3 else .18)+Vector3.UP*(.33 if kind<3 else .1),.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    return roundi(clampf(speed*DAMAGE[kind],0,15))

func reset_day() -> void:
    if day<0 and rotation.x==0:return
    var node:=get_parent()
    while node and not node.has_node("Story"):node=node.get_parent()
    if node:
        var car:Node3D=node.get_node("Story").chassis
        var home:Vector3=get_parent().to_global(start)
        if is_instance_valid(car) and car.global_position.distance_to(home)<3.6:
            var fallen_day:=day
            get_tree().create_timer(2.,false).timeout.connect(func():
                if day==fallen_day:reset_day())
            return
    if animation:animation.kill()
    if kind==5:get_child(-1).show()
    day = -1
    position = start
    rotation = Vector3(0,rest_yaw,0)
    collision_layer = 64

# Cast relief on both sides of the precast concrete panel.
func _concrete() -> void:
    var east:=get_parent()
    east._box(self,Vector3(0,1.04,0),Vector3(2.96,2.02,.15),"#949592")
    east._box(self,Vector3(-1.39,1.06,0),Vector3(.18,2.12,.29),"#a8a79e")
    for h in [.18,1.96]:
        east._box(self,Vector3(0,h,0),Vector3(2.98,.2,.24),"#b5b3aa")
    var relief:=SurfaceTool.new()
    relief.begin(Mesh.PRIMITIVE_TRIANGLES)
    for face in [-1,1]:
        for row in 5:
            for column in 5-row%2:
                var center:=Vector3(-1.+column*.54+(row%2)*.27,.55+.26*row,.077*face)
                var rim:=[Vector3.LEFT*.26,Vector3.UP*.25,Vector3.RIGHT*.26,Vector3.DOWN*.25]
                for i in 4:
                    var a:Vector3=center+rim[i]
                    var b:Vector3=center+rim[(i+1)%4]
                    var tip:Vector3=center+Vector3.BACK*.078*face
                    relief.set_normal((b-tip).cross(a-tip).normalized()*face)
                    relief.add_vertex(tip)
                    relief.add_vertex(a if face>0 else b)
                    relief.add_vertex(b if face>0 else a)
    var panel:=MeshInstance3D.new()
    panel.mesh=relief.commit()
    panel.material_override=east.materials["#b5b3aa"]
    add_child(panel)
