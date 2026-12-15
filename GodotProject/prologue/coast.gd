extends Node3D

const LIP := 410.
const SEA := 54.
const ROAD := preload("res://prologue/ground.gdshader")
const WATER := preload("res://prologue/water.gdshader")
const SKY := preload("res://prologue/sky.gdshader")
var rng := RandomNumberGenerator.new()
var batches := {}
var props: Array[Node3D] = []
var natural := {}
var assembling:Dictionary = {}
var batch_nodes := {}
var debris: Array[Dictionary] = []
var birds: Array[Node3D] = []
var flock_time := -1.
var materials := {}
var meshes := {}
var grass := shader(preload("res://prologue/grass.gdshader"))
var last_cut := Vector3.ZERO

static func offshore(x:float,z:float) -> float:
    return x-SEA-6.*sin(z*.026)

static func height(x:float,z:float) -> float:
    var shore := offshore(x,z)
    var d := -z
    var hill := smoothstep(13.,83.,-x)
    var roll := sin(x*.132+z*.051)*.34+sin(z*.128)*.19+sin(x*.057-z*.03)*.74
    var field := 2.45+roll*smoothstep(2.,21.,absf(x))+.38*sin(z*.06)
    field += hill*(10.+5.*sin(z*.06)+3.*cos(x*.14+z*.033))
    var rise := clampf(d-284.,0.,126.)
    var ridge := rise*rise*.00138+maxf(0.,rise-111.)*.15
    # Keep the landing slope above the sea even after the last rebound.
    var downhill:=maxf(d-LIP,0.)
    ridge -= minf(downhill*.64,22.9)
    ridge += 1.65*sin(downhill*.27)*smoothstep(5.,29.,downhill)*(1.-smoothstep(42.,66.,downhill))
    field += ridge*(1.-smoothstep(7.,58.,absf(x)))
    for bump in [83.,221.]:
        var t := clampf((d-bump)/11.,-1.,1.)
        field += .64*pow(1.-t*t,2.)*(1.-smoothstep(4.,14.,absf(x)))
    var sand := -shore*.079+.09*sin(z*.32+x*.57)*smoothstep(2.,18.,-shore)
    return lerpf(field,sand,smoothstep(-32.,-11.,shore))

static func at(x:float,z:float) -> Vector3:
    return Vector3(x,height(x,z),z)

func environment() -> Environment:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.radiance_size = Sky.RADIANCE_SIZE_128
    env.sky.sky_material = shader(SKY)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#d6e5ff")
    env.ambient_light_energy = .47
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.fog_enabled = true
    env.fog_light_color = Color("#ffdfbc")
    env.fog_density = .00135
    env.fog_sky_affect = 0.
    var light := DirectionalLight3D.new()
    add_child(light)
    light.look_at(Vector3(-.89,-.59,.23))
    light.light_color = Color("#ffdfa6")
    light.light_energy = .73
    light.shadow_enabled = true
    light.directional_shadow_max_distance = 85.
    light.shadow_bias = .065
    light.shadow_normal_bias = .94
    light.shadow_blur = 1.25
    return env

func shader(source:Shader) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = source
    return mat

func _ready() -> void:
    rng.seed = 734
    terrain()
    vegetation()
    farm()
    for key in batches:
        var data:Dictionary=batches[key]
        var node := MultiMeshInstance3D.new()
        node.multimesh = MultiMesh.new()
        var multi := node.multimesh
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = data.mesh
        batch_nodes[key] = multi
        if key.begins_with("twig") or key.begins_with("branch"):
            node.visibility_range_end = 118.
        if key.begins_with("branch"):
            node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if key.begins_with("flower"):
            node.visibility_range_end = 54.
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if multi.mesh is ArrayMesh:
            node.visibility_range_end = 72.
            node.visibility_range_end_margin = 6.
        multi.instance_count = data.transforms.size()
        for i in multi.instance_count:
            multi.set_instance_transform(i,data.transforms[i])
        add_child(node)
    batches.clear()

