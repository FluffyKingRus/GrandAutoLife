extends StaticBody3D
## Original Blender-authored mesh, with separate wheel pivots.
const RADII := {"sedan":.30,"hatchback":.30,"convertible":.30,"crossover":.33,"offroad":.35,"sportcoupe":.30}
var wheels: Array[Node3D] = []
var used_reference := false
var asset_id := ""
var radius := .30
func road_velocity() -> Vector3:
    return constant_linear_velocity

func make(id: String) -> bool:
    var resource := load("res://world/assets/"+id+".glb") as PackedScene
    if resource == null:
        return false
    var body := resource.instantiate() as Node3D
    add_child(body)
    collision_layer = 16
    collision_mask = 0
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
