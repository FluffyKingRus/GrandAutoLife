extends Node3D
## Own lofted prototype body, glazing, wheels and lamps. In the local editor
## only, substitute a supplied reference mesh for the body.
var wheels: Array[Node3D] = []
var used_reference := false
var length_m := 4.1
var width_m := 1.76
func make(color: Color, reference_file: String, reference_mesh: Mesh = null) -> void:
    var shell := _material(color)
    var glass := _material(Color("#344d5d"))
    var tire := _material(Color("#25292b"))
    var rim := _material(Color("#a9adb0"))
    if reference_mesh != null:
        var model := MeshInstance3D.new()
        model.mesh = reference_mesh
        var b := reference_mesh.get_aabb()
        var factor := minf(4.1/maxf(.01,b.size.z),1.76/maxf(.01,b.size.x))
        length_m = b.size.z*factor
        width_m = b.size.x*factor
        model.scale = Vector3.ONE*factor
        var center := b.get_center()
        model.position = Vector3(-center.x*factor,.27-b.position.y*factor,-center.z*factor)
        model.material_override = shell
        add_child(model)
        used_reference = true
    elif not reference_file.is_empty() and ResourceLoader.exists(reference_file):
        var packed := load(reference_file) as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            var meshes := model.find_children("*","MeshInstance3D",true,false)
            if model is MeshInstance3D:
                meshes.append(model)
            if meshes.size() == 1:
                var m := meshes[0] as MeshInstance3D
                var b := m.get_aabb()
                var factor := minf(4.1/maxf(.01,b.size.z),1.76/maxf(.01,b.size.x))
                length_m = b.size.z*factor
                width_m = b.size.x*factor
                model.scale = Vector3.ONE*factor
                var center := b.get_center()
                model.position = Vector3(-center.x*factor,.27-b.position.y*factor,-center.z*factor)
                m.material_override = shell
                add_child(model)
                used_reference = true
            else:
                model.free()
    if not used_reference:
        _original_body(shell,glass)
    var wheel_z := length_m*.31
    var axle := minf(width_m*.43,.77)
    for x in [-axle,axle]:
        for z in [-wheel_z,wheel_z]:
            var pivot := Node3D.new()
            pivot.position = Vector3(x,.32,z)
            add_child(pivot)
            wheels.append(pivot)
            _cylinder(pivot,.32,.21,tire)
            _cylinder(pivot,.19,.225,rim)
func _material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = .68
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m
func _cylinder(parent: Node3D, radius: float, width: float, mat: Material) -> void:
    var c := CylinderMesh.new()
    c.top_radius = radius
    c.bottom_radius = radius
    c.height = width
    c.radial_segments = 12
    c.rings = 1
    var n := MeshInstance3D.new()
    n.mesh = c
    n.material_override = mat
    n.rotation_degrees.z = 90
    parent.add_child(n)
func _quad(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
    for p in [a,b,c,a,c,d]:
        st.add_vertex(p)
func _ring(z: float, half: float, top: float) -> Array[Vector3]:
    return [Vector3(-half*.78,.26,z),Vector3(half*.78,.26,z),Vector3(half,.45,z),Vector3(half,top-.10,z),Vector3(half*.86,top,z),Vector3(-half*.86,top,z),Vector3(-half,top-.10,z),Vector3(-half,.45,z)]
func _finish(st: SurfaceTool, mat: Material) -> void:
    st.generate_normals()
    var n := MeshInstance3D.new()
    n.mesh = st.commit()
    n.material_override = mat
    add_child(n)
func _original_body(shell: Material,glass: Material) -> void:
    var rings: Array = [_ring(-2.05,.72,.68),_ring(-1.72,.88,.84),_ring(-.72,.88,.88),_ring(.90,.88,.90),_ring(1.70,.86,.81),_ring(2.05,.73,.68)]
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(rings.size()-1):
        for j in range(8):
            var k := (j+1)%8
            _quad(st,rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][k])
    for j in range(1,7):
        for p in [rings[0][0],rings[0][j],rings[0][j+1],rings[-1][0],rings[-1][j+1],rings[-1][j]]:
            st.add_vertex(p)
    _finish(st,shell)
    var base := [Vector3(-.72,.87,-.92),Vector3(.72,.87,-.92),Vector3(.72,.89,1.05),Vector3(-.72,.89,1.05)]
    var top := [Vector3(-.57,1.45,-.35),Vector3(.57,1.45,-.35),Vector3(.57,1.45,.65),Vector3(-.57,1.45,.65)]
    var windows := SurfaceTool.new()
    windows.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(4):
        var j := (i+1)%4
        _quad(windows,base[i],top[i],top[j],base[j])
    _finish(windows,glass)
    var roof := SurfaceTool.new()
    roof.begin(Mesh.PRIMITIVE_TRIANGLES)
    _quad(roof,top[0],top[3],top[2],top[1])
    _finish(roof,shell)
    for x in [-.46,.46]:
        _lamp(Vector3(x,.56,-2.057),Color("#fff0b5"))
        _lamp(Vector3(x,.56,2.057),Color("#be3c31"))
func _lamp(at: Vector3,color: Color) -> void:
    var b := BoxMesh.new()
    b.size = Vector3(.35,.15,.035)
    var m := MeshInstance3D.new()
    m.mesh = b
    m.material_override = _material(color)
    m.position = at
    add_child(m)
func roll(distance: float) -> void:
    for wheel in wheels:
        wheel.rotation.x = fposmod(wheel.rotation.x-distance/.32,TAU)
