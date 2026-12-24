extends RefCounted
## A 50 cc scooter and a trail bike of the early 1990s, for close by (further off
## the simple ones in two_wheelers.gd serve). No badges. Forward is -Z, and the
## axles sit where two_wheelers.gd has them.

const Geo := preload("res://scripts/geo.gd")
const Forms := preload("res://scripts/forms.gd")
const Cars := preload("res://scripts/car_mesh_90s.gd")
const TwoWheelers := preload("res://scripts/two_wheelers.gd")

const ENGINE := Color(0.30, 0.30, 0.31)
const VINYL := Color(0.05, 0.05, 0.055)
const PIPE := Color(0.34, 0.27, 0.22)


static func _bar(st: SurfaceTool, points: Array, radius: Variant, color: Color, finish := Cars.PLASTIC,
		sides := 8) -> void:
	Forms.tube(st, PackedVector3Array(points), radius, sides, color, finish)


static func _lump(st: SurfaceTool, size: Vector3, pos: Vector3, radius: float, color: Color, finish := Cars.PLASTIC,
		basis := Basis()) -> void:
	Forms.rounded(st, size, pos, radius, color, finish, basis)


## A disc or turned piece whose axis runs along X (`turn` = -90 degrees about Z).
static func _disc(st: SurfaceTool, profile: Array, at: Vector3, color: Color, finish: Vector2, segments := 16) -> void:
	Forms.lathe(st, profile, at, Basis(Vector3.BACK, -PI * 0.5), segments, color, finish)


## A closed, rounded body along Z: one ring per [z, half width, top, bottom].
static func _pod(st: SurfaceTool, stations: Array, into: Array, x := 0.0, square := 0.65) -> void:
	var rings: Array = []
	for s in stations:
		var ring := PackedVector3Array()
		var mid: float = (s[2] + s[3]) * 0.5
		var half: float = (s[2] - s[3]) * 0.5
		for k in 17:
			var a := TAU * k / 16.0
			var c := cos(a)
			var w := sin(a)
			ring.append(Vector3(x + s[1] * signf(c) * pow(absf(c), square), mid + half * signf(w) * pow(absf(w), square), s[0]))
		rings.append(ring)
	Forms.loft(rings, [], func(_i: int, _j: int) -> Array: return into)
	Forms.cap(rings[0].slice(0, 16), Vector3.FORWARD, into)
	Forms.cap(rings[-1].slice(0, 16), Vector3.BACK, into)


## A curved blade (mudguard) along the points of `path`, [y, z, half width].
static func _blade(path: Array, into: Array) -> void:
	var rings: Array = []
	for p in path:
		var y: float = p[0]
		var z: float = p[1]
		var w: float = p[2]
		rings.append(PackedVector3Array([Vector3(-w, y - 0.035, z), Vector3(-w * 0.75, y - 0.006, z), Vector3(0, y + 0.012, z),
			Vector3(w * 0.75, y - 0.006, z), Vector3(w, y - 0.035, z)]))
	Forms.loft(rings, [], func(_i: int, _j: int) -> Array: return into, Vector3(0, path[0][0] - 0.6, 0))
	# The underside, so that it is not seen through from below.
	var under: Array = []
	for ring in rings:
		var low := PackedVector3Array()
		for p in ring:
			low.append(p + Vector3(0, -0.008, 0))
		under.append(low)
	Forms.loft(under, [], func(_i: int, _j: int) -> Array: return into, Vector3(0, path[0][0] + 0.6, 0))


static func _spring(st: SurfaceTool, from: Vector3, to: Vector3, radius: float, turns: int) -> void:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
	var other := along.cross(side)
	var points: Array = []
	for i in turns * 8 + 1:
		var a := TAU * i / 8.0
		points.append(from.lerp(to, float(i) / (turns * 8)) + (side * cos(a) + other * sin(a)) * radius)
	Forms.tube(st, PackedVector3Array(points), 0.007, 4, Cars.CHROME, Cars.METAL, false)
	_bar(st, [from, to], radius * 0.45, Cars.DARK)


## [z, radius, tyre, spokes, knobbed] of the front and rear wheel.
static func wheels(spec: Dictionary) -> Array:
	if spec.kind == "scooter":
		var rugged: bool = spec.get("square", false)
		var fat := 0.11 if rugged else 0.09
		return [[-0.62, 0.23, fat, 5, rugged], [0.56, 0.23, fat + 0.008, 5, rugged]]
	return [[-0.70, 0.34, 0.078, 20, true], [0.68, 0.31, 0.095, 20, true]]


