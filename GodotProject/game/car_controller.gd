extends CharacterBody3D
## Arcade controller, fixed-step simulation. Car local forward is -Z.
const MAX_FORWARD:=13.0
const MAX_REVERSE:=4.0
const WHEELBASE := 2.5
const MASS_KG := 1150.0
const TrafficCar := preload("res://world/traffic/traffic_car.gd")
const Water = preload("res://world/water_recovery.gd")
var water := Water.new()
var impact_speed := 0.0
var lateral_speed := 0.0
var chain := 0.0
var drift_seconds := 0.0
var grace := 0.0
var multiplier := 1
var drift_side := 0
var drift_left := 0.0
var brake_window := 0.0
var brake_was_down := false
var wheel_steer := 0.0
var story: Node
var driver: CharacterBody3D
var world: Node3D
var driving:=false
var speed:=0.0
const GEARS:=[3.6,6.2,9.3,12.5,16.5,22.]
var gear:=0
var shift_left:=0.
func update_gear(dt:float) -> void:
    shift_left=maxf(0.,shift_left-dt)
    if speed<.4:
        gear=0
        shift_left=0.
    elif shift_left<=0.:
        var old:=gear
        if gear<GEARS.size()-1 and speed>GEARS[gear]:gear+=1
        elif gear>0 and speed<GEARS[gear-1]*.78:gear-=1
        if old!=gear:shift_left=.21

var steering:=0.0
var temperature:=25.0
var overheated:=false
var heat_distance:=0.
var heat_learned:=false
var heat_lesson:=false
var wear_timer:=0.0
var impact_timer:=0.0
var wheel_angle:=0.0
var touch: Dictionary={}
var exit_requested:=false
var assembly_ready := false
var status_text:="Готов к поездке"
var initial_transform:=Transform3D.IDENTITY
var original_layer:=2
var original_mask:=9
func setup(owner_story: Node,hero: CharacterBody3D,root: Node3D) -> void:
    story=owner_story
    driver=hero
    world=root
    initial_transform=global_transform
    collision_layer=1
    collision_mask=81
    original_layer=driver.collision_layer
    original_mask=driver.collision_mask
    var actions: Dictionary={"car_gas":[KEY_W,KEY_UP],"car_brake":[KEY_S,KEY_DOWN],"car_left":[KEY_A,KEY_LEFT],"car_right":[KEY_D,KEY_RIGHT],"car_exit":[KEY_F],"car_horn":[KEY_H],"car_handbrake":[KEY_SPACE]}
    for id in actions:
        if not InputMap.has_action(id):
            InputMap.add_action(id)
            for key in actions[id]:
                var event:=InputEventKey.new()
                event.physical_keycode=key
                InputMap.action_add_event(id,event)
func enter() -> bool:
    var map_entry: bool = story.get("location") == "town" and visible and int(story.get("stage")) > 0
    if driving or not (map_entry or bool(story.call("at_chassis"))):return false
    lateral_speed = 0.0
    drift_left = 0.0
    brake_window = 0.0
    brake_was_down = false
    wheel_steer = 0.0
    assembly_ready = bool(story.call("can_roll"))
    driving=true
    speed=0.0
    touch.clear()
    exit_requested=false
    status_text="Обзор — свайп · масштаб — двумя пальцами"
    var issue: String = story.call("drive_issue")
    if not issue.is_empty():status_text = issue + " Открой гараж для замены или установки."
    driver.call("cancel_destination")
    driver.set("in_car",true)
    driver.collision_layer=0
    driver.collision_mask=0
    driver.velocity=Vector3.ZERO
    driver.hide()
    story.call("cancel")
    story.call("hud").call("set_driving",true)
    var label:=get_node_or_null("Caption") as Label3D
    if label:label.hide()
    return true
func set_hold(id: String,value: bool) -> void:
    if water.active:return
    if id=="car_horn" and driving and value:
        story.registry.mark("horn")
        story.sound_requested.emit("horn")
    touch[id]=value
var wheel_input:=0.
func clear_input() -> void:
    wheel_input=0.
    touch.clear()
func request_exit() -> void:
    if driving and not water.active:
        exit_requested=true
        touch.clear()
func _held(id: String) -> bool:
    return bool(touch.get(id,false)) or Input.is_action_pressed(id)
