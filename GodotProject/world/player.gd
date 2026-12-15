extends CharacterBody3D
## First playable original stylized character. Metric dimensions, articulated rigid parts.
## Temporary appearance; no skeletal customization or paid assets.
const WALK_SPEED := 3.2
const SPAWN_LOCAL := Vector3(4.0,.22,-2.0)
signal stats_changed
var destination:=Vector3.ZERO
var has_destination:=false
var waypoints: Array[Vector3]=[]
var route_goal:=Vector3.ZERO
var route_pending:=false
var stuck_time:=0.0
var repaths:=0
var age := 18:
    set(value):
        age=value
        stats_changed.emit()
var level := 1:
    set(value):
        level=value
        stats_changed.emit()
var xp := 0:
    set(value):
        xp=value
        stats_changed.emit()
var xp_goal := 100:
    set(value):
        xp_goal=value
        stats_changed.emit()
var rubles := 0:
    set(value):
        rubles=value
        stats_changed.emit()
var vossens := 20:
    set(value):
        vossens=value
        stats_changed.emit()
var controls_enabled := true
var in_car:=false
var follow_camera := true
var joystick := Vector2.ZERO
var visual: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var knees: Array[Node3D] = []
var phase := 0.0
var last_safe := Vector3.ZERO
var spawn := Vector3.ZERO
var camera: Camera3D
var world: Node3D
# First threshold 100; each following level costs 50 more XP.
func normalize_xp() -> void:
    xp_goal=maxi(100,xp_goal)
    while xp>=xp_goal:
        xp-=xp_goal
        level+=1
        xp_goal+=50
func add_xp(amount: int) -> void:
    xp+=maxi(0,amount)
    normalize_xp()
func _ready() -> void:
    world=get_parent() as Node3D
    camera=world.get_node("MapCamera") as Camera3D
    spawn=(world.get_node("GarageBlockout") as Node3D).to_global(SPAWN_LOCAL)
    position=spawn
    last_safe=spawn
    collision_layer=2
    collision_mask=9
    floor_snap_length=.30
    floor_stop_on_slope=true
    floor_max_angle=deg_to_rad(46.0)
    var capsule:=CapsuleShape3D.new()
    capsule.radius=.27
    capsule.height=1.76
    var shape:=CollisionShape3D.new()
    shape.name="CollisionShape3D"
    shape.shape=capsule
    shape.position.y=.88
    add_child(shape)
    _make_model()
    print("PLAYER_READY age=18 rubles=0 vossens=20")
func _mat(hex: String) -> StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color.html(hex)
    m.roughness=.88
    return m
func _part(parent: Node3D, id: String, mesh: Mesh, p: Vector3, scale_value: Vector3, m: Material) -> MeshInstance3D:
    var item:=MeshInstance3D.new()
    item.name=id
    item.mesh=mesh
    item.material_override=m
    item.position=p
    item.scale=scale_value
    parent.add_child(item)
    return item
func _ball(parent: Node3D,id: String,p: Vector3,d: Vector3,m: Material) -> MeshInstance3D:
    var mesh:=SphereMesh.new()
    mesh.radius=.5
    mesh.height=1
    mesh.radial_segments=12
    mesh.rings=7
    return _part(parent,id,mesh,p,d,m)
# Horizontal contours in metres: height, half-width, depth, fore/aft offset.
func _contours(parent:Node3D,id:String,rows:Array,mat:Material) -> MeshInstance3D:
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    const SIDES:=16
    for j in rows.size():
        var row:Vector4=rows[j]
        for i in SIDES:
            var a:=TAU*i/SIDES
            surface.add_vertex(Vector3(row.y*cos(a),row.x,row.w+row.z*sin(a)))
            if j==0:continue
            var k:=j*SIDES+i
            var next:=j*SIDES+(i+1)%SIDES
            for index in [k-SIDES,next-SIDES,k,next-SIDES,next,k]:
                surface.add_index(index)
    surface.generate_normals()
    return _part(parent,id,surface.commit(),Vector3.ZERO,Vector3.ONE,mat)

func _joint(parent: Node3D,id: String,p: Vector3) -> Node3D:
    var n:=Node3D.new()
    n.name=id
    parent.add_child(n)
    n.position=p
    return n
