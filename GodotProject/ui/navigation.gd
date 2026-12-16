extends RefCounted
# Screen routing and identity lifecycle; city menus are owned by Locations.
static func create(host) -> void:
    host.modal_shade=ColorRect.new()
    host.modal_shade.name="IdentityShade"
    host.modal_shade.color=Color("#141211")
    host.modal_shade.mouse_filter=Control.MOUSE_FILTER_STOP
    host.add_child(host.modal_shade)
    host.modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    host.overlay=host._panel(host,"IdentityPanel")
    host.overlay.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    host.overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    host.overlay.hide()
    host.modal_shade.hide()

static func open(host, page: String) -> void:
    var locations: Node=host.get_parent().get_node_or_null("Locations")
    # Bare main.tscn is a world/physics diagnostic scene, not a second game UI.
    if not locations:return
    if page not in ["Создание персонажа","Настройка персонажа"]:
        locations.call("open_shared_menu",page)
        return
    if is_instance_valid(host.identity):
        host.overlay.remove_child(host.identity)
        host.identity.queue_free()
    host.current_page=page
    host.menu_open=true
    host.player.set("controls_enabled",false)
    host.player.call("cancel_destination")
    host.identity=preload("res://ui/studio/identity.gd").new()
    host.overlay.add_child(host.identity)
    host.identity.call("build",host)
    host.modal_shade.show()
    host.overlay.show()
    host._layout()

static func close(host) -> void:
    if host.current_page=="Создание персонажа" and str(host.story.get("profile").get("name","")).is_empty():return
    if host.current_page in ["Создание персонажа","Настройка персонажа"]:
        var data: Dictionary=host.story.get("profile")
        host.player.call("apply_appearance",int(data.get("outfit",0)),int(data.get("hair",0)))
    host.menu_open=false
    host.current_page=""
    host.modal_shade.hide()
    host.player.set("controls_enabled",true)
    if is_instance_valid(host.identity):
        host.overlay.remove_child(host.identity)
        host.identity.queue_free()
        host.identity=null
    host.overlay.hide()

