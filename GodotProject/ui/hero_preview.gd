extends SubViewportContainer
var model: Node3D
var viewport: SubViewport
func setup(hero: Node3D) -> void:
    custom_minimum_size=Vector2(0,300)
    stretch=true
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    viewport=SubViewport.new()
    viewport.size=Vector2i(420,360)
    viewport.own_world_3d=true
    viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
    viewport.gui_disable_input=true
    add_child(viewport)
    var stage:=Node3D.new()
    viewport.add_child(stage)
    var env:=WorldEnvironment.new()
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR
    e.background_color=Color("#26383d")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("#dce8f0")
    e.ambient_light_energy=.8
    env.environment=e
    stage.add_child(env)
    var key:=DirectionalLight3D.new()
    key.rotation_degrees=Vector3(-25,155,0)
    key.light_energy=1.35
    stage.add_child(key)
    var fill:=DirectionalLight3D.new()
    fill.rotation_degrees=Vector3(-35,-30,0)
    fill.light_color=Color("#eac477")
    fill.light_energy=.45
    stage.add_child(fill)
    model=hero.duplicate() as Node3D
    stage.add_child(model)
    model.position=Vector3.ZERO
    model.rotation=Vector3.ZERO
    for limb in model.find_children("*","Node3D",true,false):
        if String(limb.name).begins_with("Hip") or String(limb.name).begins_with("Knee") or String(limb.name).begins_with("Arm"):
            limb.rotation.x=0
    var camera:=Camera3D.new()
    stage.add_child(camera)
    camera.position=Vector3(0,1.15,-3.6)
    camera.look_at(Vector3(0,.92,0),Vector3.UP)
    camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    camera.size=1.98
    camera.current=true
func apply(outfit: int,hair: int) -> void:
    if not is_instance_valid(model):return
    var clothes:=StandardMaterial3D.new()
    clothes.albedo_color=Color(["#657158","#475b83","#985746","#45474d"][posmod(outfit,4)])
    clothes.roughness=.88
    var hair_mat:=StandardMaterial3D.new()
    hair_mat.albedo_color=Color(["#49382c","#242424","#ad835a","#8a4c34"][posmod(hair,4)])
    for item in model.find_children("*","MeshInstance3D",true,false):
        var mesh:=item as MeshInstance3D
        if String(mesh.name) in ["Hoodie","Shoulders","Sleeve"]:mesh.material_override=clothes
        elif String(mesh.name)=="Hair":mesh.material_override=hair_mat
