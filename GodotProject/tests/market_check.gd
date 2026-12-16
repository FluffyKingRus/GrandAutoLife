extends SceneTree
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        push_error(label)
        failures += 1

func _initialize() -> void:
    var town = load("res://town.tscn").instantiate()
    root.add_child.call_deferred(town)
    await process_frame
    await physics_frame
    var ui = town.get_node("GameUI/Locations")
    var story = town.get_node("Story")
    var hero = town.get_node("Player")
    var audio = town.get_node("GameAudio")
    audio.set_process(true)
    story.stage = 1
    hero.rubles = 50000
    ui.go("yard")
    audio._process(.02)
    check(audio.voices.yard.playing,"Scrapyard ambience")
    ui._market()
    check(ui.page=="yard","No direct market from scrapyard")
    ui.go("town")
    ui._market()
    var start:Vector3=story.chassis.global_position
    ui._stall(0)
    check(not story.buy_part("wheel",story.career.price(story,"wheel")) and hero.rubles==50000,"No remote parts")
    ui._stall(-1)
    audio._process(.02)
    check(audio.voices.market.playing and not audio.voices.yard.playing,"Market has distinct ambience")
    ui.frame.get_node("TradingRow/Sign5").pressed.emit()
    check(story.market_stall==-1 and story.market_catalog().is_empty(),"Future stall is locked")
    var names := {}
    for i in 5:
        story.chassis.global_position=story.DELIVERY["Рынок"] if i==0 else start
        ui.frame.get_node("TradingRow/Stall"+str(i)).pressed.emit()
        var offers: Array = story.market_catalog()
        check(not offers.is_empty() and story.market_stall==i,"Open stall "+str(i))
        for item in offers:
            check(not names.has(item.id),"Unique stall for "+item.name)
            names[item.id]=true
        var offer: Dictionary = offers[0]
        var balance: int = hero.rubles
        ui.list.find_child("Offer_"+str(offer.id),true,false).pressed.emit()
        check(hero.rubles==balance-offer.price and story.items.size()==1,"Buy "+offer.name)
        var part: Dictionary = story.items.back()
        var value: int = story.market_sale_price(part)
        ui._stall((i+1)%5)
        check(not story.sell_part(part.uid,value) and not story.buy_part(offer.id,offer.price),"Reject unrelated trade")
        ui._stall(i)
        ui._trade_mode(true)
        ui.list.find_child("Offer_"+str(part.uid),true,false).pressed.emit()
        check(story.items.is_empty() and hero.rubles==balance-offer.price+value and value<offer.price,"Sell "+offer.name)
        ui._stall(-1)
    check(names.size()==story.economy.CATALOG.size(),"Every catalog item has a stall")
    ui.go(ui.market_return)
    check(ui.page=="town","Return to origin")
    audio.set_process(false)
    audio.silence()
    town.queue_free()
    await process_frame
    await process_frame
    # Give the audio thread real time to retire stopped playbacks even on slow CI frames.
    var deadline:=Time.get_ticks_msec()+400
    while Time.get_ticks_msec()<deadline:await process_frame
    print("MARKET_CHECK ",failures," failures")
    quit(1 if failures else 0)
