extends RefCounted
# Single implementation of touch/mouse steering and pedal ownership.
static func _drive_press(host, id: int, action: String) -> void:
    if action=="car_handbrake" and absf(host.drive_target().get("speed"))<.2:
        host.cockpit.parked=not host.cockpit.parked
    if action in ["car_gas","car_brake"] and host.cockpit.parked:
        host.cockpit.parked=false
        host.drive_target().call("set_hold","car_handbrake",false)
    host.cockpit.queue_redraw()
    host.drive_fingers[id]=action
    host.drive_target().call("set_hold",action,true)
    (host.drive_buttons[action] as Button).set_pressed_no_signal(true)
static func _drive_release(host, id: int) -> void:
    if not host.drive_fingers.has(id):return
    var action:=str(host.drive_fingers[id])
    host.drive_fingers.erase(id)
    if action=="steer_idle":return
    if action=="wheel":
        host.cockpit.steering_id=-999
        host.cockpit.wheel_angle=0.
        host.drive_target().set("wheel_input",0.)
        host.cockpit.queue_redraw()
        return
    var held:bool=action in host.drive_fingers.values() or (action=="car_handbrake" and host.cockpit.parked)
    host.drive_target().call("set_hold",action,held)
    (host.drive_buttons[action] as Button).set_pressed_no_signal(action in host.drive_fingers.values())
    host.cockpit.queue_redraw()
static func _drive_input(host, event: InputEvent) -> void:
    var id:=-999
    var point:=Vector2.ZERO
    var pressed:=false
    if event is InputEventScreenTouch:
        id=event.index
        point=event.position
        pressed=event.pressed
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        id=-1
        point=event.position
        pressed=event.pressed
    elif (event is InputEventScreenDrag and host.drive_fingers.has(event.index)) or (event is InputEventMouseMotion and host.drive_fingers.has(-1)):
        id=event.index if event is InputEventScreenDrag else -1
        point=event.position
        var action:=str(host.drive_fingers[id])
        if action=="wheel":
            host.cockpit.steer_at(point,false)
        elif action in ["car_left","car_right","steer_idle"]:
            var next_arrow := "steer_idle"
            if not host.cockpit.wheel_mode:
                for arrow in ["car_left","car_right"]:
                    if host.drive_buttons[arrow].get_global_rect().has_point(point):
                        next_arrow=arrow
                        break
            if next_arrow!=action:
                _drive_release(host, id)
                if next_arrow=="steer_idle":host.drive_fingers[id]=next_arrow
                else:_drive_press(host, id,next_arrow)
        elif action in ["car_gas","car_brake","car_handbrake"]:
            for next in ["car_handbrake","car_gas","car_brake"]:
                if host.drive_buttons[next].get_global_rect().has_point(point):
                    if next!=action:
                        _drive_release(host, id)
                        _drive_press(host, id,next)
                    break
            if not host.drive_right.get_global_rect().grow(16).has_point(point):_drive_release(host, id)
        elif not host.drive_buttons[action].get_global_rect().grow(12).has_point(point):
            _drive_release(host, id)
        host.get_viewport().set_input_as_handled()
        return
    else:return
    if not pressed:
        if host.drive_fingers.has(id):
            _drive_release(host, id)
            host.get_viewport().set_input_as_handled()
        return
    if host.cockpit.status_at(point):
        host.get_viewport().set_input_as_handled()
        return
    if host.drive_buttons.car_horn.get_global_rect().has_point(point):
        _drive_press(host, id,"car_horn")
        host.get_viewport().set_input_as_handled()
        return
    if host.cockpit.wheel_mode and host.cockpit.wheel_touch.has_point(point):
        if host.cockpit.steering_id==-999:
            host.cockpit.steering_id=id
            host.drive_fingers[id]="wheel"
            host.cockpit.steer_at(point,true)
        host.get_viewport().set_input_as_handled()
        return
    for action in host.drive_buttons:
        if host.cockpit.wheel_mode and action in ["car_left","car_right"]:continue
        var b: Button=host.drive_buttons[action]
        if b.get_global_rect().has_point(point):
            _drive_press(host, id,action)
            host.get_viewport().set_input_as_handled()
            return
static func _notification(host, what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(host.drive_group):
        for id in host.drive_fingers.keys():_drive_release(host, int(id))
        if is_instance_valid(host.prologue_car):host.prologue_car.clear_input()
        elif is_instance_valid(host.story) and bool(host.story.call("is_driving")):host.story.get("chassis").call("clear_input")