func _make_model() -> void:
    visual=_joint(self,"HeroModel",Vector3.ZERO)
    var denim:=_mat("#43586b")
    var hoodie:=_mat("#657158")
    var dark:=_mat("#333b32")
    var skin:=_mat("#cfa080")
    var hair:=_mat("#49382c")
    var shoes:=_mat("#303437")
    var sole:=_mat("#9b9686")
    var eye:=_mat("#302820")
    _ball(visual,"Hips",Vector3(0,.88,0),Vector3(.34,.21,.23),denim)
    _contours(visual,"Hoodie",[
        Vector4(.84,.152,.108,0),Vector4(.89,.181,.122,0),
        Vector4(.94,.193,.14,0),Vector4(1.05,.172,.127,0),
        Vector4(1.21,.19,.139,-.006),Vector4(1.33,.225,.129,0),
        Vector4(1.39,.214,.105,0),Vector4(1.447,.086,.084,0)],hoodie)
    _ball(visual,"Hood",Vector3(0,1.391,.084),Vector3(.302,.192,.212),dark)
    _ball(visual,"Neck",Vector3(0,1.465,0),Vector3(.146,.224,.15),skin)
    _contours(visual,"Face",[
        Vector4(1.502,.034,.052,-.049),Vector4(1.535,.078,.099,-.017),
        Vector4(1.6,.105,.115,-.009),Vector4(1.674,.11,.119,0),
        Vector4(1.736,.105,.116,.002),Vector4(1.782,.045,.055,.01)],skin)
    _ball(visual,"Hair",Vector3(0,1.728,.026),Vector3(.243,.15,.25),hair)
    _ball(visual,"Nape",Vector3(0,1.658,.09),Vector3(.196,.16,.098),hair)
    for i in 7:
        var lock:=_ball(visual,"Fringe"+str(i),Vector3((i-3)*.029,1.734+.019*sin(i*.68),-.079),Vector3(.069,.085,.093),hair)
        lock.rotation.z=-.66
    _ball(visual,"Nose",Vector3(0,1.616,-.122),Vector3(.036,.054,.04),skin)
    _ball(visual,"Mouth",Vector3(0,1.566,-.121),Vector3(.068,.009,.008),_mat("#8c5142"))
    for side in [-1,1]:
        var suffix: String="L" if side<0 else "R"
        _ball(visual,"Ear"+suffix,Vector3(side*.108,1.62,0),Vector3(.033,.065,.038),skin)
        _ball(visual,"Eye"+suffix,Vector3(side*.043,1.644,-.113),Vector3(.036,.015,.013),_mat("#f1dfca"))
        _ball(visual,"Iris"+suffix,Vector3(side*.043,1.644,-.12),Vector3(.015,.016,.009),eye)
        _ball(visual,"Brow"+suffix,Vector3(side*.045,1.666,-.11),Vector3(.052,.011,.014),hair).rotation.z=side*.09
        _ball(visual,"Cord"+suffix,Vector3(side*.052,1.298,-.134),Vector3(.009,.186,.01),sole).rotation.z=-side*.11
        _ball(visual,"Collar"+suffix,Vector3(side*.085,1.402,-.046),Vector3(.109,.092,.203),hoodie).rotation.y=-side*.32
        var hip:=_joint(visual,"Hip"+suffix,Vector3(side*.093,.883,0))
        var knee:=_joint(hip,"Knee"+suffix,Vector3(0,-.415,0))
        legs.append(hip)
        knees.append(knee)
        _contours(hip,"Thigh",[Vector4(-.46,.059,.059,0),Vector4(-.396,.072,.077,-.012),
            Vector4(-.26,.084,.093,-.012),Vector4(-.105,.096,.117,0),Vector4(.044,.085,.1,.006)],denim)
        _contours(knee,"Shin",[Vector4(-.374,.059,.064,0),Vector4(-.326,.064,.073,0),
            Vector4(-.248,.058,.068,0),Vector4(-.12,.074,.089,.015),Vector4(.016,.073,.076,-.008)],denim)
        _ball(knee,"Shoe",Vector3(0,-.378,-.049),Vector3(.144,.144,.28),shoes)
        _ball(knee,"Sole",Vector3(0,-.431,-.054),Vector3(.152,.054,.291),sole)
        var shoulder:=_joint(visual,"Arm"+suffix,Vector3(side*.215,1.345,0))
        shoulder.rotation.z=side*.072
        arms.append(shoulder)
        _contours(shoulder,"Sleeve",[Vector4(-.528,.045,.05,-.049),Vector4(-.466,.058,.066,-.031),
            Vector4(-.34,.073,.079,.006),Vector4(-.295,.069,.073,.016),Vector4(-.18,.076,.076,.009),
            Vector4(-.03,.083,.086,0),Vector4(.037,.062,.07,0),Vector4(.06,.001,.001,0)],hoodie)
        _ball(shoulder,"Cuff",Vector3(0,-.518,-.048),Vector3(.106,.085,.116),dark)
        _ball(shoulder,"Hand",Vector3(0,-.602,-.065),Vector3(.078,.158,.095),skin)
        _ball(shoulder,"Thumb",Vector3(-side*.029,-.588,-.103),Vector3(.039,.08,.037),skin)
    # Ground locator, kept small and separate from collision.
    var ring:=TorusMesh.new()
    ring.inner_radius=.31
    ring.outer_radius=.35
    ring.rings=24
    ring.ring_segments=8
    var mark:=_mat("#e8b83d")
    mark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    _part(self,"PlayerMarker",ring,Vector3(0,.065,0),Vector3.ONE,mark)
func set_joystick(value: Vector2) -> void:
    joystick=value.limit_length(1.0)