func _ground(point: Vector3) -> Dictionary:
    var query:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.6,point-Vector3.UP*2.0,8)
    return get_world_3d().direct_space_state.intersect_ray(query)
func _ground_ok(point: Vector3) -> bool:
    var ground:=_ground(point)
    return point.z>=-140 and point.x > -225 and point.x < 145 and not ground.is_empty() and absf(ground.normal.y)>.09
func _exit_point() -> Dictionary:
    var capsule:=CapsuleShape3D.new()
    capsule.radius=.35
    capsule.height=1.76
    for local in [Vector3(3,0,0),Vector3(-3,0,0),Vector3(0,0,3.2),Vector3(0,0,-3.2)]:
        var point: Vector3=to_global(local)
        var ground:=_ground(point)
        if ground.is_empty() or ground.normal.y<.65:continue
        point=ground.position
        var q:=PhysicsShapeQueryParameters3D.new()
        q.shape=capsule
        q.collision_mask=81
        q.transform=Transform3D(Basis.IDENTITY,point+Vector3(0,.92,0))
        if get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
            return {"point":point}
    return {}
func _finish_drift(crashed: bool) -> void:
    var points := floori(chain)
    if points>0 and not crashed:
        var record: int = story.drift_record
        story.drift_record = maxi(record,points)
        if story.earn_reputation(points):status_text = "Дрифт  +%d ★" % points
        else:story.drift_record = record
    chain = 0.0
    drift_seconds = 0.0
    grace = 0.0
    multiplier = 1
    drift_side = 0

func _score_drift(delta: float, distance: float) -> void:
    if drift_left>0 and impact_timer<=0 and speed>2.8 and absf(lateral_speed)>.9 and distance>.001:
        drift_seconds += delta
        var side := int(signf(lateral_speed))
        if drift_side!=0 and side!=drift_side:multiplier = mini(5,multiplier+1)
        drift_side = side
        grace = .7
        if drift_seconds>=.18:
            chain += distance * clampf(absf(lateral_speed)/speed,.15,.85) * 4 * multiplier
    elif grace>0:
        grace = maxf(0,grace-delta)
        if grace==0:_finish_drift(false)

func _leave() -> void:
    _finish_drift(false)
    var result:=_exit_point()
    if result.is_empty() and story.get("location") == "drive":
        # The town returns to the map without placing a walking avatar.
        result = {"point":global_position}
    if result.is_empty():
        exit_requested=false
        status_text="Нет места для выхода. Переставь машину."
        return
    story.registry.mark("stop")
    driving=false
    exit_requested=false
    speed=0.0
    steering=0.0
    clear_input()
    driver.set("in_car",false)
    driver.collision_layer=original_layer
    driver.collision_mask=original_mask
    driver.global_position=result["point"]+Vector3(0,.03,0)
    driver.set("last_safe",driver.global_position)
    driver.show()
    var label:=get_node_or_null("Caption") as Label3D
    if label:label.show()
    var router:=world.get_node_or_null("WalkRouter")
    if router:router.get("cells").clear()
    story.call("hud").call("set_driving",false)
    story.call("_save")
func road_velocity() -> Vector3:
    return -global_basis.z * speed + global_basis.x * lateral_speed

func resolve_vehicle_hit(other: PhysicsBody3D, normal: Vector3, incoming: Vector3) -> void:
    normal.y = 0
    normal = normal.normalized()
    var relative: Vector3 = incoming - other.road_velocity()
    var closing := -relative.dot(normal)
    if closing <= 0:return
    var mass := float(story.Fleet.MASS[story.fleet.model])
    var impulse := TrafficCar.contact_impulse(relative,normal,mass,other.mass_kg)
    var outgoing := incoming + impulse/mass
    speed = outgoing.dot(-global_basis.z)
    lateral_speed = outgoing.dot(global_basis.x)
    other.receive_impulse(-impulse)
    _impact_wear(closing)

func train_contact(rail_velocity:Vector3) -> void:
    if story.business.needs_shell or water.active or not visible:return
    var relative:=(-global_basis.z*speed+global_basis.x*lateral_speed)-rail_velocity
    var closing:=relative.length()
    if closing<=2.0:return
    _impact_wear(maxf(4.,closing),"train_hit")
    speed=0.
    lateral_speed=0.
    status_text="Столкновение с поездом"

