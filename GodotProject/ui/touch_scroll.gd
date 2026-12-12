extends ScrollContainer
## Card lists also receive raw touches when mouse emulation is disabled.
var finger := -1
var start := Vector2.ZERO
var initial_offset := 0
var dragging := false

func _input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if event is InputEventScreenTouch:
        if event.pressed and finger < 0 and get_global_rect().has_point(event.position):
            finger = event.index
            start = make_input_local(event).position
            initial_offset = scroll_vertical
            dragging = false
        elif not event.pressed and event.index == finger:
            finger = -1
            if dragging:get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag and event.index == finger:
        var movement: Vector2 = make_input_local(event).position - start
        if not dragging and absf(movement.y) > 12 and absf(movement.y) > absf(movement.x):
            dragging = true
            for button in find_children("*","Button",true,false):
                if button.has_method("cancel_touch"):button.cancel_touch()
        if dragging:
            scroll_vertical = initial_offset - roundi(movement.y)
            get_viewport().set_input_as_handled()
