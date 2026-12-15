extends Node3D
const Coast = preload("res://prologue/coast.gd")
const SLOTS := 1800
var marks := MultiMesh.new()
var slot := 0
var previous := PackedVector3Array()
var plumes:Array[CPUParticles3D] = []
var spray:Array[CPUParticles3D] = []
var straw:CPUParticles3D

func _ready() -> void:
    var node := MultiMeshInstance3D.new()
    var segment := BoxMesh.new()
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = .95
    segment.material = mat
    marks.transform_format = MultiMesh.TRANSFORM_3D
    marks.use_colors = true
    marks.mesh = segment
    marks.instance_count = SLOTS
    marks.visible_instance_count = 0
    node.multimesh = marks
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    for side in [-1,1]:
        plumes.append(emitter(side,false))
        spray.append(emitter(side,true))
    straw = emitter(1,true)
    straw.one_shot = true
    straw.explosiveness = 1.
    straw.amount = 65
    straw.lifetime = 1.25
    straw.direction = Vector3.UP
    straw.spread = 85.
    straw.scale_amount_min = .12
    straw.scale_amount_max = .24
    var stalk := BoxMesh.new()
    stalk.size = Vector3(.1,1,.1)
    stalk.material = StandardMaterial3D.new()
    stalk.material.albedo_color = Color("#ffcf66")
    straw.mesh = stalk

func emitter(side:int,water:bool) -> CPUParticles3D:
    var mist := CPUParticles3D.new()
    mist.emitting = false
    mist.local_coords = false
    mist.amount = 86
    mist.lifetime = .56 if water else 1.62
    mist.direction = Vector3(.4*side,.29,.8)
    mist.initial_velocity_min = 1.
    mist.initial_velocity_max = 6.
    mist.gravity = Vector3.DOWN*10. if water else Vector3(.3,.34,0.)
    mist.spread = 37
    mist.scale_amount_min = .05 if water else .5
    mist.scale_amount_max = .46 if water else 2.4
    mist.scale_amount_curve = Curve.new()
    mist.scale_amount_curve.add_point(Vector2(0,.27))
    mist.scale_amount_curve.add_point(Vector2(1,1))
    mist.color_ramp = Gradient.new()
    var tint := Color("#ebffff") if water else Color("#ffdc99")
    mist.color_ramp.colors = PackedColorArray([Color(tint,.88 if water else .53),Color(tint,0)])
    var tex := GradientTexture2D.new()
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(.5,.5)
    tex.fill_to = Vector2(1.,.5)
    tex.gradient = Gradient.new()
    tex.gradient.colors = PackedColorArray([Color.WHITE,Color(1.,1.,1.,0.)])
    var m := StandardMaterial3D.new()
    m.albedo_texture = tex
    m.vertex_color_use_as_albedo = true
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    m.billboard_keep_scale = true
    mist.mesh = QuadMesh.new()
    mist.mesh.material = m
    mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mist)
    return mist

func trail(car:Node3D, speed:float, slip:float, contact:bool) -> void:
    var i := 0
    for axle in [1.33,-1.33]:
        for side in [-1.,1.]:
            var p := car.to_global(Vector3(side*.775,0,axle))
            p.y = Coast.height(p.x,p.z)+.018
            var shore := Coast.offshore(p.x,p.z)
            if i<2:
                var mist := plumes[i]
                var splash := spray[i]
                mist.position = p
                mist.direction = car.basis*Vector3(.34*side,.23,.7*signf(speed))
                mist.emitting = contact and shore< -3 and absf(speed)>3
                mist.scale_amount_max = clampf((absf(speed)+slip*2.)*.086,.54,3.8)
                mist.scale_amount_min = mist.scale_amount_max*.45
                splash.position = Vector3(p.x,.07,p.z)
                splash.emitting = contact and shore> -1 and absf(speed)>1.
                splash.direction = car.basis*Vector3(side*.7,.62,.65)
            if previous.size()<=i:previous.append(p)
            var last := previous[i]
            var delta := p-last
            var length := delta.length()
            if not contact or length>3. or shore>1.3:
                previous[i] = p
            elif length>.33:
                var direction := Basis.looking_at(delta)
                var color := Color("#ab7340") if shore> -25 else Color("#967334")
                if absf(p.x)<3.8:color=Color("#997045")
                marks.set_instance_transform(slot,Transform3D(direction.scaled_local(Vector3(.192,.018,length+.05)),(last+p)*.5))
                marks.set_instance_color(slot,color)
                slot = (slot+1)%SLOTS
                marks.visible_instance_count = mini(SLOTS,marks.visible_instance_count+1)
                previous[i] = p
            i+=1
