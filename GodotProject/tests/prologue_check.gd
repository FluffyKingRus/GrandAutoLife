extends SceneTree
var failures := 0

func check(ok:bool, message:String) -> void:
    if not ok:
        failures+=1
        push_error(message)

func _initialize() -> void:
    await process_frame
    var town=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
    root.add_child(town)
    await process_frame
    var ui=town.get_node("GameUI/Locations")
    var hud=ui.hud
    var ride=town.get_node("GameUI/Prologue")
    ride.set_physics_process(false)
    check(ride.wheels.size()==4 and ride.camera.current,"R34 and chase camera")
    check(absf(ride.camera.rotation_degrees.x+13.)<.01,"Drive angle")
    check(hud.drive_group.visible and not hud.overlay.visible and not hud.modal_shade.visible and not town.get_node("GameUI/Locations").visible and not hud.drive_exit.visible,"Only vehicle HUD")
    for key in hud.cockpit.buttons:
        check(hud.cockpit.buttons[key].visible==(key in ["Фары","Руль"]),"Suppressed "+key)
    hud.cockpit.action("Фары")
    check(hud.cockpit.beam.visible and hud.cockpit.beam.get_parent()==ride,"Headlights")
    check(hud.cockpit.beams.size()==2 and hud.cockpit.beams[0].position.x<-.5 and hud.cockpit.beams[1].position.x>.5,"Separate left and right beams")
    check(ride.lamp_material!=null and ride.lamp_material.resource_name=="LensWhite","Dedicated front optics")
    var target=ride.terrain.props.front()
    check(ride.terrain.collide(target.position,Vector3.FORWARD*12.)=="hay","Movable hay roll")
    var tree=ride.terrain.natural.values().front().front()
    check(ride.terrain.hit_natural(tree.base,Vector3.FORWARD*13.)=="wood","Timber falls")
    hud._drive_press(1,"car_gas")
    hud._drive_press(2,"car_right")
    for i in 82:ride._physics_process(1./60)
    hud._drive_release(2)
    for i in 135:ride._physics_process(1./60)
    check(ride.position.x>14 and ride.speed>5,"Turn off trail")
    ride.position=ride.Coast.at(40.,-165.)
    ride.airborne=false
    ride.steering=0.
    ride.velocity=Vector3(0,0,-12.)
    ride.rotation=Vector3.ZERO
    ride.yaw_rate=0.
    hud._drive_press(2,"car_left")
    hud._drive_press(3,"car_handbrake")
    var slip:=0.
    for i in 45:
        ride._physics_process(1./60)
        slip=maxf(slip,ride.slide)
    print("SAND slip=",slip," tracks=",ride.wake.slot," speed=",ride.speed)
    check(slip>2 and ride.wake.slot>8,"Slide and tire marks")
    hud._drive_release(2)
    hud._drive_release(3)
    ride.position=Vector3(62.,0.,-180.)
    ride.contain()
    check(ride.Coast.offshore(ride.position.x,ride.position.z)<4.61,"Recoverable shallows")
    ride.position=ride.Coast.at(0.,0.)
    ride.rotation=Vector3.ZERO
    ride.velocity=Vector3.ZERO
    ride.steering=0.
    ride.yaw_rate=0.
    ride.airborne=false
    var frames:=0
    while ride.phase==ride.Phase.DRIVE and frames<2400:
        ride._physics_process(1./60)
        frames+=1
    print("STRAIGHT ",frames," ticks speed=",ride.speed," y=",ride.position.y)
    check(ride.gear>0,"Upshift at speed")
    check(ride.phase==ride.Phase.FALL,"Straight drive reaches jump")
    for i in 320:ride._physics_process(1./60)
    check(ride.phase==ride.Phase.TUNNEL and ride.impact_count>0,"Impact and tunnel")
    for i in 1050:ride._physics_process(1./60)
    check(ride.phase==ride.Phase.CHAPTER,"Chapter after tunnel")
    for i in 255:
        if ride.phase==ride.Phase.DONE:break
        ride._physics_process(1./60)
    check(ui.page=="intro" and town.visible and town.camera.current,"Returned to town")
    check(ui.story.prologue_complete and ui.story.items.is_empty() and ui.player.vossens==0,"No prologue resources")
    await process_frame
    town.queue_free()
    await process_frame
    print("PROLOGUE_CHECK ",failures," failures")
    quit(1 if failures else 0)
