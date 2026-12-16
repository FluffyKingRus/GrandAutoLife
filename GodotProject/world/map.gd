extends Node3D
## Overview is a development camera. Future gameplay will restrict the eastern region.
@onready var camera: Camera3D = $MapCamera
var _dragging := false
var _rotating := false
const INITIAL_YAW := deg_to_rad(35.0)
var _yaw := INITIAL_YAW
var _display_yaw := INITIAL_YAW
var _pinch_angle := 0.0
var _compass: Button
var _focus := Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_distance := 0.0
const PITCH := deg_to_rad(35.0)
const INITIAL_DISTANCE := 280.0
const MIN_DISTANCE := 8.0
const DRIVE_MIN_DISTANCE := 7.5
const DRIVE_PITCH := deg_to_rad(13.0)
const DRIVE_DEFAULT_DISTANCE := 17.0
const REVERSE_DELAY := 4.0
const TURN_RATE := 2.3
var drive_distance := DRIVE_DEFAULT_DISTANCE
var _reverse_time := 0.0
var _reverse_angle := 0.0
const MAX_DISTANCE := 320.0
var _distance := INITIAL_DISTANCE
var _display_focus := Vector2.ZERO
var _display_distance := INITIAL_DISTANCE
const CAMERA_RESPONSE := 19.0
const MANUAL_ORBIT_HOLD := 2.0
const CHASE_TURN_RESPONSE := 3.8
var _manual_orbit_left := 0.0
var _looking_back := false
var _pinch_center := Vector2.ZERO
var _tap_start:=Vector2.ZERO
var _tap_index:=-1
var _tap_valid:=false
var _mouse_tap:=false
# Unlit blockout palette: reference geometry is evaluated without exposure or fog.
const BLOCKOUT_COLORS := {
    "extension_asphalt": "#665e5e", "extension_shoulder": "#b6ad91", "extension_mark": "#edc134",
    "shore_foam": "#b9e8e4", "tunnel_dark": "#252f30", "tunnel_lining": "#555e59",
    "rock_0": "#c9995d", "rock_1": "#d4a36a", "rock_2": "#bc8b57",
    "sidewalk": "#e5bf97", "asphalt": "#665e5e", "curb": "#bb9c7d",
    "white": "#f4f1e8", "yellow": "#edc134"
}
const COLLIDABLE := ["promenade", "grass", "asphalt", "sidewalk", "rock_0", "rock_1", "rock_2", "extension_asphalt","tunnel_hills","extension_shoulder"]
const GROUND_MESHES := ["promenade","grass","asphalt","sidewalk","extension_asphalt","tunnel_hills","extension_shoulder"]
const WalkRouter=preload("res://world/walk_router.gd")
var pending_screen:=Vector2.ZERO
var screen_pending:=false
const Surfaces = preload("res://world/environment/town_surfaces.gd")
const LAND_SHADER = preload("res://world/environment/land.gdshader")
const SEA_SHADER = preload("res://world/environment/sea.gdshader")

func _evening() -> void:
    var env:Environment=$WorldEnvironment.environment
    var skyline:=Sky.new()
    var atmosphere:=ShaderMaterial.new()
    atmosphere.shader=preload("res://world/environment/evening.gdshader")
    atmosphere.set_shader_parameter("hills",preload("res://world/environment/dusk.png"))
    skyline.sky_material=atmosphere
    skyline.radiance_size=Sky.RADIANCE_SIZE_128
    env.sky=skyline
    env.background_mode=Environment.BG_SKY
    env.ambient_light_color=Color("#b9ceff")
    env.ambient_light_energy=.55
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    env.adjustment_enabled=true
    env.adjustment_contrast=1.065
    env.adjustment_saturation=1.06
    var sun:DirectionalLight3D=$Sun
    sun.rotation_degrees=Vector3(-31,116,0)
    sun.light_color=Color("#ffcc98")
    sun.light_energy=1.06
    sun.directional_shadow_max_distance=180
    sun.shadow_bias=.045
    sun.shadow_normal_bias=.85
    sun.shadow_blur=1.6

