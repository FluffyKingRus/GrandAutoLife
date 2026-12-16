extends Node3D
signal finished
const Coast = preload("res://prologue/coast.gd")
const Wake = preload("res://prologue/wake.gd")
const Skyline = preload("res://prologue/skyline.glb")
const Chapter = preload("res://prologue/chapter.png")
const Map = preload("res://world/map.gd")
enum Phase { DRIVE, FALL, TUNNEL, CHAPTER, DONE }
var tunnel:=preload("res://prologue/tunnel.gd").new()
var phase := Phase.DRIVE
var terrain := Coast.new()
var wake := Wake.new()
var camera := Camera3D.new()
var model:Node3D
var wheels:Array[Node3D] = []
var lamp_material: StandardMaterial3D
var brake_material: StandardMaterial3D
var audio := {}
var touch := {}
var speed := 0.
var horn_left:=0.
var rpm := 950.
var gear := 0
var shift_time := 0.
var motor_time := 0.
var throttle := 0.
const SHIFT_SPEEDS := [7.6,13.4,19.5,25.8,31.,38.]
var temperature := 43.
var condition := 100
var velocity := Vector3.ZERO
var steering := 0.
var yaw_rate := 0.
var slide := 0.
var wheel_spin := 0.
var airborne := false
var clock := 0.
var impact_count := 0
var look_yaw := 0.
var reverse_time := 0.
var distance := Map.DRIVE_DEFAULT_DISTANCE
var orbit_time := 0.
var fingers := {}
var splash := CanvasLayer.new()
var black := ColorRect.new()
var card := TextureRect.new()
@onready var hud = get_node("../HUD")

func _ready() -> void:
    terrain.top_level = true
    add_child(terrain)
    terrain.add_child(wake)
    terrain.add_child(camera)
    camera.environment = terrain.environment()
    camera.fov = hud.world.camera.fov
    camera.far = 1050
    camera.make_current()
    position = Coast.at(0.,0.)
    model = Skyline.instantiate()
    for child in model.get_children():
        if child.name.ends_with("Left") or child.name.ends_with("Right"):
            wheels.append(child)
        if child is MeshInstance3D:
            for i in child.mesh.get_surface_count():
                var mat:StandardMaterial3D = child.mesh.surface_get_material(i)
                if mat.resource_name=="Garnet":
                    var lacquer:StandardMaterial3D=mat.duplicate()
                    lacquer.albedo_color=Color("#90132a")
                    lacquer.metallic=.55
                    lacquer.roughness=.19
                    child.set_surface_override_material(i,lacquer)
                if mat.resource_name in ["Lens","LensWhite"]:
                    var lens:StandardMaterial3D=mat.duplicate()
                    child.set_surface_override_material(i,lens)
                    lens.emission_enabled=true
                    lens.emission=lens.albedo_color
                    if mat.resource_name=="Lens":brake_material=lens
                    else:lamp_material=lens
    add_child(model)
    make_audio()
    add_child(tunnel)
    tunnel.hide()
    make_card()
    update_camera(0.)
    print("PROLOGUE_READY wheels=",wheels.size()," pitch=",camera.rotation_degrees.x)

func make_audio() -> void:
    for key in ["rev","load","grit","wood","gulls","surf","birds","horn","impact","bump","splash"]:
        var channel := AudioStreamPlayer.new()
        var custom:bool = key in ["rev","load","grit","wood","gulls"]
        channel.stream = load("res://prologue/"+key+".wav" if custom else "res://audio/"+key+".ogg")
        if key=="rev":channel.stream=preload("res://audio/six.wav")
        channel.volume_db = -8
        add_child(channel)
        audio[key]=channel
        if key in ["rev","load","grit","surf","birds"]:
            channel.volume_db=-45
            play(key)

func play(key:String) -> void:
    # Match GameAudio: the headless driver has no output device to drain loops.
    if DisplayServer.get_name()!="headless" and hud.story.sound_enabled:
        audio[key].play()

func stop_audio() -> void:
    for channel in audio.values():
        channel.stop()

func _exit_tree() -> void:
    stop_audio()