func _impact_wear(closing: float,cue:="impact") -> void:
    if closing>0:
        _finish_drift(true)
        story.career.event(story,"trip",-1)
    if closing <= 2.0 or impact_timer > 0:return
    story.call("damage_car",maxi(1,roundi(closing*.55)))
    story.call("_save")
    impact_speed = closing
    story.sound_requested.emit(cue)
    impact_timer = .75
    status_text = "Удар — состояние деталей ухудшилось"

func _steering_motion(delta: float, brake: bool, gas: bool) -> Vector3:
    brake_window = maxf(0.0,brake_window-delta)
    if brake and not brake_was_down and speed >= 4.5 and absf(steering) > .25:
        brake_window = .7
    brake_was_down = brake
    if gas and brake_window > 0 and speed > 2.8 and absf(steering) > .2:
        drift_left = .85
        brake_window = 0.0
    drift_left = maxf(0.0,drift_left-delta)
    var locked := _held("car_handbrake") and speed>2.8 and absf(steering)>.16
    if locked:drift_left = .65
    var sliding := drift_left > 0 and speed > 2.0 and not exit_requested
    var slip_target := speed * steering * (.62 if locked else .42) if sliding else 0.0
    lateral_speed = move_toward(lateral_speed,slip_target,delta*(10.0 if sliding else 7.5))
    # Bicycle model: advance the rear axle, then place the body half a wheelbase ahead.
    wheel_steer = steering * lerpf(.53,.27,clampf(absf(speed)/MAX_FORWARD,0,1))
    var old_forward := -global_basis.z
    var turn := speed / WHEELBASE * tan(wheel_steer) * delta * clampf(sqrt(MASS_KG/float(story.Fleet.MASS[story.fleet.model])),.84,1.08)
    var old_yaw := rotation.y
    rotation.y += turn * (1.62 if locked else (1.38 if sliding else 1.0))
    if test_move(global_transform,Vector3.ZERO):rotation.y = old_yaw
    var forward := -global_basis.z
    var rear_step := (old_forward+forward)*(.5*speed*delta)
    return rear_step + (forward-old_forward)*(.5*WHEELBASE) + global_basis.x*lateral_speed*delta

func _steam() -> void:
    var plume:=CPUParticles3D.new()
    plume.amount=34
    plume.lifetime=1.6
    plume.one_shot=true
    plume.direction=Vector3.UP
    plume.gravity=Vector3(0,.35,0)
    plume.initial_velocity_min=.6
    plume.initial_velocity_max=1.3
    plume.spread=32.
    plume.scale_amount_min=.15
    plume.scale_amount_max=.45
    var puff:=SphereMesh.new()
    puff.radial_segments=8
    puff.rings=4
    var mat:=StandardMaterial3D.new()
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.vertex_color_use_as_albedo=true
    puff.material=mat
    plume.mesh=puff
    plume.color_ramp=Gradient.new()
    plume.color_ramp.colors=PackedColorArray([Color(1,1,1,.42),Color(1,1,1,0)])
    plume.position=Vector3(0,.95,-1.45)
    plume.finished.connect(plume.queue_free)
    add_child(plume)
    plume.restart()

