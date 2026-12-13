extends RefCounted
## Both the player and displaced traffic use the actual sea surface (layer 6).
const FALL := 1.15
const DELAY := 5.0
var active := false
var elapsed := 0.0
var origin: Vector3
var travel: Vector3
var sea_y: float

static func over_sea(body: CharacterBody3D, at: Vector3) -> bool:
    var query := PhysicsRayQueryParameters3D.create(at+Vector3.UP*2,at+Vector3.DOWN*12,32)
    return not body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func begin(body: CharacterBody3D, motion: Vector3) -> void:
    active = true
    elapsed = 0.0
    origin = body.global_position
    # Carry enough momentum to clear the sloping rock face below the lip.
    travel = motion * FALL
    travel.z = maxf(4.5,travel.z)
    sea_y = -7.15
    body.collision_layer = 0
    body.velocity = Vector3.ZERO

func tick(body: CharacterBody3D, delta: float, world: Node3D) -> bool:
    var before := elapsed
    elapsed += delta
    var t := minf(elapsed/FALL,1.0)
    body.global_position = origin + travel*t
    body.global_position.y = lerpf(origin.y,sea_y,t*t)
    if before < FALL and elapsed >= FALL:
        body.hide()
        var camera: Camera3D = world.get_node("MapCamera")
        if world.visible and camera.is_position_in_frustum(body.global_position):
            world.get_node("Story").sound_requested.emit("splash")
        _splash(world,body.global_position)
    return elapsed >= FALL+DELAY-0.00001

func _splash(world: Node3D, at: Vector3) -> void:
    var spray := CPUParticles3D.new()
    spray.amount = 65
    spray.lifetime = .95
    spray.one_shot = true
    spray.explosiveness = .94
    spray.direction = Vector3.UP
    spray.spread = 60
    spray.gravity = Vector3.DOWN*14
    spray.initial_velocity_min = 3.0
    spray.initial_velocity_max = 8.0
    spray.scale_amount_min = .35
    var drop := SphereMesh.new()
    drop.radius = .15
    drop.height = .42
    drop.radial_segments = 6
    drop.rings = 3
    var foam := StandardMaterial3D.new()
    foam.albedo_color = Color("#d6ffff")
    foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    drop.material = foam
    spray.mesh = drop
    spray.position = world.to_local(at)
    spray.finished.connect(spray.queue_free)
    world.add_child(spray)
    spray.emitting = true
