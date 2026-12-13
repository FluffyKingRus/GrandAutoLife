extends SceneTree
var failures:=0

func check(ok: bool, message: String) -> void:
    if not ok:
        push_error(message)
        failures+=1

func _initialize() -> void:
    var town=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(town)
    await process_frame
    await process_frame
    var view=town.get_node("EnterpriseView")
    var story=town.get_node("Story")
    var ui=town.get_node("GameUI/Locations")
    ui.go("town")
    check(view.sites.size()==12,"12 businesses")
    for id in view.sites:
        check(view.sites[id].level==1 and not story.firms.owned(story,id),"New game "+id)
    var space=town.get_world_3d().direct_space_state
    var variants:={}
    for n in [1,2,3,4,5,1]:
        for id in view.sites:story.firms.set_level(story,id,n)
        view._process(1.)
        await physics_frame
        await physics_frame
        for id in view.sites:
            var site: Dictionary=view.sites[id]
            var label: String=id+" "+str(n)
            check(site.level==n and (site.model==null)==(n==4),"Active model "+label)
            for part in site.shell:check(part.visible==(n==4),"Original shell "+label)
            if n==4:continue
            var mesh=site.model.find_children("*","MeshInstance3D",true,false)[0]
            var data=mesh.mesh.surface_get_arrays(0)
            var count: int=data[Mesh.ARRAY_VERTEX].size()
            for attr in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR]:
                check(data[attr]!=null and data[attr].size()==count,"Vertex data "+label)
            var box: AABB=mesh.get_aabb()
            check(absf(box.position.y)<.2 and box.size.y>2 and box.size.y<16,"Scale and pivot "+label)
            variants[mesh.mesh.resource_path]=true
            var at: Vector3=site.root.to_global(Vector3(2,0,4.5) if id=="Гаражи" else Vector3.ZERO)
            var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*20,at,128))
            check(not hit.is_empty() and hit.collider.get_meta("business","")==id,"Map tap "+label)
        for id in ["Автомойка","Шиномонтаж","Автосервис","АЗС"]:
            var r=view.sites[id].root
            var lanes: Array={"Автомойка":[-3.16,0,3.16],"Шиномонтаж":[.6],"Автосервис":[-4.12,0,4.12],"АЗС":[0]}[id]
            for x in lanes:
                var a=r.to_global(Vector3(x,1,3.5))
                var b=r.to_global(Vector3(x,1,-3.5 if id in ["Автомойка","АЗС"] else -.5))
                check(space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty(),"Drive-in "+id)
    check(variants.size()==48,"Expected 48 new meshes, got "+str(variants.size()))
    town.queue_free()
    await process_frame
    print("BUILDINGS_CHECK ",failures," failures")
    quit(1 if failures else 0)
