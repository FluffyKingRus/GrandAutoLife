extends SceneTree
const Econ=preload("res://game/economy.gd")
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
    var story:=world.get_node("Story")
    var player:=world.get_node("Player") as CharacterBody3D
    var yard:=world.get_node("GarageBlockout") as Node3D
    var econ: RefCounted=story.get("economy")
    check(bool(story.get("market_ready")),"Market marker exists")
    story.set("stage",1)
    var scrap: Dictionary={"uid":"test-scrap","id":"metal","name":"Металлолом","condition":25}
    story.get("items").append(scrap)
    var quote:=int(econ.call("sell_price",scrap))
    check(not bool(story.call("sell_part","test-scrap",quote)),"No remote sale")
    var market: Dictionary=story.get("targets")["Market"]
    player.global_position=yard.to_global(market["approach"])
    check(bool(story.call("at_market")),"Market proximity")
    check(not bool(story.call("buy_part","radiator",int(econ.call("buy_price","radiator")))),"No negative balance")
    check(not story.sell_part(scrap.uid,quote),"Metal rejected")
    scrap.id="radio"
    scrap.name="Радио"
    quote=econ.sell_price(scrap)
    check(bool(story.call("sell_part","test-scrap",quote)),"Sell radio")
    check(not bool(story.call("sell_part","test-scrap",quote)),"No duplicate sale")
    check(int(player.get("rubles"))==quote,"Sale credits once")
    check(quote<int(econ.call("buy_price","radiator")),"One worn radio cannot finance a radiator")
    player.set("rubles",quote+1500)
    check(not story.buy_part("radiator",econ.buy_price("radiator")),"Player alone cannot collect parts")
    story.chassis.global_position=story.DELIVERY["Рынок"]
    var sum:=0
    for id in ["radiator","doors"]:
        var price:=int(econ.call("buy_price",id))
        check(bool(story.call("buy_part",id,price)),"Buy "+id)
        sum+=price
    check(int(player.get("rubles"))==quote+1500-sum,"Purchases debit balance")
    check(story.get("items").size()==2,"Parts received")
    check(econ.get("journal").size()==3,"Transaction history")
    var p:=int(econ.call("buy_price","radiator"))
    econ.call("advance",240.0)
    check(int(econ.call("day"))==2 and int(econ.call("buy_price","radiator"))!=p,"Daily price changes")
    check(int(econ.call("available","radiator"))==2,"Daily restock")
    var save: Dictionary=story.call("capture")
    var copy:=Econ.new()
    copy.restore(save["economy"])
    check(copy.day()==2 and copy.journal.size()==3,"Economy restored")
    scrap.id="metal"
    for day in range(1,100):
        copy.seconds=(day-1)*240.0
        for quality in [0,25,75,100]:
            scrap.condition=quality
            var value:=copy.sell_price(scrap)
            check(value==0 and copy.buy_price("metal")==0,"No metal quotes on market")
    story.call("reset_progress")
    check(int(player.get("rubles"))==0 and int(story.get("economy").call("day"))==1,"Economy reset")
    print("ECONOMY_CHECK ",failures," failures")
    quit(1 if failures else 0)
