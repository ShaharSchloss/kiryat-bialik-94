extends RefCounted
## Parked motorcycles, scooters and bicycles of the early 1990s, as recognisable
## types without badges or logos. Forward is -Z. Parts are keyed by material.

const Geo := preload("res://scripts/geo.gd")


static func _tool(parts: Dictionary, key: String) -> SurfaceTool:
	if not parts.has(key):
		parts[key] = Geo.tool()
	return parts[key]


static func _put(parts: Dictionary, key: String, mesh: Mesh, xform: Transform3D) -> void:
	_tool(parts, key).append_from(Geo.plain(mesh), 0, xform)


static func _box(parts: Dictionary, key: String, size: Vector3, pos: Vector3, tilt := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_put(parts, key, mesh, Transform3D(Basis(Vector3.RIGHT, tilt), pos))


static func _tube(parts: Dictionary, key: String, a: Vector3, b: Vector3, radius: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 6
	mesh.rings = 0
	_put(parts, key, mesh, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5))


static func _wheel(parts: Dictionary, z: float, radius: float, tire: float) -> void:
	var ring := TorusMesh.new()
	ring.outer_radius = radius
	ring.inner_radius = radius - tire
	ring.rings = 18
	ring.ring_segments = 6
	var centre := Vector3(0, radius, z)
	_put(parts, "car_trim", ring, Transform3D(Basis(Vector3.BACK, PI * 0.5), centre))
	_tube(parts, "car_chrome", centre + Vector3(-0.07, 0, 0), centre + Vector3(0.07, 0, 0), 0.045)
	for k in 4:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.012, (radius - tire) * 2.0, 0.012)
		_put(parts, "car_chrome", mesh, Transform3D(Basis(Vector3.RIGHT, k * PI / 4.0), centre))


static func _done(parts: Dictionary) -> Dictionary:
	var out := {}
	for key in parts:
		out[key] = (parts[key] as SurfaceTool).commit()
	return out


## A motorcycle or scooter from a vehicle spec, with or without its wheels.
static func make(spec: Dictionary, with_wheels: bool) -> Dictionary:
	if spec.kind == "scooter":
		return scooter(spec.paint, spec.get("square", false), with_wheels)
	return enduro(spec.paint, spec.accent, spec.get("square", false), with_wheels)


## [z, radius, tyre] of the front and rear wheel.
static func wheels(is_scooter: bool, rugged: bool) -> Array:
	if is_scooter:
		return [[-0.62, 0.23, 0.09 if rugged else 0.07], [0.56, 0.23, 0.10 if rugged else 0.075]]
	return [[-0.70, 0.34, 0.075], [0.68, 0.31, 0.09]]


## One wheel on its own, standing on y = 0 at z = 0.
static func wheel(radius: float, tire: float) -> Dictionary:
	var p := {}
	_wheel(p, 0.0, radius, tire)
	return _done(p)


## Trail / enduro bike (TSX, TSW and DT50 families): tall, high front guard.
static func enduro(paint: String, accent: String, square_lamp: bool, with_wheels := true) -> Dictionary:
	var p := {}
	if with_wheels:
		for info in wheels(false, false):
			_wheel(p, info[0], info[1], info[2])
	for x in [-0.09, 0.09]:
		_tube(p, "car_chrome", Vector3(x, 0.34, -0.70), Vector3(x, 1.03, -0.43), 0.028)
		_tube(p, "car_trim", Vector3(x, 0.31, 0.68), Vector3(x * 0.8, 0.46, 0.12), 0.03)  # swingarm
	_tube(p, "car_trim", Vector3(0, 0.96, -0.45), Vector3(0, 0.36, -0.12), 0.035)
	_tube(p, "car_trim", Vector3(0, 0.90, -0.42), Vector3(0, 0.74, 0.55), 0.032)
	_tube(p, "car_trim", Vector3(0, 0.36, -0.12), Vector3(0, 0.46, 0.18), 0.035)
	_tube(p, "car_chrome", Vector3(0.10, 0.45, 0.10), Vector3(0.11, 0.82, 0.50), 0.022)  # shock
	_box(p, "car_trim", Vector3(0.22, 0.24, 0.30), Vector3(0, 0.45, -0.02))  # engine
	for k in 4:
		_box(p, "car_chrome", Vector3(0.24, 0.018, 0.20), Vector3(0, 0.50 + k * 0.045, -0.06))
	_box(p, paint, Vector3(0.28, 0.22, 0.38), Vector3(0, 0.83, -0.16), -0.12)  # tank
	_box(p, accent, Vector3(0.29, 0.06, 0.30), Vector3(0, 0.86, -0.16), -0.12)
	_box(p, "car_trim", Vector3(0.21, 0.10, 0.64), Vector3(0, 0.87, 0.34), 0.03)  # seat
	_box(p, paint, Vector3(0.27, 0.19, 0.30), Vector3(0, 0.69, 0.30), 0.2)  # side panels
	_box(p, accent, Vector3(0.28, 0.05, 0.22), Vector3(0, 0.68, 0.30), 0.2)
	_box(p, paint, Vector3(0.18, 0.04, 0.42), Vector3(0, 0.85, 0.79), -0.22)  # rear guard
	_box(p, "car_tail", Vector3(0.10, 0.07, 0.04), Vector3(0, 0.84, 1.00))
	_box(p, paint, Vector3(0.18, 0.035, 0.30), Vector3(0, 0.78, -0.82), 0.22)  # high front guard
	_box(p, paint, Vector3(0.18, 0.035, 0.24), Vector3(0, 0.76, -0.56), -0.18)
	_box(p, paint, Vector3(0.24, 0.26 if square_lamp else 0.20, 0.10), Vector3(0, 0.99, -0.52), -0.2)
	_box(p, "car_lamp", Vector3(0.15, 0.13 if square_lamp else 0.11, 0.03), Vector3(0, 0.98, -0.585), -0.2)
	_tube(p, "car_trim", Vector3(-0.38, 1.10, -0.38), Vector3(0.38, 1.10, -0.38), 0.018)
	for x in [-0.30, 0.30]:
		_tube(p, "car_chrome", Vector3(x, 1.11, -0.38), Vector3(x * 1.15, 1.26, -0.42), 0.008)  # mirrors
		_box(p, "car_trim", Vector3(0.10, 0.06, 0.02), Vector3(x * 1.15, 1.28, -0.42))
	_tube(p, "car_chrome", Vector3(0.13, 0.40, -0.14), Vector3(0.16, 0.66, 0.22), 0.028)
	_tube(p, "car_chrome", Vector3(0.16, 0.66, 0.22), Vector3(0.16, 0.76, 0.86), 0.05)  # exhaust
	_tube(p, "car_trim", Vector3(-0.08, 0.34, 0.12), Vector3(-0.30, 0.02, 0.20), 0.016)  # stand
	return _done(p)


