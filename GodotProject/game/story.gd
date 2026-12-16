extends Node3D
const Registry=preload("res://game/registry.gd")
var registry:=Registry.new()
const Career = preload("res://game/career.gd")
const Companies = preload("res://game/companies.gd")
var career := Career.new()
var firms := Companies.new()
const Fleet = preload("res://game/fleet.gd")
var fleet := Fleet.new()
const District = preload("res://game/district.gd")
var district := District.new()
const Saves=preload("res://game/save_store.gd")
const Regions=preload("res://game/regions.gd")
const Economy=preload("res://game/economy.gd")
const CarController=preload("res://game/car_controller.gd")
const SedanScene = preload("res://locations/scrapyard/salvage_sedan.glb")
signal calendar_changed
signal sound_requested(cue: String)
var sound_enabled := true
var economy:=Economy.new()
var save_timer:=0.0
var trade_feedback:=""
const Business = preload("res://locations/scrapyard/business.gd")
var business := Business.new()
# Empty in the walking scene. The town scene selects places directly.
const AutoTrade = preload("res://game/auto_trade.gd")
var trade := AutoTrade.new()
const Club = preload("res://game/container_club.gd")
var club := Club.new()
var reputation := 0
var drift_record := 0
var guided := true
var location := ""
signal business_changed
var market_ready:=false
var market_stall := -1
const SAVE_PATH="user://gal_progress_v1.json"
const DIALOGUE=[{"id":"intro_1","speaker":"Владелец свалки","text":"Ну чего стоишь? Работу ищешь?"},{"id":"intro_2","speaker":"Герой","text":"Скорее возможность начать. В кармане пусто, а пешком всю жизнь ходить не хочется."},{"id":"intro_3","speaker":"Владелец свалки","text":"Знакомая история. Я в твои годы тоже с голой задницей начинал. Один хороший человек тогда мне помог. Отблагодарить его так и не успел… Считай, пришло время вернуть кармический долг."},{"id":"intro_4","speaker":"Владелец свалки","text":"Приючу тебя на подработку. Свалка пока моя. Денег за смену не обещаю — всё, что соберёшь из этих кузовов, твоё. Первую машину сможешь продать бабушке."},{"id":"intro_5","speaker":"Герой","text":"И сколько я буду вам должен?"},{"id":"intro_6","speaker":"Владелец свалки","text":"Мне? Ничего. Когда сам на ноги встанешь, поможешь кому-нибудь другому."},{"id":"intro_7","speaker":"Владелец свалки","text":"И запомни одну вещь. В этой жизни можно заработать состояние, играя не по правилам. Только деньги иногда приходят быстрее, чем понимание их настоящей цены. А время, проведённое за решёткой, даже за миллиарды обратно не купишь."},{"id":"intro_8","speaker":"Владелец свалки","text":"Ладно, хватит философии. Вон первая куча. Дерзай, будущий миллионер!"}]
const PARTS={"engine":"Двигатель","suspension":"Подвеска","wheel":"Колесо","seat":"Сиденье","battery":"Аккумулятор","metal":"Металлолом","starter":"Стартер","radiator":"Радиатор","doors":"Комплект дверей",
    "radio":"Радиоприёмник","drill":"Дрель","tv":"Телевизор","ring":"Кольцо","chain":"Цепочка","cap":"Кепка","jacket":"Куртка"}
# Each pile has finite stock. Essential prototype parts are guaranteed across the three piles,
# but search order, condition and bonus scrap are randomized. Radiator and doors are market stock.
const LOOT=[["engine","wheel","metal"],["suspension","wheel","wheel","battery"],["seat","wheel","starter"]]
# Three or four finds per pile and game day in the location view. Market-only
# components stay on the market. Surplus usable parts provide the early income.
const YARD_LOOT = [
    ["wheel","wheel","wheel","metal"], ["seat","suspension","metal"],
    ["engine","wheel","metal"], ["metal","suspension","metal"],
    ["engine","suspension","metal"], ["starter","battery","battery","metal"]]
var pile_day := 1
const TRIAL_METERS := 50.0
const QUEST_REWARDS := {"trial":150, "deal":250}
var trial_meters := 0.0
var prologue_complete := false
var claimed: Dictionary = {}
const REQUIRED={"engine":1,"suspension":1,"wheel":4,"seat":1}
const COMPLETE={"engine":1,"suspension":1,"wheel":4,"seat":1,"battery":1,"starter":1,"radiator":1,"doors":1}
const PILES=[Vector3(3,0,-8),Vector3(8,0,-13),Vector3(8,0,-18)]
var profile: Dictionary={"name":"","region":"","outfit":0,"hair":0}
var items: Array=[]
var searched: Array=[]
var remaining: Dictionary={}
var installed: Array=[]
var carried: Dictionary={}
var next_item_id:=1
var chassis: Node3D
var door_panels: MeshInstance3D
var wheel_template: MeshInstance3D
var component_root: Node3D
var carry_root: Node3D
var stage:=0
var dialogue_index:=-1
var target:=""
var message:=""
var save_status:=""
var save_blocked:=false
var world: Node3D
var player: CharacterBody3D
var garage: Node3D
var targets: Dictionary={}
var grid:=AStarGrid2D.new()
func _ready() -> void:
    world=get_parent() as Node3D
    player=world.get_node("Player") as CharacterBody3D
    garage=world.get_node("GarageBlockout") as Node3D
    _make_yard()
    _make_market()
    _make_grid()
    _init_loot()
    if not DisplayServer.get_name()=="headless" and OS.get_cmdline_user_args().is_empty():
        _restore()
    _rebuild_car()
    _refresh_carry()
    print("STORY_READY piles=",remaining.size()," lines=8")
    print("ASSEMBLY_READY slots=8")
    print("ECONOMY_READY market=",market_ready)
    print("CAR_READY")
func hud() -> Control:
    return world.get_node("GameUI/HUD") as Control
func _mat(c: String) -> StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(c)
    m.roughness=.86
    return m
