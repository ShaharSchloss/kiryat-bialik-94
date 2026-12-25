extends RefCounted
## Rounded two-wheelers. Scooters and the trail bike keep the shapes of
## bike_90s.gd with shade baked in; the bicycle is new. Read from cars4/bike_*.bin.

const Bikes := preload("res://scripts/bike_90s.gd")
const Cars := preload("res://scripts/car_mesh_90s.gd")
const Forms := preload("res://scripts/forms.gd")
const Geo := preload("res://scripts/geo.gd")

static var _cache := {}


static func name_of(spec: Dictionary) -> String:
	if spec.kind == "bicycle":
		return "bicycle"
	if spec.kind == "scooter":
		return "rugged" if spec.get("square", false) else "scooter"
	return "enduro_square" if spec.get("square", false) else "enduro"


static func shape(spec: Dictionary, level: int) -> Dictionary:
	var key := "%s_%d" % [name_of(spec), level]
	if not _cache.has(key):
		_cache[key] = read("res://cars4/bike_%s.bin" % key)
	return _cache[key]


## The one being ridden: without its wheels, which turn on their own.
static func frame(spec: Dictionary) -> Dictionary:
	var key := "frame_" + name_of(spec)
	if not _cache.has(key):
		_cache[key] = read("res://cars4/%s.bin" % key)
	return _cache[key]


static func wheel(info: Array) -> ArrayMesh:
	var key := "spin_%d%s" % [roundi(info[2] * 1000.0), "k" if info[4] else ""]
	if not _cache.has(key):
		_cache[key] = read("res://cars4/%s.bin" % key)["car_detail"]
	return _cache[key]


static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var out := {}
	for i in f.get_32():
		var key: String = ["paint", "accent", "car_detail", "car_tail"][f.get_32()]
		var n := f.get_32()
		var m := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(m * 4).to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out[key] = mesh
	return out