func terrain() -> void:
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var indices := PackedInt32Array()
    var columns := 121
    # Lower the headland into the sea beyond the playable area.
    for j in 412:
        var z := 170.-j*2.
        for i in columns:
            var x := -144.+i*2.
            var edge:=maxf(smoothstep(113.,144.,-x),maxf(smoothstep(117.,170.,z),smoothstep(518.,626.,-z)))
            vertices.append(at(x,z)-Vector3.UP*edge*36.)
            normals.append(Vector3(height(x-1,z)-height(x+1,z),2,height(x,z-1)-height(x,z+1)).normalized())
            if i>0 and j>0:
                var k := j*columns+i
                indices.append_array([k-columns-1,k,k-columns,k,k-columns-1,k-1])
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var land := MeshInstance3D.new()
    land.mesh = mesh
    land.material_override = shader(ROAD)
    add_child(land)
    var sea := MeshInstance3D.new()
    var water := PlaneMesh.new()
    water.size = Vector2(2100,2100)
    water.subdivide_width = 140
    water.subdivide_depth = 250
    sea.position = Vector3(0,0,-200)
    sea.mesh = water
    sea.material_override = shader(WATER)
    sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sea)

func material(color:String) -> StandardMaterial3D:
    if not materials.has(color):
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(color)
        m.roughness = .89
        materials[color] = m
    return materials[color]

func shape(kind:String, color:String) -> PrimitiveMesh:
    var key:=kind+color
    if meshes.has(key):return meshes[key]
    var mesh:PrimitiveMesh
    match kind:
        "leaf","rock","twig","flower":
            mesh = SphereMesh.new()
            mesh.radial_segments = 8
            mesh.rings = 4
        "log","hay","branch":
            mesh = CylinderMesh.new()
            mesh.height = 1
            mesh.radial_segments = 20 if kind=="hay" else 8
        _:
            mesh = BoxMesh.new()
    mesh.material = material(color)
    meshes[key]=mesh
    return mesh

func scatter(kind:String, color:String, point:Vector3, scale3:Vector3, rot:=Vector3.ZERO) -> void:
    var key := kind+color+str(floori(point.z/55.))+"_"+str(floori(point.x/55.))
    if not batches.has(key):
        batches[key] = {"mesh":shape(kind,color),"transforms":[]}
    if not assembling.is_empty():
        assembling.pieces.append([key,batches[key].transforms.size()])
    batches[key].transforms.append(Transform3D(Basis.from_euler(rot).scaled_local(scale3),point))

func horizon() -> void:
    # Distant headlands are layered rings, open towards the sea.
    for layer in 3:
        var mesh := SurfaceTool.new()
        mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
        var previous := Vector3.ZERO
        var previous_low := Vector3.ZERO
        for i in 201:
            var azimuth := -3.72+i*.022
            var radius := 548.+layer*63.+19.*sin(azimuth*8.+layer)
            var top := 30.+layer*19.+13.*sin(azimuth*13.+layer)+8.*sin(azimuth*26.)+rng.randf_range(-4,4)
            top *= smoothstep(0.,18.,i)*(1.-smoothstep(180.,200.,i))
            var dir:=Vector3(sin(azimuth),0.,cos(azimuth))
            var point:=dir*radius+Vector3(0,top,-218.)
            var low:=point-dir*47.-Vector3.UP*(top+8.)
            if i>0:
                for v in [previous,point,low,low,previous_low,previous]:
                    mesh.add_vertex(v)
            previous=point
            previous_low=low
        mesh.generate_normals()
        var node:=MeshInstance3D.new()
        node.mesh=mesh.commit()
        var mat:=material(["#53634c","#697779","#969689"][layer])
        mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        node.material_override=mat
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)

func grass_mesh() -> ArrayMesh:
    var blades := SurfaceTool.new()
    blades.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 14:
        var dir := Vector3(cos(i*2.4),0,sin(i*2.4))
        var base := dir*float(i%5)*.11
        var span := dir.cross(Vector3.UP)*.053
        var tip := base+dir*.41+Vector3.UP*(.74+.08*(i%4))
        blades.add_vertex(base-span)
        blades.add_vertex(base+span)
        blades.add_vertex(tip)
    blades.generate_normals()
    return blades.commit()

