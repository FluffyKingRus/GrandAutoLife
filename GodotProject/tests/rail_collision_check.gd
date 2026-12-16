extends SceneTree
var failures:=0
func check(ok:bool,label:String) -> void:
    if not ok:
        failures+=1
        push_error(label)
func _initialize() -> void:
    var world=load("res://town.tscn").instantiate()
    root.add_child.call_deferred(world)
    await process_frame
    await physics_frame
    var story=world.get_node("Story")
    var rail=world.get_node("Railway")
    rail.set_physics_process(false)
    rail.advance(4.)
    check(rail.consist.size()==3,"Three rail vehicles")
    for unit in rail.consist:
        check(unit is AnimatableBody3D and unit.has_meta("train") and unit.find_child("*",true,false)!=null,"Physical rail vehicle")
        if unit.visible:check((unit.collision_layer & story.chassis.collision_mask)!=0,"Vehicle collision mask")
    story.stage=2
    story.installed=[{"id":"engine","uid":"railtest","name":"Engine","slot":0,"condition":90}]
    story.chassis.show()
    story.chassis.impact_timer=0.
    story.chassis.train_contact(Vector3(4.4,0,0))
    check(story.component_condition("engine")<90,"Moving train damages stationary car")
    var condition:int=story.component_condition("engine")
    story.chassis.train_contact(Vector3(4.4,0,0))
    check(story.component_condition("engine")==condition,"Impact cooldown prevents repeated damage")
    print("RAIL_COLLISION_CHECK ",failures," failures")
    quit(1 if failures else 0)