## A ten-speed of the time: thin tyres, dropped frame angles, flat bar, mudguards.
static func bicycle() -> Dictionary:
	var paint := Geo.tool()
	var d := Geo.tool()
	var tail := Geo.tool()
	var tube := func(a: Vector3, b: Vector3, r: float) -> void:
		var scratch := Geo.tool()
		Forms.tube(scratch, PackedVector3Array([a, b]), r, 9, Color.WHITE, Vector2.ZERO)
		Bikes._recolour_to_paint(paint, scratch)
	var bracket := Vector3(0, 0.30, 0.06)
	var saddle := Vector3(0, 0.76, 0.18)
	var head := Vector3(0, 0.82, -0.335)
	var low := Vector3(0, 0.71, -0.365)
	for run in [[bracket, saddle, 0.0165], [saddle + Vector3(0, -0.02, -0.01), head + Vector3(0, -0.03, 0), 0.0155], [low, bracket, 0.0175],
			[head + Vector3(0, 0.02, 0.005), low + Vector3(0, -0.02, -0.005), 0.020]]:
		tube.call(run[0], run[1], run[2])
	for x in [-1.0, 1.0]:
		tube.call(bracket + Vector3(x * 0.03, 0, 0.02), Vector3(x * 0.062, 0.33, 0.52), 0.010)
		tube.call(saddle + Vector3(x * 0.02, -0.03, 0), Vector3(x * 0.062, 0.33, 0.52), 0.008)
		var leg := Geo.tool()
		Forms.tube(leg, PackedVector3Array([low + Vector3(x * 0.045, -0.03, -0.01), Vector3(x * 0.052, 0.50, -0.455), Vector3(x * 0.055, 0.33, -0.54)]),
			[0.014, 0.012, 0.008], 8, Color.WHITE, Vector2.ZERO)
		Bikes._recolour_to_paint(paint, leg)
	Forms.rounded(d, Vector3(0.12, 0.035, 0.05), low + Vector3(0, -0.035, -0.01), 0.012, Cars.CHROME, Cars.METAL)
	for wheel in [[-0.54, true], [0.52, false]]:
		_wheel(d, wheel[0])
		var guard: Array = []
		for k in 11:
			var a := deg_to_rad((40.0 if wheel[1] else 18.0) + k * 11.5)
			guard.append([0.33 + 0.352 * sin(a), wheel[0] + (-0.352 if wheel[1] else 0.352) * cos(a), 0.026])
		if not wheel[1]:
			guard.reverse()
		Bikes._blade(guard, [d, Color(0.62, 0.63, 0.65), Cars.METAL])
	# Chainwheel, cranks, pedals, chain, freewheel.
	Bikes._disc(d, [Vector2(0.001, 0.004), Vector2(0.088, 0.003), Vector2(0.092, 0.0), Vector2(0.088, -0.003), Vector2(0.001, -0.004)], bracket + Vector3(0.048, 0, 0),
		Color(0.55, 0.55, 0.57), Cars.METAL, 26)
	Bikes._disc(d, [Vector2(0.001, 0.012), Vector2(0.030, 0.010), Vector2(0.036, -0.012), Vector2(0.001, -0.014)], Vector3(0.048, 0.33, 0.52), Cars.DARK, Cars.METAL, 18)
	for run in [[0.09, 0.034], [-0.09, -0.034]]:
		Bikes._bar(d, [bracket + Vector3(0.048, run[0], 0), Vector3(0.048, 0.33 + run[1], 0.52)], 0.0045, Cars.DARK, Cars.METAL, 4)
	for side in [-1.0, 1.0]:
		var reach := Vector3(side * 0.085, side * -0.12, side * -0.115)
		Bikes._bar(d, [bracket + Vector3(side * 0.03, 0, 0), bracket + Vector3(side * 0.075, 0, 0), bracket + reach], 0.010, Cars.SILVER, Cars.METAL, 6)
		Forms.rounded(d, Vector3(0.09, 0.022, 0.065), bracket + reach + Vector3(side * 0.055, 0, 0), 0.007, Cars.BLACK, Cars.PLASTIC)
	# Seat post and a sprung saddle.
	Bikes._bar(d, [saddle, saddle + Vector3(0, 0.07, 0.016)], 0.013, Cars.CHROME, Cars.METAL, 8)
	Bikes._pod(d, [[0.07, 0.016, 0.868, 0.838], [0.13, 0.026, 0.875, 0.835], [0.22, 0.060, 0.875, 0.832], [0.30, 0.088, 0.882, 0.835],
		[0.345, 0.074, 0.878, 0.842]], [d, Color(0.10, 0.075, 0.06), Vector2(0.5, 0.0)], 0.0, 0.7)
	for side in [-1.0, 1.0]:
		Bikes._bar(d, [Vector3(side * 0.02, 0.838, 0.10), Vector3(side * 0.025, 0.818, 0.20), Vector3(side * 0.05, 0.838, 0.31)], 0.004, Cars.CHROME, Cars.METAL, 5)
	# Stem, bar, grips, brakes and their cables, bell, lamp.
	Bikes._bar(d, [head, Vector3(0, 0.955, -0.322), Vector3(0, 0.968, -0.36)], 0.012, Cars.CHROME, Cars.METAL, 8)
	Bikes._bar(d, [Vector3(-0.27, 0.985, -0.26), Vector3(-0.17, 0.985, -0.315), Vector3(-0.06, 0.968, -0.36), Vector3(0.06, 0.968, -0.36),
		Vector3(0.17, 0.985, -0.315), Vector3(0.27, 0.985, -0.26)], 0.0115, Cars.CHROME, Cars.METAL, 8)
	for side in [-1.0, 1.0]:
		Bikes._bar(d, [Vector3(side * 0.275, 0.985, -0.257), Vector3(side * 0.19, 0.985, -0.304)], 0.017, Cars.RUBBER)
		Bikes._bar(d, [Vector3(side * 0.175, 0.978, -0.325), Vector3(side * 0.20, 0.965, -0.35), Vector3(side * 0.265, 0.955, -0.31)], 0.0055, Cars.CHROME, Cars.METAL, 5)
		Bikes._bar(d, [Vector3(side * 0.165, 0.975, -0.335), Vector3(side * 0.10, 0.99, -0.44), Vector3(side * 0.02, 0.88, -0.42), Vector3(0, 0.72, -0.42)],
			0.0032, Cars.BLACK, Cars.PLASTIC, 4)
	Forms.lathe(d, [Vector2(0.024, 0.0), Vector2(0.022, 0.012), Vector2(0.001, 0.019)], Vector3(-0.115, 0.99, -0.335), Basis(), 12, Cars.CHROME, Cars.METAL)
	Bikes._headlamp(d, Vector3(0, 0.86, -0.415), 0.034)
	# Carrier over the back wheel, stand, red reflector.
	for x in [-0.055, 0.0, 0.055]:
		Bikes._bar(d, [Vector3(x, 0.715, 0.24), Vector3(x, 0.715, 0.66)], 0.005, Cars.SILVER, Cars.METAL, 5)
	for z in [0.28, 0.46, 0.65]:
		Bikes._bar(d, [Vector3(-0.058, 0.715, z), Vector3(0.058, 0.715, z)], 0.005, Cars.SILVER, Cars.METAL, 5)
	for side in [-1.0, 1.0]:
		Bikes._bar(d, [Vector3(side * 0.06, 0.715, 0.50), Vector3(side * 0.066, 0.34, 0.525)], 0.004, Cars.SILVER, Cars.METAL, 4)
	Bikes._bar(d, [Vector3(-0.05, 0.31, 0.44), Vector3(-0.17, 0.01, 0.50)], 0.007, Cars.SILVER, Cars.METAL, 5)
	Forms.rounded(tail, Vector3(0.055, 0.035, 0.02), Vector3(0, 0.69, 0.675), 0.008, Cars.BLACK, Cars.PLASTIC)
	return {"paint": paint.commit(), "car_detail": d.commit(), "car_tail": tail.commit()}


static func _wheel(d: SurfaceTool, z: float) -> void:
	var at := Vector3(0, 0.33, z)
	Bikes._disc(d, [Vector2(0.300, -0.010), Vector2(0.310, -0.0155), Vector2(0.322, -0.014), Vector2(0.330, -0.006), Vector2(0.330, 0.006),
		Vector2(0.322, 0.014), Vector2(0.310, 0.0155), Vector2(0.300, 0.010)], at, Cars.RUBBER, Cars.PLASTIC, 34)
	Bikes._disc(d, [Vector2(0.284, -0.009), Vector2(0.303, -0.011), Vector2(0.303, 0.011), Vector2(0.284, 0.009), Vector2(0.284, -0.009)], at,
		Cars.CHROME, Cars.METAL, 34)
	Bikes._disc(d, [Vector2(0.001, -0.045), Vector2(0.018, -0.042), Vector2(0.012, -0.03), Vector2(0.012, 0.03), Vector2(0.018, 0.042), Vector2(0.001, 0.045)],
		at, Cars.SILVER, Cars.METAL, 12)
	for k in 24:
		var x := 0.034 if k % 2 == 0 else -0.034
		var a := TAU * k / 24.0
		var lead := 0.5 if k % 4 < 2 else -0.5
		Forms.tube(d, PackedVector3Array([at + Basis(Vector3.RIGHT, a) * Vector3(x, 0.018, 0), at + Basis(Vector3.RIGHT, a + lead) * Vector3(0, 0.286, 0)]),
			0.0021, 3, Cars.CHROME, Cars.METAL, false)
