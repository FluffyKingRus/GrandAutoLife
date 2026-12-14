extends RefCounted
## Reuse the sampled lane centre lines. Link adjacent lanes at junctions,
## leaving the entry and exit spurs to the selected building.
var roads:=AStar3D.new()
func to_world(layout:Dictionary,p:Array) -> Vector3:
    var px:float=layout.pixels_per_metre
    return Vector3((p[0]-layout.reference_px[0]*.5)/px,.071,(p[1]-layout.reference_px[1]*.5)/(px*sin(deg_to_rad(layout.camera_pitch_deg))))

func build(traffic:Array) -> void:
    # Traffic loops are disconnected across the gate. Include the road layout
    # source used by tools/map/geometry.py, even where NPCs do not travel.
    var routes:=traffic.duplicate()
    var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/layout.json"))
    for road in layout.roads:
        var pts:Array=[layout.nodes[road[0]]]+road[3]+[layout.nodes[road[1]]]
        var line:=Curve3D.new()
        for i in pts.size():
            var a:=to_world(layout,pts[maxi(0,i-1)])
            var b:=to_world(layout,pts[mini(i+1,pts.size()-1)])
            line.add_point(to_world(layout,pts[i]),(a-b)/6.,(b-a)/6.)
        routes.append({"curve":line})
    var bins:={}
    for lane in routes:
        var curve:Curve3D=lane.curve
        var length:=curve.get_baked_length()
        var steps:=ceili(length/2.)
        var previous:=-1
        for i in steps+1:
            var point:=curve.sample_baked(i*length/steps)
            var key:=Vector2i(floori(point.x/4),floori(point.z/4))
            var id:=roads.get_point_count()
            roads.add_point(id,point)
            if previous>=0:roads.connect_points(previous,id)
            for x in range(-1,2):
                for z in range(-1,2):
                    for other in bins.get(key+Vector2i(x,z),[]):
                        if other!=previous and point.distance_to(roads.get_point_position(other))<3.8:
                            roads.connect_points(id,other)
            if not bins.has(key):bins[key]=[]
            bins[key].append(id)
            previous=id

func route(world:Node,start:Vector3,target:Vector3) -> PackedVector3Array:
    if roads.get_point_count()==0:build(world.get_node("Traffic").routes)
    if roads.get_point_count()==0:return PackedVector3Array()
    var path:=roads.get_point_path(roads.get_closest_point(start),roads.get_closest_point(target))
    if not path.is_empty():path.append(target)
    return path