func _piece(parent: Node3D,mesh: Mesh,p: Vector3,c: String,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.mesh=mesh
    node.material_override=_mat(c)
    node.position=p
    node.rotation=rot
    parent.add_child(node)
    return node
func _box(parent: Node3D,p: Vector3,size_value: Vector3,c: String,rot: Vector3=Vector3.ZERO) -> void:
    var mesh:=BoxMesh.new()
    mesh.size=size_value
    _piece(parent,mesh,p,c,rot)
func _anchor(id: String,p: Vector3,caption: String,extent: Vector3,approach: Vector3) -> Node3D:
    var node: Node3D=CarController.new() if id=="BareChassis" else Node3D.new()
    node.name=id
    add_child(node)
    node.global_position=garage.to_global(p)
    node.global_rotation.y=garage.global_rotation.y
    var area:=Area3D.new()
    area.collision_layer=4
    area.collision_mask=0
    area.monitoring=false
    area.set_meta("interaction_id",id)
    node.add_child(area)
    var shape:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=extent
    shape.shape=box
    shape.position.y=extent.y*.5
    area.add_child(shape)
    var label:=Label3D.new()
    label.name="Caption"
    label.text=caption
    label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size=42
    label.pixel_size=.009
    label.outline_size=8
    label.modulate=Color("#fff0b0")
    label.position.y=extent.y+.30
    node.add_child(label)
    targets[id]={"node":node,"approach":approach}
    return node
func _make_yard() -> void:
    var owner:=_anchor("Owner",Vector3(7,0,-5),"Владелец свалки",Vector3(1.1,2.1,1.1),Vector3(6,0,-4))
    # Reuse the game's articulated original model, with workwear and gray hair.
    var original:=player.get("visual") as Node3D
    var body:=original.duplicate() as Node3D
    owner.add_child(body)
    body.position=Vector3.ZERO
    body.scale=Vector3(1.12,1.04,1.12)
    body.rotation.y=PI
    for part in body.find_children("*","MeshInstance3D",true,false):
        var mesh:=part as MeshInstance3D
        if String(mesh.name) in ["Hoodie","Shoulders","Sleeve","Hood","Pocket"]:
            mesh.material_override=_mat("#786044")
        elif String(mesh.name)=="Hair":mesh.material_override=_mat("#96928a")
    var rng:=RandomNumberGenerator.new()
    rng.seed=1601
    for i in range(PILES.size()):
        var p: Vector3=PILES[i]
        var pile:=_anchor("Pile"+str(i+1),p,"Куча хлама "+str(i+1),Vector3(3.0,1.5,2.8),p+Vector3(0,0,2.2))
        for j in range(16):
            var q:=Vector3(rng.randf_range(-1.1,1.1),rng.randf_range(.15,.55),rng.randf_range(-1,1))
            var rot:=Vector3(rng.randf_range(-.4,.4),rng.randf_range(-PI,PI),rng.randf_range(-.5,.5))
            _box(pile,q,Vector3(rng.randf_range(.35,.8),.19,rng.randf_range(.3,.7)),["#8b5943","#65706d","#b08a5a","#4c5454"][j%4],rot)
        for j in range(3):
            var tire:=TorusMesh.new()
            tire.inner_radius=.20
            tire.outer_radius=.35
            tire.rings=18
            tire.ring_segments=8
            _piece(pile,tire,Vector3(-.8+j*.7,.40,.65), "#292b2d",Vector3(.4,j*.7,.3))
        var blocker:=StaticBody3D.new()
        pile.add_child(blocker)
        var shape:=CollisionShape3D.new()
        var box:=BoxShape3D.new()
        box.size=Vector3(2.5,1.0,2.3)
        shape.shape=box
        shape.position.y=.50
        blocker.add_child(shape)
    # First chassis is a visible story prop, not yet an assembled/driveable car.
    chassis=_anchor("BareChassis",Vector3(-5,0,-6),"Первая машина",Vector3(1.95,1.8,4.1),Vector3(-2,0,-6))
    if world.has_node("GameUI/Locations"):
        chassis.look_at(garage.to_global(Vector3(5.5,0,0)))
    chassis.call("setup",self,player,world)
    var collision:=CollisionShape3D.new()
    var bounds:=BoxShape3D.new()
    bounds.size=Vector3(1.75,1.23,3.8)
    collision.shape=bounds
    collision.position.y=.845
    chassis.add_child(collision)
    var sedan := SedanScene.instantiate() as Node3D
    sedan.name = "SalvageSedan"
    chassis.add_child(sedan)
    door_panels = sedan.get_node("Doors")
    wheel_template = sedan.get_node("WheelTemplate")
    wheel_template.hide()
    component_root=Node3D.new()
    component_root.name="InstalledParts"
    chassis.add_child(component_root)
    carry_root=Node3D.new()
    carry_root.name="CarriedPart"
    player.add_child(carry_root)
    carry_root.position=Vector3(0,1.0,-.52)
func _make_market() -> void:
    var district:=world.get_node_or_null("Districts/parts_market_lv5") as Node3D
    if district==null:return
    var marker:=district.find_child("TraderCounter",true,false) as Node3D
    if marker==null:return
    var approach_world:=marker.global_position
    var local:=garage.to_local(approach_world)
    var anchor:=_anchor("Market",local,"Рынок запчастей",Vector3(2.4,2.4,2.4),local)
    anchor.global_rotation.y=district.global_rotation.y
    market_ready=true
# Roadside loading points, plus the market forecourt for drivers who park inside.
const DELIVERY = {"Рынок":Vector3(-64.1,.1,21.6),"Переработка":Vector3(-.86,.1,-35.27)}

func delivery_point(site:String) -> Vector3:
    if site=="Рынок":
        var market:=world.get_node_or_null("Districts/parts_market_lv5") as Node3D
        if market:
            var counter:=market.find_child("TraderCounter",true,false) as Node3D
            if counter:
                var front:=counter.global_position-market.global_position
                front.y=0.
                var point:=counter.global_position+front.normalized()*1.7
                point.y=.1
                return point
    if site=="Переработка":
        var plant:=world.get_node_or_null("Districts/recycling_plant_lv5") as Node3D
        if plant:
            var unload:=plant.find_child("TruckUnload",true,false) as Node3D
            if unload:return unload.global_position
    return DELIVERY[site]
func car_at_delivery(site:String,reach:float=5.5) -> bool:
    if stage<=0 or business.needs_shell or chassis.water.active or absf(chassis.speed)>.3:return false
    var pos:Vector3=chassis.global_position
    if not DELIVERY.has(site):return false
    if site=="Рынок":
        var market:=world.get_node_or_null("Districts/parts_market_lv5") as Node3D
        if market:
            var front:Vector3=delivery_point(site)-market.global_position
            front.y=0.
            if (pos-market.global_position).dot(front.normalized())<3.8:return false
        return pos.distance_to(delivery_point(site))<reach
    return pos.distance_to(delivery_point(site))<5.5

func at_market() -> bool:
    if not location.is_empty():return location == "market"
    if not market_ready or not targets.has("Market"):return false
    var point: Vector3=garage.to_global(targets["Market"]["approach"])
    return player.global_position.distance_to(point)<2.0
func _process(delta: float) -> void:
    if location == "intro":return
    if location in ["title","jail"]:return
    if str(profile.get("name","")).is_empty():return
    if location.is_empty() and not bool(player.get("controls_enabled")):return
    firms.tick(self,delta*economy.speed)
    district.food_tick(delta*economy.speed)
    var before:=economy.day()
    var changed_day:=economy.advance(delta)
    if changed_day:
        _init_loot()
        registry.day(self)
        career.daily(self)
        firms.rollover(self)
        calendar_changed.emit()
        var years:=floori(float(economy.day()-1)/365.0)-floori(float(before-1)/365.0)
        if years>0:player.set("age",int(player.get("age"))+years)
        _save()
    save_timer+=delta
    if save_timer>=30.0:
        save_timer=0.0
        _save()
func set_time_speed(value: int) -> void:
    if value in [1,2,4]:
        economy.speed=value
        _save()
func stall_accepts(id: String) -> bool:
    if id=="metal":return false
    if location!="market":return true
    return market_stall>=0 and market_stall<Economy.STALLS.size() and id in Economy.STALLS[market_stall]

func market_catalog() -> Array:
    var rows: Array=[]
    for id in Economy.CATALOG:
        if not stall_accepts(id):continue
        rows.append({"id":id,"name":PARTS[id],"price":career.price(self,id),"condition":economy.condition(id),"stock":economy.available(id)})
    return rows
func market_sale_price(item: Dictionary) -> int:
    return 0 if item.id=="metal" else economy.sell_price(item)
func _trade_allowed() -> bool:
    if save_blocked:
        trade_feedback="Сохранение недоступно."
        return false
    if stage==0:
        trade_feedback="Сначала поговори с владельцем свалки."
        return false
    if not at_market():
        trade_feedback="Подойди к рынку запчастей."
        return false
    return true
func buy_part(id: String,quoted_price: int) -> bool:
    if id in COMPLETE and not car_at_delivery("Рынок"):
        trade_feedback="За запчастями нужно приехать на машине."
        return false
    if not _trade_allowed():return false
    if not stall_accepts(id):
        trade_feedback="Этот товар продают за другим прилавком."
        return false
    var price:=career.price(self,id)
    var balance:=int(player.get("rubles"))
    if price<=0 or price!=quoted_price or economy.available(id)<=0:
        trade_feedback="Предложение изменилось или товар закончился."
        return false
    if balance<price:
        trade_feedback="Не хватает "+str(price-balance)+" ₽."
        return false
    var item: Dictionary={"uid":str(next_item_id),"id":id,"name":PARTS[id],"condition":economy.condition(id),"source":"market"}
    var old_economy:=economy.snapshot()
    var old_uid:=next_item_id
    next_item_id+=1
    items.append(item)
    economy.bought[id]=int(economy.bought.get(id,0))+1
    economy.record("buy",item,-price)
    player.set("rubles",balance-price)
    if not _save():
        items.pop_back()
        next_item_id=old_uid
        economy.restore(old_economy)
        player.set("rubles",balance)
        trade_feedback="Покупка отменена: не удалось сохранить."
        return false
    sound_requested.emit("buy")
    trade_feedback="Куплено: "+str(item["name"])+" за "+str(price)+" ₽."
    return true
func sell_part(uid: String,quoted_price: int) -> bool:
    if not _trade_allowed():return false
    for i in range(items.size()):
        var item: Dictionary=items[i]
        if str(item.get("uid",""))!=uid:continue
        if not stall_accepts(item.id):
            trade_feedback="Здесь не принимают этот товар."
            return false
        var price:=economy.sell_price(item)
        if price<=0 or quoted_price!=price:
            trade_feedback="Цена изменилась."
            return false
        var old_economy:=economy.snapshot()
        var balance:=int(player.get("rubles"))
        items.remove_at(i)
        economy.record("sell",item,price)
        player.set("rubles",balance+price)
        var daily_before := career.data.duplicate(true)
        career.event(self,"scrap")
        if not _save():
            career.data=daily_before
            items.insert(i,item)
            economy.restore(old_economy)
            player.set("rubles",balance)
            trade_feedback="Продажа отменена: не удалось сохранить."
            return false
        sound_requested.emit("sell")
        trade_feedback="Продано: "+str(item["name"])+" за "+str(price)+" ₽."
        return true
    trade_feedback="Предмет уже продан или находится в руках."
    return false
func _make_grid() -> void:
    # Meter-based local yard routing, with clearance for the hero capsule.
    grid.region=Rect2i(-12,-20,25,20)
    grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    for x in range(-12,13):
        for z in range(-20,0):
            var cell:=Vector2i(x,z)
            var solid:=x<=1 and z<=-12
            solid=solid or (absf(x+5)<2 and absf(z+6)<3)
            for p in PILES:
                solid=solid or (absf(x-p.x)<2.0 and absf(z-p.z)<1.9)
            if solid:grid.set_point_solid(cell)
func _local_cell(p: Vector3) -> Vector2i:
    return Vector2i(roundi(p.x),roundi(p.z))
func _route(from: Vector3,to: Vector3) -> Array[Vector3]:
    var out: Array[Vector3]=[]
    var a:=_local_cell(garage.to_local(from))
    var b:=_local_cell(to)
    if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):return out
    if grid.is_point_solid(a) or grid.is_point_solid(b):return out
    for cell in grid.get_id_path(a,b):
        out.append(garage.to_global(Vector3(cell.x,.05,cell.y)))
    if not out.is_empty():out.pop_front()
    return out
