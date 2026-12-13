extends RefCounted
const IDS = ["classic","nine","fourteen","niva","priora","e34","sedan","hatchback","convertible","crossover","offroad","sportcoupe"]
const NAMES = ["ВАЗ-2101","ВАЗ-2109","ВАЗ-2114","Нива","Приора","BMW E34","Седан","Хэтчбек","Кабриолет","Кроссовер","Внедорожник","Спорткупе"]
const TIERS = [[0,1,6,7],[2,3,4,9],[5,8,10,11]]
const PRICES = [250,1200,3200]
const VALUES = [0,400,1250,1800,2100,5100,550,300,4150,2000,4500,5300]
const POWER = [1.,1.05,1.08,.94,1.12,1.24,1.04,1.02,1.15,1.06,.98,1.3]
const MASS = [1150,990,1000,1280,1090,1580,1250,1000,1300,1550,1900,1250]
const WHEELS = ["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"]
var model := 0
var counts := {}
var credited := false
var previous := -1
var tune := false
var wheels := []

func snapshot() -> Dictionary:
    return {"model":model,"counts":counts.duplicate(),"credited":credited,"previous":previous,"tune":tune}

func restore(data: Dictionary) -> void:
    model = clampi(int(data.get("model",0)),0,IDS.size()-1)
    counts = data.get("counts",{}).duplicate()
    credited = data.get("credited",false)
    previous = int(data.get("previous",-1))
    tune = data.get("tune",false)

func choose(id: int, used: bool) -> void:
    previous = model
    model = id
    credited = used
    tune = false

func draw(tier: int) -> void:
    var pool: Array = TIERS[tier].duplicate()
    if previous==model:pool.erase(model)
    choose(pool.pick_random(),false)

func award(story) -> void:
    if credited or story.installed_total()!=story.total_slots():return
    credited = true
    if not counts.has(IDS[model]):
        story.reputation += 100
        if counts.size()+1==IDS.size():story.player.vossens += 50
    counts[IDS[model]] = int(counts.get(IDS[model],0))+1

static func build(id: int,story=null) -> Node3D:
    var car := (load("res://world/assets/fleet/"+IDS[id]+".glb") as PackedScene).instantiate() as Node3D
    if story:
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
    chassis.get_node("SalvageSedan").visible = model==0
    if model==0:return
    var car := build(model,story)
    car.name = "FleetCar"
    chassis.add_child(car)
    for key in WHEELS:wheels.append(car.find_child(key,true,false))

static func preview(parent: Control,id: int,story=null) -> void:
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
    vp.add_child(build(id,story))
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
