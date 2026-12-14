extends Node3D
## The existing prison faces west. Its rear courtyard follows the building's local axes.
const INK := "#293c47"
const WALL := "#9a9689"
const ROOF := "#53696b"
var east

func build(view) -> void:
    east = view.world.get_node("East")
    name = "PrisonYard"
    view.world.get_node("Civic/Тюрьма").add_child(self)
    position = Vector3(13.6,0,-16)
    var paving = east._box(self,Vector3.ZERO,Vector3(26,.13,22),WALL)
    var surfaces = preload("res://world/environment/town_surfaces.gd")
    paving.material_override = paving.material_override.duplicate()
    surfaces.map_tile(paving.material_override,surfaces.CONCRETE,4.)
    for side in [-1,1]:
        _wall(Vector3(13*side,1.35,0),Vector3(.34,2.7,22))
        _wall(Vector3(0,1.35,11*side),Vector3(26,2.7,.34))
        for end in [-1,1]:
            _tower(Vector3(12.6*side,0,10.6*end))
    _building(Vector3(-6,0,-8),10,"БАРАК 1")
    _building(Vector3(6,0,-8),10,"БАРАК 2")
    _building(Vector3(-8,0,7),7,"СТОЛОВАЯ")
    _building(Vector3(9,0,7),5,"ХОЗБЛОК")
    for x in [-9,-6,-3]:
        for side in [-1,1]:
            east._box(self,Vector3(x+side,1.16,-2),Vector3(.12,2.32,.12),INK)
        east._box(self,Vector3(x,2.32,-2),Vector3(2.12,.12,.12),"#edb251")
        view.waterfront._person(to_global(Vector3(x,.27,-2)),"pull","#435468")
    for pos in [Vector3(-6,.07,2),Vector3(0,.07,3),Vector3(5,.07,0),Vector3(6,.07,-3)]:
        view.waterfront._person(to_global(pos),"walk","#435468")
    for x in [7,9]:
        for side in [-1,1]:
            east._box(self,Vector3(x+side*.4,.66,2),Vector3(.12,1.32,2.3),INK)
            for z in [1,3]:
                east._box(self,Vector3(x+side*.4,.36,z),Vector3(.1,.72,.1),INK)

func _wall(at: Vector3, size: Vector3) -> void:
    east._box(self,at,size,WALL)
    east._solid(self,at,size)
    east._box(self,at+Vector3.UP*1.35,Vector3(size.x+.1,.17,size.z+.1),INK)
    for i in range(-9,10,3):
        var offset := Vector3(i,0,0) if size.x>size.z else Vector3(0,0,i)
        east._box(self,at+offset,Vector3(.5,2.85,.5),"#7e7b72")

func _tower(at: Vector3) -> void:
    east._box(self,at+Vector3.UP*2,Vector3(1.7,4,1.7),WALL)
    east._box(self,at+Vector3.UP*4,Vector3(2.8,.4,2.8),INK)
    east._box(self,at+Vector3.UP*4.8,Vector3(2.4,1.3,2.4),"#446174")
    east._box(self,at+Vector3.UP*5.55,Vector3(3,.24,3),ROOF)
    for x in [-1,1]:
        for z in [-1,1]:
            east._box(self,at+Vector3(x*1.15,4.8,z*1.15),Vector3(.21,1.4,.21),INK)

func _building(at: Vector3, width: float, title: String) -> void:
    east._box(self,at+Vector3.UP*1.48,Vector3(width,2.96,4.2),"#ae8664")
    east._solid(self,at+Vector3.UP*1.48,Vector3(width,2.96,4.2))
    east._box(self,at+Vector3.UP*3,Vector3(width+.55,.27,4.7),ROOF)
    var front := 1 if at.z<0 else -1
    east._box(self,at+Vector3(0,1.12,2.14*front),Vector3(1.3,2.24,.15),INK)
    for side in [-1,1]:
        east._box(self,at+Vector3(width*.3*side,1.6,2.14*front),Vector3(width*.24,.92,.16),"#354858")
    var label := Label3D.new()
    label.text = title
    label.position = at+Vector3(0,2.59,2.2*front)
    label.rotation.y = 0 if front==1 else PI
    label.pixel_size = .008
    add_child(label)