## One wheel on its own, standing on y = 0 at z = 0 (to be spun when ridden).
static func wheel(info: Array) -> ArrayMesh:
	var st := Geo.tool()
	_wheel(st, 0.0, info[1], info[2], info[3], info[4])
	return st.commit()


## Tyre, rim, spokes and hub of a wheel at (0, r, z).
static func _wheel(st: SurfaceTool, z: float, r: float, tyre: float, spokes: int, knobbed: bool) -> void:
	var at := Vector3(0, r, z)
	var half := tyre * 0.62
	_disc(st, [Vector2(r - tyre, -half * 0.75), Vector2(r - tyre * 0.45, -half), Vector2(r - tyre * 0.08, -half * 0.62),
		Vector2(r, -half * 0.25), Vector2(r, half * 0.25), Vector2(r - tyre * 0.08, half * 0.62),
		Vector2(r - tyre * 0.45, half), Vector2(r - tyre, half * 0.75)], at, Cars.RUBBER, Cars.PLASTIC, 28)
	_disc(st, [Vector2(r - tyre - 0.028, -half * 0.45), Vector2(r - tyre - 0.026, -half * 0.75), Vector2(r - tyre + 0.002, -half * 0.75),
		Vector2(r - tyre + 0.002, half * 0.75), Vector2(r - tyre - 0.026, half * 0.75), Vector2(r - tyre - 0.028, half * 0.45),
		Vector2(r - tyre - 0.028, -half * 0.45)], at, Cars.SILVER, Cars.METAL, 28)
	if knobbed:
		for k in 30:
			var turn := Basis(Vector3.RIGHT, TAU * k / 30.0)
			_lump(st, Vector3(half * 1.5, 0.014, 0.028), at + turn * Vector3(0, r + 0.001, 0), 0.0, Cars.RUBBER,
				Cars.PLASTIC, turn)
	var rim := r - tyre - 0.022
	var cast := spokes <= 6
	var drum := 0.085 if cast else 0.055
	_disc(st, [Vector2(0.001, -0.075), Vector2(drum * 0.7, -0.07), Vector2(drum, -0.04), Vector2(drum, 0.04),
		Vector2(drum * 0.7, 0.07), Vector2(0.001, 0.075)], at, Cars.SILVER, Cars.METAL)
	_bar(st, [at + Vector3(-0.11, 0, 0), at + Vector3(0.11, 0, 0)], 0.018, Cars.CHROME, Cars.METAL)
	for k in spokes:
		var a := TAU * k / spokes
		if cast:
			var turn := Basis(Vector3.RIGHT, a)
			_lump(st, Vector3(0.035, rim - drum + 0.02, 0.055), at + turn * Vector3(0, (rim + drum) * 0.5, 0), 0.016,
				Cars.SILVER, Cars.METAL, turn)
		else:
			var x := 0.038 if k % 2 == 0 else -0.038
			var lead := 0.9 if k % 4 < 2 else -0.9
			var from := at + Basis(Vector3.RIGHT, a) * Vector3(x, drum, 0)
			var to := at + Basis(Vector3.RIGHT, a + lead) * Vector3(x * 0.15, rim, 0)
			Forms.tube(st, PackedVector3Array([from, to]), 0.0038, 3, Cars.CHROME, Cars.METAL, false)


static func _mirror(st: SurfaceTool, from: Vector3, at: Vector3) -> void:
	_bar(st, [from, from.lerp(at, 0.35) + Vector3(0, 0.05, 0), at], 0.007, Cars.BLACK, Cars.PLASTIC, 5)
	Forms.lathe(st, [Vector2(0.001, -0.022), Vector2(0.038, -0.016), Vector2(0.056, 0.004)], at,
		Basis(Vector3.RIGHT, PI * 0.5), 14, Cars.BLACK, Cars.PLASTIC)
	Forms.lathe(st, [Vector2(0.056, 0.004), Vector2(0.046, 0.008), Vector2(0.001, 0.009)], at,
		Basis(Vector3.RIGHT, PI * 0.5), 14, Cars.SILVER, Cars.METAL)


