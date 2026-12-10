extends Control
## Artwork and hit targets share a 640 × 960 canvas and scale together.
const ART := "res://locations/scrapyard/art/"
const TEXTURES := {
    "yard":preload(ART+"yard.webp"), "owner":preload(ART+"owner.webp"),
    "chassis":preload(ART+"chassis.webp"), "wheel":preload(ART+"wheel.webp"),
    "bench":preload(ART+"bench.webp"), "canopy":preload(ART+"canopy.webp"),
    "engine":preload(ART+"engine.webp"),
    "seat":preload(ART+"seat.webp"),
    "doors":preload(ART+"doors.webp"),
    "delivery":preload(ART+"delivery.webp"),
    "battery":preload(ART+"battery.webp"),
    "radiator":preload(ART+"radiator.webp"),
    "forklift":preload(ART+"forklift.webp")}
const PILES := [Rect2(18,225,147,104), Rect2(18,337,147,100), Rect2(18,455,161,99)]
const NAMES := ["Шины", "Кузова", "Агрегаты"]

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

# Preserve the silhouettes of all three piles. Extra portrait height is allocated to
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
    # Far wheels sit behind the body. Near wheels use the two visible arch centres.
    var wheels := [Rect2(167,157,70,83), Rect2(451,144,61,75),
        Rect2(80,145,57,76), Rect2(397,130,54,67)]
    for slot in [2,3]:
        if story._installed_index("wheel",slot) >= 0:
            sprite(parts,"wheel",wheels[slot])
    sprite(parts,"chassis",Rect2(0,0,560,239))
    for slot in [0,1]:
        if story._installed_index("wheel",slot) >= 0:
            sprite(parts,"wheel",wheels[slot])
    if story.count_installed("seat") > 0:
        sprite(parts,"seat",Rect2(281,82,72,97))
    if story.count_installed("doors") > 0:
        sprite(parts,"doors",Rect2(267,24,174,181))

    return parts

static func equipment(parent: Control, level: int) -> void:
    if level >= 3:sprite(parent,"canopy",Rect2(295,298,305,244))
    if level >= 2:sprite(parent,"bench",Rect2(385,425,131,119))
    if level >= 4:sprite(parent,"forklift",Rect2(270,460,119,108))
    if level >= 5:sprite(parent,"canopy",Rect2(201,320,113,102))
