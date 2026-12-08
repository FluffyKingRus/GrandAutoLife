extends Node3D
## Original building models. No local archive is necessary or loaded.
var enabled := false # legacy reference-trial compatibility
var building_count := 0
func _ready() -> void:
    _building("auto_service",Vector3(-47,.02,-7),-35.0,Vector3(11.6,4.0,6.9))
    _building("tire_shop",Vector3(-65,.02,19),-55.0,Vector3(8.6,3.7,6.0))
    print("ORIGINAL_BUILDINGS_READY count=",building_count)
func _building(id: String, at: Vector3, yaw: float, dimensions: Vector3) -> void:
    var packed := load("res://world/assets/"+id+".glb") as PackedScene
    if packed == null:
        push_error("Missing building "+id)
        return
    var item := packed.instantiate() as Node3D
    item.name = id
    add_child(item)
    item.position = at
    item.rotation_degrees.y = yaw
    var collision := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = dimensions
    shape.shape = box
    shape.position.y = dimensions.y*.5
    collision.add_child(shape)
    item.add_child(collision)
    building_count += 1