func target_position(id: String) -> Vector3:
    if id=="BareChassis":return chassis.to_global(Vector3(3,0,0))
    return garage.to_global(targets[id]["approach"])
func is_driving() -> bool:
    return is_instance_valid(chassis) and bool(chassis.get("driving"))
func enter_car() -> bool:
    return bool(chassis.call("enter"))
func component_condition(id: String) -> int:
    var result:=0
    for part: Dictionary in installed:
        if str(part["id"])==id:result=maxi(result,int(part["condition"]))
    return result
func damage_engine(amount: int) -> void:
    for part: Dictionary in installed:
        if str(part["id"])=="engine":part["condition"]=maxi(0,int(part["condition"])-amount)
func damage_car(amount: int) -> void:
    registry.data.clean=0.
    trade.prepared.clear()
    for part: Dictionary in installed:
        part["condition"]=maxi(0,int(part["condition"])-amount)
func request(id: String) -> bool:
    if is_driving() or not targets.has(id) or not bool(player.get("controls_enabled")):return false
    var end:=target_position(id)
    target=id
    if player.global_position.distance_to(end)<1.15:
        _arrive()
        return true
    player.call("set_destination",end)
    return true
func cancel() -> void:
    target=""
func _physics_process(_delta: float) -> void:
    if target.is_empty():return
    if not bool(player.get("controls_enabled")):
        cancel()
        return
    var end:=target_position(target)
    if player.global_position.distance_to(end)<.7:_arrive()
    elif not bool(player.get("has_destination")):cancel()
