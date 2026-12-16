extends RefCounted
# Active driving state and status updates, independent of drawing and input.
static func set_active(host, value: bool) -> void:
    if not value:host.cockpit.lights_off()
    host.cockpit.parked=false
    host.cockpit.hint=-1
    host.cockpit.last_fine=host.story.registry.data.fine
    for id in host.drive_fingers.keys():host._drive_release(id)
    if value:
        host._close()
        host.drive_group.show()
        host.drive_refresh=0.0
    else:
        host.drive_group.hide()
        host._close()
    host._layout()
static func refresh(host, delta: float) -> void:
    if not is_instance_valid(host.drive_group) or not host.drive_group.is_visible_in_tree():return
    host.drive_refresh+=delta
    if host.drive_refresh<.12:return
    host.drive_refresh=0.0
    if is_instance_valid(host.prologue_car):
        host.cockpit.queue_redraw()
        return
    var car: Node=host.story.get("chassis")
    host.cockpit.queue_redraw()
    host.drive_exit.disabled = car.water.active
    host.drive_notice = "Дрифт  %d ★   ×%d\nРепутация  %d ★" % [floori(car.chain),car.multiplier,host.story.reputation] if car.grace>0 else str(car.get("status_text"))
    if host.story.location=="drive" and car.assembly_ready and not host.story.claimed.has("trial"):
        host.drive_notice += "\nОбкатка · %d / 50 м" % host.story.trial_meters
