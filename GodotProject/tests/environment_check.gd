extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
func _initialize() -> void:
    var scene := (load("res://main.tscn") as PackedScene).instantiate() as Node3D
    root.add_child.call_deferred(scene)
    await process_frame
    await physics_frame
    var g := scene.get_node("MapGeometry")
    for id in ["grass","water","shore_foam","forest_trunk","forest_green_0","forest_green_1","extension_asphalt","extension_shoulder","extension_mark","tunnel_hills","tunnel_masonry","tunnel_lining","tunnel_trim","tunnel_dark"]:
        var node := g.find_child(id,true,false) as MeshInstance3D
        check(node!=null and node.mesh!=null,"Missing landscape mesh "+id)
    var land := g.find_child("grass",true,false) as MeshInstance3D
    if land:
        var a := land.get_aabb()
        check(a.size.x>3900.0 and a.size.z>3000.0,"Mainland extent insufficient")
        check(a.size.y>100.0,"Missing mountain relief")
    var cam := scene.get_node("MapCamera") as Camera3D
    var env := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
    check(not env.fog_enabled,"Fog must be off")
    var samples := 0
    var bad := 0
    # Analytic camera coverage: ray parameter is camera-forward depth, not Euclidean distance.
    # Includes phone portrait, 16:9 and ultrawide aspect ratios, all legal pan/zoom corners.
    for yaw in range(0,360,45):
        cam.rotation.y=deg_to_rad(float(yaw))
        for aspect in [0.46,1.0,16.0/9.0,2.4]:
            for distance in [28.0,64.0,280.0,320.0]:
                for x in [-100.0,0.0,100.0]:
                    for z in [-85.0,0.0,85.0]:
                        var origin: Vector3 = Vector3(x,0,z)+cam.basis.z*distance
                        for i in range(-4,5):
                            for j in range(-3,4):
                                var k := tan(deg_to_rad(cam.fov*.5))
                                var ray: Vector3 = -cam.basis.z+cam.basis.x*(float(i)/4.0*k*aspect)+cam.basis.y*(float(j)/3.0*k)
                                var depth := (-7.15-origin.y)/ray.y
                                var p := origin+ray*depth
                                samples+=1
                                if ray.y>=0 or depth>=cam.far or absf(p.x)>=1900 or p.z<=-2200 or p.z>=2150:
                                    bad+=1
    check(bad==0,"Camera coverage misses "+str(bad)+"/"+str(samples))
    print("ENVIRONMENT_CHECK ",failures," failures; frustum samples=",samples," misses=",bad)
    quit(1 if failures else 0)
