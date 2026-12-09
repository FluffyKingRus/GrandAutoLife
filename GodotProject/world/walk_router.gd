extends Node3D
## Cached world-space grid built from actual physics surfaces, not hardcoded yard geometry.
## Ground mask 8, obstacles 1; probe diameter exceeds cell spacing to catch thin fences.
const CELL:=.70
const LIMITS:=Rect2i(-156,-128,313,257)
const GROUND:=8
const OBSTACLES:=1
var cells: Dictionary={}
var probe:=CapsuleShape3D.new()
func _ready() -> void:
    probe.radius=.43
    probe.height=1.58
func id_for(p: Vector3) -> Vector2i:
    return Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))
func ground_at(x: float,z: float) -> Dictionary:
    var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,.75,z),Vector3(x,-.75,z),GROUND)
    return get_world_3d().direct_space_state.intersect_ray(ray)
func sample_cell(id: Vector2i) -> Dictionary:
    if cells.has(id):return cells[id]
    var result: Dictionary={}
    if LIMITS.has_point(id):
        var hit:=ground_at(id.x*CELL,id.y*CELL)
        if not hit.is_empty() and hit.normal.y>.65:
            var point: Vector3=hit.position
            var query:=PhysicsShapeQueryParameters3D.new()
            query.shape=probe
            query.collision_mask=OBSTACLES
            query.transform=Transform3D(Basis.IDENTITY,point+Vector3(0,.88,0))
            if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
                result={"position":point}
    cells[id]=result
    return result
func _nearest(id: Vector2i,region: Rect2i) -> Vector2i:
    if region.has_point(id) and not sample_cell(id).is_empty():return id
    var best:=Vector2i(99999,99999)
    var distance:=INF
    for x in range(-2,3):
        for z in range(-2,3):
            var candidate:=id+Vector2i(x,z)
            if not region.has_point(candidate) or sample_cell(candidate).is_empty():continue
            var cost:=Vector2(x,z).length_squared()
            if cost<distance:
                distance=cost
                best=candidate
    return best
func route(start: Vector3,goal: Vector3) -> Array[Vector3]:
    var out: Array[Vector3]=[]
    var a:=id_for(start)
    var b:=id_for(goal)
    if not LIMITS.has_point(a) or not LIMITS.has_point(b):return out
    # Prefer the exact target when a capsule-width straight corridor is clear.
    if _clear_segment(start,goal):
        out.append(goal)
        return out
    for pad in [10,23,42]:
        var corner:=Vector2i(mini(a.x,b.x)-pad,mini(a.y,b.y)-pad)
        var dimensions:=Vector2i(absi(a.x-b.x)+2*pad+1,absi(a.y-b.y)+2*pad+1)
        var region:=Rect2i(corner,dimensions).intersection(LIMITS)
        var first:=_nearest(a,region)
        var last:=_nearest(b,region)
        if not region.has_point(first) or not region.has_point(last):return out
        var graph:=AStarGrid2D.new()
        graph.region=region
        graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
        graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
        graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
        graph.update()
        for x in range(region.position.x,region.end.x):
            for z in range(region.position.y,region.end.y):
                var id:=Vector2i(x,z)
                if sample_cell(id).is_empty():graph.set_point_solid(id)
        var route_ids:=graph.get_id_path(first,last)
        if route_ids.is_empty():continue
        var points: Array[Vector3]=[]
        for id in route_ids:points.append(sample_cell(id)["position"])
        if _clear_segment(points.back(),goal):points.append(goal)
        # Greedy line-of-sight smoothing, bounded by 8 m per segment.
        var anchor:=start
        var i:=0
        while i<points.size():
            var j:=i
            for k in range(i+1,points.size()):
                if anchor.distance_to(points[k])>8.0 or not _clear_segment(anchor,points[k]):break
                j=k
            if anchor.distance_to(points[j])>.10:out.append(points[j])
            anchor=points[j]
            i=j+1
        return out
    return out
func _clear_segment(a: Vector3,b: Vector3) -> bool:
    var count:=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()/.32))
    # Exact shape sweep catches obstacles between grid centers.
    var motion:=Vector3(b.x-a.x,0,b.z-a.z)
    var query:=PhysicsShapeQueryParameters3D.new()
    query.shape=probe
    query.collision_mask=OBSTACLES
    query.transform=Transform3D(Basis.IDENTITY,Vector3(a.x,.92,a.z))
    query.motion=motion
    var sweep:=get_world_3d().direct_space_state.cast_motion(query)
    if sweep.size()<2 or sweep[0]<.999:return false
    for i in range(1,count+1):
        var p:=a.lerp(b,float(i)/count)
        if sample_cell(id_for(p)).is_empty():return false
    return true
