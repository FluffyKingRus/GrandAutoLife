extends LineEdit
# Touch is not emulated as mouse in the main game. Explicitly enter editing on tap.
func _ready() -> void:
    virtual_keyboard_enabled=true
    focus_mode=Control.FOCUS_ALL
func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        grab_focus()
        edit()
        accept_event()