## 50 cc scooter. `rugged` gives the chunky Typhoon shape, else a rounder one.
static func scooter(paint: String, rugged: bool, with_wheels := true) -> Dictionary:
	var p := {}
	var wide := 0.38 if rugged else 0.32
	if with_wheels:
		for info in wheels(true, rugged):
			_wheel(p, info[0], info[1], info[2])
	_box(p, "car_trim", Vector3(wide + 0.06, 0.08, 0.52), Vector3(0, 0.30, -0.08))  # floor
	_box(p, paint, Vector3(wide, 0.66, 0.09), Vector3(0, 0.66, -0.40), 0.24)  # leg shield
	_box(p, paint, Vector3(wide * 0.7, 0.16, 0.30), Vector3(0, 0.51, -0.62))  # front guard
	_box(p, paint, Vector3(wide, 0.30, 0.66), Vector3(0, 0.52, 0.48))  # rear body
	_box(p, paint, Vector3(wide * 0.82, 0.14, 0.34), Vector3(0, 0.66, 0.76), -0.25)
	_box(p, "car_trim", Vector3(wide * 0.75, 0.10, 0.66), Vector3(0, 0.73, 0.40))  # seat
	_box(p, "car_trim", Vector3(wide + 0.02, 0.07, 0.66), Vector3(0, 0.38, 0.48))
	_tube(p, "car_chrome", Vector3(0, 0.55, -0.55), Vector3(0, 1.02, -0.36), 0.03)
	_box(p, paint, Vector3(0.26, 0.18, 0.16), Vector3(0, 1.02, -0.36))  # headset
	_box(p, "car_lamp", Vector3(0.16, 0.10, 0.03), Vector3(0, 1.01, -0.45))
	_tube(p, "car_trim", Vector3(-0.34, 1.07, -0.34), Vector3(0.34, 1.07, -0.34), 0.018)
	_box(p, "car_tail", Vector3(0.16, 0.07, 0.03), Vector3(0, 0.62, 0.90))
	if rugged:
		for x in [-0.2, 0.2]:
			_tube(p, "car_trim", Vector3(x, 0.45, -0.52), Vector3(x * 0.7, 0.98, -0.42), 0.02)  # guard bars
		_tube(p, "car_trim", Vector3(-0.2, 0.78, 0.78), Vector3(0.2, 0.78, 0.78), 0.02)  # rack
	_tube(p, "car_chrome", Vector3(0.20, 0.28, 0.20), Vector3(0.22, 0.34, 0.80), 0.05)
	_tube(p, "car_trim", Vector3(-0.10, 0.28, 0.20), Vector3(-0.26, 0.02, 0.28), 0.016)
	return _done(p)


static func bicycle(paint: String) -> Dictionary:
	var p := {}
	_wheel(p, -0.54, 0.33, 0.035)
	_wheel(p, 0.52, 0.33, 0.035)
	var bracket := Vector3(0, 0.30, 0.06)
	var saddle := Vector3(0, 0.80, 0.19)
	var head := Vector3(0, 0.80, -0.34)
	var rear := Vector3(0, 0.33, 0.52)
	for pair in [[bracket, saddle], [saddle, head], [head, bracket], [bracket, rear], [saddle, rear],
			[head, Vector3(0, 0.33, -0.54)], [head, Vector3(0, 0.96, -0.30)]]:
		_tube(p, paint, pair[0], pair[1], 0.018)
	_box(p, "car_trim", Vector3(0.09, 0.05, 0.24), Vector3(0, 0.85, 0.22))
	_tube(p, "car_trim", Vector3(-0.25, 0.97, -0.30), Vector3(0.25, 0.97, -0.30), 0.016)
	_tube(p, "car_chrome", Vector3(-0.14, 0.30, 0.06), Vector3(0.14, 0.30, 0.06), 0.014)  # pedals
	return _done(p)
