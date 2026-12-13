extends Node3D
## Street-facing shop windows and cottage on the two empty eastern lots.
var materials := {}

func _box(site: Node3D, at: Vector3, size: Vector3, tint: String, id := "") -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    if not materials.has(tint):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(tint)
        if mat.albedo_color.a<1:mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        materials[tint] = mat
    node.material_override = materials[tint]
    if id!="":node.name = id
    site.add_child(node)
    node.position = at
    return node

func _solid(site: Node3D, center: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    site.add_child(body)
    body.position = center
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collision.shape = box
    body.add_child(collision)

func _ready() -> void:
    var lot := Node3D.new()
    lot.name = "Showroom"
    add_child(lot)
    lot.position = Vector3(52,0,6)
    var steel := "#243945"
    var stripe := "#ef9532"
    _box(lot,Vector3(0,.03,2),Vector3(13,.06,13),"#aaa8a1")
    _box(lot,Vector3(0,.16,0),Vector3(12.6,.24,7),steel)
    _box(lot,Vector3(0,1.9,-3.3),Vector3(12.6,3.8,.3),"#426679")
    _box(lot,Vector3(0,3.95,0),Vector3(13,.42,7.6),steel,"ShowRoof")
    _box(lot,Vector3(0,4.2,0),Vector3(13.1,.12,7.7),stripe)
    _box(lot,Vector3(0,4.31,0),Vector3(12.3,.16,6.9),"#7e919d")
    _solid(lot,Vector3(0,2,0),Vector3(12.6,4,7))
    for x in [-6.2,-2.07,2.07,6.2]:
        _box(lot,Vector3(x,2,3.38),Vector3(.17,3.7,.17),steel)
    for x in [-6.2,6.2]:
        _box(lot,Vector3(x,2,0),Vector3(.08,3.55,6.7),"#61cdf443")
    for i in 3:
        var x := 4.1*(i-1)
        _box(lot,Vector3(x,1.98,3.39),Vector3(3.96,3.4,.06),"#80e4ff29")
        _box(lot,Vector3(x,.3,.7),Vector3(3.65,.13,5.25),"#e5e8dc")
        _box(lot,Vector3(x,3.59,3.53),Vector3(3.72,.085,.11),"#fff0c1")
        var model := load("res://world/assets/"+["sportcoupe","offroad","convertible"][i]+".glb") as PackedScene
        var car := model.instantiate() as Node3D
        lot.add_child(car)
        car.position = Vector3(x,.38,.77)
        car.rotation.y = PI+.29
        _box(lot,Vector3(x-1.91,.07,6),Vector3(.09,.02,4),"#fff0c1")
    var sign := Label3D.new()
    sign.text = "АВТОРЫНОК"
    sign.font_size = 82
    sign.pixel_size = .012
    sign.outline_size = 4
    lot.add_child(sign)
    sign.position = Vector3(0,4.43,3.96)
    _box(lot,Vector3(0,4.44,3.8),Vector3(8,1.24,.24),steel)
    _home()

func _home() -> void:
    var home := Node3D.new()
    home.name = "Cottage"
    add_child(home)
    home.position = Vector3(69.8,0,16.5)
    var cream := "#ffe4af"
    var wood := "#99573e"
    _solid(home,Vector3(0,1.6,0),Vector3(7,3.2,5))
    _box(home,Vector3(0,.24,0),Vector3(7.2,.48,5.1),"#857366")
    _box(home,Vector3(0,1.83,0),Vector3(7,2.8,5),"#57a597","Cabin")
    for i in 12:_box(home,Vector3(0,.55+i*.22,2.51),Vector3(7,.03,.035),"#397d74")
    for side in [-1,1]:
        var roof := _box(home,Vector3(0,3.77,side*1.43),Vector3(7.9,.18,3.23),"#ae4730")
        roof.rotation.x = side*.45
        for i in 19:
            _box(home,Vector3(-3.78+i*.42,3.86,side*1.43),Vector3(.045,.07,3.24),"#cf6246").rotation.x = side*.45
        var x: float = side*2.08
        _box(home,Vector3(x,1.88,2.56),Vector3(1.44,1.64,.12),cream)
        _box(home,Vector3(x,1.88,2.65),Vector3(1.17,1.35,.09),"#304e68")
        _box(home,Vector3(x,1.88,2.72),Vector3(.08,1.39,.06),cream)
        _box(home,Vector3(x,2.12,2.72),Vector3(1.23,.08,.06),cream)
        _box(home,Vector3(x,1.05,2.78),Vector3(1.65,.15,.46),cream)
        for j in 5:_box(home,Vector3(x-.56+.28*j,1.24,2.81),Vector3(.22,.24,.21),"#ef5559" if j%2 else "#ffc150")
    _box(home,Vector3(0,1.57,2.61),Vector3(1.32,2.37,.17),cream)
    _box(home,Vector3(0,1.54,2.73),Vector3(1.1,2.2,.09),wood)
    _box(home,Vector3(.35,1.52,2.84),Vector3(.13,.14,.12),"#f3bf58")
    _box(home,Vector3(0,.2,3.08),Vector3(2,.4,1.15),wood)
    _box(home,Vector3(0,.025,5.45),Vector3(1.5,.05,4.5),"#ceae83")
    _box(home,Vector3(-2,4.36,-.65),Vector3(.7,1.85,.72),wood)
    _box(home,Vector3(-2,5.33,-.65),Vector3(.86,.14,.88),cream)
