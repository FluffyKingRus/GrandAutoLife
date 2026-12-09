extends Control
signal direction_changed(direction: Vector2)
var direction := Vector2.ZERO
var finger := -1
var mouse_held := false
func _ready() -> void:
    mouse_filter=Control.MOUSE_FILTER_STOP
    focus_mode=Control.FOCUS_NONE
func _draw() -> void:
    var c:=size*.5
    var radius:=minf(size.x,size.y)*.45
    draw_circle(c,radius,Color(.13,.14,.15,.65))
    draw_arc(c,radius,0,TAU,64,Color(.78,.77,.71,.65),2.0,true)
    for i in range(4):
        var v:=Vector2.UP.rotated(i*PI*.5)
        var tip:=c+v*radius*.83
        var a:=c+v*radius*.61+v.orthogonal()*radius*.105
        var b:=c+v*radius*.61-v.orthogonal()*radius*.105
        draw_colored_polygon(PackedVector2Array([tip,a,b]),Color(.91,.89,.83,.65))
    var knob:=c+direction*radius*.48
    draw_circle(knob,radius*.37,Color(.63,.64,.62,.78))
    draw_arc(knob,radius*.37,0,TAU,40,Color(.93,.90,.82,.9),2.5,true)
func _set_direction(p: Vector2) -> void:
    var v:=(p-size*.5)/maxf(1.0,minf(size.x,size.y)*.30)
    direction=v.limit_length(1.0) if v.length()>.12 else Vector2.ZERO
    direction_changed.emit(direction)
    queue_redraw()
func cancel() -> void:
    finger=-1
    mouse_held=false
    direction=Vector2.ZERO
    direction_changed.emit(direction)
    queue_redraw()
func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed and finger<0 and not mouse_held:
        finger=event.index
        _set_direction(event.position)
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and finger<0:
        mouse_held=true
        _set_direction(event.position)
        accept_event()
func _input(event: InputEvent) -> void:
    if finger>=0:
        if event is InputEventScreenDrag and event.index==finger:
            _set_direction(get_global_transform_with_canvas().affine_inverse()*event.position)
            get_viewport().set_input_as_handled()
        elif event is InputEventScreenTouch and event.index==finger and not event.pressed:
            cancel()
            get_viewport().set_input_as_handled()
    elif mouse_held:
        if event is InputEventMouseMotion:
            _set_direction(get_global_transform_with_canvas().affine_inverse()*event.position)
            get_viewport().set_input_as_handled()
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
            cancel()
            get_viewport().set_input_as_handled()
func _notification(what: int) -> void:
    if what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
        cancel()