func _ready() -> void:
    _evening()
    var args := OS.get_cmdline_user_args()
    if OS.has_feature("web") or "--assets-preview" in args or "--coast-view" in args:
        _focus = Vector2(-51,4)
        _distance = 64.0
    if "--market-wash-view" in args:
        _focus = Vector2(-51,16)
        _distance = 83.0
    if "--wide-view" in args:
        _focus = Vector2.ZERO
        _distance = MAX_DISTANCE
    elif "--west-view" in args:
        _focus = Vector2(-100,-60)
        _distance = MAX_DISTANCE
    elif "--east-view" in args:
        _focus = Vector2(100,-60)
        _distance = MAX_DISTANCE
    elif "--mountain-view" in args:
        _focus = Vector2(-34,-83)
        _distance = 110.0
    elif "--shore-close" in args:
        _focus = Vector2(-53,30)
        _distance = MIN_DISTANCE
    for arg in args:
        if arg.begins_with("--yaw="):
            _yaw = deg_to_rad(float(arg.trim_prefix("--yaw=")))
    if args.is_empty() or "--hud-view" in args or "--hud-menu-view" in args or "--character-view" in args:
        var hero := get_node("Player") as Node3D
        _focus = Vector2(hero.position.x,hero.position.z)
        _distance = 28.0 if "--character-view" in args else 38.0
    _apply_camera()
    for n in $MapGeometry.find_children("*", "MeshInstance3D", true, false):
        var instance := n as MeshInstance3D
        var key := String(instance.name)
        if key.begins_with("RoadTree"):
            var tree:=preload("res://world/road_prop.gd").new()
            add_child(tree)
            tree.build_existing(12,instance.global_position,Vector3(.58,2.7,.58),Vector3.UP*1.35)
            tree.set_meta("hit_sound","timber")
            instance.reparent(tree)
            $Story.calendar_changed.connect(tree.reset_day)
            continue
        if key in ["grass","water","tunnel_hills"]:
            var material := ShaderMaterial.new()
            material.shader = SEA_SHADER if key == "water" else LAND_SHADER
            if key == "water":
                var sea := StaticBody3D.new()
                sea.collision_layer = 32
                sea.collision_mask = 0
                var shape := CollisionShape3D.new()
                shape.shape = instance.mesh.create_trimesh_shape()
                instance.add_child(sea)
                sea.add_child(shape)
                material.set_shader_parameter("wavelets",Surfaces.WAVELETS)
            else:
                material.set_shader_parameter("meadow_tile",Surfaces.MEADOW)
                material.set_shader_parameter("gravel",Surfaces.GRAVEL)
                material.set_shader_parameter("asphalt",Surfaces.ASPHALT)
            instance.material_override = material
        elif key=="promenade":
            var paving := ShaderMaterial.new()
            paving.shader = preload("res://world/environment/promenade.gdshader")
            paving.set_shader_parameter("concrete",Surfaces.CONCRETE)
            paving.set_shader_parameter("gravel",Surfaces.GRAVEL)
            instance.material_override = paving
        elif key=="granite":
            var rock := StandardMaterial3D.new()
            rock.albedo_color = Color("#908d86")
            Surfaces.map_tile(rock,Surfaces.GRAVEL,7.0)
            instance.material_override = rock
        elif BLOCKOUT_COLORS.has(key):
            var mat := StandardMaterial3D.new()
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
            mat.albedo_color = Color.html(BLOCKOUT_COLORS[key])
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
            if key in ["asphalt","extension_asphalt","tunnel_hills","extension_shoulder"]:
                mat.albedo_color = Color("#c2c2c3")
                Surfaces.map_tile(mat,Surfaces.ASPHALT,6.0)
            elif key in ["sidewalk","curb","extension_shoulder"]:
                Surfaces.map_tile(mat,Surfaces.CONCRETE,3.2)
            instance.material_override = mat
        if key in COLLIDABLE and instance.mesh != null:
            instance.create_trimesh_collision()
            if key in GROUND_MESHES:
                for body in instance.find_children("*","StaticBody3D",false,false):
                    body.collision_layer=8
    var material_cache := {}
    for branch in [$GarageBlockout,$Districts,$ReferenceLayer,$Traffic,$Railway]:
        Surfaces.apply_imported(branch,material_cache)
    var router:=WalkRouter.new()
    router.name="WalkRouter"
    add_child(router)
    if $MapGeometry.find_child("tunnel_masonry",true,false) != null:
        print("MAINLAND_READY coast=1 exits=2")

func _apply_camera() -> void:
    # Immediate sync reserved for initial framing, previews and teleports.
    _display_focus = _focus
    _display_distance = _distance
    _display_yaw = _yaw
    _draw_camera()

func _draw_camera() -> void:
    var driving:bool=$Player.in_car
    var tilt:=DRIVE_PITCH if driving else PITCH
    camera.rotation=Vector3(-tilt,_display_yaw,0.)
    $Sun.directional_shadow_max_distance=clampf(_display_distance*3.,60.,420.)
    if is_instance_valid(_compass):
        _compass.text = ""
        _compass.tooltip_text = "Вернуть исходный ракурс"
    var height := 0.0
    var car_position: Vector3 = $Story.chassis.global_position
    if $Player.in_car or (car_position.y>1.0 and _focus.distance_to(Vector2(car_position.x,car_position.z))<8.0):
        height = car_position.y
    camera.position = Vector3(_display_focus.x, height, _display_focus.y) + camera.basis.z * _display_distance
    if driving:
        # Keep the contact patch below the horizon, clear of the instruments.
        var aspect:=get_viewport().get_visible_rect().size.aspect()
        var drop:=clampf(.065-(aspect-.46)*.26,.012,.065)
        camera.position.y+=_display_distance*drop+.6