func make_card() -> void:
    splash.layer=50
    add_child(splash)
    for item in [black,card]:
        splash.add_child(item)
        item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        item.mouse_filter=Control.MOUSE_FILTER_IGNORE
    black.color=Color.BLACK
    card.texture=Chapter
    card.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    card.stretch_mode=TextureRect.STRETCH_SCALE
    var art:=ShaderMaterial.new()
    art.shader=preload("res://prologue/cover.gdshader")
    card.material=art
    card.resized.connect(func():art.set_shader_parameter("aspect",card.size.aspect()))
    art.set_shader_parameter("aspect",card.size.aspect())
    card.modulate.a=0.
    splash.hide()

var wheel_input:=0.
func clear_input() -> void:
    wheel_input=0.
    touch.clear()
    fingers.clear()

func set_hold(action:String,pressed:bool) -> void:
    if phase!=Phase.DRIVE:return
    if pressed and action=="car_horn":
        horn_left=.2
        play("horn")
    touch[action]=pressed

func held(action:String) -> bool:
    return touch.get(action,false) or Input.is_action_pressed(action)

func _unhandled_input(event:InputEvent) -> void:
    if phase!=Phase.DRIVE:return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L:
        hud.cockpit.action("Фары")
    if event is InputEventScreenTouch:
        if event.pressed:fingers[event.index]=event.position
        else:fingers.erase(event.index)
    var dx:=0.
    if event is InputEventScreenDrag and fingers.has(event.index):
        if fingers.size()==2:
            var other:Vector2=fingers[fingers.keys()[1] if fingers.keys()[0]==event.index else fingers.keys()[0]]
            distance=clampf(distance*other.distance_to(fingers[event.index])/maxf(1.,other.distance_to(event.position)),7.5,31.)
        else:dx=event.relative.x
        fingers[event.index]=event.position
    if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:dx=event.relative.x
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(7.5,distance*.88)
        if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(31.,distance*1.14)
    if dx!=0.:
        look_yaw-=dx*.006
        orbit_time=Map.MANUAL_ORBIT_HOLD

func _physics_process(dt:float) -> void:
    clock+=dt
    if phase==Phase.TUNNEL:
        tunnel.update_time(clock)
        if clock>=tunnel.END:
            phase=Phase.CHAPTER
            clock=0.
            tunnel.hide()
            splash.show()
            print("PROLOGUE_CHAPTER impacts=",impact_count)
        return
    if phase==Phase.CHAPTER:
        black.color=Color.WHITE.lerp(Color.BLACK,smoothstep(.0,.85,clock))
        card.modulate.a=smoothstep(.0,.85,clock)*(1.-smoothstep(3.55,4.15,clock))
        if clock>4.18:finish()
        return
    if phase==Phase.DONE:return
    if terrain.advance(dt,position):play("gulls")
    if phase==Phase.DRIVE:drive(dt)
    else:fall(dt)
    update_camera(dt)