static func _headlamp(st: SurfaceTool, at: Vector3, radius: float) -> void:
	var ahead := Basis(Vector3.RIGHT, -PI * 0.5)  # the lathe's axis towards -Z
	Forms.lathe(st, [Vector2(radius, -0.01), Vector2(radius * 1.02, 0.018), Vector2(radius * 0.86, 0.026)], at, ahead,
		18, Cars.CHROME, Cars.METAL)
	Forms.lathe(st, [Vector2(radius * 0.86, 0.026), Vector2(radius * 0.55, 0.040), Vector2(0.001, 0.047)], at, ahead,
		18, Cars.LENS, Cars.GLAZE)


static func _grips(st: SurfaceTool, bar: Array, y: float) -> void:
	_bar(st, bar, 0.015, Cars.BLACK, Cars.PLASTIC, 7)
	for end in [[bar[0], bar[1]], [bar[-1], bar[-2]]]:
		var out: Vector3 = end[0]
		var inwards: Vector3 = ((end[1] as Vector3) - out).normalized()
		_bar(st, [out - inwards * 0.008, out + inwards * 0.11], 0.025, Cars.RUBBER)
		var root := out + inwards * 0.14
		_bar(st, [root, root + Vector3(0, -0.008, -0.055), out + Vector3(0, -0.02, -0.065)], 0.008, Cars.CHROME, Cars.METAL, 5)


static func _indicator(st: SurfaceTool, at: Vector3) -> void:
	_bar(st, [Vector3(at.x * 0.3, at.y, at.z), at], 0.009, Cars.BLACK, Cars.PLASTIC, 5)
	_lump(st, Vector3(0.075, 0.048, 0.062), at, 0.022, Cars.AMBER, Cars.GLAZE)


## A car's number plate drawn small, for the back of a two-wheeler.
static func _number(st: SurfaceTool, at: Vector3, number: String) -> void:
	var scratch := Geo.tool()
	Cars.plate(scratch, Vector3.ZERO, 1.0, number)
	var arrays := scratch.commit().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in vertices.size():
		st.set_color(colors[i])
		st.set_uv(Cars.PLASTIC)
		st.set_normal(Vector3.BACK)
		st.add_vertex(at + vertices[i] * Vector3(0.40, 0.95, 0.40))


