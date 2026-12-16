extends RefCounted
## Current warehouse UI and interaction handlers. Inventory ownership remains in Story.
const Yard=preload("res://locations/scrapyard/yard_view.gd")

static func show(ui) -> void:
    ui._head("‹ Назад",ui.previous)
    var sorter: Button = ui._at("По состоянию" if not ui.by_condition else "По типу",Rect2(16,96,298,66),ui._sort_storage)
    sorter.add_theme_font_size_override("font_size",22)
    ui._at("Рынок",Rect2(326,96,298,66),ui._market)
    ui._card(Rect2(16,176,608,570),"Склад · %d" % ui.story.items.size())
    ui.sheet.get_parent().set_meta("stretch",570)
    if not ui.story.carried.is_empty():
        ui._button(ui.list,"Убрать деталь из рук",func():ui.story.put_away();ui._render())
    if ui.story.items.is_empty():
        ui._text(ui.list,"Здесь появятся найденные детали. Нажми на любую кучу во дворе.")
        ui._button(ui.list,"На свалку",ui.enter_yard,true)
    var slots: Array = ui.story.assembly_slots()
    var parts: Array = ui.story.items.duplicate()
    parts.sort_custom(func(a,b):
        if ui.by_condition or a.id==b.id:return a.condition>b.condition
        return str(a.name)<str(b.name))
    for part in parts:
        var row := HBoxContainer.new()
        ui.list.add_child(row)
        if part.id=="metal":
            ui._button(row,"Металлолом · На завод",ui._visit.bind("Переработка"))
            continue
        var price: int = ui.story.market_sale_price(part)
        var uid := str(part.uid)
        var pick: Button = ui._button(row,"%s · %d%%\n%d ₽" % [part.name,part.condition,price],ui._toggle_part.bind(uid,price),ui.selected_items.has(uid))
        pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        pick.add_theme_font_size_override("font_size",20)
        pick.custom_minimum_size.y=82
        pick.icon = Yard.TEXTURES.get(part.id,ui.hud._icon(ui.hud._part_icon(part.id)))
        pick.expand_icon = true
        pick.add_theme_constant_override("icon_max_width",64)
        var best := -1
        var quality := 101
        for slot in slots:
            if slot.id!=part.id:continue
            var installed := int(slot.current.get("condition",-1))
            if installed<quality and installed<int(part.condition):
                best = slot.slot
                quality = installed
        if best>=0 and ui.story.stage>0 and not ui.story.business.needs_shell:
            var action: Button = ui._button(row,"Установить" if quality<0 else "Заменить\n%d → %d%%" % [quality,part.condition],ui._install_stock.bind(part.id,best,uid))
            action.add_theme_font_size_override("font_size",20)
            action.custom_minimum_size.x = 168
    var sum := 0
    for value in ui.selected_items.values():sum+=int(value)
    var sell: Button = ui._at("Продать выбранное · %d ₽" % sum,Rect2(16,764,608,72),ui._sell_stock,true)
    sell.set_meta("anchor",1.0)
    sell.disabled = ui.selected_items.is_empty()

static func sort(ui) -> void:
    ui.by_condition = not ui.by_condition
    ui._render()

static func toggle(ui, uid: String,price: int) -> void:
    var offset: int = ui.sheet.scroll_vertical
    if ui.selected_items.has(uid):ui.selected_items.erase(uid)
    else:ui.selected_items[uid]=price
    ui._render()
    ui.sheet.set_deferred("scroll_vertical",offset)

static func install(ui, id: String,slot: int,uid: String) -> void:
    ui.go("garage")
    ui._fit(id,slot,uid)

static func sell(ui) -> void:
    if ui.page!="storage" or ui.selected_items.is_empty():return
    var success: bool = ui.story.sell_selection(ui.selected_items)
    ui.selected_items.clear()
    ui._render()
    ui._notice("Продано" if success else "Проверь цену и повтори продажу")

