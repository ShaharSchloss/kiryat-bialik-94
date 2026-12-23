extends RefCounted
## A boxy-but-shaped saloon of the late 1980s, built from side profiles.
## Parts come back grouped by material so parked cars can be merged into the
## world's batches. Forward is -Z.

const Geo := preload("res://scripts/geo.gd")

const WHEEL_X := 0.80
const WHEEL_Z := 1.35
const WHEEL_R := 0.36

# (z, y) side profiles.
const BODY := [Vector2(-2.12, 0.40), Vector2(-2.16, 0.64), Vector2(-2.03, 0.80), Vector2(-1.05, 0.95),
	Vector2(1.45, 0.99), Vector2(2.06, 0.95), Vector2(2.16, 0.72), Vector2(2.13, 0.40),
	Vector2(1.82, 0.34), Vector2(1.76, 0.62), Vector2(1.57, 0.76), Vector2(1.35, 0.80),
	Vector2(1.13, 0.76), Vector2(0.94, 0.62), Vector2(0.88, 0.34), Vector2(-0.88, 0.34),
	Vector2(-0.94, 0.62), Vector2(-1.13, 0.76), Vector2(-1.35, 0.80), Vector2(-1.57, 0.76),
	Vector2(-1.76, 0.62), Vector2(-1.82, 0.34)]
const GLASS := [Vector2(-1.05, 0.94), Vector2(-0.40, 1.40), Vector2(0.10, 1.45), Vector2(0.74, 1.42),
	Vector2(1.45, 0.98)]
const ROOF := [Vector2(-0.46, 1.37), Vector2(-0.38, 1.43), Vector2(0.10, 1.49), Vector2(0.74, 1.46),
	Vector2(0.86, 1.37)]


static func materials() -> Dictionary:
	var out := {}
	var colors := {
		"car_red": [Color(0.55, 0.05, 0.04), 0.22, 0.55], "car_white": [Color(0.80, 0.79, 0.74), 0.3, 0.3],
		"car_blue": [Color(0.07, 0.17, 0.42), 0.22, 0.55], "car_beige": [Color(0.62, 0.52, 0.34), 0.3, 0.4],
		"car_green": [Color(0.07, 0.24, 0.17), 0.25, 0.5], "car_glass": [Color(0.10, 0.16, 0.20), 0.05, 0.8],
		"car_trim": [Color(0.05, 0.05, 0.055), 0.7, 0.0], "car_chrome": [Color(0.75, 0.75, 0.77), 0.2, 0.95],
		"car_lamp": [Color(0.95, 0.93, 0.80), 0.15, 0.3], "car_tail": [Color(0.50, 0.02, 0.02), 0.2, 0.3],
		"car_plate": [Color(0.93, 0.72, 0.05), 0.5, 0.0],
	}
	var glossy := {"car_red": 0.9, "car_white": 0.6, "car_blue": 0.9, "car_beige": 0.7, "car_green": 0.85,
		"car_glass": 1.3, "car_chrome": 1.5}
	var paint: Shader = load("res://shaders/paint.gdshader")
	for key in colors:
		if glossy.has(key):
			var shiny := ShaderMaterial.new()
			shiny.shader = paint
			shiny.set_shader_parameter("color", colors[key][0])
			shiny.set_shader_parameter("shine", glossy[key])
			out[key] = shiny
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = colors[key][0]
		m.roughness = colors[key][1]
		m.metallic = colors[key][2]
		out[key] = m
	return out


## Half width of a section at height y: tucked in at the sill and the shoulder,
## so light rolls over the sides instead of breaking on a box edge.
static func _half(y: float, bottom_y: float, top_y: float, half_bottom: float, half_top: float) -> float:
	var t := clampf((y - bottom_y) / (top_y - bottom_y), 0.0, 1.0)
	return lerpf(half_bottom, half_top, t) - 0.085 * pow(absf(t * 2.0 - 1.0), 2.5)


