# Copy into an isolated test project with the real fleet.gd and the four economy models.
extends SceneTree

const Fleet = preload("res://game/fleet.gd")
var fleet = Fleet.new()
var installed := true

func count_installed(_name):
    return int(installed)

func _installed_index(_name, i):
    return i if installed else -1

func _initialize():
    fleet.paint = 2
    for id in [1, 6, 7]:
        assert(id in Fleet.TIERS[0])
        for status in [true, false]:
            installed = status
            var car = Fleet.build(id, self)
            root.add_child(car)
            for part in ["Doors", "Wheel_FL", "Wheel_RL", "Wheel_FR", "Wheel_RR"]:
                assert(car.find_child(part, true, false).visible == status)
            for part in ["Body", "Doors"]:
                var node = car.find_child(part, true, false)
                var found := false
                for i in node.mesh.get_surface_count():
                    var mat = node.get_surface_override_material(i)
                    if mat and mat.albedo_color.is_equal_approx(Color(Fleet.PAINT[2])):
                        found = true
                assert(found)
            for wheel in Fleet.WHEELS:
                var pivot = car.find_child(wheel, true, false)
                var bounds = pivot.get_aabb()
                assert(absf(bounds.get_center().y) < .001)
                assert(absf(bounds.get_center().z) < .001)
                assert(absf(bounds.position.y + pivot.position.y) < .002)
                assert(signf(pivot.position.x) == (-1.0 if wheel.ends_with("L") else 1.0))
                assert(signf(pivot.position.z) == (-1.0 if wheel.begins_with("Wheel_F") else 1.0))
                var before = pivot.position
                pivot.rotation = Vector3(1.0, .35, 0)
                assert(pivot.position == before)
            print("PASS ", Fleet.IDS[id], " fitted=", status)
            car.free()
    quit()
