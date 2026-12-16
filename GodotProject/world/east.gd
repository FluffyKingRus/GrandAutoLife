extends Node3D
## Street-facing shop windows and cottage on the two empty eastern lots.
var materials := {}

func _box(site: Node3D, at: Vector3, size: Vector3, tint: String, id := "") -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    if not materials.has(tint):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(tint)
        if mat.albedo_color.a<1:mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        materials[tint] = mat
    node.material_override = materials[tint]
    if id!="":node.name = id
    site.add_child(node)
    node.position = at
    return node

func _solid(site: Node3D, center: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    site.add_child(body)
    body.position = center
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collision.shape = box
    body.add_child(collision)

func _ready() -> void:
    var lot := Node3D.new()
    lot.name = "Showroom"
    add_child(lot)
    lot.position = Vector3(53.66,0,2.52)
    lot.scale = Vector3(.84,.9,.88)
    var steel := "#243945"
    var stripe := "#ef9532"
    _paving()
    _box(lot,Vector3(0,.16,0),Vector3(12.0,.24,7),steel)
    _box(lot,Vector3(0,1.9,-3.3),Vector3(12.0,3.8,.3),"#426679")
    _box(lot,Vector3(0,3.95,0),Vector3(12.55,.42,7.25),steel,"ShowRoof")
    _box(lot,Vector3(0,4.2,0),Vector3(12.0,.12,7.3),stripe)
    _box(lot,Vector3(0,4.31,0),Vector3(12.3,.16,6.9),"#7e919d")
    _solid(lot,Vector3(0,2,0),Vector3(12.0,4,7))
    for x in [-5.92,-2.07,2.07,5.92]:
        _box(lot,Vector3(x,2,3.38),Vector3(.17,3.7,.17),steel)
    for x in [-5.92,5.92]:
        _box(lot,Vector3(x,2,0),Vector3(.08,3.55,6.7),"#61cdf443")
    for i in 3:
        var x := 4.1*(i-1)
        _box(lot,Vector3(x,1.98,3.39),Vector3(3.96,3.4,.06),"#80e4ff29")
        _box(lot,Vector3(x,.3,.7),Vector3(3.65,.13,5.25),"#e5e8dc")
        _box(lot,Vector3(x,3.59,3.53),Vector3(3.72,.085,.11),"#fff0c1")
        var model := load("res://world/assets/"+["sportcoupe","offroad","convertible"][i]+".glb") as PackedScene
        var car := model.instantiate() as Node3D
        lot.add_child(car)
        car.position = Vector3(x,.38,.77)
        car.rotation.y = PI+.29
        _box(lot,Vector3(x-1.3,.07,4.7),Vector3(.09,.02,2.1),"#fff0c1")
    var sign := Label3D.new()
    sign.text = "АВТОСАЛОН"
    sign.font_size = 82
    sign.pixel_size = .012
    sign.outline_size = 4
    lot.add_child(sign)
    sign.position = Vector3(0,4.43,3.96)
    _box(lot,Vector3(0,4.44,3.8),Vector3(8,1.24,.24),steel)
    _home()
    _street.call_deferred()
    for spec in SITES:_building(spec)

func _home() -> void:
    var home := Node3D.new()
    home.name = "Cottage"
    add_child(home)
    home.position = Vector3(70.45,0,15.87)
    home.scale = Vector3(.88,.96,.9)
    var cream := "#ffe4af"
    var wood := "#99573e"
    _solid(home,Vector3(0,1.6,0),Vector3(7,3.2,5))
    _box(home,Vector3(0,.24,0),Vector3(7.2,.48,5.1),"#857366")
    _box(home,Vector3(0,1.83,0),Vector3(7,2.8,5),"#57a597","Cabin")
    for i in 12:_box(home,Vector3(0,.55+i*.22,2.51),Vector3(7,.03,.035),"#397d74")
    for side in [-1,1]:
        var roof := _box(home,Vector3(0,3.77,side*1.43),Vector3(7.9,.18,3.23),"#ae4730")
        roof.rotation.x = side*.45
        for i in 19:
            _box(home,Vector3(-3.78+i*.42,3.86,side*1.43),Vector3(.045,.07,3.24),"#cf6246").rotation.x = side*.45
        var x: float = side*2.08
        _box(home,Vector3(x,1.88,2.56),Vector3(1.44,1.64,.12),cream)
        _box(home,Vector3(x,1.88,2.65),Vector3(1.17,1.35,.09),"#304e68")
        _box(home,Vector3(x,1.88,2.72),Vector3(.08,1.39,.06),cream)
        _box(home,Vector3(x,2.12,2.72),Vector3(1.23,.08,.06),cream)
        _box(home,Vector3(x,1.05,2.78),Vector3(1.65,.15,.46),cream)
        for j in 5:_box(home,Vector3(x-.56+.28*j,1.24,2.81),Vector3(.22,.24,.21),"#ef5559" if j%2 else "#ffc150")
    _box(home,Vector3(0,1.57,2.61),Vector3(1.32,2.37,.17),cream)
    _box(home,Vector3(0,1.54,2.73),Vector3(1.1,2.2,.09),wood)
    _box(home,Vector3(.35,1.52,2.84),Vector3(.13,.14,.12),"#f3bf58")
    _box(home,Vector3(0,.2,3.08),Vector3(2,.4,1.15),wood)
    _box(home,Vector3(0,.025,5.45),Vector3(1.5,.05,4.5),"#ceae83")
    _box(home,Vector3(-2,4.36,-.65),Vector3(.7,1.85,.72),wood)
    _box(home,Vector3(-2,5.33,-.65),Vector3(.86,.14,.88),cream)

const SITES = [
    ["Хостел",83.6,-37,8.5,6.6,3,"ed8450"],
    ["Дом игрока",86.1,5,5.1,4.1,2,"45a98c"],
    ["Банк",83,-16,8.8,5.9,2,"427ba3"],
    ["Склад",49.6,34,11,6,1,"bc613d"],
    ["Прокат",66,34,10,6,1,"eca130"],
    ["Центр занятости",62.6,-35,8.7,6,2,"279eae"],
    ["АЗС",59,-15.5,11,6,1,"e44c3d"]
]

func _paving() -> void:
    var lots = JSON.parse_string(FileAccess.get_file_as_string("res://world/east_lots.json"))
    for i in [0,1,2,3,5,6,7,8,9,10]:
        var outline := PackedVector2Array()
        for v in lots[i]:outline.append(Vector2(v[0],v[1]))
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        for k in Geometry2D.triangulate_polygon(outline):
            var v := outline[k]
            surface.set_uv(v*.22)
            surface.set_normal(Vector3.UP)
            surface.add_vertex(Vector3(v.x,.044,v.y))
        var paving := MeshInstance3D.new()
        paving.mesh = surface.commit()
        var mat := StandardMaterial3D.new()
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        const Surfaces=preload("res://world/environment/town_surfaces.gd")
        mat.albedo_texture=Surfaces.MEADOW if i==1 else (Surfaces.CONCRETE if i in [0,2,5] else Surfaces.ASPHALT)
        mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        mat.albedo_color=Color("#92af69" if i==1 else ("#d5c9b8" if i in [0,2,5] else "#777c80"))
        paving.material_override = mat
        add_child(paving)

func _building(spec: Array) -> void:
    var node := Node3D.new()
    node.name = spec[0]
    add_child(node)
    node.position = Vector3(spec[1],0,spec[2])
    var w: float = spec[3]
    var d: float = spec[4]
    var floors: int = spec[5]
    var height := 3.2*floors+.5
    var accent := "#"+str(spec[6])
    var dark := "#263c51"
    var glass := "#438299"
    var cream := "#f6dfb1"
    _box(node,Vector3(0,height,0),Vector3(w+.24,.38,d+.3),dark,"Roof")
    _box(node,Vector3(0,height+.22,0),Vector3(w-.4,.15,d-.4),"#8196a2")
    _box(node,Vector3(0,height-.32,0),Vector3(w+.25,.32,d+.31),accent)
    if node.name=="АЗС":
        _solid(node,Vector3(0,height,0),Vector3(w,.4,d))
        for x in [-3.6,3.6]:
            _box(node,Vector3(x,1.8,0),Vector3(.35,3.6,.35),cream)
            _box(node,Vector3(x,.91,.48),Vector3(1,1.8,.78),accent)
            _box(node,Vector3(x,1.31,.89),Vector3(.74,.52,.06),dark)
            _solid(node,Vector3(x,1,.4),Vector3(1,2,1.35))
        return
    _solid(node,Vector3(0,height*.5,0),Vector3(w,height,d))
    _box(node,Vector3(0,height*.5,0),Vector3(w,height,d),cream)
    _box(node,Vector3(0,.23,0),Vector3(w+.08,.45,d+.08),dark)
    if floors==1:
        for x in [-w*.235,w*.235]:
            _box(node,Vector3(x,1.51,d*.5),Vector3(w*.4,2.95,.14),dark)
            for i in 10:_box(node,Vector3(x,.24+i*.27,d*.5+.09),Vector3(w*.35,.24,.1),"#9aabb4")
            _box(node,Vector3(x,3.06,d*.5+.21),Vector3(w*.4,.15,.46),accent)
        if node.name=="Прокат":
            var truck := (load("res://world/assets/offroad.glb") as PackedScene).instantiate()
            node.add_child(truck)
            truck.position = Vector3(-2,.06,4.16)
            truck.rotation.y = PI*.5
            _solid(node,truck.position+Vector3.UP*.7,Vector3(4,1.5,1.75))
        return
    for level in floors:
        for side in [-1,1]:
            for i in [-1,0,1]:
                var door: bool = level==0 and i==0
                var x: float = i*w*.30
                var y := level*3.2+(1.35 if door else 1.87)
                var z: float = side*d*.5
                var size := Vector3(w*.205,2.65 if door else 1.46,.12)
                _box(node,Vector3(x,y,z),size+Vector3(.17,.18,0),dark)
                _box(node,Vector3(x,y,z+side*.08),size,glass)
                _box(node,Vector3(x,y,z+side*.16),Vector3(.065,size.y,.06),cream)
                if level>0 and node.name=="Хостел":
                    _box(node,Vector3(x,y-.8,z+side*.3),Vector3(w*.25,.56,.64),accent)
            _box(node,Vector3(0,level*3.2+2.9,side*d*.5),Vector3(w+.15,.17,.42),accent)
    _box(node,Vector3(0,2.81,d*.5+.38),Vector3(w*.42,.23,.95),accent)
    if node.name=="Банк":
        for x in [-3.72,-1.34,1.34,3.72]:_box(node,Vector3(x,3.2,d*.5+.3),Vector3(.42,6.4,.46),"#fff0d6")
    if node.name=="Дом игрока":
        _garden(node)
        for side in [-1,1]:_box(node,Vector3(0,height+.96,side*1.13),Vector3(w+.44,.2,2.62),"#b45a40").rotation.x = side*.48
    else:
        _box(node,Vector3(-w*.26,height+.62,0),Vector3(1.7,.73,1.35),dark)
        for j in 4:_box(node,Vector3(-w*.26,height+.36+j*.15,.69),Vector3(1.44,.065,.09),"#91a7af")

func _street() -> void:
    _split_props(get_parent().get_node("ReferenceLayer/island_lv5"),"ParkingAndYard",[Vector2(-6.1,7.1),Vector2(5.1,8.35)],false)
    _split_props(get_parent().get_node("Districts/garage_coop_lv5"),"MeetingYard",[Vector2(-9,3),Vector2(-8,10),Vector2(15,9),Vector2(20,18),Vector2(5,24)],true)
    var story := get_parent().get_node("Story")
    var points := [Vector2(46,17),Vector2(46,15),Vector2(54,16),Vector2(53,-12),Vector2(65,-13),Vector2(78,-14),Vector2(82,-11.8),Vector2(44,37.5),Vector2(58,31),Vector2(59,38),Vector2(70,38),Vector2(77,-.7),Vector2(-23.42,16.11),Vector2(-37.48,18.92),Vector2(-53,-1),Vector2(-27.56,5.81),Vector2(-65,28),Vector2(-11,24)]
    for i in points.size():
        var prop := preload("res://world/road_prop.gd").new()
        add_child(prop)
        prop.build(i%6,Vector3(points[i].x,.1,points[i].y))
        story.calendar_changed.connect(prop.reset_day)

# The original parking and meeting-yard meshes merge lamps with non-breakable
# geometry. Remove only triangles inside the Blender-authored prop bounds.
func _split_props(site: Node3D,key: String,lamps: Array,garage: bool) -> void:
    var node := site.find_child(key,true,false) as MeshInstance3D
    var transform_to_site := site.global_transform.affine_inverse()*node.global_transform
    var bounds := []
    for pos in lamps:
        bounds.append(Rect2(pos-Vector2(.37,.2),Vector2(.74,.4)))
        _obstacle(site,pos,5)
    if garage:
        bounds.append(Rect2(-9.31,13.85,.62,2.65))
        for i in 4:_obstacle(site,Vector2(-9,14.2+.64*i),1)
        for line in [[Vector2(-5,25),Vector2(9,25)],[Vector2(18,19),Vector2(21,16)]]:
            var start: Vector2 = line[0]
            var end: Vector2 = line[1]
            bounds.append(Rect2(start,Vector2.ZERO).expand(end).grow(.16))
            if start.x>0:continue # Replaced by the concrete divider at the plaza.
            for i in 7:
                var piece:=_obstacle(self,Vector2(1.+2*i,32.95),6)
                piece.rotation.y=0.
                piece.rest_yaw=0.
    var mesh := ArrayMesh.new()
    for i in node.mesh.get_surface_count():
        var arrays := node.mesh.surface_get_arrays(i)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        if ids.is_empty():
            for j in verts.size():ids.append(j)
        var keep := PackedInt32Array()
        for j in range(0,ids.size(),3):
            var point: Vector3 = transform_to_site*((verts[ids[j]]+verts[ids[j+1]]+verts[ids[j+2]])/3)
            var remove := false
            for box in bounds:
                if box.has_point(Vector2(point.x,point.z)):
                    remove=true
                    break
            if not remove:
                keep.append(ids[j])
                keep.append(ids[j+1])
                keep.append(ids[j+2])
        if keep.is_empty():continue
        if garage:
            # The canopy, table and legs are baked into the yard mesh.
            var offset:=node.global_basis.inverse()*Vector3(2.6,0,0)
            for k in verts.size():
                var p:=node.global_transform*verts[k]
                if p.x>10.9 and p.x<18.1 and p.z>9.1 and p.z<15.8:
                    verts[k]-=offset
            arrays[Mesh.ARRAY_VERTEX]=verts
        arrays[Mesh.ARRAY_INDEX]=keep
        var mat := node.get_active_material(i)
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        mesh.surface_set_material(mesh.get_surface_count()-1,mat)
    node.mesh=mesh

func _obstacle(site: Node3D,at: Vector2,kind: int) -> StaticBody3D:
    var prop := preload("res://world/road_prop.gd").new()
    add_child(prop)
    prop.build(kind,to_local(site.to_global(Vector3(at.x,.07,at.y))))
    get_parent().get_node("Story").calendar_changed.connect(prop.reset_day)
    return prop

func _garden(node: Node3D) -> void:
    for i in 5:
        _box(node,Vector3(0,.045,2.4+i*.63),Vector3(1.34,.08,.56),"#c6b9a2")
    for x in [-2.7,-1.3]:
        _box(node,Vector3(x,.3,3.55),Vector3(.1,.6,.54),"#324652")
    for j in 3:
        _box(node,Vector3(-2,.58,3.35+j*.21),Vector3(2,.1,.18),"#995732")
    _box(node,Vector3(-2,.89,3.26),Vector3(2,.56,.11),"#ad6939")
    for x in [-3.1,3.1]:
        _box(node,Vector3(x,.17,2.9),Vector3(.69,.33,4.7),"#994836")
        for j in 11:
            _box(node,Vector3(x,.45,1+j*.38),Vector3(.6,.32,.41),"#508040")
            _box(node,Vector3(x+.14*sin(j),.67,1+j*.38),Vector3(.22,.23,.22),["#fbbe30","#ec6072","#fff1d2"][j%3])
    _box(node,Vector3(1.4,.7,5),Vector3(.11,1.4,.11),"#31445a")
    _box(node,Vector3(1.4,1.4,5),Vector3(.64,.45,.54),"#bf4534")
    _box(node,Vector3(1.4,1.46,5.28),Vector3(.51,.06,.04),"#202e34")
