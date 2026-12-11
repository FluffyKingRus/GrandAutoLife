extends RefCounted
## Shared, object-space mapping keeps textures on moving traffic and works on
## the original unwrapped and untextured blockout meshes alike.
const ROOT := "res://world/environment/textures/"
const GRAVEL := preload(ROOT + "gravel.webp")
const GLAZING := preload(ROOT + "glazing.webp")
const ASPHALT := preload(ROOT + "asphalt.webp")
const MEADOW := preload(ROOT + "meadow.webp")
const WAVELETS := preload(ROOT + "wavelets.webp")
const BRICK := preload(ROOT + "brick.webp")
const CONCRETE := preload(ROOT + "concrete.webp")
const SHEET := preload(ROOT + "sheet_metal.webp")
const ENAMEL := preload(ROOT + "enamel.webp")
const TREAD := preload(ROOT + "tread.webp")

static func apply_imported(branch: Node3D, cache: Dictionary) -> void:
    for mesh: MeshInstance3D in branch.find_children("*","MeshInstance3D",true,false):
        if not mesh.mesh or mesh.material_override:continue
        for slot in mesh.mesh.get_surface_count():
            var base := mesh.get_active_material(slot) as StandardMaterial3D
            if not base or base.albedo_texture:continue
            if not cache.has(base):
                cache[base] = _surface(base)
            if cache[base]:
                mesh.set_surface_override_material(slot,cache[base])

static func _surface(base: StandardMaterial3D) -> StandardMaterial3D:
    var tile: Texture2D
    var metres := 3.0
    match base.resource_name.to_lower():
        "glass","glazing","blue glass":
            tile = GLAZING
            metres = 2.4
        "paint":
            tile = ENAMEL
            metres = 1.35
        "rubber","tyres":
            tile = TREAD
            metres = .85
        "brick","wall","cream wall","warm render":
            tile = BRICK
            metres = 1.9
        "roof","graphite roofing","shutter","gate","galvanized","interior steel","metal":
            tile = SHEET
            metres = 3.6
        "yard","drive":
            tile = GRAVEL
            metres = 6.0
        "asphalt":
            tile = ASPHALT
            metres = 5.0
        "concrete","floor","post","fence","plinth":
            tile = CONCRETE
        _:
            return null
    var mat := base.duplicate() as StandardMaterial3D
    map_tile(mat,tile,metres)
    return mat

static func map_tile(mat: StandardMaterial3D, tile: Texture2D, metres: float) -> void:
    mat.albedo_texture = tile
    mat.uv1_triplanar = true
    mat.uv1_triplanar_sharpness = 12
    mat.uv1_scale = Vector3.ONE / metres
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