func _arrive() -> void:
    var id:=target
    target=""
    player.call("cancel_destination")
    if id=="Owner":
        if stage==0:
            dialogue_index=0
            hud().call("_open","Разговор")
        else:
            message="Покопайся в кучах — там ещё может быть что-нибудь полезное."
            hud().call("_open","Свалка")
    elif id=="Market":
        trade_feedback=""
        hud().call("_open","Рынок запчастей")
    elif id=="BareChassis" and stage>0:
        hud().call("_open","Сборка автомобиля")
    elif stage==0:
        message="Сначала поговори с владельцем свалки."
        hud().call("_open","Свалка")
    else:
        message=search(id)
        hud().call("_open","Свалка")
func advance_dialogue() -> void:
    if dialogue_index<0:return
    dialogue_index+=1
    if dialogue_index>=DIALOGUE.size():
        dialogue_index=-1
        if stage==0:
            stage=1
            _save()
        hud().call("_close")
    else:hud().call("_open","Разговор")
func _init_loot() -> void:
    var loot: Array = YARD_LOOT if world.has_node("GameUI/Locations") else LOOT
    pile_day = economy.day()
    remaining = {}
    var pool: Array = []
    if world.has_node("GameUI/Locations"):
        for batch in loot:pool.append_array(batch)
        pool.shuffle()
    for i in loot.size():
        var stock: Array = []
        if pool.is_empty():
            stock = loot[i].duplicate()
            stock.shuffle()
        else:
            for n in loot[i].size():stock.append(pool.pop_back())
        remaining["Pile%d" % (i+1)] = stock

func record_trip(distance: float) -> void:
    if is_driving():
        registry.data.active.meters+=distance
        registry.data.clean=registry.data.get("clean",0.)+distance
        if registry.data.clean>=500:registry.mark("clean")
    if is_driving() and can_roll():career.event(self,"trip",distance)
    if trial_meters >= TRIAL_METERS or not is_driving() or not can_roll():return
    trial_meters = clampf(trial_meters + distance,0,TRIAL_METERS)
    if trial_meters >= TRIAL_METERS:_save()

func quest_done(id: String) -> bool:
    if id=="trial":return trial_meters >= TRIAL_METERS
    return id=="deal" and business.first_sale

func claim_quest(id: String) -> bool:
    if save_blocked or claimed.has(id) or not quest_done(id):return false
    var old_economy := economy.snapshot()
    var balance := int(player.rubles)
    var reward: int = QUEST_REWARDS[id]
    claimed[id] = true
    player.rubles += reward
    economy.record("reward",{"name":"Обкатка" if id=="trial" else "Первая сделка"},reward)
    if _save():return true
    player.rubles = balance
    claimed.erase(id)
    economy.restore(old_economy)
    return false

func sell_selection(quotes: Dictionary) -> bool:
    if save_blocked or location!="storage" or stage==0 or quotes.is_empty():return false
    var batch: Array = []
    var total := 0
    for part in items:
        if not quotes.has(part.uid):continue
        var price := market_sale_price(part)
        if price <= 0 or price != quotes[part.uid]:return false
        total += price
        batch.append(part)
    if batch.size()!=quotes.size():return false
    var original := items.duplicate()
    var old_economy := economy.snapshot()
    var balance := int(player.rubles)
    for part in batch:
        items.erase(part)
        economy.record("sell",part,quotes[part.uid])
    player.rubles += total
    var daily_before := career.data.duplicate(true)
    career.event(self,"scrap")
    if _save():
        sound_requested.emit("sell")
        return true
    career.data=daily_before
    items = original
    economy.restore(old_economy)
    player.rubles = balance
    return false

func _restore_loot(data: Dictionary) -> void:
    _init_loot()
    # Pre-022 saves store only the three original piles. Preserve those remaining
    # finds and generate the new piles, without replenishing an exhausted pile.
    if int(data.get("pile_day",pile_day)) != pile_day:return
    var saved: Dictionary = data.get("remaining",{})
    for id in remaining:
        if saved.get(id) is Array:remaining[id] = saved[id].duplicate()

func first_trip() -> String:
    if stage==0 or business.first_sale or not trade.sellable(self):return ""
    for stop in ["Автомойка","Автосервис","Шиномонтаж"]:
        if not trade.prepared.has(stop):return stop
    return "Дом бабушки" if registry.data.done.has("first_dealer_referral") else "Автосалон"

func quest_title() -> String:
    match first_trip():
        "Автомойка":return "Помой машину"
        "Автосервис":return "Обслужи машину"
        "Шиномонтаж":return "Заедь на шиномонтаж"
        "Автосалон":return "Найди покупателя в автосалоне"
        "Дом бабушки":return "Продай машину бабушке"
    return "Первые детали" if not business.first_sale else "Развитие бизнеса"