func _physics_process(delta: float) -> void:
    if story==null:return
    var radiator:=int(story.call("component_condition","radiator"))>0
    impact_timer=maxf(0.0,impact_timer-delta)
    if not driving:
        temperature=move_toward(temperature,25.0,delta*1.6)
        if temperature<85.0:
            overheated=false
            heat_lesson=false
        return
    if water.active:
        var ready := water.tick(self,delta,world)
        status_text = "Падение в воду…" if water.elapsed<Water.FALL else "Возврат на дорогу через %d с" % maxi(0,ceili(Water.DELAY+Water.FALL-water.elapsed))
        if ready and world.get_node("Traffic").return_to_road(self):
            water.active = false
            driver.global_position = global_position
            status_text = "Снова на дороге"
            world._focus = Vector2(global_position.x,global_position.z)
            world._yaw = global_rotation.y
            world._apply_camera()
            story._save()
        return
    if Input.is_action_just_pressed("car_exit"):request_exit()
    var brake := _held("car_brake")
    var powered := assembly_ready and not exit_requested and not overheated and int(story.call("component_condition","engine")) > 0
    var gas := _held("car_gas") and powered and not brake
    var direction:=float(_held("car_left"))-float(_held("car_right"))
    update_gear(delta)
    if direction==0.:direction=wheel_input
    steering=move_toward(steering,direction,delta*4.0)
    var engine_quality:=float(story.call("component_condition","engine"))/100.0
    var power: float = story.Fleet.POWER[story.fleet.model]*((1.20 if story.career.rank(story)>=3 else 1.12) if story.fleet.tune else 1.0)
    var max_speed:=MAX_FORWARD*(.55+.45*engine_quality)*power
    if story.district.state.fuel<=0:max_speed = 2.4
    if int(story.call("component_condition","doors"))<=0:max_speed=minf(max_speed,7.0)
    if exit_requested:
        speed=move_toward(speed,0.0,delta*9.0)
    elif _held("car_handbrake"):
        # Gas can sustain a slide, but the handbrake alone always stops at zero.
        var power_slide := gas and speed>2.8 and absf(steering)>.16
        speed = move_toward(speed,max_speed*.73 if power_slide else 0.0,delta*(1.4 if power_slide else 7.0))
    elif brake:
        if speed > 0.0:
            speed = move_toward(speed,0.0,delta*9.0)
        elif powered:
            speed = move_toward(speed,-MAX_REVERSE,delta*3.0)
    elif gas:
        speed=move_toward(speed,max_speed,delta*(2.5+engine_quality*2.0)*power)
    else:speed=move_toward(speed,0.0,delta*2.0)
    if overheated or engine_quality<=0.0:speed=move_toward(speed,0.0,delta*5.0)
    var motion := _steering_motion(delta,brake,gas)
    var start := global_position
    if motion.length_squared() > 0.00000001:
        var next_pos:=global_position+motion
        var supported := _ground_ok(next_pos)
        if supported or Water.over_sea(self,next_pos):
            var prior := global_position
            var hit := move_and_collide(motion)
            if not supported and Water.over_sea(self,global_position):
                _finish_drift(true)
                water.begin(self,motion/delta)
                speed = 0.0
                lateral_speed = 0.0
                drift_left = 0.0
                brake_window = 0.0
                steering = 0.0
                exit_requested = false
                clear_input()
                return
            if assembly_ready and engine_quality>0.0:
                story.record_trip(minf(prior.distance_to(global_position),absf(speed)*delta))
            if hit:
                var normal := hit.get_normal()
                var obstacle := hit.get_collider()
                if obstacle and obstacle.has_meta("train"):
                    train_contact(obstacle.get_meta("rail_velocity",Vector3.ZERO))
                    speed=0.
                    lateral_speed=0.
                elif obstacle and obstacle.has_method("knock") and absf(speed)>1.4 and obstacle.day<0:
                    impact_speed=absf(speed)
                    var wear: int = obstacle.knock(motion,story.economy.day(),absf(speed))
                    if obstacle.day>=0 and world.has_node("Civic"):
                        if story.registry.charge_damage(obstacle.kind):
                            world.get_node("Civic").seize(false)
                            return
                    if obstacle.collision_layer!=0:speed=0
                    if wear>0:
                        story.career.event(story,"trip",-1)
                        story.damage_car(wear)
                        _finish_drift(true)
                    var material:String=obstacle.get_meta("hit_sound","barrier" if obstacle.kind in [6,7] else ("timber" if obstacle.kind==4 else "pole"))
                    story.sound_requested.emit(material if wear>1 else "bump")
                    speed *= .84
                elif obstacle and obstacle.has_method("receive_impulse"):
                    resolve_vehicle_hit(obstacle,normal,motion/delta)
                else:
                    _impact_wear(-(motion/delta).dot(normal))
                    var slide := (motion/delta).slide(normal)
                    speed = slide.dot(-global_basis.z)
                    lateral_speed = slide.dot(global_basis.x)
            var ground:=_ground(global_position)
            if not ground.is_empty():
                global_position.y = float(ground.position.y)+.015
                var up: Vector3 = global_basis.inverse()*ground.normal
                if up.y<0:up = -up
                var model := get_node_or_null("FleetCar")
                if not model:model = get_node("SalvageSedan")
                var slope := Vector3(atan2(up.z,up.y),0,-atan2(up.x,up.y))
                model.rotation = model.rotation.lerp(slope,clampf(delta*10,0.,1.))
                story.component_root.rotation = model.rotation
            wheel_angle=fposmod(wheel_angle+speed*delta/.32,TAU)
        else:
            speed = 0.0
            lateral_speed = 0.0
    _score_drift(delta,Vector2(global_position.x-start.x,global_position.z-start.z).length())
    if gas:story.district.state.fuel = maxf(0,story.district.state.fuel-absf(speed)*delta*.018)
    for i in story.fleet.wheels.size():
        story.fleet.wheels[i].rotation = Vector3(-wheel_angle,wheel_steer if i<2 else 0.,0.)
    var components:=story.get("component_root") as Node3D
    for pivot in components.get_children():
        if String(pivot.name).begins_with("WheelSteer"):
            var spin:=pivot.get_node_or_null("Spin") as Node3D
            if spin:spin.rotation.x=-wheel_angle
            if int(pivot.get_meta("slot",0))<2:pivot.rotation.y=wheel_steer
    var target_temp:=25.0 if not gas else (84.0 if radiator else 132.0)
    var teaching:bool=assembly_ready and not story.business.first_sale and not heat_learned and not radiator
    temperature=move_toward(temperature,target_temp,delta*(5. if heat_lesson else (2.8 if gas else 1.8)))
    if teaching:
        heat_distance+=minf(start.distance_to(global_position),absf(speed)*delta)
        temperature=maxf(temperature,25.+minf(8.,heat_distance)*11.)
    if temperature>=112.0 and not radiator and not overheated:
        if teaching:
            heat_lesson=true
            heat_learned=true
        _steam()
        story.sound_requested.emit("steam")
        overheated=true
        status_text="Перегрев! Остановись и дай мотору остыть."
    if overheated and temperature<85.0:
        overheated=false
        heat_lesson=false
        status_text="Мотор остыл. Можно ехать."
    if temperature>100.0 and not (teaching or heat_lesson):
        wear_timer+=delta
        if wear_timer>=2.0:
            wear_timer=0.0
            story.call("damage_engine",1)
    else:wear_timer=0.0
    if assembly_ready and engine_quality<=0.0:status_text="Двигатель сломан. Замени его в гараже."
    driver.global_position=global_position
    if exit_requested and absf(speed)<.15:_leave()
