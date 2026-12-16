extends RefCounted
## Route presentation; lane topology and arrival points stay in their existing modules.

static func clear(ui) -> void:
    if is_instance_valid(ui.guide):ui.guide.queue_free()
    ui.destination=""
    ui.guide=null

static func point(ui, target:String) -> Vector3:
    return ui.arrivals.point(target)

static func route(ui, target:String) -> void:
    ui._draw_route(target,true)

static func draw(ui, target:String,show_map:bool) -> void:
    if not ui.arrivals.entries.has(target):
        ui._notice("Точка подъезда ещё не определена")
        return
    ui._clear_guide()
    var start:Vector3=ui.story.chassis.global_position
    var end:Vector3=ui._arrival_point(target)
    var approach:PackedVector3Array=ui.arrivals.approach(target)
    var local_start: Vector3=ui.yard_site.to_local(start)
    var inside:=local_start.x>-13 and local_start.x<13 and local_start.z<0 and local_start.z>-21.
    var gate: Vector3=ui.yard_site.to_global(Vector3(5.5,0,0))
    var exit_lane: Vector3=ui.yard_site.to_global(Vector3(8.,0,5.))
    var local_service:=target in ["Склад","Покрасочная"]
    var path:PackedVector3Array
    if inside and local_service:
        path=PackedVector3Array([start])
    else:
        path=ui.roads.route(ui.world,exit_lane if inside else start,approach[0])
    if not path.is_empty():
        for i in range(1,approach.size()):path.append(approach[i])
    if inside and not local_service and not path.is_empty():
        path.insert(0,exit_lane)
        path.insert(0,gate)
    if path.is_empty():
        ui._notice("Проезд не найден")
        return
    ui.destination=target
    var mesh:=ImmediateMesh.new()
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=Color("#ffb41f")
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    var a:=path[0]+Vector3.UP*.22
    if inside:a=start+Vector3.UP*.22
    for point in path:
        var b:=point+Vector3.UP*.22
        var side:=(b-a).cross(Vector3.UP).normalized()*.32
        for v in [a-side,a+side,b+side,a-side,b+side,b-side]:mesh.surface_add_vertex(v)
        a=b
    if target in ui.story.DELIVERY:
        var center:=end+Vector3.UP*.15
        for i in 48:
            var u:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/48.)
            var v:=Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/48.)
            for offset in [u*3.,u*3.25,v*3.25,u*3.,v*3.25,v*3.]:mesh.surface_add_vertex(center+offset)
    mesh.surface_end()
    ui.guide=MeshInstance3D.new()
    ui.guide.mesh=mesh
    ui.guide.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ui.world.add_child(ui.guide)
    if show_map:
        ui.go("town")
        ui.world._focus=Vector2(start.x+end.x,start.z+end.z)*.5
        ui.world._distance=clampf(start.distance_to(end)*2.5,40,300)
        ui.world._apply_camera()