func quest_text() -> String:
    match first_trip():
        "Автомойка":return "Помой кузов первой машины."
        "Автосервис":return "Заедь в бокс автосервиса и пройди обслуживание."
        "Шиномонтаж":return "Заедь на шиномонтаж и отбалансируй колёса."
        "Автосалон":return "Поезжай в автосалон и узнай, кто хочет купить машину."
        "Дом бабушки":return "Покупательница живёт неподалёку. Поезжай к её дому."
    if business.first_sale:return "Развивай своё дело и собирай следующие машины."
    if stage==0:return "Поговори с владельцем свалки."
    if stage==1:return "Обыщи одну из куч хлама."
    if installed_total()==total_slots():return "Первая машина полностью собрана. Садись за руль!"
    if can_roll():return "Можно ехать! Для надёжности купи радиатор и двери на рынке."
    if not carried.is_empty() or not items.is_empty():return "Подойди к кузову и нажми на доступную деталь, чтобы установить её."
    return "Собери первую машину: "+str(installed_total())+" / "+str(total_slots())+" деталей."
func search(id: String) -> String:
    if save_blocked:return save_status
    if stage==0 or not remaining.has(id):return "Поиск пока недоступен."
    if not carried.is_empty():return "Сначала отнеси деталь к кузову или убери её в инвентарь."
    var stock: Array=remaining[id]
    if stock.is_empty():return "На сегодня здесь всё. Новые находки появятся завтра."
    var prior_stock := stock.duplicate()
    var prior_searched := searched.duplicate()
    var prior_stage := stage
    var prior_progress := [player.get("xp"), player.get("level"), player.get("xp_goal")]
    # Swap within the day's finite supply, even if the player picks a different pile.
    var donor: Array = []
    var donor_index := -1
    if stage==1 and world.has_node("GameUI/Locations") and stock.back()!="wheel":
        for batch in remaining.values():
            if batch.has("wheel"):
                donor = batch
                donor_index = batch.find("wheel")
                donor[donor_index] = stock.back()
                stock[-1] = "wheel"
                break
    var part_id: String=stock.pop_back()
    var item: Dictionary={"uid":str(next_item_id),"id":part_id,"name":PARTS[part_id],"condition":randi_range(25,75),"source":id}
    next_item_id+=1
    items.append(item)
    if stock.is_empty() and not searched.has(id):searched.append(id)
    stage=2
    player.call("add_xp",10)
    var daily_before := career.data.duplicate(true)
    career.event(self,"find")
    if not _save():
        career.data=daily_before
        if donor_index>=0:donor[donor_index] = "wheel"
        remaining[id] = prior_stock
        searched = prior_searched
        stage = prior_stage
        next_item_id -= 1
        items.pop_back()
        player.set("level", prior_progress[1])
        player.set("xp_goal", prior_progress[2])
        player.set("xp", prior_progress[0])
        return save_status
    sound_requested.emit("search")
    return "Найдено: "+str(item["name"])+" · состояние "+str(item["condition"])+"%.\nПредмет в рюкзаке. Осталось находок: "+str(stock.size())+"."
func count_installed(id: String) -> int:
    var count:=0
    for part: Dictionary in installed:
        if str(part["id"])==id:count+=1
    return count
func installed_total() -> int:
    return installed.size()
func total_slots() -> int:
    var count:=0
    for id in COMPLETE:count+=int(COMPLETE[id])
    return count
func can_roll() -> bool:
    for id in REQUIRED:
        if count_installed(id)<int(REQUIRED[id]):return false
    return true
func drive_issue() -> String:
    var missing: PackedStringArray = []
    for id in REQUIRED:
        var count := count_installed(id)
        if count < int(REQUIRED[id]):
            missing.append("колёса (%d/4)" % count if id == "wheel" else str(PARTS[id]).to_lower())
    var issues: PackedStringArray = []
    if not missing.is_empty():issues.append("Не установлено: " + ", ".join(missing) + ".")
    if count_installed("engine") > 0 and component_condition("engine") <= 0:issues.append("Двигатель сломан.")
    return " ".join(issues)
func car_condition() -> int:
    if installed.is_empty():return 0
    var sum:=0
    for part: Dictionary in installed:sum+=int(part["condition"])
    return roundi(float(sum)/installed.size())
func assembly_text() -> String:
    var issue := drive_issue()
    return ("Можно ехать" if issue.is_empty() else issue)+" · "+str(installed_total())+"/"+str(total_slots())+"\nСостояние установленных деталей: "+str(car_condition())+"%"
func can_install(id: String) -> bool:
    return COMPLETE.has(id) and count_installed(id)<int(COMPLETE[id])
func at_chassis() -> bool:
    if not location.is_empty():return location == "yard" and stage > 0 and not business.needs_shell and not is_driving()
    if stage==0 or not targets.has("BareChassis"):return false
    return not is_driving() and player.global_position.distance_to(target_position("BareChassis"))<=1.3
func _installed_index(id: String,slot: int) -> int:
    for i in range(installed.size()):
        if str(installed[i]["id"])==id and int(installed[i].get("slot",-1))==slot:return i
    return -1
func _next_free_slot(id: String) -> int:
    for i in range(int(COMPLETE.get(id,0))):
        if _installed_index(id,i)<0:return i
    return -1
func _normalize_installed_slots() -> void:
    # Preserve new saves' exact wheel positions. Older saves used insertion order.
    var used: Dictionary={}
    for part: Dictionary in installed:
        var id:=str(part["id"])
        var occupied: Array=used.get(id,[])
        var slot:=int(part.get("slot",-1))
        if slot<0 or slot>=int(COMPLETE.get(id,0)) or slot in occupied:
            part.erase("slot")
            continue
        occupied.append(slot)
        used[id]=occupied
    for part: Dictionary in installed:
        if part.has("slot"):continue
        var id:=str(part["id"])
        var slot:=_next_free_slot(id)
        if slot>=0:part["slot"]=slot
func _best_candidate(id: String) -> Dictionary:
    var best: Dictionary={}
    for item: Dictionary in items:
        if str(item["id"])==id and (best.is_empty() or int(item["condition"])>int(best["condition"])):
            best=item
    # Compatibility with older saves in which one part was held in the hands.
    if not carried.is_empty() and str(carried["id"])==id and (best.is_empty() or int(carried["condition"])>int(best["condition"])):
        best=carried
    return best
func assembly_slots() -> Array:
    var slots: Array=[]
    for id in COMPLETE:
        for slot in range(int(COMPLETE[id])):
            var index:=_installed_index(id,slot)
            var current: Dictionary=installed[index] if index>=0 else {}
            var best:=_best_candidate(id)
            var available:=not best.is_empty() and (current.is_empty() or int(best["condition"])>int(current["condition"]))
            var name_value: String=PARTS[id]
            if id=="wheel":name_value+=" "+str(slot+1)
            slots.append({"id":id,"slot":slot,"name":name_value,"current":current,"candidate":best if available else {},"actionable":available and at_chassis()})
    return slots
