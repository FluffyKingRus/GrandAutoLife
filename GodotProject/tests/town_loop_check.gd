extends SceneTree
const Store = preload("res://game/save_store.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)

func _initialize() -> void:
    var completed: bool = await run_loop()
    print("TOWN_LOOP_CHECK ", failures, " failures")
    quit(0 if completed and failures == 0 else 1)

func run_loop() -> bool:
    await process_frame
    var town = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
    root.add_child(town)
    await process_frame
    var ui = town.get_node("GameUI/Locations")
    var story = town.get_node("Story")
    var player = town.get_node("Player")
    check(ui.page=="prologue" and ui.hud.drive_group.visible and not town.visible,"New career starts at the wheel")
    var ride=town.get_node("GameUI/Prologue")
    # Exercise the actual transition, including detaching both bumpers.
    ride.set_physics_process(false)
    ui.hud._drive_press(1,"car_gas")
    for tick in 4100:
        if ride.phase==ride.Phase.DONE:break
        ride._physics_process(1./60)
    check(ride.phase==ride.Phase.DONE and ride.impact_count>=2,"Complete crash and chapter")
    await process_frame
    check(player.vossens==0 and player.rubles==0 and story.items.is_empty(),"Arrival without resources")
    var cues: Array[String] = []
    story.sound_requested.connect(func(cue):cues.append(cue))
    check(not ui.external and town.visible,"Immediate tour")
    check(ui.page=="intro","First profile gets flyover")
    var mixer=town.get_node("GameAudio")
    mixer.set_process(true)
    mixer._process(.05)
    check(mixer.voices.city.playing and mixer.voices.traffic.playing,"Flyover ambience")
    ui.tour.custom_step(4.5)
    check(mixer.tour_fx.playing and mixer.tour_fx.stream==mixer.voices.splash.stream,"Car wash cue")
    ui._finish_intro()
    check(ui.page=="intro","Wait for explicit tap")
    ui.frame.get_node("YardTarget").pressed.emit()
    check(ui.external and ui.hud.current_page=="Создание персонажа","Identity before dialogue")
    var form=ui.hud.identity
    form.editor.text="Руслан"
    form.manual.text="124"
    form.manual.text_changed.emit("124")
    check(form.title.text=="Красноярский край","Manual region entry")
    form.step(1)
    check(form.manual.text==form.plate.text and form.plate.text!="124","Region selector")
    form.manual.text="77"
    form.manual.text_changed.emit("77")
    form.find_child("ConfirmIdentity",true,false).pressed.emit()
    check(story.profile.name=="Руслан" and story.profile.region=="77","Save from identity screen")
    mixer._process(.05)
    check(not mixer.voices.city.playing and mixer.voices.yard.playing,"Exit flyover ambience")
    mixer.silence()
    mixer.set_process(false)
    var panels=town.get_node("East").get_children().filter(func(o):return o.has_method("knock") and o.kind==7)
    check(panels.size()==11,"Concrete divider")
    if panels.size()>1:
        var section=panels.front()
        section.knock(Vector3.RIGHT,1,10.)
        check(section.collision_layer==0 and panels[1].collision_layer==64,"Breach only hit panel")
        section.reset_day()
        check(section.collision_layer==64 and section.rotation.x==0.,"Repair on new day")
    check(ui.page=="dialog","Skip keeps mentor introduction")
    ui.go("intro")
    ui.tour.custom_step(49.)
    var focus_yard: Vector3=ui._yard_center()
    check(ui.page=="intro" and town._focus.distance_to(Vector2(focus_yard.x,focus_yard.z))<.01,"Completed tour centers the yard and waits")
    ui.frame.get_node("YardTarget").pressed.emit()
    ui._initial_view()
    ui._start()
    check(ui.page=="town" and not ui.external,"Returning profile starts directly in town")
    ui.hud._open("Инвентарь")
    check(ui.page=="storage" and not ui.hud.visible and not ui.external,"One inventory in the career scene")
    ui.go("town")
    ui.hud._open("Уведомления")
    check(ui.page=="messages" and not ui.hud.visible,"Phone opens actual registry events")
    ui.go("profile")
    ui._open_external("Настройки","profile","profile")
    check(ui.page=="settings" and not ui.external and not ui.hud.visible,"Settings use town screen")
    ui.go("reset")
    check(ui.page=="reset" and not ui.hud.visible,"Reset confirmation uses town screen")
    ui.go("settings")
    ui.go(ui.shared_return)
    check(ui.page=="profile","Settings return to origin")
    ui.go("property")
    ui._open_external("Финансы","profile","property")
    check(ui.page=="finance" and ui.shared_return=="property" and not ui.hud.visible,"Finance uses common screen and keeps origin")
    ui.go("town")
    for mode in [ui.Labels.OFF,ui.Labels.ALL,ui.Labels.SMART]:
        ui._toggle_labels()
        check(ui.label_mode==mode,"Cycle town labels")
        if mode==ui.Labels.OFF:check(not ui.marker.visible,"Hidden signs")
    var focus: Vector2 = town._focus
    var initial_yaw: float = town._yaw
    await physics_frame
    for angle in [initial_yaw,initial_yaw+1.4]:
        town._yaw = angle
        town._apply_camera()
        ui._place_markers()
        for site in ["yard","market"]:
            var pin: Button = ui.marker if site == "yard" else ui.market_marker
            var corners: PackedVector3Array = ui.yard_roof if site == "yard" else ui.market_roof
            for corner in corners:
                check(pin.get_global_rect().end.y <= town.camera.unproject_position(corner).y,"Sign clears the roof")
            var path := "GarageBlockout/Roof_Left" if site == "yard" else "Districts/parts_market_lv5/MarketStalls"
            var roof := town.get_node(path) as MeshInstance3D
            var top := roof.get_aabb().get_center()
            top.y = roof.get_aabb().end.y
            ui.pick_place(town.camera.unproject_position(roof.to_global(top)))
            check(story.location == site,"Tap on building opens "+site)
            if ui.external:town.get_node("GameUI/HUD")._close()
            ui.go("town")
    town._yaw = initial_yaw
    town._apply_camera()
    check(ui.pins.size()==21+story.district.FOOD.size(),"Each additional building has a sign")
    for i in ui.places.size():
        var place: Dictionary = ui.places[i]
        ui.pins[i].pressed.emit()
        if place.has("coast"):
            check(ui.page=="town" and town._focus==Vector2(place.center.x,place.center.z),"Focus "+place.caption)
            ui._initial_view()
            continue
        check(ui.page=="site" and ui.site_id==place.caption,"Open "+place.caption+" from its sign")
        ui.go("town")
        var roof_point: Vector3 = place.center
        if place.caption=="Гаражи":
            # The center lies between the two rows. Tap the first garage roof.
            var garage := place.target.find_child("Garage_1_1",true,false) as Node3D
            roof_point = garage.global_position+place.target.global_basis*Vector3(0,2.7,-2.5)
        town._focus = Vector2.ZERO
        ui.pick_place(town.camera.unproject_position(roof_point))
        check(ui.page=="site" and ui.site_id==place.caption,"Tap "+place.caption+" directly")
        ui.go("town")
    town._yaw = initial_yaw
    ui._initial_view()
    var area=story.district
    var prior=story.capture().duplicate(true)
    player.rubles=25000
    for action in ["open","serve","hire","stock","expand"]:
        var row=area.offers(story,"Холодок").filter(func(r):return r[0]==action)
        check(row.size()==1 and area.act(story,"Холодок",row[0]).begins_with("Готово"),"Kiosk "+action)
    area.food_tick(30.)
    check(area.state.food["Холодок"].cash==40,"Employee revenue after commission")
    var file="user://food-test.json"
    check(Store.write(file,story.capture())==OK,"Save kiosk")
    var loaded=preload("res://game/district.gd").new()
    loaded.restore(Store.read(file).district)
    check(loaded.state.food["Холодок"].sold==2,"Saved manual and automatic sales")
    area.restore(prior.district)
    player.rubles=prior.stats.rubles
    story.economy.restore(prior.economy)
    ui.market_marker.pressed.emit()
    check(story.location == "market","Market sign opens the shop")
    ui.go(ui.market_return)
    ui.marker.pressed.emit()
    check(ui.page == "dialog","Yard sign opens the mentor")
    for line in story.DIALOGUE.size():ui._advance_dialog()
    check(ui.page == "yard" and story.stage==1,"Mentor opens yard")
    var size_before: int = story.items.size()
    check(not story.claim_quest("trial") and not story.claim_quest("deal"),"No early rewards")
    ui._search(0)
    ui._search(0)
    await create_timer(0.5).timeout
    check(ui.page=="yard" and not ui.busy,"Search stays in the yard")
    check(story.items.size()==size_before+1,"Collect exactly once")
    check(cues.count("search")==1,"One search cue per find")
    check(story.remaining.size()==6,"Six interactive piles")
    var partial: Dictionary = story.capture()
    story._restore_loot(partial)
    check(story.remaining==partial.remaining,"Reopening preserves partial stock")
    for pile in story.remaining:
        while not story.remaining[pile].is_empty():story.search(pile)
        var exhausted_count: int = story.items.size()
        story.search(pile)
        check(story.items.size()==exhausted_count,"Exhausted pile blocks additional collection")
    var depleted: Dictionary = story.capture()
    story._restore_loot(depleted)
    check(story.remaining==depleted.remaining,"Same-day depletion survives reload")
    story._process(240)
    for pile in story.remaining:
        check(story.remaining[pile].size() in [3,4],"New day restores three to four searches")
    var old_stock := {"remaining":{"Pile1":[],"Pile2":["wheel"]}}
    story._restore_loot(old_stock)
    check(story.remaining.Pile1.is_empty() and story.remaining.Pile2==["wheel"] and story.remaining.Pile6.size()==4,"Upgrade legacy yard without resetting finds")
    ui.go("garage")
    var available_engines: Array = story.items.filter(func(part):return part.id=="engine")
    check(available_engines.size()==2,"Daily shuffle preserves engine supply")
    var engine_id: String = available_engines.back().uid
    ui._fit("engine",0,engine_id)
    check(cues.count("fit")==1,"Chosen part installed audibly")
    check(story.installed[story._installed_index("engine",0)].uid==engine_id,"Fit chosen engine by UID")
    for part in story.assembly_slots():
        if part.actionable:ui._fit(part.id,part.slot)
    check(story.can_roll() and story.count_installed("wheel")==4,"Four independent wheels")
    ui.go("town")
    ui._market()
    ui._stall(1)
    var metal: Dictionary = story._best_candidate("metal")
    check(not story.sell_part(metal.uid,100),"Metal rejected on market")
    ui.go("storage")
    check(not story.sell_selection({metal.uid:100}),"Metal rejected from storage")
    var count_before:int=story.items.size()
    var metal_total:int=story.district.metal_count(story)
    var offer_metal=story.district.offers(story,"Переработка").filter(func(r):return r[0]=="metal_batch")[0]
    var yard_pos:Vector3=story.chassis.global_position
    story.district.act(story,"Переработка",offer_metal)
    check(story.items.size()==count_before,"Cannot carry loose metal on foot")
    story.chassis.global_position=story.delivery_point("Переработка")
    story.district.act(story,"Переработка",offer_metal)
    check(story.items.size()==count_before-metal_total and story.district.state.cargo==metal_total,"Unload entire batch at plant")
    story.chassis.global_position=yard_pos
    var cues_before_dispatch:int=cues.count("sell")
    story.district.dispatch(story)
    check(cues.count("sell")==cues_before_dispatch+1,"One sale cue on paid metal dispatch")
    story.district.dispatch(story)
    check(cues.count("sell")==cues_before_dispatch+1,"Empty dispatch makes no sale cue")
    ui.go("market")
    ui.go(ui.market_return)
    check(ui.visible and ui.page=="town","Return from market to map")
    ui.go("town")
    check(town._focus==focus,"Keep city camera")
    var parked: Vector3 = story.chassis.global_position
    ui.pick_place(town.camera.unproject_position(parked+Vector3.UP*.8))
    if story.component_condition("radiator")<=0:
        check(ui.page=="heat" and not story.is_driving(),"Warn before driving without cooling")
        ui.list.get_child(-1).pressed.emit()
    check(ui.page=="drive" and story.is_driving(),"Board parked assembled sedan from the map")
    var distance: float = town._distance
    var scroll := InputEventMouseButton.new()
    scroll.button_index = MOUSE_BUTTON_WHEEL_DOWN
    scroll.pressed = true
    town._unhandled_input(scroll)
    check(town._distance>distance,"Zoom out while driving")
    var zoomed: float = town._distance
    check(is_equal_approx(story.capture().drive_distance,zoomed),"Save driving zoom")
    story.record_trip(51)
    check(story.claim_quest("trial") and not story.claim_quest("trial"),"Claim test drive reward once")
    story.chassis.request_exit()
    for tick in 5:await physics_frame
    var engine: Dictionary = story.installed[story._installed_index("engine",0)]
    var condition: int = engine.condition
    engine.condition = 0
    ui.pick_place(town.camera.unproject_position(parked+Vector3.UP*.8))
    check(is_equal_approx(town._distance,zoomed),"Restore zoom on re-entry")
    check(story.is_driving() and "сломан" in story.chassis.status_text,"Board a parked car with a failed engine")
    story.chassis.set_hold("car_gas",true)
    for tick in 6:await physics_frame
    check(is_zero_approx(story.chassis.speed),"Failed motor stays stopped")
    ui.hud.cockpit.action("Задания")
    check(ui.page=="tasks" and not story.is_driving() and not ui.hud.visible,"Cockpit opens same tasks after safe stop")
    ui.go("town")
    for tick in 5:await physics_frame
    engine.condition = condition
    ui.result = "Длинное сообщение для проверки прокрутки. ".repeat(35)
    ui.go("town")
    for tick in 4:await process_frame
    var sheet: ScrollContainer = ui.sheet
    var ok_button: Button = sheet.get_parent().get_child(1)
    var fixed_pos := ok_button.global_position
    var touch := InputEventScreenTouch.new()
    touch.position = sheet.get_global_rect().get_center()
    touch.pressed = true
    root.push_input(touch,true)
    var swipe := InputEventScreenDrag.new()
    swipe.position = touch.position - Vector2(0,40)
    swipe.relative = swipe.position-touch.position
    root.push_input(swipe,true)
    touch.position = swipe.position
    touch.pressed = false
    root.push_input(touch,true)
    check(sheet.scroll_vertical > 0 and ok_button.global_position==fixed_pos,"Swipe scrolls the town message with its action pinned")
    ok_button.pressed.emit()
    check(ui.result.is_empty(),"Dismiss the town message")
    ui.pick_place(town.camera.unproject_position(parked+Vector3.UP*.8))
    check(ui.page=="heat","Repeat the warning while the radiator is missing")
    if ui.page=="heat":ui.list.get_child(-1).pressed.emit()
    story.chassis.request_exit()
    for tick in 5:await physics_frame
    check(ui.page=="town" and parked.distance_to(story.chassis.global_position)<.1,"Leave car at the parked location")
    ui.enter_yard()
    check(story.count_installed("wheel")==4,"Installed wheels persist on revisit")
    check(not story.sell_first_car(true),"Cannot sell without doors or radiator")
    player.rubles+=2000
    ui._parts_market()
    check(ui.page=="heat" and ui.destination=="Рынок","Warn and route instead of teleport")
    ui.list.get_child(-1).pressed.emit()
    check(story.is_driving(),"Drive to parts counter")
    var car=story.chassis
    car.set_hold("car_gas",true)
    for tick in 240:
        car._physics_process(1./60)
        if car.overheated:break
    car.set_hold("car_gas",false)
    check(car.overheated and car.heat_learned and not story.car_at_delivery("Рынок"),"First overheat before arrival")
    for step in 65:car._physics_process(.1)
    check(not car.overheated and engine.condition==condition,"Cool without damage")
    car.global_position=story.delivery_point("Рынок")
    ui._check_bay(1.)
    check(ui.page=="market" and story.market_stall==0,"Park and open parts counter")
    ui._basket(story.career.basket(story))
    ui.go("garage")
    for slot in story.assembly_slots():
        if slot.current.is_empty():ui._fit(slot.id,slot.slot)
    check(story.trade.sellable(story) and ui.page=="complete","Completion screen")
    check(ui._objective()=="Помой машину","Assembly advances to wash")
    player.rubles+=1000 # Isolate service sequencing from earlier fixture spending.
    ui._do_goal()
    check(story.is_driving() and ui.destination=="Автомойка","First route to wash")
    for stop in ["Автомойка","Автосервис","Шиномонтаж"]:
        check(story.first_trip()==stop,"Ordered first trip "+stop)
        story.chassis.global_position=ui._arrival_point(stop)
        story.chassis.speed=0
        ui._check_bay(1.)
        check(ui.page=="bay" and ui.site_id==stop,"Correct bay "+stop)
        ui._deal(stop,"prepare",story.trade.quote(story,stop,"prepare"))
        check(story.trade.prepared.has(stop),"Preparation completed "+stop)
        ui._leave_bay()
        check(story.is_driving() and ui.destination==story.first_trip(),"Next objective routed on return")
    check(story.first_trip()=="Автосалон" and not ui.waterfront.buyer.visible,"Dealer before buyer")
    story.chassis.global_position=ui._arrival_point("Автосалон")
    story.chassis.speed=0
    ui._check_bay(1.)
    check(ui.page=="site" and ui.site_id=="Автосалон" and story.first_trip()=="Дом бабушки","Dealer referral")
    check(not story.Tutorial.dealer_arrival(story,"Автосалон"),"Dealer referral is idempotent")
    check(story.Tutorial.highlight_target(story)=="Дом бабушки","Tutorial provides map destination")
    ui._request_drive()
    check(story.is_driving() and ui.destination=="Дом бабушки","Automatic cottage route")
    story.chassis.global_position=ui._arrival_point("Дом бабушки")
    story.chassis.speed=0
    ui._check_bay(1.)
    check(ui.page=="site" and ui.site_id=="Дом бабушки","Sale encounter at cottage")
    var cues_before_first_sale:int=cues.count("sell")
    ui._sell(true)
    check(cues.count("sell")==cues_before_first_sale+1,"One cue on successful first sale")
    check(story.business.first_sale and not story.can_roll(),"Car transferred only once")
    check(not story.chassis.visible,"Sold sedan leaves the map")
    check(ui.page=="town" and not ui.result.is_empty(),"Post-sale lesson opens in town")
    check(ui.result==story.Tutorial.post_sale_message(story),"Lesson comes from tutorial model")
    ui._dismiss_town_message()
    check(story.Tutorial.post_sale_message(story).is_empty(),"Lesson acknowledged persistently")
    check(ui._objective()=="Купи новый кузов на свалке","Next lesson: new shell")
    check(ui.marker.get_meta("objective"),"Yard is highlighted")
    ui.enter_yard()
    ui.go("garage")
    for tier in range(3):
        var button:=ui.list.find_child("ShellTier%d"%tier,true,false) as Button
        check(button!=null and button.disabled==(tier>0),"Shell tier button %d"%tier)
    ui.go("tasks")
    check(story.claim_quest("deal") and not story.claim_quest("deal"),"Claim sale reward once")
    ui.go("storage")
    var stock_before: int = story.items.size()
    for part in story.items.filter(func(i):return i.id!="metal").slice(0,2):ui._toggle_part(part.uid,story.market_sale_price(part))
    var stale: Dictionary = ui.selected_items.duplicate()
    stale[stale.keys()[0]]+=1
    var old_money: int = player.rubles
    var cues_before_stock:int=cues.count("sell")
    check(not story.sell_selection(stale) and story.items.size()==stock_before and old_money==player.rubles,"Reject the whole stale quote")
    check(cues.count("sell")==cues_before_stock,"Rejected sale makes no sale cue")
    ui._sell_stock()
    check(cues.count("sell")==cues_before_stock+1,"One cue for successful batch sale")
    check(story.items.size()==stock_before-2,"Sell two selected items in one transaction")
    ui.go("business")
    ui._work("upgrade")
    ui._work("delivery")
    ui._work("hire")
    check("buy" in cues,"Purchased upgrades make a sound")
    var balance: int = player.rubles
    check(not story.business.crew,"Cannot hire before upgrade")
    for i in 3:ui._work("work")
    check(story.business.stock==0 and story.business.scrap==3 and player.rubles==balance+1260,"Manual dismantling, finite stock")
    ui._work("work")
    check(player.rubles==balance+1260,"No second payout")
    ui._work("scrap")
    check(story.business.scrap==3,"Residual scrap stays until factory visit")
    story.district.act(story,"Переработка",story.district.offers(story,"Переработка").filter(func(r):return r[0]=="metal_batch")[0])
    story.district.dispatch(story)
    check(story.business.scrap==3 and player.rubles==balance+1260,"No shipping after selling car")
    var path := "user://town_loop_test.json"
    check(Store.write(path,story.capture())==OK,"Persist yard")
    var restored := Store.read(path)
    check(restored.business.first_sale and not restored.business.crew and int(restored.business.level)==1,"Reload owned yard")
    check(restored.claimed.size()==2 and restored.trial_meters==50,"Save both quest rewards")
    var legacy := restored.duplicate(true)
    legacy.erase("business")
    legacy.version = 4
    check(Store.write(path,legacy)==OK,"Save v4 fixture")
    var migrated := Store.read(path)
    check(int(migrated.version)==Store.VERSION and migrated.business.is_empty(),"Migrate old yard")
    check(int(migrated.stats.rubles)==player.rubles,"Preserve old balance")
    player.rubles = 20000
    for target_level in range(2,6):
        var bill: Array = story.firms.estimate(story,"Свалка")
        story.firms.act(story,"Свалка","build","","",bill[0]+bill[1]+bill[2])
        story.firms.tick(story,85)
        check(int(story.business.level)==target_level,"Reach level %d" % target_level)
    ui._work("shell")
    check(story.chassis.visible and not story.door_panels.visible and not story.can_roll(),"Replacement shell starts empty")
    var at_max: int = player.rubles
    ui._work("upgrade")
    check(player.rubles==at_max and story.business.level==5,"Do not charge above max level")
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
    town.queue_free()
    await process_frame
    return true