func drive(dt:float) -> void:
    if Input.is_action_just_pressed("car_horn"):
        horn_left=.2
        play("horn")
    horn_left=maxf(0.,horn_left-dt)
    if horn_left<=0. and not held("car_horn") and audio.horn.playing:audio.horn.stop()
    var gas := held("car_gas")
    var brake := held("car_brake")
    var hand := held("car_handbrake")
    var turn := float(held("car_left"))-float(held("car_right"))
    if turn==0.:turn=wheel_input
    steering=move_toward(steering,turn,dt*(3.25 if turn!=0 else 5.3))
    var shore := Coast.offshore(position.x,position.z)
    var sand := smoothstep(-30.,-16.,shore)
    var wet := smoothstep(-1.,4.,shore)
    var grass := (1.-sand)*smoothstep(2.5,4.,absf(position.x))
    var forward := -basis.z
    var old := velocity.dot(forward)
    var across := velocity.dot(basis.x)
    var longitudinal := old
    var axle_front := position+forward*1.33
    var axle_back := position-forward*1.33
    var slope := (Coast.height(axle_front.x,axle_front.z)-Coast.height(axle_back.x,axle_back.z))/2.66
    var grip := 1.-.41*sand-.18*grass-.19*wet
    if not airborne:
        var thrust := 0.
        if gas:thrust=8.7 if old>=-.2 else 16.
        if brake:thrust=-16. if old>.15 else -5.
        var resistance := .008*old*old+.84+grass*.88+sand*1.44+wet*absf(old)*.78
        longitudinal+=dt*(thrust*(.75+grip*.25)-slope*9.81)
        longitudinal=move_toward(longitudinal,0.,dt*(resistance+(6.5 if hand else 0.)))
        longitudinal=clampf(longitudinal,-8.,34.)
        var yaw := steering*longitudinal*tan(.49/(1.+absf(old)*.125))/2.66
        if hand:yaw*=1.65
        yaw_rate=lerpf(yaw_rate,yaw,1.-exp(-dt*7.5))
        across*=exp(-dt*(1.12 if hand else 7.8*grip))
        var vertical := velocity.y
        velocity=forward*longitudinal+basis.x*across+Vector3.UP*vertical
        rotate_y(yaw_rate*dt)
    var last_y := position.y
    velocity.y-=18.*dt
    position+=velocity*dt
    if -position.z>=Coast.LIP and absf(position.x)<12.:
        launch()
        return
    contain()
    var floor_y := Coast.height(position.x,position.z)
    airborne = position.y>floor_y+.026
    if not airborne:
        if velocity.y< -6.5 and slope>-.15:play("bump")
        position.y=floor_y
        velocity.y=(floor_y-last_y)/dt
        var hit := terrain.collide(position-basis.z*1.25,velocity)
        if hit!="":
            play("wood" if hit=="wood" else "bump")
            if hit=="rock":
                play("impact")
                velocity*=.49
            if hit=="hay":
                wake.straw.position=position-basis.z*1.6
                wake.straw.restart()
            condition=maxi(1,condition-ceili(absf(old)*.26))
            velocity*=.84
    speed=velocity.dot(-basis.z)
    slide=absf(velocity.dot(basis.x))
    var accel := clampf((longitudinal-old)/dt,-15,10)
    update_body(dt,slope,accel,brake or hand)
    wake.trail(self,speed,slide,not airborne)
    sound(dt,gas,shore)

func contain() -> void:
    var shore:=Coast.offshore(position.x,position.z)
    if shore>4.6:
        if velocity.x>1.:play("splash")
        position.x-=shore-4.6
        velocity.x=minf(velocity.x,-.4)
    if position.x< -104.:
        position.x=-104.
        velocity.x=absf(velocity.x)*.22
    if position.z>92.:
        position.z=92.
        velocity.z=-absf(velocity.z)*.22
    if position.z< -399. and absf(position.x)>=12.:
        position.z=-399.
        velocity.z=absf(velocity.z)*.22

func update_body(dt:float,slope:float,accel:float,braking:bool) -> void:
    var right := position+basis.x*.78
    var left := position-basis.x*.78
    var bank := (Coast.height(right.x,right.z)-Coast.height(left.x,left.z))/1.56
    var spring := 1.-exp(-dt*13.)
    model.rotation.x = lerpf(model.rotation.x,atan(slope)+accel*.0035,spring)
    model.rotation.z = lerpf(model.rotation.z,atan(bank)-yaw_rate*speed*.003,spring)
    wheel_spin=wrapf(wheel_spin-speed*dt/.335,-PI,PI)
    for wheel in wheels:
        wheel.rotation=Vector3(wheel_spin,steering*.37 if wheel.name.begins_with("Front") else 0.,0.)
        var point:=wheel.global_position
        var offset:=Coast.height(point.x,point.z)+.335-point.y
        wheel.position.y=clampf(wheel.position.y+offset*.72,.24,.43)
    if brake_material:brake_material.emission_energy_multiplier=2.3 if braking else .32
    if lamp_material:lamp_material.emission_energy_multiplier=3. if hud.cockpit.active else .0

