extends CharacterBody3D
## Original Blender-authored mesh, with separate wheel pivots.
const RADII := {"sedan":.30,"hatchback":.30,"convertible":.30,"crossover":.33,"offroad":.35,"sportcoupe":.30}
var wheels: Array[Node3D] = []
var used_reference := false
var asset_id := ""
var radius := .30
const MASSES := {"sedan":1250,"hatchback":1000,"convertible":1300,"crossover":1550,"offroad":1900,"sportcoupe":1250}
var mass_kg := 1250.0
const Water = preload("res://world/water_recovery.gd")
var water := Water.new()
var recovering := false
var coast_left := 0.0

func emergency_brake() -> void:
    if recovering or velocity.length_squared() < 1.0:return
    coast_left = .8
    recovering = true

func receive_impulse(impulse: Vector3) -> void:
    if water.active or impulse.is_zero_approx():return
    velocity += impulse/mass_kg
    coast_left = .8
    recovering = true

func _physics_process(delta: float) -> void:
    if water.active:
        if water.tick(self,delta,get_parent().get_parent()) and get_parent().return_to_road(self):
            water.active = false
            recovering = false
        return
    if coast_left <= 0.0:return
    coast_left = maxf(0.0,coast_left-delta)
    var motion := velocity*delta
    if motion.length_squared() > .00000001:
        var prior := position
        var hit := move_and_collide(motion)
        if hit:
            var obstacle := hit.get_collider()
            var normal := hit.get_normal()
            if obstacle and obstacle.has_method("resolve_vehicle_hit") and obstacle.driving:
                obstacle.resolve_vehicle_hit(self,-normal,obstacle.road_velocity())
            elif obstacle and obstacle.has_method("receive_impulse"):
                var impulse := contact_impulse(velocity-obstacle.road_velocity(),normal,mass_kg,obstacle.mass_kg)
                velocity += impulse/mass_kg
                obstacle.receive_impulse(-impulse)
            else:
                velocity = velocity.slide(normal)
        roll((position-prior).dot(-global_basis.z))
        if Water.over_sea(self,global_position):
            water.begin(self,velocity)
            coast_left = 0.0
            return
    velocity = velocity.move_toward(Vector3.ZERO,delta*6.0)

static func contact_impulse(relative: Vector3, normal: Vector3, mass_a: float, mass_b: float) -> Vector3:
    normal.y = 0.0
    normal = normal.normalized()
    var closing := maxf(0.0,-relative.dot(normal))
    return normal * (1.12*closing / (1.0/mass_a + 1.0/mass_b))

func road_velocity() -> Vector3:
    return velocity

func make(id: String) -> bool:
    var resource := load("res://world/assets/"+id+".glb") as PackedScene
    if resource == null:
        return false
    var body := resource.instantiate() as Node3D
    add_child(body)
    collision_layer = 16
    collision_mask = 17
    mass_kg = float(MASSES[id])
    var solid := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.76,1.23,3.85)
    solid.shape = shape
    solid.position.y = .82
    add_child(solid)
    asset_id = id
    radius = float(RADII[id])
    for key in ["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"]:
        var pivot := body.find_child(key,true,false) as Node3D
        if pivot == null:
            return false
        wheels.append(pivot)
    return true
func roll(distance: float) -> void:
    for wheel in wheels:
        # Forward is -Z (Blender +Y). Negative X rotation rolls forward.
        # Limit the *visual* spoke step to below half the 5-spoke period to avoid aliasing backwards at low FPS.
        wheel.rotation.x = fposmod(wheel.rotation.x-clampf(distance/radius,-.48,.48),TAU)
