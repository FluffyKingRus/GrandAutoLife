extends Button
## Real touch support: project deliberately disables emulated mouse events.
var finger := -1
func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed and not disabled and finger<0:
        finger=event.index
        add_theme_stylebox_override("normal",get_theme_stylebox("pressed").duplicate())
        accept_event()
func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and not event.pressed and event.index==finger:
        finger=-1
        remove_theme_stylebox_override("normal")
        get_viewport().set_input_as_handled()
        if is_visible_in_tree() and not disabled and get_global_rect().has_point(event.position):
            pressed.emit()
func _notification(what: int) -> void:
    if what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
        finger=-1
        remove_theme_stylebox_override("normal")
