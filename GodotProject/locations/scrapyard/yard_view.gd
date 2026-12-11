extends Control
## Artwork and hit targets share a 640 × 960 canvas and scale together.
const ART := "res://locations/scrapyard/art/"
const TEXTURES := {
    "yard":preload(ART+"yard.webp"), "owner":preload(ART+"owner.webp"),
    "sedan":preload(ART+"sedan_full.webp"), "seat_installed":preload(ART+"seat_installed.webp"), "wheel":preload(ART+"wheel.webp"),
    "bench":preload(ART+"bench.webp"), "canopy":preload(ART+"canopy.webp"),
    "engine":preload(ART+"engine.webp"),
    "seat":preload(ART+"seat.webp"),
    "doors":preload(ART+"doors.webp"),
    "delivery":preload(ART+"delivery.webp"),
    "battery":preload(ART+"battery.webp"),
    "radiator":preload(ART+"radiator.webp"),
    "forklift":preload(ART+"forklift.webp")}
const PILES := [
    Rect2(18,192,209,102), Rect2(18,300,209,117), Rect2(18,432,209,112),
    Rect2(405,208,218,87), Rect2(405,300,218,117), Rect2(405,432,218,112)]
const SEDAN_SHADER := preload("res://locations/scrapyard/sedan.gdshader")
const NAMES := ["Шины", "Кузова", "Агрегаты", "Выхлоп", "Коробки", "Электрика"]

static func sprite(parent: Control, id: String, rect: Rect2) -> TextureRect:
    var node := TextureRect.new()
    node.texture = TEXTURES[id]
    node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    node.stretch_mode = TextureRect.STRETCH_SCALE
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    node.position = rect.position
    node.size = rect.size
    return node

# Preserve the silhouettes of all six piles. Extra portrait height is allocated to
# the unoccupied foreground, where the assembled car is composited separately.
static func backdrop(parent: Control) -> void:
    for band in [Rect2(0,0,640,568),Rect2(0,568,640,392)]:
        var patch := sprite(parent,"yard",band)
        var region := AtlasTexture.new()
        region.atlas = TEXTURES.yard
        region.region = Rect2(band.position*1.6,band.size*1.6)
        patch.texture = region
        if band.position.y > 0:patch.name = "Foreground"

static func car(parent: Control, story: Node, rect: Rect2) -> Control:
    var parts := Control.new()
    parent.add_child(parts)
    parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parts.position = rect.position
    parts.scale = rect.size / Vector2(560,260)
    var shadow := Polygon2D.new()
    var outline := PackedVector2Array()
    for i in 36:
        var angle := TAU * i / 36.0
        outline.append(Vector2(276,217)+Vector2(cos(angle)*252,sin(angle)*24))
    shadow.polygon = outline
    shadow.color = Color(0.13,0.12,0.09,0.25)
    shadow.rotation = -0.07
    parts.add_child(shadow)
    var material := ShaderMaterial.new()
    material.shader = SEDAN_SHADER
    material.set_shader_parameter("shell",preload(ART+"sedan_shell.webp"))
    material.set_shader_parameter("regions",preload(ART+"sedan_regions.png"))
    var wheels := Vector4.ZERO
    for slot in 4:
        if story._installed_index("wheel",slot) >= 0:wheels[slot] = 1.0
    var doors_fitted: bool = story.count_installed("doors") > 0
    material.set_shader_parameter("wheels",wheels)
    material.set_shader_parameter("doors",doors_fitted)
    var body := sprite(parts,"sedan",Rect2(0,0,560,257))
    body.material = material
    if not doors_fitted and story.count_installed("seat") > 0:
        sprite(parts,"seat_installed",Rect2(238.1,28.8,109.4,144.1))
    return parts

static func equipment(parent: Control, level: int) -> void:
    if level >= 3:sprite(parent,"canopy",Rect2(235,222,163,142))
    if level >= 2:sprite(parent,"bench",Rect2(277,323,96,81))
    if level >= 4:sprite(parent,"forklift",Rect2(232,403,91,78))
    if level >= 5:sprite(parent,"canopy",Rect2(317,390,84,78))
