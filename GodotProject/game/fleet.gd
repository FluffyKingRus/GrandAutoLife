extends RefCounted
# Keep historical keys and indices in save data, including fourteen and crossover.
const IDS = ["classic","nine","fourteen","niva","priora","e34","sedan","hatchback","convertible","crossover","offroad","sportcoupe"]
const NAMES = ["ВАЗ-2101","ВАЗ-2109","Mazda 6","Нива","Приора","BMW E34","Седан","Хэтчбек","Кабриолет","Land Cruiser 80","Внедорожник","Спорткупе"]
const TIERS = [[0,1,6,7],[4,3,2,9],[5,8,10,11]]
const PRICES = [250,1200,3200]
const VALUES = [0,400,1250,1800,2100,5100,550,300,4150,2000,4500,5300]
const POWER = [1.,1.05,1.08,.94,1.12,1.24,1.04,1.02,1.15,1.06,.98,1.3]
const MASS = [1150,990,1000,1280,1090,1580,1250,1000,1300,1550,1900,1250]
const CLASSIC_HUBS = [Vector3(-.69,.304,-1.255),Vector3(.69,.304,-1.255),Vector3(-.69,.304,1.169),Vector3(.69,.304,1.169)]
const WHEELS = ["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"]
const PAINT = ["","af343c","4794af","e7a847","537861","573c78","e3e3db","263040"]
var paint := 0
var model := 0
var counts := {}
var credited := false
var last_shell := 0
var tune := false
var wheels := []

func snapshot() -> Dictionary:
    return {"paint":paint,"model":model,"counts":counts.duplicate(),"credited":credited,"last_shell":last_shell,"tune":tune}

func restore(data: Dictionary) -> void:
    paint = clampi(int(data.get("paint",0)),0,PAINT.size()-1)
    model = clampi(int(data.get("model",0)),0,IDS.size()-1)
    counts = data.get("counts",{}).duplicate()
    credited = data.get("credited",false)
    last_shell = clampi(int(data.get("last_shell",model)),0,IDS.size()-1)
    tune = data.get("tune",false)

func choose(id: int, used: bool) -> void:
    if not used:last_shell = id
    model = id
    paint = randi_range(1,PAINT.size()-1)
    credited = used
    tune = false

func built(tier: int) -> int:
    var total:=0
    for id in TIERS[tier]:total+=int(counts.get(IDS[id],0))
    return total

func unlocked(tier: int) -> bool:
    return tier==0 or built(tier-1)>=10

func shell_pool(tier: int) -> Array:
    var pool: Array = TIERS[tier].duplicate()
    pool.erase(last_shell)
    # First four completed budget builds cover all four distinct models.
    # Reuse persisted collection counts; old saves keep all their existing progress.
    if tier==0:
        var unseen: Array=pool.filter(func(id):return not counts.has(IDS[id]))
        if not unseen.is_empty():return unseen
    return pool

func draw(tier: int) -> void:
    choose(shell_pool(tier).pick_random(),false)

func award(story) -> void:
    if credited or not story.trade.sellable(story):return
    credited = true
    if not counts.has(IDS[model]):
        story.reputation += 100
        if counts.size()+1==IDS.size():story.player.vossens += 50
    counts[IDS[model]] = int(counts.get(IDS[model],0))+1

static func build(id: int,story=null) -> Node3D:
    if id==0:
        var classic:=preload("res://locations/scrapyard/salvage_sedan.glb").instantiate() as Node3D
        var template:=classic.get_node("WheelTemplate") as MeshInstance3D
        template.hide()
        for i in 4:
            var pivot:=Node3D.new()
            pivot.name=WHEELS[i]
            classic.add_child(pivot)
            pivot.position=CLASSIC_HUBS[i]
            var tyre:=MeshInstance3D.new()
            pivot.add_child(tyre)
            tyre.mesh=template.mesh
            if i%2:tyre.rotation.y=PI
        return classic
    var car := (load("res://world/assets/fleet/"+IDS[id]+".glb") as PackedScene).instantiate() as Node3D
    if story:
        if story.fleet.paint>0:
            for node: MeshInstance3D in car.find_children("*","MeshInstance3D",true,false):
                for i in node.mesh.get_surface_count():
                    var mat := node.mesh.surface_get_material(i) as StandardMaterial3D
                    if mat and mat.resource_name.begins_with("Paint"):
                        var coat := mat.duplicate() as StandardMaterial3D
                        coat.albedo_color=Color(PAINT[story.fleet.paint])
                        node.set_surface_override_material(i,coat)
        car.find_child("Doors",true,false).visible = story.count_installed("doors")>0
        for i in 4:car.find_child(WHEELS[i],true,false).visible = story._installed_index("wheel",i)>=0
    return car

func refresh(story) -> void:
    var chassis = story.chassis
    var old = chassis.get_node_or_null("FleetCar")
    if old:
        chassis.remove_child(old)
        old.queue_free()
    wheels.clear()
    for part in chassis.get_node("SalvageSedan").find_children("*","MeshInstance3D",true,false):
        for i in part.mesh.get_surface_count():
            var mat=part.mesh.surface_get_material(i)
            if not mat.resource_name.begins_with("Paint"):continue
            if model!=0 or paint==0:
                if part.get_surface_override_material(i):part.set_surface_override_material(i,null)
                continue
            var coat=mat.duplicate()
            coat.albedo_color=Color(PAINT[paint])
            part.set_surface_override_material(i,coat)
    chassis.get_node("SalvageSedan").visible = model==0
    if model==0:return
    var car := build(model,story)
    car.name = "FleetCar"
    chassis.add_child(car)
    for key in WHEELS:wheels.append(car.find_child(key,true,false))

static func preview(parent: Control,id: int,story=null,spin:=false,preview_color:=0) -> void:
    var holder := SubViewportContainer.new()
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    holder.size = Vector2(560,260)
    parent.add_child(holder)
    var vp := SubViewport.new()
    vp.size = Vector2i(560,260)
    vp.own_world_3d = true
    vp.transparent_bg = true
    vp.render_target_update_mode = SubViewport.UPDATE_ONCE
    holder.add_child(vp)
    var vehicle: Node3D
    if id==0:
        vehicle=Node3D.new()
        vehicle.add_child(story.chassis.get_node("SalvageSedan").duplicate())
        vehicle.add_child(story.component_root.duplicate())
    else:vehicle=build(id,story)
    if preview_color>0:
        for part:MeshInstance3D in vehicle.find_children("*","MeshInstance3D",true,false):
            if not part.mesh:continue
            for i in part.mesh.get_surface_count():
                var mat=part.mesh.surface_get_material(i)
                if mat and mat.resource_name.begins_with("Paint"):
                    var coat=mat.duplicate()
                    coat.albedo_color=Color(PAINT[preview_color])
                    part.set_surface_override_material(i,coat)
    vp.add_child(vehicle)
    if spin:
        vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
        var tween := vehicle.create_tween()
        tween.tween_property(vehicle,"rotation:y",TAU,3.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        tween.tween_callback(vp.set.bind("render_target_update_mode",SubViewport.UPDATE_ONCE))
    var camera := Camera3D.new()
    vp.add_child(camera)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 2.45
    camera.position = Vector3(6,2.4,-3)
    camera.look_at_from_position(Vector3(6,2.4,-3),Vector3(0,.82,0))
    var light := DirectionalLight3D.new()
    vp.add_child(light)
    light.rotation_degrees = Vector3(-46,125,0)
    light.light_energy = 1.5
    var env := Environment.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color.WHITE
    env.ambient_light_energy = .64
    camera.environment = env