func _process(delta: float) -> void:
    if $Player.in_car:
        _follow_car(delta)
    else:
        _manual_orbit_left = 0.0
        _looking_back = false
        _reverse_time = 0.0
        _reverse_angle = 0.0
    _smooth_camera(delta)

func _follow_car(delta: float) -> void:
    var car := $Story.chassis as CharacterBody3D
    var speed := float(car.get("speed"))
    var lead := clampf(speed * .55,-2.5,minf(4.0,_distance*.22))
    var ahead := car.global_position - car.global_basis.z * lead
    _focus = Vector2(ahead.x,ahead.z)
    # A parking manoeuvre can end before the camera needs to turn around.
    if speed < -.55:
        _reverse_time += delta
        if _reverse_time >= REVERSE_DELAY:_looking_back = true
    else:
        _reverse_time = 0.0
        if speed > .55:_looking_back = false
    var follow_time := delta
    if _manual_orbit_left > 0.0:
        if _rotating or _dragging or not _touches.is_empty():return
        follow_time = maxf(0.0,delta-_manual_orbit_left)
        _manual_orbit_left = maxf(0.0,_manual_orbit_left-delta)
    if speed < 0 and not _looking_back:return
    _reverse_angle = move_toward(_reverse_angle,PI if _looking_back else 0.0,TURN_RATE*follow_time)
    var heading := car.global_rotation.y + _reverse_angle
    _yaw = lerp_angle(_yaw,heading,1.0-exp(-CHASE_TURN_RESPONSE*follow_time))

func _smooth_camera(delta: float) -> void:
    var weight := 1.0 - exp(-CAMERA_RESPONSE * maxf(delta,0.0))
    _display_focus = _display_focus.lerp(_focus,weight)
    _display_distance = lerpf(_display_distance,_distance,weight)
    _display_yaw = lerp_angle(_display_yaw,_yaw,weight)
    _draw_camera()

func _move(delta: Vector2) -> void:
    # Screen-relative pan, projected onto the horizontal ground plane.
    var factor := 2.0 * _distance * tan(deg_to_rad(camera.fov) * 0.5) / maxf(1.0, get_viewport().get_visible_rect().size.y)
    var right := Vector2(camera.basis.x.x, camera.basis.x.z).normalized()
    var back := Vector2(camera.basis.z.x, camera.basis.z.z).normalized()
    _focus -= (right * delta.x + back * delta.y / sin(PITCH)) * factor
    _focus.x = clampf(_focus.x, -224.0, 144.0)
    _focus.y = clampf(_focus.y, -139.0, 85.0)

func _zoom(factor: float) -> void:
    # Dolly zoom with fixed FOV and camera orientation; focus remains fixed.
    if $Player.in_car:
        drive_distance = clampf(_distance * factor, DRIVE_MIN_DISTANCE, MAX_DISTANCE)
        _distance = drive_distance
    else:
        _distance = clampf(_distance * factor, MIN_DISTANCE, MAX_DISTANCE)

func _orbit(delta: float) -> void:
    _yaw = wrapf(_yaw+delta,-PI,PI)
    if $Player.in_car and not is_zero_approx(delta):
        _manual_orbit_left = MANUAL_ORBIT_HOLD

func _reset_yaw() -> void:
    if $Player.in_car:
        _manual_orbit_left = 0.0
    else:
        _yaw = INITIAL_YAW
    _dragging = false
    _rotating = false

func _sync_pinch() -> void:
    _pinch_distance = 0.0
    if _touches.size()==2:
        var pair := _touches.values()
        var a: Vector2 = pair[0]
        var b: Vector2 = pair[1]
        _pinch_distance = a.distance_to(b)
        _pinch_angle = (b-a).angle()
        _pinch_center = (a+b)*.5

func _go_to_screen(point: Vector2) -> void:
    pending_screen=point
    screen_pending=true
func _physics_process(_delta: float) -> void:
    if not screen_pending:return
    screen_pending=false
    _pick_screen(pending_screen)
