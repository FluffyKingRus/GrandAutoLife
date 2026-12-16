extends RefCounted
## Directed right-hand traffic lanes generated from the road centre lines.
## Connections between lanes exist only at named junctions, never by proximity.
var roads:=AStar3D.new()
var directions:Dictionary={}

func to_world(layout:Dictionary,p:Array) -> Vector3:
    var px:float=layout.pixels_per_metre
    return Vector3((p[0]-layout.reference_px[0]*.5)/px,.071,(p[1]-layout.reference_px[1]*.5)/(px*sin(deg_to_rad(layout.camera_pitch_deg))))

func build(_traffic:Array) -> void:
    roads.clear()
    directions.clear()
    var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/layout.json"))
    var incoming:Dictionary={}
    var outgoing:Dictionary={}
    for road in layout.roads:
        var pts:Array=[layout.nodes[road[0]]]+road[3]+[layout.nodes[road[1]]]
        var curve:=Curve3D.new()
        for i in pts.size():
            var a:=to_world(layout,pts[maxi(0,i-1)])
            var b:=to_world(layout,pts[mini(i+1,pts.size()-1)])
            curve.add_point(to_world(layout,pts[i]),(a-b)/6.,(b-a)/6.)
        var length:=curve.get_baked_length()
        if length<.1:continue
        var steps:=maxi(1,ceili(length/2.))
        for direction in [1,-1]:
            var source:String=road[0] if direction==1 else road[1]
            var target:String=road[1] if direction==1 else road[0]
            var previous:=-1
            for i in steps+1:
                var distance:float=(i if direction==1 else steps-i)*length/steps
                var point:=curve.sample_baked(distance)
                var forward:Vector3=(curve.sample_baked(minf(length,distance+.4))-curve.sample_baked(maxf(0.,distance-.4))).normalized()*direction
                point+=forward.cross(Vector3.UP).normalized()*float(layout.lane_width_m)*.5
                var id:=roads.get_point_count()
                roads.add_point(id,point)
                directions[id]=forward
                if i==0:
                    if not outgoing.has(source):outgoing[source]=[]
                    outgoing[source].append({"id":id,"road":target})
                if previous>=0:roads.connect_points(previous,id,false)
                previous=id
            if not incoming.has(target):incoming[target]=[]
            incoming[target].append({"id":previous,"road":source})
    for node in incoming:
        for a in incoming[node]:
            for b in outgoing.get(node,[]):
                if a.road!=b.road or outgoing[node].size()==1:
                    roads.connect_points(a.id,b.id,false)

func route(world:Node,start:Vector3,target:Vector3) -> PackedVector3Array:
    if roads.get_point_count()==0:build(world.get_node("Traffic").routes)
    if roads.get_point_count()==0:return PackedVector3Array()
    var first:=roads.get_closest_point(start)
    var last:=roads.get_closest_point(target)
    var car:Node3D=world.get_node("Story").chassis
    var heading:Vector3=-car.global_basis.z
    # When already on the road, prefer the lane in the current travel direction.
    if start.distance_to(roads.get_point_position(first))<3.2:
        var distance:=4.5
        for id in roads.get_point_ids():
            var d:=start.distance_to(roads.get_point_position(id))
            if d<distance and heading.dot(directions[id])>.55:
                distance=d
                first=id
    var path:=roads.get_point_path(first,last)
    if not path.is_empty():path.append(target)
    return path
