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
func _taper(parent: Node3D,id: String,p: Vector3,h: float,r0: float,r1: float,depth: float,m: Material) -> MeshInstance3D:
    var mesh:=CylinderMesh.new()
    mesh.top_radius=r1
    mesh.bottom_radius=r0
    mesh.height=h
    mesh.radial_segments=10
    mesh.rings=1
    return _part(parent,id,mesh,p,Vector3(1,1,depth),m)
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
    _taper(visual,"Hoodie",Vector3(0,1.14,0),.48,.166,.225,.66,hoodie)
    _ball(visual,"Shoulders",Vector3(0,1.34,0),Vector3(.45,.19,.28),hoodie)
    _ball(visual,"Hood",Vector3(0,1.38,.11),Vector3(.27,.20,.22),dark)
    _ball(visual,"Pocket",Vector3(0,1.02,-.115),Vector3(.22,.14,.045),dark)
    _taper(visual,"Neck",Vector3(0,1.46,0),.15,.077,.076,.95,skin)
    _ball(visual,"Face",Vector3(0,1.64,-.006),Vector3(.25,.30,.24),skin)
    _ball(visual,"Hair",Vector3(0,1.73,.018),Vector3(.257,.14,.244),hair)
    _ball(visual,"Nose",Vector3(0,1.63,-.123),Vector3(.052,.055,.048),skin)
    for side in [-1,1]:
        var suffix: String="L" if side<0 else "R"
        _ball(visual,"Ear"+suffix,Vector3(side*.123,1.63,0),Vector3(.045,.075,.05),skin)
        _ball(visual,"Eye"+suffix,Vector3(side*.048,1.665,-.116),Vector3(.028,.022,.012),eye)
        var hip:=_joint(visual,"Hip"+suffix,Vector3(side*.103,.87,0))
        var knee:=_joint(hip,"Knee"+suffix,Vector3(0,-.39,0))
        legs.append(hip)
        knees.append(knee)
        _taper(hip,"Thigh",Vector3(0,-.19,0),.40,.075,.102,.94,denim)
        _taper(knee,"Shin",Vector3(0,-.18,0),.36,.063,.078,.90,denim)
        _ball(knee,"Shoe",Vector3(0,-.37,-.061),Vector3(.153,.14,.285),shoes)
        _ball(knee,"Sole",Vector3(0,-.424,-.061),Vector3(.16,.047,.29),sole)
        var shoulder:=_joint(visual,"Arm"+suffix,Vector3(side*.218,1.34,0))
        shoulder.rotation.z=side*.09
        arms.append(shoulder)
        _taper(shoulder,"Sleeve",Vector3(0,-.22,0),.43,.059,.085,.95,hoodie)
        _taper(shoulder,"Cuff",Vector3(0,-.435,0),.08,.056,.06,1.0,dark)
        _ball(shoulder,"Hand",Vector3(0,-.49,0),Vector3(.109,.14,.096),skin)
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
    var clothes:=_mat(["#657158","#475b83","#985746","#45474d"][posmod(outfit,4)])
    var hair_mat:=_mat(["#49382c","#242424","#ad835a","#8a4c34"][posmod(hair,4)])
    for node in visual.find_children("*","MeshInstance3D",true,false):
        var mesh:=node as MeshInstance3D
        if String(mesh.name) in ["Hoodie","Shoulders","Sleeve"]:mesh.material_override=clothes
        elif String(mesh.name)=="Hair":mesh.material_override=hair_mat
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