func _pick_screen(point: Vector2) -> void:
    if bool($GameUI/HUD.get("menu_open")):return
    if has_node("GameUI/Locations"):
        $GameUI/Locations.pick_place(point)
        return
    if bool($Player.get("in_car")):return
    var origin:=camera.project_ray_origin(point)
    var direction:=camera.project_ray_normal(point)
    var story:=get_node_or_null("Story")
    var interaction:=PhysicsRayQueryParameters3D.create(origin,origin+direction*1000.0,4)
    interaction.collide_with_areas=true
    interaction.collide_with_bodies=false
    var selected:=get_world_3d().direct_space_state.intersect_ray(interaction)
    var query:=PhysicsRayQueryParameters3D.create(origin,origin+direction*1000.0,9)
    var hit:=get_world_3d().direct_space_state.intersect_ray(query)
    if story and not selected.is_empty():
        var collider:=selected.get("collider") as Area3D
        if collider and (hit.is_empty() or origin.distance_to(selected.position)<=origin.distance_to(hit.position)+.35):
            if bool(story.call("request",str(collider.get_meta("interaction_id","")))):return
    if story:story.call("cancel")
    if not hit.is_empty() and absf(float(hit.position.y))<.55 and hit.normal.y>.65:
        $Player.call("set_destination",hit.position)

func _input(event: InputEvent) -> void:
    # Releases over GUI must also clear tracked world gestures.
    if event is InputEventScreenTouch and not event.pressed and _touches.has(event.index):
        if _tap_valid and _tap_index==event.index and event.position.distance_to(_tap_start)<18.0:
            _go_to_screen.call_deferred(event.position)
        _tap_valid=false
        _touches.erase(event.index)
        _sync_pinch()
    elif event is InputEventMouseButton and not event.pressed:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            _rotating=false
        elif event.button_index==MOUSE_BUTTON_LEFT or event.button_index==MOUSE_BUTTON_MIDDLE:
            if event.button_index==MOUSE_BUTTON_LEFT and _mouse_tap and event.position.distance_to(_tap_start)<18.0:
                _go_to_screen.call_deferred(event.position)
            _mouse_tap=false
            _dragging=false

func _unhandled_input(event: InputEvent) -> void:
    var driving := bool($Player.get("in_car"))
    if has_node("GameUI/Locations") and $Story.location != "town" and not driving:return
    if bool($GameUI/HUD.get("menu_open")):
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_Q:
            _orbit(deg_to_rad(-30.0))
        elif event.keycode==KEY_E:
            _orbit(deg_to_rad(30.0))
        elif event.keycode==KEY_R:
            _reset_yaw()
        return
    if event is InputEventMouseButton:
        if not _touches.is_empty():
            return
        if event.button_index == MOUSE_BUTTON_RIGHT:
            _rotating = event.pressed
        elif event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_MIDDLE:
            _dragging = event.pressed
            if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
                _tap_start=event.position
                _mouse_tap=not driving or (has_node("GameUI/Locations") and absf($Story.chassis.speed)<=.3)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom(0.87)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom(1.15)
    elif event is InputEventMouseMotion and _touches.is_empty():
        if _rotating:
            _orbit(event.relative.x*.006)
        elif _dragging:
            if _mouse_tap and event.position.distance_to(_tap_start)>=18.0:
                _mouse_tap=false
            if not _mouse_tap:
                if driving:_orbit(-event.relative.x*.006)
                else:_move(event.relative)
    elif event is InputEventScreenTouch:
        _dragging = false
        if event.pressed:
            _touches[event.index] = event.position
            if _touches.size()==1:
                _tap_start=event.position
                _tap_index=event.index
                _tap_valid=not driving or (has_node("GameUI/Locations") and absf($Story.chassis.speed)<=.3)
            else:
                _tap_valid=false
        else:
            _touches.erase(event.index)
        _rotating = false
        _sync_pinch()
    elif event is InputEventScreenDrag:
        if not _touches.has(event.index):
            return
        var previous: Vector2 = _touches[event.index]
        _touches[event.index] = event.position
        if _touches.size() == 1:
            if _tap_valid and event.position.distance_to(_tap_start)>=18.0:
                _tap_valid=false
            if not _tap_valid:
                if driving:_orbit(-(event.position.x-previous.x)*.006)
                else:_move(event.position-previous)
        elif _touches.size() == 2:
            var points := _touches.values()
            var a: Vector2 = points[0]
            var b: Vector2 = points[1]
            var distance := a.distance_to(b)
            if _pinch_distance > 1.0 and distance > 1.0:
                _zoom(_pinch_distance / distance)
            var angle := (b-a).angle()
            if _pinch_distance>1.0 and distance>1.0:
                _orbit(wrapf(angle-_pinch_angle,-PI,PI))
            _pinch_angle=angle
            var center := (a+b)*.5
            if not driving:_move(center-_pinch_center)
            _pinch_center = center
            _pinch_distance = distance