func fit_from_inventory(id: String,slot: int,chosen_uid := "") -> bool:
    if save_blocked or not at_chassis() or not COMPLETE.has(id) or slot<0 or slot>=int(COMPLETE[id]):return false
    var index:=_installed_index(id,slot)
    # Each wheel retains its exact physical slot, even if fitted out of order.
    var candidate:=_best_candidate(id)
    if chosen_uid != "":
        candidate = {}
        for part in items + [carried]:
            if part.get("id","")==id and str(part.get("uid",""))==chosen_uid:
                candidate = part
                break
    if candidate.is_empty():return false
    if index>=0 and int(candidate["condition"])<=int(installed[index]["condition"]):return false
    var old_items:=items.duplicate(true)
    var old_installed:=installed.duplicate(true)
    var old_carried:=carried.duplicate(true)
    var old_xp:=int(player.get("xp"))
    var old_level:=int(player.get("level"))
    var old_goal:=int(player.get("xp_goal"))
    var uid:=str(candidate["uid"])
    var found:=false
    if not carried.is_empty() and str(carried["uid"])==uid:
        carried={}
        found=true
    else:
        for i in range(items.size()):
            if str(items[i]["uid"])==uid:
                items.remove_at(i)
                found=true
                break
    if not found:return false
    var fitted:=candidate.duplicate(true)
    fitted["slot"]=slot
    if index>=0:
        var removed: Dictionary=installed[index].duplicate(true)
        removed.erase("slot")
        items.append(removed)
        installed[index]=fitted
    else:
        installed.append(fitted)
        player.call("add_xp",5)
    var collection := fleet.snapshot()
    var rep := reputation
    var tokens: int = player.vossens
    fleet.award(self)
    var daily_before := career.data.duplicate(true)
    career.event(self,"fit")
    if not _save():
        career.data=daily_before
        fleet.restore(collection)
        reputation = rep
        player.vossens = tokens
        items=old_items
        installed=old_installed
        carried=old_carried
        player.set("level",old_level)
        player.set("xp_goal",old_goal)
        player.set("xp",old_xp)
        return false
    _rebuild_car()
    _refresh_carry()
    sound_requested.emit("fit")
    return true
func pick_up(uid: String) -> bool:
    if stage==0 or not carried.is_empty():return false
    for i in range(items.size()):
        var item: Dictionary=items[i]
        if str(item.get("uid",""))!=uid:continue
        if not can_install(str(item["id"])):return false
        carried=item
        items.remove_at(i)
        _refresh_carry()
        _save()
        return true
    return false
func put_away() -> void:
    if carried.is_empty():return
    items.append(carried)
    carried={}
    _refresh_carry()
    _save()
func install_carried() -> bool:
    if stage==0 or carried.is_empty():return false
    if not at_chassis():return false
    var id:=str(carried["id"])
    if not can_install(id):return false
    var slot:=_next_free_slot(id)
    if slot<0:return false
    carried["slot"]=slot
    installed.append(carried)
    carried={}
    player.call("add_xp",5)
    _rebuild_car()
    _refresh_carry()
    _save()
    return true
func _clear_parts(node: Node3D) -> void:
    for child in node.get_children():
        node.remove_child(child)
        child.queue_free()
func _wheel(parent: Node3D,p: Vector3) -> void:
    var tire:=CylinderMesh.new()
    tire.top_radius=.32
    tire.bottom_radius=.32
    tire.height=.22
    tire.radial_segments=24
    _piece(parent,tire,p,"#292c2d",Vector3(0,0,PI/2))
    var rim:=CylinderMesh.new()
    rim.top_radius=.19
    rim.bottom_radius=.19
    rim.height=.235
    rim.radial_segments=16
    _piece(parent,rim,p,"#a2a3a0",Vector3(0,0,PI/2))
    for sign_value in [-1,1]:
        var hub:=CylinderMesh.new()
        hub.top_radius=.065
        hub.bottom_radius=.065
        hub.height=.025
        _piece(parent,hub,p+Vector3(sign_value*.125,0,0),"#41474a",Vector3(0,0,PI/2))
func _part_model(parent: Node3D,id: String,p: Vector3) -> void:
    match id:
        "wheel":_wheel(parent,p)
        "engine":
            _box(parent,p,Vector3(.62,.42,.67),"#737572")
            _box(parent,p+Vector3(0,.27,0),Vector3(.50,.13,.61),"#3b4347")
            for i in range(4):_box(parent,p+Vector3(.33,.07,-.24+i*.16),Vector3(.09,.15,.07),"#966044")
        "suspension":
            _box(parent,p,Vector3(1.30,.10,.12),"#55595a")
            for x in [-.48,.48]:
                var spring:=CylinderMesh.new()
                spring.top_radius=.08
                spring.bottom_radius=.08
                spring.height=.30
                _piece(parent,spring,p+Vector3(x,.07,0),"#a07e49")
        "seat":
            _box(parent,p,Vector3(.46,.13,.47),"#6b5444")
            _box(parent,p+Vector3(0,.27,.20),Vector3(.45,.46,.12),"#6b5444",Vector3(.1,0,0))
        "battery":_box(parent,p,Vector3(.28,.22,.21),"#383b3c")
        "starter":
            var starter:=CylinderMesh.new()
            starter.top_radius=.10
            starter.bottom_radius=.10
            starter.height=.27
            _piece(parent,starter,p,"#7c807e",Vector3(0,0,PI/2))
        "radiator":
            _box(parent,p,Vector3(.65,.42,.09),"#555f62")
            for i in range(9):_box(parent,p+Vector3(0,-.18+i*.045,-.06),Vector3(.60,.016,.025),"#949b9c")
        "doors":_box(parent,p,Vector3(.08,.51,.91),"#9e6d4c")