func sound(dt:float,gas:bool,shore:float) -> void:
    motor_time+=dt
    shift_time=maxf(0.,shift_time-dt)
    var road_speed:=absf(speed)
    if shift_time<=0.:
        var old_gear:=gear
        if speed<0.:gear=0
        elif gear<SHIFT_SPEEDS.size()-1 and road_speed>SHIFT_SPEEDS[gear]:gear+=1
        elif gear>0 and road_speed<SHIFT_SPEEDS[gear-1]*.83:gear-=1
        if gear!=old_gear:shift_time=.23
    var drive:=smoothstep(.0,.17,.23-shift_time)
    var effort:=clampf(.78+model.rotation.x*.8+slide*.025,.62,1.) if gas else .04
    throttle=lerpf(throttle,effort*drive,1.-exp(-dt*12.))
    var ratio:float=road_speed/SHIFT_SPEEDS[gear]
    var target:=930.+ratio*5680.+slide*104.+throttle*480.
    if airborne:target+=throttle*1450.
    rpm=lerpf(rpm,clampf(target,930.,7820.),1.-exp(-dt*9.))
    temperature=move_toward(temperature,87. if gas else 72.,dt*1.3)
    var surge:=sin(motor_time*2.7)+sin(motor_time*4.31)*.4
    # Keep exhaust and intake in separate low registers throughout the rev range.
    var rise:=smoothstep(900.,8000.,rpm)
    audio.rev.pitch_scale=.64+.96*rise+surge*.006-(1.-drive)*.12
    audio.rev.volume_db=-15.+throttle*8.-(1.-drive)*6.
    audio.load.pitch_scale=.76+.54*rise-surge*.009
    audio.load.volume_db=-25.+throttle*14.+surge*.7
    audio.grit.volume_db=-68.+minf(14.,road_speed)+minf(14.,slide+smoothstep(3.,7.,absf(position.x))*8.)
    audio.grit.pitch_scale=.65+minf(1.,absf(speed)*.04)
    audio.surf.volume_db=-55.+36.*smoothstep(-52.,0.,shore)
    audio.birds.volume_db=-23.-absf(speed)*.55

func update_camera(dt:float) -> void:
    if phase==Phase.DRIVE:
        orbit_time=maxf(0.,orbit_time-dt)
        reverse_time=reverse_time+dt if speed<-.55 else 0.
        if orbit_time<=0 and (speed>=0 or reverse_time>=Map.REVERSE_DELAY):
            var target:=rotation.y+(PI if speed<0 else 0.)
            look_yaw=lerp_angle(look_yaw,target,1.-exp(-Map.CHASE_TURN_RESPONSE*dt))
    camera.rotation=Vector3(-Map.DRIVE_PITCH,look_yaw,0)
    var pullback:=smoothstep(3.,29.,absf(speed))*2.8 if phase==Phase.DRIVE else 0.
    var aspect:=get_viewport().get_visible_rect().size.aspect()
    var drop:=clampf(.065-(aspect-.46)*.26,.012,.065)
    camera.position=position+camera.basis.z*(distance+pullback)
    camera.position.y=position.y+(distance+pullback)*(sin(Map.DRIVE_PITCH)+drop*.72)+.58
    var ground:=Coast.height(camera.position.x,camera.position.z)
    if phase==Phase.FALL:
        camera.position.y=maxf(ground+2.,camera.position.y)
        camera.look_at(position+Vector3.UP*.6)
    else:
        camera.position.y=maxf(ground+1.6,camera.position.y)

func launch() -> void:
    phase=Phase.FALL
    clock=0.
    hud.drive_group.hide()
    clear_input()
    velocity.z=minf(velocity.z,-3.)
    velocity.y=maxf(velocity.y,2.)
    look_yaw=0.
    wake.trail(self,speed,0.,false)
    audio.horn.stop()
    audio.grit.stop()
    print("PROLOGUE_AIR")

func fall(dt:float) -> void:
    velocity.y-=19.*dt
    position+=velocity*dt
    model.rotation += Vector3(-1.35,.46,.64)*dt if impact_count==0 else Vector3(-4.3,1.64,4.72)*dt
    var floor_y:=Coast.height(position.x,position.z)+.77
    if position.y<=floor_y and velocity.y<0:
        position.y=floor_y
        velocity.y=clampf(-velocity.y*.49,3.,11.)
        velocity.z*=.71
        impact_count+=1
        audio.rev.stop()
        audio.load.stop()
        play("impact")
        if impact_count<=2:
            var bumper:=model.get_node("FrontBumper" if impact_count==1 else "RearBumper")
            bumper.reparent(terrain)
            var side:=1. if impact_count==1 else -1.
            terrain.throw_part(bumper,velocity+Vector3(5*side,2,6),Vector3(-3,4,2),5.)
        for plume in wake.plumes:
            plume.position=position
            plume.emitting=true
    audio.rev.volume_db-=dt*6.
    audio.load.volume_db-=dt*9.
    if clock>=5.2:
        phase=Phase.TUNNEL
        clock=0.
        stop_audio()
        camera.cull_mask=0
        tunnel.show()
        tunnel.setup()

func finish() -> void:
    if phase==Phase.DONE:return
    phase=Phase.DONE
    finished.emit()
    queue_free()