func register_natural(p:Vector3, kind:String) -> void:
    var cell := Vector2i(floori(p.x/10.),floori(p.z/10.))
    if not natural.has(cell):natural[cell]=[]
    assembling = {"base":p,"kind":kind,"pieces":[]}
    natural[cell].append(assembling)

func hit_natural(center:Vector3,velocity:Vector3) -> String:
    var cell := Vector2i(floori(center.x/10.),floori(center.z/10.))
    for x in range(-1,2):
        for z in range(-1,2):
            var group:Array=natural.get(cell+Vector2i(x,z),[])
            for obj in group:
                var rock:bool=obj.kind=="rock"
                var offset:Vector3=center-obj.base
                if Vector2(offset.x,offset.z).length()>(1.95 if rock else 1.1):continue
                group.erase(obj)
                var fallen:=Node3D.new()
                add_child(fallen)
                fallen.position=obj.base
                for ref in obj.pieces:
                    var multi:MultiMesh=batch_nodes[ref[0]]
                    var tr:=multi.get_instance_transform(ref[1])
                    multi.set_instance_transform(ref[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),tr.origin))
                    if not rock:
                        var piece_mesh:=MeshInstance3D.new()
                        piece_mesh.mesh=multi.mesh
                        fallen.add_child(piece_mesh)
                        piece_mesh.global_transform=tr
                if rock:
                    for i in 7:
                        var chunk:=MeshInstance3D.new()
                        chunk.mesh=shape("rock","#938171")
                        add_child(chunk)
                        chunk.position=obj.base+Vector3.UP*.38
                        chunk.scale=Vector3.ONE*rng.randf_range(.27,.96)
                        throw_part(chunk,velocity*.27+Vector3(rng.randf_range(-4,4),rng.randf_range(3,8),rng.randf_range(-4,4)),Vector3(4,2,3),3.)
                    fallen.queue_free()
                    return "rock"
                var axis:=Vector3.UP.cross(velocity).normalized()
                if axis.is_zero_approx():axis=Vector3.RIGHT
                var tween:=fallen.create_tween()
                tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
                tween.tween_property(fallen,"quaternion",Quaternion(axis,PI*.48),.82)
                tween.tween_interval(4.)
                tween.tween_property(fallen,"position:y",fallen.position.y-4.,1.4)
                tween.tween_callback(fallen.queue_free)
                return "wood"
    return ""

