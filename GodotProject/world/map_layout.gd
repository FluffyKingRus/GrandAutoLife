extends RefCounted
# Map coordinates in meters, X east / Z south. Approximate plan traced from the
# approved reference, not a claim of exact perspective reconstruction.
const JUNCTIONS: Array[Vector2] = [
	Vector2(-24,-26), Vector2(34,-25), Vector2(63,-25),
	Vector2(-44,9), Vector2(25,9), Vector2(8,40)
]

static func routes() -> Array[Dictionary]:
	return [
		{"id":"highway", "half":4.3, "yellow":true, "points":PackedVector2Array([
			Vector2(-155,-75),Vector2(-118,-62),Vector2(-96,-55),Vector2(-78,-43),
			Vector2(-49,-31),Vector2(-24,-26),Vector2(4,-25),Vector2(34,-25),
			Vector2(63,-25),Vector2(88,-20),Vector2(155,-12)])},
		{"id":"west_connector", "half":3.35, "yellow":false, "points":PackedVector2Array([
			Vector2(-24,-26),Vector2(-32,-8),Vector2(-44,9)])},
		{"id":"coastal_loop", "half":3.35, "yellow":false, "points":PackedVector2Array([
			Vector2(-44,9),Vector2(-59,23),Vector2(-64,31),Vector2(-59,39),
			Vector2(-38,42),Vector2(-14,41),Vector2(8,40),Vector2(36,42),
			Vector2(57,39),Vector2(65,29),Vector2(59,18),Vector2(45,13),Vector2(25,9)])},
		{"id":"east_connector", "half":3.35, "yellow":false, "points":PackedVector2Array([
			Vector2(34,-25),Vector2(28,-9),Vector2(25,9),Vector2(17,25),Vector2(8,40)])},
		{"id":"cross_street", "half":3.35, "yellow":false, "points":PackedVector2Array([
			Vector2(-44,9),Vector2(-21,9),Vector2(1,11),Vector2(25,9)])},
		{"id":"mountain_exit", "half":3.65, "yellow":false, "points":PackedVector2Array([
			Vector2(63,-25),Vector2(74,-38),Vector2(88,-53),Vector2(87,-70),
			Vector2(75,-84),Vector2(84,-113)])}
	]

static func lots() -> Array[Dictionary]:
	return [
		{"id":"junkyard_reserved","center":Vector2(-55,-12),"radii":Vector2(17,11),"rotation":-0.18},
		{"id":"central_north","center":Vector2(-1,-9),"radii":Vector2(19,10),"rotation":0.0},
		{"id":"central_south","center":Vector2(-20,25),"radii":Vector2(19,9),"rotation":0.03},
		{"id":"east_plot","center":Vector2(51,-7),"radii":Vector2(13,10),"rotation":0.04},
		{"id":"coastal_island","center":Vector2(36,29),"radii":Vector2(13,7),"rotation":0.0}
	]

static func shore(x: float) -> float:
	return 53.0 + 2.8*sin(x*0.045) + 1.4*sin(x*0.11)

static func height_at(x: float, z: float) -> float:
	var d: float = shore(x)-z
	if d < -3.0:
		return -10.0
	if d < 5.0:
		return lerpf(-10.0,0.0,smoothstep(-3.0,5.0,d))
	# Keep the entire road network on the main terrace for this geometry pass.
	return 0.0

static func sample(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(points.size()-1):
		var a: Vector2 = points[maxi(i-1,0)]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i+1]
		var d: Vector2 = points[mini(i+2,points.size()-1)]
		var n: int = maxi(4,ceili(b.distance_to(c)/0.65))
		for j in range(n):
			var t: float = float(j)/float(n)
			var t2: float = t*t
			var t3: float = t2*t
			result.append(0.5*(2.0*b+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t2+(-a+3.0*b-3.0*c+d)*t3))
	result.append(points[points.size()-1])
	return result
