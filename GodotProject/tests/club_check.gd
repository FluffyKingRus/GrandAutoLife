extends SceneTree
const Store = preload("res://game/save_store.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)

func _initialize() -> void:
    await process_frame
    var town = load("res://town.tscn").instantiate()
    root.add_child(town)
    await process_frame
    var ui = town.get_node("GameUI/Locations")
    var story = town.get_node("Story")
    var player = town.get_node("Player")
    story.set_profile("Тест","77",0,0)
    ui.go("town")
    ui._do_goal()
    check(ui.page=="dialog","Intro")
    ui._skip_dialog()
    story.search("Pile2")
    check(story.items[0].id=="wheel","First find")
    ui.go("town")
    check(ui.car_pin.visible and ui.money.text==ui.Metal.amount(player.rubles) and ui.v_balance.text==str(player.vossens)+" V","Marker and wallet")
    ui._do_goal()
    check(ui.page=="garage" and story.assembly_slots()[ui.selected_slot].id=="wheel","Direct install")
    ui._visit("Гаражи")
    ui.go("club")
    var club = story.club
    var above := 0
    for q in club.GRADES:
        if club.value(q)>club.FEE:above+=1
    check(above==4 and club.GRADES.size()==10,"Published prize odds")
    player.rubles = 3999
    check(not club.play(story,"join"),"Funds")
    player.rubles = 30444
    ui._club_action("join",-1)
    check(player.rubles==20000 and not club.play(story,"join"),"Charge once")
    check(not club.play(story,"open",0),"Must draw")
    ui._club_action("draw",3)
    check(club.turn==club.order.find("Вы") and not club.play(story,"draw",0),"One ticket")
    var path := "user://club_test.json"
    var prize:=0
    for i in 10:
        if i==club.turn:prize=club.lots[i]
        ui._club_action("open",i)
        check(not club.play(story,"open",i),"No replay")
        check(Store.write(path,story.capture())==OK,"Save event")
        var data := Store.read(path)
        club.restore(data.club)
        check(club.opened==i+1 and (i<club.turn or club.lots[club.turn]==prize),"Resume event")
        await process_frame
    check(club.reserve.size()==1 and not club.play(story,"take",0),"Protect occupied yard")
    check(club.play(story,"sell",0) and player.rubles==20000+club.value(prize) and not club.play(story,"sell",0),"Sell once")
    story.economy.advance(960)
    check(not club.play(story,"join"),"Day five")
    story.economy.advance(240)
    check(club.play(story,"join") and club.play(story,"draw",0),"Day six")
    for i in 10:check(club.play(story,"open",i),"Next event")
    story.business.needs_shell = true
    ui.go("town")
    check(ui.car_pin==null,"No phantom car")
    ui.go("club")
    check(club.play(story,"take",0) and story.can_roll() and club.reserve.is_empty(),"Deliver")
    var car = story.chassis
    car.speed = 6.0
    car.drift_left = .6
    for i in 60:
        car.lateral_speed = 2 if i<30 else -2
        car._score_drift(1.0/60,.1)
    check(car.multiplier==2 and story.reputation==0,"Combo")
    car.lateral_speed = 0
    car._score_drift(.8,0)
    var points: int = story.reputation
    check(points>0 and story.drift_record==points,"Clean finish")
    car.chain = 80
    car._finish_drift(true)
    check(car.chain==0 and story.reputation==points,"Crash cancels chain")
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
    town.queue_free()
    await process_frame
    print("CLUB_CHECK ",failures," failures")
    quit(1 if failures else 0)