func vegetation() -> void:
    var tuft := grass_mesh()
    tuft.surface_set_material(0,grass)
    for i in 20600:
        var x := rng.randf_range(-54,49)
        var z := rng.randf_range(-457,90)
        if absf(x)<3.1 or (x>0 and absf(z+123+x*1.03)<3.):continue
        var shore := offshore(x,z)
        if shore > -6 or (shore > -19 and absf(shore+11.+sin(z*.2)*2.)>1.3):continue
        var p := at(x,z)
        var tall := rng.randf_range(.15,.55) if absf(x)>5 else rng.randf_range(.1,.32)
        if shore > -16:tall*=1.6
        var key := "grass"+str(floori(z/24.))+"_"+str(floori(x/24.))
        if not batches.has(key):batches[key]={"mesh":tuft,"transforms":[]}
        var basis3 := Basis(Vector3.UP,i).scaled_local(Vector3(.75,tall,.75))
        batches[key].transforms.append(Transform3D(basis3,p-Vector3.UP*.04))
        if i%11==0 and shore< -26.:
            scatter("flower","#fff7d3",p+Vector3(.12,tall*.78,.08),Vector3(.115,.065,.11))
    for i in 335:
        var x := rng.randf_range(-130.,-34.)
        var z := rng.randf_range(-505.,99.)
        if i%4==0:x=rng.randf_range(12.,29.)
        if absf(z+123+x*1.03)<6:continue
        var p := at(x,z)
        register_natural(p,"tree")
        var h := rng.randf_range(4.,10.)
        scatter("log","#61432e",p+Vector3.UP*h*.29,Vector3(.32,h*.79,.32))
        for j in 6:
            var a := j*2.39
            var crown := Vector3(cos(a)*.19,.57+j*.053,sin(a)*.19)*h
            var tint:String = ["#485d24","#7a812e","#909339","#989531"][(i+j)%4]
            scatter("leaf",tint,p+crown,Vector3(.41,.36,.41)*h,Vector3(.1,a,.14))
            var branch := p+Vector3.UP*h*.36
            var end := p+crown
            scatter("branch","#705033",(branch+end)*.5,Vector3(.12,end.distance_to(branch),.12),Vector3(.5*sin(a),0,-.5*cos(a)))
            for k in 3:
                var leaf := Vector3(cos(k*2.+a),.32,sin(k*2.+a))*h*.158
                scatter("twig",tint,end+leaf,Vector3(.26,.26,.23)*h,Vector3(k,a,.36))
    assembling={}
    horizon()
    for i in 360:
        var p := at(rng.randf_range(-135,-27),rng.randf_range(-500,100))
        register_natural(p,"rock")
        scatter("rock","#938171",p,Vector3(3.2,2.4,2.8)*rng.randf_range(.2,2.2),Vector3(.1,i,.23))
    assembling={}
    for i in 11:
        var gull := Node3D.new()
        add_child(gull)
        gull.position = at(rng.randf_range(34,49),rng.randf_range(-180,-154))+Vector3.UP*.15
        for side in [-1,1]:
            piece(gull,"box","#fff8e4",Vector3(.18*side,0,0),Vector3(.38,.045,.155),Vector3(0,.3*side,.35*side))
        birds.append(gull)

func piece(parent:Node3D,kind:String,color:String,p:Vector3,dims:Vector3,rot:=Vector3.ZERO) -> void:
    var node := MeshInstance3D.new()
    node.mesh = shape(kind,color)
    node.position = p
    node.rotation = rot
    node.scale = dims
    if kind=="hay" and dims.y<.05:
        node.visibility_range_end=32.
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)

func prop(kind:String,p:Vector3) -> Node3D:
    var obj := Node3D.new()
    obj.position = p
    obj.set_meta("kind",kind)
    add_child(obj)
    props.append(obj)
    return obj

func farm() -> void:
    for i in 57:
        var x := rng.randf_range(6.,22.) if i%2 else rng.randf_range(-32.,-6.)
        var z := rng.randf_range(-302.,59.)
        if x>0 and absf(z+123+x*1.03)<6:continue
        var roll := prop("hay",at(x,z)+Vector3.UP*.86)
        roll.rotation = Vector3(PI/2,rng.randf_range(-1.,1.),0)
        piece(roll,"hay","#d6a64c",Vector3.ZERO,Vector3(1.8,1.52,1.8))
        for ring in [-.48,.48]:
            piece(roll,"hay","#98612e",Vector3.UP*ring,Vector3(1.82,.046,1.82))
        for side in [-1,1]:
            for n in 8:
                var d := 1.65-.205*n
                piece(roll,"hay","#dbad54" if n%2 else "#ce9f45",Vector3.UP*side*(.766+n*.005),Vector3(d,.009,d))
    for i in 90:
        var z := 34.-i*4.
        if i%18>12:continue
        var fence := prop("wood",at(-5.4,z))
        piece(fence,"box","#765034",Vector3(0,.6,-1.96),Vector3(.16,1.6,.16))
        for h in [.49,1.03]:
            piece(fence,"box","#aa794e",Vector3(.09,h,0),Vector3(.084,.153,4.))
    var last:Vector3
    for i in 17:
        var p := at(-8.,21.-i*27.)
        var pole := prop("wood",p)
        piece(pole,"log","#654531",Vector3.UP*3.5,Vector3(.23,7.3,.23))
        piece(pole,"box","#48332b",Vector3.UP*6.79,Vector3(2.2,.135,.14))
        for s in [-1,1]:
            var top := p+Vector3(s*.95,6.98,0)
            piece(pole,"log","#81776c",top-p,Vector3(.15,.32,.15))
            if i==0:continue
            var prev := last+top-p
            var a := prev
            for j in range(1,9):
                var b := prev.lerp(top,j/8.)-Vector3.UP*.62*sin(j*PI/8.)
                var cable := MeshInstance3D.new()
                cable.mesh = shape("box","#332621")
                pole.add_child(cable)
                cable.position = (a+b)*.5-p
                cable.look_at(b)
                cable.scale = Vector3(.026,.026,a.distance_to(b))
                a=b
        last=p
    var tower := at(-19,-410)
    for x in [-1,1]:
        for z in [-1,1]:
            scatter("log","#614537",tower+Vector3(x*2.,7.,z*2.),Vector3(.36,15,.36),Vector3(-z*.08,0,x*.08))
            for h in [3.,8.,13.]:
                scatter("box","#705449",tower+Vector3(x*2.,h,0),Vector3(.18,.18,4.8))
                scatter("box","#705449",tower+Vector3(0,h,z*2.),Vector3(4.8,.18,.18))
    scatter("hay","#9b5133",tower+Vector3.UP*16.5,Vector3(7,6,7))
    scatter("hay","#50423d",tower+Vector3.UP*19.6,Vector3(7.5,.4,7.5))
    for h in [14.,16.,18.]:
        scatter("hay","#472f24",tower+Vector3.UP*h,Vector3(7.09,.18,7.09))