static func _scooter(paint: SurfaceTool, d: SurfaceTool, tail: SurfaceTool, rugged: bool, number: String) -> void:
	var into := [paint]
	var wide := 0.02 if rugged else 0.0
	# Front mudguard over its wheel.
	var guard: Array = []
	for k in 9:
		var a := deg_to_rad(32.0 + k * 15.0)
		guard.append([0.23 + 0.285 * sin(a), -0.62 - 0.285 * cos(a), (0.085 if k > 0 and k < 8 else 0.055) + wide])
	_blade(guard, into)
	# The leg shield: a curved panel, painted in front and dark behind.
	var levels := [[0.30, -0.36, 0.17], [0.40, -0.41, 0.195], [0.56, -0.47, 0.20], [0.72, -0.47, 0.175],
		[0.86, -0.425, 0.13], [0.98, -0.385, 0.095]]
	for face in [[0.0, 0.0, into, Vector3(0, 0.62, 0.4)], [0.035, 0.014, [d, Cars.PLASTIC_GREY, Cars.PLASTIC],
			Vector3(0, 0.62, -1.4)]]:
		var rings: Array = []
		for level in levels:
			var ring := PackedVector3Array()
			var half: float = level[2] + wide - face[1]
			for k in 9:
				var u := -1.0 + k * 0.25
				ring.append(Vector3(u * half, level[0], level[1] + face[0] + 0.085 * u * u))
			rings.append(ring)
		var skin: Array = face[2]
		Forms.loft(rings, [], func(_i: int, _j: int) -> Array: return skin, face[3])
	for side in [-1.0, 1.0]:  # the edge that joins the two skins
		var edge: Array = []
		for level in levels:
			edge.append(Vector3(side * (level[2] + wide - 0.006), level[0], level[1] + 0.102))
		_bar(d, edge, 0.016, Cars.PLASTIC_GREY, Cars.PLASTIC, 6)
	# Floor with its rubber ribs, and the painted skirt under it.
	_lump(d, Vector3(0.37 + wide * 2.0, 0.055, 0.56), Vector3(0, 0.30, -0.09), 0.022, Cars.PLASTIC_GREY)
	for k in 6:
		_lump(d, Vector3(0.22, 0.012, 0.028), Vector3(0, 0.332, -0.27 + k * 0.072), 0.005, Cars.RUBBER)
	_pod(paint, [[-0.36, 0.14, 0.29, 0.22], [-0.20, 0.18, 0.29, 0.19], [0.12, 0.18, 0.30, 0.20], [0.20, 0.14, 0.34, 0.24]], into)
	# The rounded rear body and the seat on it.
	_pod(paint, [[0.10, 0.10, 0.62, 0.36], [0.17, 0.15 + wide, 0.71, 0.33], [0.32, 0.19 + wide, 0.73, 0.39],
		[0.52, 0.195 + wide, 0.725, 0.47], [0.72, 0.17 + wide, 0.735, 0.50], [0.86, 0.12 + wide, 0.70, 0.53],
		[0.93, 0.06, 0.66, 0.58]], into, 0.0, 0.7)
	_pod(d, [[0.11, 0.055, 0.735, 0.70], [0.18, 0.12, 0.80, 0.71], [0.34, 0.135, 0.80, 0.71], [0.56, 0.14, 0.815, 0.72],
		[0.72, 0.13, 0.84, 0.73], [0.82, 0.07, 0.81, 0.74]], [d, VINYL, Vector2(0.45, 0.0)], 0.0, 0.6)
	_bar(d, [Vector3(-0.13, 0.76, 0.68), Vector3(-0.12, 0.79, 0.88), Vector3(0, 0.79, 0.93), Vector3(0.12, 0.79, 0.88),
		Vector3(0.13, 0.76, 0.68)], 0.015, Cars.CHROME, Cars.METAL)
	for side in [-1.0, 1.0]:  # the swept stripes of the day
		for k in 3:
			var x: float = side * (0.198 + wide)
			var y := 0.665 - k * 0.032
			Forms.flat(d, [Vector3(x, y, 0.34 + k * 0.05), Vector3(x, y - 0.018, 0.34 + k * 0.05),
				Vector3(x * 0.86, y + 0.012, 0.80 - k * 0.02), Vector3(x * 0.86, y + 0.030, 0.80 - k * 0.02)],
				Vector3(side, 0.2, 0).normalized(), [Cars.LENS, Cars.AMBER, Cars.LENS][k], Cars.GLAZE)
	# Steering column, the headset with its round lamp and dial, the bar.
	_bar(d, [Vector3(0, 0.56, -0.47), Vector3(0, 0.98, -0.37)], 0.038, Cars.PLASTIC_GREY)
	var head := Geo.tool()
	Forms.rounded(head, Vector3(0.23, 0.15, 0.17), Vector3(0, 1.015, -0.365), 0.07, Color.WHITE, Vector2.ZERO)
	_recolour_to_paint(paint, head)
	_headlamp(d, Vector3(0, 1.01, -0.445), 0.066)
	Forms.lathe(d, [Vector2(0.046, 0.0), Vector2(0.044, 0.026), Vector2(0.001, 0.030)], Vector3(0, 1.085, -0.345),
		Basis(Vector3.RIGHT, 0.6), 14, Cars.BLACK, Cars.PLASTIC)
	_grips(d, [Vector3(-0.35, 1.06, -0.29), Vector3(-0.13, 1.045, -0.36), Vector3(0.13, 1.045, -0.36),
		Vector3(0.35, 1.06, -0.29)], 1.05)
	for side in [-1.0, 1.0]:
		_mirror(d, Vector3(side * 0.21, 1.055, -0.335), Vector3(side * 0.34, 1.23, -0.33))
		_indicator(d, Vector3(side * 0.165, 0.99, -0.385))
		_indicator(d, Vector3(side * 0.165, 0.655, 0.89))
		# Fork legs down to the front axle.
		_bar(d, [Vector3(side * 0.075, 0.23, -0.62), Vector3(side * 0.062, 0.44, -0.555)], 0.030, Cars.DARK, Cars.METAL)
		_bar(d, [Vector3(side * 0.062, 0.44, -0.555), Vector3(side * 0.045, 0.66, -0.49)], 0.020, Cars.CHROME, Cars.METAL)
	# Drive case on the left, the engine, the silencer on the right, the spring.
	_lump(d, Vector3(0.085, 0.15, 0.46), Vector3(-0.115, 0.255, 0.42), 0.05, ENGINE, Cars.METAL)
	_disc(d, [Vector2(0.001, -0.02), Vector2(0.055, -0.016), Vector2(0.078, 0.02)], Vector3(-0.17, 0.255, 0.33),
		Cars.SILVER, Cars.METAL)
	_disc(d, [Vector2(0.001, -0.014), Vector2(0.05, -0.008), Vector2(0.058, 0.02)], Vector3(-0.17, 0.235, 0.55),
		Cars.SILVER, Cars.METAL)
	_lump(d, Vector3(0.14, 0.17, 0.20), Vector3(0.01, 0.30, 0.22), 0.04, Cars.DARK, Cars.METAL)
	_bar(d, [Vector3(0.07, 0.24, 0.22), Vector3(0.13, 0.22, 0.34), Vector3(0.165, 0.27, 0.52)], 0.022, PIPE, Cars.METAL)
	_bar(d, [Vector3(0.165, 0.27, 0.50), Vector3(0.175, 0.30, 0.60), Vector3(0.19, 0.37, 0.86), Vector3(0.195, 0.39, 0.92)],
		[0.032, 0.058, 0.055, 0.026], Cars.DARK, Cars.METAL, 10)
	_bar(d, [Vector3(0.235, 0.315, 0.58), Vector3(0.245, 0.375, 0.80)], 0.016, Cars.CHROME, Cars.METAL)
	_spring(d, Vector3(-0.115, 0.29, 0.66), Vector3(-0.10, 0.56, 0.56), 0.030, 6)
	_bar(d, [Vector3(-0.06, 0.24, 0.20), Vector3(-0.22, 0.02, 0.24)], 0.014, Cars.DARK, Cars.METAL, 5)
	# Tail lamp, plate.
	_lump(tail, Vector3(0.15, 0.075, 0.05), Vector3(0, 0.625, 0.935), 0.022, Cars.BLACK)
	_number(d, Vector3(0, 0.495, 0.945), number)
	_lump(d, Vector3(0.24, 0.015, 0.13), Vector3(0, 0.555, 0.90), 0.005, Cars.BLACK)
	if rugged:  # the tough look: bars over the shield and a rack
		for side in [-1.0, 1.0]:
			_bar(d, [Vector3(side * 0.10, 0.93, -0.45), Vector3(side * 0.20, 0.72, -0.475), Vector3(side * 0.22, 0.46, -0.45),
				Vector3(side * 0.18, 0.34, -0.40)], 0.017, Cars.BLACK, Cars.PLASTIC)
		_bar(d, [Vector3(-0.21, 0.60, -0.485), Vector3(0, 0.60, -0.515), Vector3(0.21, 0.60, -0.485)], 0.015, Cars.BLACK)
		for x in [-0.09, 0.0, 0.09]:
			_bar(d, [Vector3(x, 0.82, 0.72), Vector3(x, 0.82, 1.00)], 0.011, Cars.BLACK)
		_bar(d, [Vector3(-0.12, 0.82, 1.00), Vector3(0.12, 0.82, 1.00)], 0.014, Cars.BLACK)


