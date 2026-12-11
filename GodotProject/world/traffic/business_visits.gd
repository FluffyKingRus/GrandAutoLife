extends RefCounted
## Local-space waypoints for the four visitors. Each journey shares the painted
## lane before its turn-in and after its merge. Splitting at the gear changes
## lets the driver back out of a bay without flipping the vehicle around.
const VISITS := {
    0: {"site":"Districts/car_wash_lv5","label":"Мойка","entry":Vector2(-16.2,5),"exit":Vector2(11.8,-7.4),
        "legs":[[Vector2(-12,7.2),Vector2(-9.3,7.6),Vector2(-6,4.9),Vector2(1,-1)],
                [Vector2(6,-5.2),Vector2(8.5,-6.9),Vector2(10,-7.7)]]},
    1: {"site":"Districts/garage_coop_lv5","label":"Гараж","entry":Vector2(-20,12.2),"exit":Vector2(-13.7,4.8),
        "legs":[[Vector2(-15.4,11.2),Vector2(-11.1,10),Vector2(-7.2,7.6),Vector2(-4.4,5),Vector2(-4,2.0),Vector2(-4,-1.95)],
                [Vector2(-4,1.4),Vector2(-3.6,4.3),Vector2(-2,6.8),Vector2(-.5,7)],
                [Vector2(-3.6,6.9),Vector2(-7.8,8.2),Vector2(-11.3,9.7),Vector2(-13.0,8.6)]]},
    2: {"site":"Districts/parts_market_lv5","label":"Рынок","entry":Vector2(11,16.8),"exit":Vector2(-4.4,17.8),
        "legs":[[Vector2(8.3,16.6),Vector2(6.7,14.8),Vector2(5.9,12.1),Vector2(4.6,10),Vector2(1.2,9.1),Vector2(-2.2,9.1)],
                [Vector2(-3.9,9.3),Vector2(-4.9,11.3),Vector2(-4,14.6),Vector2(-3.7,16.3)]]},
    3: {"site":"ReferenceLayer/island_lv5","label":"Сервис","entry":Vector2(14.5,11.5),"exit":Vector2(0,16.4),
        "legs":[[Vector2(10.7,12),Vector2(8,11),Vector2(6.3,8.3),Vector2(5.6,5.2),Vector2(4.2,2.4),Vector2(4.12,.5),Vector2(4.12,-2.3)],
                [Vector2(4.12,.5),Vector2(4.0,3),Vector2(2.6,4.7),Vector2(1,5)],
                [Vector2(3,4.9),Vector2(5.2,5.7),Vector2(6.1,8),Vector2(6.5,11),Vector2(5,14.1)]]}
}

static func _point(site: Node3D, local: Vector2) -> Vector3:
    var point := site.to_global(Vector3(local.x,0,local.y))
    point.y = .071
    return point

static func build(world: Node, index: int, base: Dictionary) -> Dictionary:
    if not VISITS.has(index):return base
    var spec: Dictionary = VISITS[index]
    var site := world.get_node(spec.site) as Node3D
    var lane: Curve3D = base.curve
    var start := lane.get_closest_offset(_point(site,spec.entry))
    var end := lane.get_closest_offset(_point(site,spec.exit))
    var curve := Curve3D.new()
    curve.bake_interval = .18
    var offset := 0.0
    while offset < start:
        curve.add_point(lane.sample_baked(offset))
        offset += .65
    curve.add_point(lane.sample_baked(start))
    var visit_start := curve.get_baked_length()
    var stops: Array[float] = []
    for leg_index in spec.legs.size():
        var points: Array = spec.legs[leg_index]
        for j in points.size():
            var point := _point(site,points[j])
            var tangent := Vector3.ZERO
            if j+1 < points.size() or leg_index == spec.legs.size()-1:
                var previous := curve.get_point_position(curve.point_count-1)
                var next := _point(site,points[j+1]) if j+1 < points.size() else lane.sample_baked(end)
                tangent = (next-previous).normalized()*minf(point.distance_to(previous),point.distance_to(next))*.3
            curve.add_point(point,-tangent,tangent)
        if leg_index+1 < spec.legs.size():stops.append(curve.get_baked_length())
    curve.add_point(lane.sample_baked(end))
    var visit_end := curve.get_baked_length()
    offset = end+.65
    while offset < lane.get_baked_length():
        curve.add_point(lane.sample_baked(offset))
        offset += .65
    curve.add_point(lane.get_point_position(0))
    return {"curve":curve,"length":curve.get_baked_length(),"open":false,"speed":base.speed,
        "visit_start":visit_start,"visit_end":visit_end,"stops":stops,"destination":spec.label}
