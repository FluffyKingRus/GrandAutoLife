extends RefCounted
## The six hit areas and their signs share the illustration's coordinate space.
const BACKDROP = preload("res://locations/market/market.png")
const LABELS := ["Запчасти","Инструменты","Техника","Украшения","Одежда","Особые товары"]
const SIGN_Y := [304,527,769]

static func build(ui) -> void:
    if ui.story.market_stall>=0:
        _counter(ui)
        return
    var scene := TextureRect.new()
    scene.name = "TradingRow"
    scene.texture = BACKDROP
    scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.frame.add_child(scene)
    scene.size = ui.FRAME
    scene.set_meta("anchor",.5)
    for i in LABELS.size():
        var center := 162 if i%2==0 else 478
        var y: int = SIGN_Y[i/2]
        var area: Button = ui._button(scene,"",ui._stall.bind(i))
        area.name = "Stall"+str(i)
        area.accessibility_name = LABELS[i]
        area.flat = true
        area.position = Vector2(center-148,y-155)
        area.size = Vector2(296,212)
        area.modulate = Color.TRANSPARENT
        var sign: Button = ui._button(scene,LABELS[i],ui._stall.bind(i))
        sign.name = "Sign"+str(i)
        sign.add_theme_font_size_override("font_size",22)
        sign.size = Vector2(242,60)
        sign.position = Vector2(center-121,y)
        sign.add_theme_stylebox_override("normal",ui.Metal.skin("key"))
        if i==5:
            sign.text = "Особые товары" if ui.story.registry.special(ui.story) else "Закрыто · ур. 2"
            sign.add_theme_color_override("font_color",Color("#cfbfde"))
    var title: Label = ui._text(ui._panel(Rect2(164,86,312,51)),"Торговый ряд",25)
    if ui.story.stage>0:ui._at("К машине",Rect2(479,86,154,56),ui._open_garage).add_theme_font_size_override("font_size",19)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ui._head("‹ Назад",ui.market_return)

# Keep the entire shopfront tappable on compact phones. A taller screen has
# room for an expanded portrait of the current vendor above the offers.
static func layout(ui, extra: float) -> void:
    var scene: Control = ui.frame.get_node_or_null("TradingRow")
    if scene:
        var extension := minf(150.0,extra*.4)
        scene.position.y = (extra-extension)*.5
        scene.scale.y = 1.0+extension/960.0
        return
    var banner: TextureRect = ui.frame.get_node_or_null("Vendor")
    if not banner:return
    var height := minf(330.0,extra*.8) if extra>160 else 0.0
    banner.visible = height>0
    banner.size.y = height
    for node in ui.frame.get_children():
        if node.has_meta("below_vendor"):
            node.position.y = float(node.get_meta("layout_y"))+height
    ui.sheet.get_parent().size.y = 466.0+extra-height

static func _counter(ui) -> void:
    var story = ui.story
    var index: int = story.market_stall
    ui._head("‹ Рынок","market",ui._stall.bind(-1))
    var portrait := AtlasTexture.new()
    portrait.atlas = BACKDROP
    portrait.region = Rect2(26+(index%2)*506,[248,605,980][index/2],464,300)
    var banner := TextureRect.new()
    banner.name = "Vendor"
    banner.texture = portrait
    banner.position = Vector2(16,90)
    banner.size = Vector2(608,0)
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    ui.frame.add_child(banner)
    var header: PanelContainer = ui._panel(Rect2(16,98,608,74))
    var label: Label = ui._text(header,LABELS[index],30)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.modulate = Color("#ffce64")
    var buy: Button = ui._at("Купить",Rect2(16,186,298,66),ui._trade_mode.bind(false),not ui.selling)
    var sell: Button = ui._at("Продать",Rect2(326,186,298,66),ui._trade_mode.bind(true),ui.selling)
    ui._card(Rect2(16,266,608,466),"Со склада" if ui.selling else "В наличии сегодня")
    for node in [header,buy,sell,ui.sheet.get_parent()]:node.set_meta("below_vendor",true)
    if index==0 and not ui.selling and not story.car_at_delivery("Рынок"):
        ui._text(ui.list,"За запчастями нужно приехать на машине. Остановись у въезда на рынок.",23)
        ui._button(ui.list,"Поехать на рынок",ui._parts_market,true)
        return
    var offers: Array = story.items if ui.selling else story.market_catalog()
    var basket: Dictionary = story.career.basket(story)
    if index==0 and not ui.selling and story.stage>0:
        if basket.total>0:
            ui._text(ui.list,"Не хватает · "+basket.names,20)
            var all_parts: Button = ui._button(ui.list,"Купить комплект · %d ₽" % basket.total,ui._basket.bind(basket),true)
            if not basket.available:
                all_parts.text = "Часть товара будет завтра"
                all_parts.disabled = true
        elif not story.business.needs_shell:ui._button(ui.list,"К сборке",ui._open_garage,true)
    var count := 0
    for offer in offers:
        var id: String = offer.id
        if not story.stall_accepts(id):continue
        count += 1
        var price: int = story.market_sale_price(offer) if ui.selling else offer.price
        var key := str(offer.uid) if ui.selling else id
        var row := HBoxContainer.new()
        ui.list.add_child(row)
        row.add_theme_constant_override("separation",10)
        var details := "Состояние %d%%" % offer.condition
        if not ui.selling:details += "  ·  %d шт." % offer.stock
        var info := VBoxContainer.new()
        info.alignment = BoxContainer.ALIGNMENT_CENTER
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(info)
        var needed: bool = not ui.selling and basket.missing.has(id)
        var line: Label = ui._text(info,offer.name+(" · нужно %d" % basket.missing[id] if needed else ""),22)
        if needed:line.modulate=Color("#ffce64")
        ui._text(info,details,20).modulate = Color("#e0ceaa")
        var action: Button = ui._button(row,"%d ₽" % price,ui._trade.bind(key,price),true)
        action.name = "Offer_"+key
        action.custom_minimum_size = Vector2(170,82)
        if not ui.selling and offer.stock<=0:
            action.disabled = true
            action.text = "Раскупили"
    if count==0:ui._text(ui.list,"На складе нет товаров для этого прилавка.",24)
    var message: String = story.trade_feedback
    if message.is_empty():
        message = "Нажми на цену, чтобы продать товар." if ui.selling else "Нажми на цену, чтобы купить товар."
    var feedback_panel: PanelContainer = ui._panel(Rect2(16,743,608,97))
    feedback_panel.set_meta("anchor",1.0)
    var footer:=HBoxContainer.new()
    feedback_panel.add_child(footer)
    if not ui.purchase.is_empty():
        var box:=VBoxContainer.new()
        box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        footer.add_child(box)
        ui._text(box,"Куплено · "+ui.purchase.name,18)
        var actions:=HBoxContainer.new()
        box.add_child(actions)
        ui._button(actions,"Установить",ui._purchased_part,true).add_theme_font_size_override("font_size",18)
        ui._button(actions,"Продолжить покупки",ui._keep_shopping).add_theme_font_size_override("font_size",18)
        return
    var feedback: Label = ui._text(footer,message,21)
    feedback.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    if story.stage>0 and not story.business.needs_shell:
        ui._button(footer,"К машине",ui._open_garage).custom_minimum_size.x=170
    feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