## Turns a vertex-coloured scratch surface into plain paintwork.
static func _recolour_to_paint(paint: SurfaceTool, scratch: SurfaceTool) -> void:
	var arrays := scratch.commit().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		paint.set_uv(Vector2.ZERO)
		paint.set_normal(normals[i])
		paint.add_vertex(vertices[i])


static func _enduro(paint: SurfaceTool, accent: SurfaceTool, d: SurfaceTool, tail: SurfaceTool, square_lamp: bool,
		number: String) -> void:
	var into := [paint]
	for x in [-0.095, 0.095]:  # fork: stanchions, sliders, gaiters
		var low := Vector3(x, 0.34, -0.70)
		var high := Vector3(x, 1.05, -0.425)
		_bar(d, [low.lerp(high, -0.04), low.lerp(high, 0.42)], 0.034, Cars.DARK, Cars.METAL)
		_bar(d, [low.lerp(high, 0.40), high], 0.021, Cars.CHROME, Cars.METAL)
		for k in 8:
			var at := low.lerp(high, 0.42 + k * 0.045)
			var step := (high - low).normalized()
			_bar(d, [at, at + step * 0.012, at + step * 0.024], [0.026, 0.042, 0.026], Cars.BLACK)
		_bar(d, [low + Vector3(x * 0.1, 0, 0), low + Vector3(x * 0.45, 0, 0)], 0.022, Cars.CHROME, Cars.METAL)
	for t in [0.80, 0.99]:
		var at := Vector3(0, 0.34, -0.70).lerp(Vector3(0, 1.05, -0.425), t)
		_lump(d, Vector3(0.27, 0.035, 0.075), at, 0.015, Cars.DARK, Cars.METAL)
	# Mudguards: high over the front wheel, kicked up behind.
	_blade([[0.735, -1.04, 0.05], [0.795, -0.95, 0.085], [0.835, -0.83, 0.10], [0.84, -0.70, 0.105], [0.825, -0.57, 0.095],
		[0.79, -0.46, 0.07]], into)
	_blade([[0.83, 0.56, 0.11], [0.855, 0.74, 0.095], [0.885, 0.90, 0.08], [0.925, 1.05, 0.055]], into)
	# Lamp cowl with a smoked screen.
	var cowl := Geo.tool()
	Forms.rounded(cowl, Vector3(0.23, 0.25, 0.13), Vector3(0, 1.005, -0.525), 0.06, Color.WHITE, Vector2.ZERO,
		Basis(Vector3.RIGHT, -0.22))
	_recolour_to_paint(paint, cowl)
	if square_lamp:
		_lump(d, Vector3(0.165, 0.11, 0.04), Vector3(0, 0.985, -0.598), 0.012, Cars.CHROME, Cars.METAL,
			Basis(Vector3.RIGHT, -0.22))
		_lump(d, Vector3(0.14, 0.085, 0.03), Vector3(0, 0.983, -0.618), 0.012, Cars.LENS, Cars.GLAZE,
			Basis(Vector3.RIGHT, -0.22))
	else:
		_headlamp(d, Vector3(0, 0.985, -0.585), 0.072)
	_lump(d, Vector3(0.17, 0.09, 0.012), Vector3(0, 1.15, -0.515), 0.006, Color(0.07, 0.09, 0.11), Cars.GLAZE,
		Basis(Vector3.RIGHT, -0.50))
	# Tank with its cap and flashes, seat, side panels.
	_pod(paint, [[-0.37, 0.055, 0.95, 0.85], [-0.30, 0.12, 1.005, 0.78], [-0.19, 0.155, 1.015, 0.745],
		[-0.05, 0.12, 0.955, 0.76], [0.08, 0.07, 0.90, 0.80]], into, 0.0, 0.75)
	Forms.lathe(d, [Vector2(0.045, 0.0), Vector2(0.040, 0.022), Vector2(0.001, 0.028)], Vector3(0, 1.012, -0.22),
		Basis(), 14, Cars.CHROME, Cars.METAL)
	for side in [-1.0, 1.0]:
		var x: float = side * 0.158
		_stripe(accent, [Vector3(x * 0.80, 0.975, -0.31), Vector3(x, 0.93, -0.18), Vector3(x, 0.875, -0.17),
			Vector3(x * 0.82, 0.925, -0.32)], side)
		# Side panel and number board.
		_pod(paint, [[0.12, 0.014, 0.83, 0.62], [0.24, 0.022, 0.82, 0.58], [0.42, 0.022, 0.83, 0.64],
			[0.60, 0.012, 0.85, 0.76]], into, side * 0.12, 0.5)
		_stripe(accent, [Vector3(side * 0.147, 0.775, 0.20), Vector3(side * 0.147, 0.785, 0.44), Vector3(side * 0.147, 0.685, 0.38),
			Vector3(side * 0.147, 0.66, 0.22)], side)
	_pod(d, [[-0.07, 0.045, 0.93, 0.86], [0.05, 0.092, 0.94, 0.85], [0.28, 0.102, 0.915, 0.82], [0.55, 0.105, 0.915, 0.82],
		[0.76, 0.085, 0.94, 0.855], [0.83, 0.045, 0.925, 0.875]], [d, VINYL, Vector2(0.45, 0.0)], 0.0, 0.55)
	# Frame.
	var frame := [Cars.DARK, Cars.METAL]
	_bar(d, [Vector3(0, 0.98, -0.43), Vector3(0, 0.62, -0.27), Vector3(0, 0.36, -0.17), Vector3(0, 0.29, -0.02),
		Vector3(0, 0.33, 0.15), Vector3(0, 0.50, 0.20), Vector3(0, 0.80, 0.14)], 0.028, frame[0], frame[1])
	_bar(d, [Vector3(0, 0.95, -0.42), Vector3(0, 0.86, -0.10), Vector3(0, 0.81, 0.20), Vector3(0, 0.84, 0.62)], 0.030,
		frame[0], frame[1])
	for x in [-0.075, 0.075]:
		_bar(d, [Vector3(x * 0.4, 0.50, 0.18), Vector3(x, 0.66, 0.40), Vector3(x, 0.83, 0.68)], 0.018, frame[0], frame[1])
		# Swinging arm.
		_bar(d, [Vector3(x * 0.9, 0.41, 0.12), Vector3(x * 1.25, 0.31, 0.68)], 0.028, frame[0], frame[1])
	_spring(d, Vector3(0, 0.40, 0.22), Vector3(0, 0.76, 0.35), 0.045, 7)
	# Engine: crankcase and its covers, finned barrel, head, carburettor, kick-start.
	_lump(d, Vector3(0.20, 0.21, 0.32), Vector3(0, 0.40, -0.01), 0.075, ENGINE, Cars.METAL)
	for side in [-1.0, 1.0]:
		_disc(d, [Vector2(0.001, side * 0.135), Vector2(0.065, side * 0.128), Vector2(0.092, side * 0.095)],
			Vector3(0, 0.395, 0.03), Cars.SILVER, Cars.METAL, 20)
	var lean := Basis(Vector3.RIGHT, -0.22)
	_lump(d, Vector3(0.11, 0.20, 0.13), Vector3(0, 0.575, -0.085), 0.02, Cars.DARK, Cars.METAL, lean)
	for k in 6:
		_lump(d, Vector3(0.215 - k * 0.006, 0.012, 0.21), Vector3(0, 0.51, -0.072) + lean * Vector3(0, k * 0.031, 0), 0.005,
			Cars.SILVER, Cars.METAL, lean)
	_lump(d, Vector3(0.14, 0.055, 0.14), Vector3(0, 0.705, -0.115), 0.022, ENGINE, Cars.METAL, lean)
	_bar(d, [Vector3(0.02, 0.73, -0.12), Vector3(0.07, 0.75, -0.20), Vector3(0.05, 0.86, -0.20)], 0.008, Cars.BLACK)
	_lump(d, Vector3(0.09, 0.10, 0.09), Vector3(-0.05, 0.60, 0.07), 0.035, Cars.SILVER, Cars.METAL)
	_bar(d, [Vector3(0.12, 0.43, 0.06), Vector3(0.175, 0.54, 0.13), Vector3(0.175, 0.62, 0.17)], 0.013, Cars.CHROME, Cars.METAL)
	_bar(d, [Vector3(0.175, 0.62, 0.17), Vector3(0.23, 0.62, 0.17)], 0.018, Cars.RUBBER)
	# Exhaust: header from the barrel round to a high silencer on the right.
	_bar(d, [Vector3(0.01, 0.64, -0.155), Vector3(0.09, 0.60, -0.22), Vector3(0.14, 0.49, -0.19), Vector3(0.145, 0.45, -0.05),
		Vector3(0.14, 0.55, 0.10), Vector3(0.14, 0.70, 0.26), Vector3(0.15, 0.755, 0.46)], 0.027, PIPE, Cars.METAL)
	_bar(d, [Vector3(0.15, 0.755, 0.44), Vector3(0.155, 0.765, 0.52), Vector3(0.175, 0.81, 0.92), Vector3(0.178, 0.815, 0.99)],
		[0.028, 0.056, 0.054, 0.022], Cars.BLACK, Cars.METAL, 10)
	_bar(d, [Vector3(0.215, 0.755, 0.54), Vector3(0.23, 0.79, 0.84)], 0.018, Cars.CHROME, Cars.METAL)
	# Chain, sprockets and pegs.
	_disc(d, [Vector2(0.001, 0.008), Vector2(0.050, 0.006), Vector2(0.050, -0.006), Vector2(0.001, -0.008)],
		Vector3(-0.115, 0.40, 0.11), Cars.DARK, Cars.METAL)
	_disc(d, [Vector2(0.001, 0.008), Vector2(0.095, 0.006), Vector2(0.095, -0.006), Vector2(0.001, -0.008)],
		Vector3(-0.115, 0.31, 0.68), Cars.SILVER, Cars.METAL, 24)
	for run in [[0.45, 0.405], [0.35, 0.215]]:
		_bar(d, [Vector3(-0.128, run[0], 0.11), Vector3(-0.128, run[1], 0.68)], 0.0085, Cars.DARK, Cars.METAL, 4)
	for side in [-1.0, 1.0]:
		_bar(d, [Vector3(side * 0.10, 0.34, 0.09), Vector3(side * 0.25, 0.34, 0.09)], 0.018, Cars.DARK, Cars.METAL)
		_lump(d, Vector3(0.09, 0.018, 0.05), Vector3(side * 0.205, 0.358, 0.09), 0.006, Cars.RUBBER)
	_bar(d, [Vector3(-0.08, 0.34, 0.14), Vector3(-0.31, 0.02, 0.22)], 0.017, Cars.DARK, Cars.METAL, 5)
	# Handlebar with its cross bar, mirrors, dial, lamps, plate.
	_grips(d, [Vector3(-0.39, 1.135, -0.36), Vector3(-0.15, 1.125, -0.40), Vector3(-0.07, 1.09, -0.41),
		Vector3(0.07, 1.09, -0.41), Vector3(0.15, 1.125, -0.40), Vector3(0.39, 1.135, -0.36)], 1.13)
	_bar(d, [Vector3(-0.17, 1.14, -0.40), Vector3(0.17, 1.14, -0.40)], 0.012, Cars.CHROME, Cars.METAL, 6)
	_lump(d, Vector3(0.12, 0.045, 0.06), Vector3(0, 1.145, -0.40), 0.02, Cars.RUBBER)
	Forms.lathe(d, [Vector2(0.05, 0.0), Vector2(0.048, 0.03), Vector2(0.001, 0.034)], Vector3(0, 1.085, -0.455),
		Basis(Vector3.RIGHT, 0.55), 14, Cars.BLACK, Cars.PLASTIC)
	for side in [-1.0, 1.0]:
		_mirror(d, Vector3(side * 0.24, 1.135, -0.38), Vector3(side * 0.36, 1.31, -0.40))
		_indicator(d, Vector3(side * 0.18, 0.945, -0.52))
		_indicator(d, Vector3(side * 0.17, 0.825, 0.95))
	_lump(tail, Vector3(0.11, 0.07, 0.06), Vector3(0, 0.855, 1.02), 0.022, Cars.BLACK)
	_number(d, Vector3(0, 0.71, 1.045), number)
	_lump(d, Vector3(0.23, 0.13, 0.012), Vector3(0, 0.71, 1.036), 0.005, Cars.BLACK)