func throw_part(obj:Node3D, motion:Vector3, spin:Vector3, life:float) -> void:
    debris.append({"node":obj,"v":motion,"spin":spin,"life":life})

func collide(center:Vector3, velocity:Vector3) -> String:
    if velocity.length_squared()<1.:return ""
    for obj in props:
        if absf(obj.position.z-center.z)>4.:continue
        var local := obj.to_local(center)
        var hay:bool = obj.get_meta("kind")=="hay"
        var hit := local.length()<1.94 if hay else absf(local.x)<1.02 and absf(local.z)<2.78
        if not hit:continue
        props.erase(obj)
        if hay:
            throw_part(obj,velocity*.64+Vector3.UP*2.,Vector3(-velocity.z,0,velocity.x)*.5,6.)
        else:
            for part in obj.get_children():
                part.reparent(self)
                throw_part(part,velocity*rng.randf_range(.18,.52)+Vector3(rng.randf_range(-4,4),rng.randf_range(2,7),0),Vector3(4,3,2),4.)
            obj.queue_free()
        return "hay" if hay else "wood"
    return hit_natural(center,velocity)

func advance(dt:float, car:Vector3) -> bool:
    grass.set_shader_parameter("tire",car)
    if last_cut.distance_to(car)>1.65:
        grass.set_shader_parameter("previous_tire",last_cut)
        last_cut=car
    for item in debris:
        var obj:Node3D = item.node
        item.life -= dt
        if item.life<=0:
            obj.queue_free()
            debris.erase(item)
            continue
        item.v.y -= 14.*dt
        obj.position += item.v*dt
        obj.rotation += item.spin*dt
        var ground := height(obj.position.x,obj.position.z)+(.82 if obj.has_meta("kind") else .08)
        if obj.position.y < ground:
            obj.position.y=ground
            item.v.y = absf(item.v.y)*.28
            item.v *= exp(-dt*2.)
            item.spin *= exp(-dt*2.)
    var start := false
    if flock_time<0 and birds[0].position.distance_to(car)<29.:
        start=true
        flock_time=0.
    if flock_time>=0. and flock_time<15.:
        flock_time+=dt
        for i in birds.size():
            var bird := birds[i]
            bird.position += Vector3(5+i*.35,2.5+sin(float(i)),(i-5)*.8)*dt
            for wing in bird.get_children():
                wing.rotation.z=signf(wing.position.x)*sin(flock_time*13+i)*.62
    return start
