extends RefCounted
## Single implementation; the Locations node owns ephemeral screen state.


static func run_club_action(ui, action: String, slot: int) -> void:
    if ui.busy or ui.page!="club":return
    if action=="open" and ui.story.club.opened!=ui.story.club.turn:slot=randi_range(ui.story.club.opened,ui.story.club.lots.size()-1)
    if not ui.story.club.play(ui.story,action,slot):
        ui._notice("Проверь баланс и сохранение")
        return
    ui.result = ""
    if action=="take":ui.result = "Приз доставлен во двор"
    if action=="sell":ui.result = "Машина продана"
    ui._render()
    if action=="open":
        var doors = ui.frame.get_node("Doors")
        doors.opening = 0.0
        ui.frame.get_node("Doors").create_tween().tween_property(doors,"opening",1.0,.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        var next = ui.list.find_child("OpenLot",true,false)
        if next:
            next.disabled = true
            var delay: Tween = next.create_tween()
            delay.tween_interval(.85)
            delay.tween_callback(next.set.bind("disabled",false))

static func run_daily_claim(ui, id: String) -> void:
    ui.story.career.claim(ui.story,id)
    ui._render()

static func run_registry(ui, action:String,arg:Variant=0):
    var msg:String=ui.story.registry.act(ui.story,action,arg)
    var spin=action in ["digits","letters","all"]
    if spin:ui.roll_mode=action
    ui.rolling=spin and msg.contains("·")
    if action=="issue" and ui.page=="site" and ui.story.registry.data.active.issued:
        ui.go("registry")
        return
    if action=="release" and ui.story.registry.data.jail=="":
        ui._locate(Vector3(99,0,-46))
        return
    if action in ["select","store","park","redeem"] and msg.begins_with("Готово"):
        if action=="redeem":
            var civic=ui.world.get_node_or_null("Civic")
            if civic:civic.sync()
        ui.go("park")
    ui.result=msg
    ui._render()

static func run_choose_roll(ui, mode:String) -> void:
    ui.roll_mode=mode
    ui._render()

static func run_pay_mode(ui, k:String):
    ui.pay=k
    ui._render()

static func run_expand(ui, i:int):
    ui.expanded=i if ui.expanded!=i else -1
    ui._render()

static func run_guide(ui, k:String):
    if k.begins_with("visit"):ui._visit(k.substr(5))
    elif k.begins_with("own"):ui.go("business")
    elif k in ["watch","open","join","draw","show"]:ui.go("club")
    elif k in ["intro","find"]:ui.enter_yard()
    elif k in ["park","pair","select","inspect","box","stored"]:ui.go("park")
    elif k in ["issue","saveplate","spin","gold"]:ui.go("registry")
    elif k in ["sellplate","special"]:ui.go("special")
    elif k in ["lift","hire","shift","train","workbench"] and ui.story.business.level>0:ui._manage("Свалка")
    elif k in ["yard","delivery","work","expand","manager","empire"]:ui.go("business")
    elif k in ["scrap","ship","rail"]:ui._visit("Переработка")
    elif k=="dealer":ui._visit("Автосалон")
    elif k=="first":ui._visit("Дом бабушки")
    elif k in ui.story.trade.PREP:ui._visit(k)
    elif k=="tune":ui._visit("Гаражи")
    elif k=="home":ui._visit("Дом игрока")
    elif k=="redeem":ui.go("impound")
    else:ui.go("garage")

static func run_skip_club(ui):
    var club=ui.story.club
    while club.opened<club.lots.size() and (club.spectator or club.opened!=club.turn):
        if not club.play(ui.story,"open",randi_range(club.opened,club.lots.size()-1)):break
    ui._render()

static func run_toggle_guide(ui) -> void:
    ui.story.guided = not ui.story.guided
    if not ui.story._save():ui.story.guided = not ui.story.guided
    ui._render()

