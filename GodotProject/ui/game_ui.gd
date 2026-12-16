extends Control
# Composition root; no game screens or legacy visual widgets are implemented here.
const Palette=preload("res://ui/theme.gd")
const Icons=preload("res://ui/icons.gd")
const Components=preload("res://ui/components.gd")
const DrivingInput=preload("res://ui/driving_input.gd")
const DrivingState=preload("res://ui/driving_state.gd")
const Navigation=preload("res://ui/navigation.gd")
const Layout=preload("res://ui/layout.gd")
const Metal=preload("res://ui/metal.gd")
const GOLD=Palette.GOLD
const INK=Palette.INK
const LIGHT=Palette.LIGHT
const MUTED=Palette.MUTED

var world: Node3D
var player: CharacterBody3D
var story: Node
var overlay: PanelContainer
var modal_shade: ColorRect
var identity: Control
var menu_open := false
var current_page := ""
var drive_group: Control
var cockpit
var prologue_car: Node3D
var drive_notice := ""
var drive_exit: Button
var drive_right: Control
var drive_buttons: Dictionary={}
var drive_fingers: Dictionary={}
var drive_refresh:=0.0

func drive_target() -> Node3D:
    return prologue_car if is_instance_valid(prologue_car) else story.get("chassis")

func _ready() -> void:
    world=get_parent().get_parent() as Node3D
    player=world.get_node("Player") as CharacterBody3D
    story=world.get_node("Story")
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme=Palette.build()
    drive_group=Control.new()
    drive_group.name="DrivingHUD"
    drive_group.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(drive_group)
    drive_group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cockpit=preload("res://ui/studio/cockpit.gd").new()
    cockpit.attach(self)
    drive_group.hide()
    Navigation.create(self)
    resized.connect(_layout)
    _layout()
    print("HUD_READY unified modular")

# Shared interface API used by city screens and the studio.
func _box(fill: Color,border: Color,thickness: int=2,radius: int=13) -> StyleBoxFlat:
    return Palette.box(fill,border,thickness,radius)
func _icon(id: String,c: Color=LIGHT) -> Texture2D:
    return Icons.texture(id,c)
func _label(text: String,font_size: int=29,c: Color=LIGHT) -> Label:
    return Components.label(text,font_size,c)
func _button(text: String,action: Callable,id: String="",gold: bool=false) -> Button:
    return Components.button(text,action,id,gold)
func _panel(parent: Node,id: String) -> PanelContainer:
    return Components.panel(parent,id)
func _progress(value: float,total: float) -> ProgressBar:
    return Components.progress(value,total)
func _part_icon(id: String) -> String:
    return Components.part_icon(id)
func set_driving(value: bool) -> void:
    DrivingState.set_active(self,value)
func _process(delta: float) -> void:
    DrivingState.refresh(self,delta)
func _drive_press(id: int,action: String) -> void:
    DrivingInput._drive_press(self,id,action)
func _drive_release(id: int) -> void:
    DrivingInput._drive_release(self,id)
func _drive_input(event: InputEvent) -> void:
    DrivingInput._drive_input(self,event)
func _notification(what: int) -> void:
    DrivingInput._notification(self,what)
func _open(page: String) -> void:
    Navigation.open(self,page)
func _close() -> void:
    Navigation.close(self)
func _layout() -> void:
    Layout.apply(self)
func _input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if is_instance_valid(drive_group) and drive_group.is_visible_in_tree() and not menu_open:
        _drive_input(event)

func _unhandled_input(event: InputEvent) -> void:
    if not is_visible_in_tree():return
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and menu_open:
        _close()
        get_viewport().set_input_as_handled()