func _rebuild_car() -> void:
    chassis.visible = not business.needs_shell
    chassis.set_collision_layer_value(1, chassis.visible)
    fleet.refresh(self)
    door_panels.visible = count_installed("doors") > 0
    _clear_parts(component_root)
    if fleet.model!=0:return
    chassis.get_node("SalvageSedan/Seats").visible=count_installed("seat")>0
    var positions:=Fleet.CLASSIC_HUBS
    for part: Dictionary in installed:
        var id:=str(part["id"])
        match id:
            "wheel":
                var wheel_slot:=int(part.get("slot",-1))
                if wheel_slot>=0 and wheel_slot<positions.size():
                    var pivot:=Node3D.new()
                    pivot.name="WheelSteer"+str(wheel_slot)
                    pivot.position=positions[wheel_slot]
                    pivot.set_meta("slot",wheel_slot)
                    component_root.add_child(pivot)
                    var spin:=Node3D.new()
                    spin.name="Spin"
                    pivot.add_child(spin)
                    var wheel := MeshInstance3D.new()
                    wheel.mesh = wheel_template.mesh
                    if wheel_slot%2==1:wheel.rotation.y=PI
                    spin.add_child(wheel)
            "engine":_part_model(component_root,id,Vector3(0,.49,-1.22))
            "suspension":
                _part_model(component_root,id,Vector3(0,.23,-1.25))
                _part_model(component_root,id,Vector3(0,.23,1.25))
            "battery":_part_model(component_root,id,Vector3(.49,.65,-1.05))
            "starter":_part_model(component_root,id,Vector3(.29,.50,-.88))
            "radiator":_part_model(component_root,id,Vector3(0,.65,-1.65))
func _refresh_carry() -> void:
    _clear_parts(carry_root)
    if not carried.is_empty():
        _part_model(carry_root,str(carried["id"]),Vector3.ZERO)
        carry_root.scale=Vector3(.55,.55,.55)

func set_profile(name_value: String,region: String,outfit: int,hair: int) -> bool:
    var cleaned:=name_value.strip_edges()
    if cleaned.length()<2 or cleaned.length()>32:return false
    var code:=Regions.canonical(region)
    if code.is_empty():return false
    profile={"name":cleaned,"region":code,"outfit":posmod(outfit,4),"hair":posmod(hair,4)}
    player.call("apply_appearance",profile["outfit"],profile["hair"])
    _save()
    return true
func reset_progress() -> bool:
    if DisplayServer.get_name()!="headless":
        # Delete recovery files first; if a deletion fails the primary save is kept.
        for suffix in [".tmp",".bak",""]:
            var path: String=SAVE_PATH+suffix
            if FileAccess.file_exists(path):
                var err:=DirAccess.remove_absolute(path)
                if err!=OK:
                    save_status="Не удалось удалить сохранение. Попробуй ещё раз."
                    return false
    registry=Registry.new()
    profile={"name":"","region":"","outfit":0,"hair":0}
    items=[]
    searched=[]
    installed=[]
    carried={}
    stage=0
    dialogue_index=-1
    next_item_id=1
    trial_meters = 0.0
    prologue_complete=false
    claimed.clear()
    business=Business.new()
    trade.restore({})
    career = Career.new()
    firms = Companies.new()
    fleet = Fleet.new()
    district = District.new()
    club = Club.new()
    reputation = 0
    drift_record = 0
    guided = true
    economy=Economy.new()
    calendar_changed.emit()
    save_timer=0.0
    trade_feedback=""
    target=""
    message=""
    save_blocked=false
    save_status=""
    _init_loot()
    chassis.call("reset_car")
    _rebuild_car()
    _refresh_carry()
    player.call("cancel_destination")
    player.position=player.get("spawn")
    player.set("last_safe",player.position)
    player.velocity=Vector3.ZERO
    for pair in [["age",18],["level",1],["xp",0],["xp_goal",100],["rubles",0],["vossens",20]]:
        player.set(pair[0],pair[1])
    player.call("apply_appearance",0,0)
    world.set("_focus",Vector2(player.position.x,player.position.z))
    world.set("_distance",38.0)
    return true
func capture() -> Dictionary:
    return {"prologue_complete":prologue_complete,"registry":registry.data.duplicate(true),"career":career.data.duplicate(true),"firms":firms.snapshot(),"fleet":fleet.snapshot(),"district":district.state,"club":club.snapshot(),"reputation":reputation,"drift_record":drift_record,"guided":guided,"auto_trade":trade.snapshot(),"drive_distance":world.drive_distance,"sound_enabled":sound_enabled,"trial_meters":trial_meters,"claimed":claimed.duplicate(),"version":Saves.VERSION,"business":business.snapshot(),"car":chassis.call("snapshot"),"economy":economy.snapshot(),"pile_day":pile_day,"remaining":remaining.duplicate(true),"installed":installed.duplicate(true),"carried":carried.duplicate(true),"next_item_id":next_item_id,"profile":profile.duplicate(true),"stage":stage,"items":items.duplicate(true),"searched":searched.duplicate(),"stats":{"age":player.get("age"),"level":player.get("level"),"xp":player.get("xp"),"xp_goal":player.get("xp_goal"),"rubles":player.get("rubles"),"vossens":player.get("vossens")}}
func _save() -> bool:
    if save_blocked:
        save_status="Сохранение недоступно: файл более новой версии."
        return false
    registry.progress(self)
    var legend: bool = reputation>=10000 and not career.data.legend
    if legend:
        career.data.legend=true
        player.vossens+=100
    if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().is_empty():return true
    var err:=Saves.write(SAVE_PATH,capture())
    if err!=OK and legend:
        career.data.legend=false
        player.vossens-=100
    save_status="Прогресс сохранён" if err==OK else "Не удалось сохранить прогресс."
    return err==OK