func snapshot() -> Dictionary:
    var safe := initial_transform if water.active else global_transform
    return {"position":[safe.origin.x,safe.origin.y,safe.origin.z],"yaw":safe.basis.get_euler().y,"temperature":temperature,"overheated":overheated,"heat_distance":heat_distance,"heat_learned":heat_learned,"heat_lesson":heat_lesson,"was_driving":driving}
func restore(data: Dictionary) -> void:
    var pos: Variant=data.get("position",[])
    if pos is Array and pos.size()==3:
        var v:=Vector3(float(pos[0]),float(pos[1]),float(pos[2]))
        if v.is_finite() and v.x >= -225 and v.x <= 145 and v.z>=-140 and v.z<=90 and absf(v.y)<100:
            global_position=v
            rotation.y=wrapf(float(data.get("yaw",rotation.y)),-PI,PI)
    temperature=clampf(float(data.get("temperature",25)),25.0,132.0)
    overheated=bool(data.get("overheated",false))
    heat_distance=clampf(float(data.get("heat_distance",0)),0,8)
    heat_learned=bool(data.get("heat_learned",false))
    heat_lesson=overheated and bool(data.get("heat_lesson",false))
    if bool(data.get("was_driving",false)):
        driver.global_position=to_global(Vector3(3,.03,0))
        driver.set("last_safe",driver.global_position)
func reset_car() -> void:
    _finish_drift(true)
    water.active = false
    global_transform=initial_transform
    for key in ["SalvageSedan","InstalledParts","FleetCar"]:
        if has_node(key):get_node(key).rotation = Vector3.ZERO
    speed=0.0
    steering=0.0
    temperature=25.0
    overheated=false
    heat_distance=0.
    heat_learned=false
    heat_lesson=false
    driving=false
    exit_requested=false
    touch.clear()
    driver.set("in_car",false)
    driver.collision_layer=original_layer
    driver.collision_mask=original_mask
    driver.show()
    var label:=get_node_or_null("Caption") as Label3D
    if label:label.show()
