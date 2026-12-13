extends Control
## Artwork and hit targets share a 640 × 960 canvas and scale together.
const ART := "res://locations/scrapyard/art/"
const TEXTURES := {
    "heaps":preload(ART+"heaps.webp"),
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
    Rect2(6,197,225,129), Rect2(6,334,225,129), Rect2(6,471,225,129),
    Rect2(409,197,225,129), Rect2(409,334,225,129), Rect2(409,471,225,129)]
const SEDAN_SHADER := preload("res://locations/scrapyard/sedan.gdshader")
static func heap(parent: Control, index: int, remaining: int, capacity: int) -> TextureRect:
    var rect: Rect2 = PILES[index]
    var heap_sprite := sprite(parent,"heaps",rect)
    var tile := AtlasTexture.new()
    tile.atlas = TEXTURES.heaps
    var top: int = [110,78,50][index/2]
    tile.region = Rect2((index%2)*512,(index/2)*512+top,512,358)
    tile.filter_clip = true
    heap_sprite.texture = tile
    heap_sprite.pivot_offset = Vector2(rect.size.x*.5,rect.size.y)
    heap_sprite.scale = Vector2.ONE * lerpf(.58,1.0,clampf(float(remaining)/capacity,0,1))
    if remaining==0:heap_sprite.modulate = Color(.7,.67,.62,.7)
    return heap_sprite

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

# Only stretch the ground below the hangar on tall displays.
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
    if story.fleet.model!=0:
        story.Fleet.preview(parts,story.fleet.model,story)
        return parts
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
    if story.fleet.paint>0:body.modulate=Color(story.Fleet.PAINT[story.fleet.paint]).lightened(.28)
    if not doors_fitted and story.count_installed("seat") > 0:
        sprite(parts,"seat_installed",Rect2(238.1,28.8,109.4,144.1))
    return parts

static func equipment(parent: Control, level: int) -> void:
    if level >= 3:sprite(parent,"canopy",Rect2(235,222,163,142))
    if level >= 2:sprite(parent,"bench",Rect2(277,323,96,81))
    if level >= 4:sprite(parent,"forklift",Rect2(232,403,91,78))
    if level >= 5:sprite(parent,"canopy",Rect2(317,390,84,78))