func _restore() -> void:
    var data:=Saves.read(SAVE_PATH)
    if bool(data.get("unsupported",false)):
        save_blocked=true
        save_status="Сохранение из более новой версии."
        return
    if data.is_empty():return
    prologue_complete = bool(data.get("prologue_complete",true))
    sound_enabled = bool(data.get("sound_enabled",true))
    world.drive_distance = clampf(float(data.get("drive_distance",world.DRIVE_DEFAULT_DISTANCE)),world.DRIVE_MIN_DISTANCE,world.MAX_DISTANCE)
    trial_meters = clampf(float(data.get("trial_meters",0)),0,TRIAL_METERS)
    claimed = data.get("claimed",{}) if data.get("claimed") is Dictionary else {}
    fleet.restore(data.get("fleet",{}))
    district.restore(data.get("district",{}))
    club.restore(data.get("club",{}))
    reputation = maxi(0,int(data.get("reputation",0)))
    drift_record = maxi(0,int(data.get("drift_record",0)))
    guided = bool(data.get("guided",true))
    trade.restore(data.get("auto_trade",{}))
    business.restore(data.get("business", {}))
    if data.has("career"):career.data=data.career
    if data.has("firms"):firms.restore(data.firms)
    else:firms.migrate(self)
    registry.data.merge(data.get("registry",{}),true)
    profile=data["profile"]
    if registry.data.region=="":registry.data.region=Regions.canonical(profile.get("region",""))
    economy.restore(data.get("economy",{}))
    chassis.call("restore",data.get("car",{}))
    stage=clampi(int(data.get("stage",0)),0,2)
    items=data["items"]
    searched=data["searched"]
    _restore_loot(data)
    installed=data.get("installed",[])
    _normalize_installed_slots()
    carried=data.get("carried",{})
    next_item_id=maxi(1,int(data.get("next_item_id",1)))
    var stats: Dictionary=data["stats"]
    for key in ["age","level","xp","xp_goal","rubles","vossens"]:
        if stats.has(key):player.set(key,maxi(0,int(stats[key])))
    if not data.has("fleet") and not business.needs_shell and installed_total()==total_slots():
        fleet.credited = installed.any(func(part):return part.get("source","") in ["used","club"])
        fleet.award(self)
    player.call("normalize_xp")
    player.call("apply_appearance",int(profile.get("outfit",0)),int(profile.get("hair",0)))

func business_action(action: String,choice := -1) -> String:
    if save_blocked or location != "yard" or stage == 0:
        return "Сейчас это действие недоступно."
    var balance := int(player.get("rubles"))
    var before := business.snapshot()
    var old_economy := economy.snapshot()
    var amount := 0
    var label := ""
    var old_registry:=registry.data.duplicate(true)
    var prior_fleet := fleet.snapshot()
    var prior_rep := reputation
    match action:
        "shell","shell1","shell2":
            var tier := ["shell","shell1","shell2"].find(action)
            if not fleet.unlocked(tier):return "Собери 10 авто предыдущего класса."
            amount = -Fleet.PRICES[tier]
            if not business.needs_shell or balance+amount<0:return "Нет места или не хватает рублей."
            if choice>=0:
                if tier!=2 or career.rank(self)<5 or not choice in fleet.shell_pool(tier):return "Выбор недоступен"
                fleet.choose(choice,false)
            else:fleet.draw(tier)
            registry.new_car("Свалка")
            business.needs_shell = false
            if registry.data.done.has("first_sale_lesson"):registry.mark("second_shell_bought")
            label = "Кузов · "+Fleet.NAMES[fleet.model]
        "upgrade":
            if business.level>0:return "Закажи стройтехнику в управлении свалкой."
            if not business.first_sale:return "Сначала продай первую машину."
            amount = -Business.PRICES[business.level]
            if balance + amount < 0:return "Не хватает рублей."
            business.level += 1
            reputation+=50
            label = "Свалка · ур. %d" % business.level
        "hire":return "Найм в управлении с уровня 3."
        "delivery":
            if business.level < 1:return "Сначала выкупи участок."
            amount = -Business.DELIVERY_PRICE
            if balance + amount < 0:return "Не хватает рублей."
            business.stock += Business.DELIVERY_SIZE
            label = "Поставка кузовов"
        "work":
            if business.crew:return "Пост занят механиком."
            amount = business.dismantle()
            if amount == 0:return "Нужна поставка кузовов."
            label = "Проданы извлечённые запчасти"
        "scrap":return "Сдай металл на заводе переработки"
        _:return "Неизвестное действие."
    registry.mark(action)
    economy.record("sell" if amount > 0 else "buy", {"name":label}, amount)
    player.set("rubles", balance + amount)
    if not _save():
        reputation=prior_rep
        registry.data=old_registry
        fleet.restore(prior_fleet)
        business.restore(before)
        economy.restore(old_economy)
        player.set("rubles", balance)
        return save_status
    sound_requested.emit("sell" if amount>0 else "buy")
    if action.begins_with("shell"):_rebuild_car()
    business_changed.emit()
    return label

func first_buyer_point() -> Vector3:
    var home:=world.get_node("East/Cottage") as Node3D
    return home.to_global(Vector3(0,.1,6.5))

func first_buyer_near() -> bool:
    if business.needs_shell or chassis.water.active or absf(chassis.speed)>.3:return false
    return chassis.global_position.distance_to(first_buyer_point())<=5.5

func sell_first_car(return_change: bool) -> bool:
    if save_blocked or location != "yard" or business.first_sale or not trade.sellable(self):return false
    if first_trip()!="Дом бабушки" or is_driving() or not first_buyer_near():return false
    var parts := installed.duplicate(true)
    var old_economy := economy.snapshot()
    var balance := int(player.get("rubles"))
    var old_registry:=registry.data.duplicate(true)
    var prep:=trade.prepared.duplicate()
    registry.sold(self,"Бабушка")
    trade.prepared.clear()
    var price := 2500 if return_change else 25000
    var old_car: Dictionary = chassis.snapshot()
    chassis.reset_car()
    installed.clear()
    business.needs_shell = true
    business.first_sale = true
    registry.mark("first_sale_lesson")
    business.sentence_pending = not return_change
    player.set("rubles", balance + price)
    economy.record("sell", {"name":"Первая машина"}, price)
    var old_rep := reputation
    reputation+=40
    if not _save():
        reputation=old_rep
        installed = parts
        chassis.restore(old_car)
        business.needs_shell = false
        registry.data=old_registry
        trade.prepared=prep
        business.first_sale = false
        business.sentence_pending = false
        economy.restore(old_economy)
        player.set("rubles", balance)
        return false
    _rebuild_car()
    sound_requested.emit("sell")
    business_changed.emit()
    return true


func install_used_car(quality: int, source: String) -> void:
    for part in COMPLETE:
        for slot in COMPLETE[part]:
            installed.append({"id":part,"name":PARTS[part],"slot":slot,"condition":quality,"uid":str(next_item_id),"source":source})
            next_item_id += 1
    business.needs_shell = false

func earn_reputation(points: int) -> bool:
    if points<=0 or save_blocked:return false
    var daily_before := career.data.duplicate(true)
    career.event(self,"drift",points)
    reputation += points
    if _save():return true
    career.data=daily_before
    reputation -= points
    return false