static func _extrude(st: SurfaceTool, profile: Array, bottom_y: float, top_y: float,
		half_bottom: float, half_top: float) -> void:
	var poly := PackedVector2Array(profile)
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var turn := 1.0 if area > 0.0 else -1.0
	var half := func(y: float) -> float: return _half(y, bottom_y, top_y, half_bottom, half_top)
	var side_normal := func(y: float, side: float) -> Vector3:
		var slope: float = (half.call(y + 0.02) - half.call(y - 0.02)) / 0.04
		return Vector3(side, -slope, 0).normalized()
	# The sides, cut into horizontal bands that follow the curve.
	var cuts := [bottom_y - 1.0]
	for t in [0.14, 0.32, 0.52, 0.72, 0.88]:
		cuts.append(lerpf(bottom_y, top_y, t))
	cuts.append(top_y + 1.0)
	for c in cuts.size() - 1:
		var band := PackedVector2Array([Vector2(-10, cuts[c]), Vector2(10, cuts[c]),
			Vector2(10, cuts[c + 1]), Vector2(-10, cuts[c + 1])])
		for piece in Geometry2D.intersect_polygons(poly, band):
			var idx := Geometry2D.triangulate_polygon(piece)
			for side in [-1.0, 1.0]:
				for i in range(0, idx.size(), 3):
					var pts := []
					var normals := []
					for k in 3:
						var q: Vector2 = piece[idx[i + k]]
						pts.append(Vector3(side * half.call(q.y), q.y, q.x))
						normals.append(side_normal.call(q.y, side))
					Geo.tri(st, pts, normals, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	# The skin across the car, following the outline; long steep edges are split
	# at the same heights so the two meet without gaps.
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var d := b - a
		var n := Vector3(0, -d.x, d.y).normalized() * turn
		var stops: Array = [0.0, 1.0]
		if absf(d.y) > 0.001:
			for c in range(1, cuts.size() - 1):
				var t: float = (cuts[c] - a.y) / d.y
				if t > 0.001 and t < 0.999:
					stops.append(t)
		stops.sort()
		for k in stops.size() - 1:
			var from := a + d * float(stops[k])
			var to := a + d * float(stops[k + 1])
			var wa: float = half.call(from.y)
			var wb: float = half.call(to.y)
			Geo.quad(st, [Vector3(-wa, from.y, from.x), Vector3(wa, from.y, from.x), Vector3(wb, to.y, to.x),
				Vector3(-wb, to.y, to.x)], [n, n, n, n], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func _box(st: SurfaceTool, size: Vector3, pos: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	st.append_from(Geo.plain(mesh), 0, Transform3D(Basis(), pos))


static func _cylinder(st: SurfaceTool, radius: float, width: float, pos: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 14
	mesh.rings = 0
	st.append_from(Geo.plain(mesh), 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), pos))


## Surfaces of one wheel centred on the origin, axle along X.
static func wheel() -> Dictionary:
	var tire := Geo.tool()
	var chrome := Geo.tool()
	var trim := Geo.tool()
	_cylinder(tire, WHEEL_R, 0.24, Vector3.ZERO)
	_cylinder(chrome, 0.21, 0.26, Vector3.ZERO)
	for k in 3:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.27, 0.05, 0.36)
		trim.append_from(Geo.plain(mesh), 0, Transform3D(Basis(Vector3.RIGHT, k * PI / 3.0), Vector3.ZERO))
	_cylinder(chrome, 0.07, 0.29, Vector3.ZERO)
	return {"car_trim": _merge(tire, trim), "car_chrome": chrome.commit()}


static func _merge(a: SurfaceTool, b: SurfaceTool) -> ArrayMesh:
	var st := Geo.tool()
	st.append_from(a.commit(), 0, Transform3D())
	st.append_from(b.commit(), 0, Transform3D())
	return st.commit()


## Body surfaces (no wheels), keyed by material name. `paint` picks the colour.
static func body(paint: String) -> Dictionary:
	var t := {}
	for key in [paint, "car_glass", "car_trim", "car_chrome", "car_lamp", "car_tail", "car_plate"]:
		t[key] = Geo.tool()
	_extrude(t[paint], BODY, 0.34, 0.99, 0.92, 0.88)
	_extrude(t["car_glass"], GLASS, 0.94, 1.45, 0.80, 0.68)
	_extrude(t[paint], ROOF, 1.37, 1.49, 0.72, 0.66)
	for x in [-0.77, 0.77]:
		_box(t[paint], Vector3(0.05, 0.46, 0.10), Vector3(x * 0.98, 1.19, 0.14))
		_box(t[paint], Vector3(0.20, 0.12, 0.10), Vector3(x * 1.2, 1.02, -0.86))  # mirrors
		_box(t["car_trim"], Vector3(0.03, 0.08, 1.75), Vector3(x * 1.15, 0.62, 0.0))  # side strip
		_box(t["car_trim"], Vector3(0.02, 0.56, 0.02), Vector3(x * 1.135, 0.68, -0.30))  # door gaps
		_box(t["car_trim"], Vector3(0.02, 0.56, 0.02), Vector3(x * 1.135, 0.68, 0.52))
		_box(t["car_chrome"], Vector3(0.02, 0.03, 0.14), Vector3(x * 1.14, 0.84, 0.30))  # handle
	for end in [-1.0, 1.0]:
		_box(t["car_trim"], Vector3(1.82, 0.20, 0.20), Vector3(0, 0.46, end * 2.11))
		_box(t["car_plate"], Vector3(0.52, 0.12, 0.02), Vector3(0, 0.50, end * 2.215))
	_box(t["car_trim"], Vector3(0.78, 0.16, 0.03), Vector3(0, 0.66, -2.165))
	_box(t["car_chrome"], Vector3(0.78, 0.02, 0.04), Vector3(0, 0.68, -2.175))
	for x in [-0.62, 0.62]:
		_box(t["car_lamp"], Vector3(0.36, 0.15, 0.04), Vector3(x, 0.67, -2.165))
		_box(t["car_tail"], Vector3(0.40, 0.16, 0.04), Vector3(x, 0.72, 2.165))
	var out := {}
	for key in t:
		out[key] = (t[key] as SurfaceTool).commit()
	return out
