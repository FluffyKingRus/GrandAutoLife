extends Node3D
func _ready() -> void:
    var buildings := "--buildings" in OS.get_cmdline_user_args()
    var ids: Array = ["auto_service","tire_shop"] if buildings else ["sedan","hatchback","convertible","crossover","offroad","sportcoupe"]
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(70,50)
    ground.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#c5c6bf")
    ground.material_override = mat
    add_child(ground)
    for i in range(ids.size()):
        var id: String = ids[i]
        var pack := load("res://world/assets/"+id+".glb") as PackedScene
        if pack == null:
            push_error("Missing "+id)
            continue
        var item := pack.instantiate() as Node3D
        add_child(item)
        item.position = Vector3((i-.5)*15,.01,0) if buildings else Vector3((i%3-1)*6.5,.01,(i/3-0.5)*7.0)
        var label := Label3D.new()
        label.text = id
        label.font_size = 44
        label.pixel_size = .012 if not buildings else .022
        label.outline_size = 8
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.position = item.position + Vector3(0,5.6 if buildings else 2.1,0)
        add_child(label)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 23 if buildings else 14.5
    add_child(camera)
    camera.position = Vector3(13,17,-32) if buildings else Vector3(9,15,-26)
    camera.look_at(Vector3(0,1.3,0))
    camera.current = true
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-55,-125,0)
    light.light_energy = 1.0
    light.shadow_enabled = true
    add_child(light)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#c5c6bf")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#fff3e1")
    env.ambient_light_energy = .62
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
