extends SceneTree
var failures:=0
func check(ok: bool,label: String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world: Node3D=(load("res://main.tscn") as PackedScene).instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    await physics_frame
    var hero:=world.get_node("Player") as CharacterBody3D
    var yard:=world.get_node("GarageBlockout") as Node3D
    var router:=world.get_node("WalkRouter")
    var start:=yard.to_global(Vector3(-5,0,1.8))
    var goal:=yard.to_global(Vector3(-5,0,-3))
    var path: Array[Vector3]=router.call("route",start,goal)
    check(path.size()>1,"Fence requires a detour")
    var through_gate:=false
    for p in path:
        var local:=yard.to_local(p)
        if local.x>2.7 and local.x<8.3:through_gate=true
    check(through_gate,"Path uses gate")
    # Verify a real road/sidewalk pair along the main straight eastern segment.
    var found:=false
    for z in range(-13,4):
        for x in range(44,63):
            var ground: Dictionary=router.call("ground_at",float(x),float(z))
            if ground.is_empty() or absf(float(ground.position.y)-.06)>.015:continue
            for offset in [Vector2(0,1),Vector2(0,-1),Vector2(1,0),Vector2(-1,0)]:
                var adjacent: Dictionary=router.call("ground_at",x+offset.x,z+offset.y)
                if adjacent.is_empty() or absf(float(adjacent.position.y)-.13)>.015:continue
                var a: Vector3=ground.position
                var b: Vector3=adjacent.position
                var route: Array[Vector3]=router.call("route",a,b)
                if route.is_empty():continue
                hero.global_position=a+Vector3(0,.04,0)
                hero.velocity=Vector3.ZERO
                await physics_frame
                hero.call("set_destination",b)
                for frame in range(95):await physics_frame
                check(Vector2(hero.position.x-b.x,hero.position.z-b.z).length()<.38,"Actual sidewalk step")
                check(hero.position.y>.08,"Hero stands on sidewalk")
                found=true
                break
            if found:break
        if found:break
    check(found,"Road and sidewalk test pair exists")
    print("NAVIGATION_CHECK ",failures," failures")
    quit(1 if failures else 0)
