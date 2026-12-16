extends RefCounted
# Layout coordinator for the current cockpit and identity editor.
static func apply(host) -> void:
    if host.size.x<10 or host.size.y<10:return
    if is_instance_valid(host.cockpit):host.cockpit.layout(host.size.x,host.size.y)
    if is_instance_valid(host.overlay):
        host.overlay.position=Vector2.ZERO
        host.overlay.size=host.size

