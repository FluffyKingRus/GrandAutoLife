extends SceneTree
var failures := 0

func check(ok: bool,label: String) -> void:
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
    var trade = story.trade
    story.stage = 2
    hero.rubles = 200000
    for part in story.COMPLETE:
        for i in story.COMPLETE[part]:
            story.installed.append({"uid":str(story.next_item_id),"id":part,"name":story.PARTS[part],"slot":i,"condition":68})
            story.next_item_id+=1
    story._rebuild_car()
    ui.go("town")
    check(not story.sell_first_car(true),"First sale gated by preparation and dealer referral")
    for stop in ["Автомойка","Автосервис","Шиномонтаж"]:trade.prepared[stop]=true
    check(not story.Tutorial.dealer_arrival(story,"Рынок"),"Unrelated sites cannot progress referral")
    check(story.Tutorial.dealer_arrival(story,"Автосалон"),"Referral model advances first trip")
    ui._visit("Дом бабушки")
    check(not story.first_buyer_near() and not story.sell_first_car(true),"Remote first sale blocked even after dealer referral")
    story.chassis.global_position=story.first_buyer_point()
    check(ui.arrivals.detect(town,story,"Дом бабушки",true)=="Дом бабушки","Arrival registry identifies buyer entrance")
    ui._visit("Дом бабушки")
    ui._sell(true)
    check(hero.rubles==202500 and story.business.needs_shell,"First sale at cottage")
    check(not story.sell_first_car(true),"No duplicate first sale")
    ui._visit("Автосалон")
    var before: int = hero.rubles
    trade.transact(story,"Автосалон","acquire",-trade.COST["Автосалон"])
    check(hero.rubles==before and trade.owned.is_empty(),"Cannot buy dealer early")
    var price: int = trade.purchase_price(story,"Автосалон")
    check(trade.purchase_price(story,"Гаражи")<price,"Private discount")
    ui.list.find_child("buy",true,false).pressed.emit()
    check(trade.ready(story) and hero.rubles==before-price and story.installed.size()==story.total_slots(),"Buy used car")
    ui.frame.find_child("Tab_garage",true,false).pressed.emit()
    check(ui.page=="vehicle","Car tab opens the active vehicle")
    ui.frame.find_child("Tab_profile",true,false).pressed.emit()
    check(ui.page=="profile","Profile available from vehicle")
    var base: int = trade.price(story,"Автосалон")
    for shop in trade.PREP:
        ui._visit(shop)
        var cost: int = trade.PREP[shop][0]
        trade.transact(story,shop,"prepare",-cost)
        check(not trade.prepared.has(shop),"Cannot prepare remotely")
        story.chassis.global_position = trade.sites[shop]+Vector3(0,0,6)
        ui._visit(shop)
        ui.list.find_child("prepare",true,false).pressed.emit()
        check(ui.list.find_child("prepare",true,false)==null,"No repeat purchase after service")
        check(ui.list.get_child(1).get_child(1).get_combined_minimum_size().x>0,"Readable service bonus")
        var paid: int = hero.rubles
        trade.transact(story,shop,"prepare",-cost)
        check(trade.prepared.has(shop) and paid==hero.rubles,"Service charged once")
    var regular: int = trade.price(story,"Автосалон")
    var premium: int = trade.price(story,"Гаражи")
    check(regular==base+1240 and premium>regular,"Preparation and garage premium")
    ui._visit("Гаражи")
    before = hero.rubles
    ui.list.find_child("sell",true,false).pressed.emit()
    check(hero.rubles==before+premium and story.business.needs_shell and trade.prepared.is_empty(),"Private sale, clear car bonuses")
    trade.transact(story,"Гаражи","buy",-trade.purchase_price(story,"Гаражи"))
    check(story.business.needs_shell and trade.wait_days(1)==3 and trade.wait_days(4)==0,"Rare private offers")
    ui._visit("Автосалон")
    ui.list.find_child("buy",true,false).pressed.emit()
    trade.transact(story,"Автосалон","sell",trade.price(story,"Автосалон"))
    check(not story.business.needs_shell,"Registration mandatory for showroom")
    story.registry.data.region="77"
    story.registry.act(story,"issue")
    ui._visit("Автосалон")
    ui.list.find_child("sell",true,false).pressed.emit()
    check(story.business.needs_shell and story.business.first_sale,"Repeat dealer sale")
    ui.go("business")
    story.business_action("upgrade")
    hero.rubles=1000000
    story.business.level=3
    var c=story.firms.candidates(story)[0]
    story.firms.act(story,"Свалка","hire",c.name,"",c.price)
    for id in trade.COST:
        ui._visit(id) if id!="Рынок" else ui.go("business")
        ui.list.find_child("acquire",true,false).pressed.emit()
        trade.transact(story,id,"hire",-900)
        check(trade.owned.has(id) and not trade.staff.has(id) and not story.firms.can_staff(story,id),"No level one hire "+id)
    var copy = story.AutoTrade.new()
    copy.restore(story.capture().auto_trade)
    check(copy.owned.size()==trade.COST.size() and copy.last_private==1 and copy.advance(60)==0,"Save ownership, staff, private cooldown")
    check(copy.missing(story).is_empty(),"All prerequisites met")
    print("AUTO_TRADE_CHECK ",failures," failures")
    quit(1 if failures else 0)