## A flash of the second colour lying on a panel.
static func _stripe(accent: SurfaceTool, corners: Array, side: float) -> void:
	var normal := Vector3(side, 0.1, 0).normalized()
	var p: Array = corners.duplicate()
	for order in [[0, 1, 2], [0, 2, 3]]:
		var a: Vector3 = p[order[0]]
		var b: Vector3 = p[order[1]]
		var c: Vector3 = p[order[2]]
		if (b - a).cross(c - a).dot(normal) > 0.0:
			var swap := b
			b = c
			c = swap
		for v in [a, b, c]:
			accent.set_uv(Vector2.ZERO)
			accent.set_normal(normal)
			accent.add_vertex(v)


## Meshes by material name. Level 1 is the simple bike of two_wheelers.gd.
static func make(spec: Dictionary, with_wheels := true, number := "94-108-52", level := 0) -> Dictionary:
	if level > 0:
		return TwoWheelers.make(spec, with_wheels)
	var paint := Geo.tool()
	var accent := Geo.tool()
	var d := Geo.tool()
	var tail := Geo.tool()
	var scooter: bool = spec.kind == "scooter"
	if scooter:
		_scooter(paint, d, tail, spec.get("square", false), number)
	else:
		_enduro(paint, accent, d, tail, spec.get("square", false), number)
	if with_wheels:
		for info in wheels(spec):
			_wheel(d, info[0], info[1], info[2], info[3], info[4])
	var out := {spec.paint: paint.commit(), "car_detail": d.commit(), "car_tail": tail.commit()}
	if not scooter:
		var second: String = spec.get("accent", "car_white")
		if second != spec.paint:
			out[second] = accent.commit()
	return out