func apply_appearance(outfit: int,hair: int) -> void:
    preload("res://world/people.gd").dress(visual,Color(["#657158","#475b83","#985746","#45474d"][posmod(outfit,4)]),hair)

func set_waypoints(path: Array[Vector3]) -> void:
    if not controls_enabled or path.is_empty():return
    waypoints=path.duplicate()
    route_goal=waypoints.back()
    destination=waypoints.pop_front()
    route_pending=false
    stuck_time=0.0
    has_destination=true
func set_destination(point: Vector3) -> void:
    if controls_enabled:
        waypoints.clear()
        destination=point
        route_goal=point
        route_pending=true
        repaths=0
        stuck_time=0.0
        has_destination=true
func cancel_destination() -> void:
    has_destination=false
    route_pending=false
    stuck_time=0.0
    waypoints.clear()
    joystick=Vector2.ZERO
func _plan_route() -> void:
    route_pending=false
    var router:=world.get_node_or_null("WalkRouter")
    if router==null:return
    var path: Array[Vector3]=router.call("route",global_position,route_goal)
    if path.is_empty():
        cancel_destination()
        return
    var final_goal:=route_goal
    set_waypoints(path)
    route_goal=final_goal
func _try_step(motion: Vector3) -> bool:
    if motion.length_squared()<.000001 or not is_on_floor():return false
    if not test_move(global_transform,motion):return false
    var up:=Vector3(0,.20,0)
    if test_move(global_transform,up):return false
    var lifted:=global_transform
    lifted.origin+=up
    if test_move(lifted,motion):return false
    lifted.origin+=motion
    var down:=KinematicCollision3D.new()
    if not test_move(lifted,Vector3(0,-.30,0),down):return false
    if down.get_normal().y<.69:return false
    var landed:=lifted.origin+down.get_travel()
    if landed.y-global_position.y>.21 or landed.y-global_position.y<-.12:return false
    global_position=landed
    velocity.y=-.3
    return true

func _physics_process(delta: float) -> void:
    if in_car:return
    if controls_enabled and route_pending:_plan_route()
    var raw:=joystick if controls_enabled else Vector2.ZERO
    if controls_enabled and not (get_viewport().gui_get_focus_owner() is LineEdit):
        var keys:=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
        if keys.length_squared()>0.0:
            raw=keys.normalized()
    var right:=Vector3(camera.basis.x.x,0,camera.basis.x.z).normalized()
    var back:=Vector3(camera.basis.z.x,0,camera.basis.z.z).normalized()
    var dir: Vector3=right*raw.x+back*raw.y
    if raw.length_squared()>.01:
        cancel_destination()
        var story:=world.get_node_or_null("Story")
        if story:story.call("cancel")
    elif controls_enabled and has_destination:
        var offset:=destination-global_position
        offset.y=0
        if offset.length()<.22:
            if not waypoints.is_empty():destination=waypoints.pop_front()
            else:cancel_destination()
        else:
            dir=offset.normalized()
    velocity.x=dir.x*WALK_SPEED
    velocity.z=dir.z*WALK_SPEED
    velocity.y=-.3 if is_on_floor() else maxf(velocity.y-18.0*delta,-20.0)
    var before:=global_position
    var stepped:=_try_step(Vector3(velocity.x,0,velocity.z)*delta)
    if not stepped:move_and_slide()
    var travelled:=Vector2(global_position.x-before.x,global_position.z-before.z).length()
    if has_destination and dir.length_squared()>.01:
        if travelled<delta*.20:stuck_time+=delta
        else:stuck_time=0.0
        if stuck_time>.65:
            if repaths<2:
                repaths+=1
                route_pending=true
                stuck_time=0.0
                var router:=world.get_node_or_null("WalkRouter")
                if router:router.get("cells").clear()
            else:cancel_destination()
    if is_on_floor():
        last_safe=global_position
    if global_position.y<-.9 or absf(global_position.x)>110 or absf(global_position.z)>90:
        global_position=last_safe if last_safe.y>=-.2 else spawn
        velocity=Vector3.ZERO
    var speed:=travelled/maxf(delta,.0001)
    if dir.length_squared()>.01:
        visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-dir.x,-dir.z),1.0-exp(-14.0*delta))
        if follow_camera:
            world.set("_focus",Vector2(position.x,position.z))
    phase+=delta*speed*3.1
    var amplitude:=clampf(speed/WALK_SPEED,0,1)*.52
    for i in range(2):
        var wave:=sin(phase+i*PI)
        legs[i].rotation.x=lerpf(legs[i].rotation.x,wave*amplitude,1-exp(-16*delta))
        knees[i].rotation.x=lerpf(knees[i].rotation.x,maxf(0,-wave)*amplitude*.85,1-exp(-16*delta))
        arms[i].rotation.x=lerpf(arms[i].rotation.x,-wave*amplitude*.7,1-exp(-16*delta))
    visual.position.y=.018*absf(sin(phase))*clampf(speed/WALK_SPEED,0,1)
