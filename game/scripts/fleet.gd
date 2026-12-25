extends RefCounted
## The meshes and materials of every car and two-wheeler. Each shape is built
## once and shared; only the paint differs from one vehicle to the next. Level 0
## is for close by, level 1 for further off.

const Cars := preload("res://scripts/car_mesh_90s.gd")
const Bikes := preload("res://scripts/bike_90s.gd")
const Geo := preload("res://scripts/geo.gd")

const NEAR := 22.0  # beyond this the light version is drawn
const PLATES := {"saloon": "94-214-06", "wagon": "94-587-31", "hatch": "61-330-27", "pickup": "94-761-18"}
const SHIRTS := [Color(0.10, 0.19, 0.34), Color(0.55, 0.50, 0.40), Color(0.30, 0.07, 0.07), Color(0.12, 0.24, 0.15)]

## The painted, rounded vehicles of fleet4.gd in place of these.
static var painted := true
static var _cache := {}
static var _mats := {}
## How many shapes have been built so far (vehicles.gd spreads the work out).
static var built := 0


static func materials() -> Dictionary:
	if _mats.is_empty():
		_mats = Cars.materials()
	return _mats


static func _four() -> GDScript:
	return load("res://scripts/fleet4.gd")


static func wheel_key() -> String:
	return "car_wheel" if painted else "car_detail"


## The material of one part of this vehicle.
static func material(spec: Dictionary, key: String) -> Material:
	return _four().material(spec, key) if painted else materials()[colour(spec, key)]


static func style(spec: Dictionary) -> String:
	return spec.get("style", "saloon")


static func _shaped(key: String, make: Callable) -> Variant:
	if not _cache.has(key):
		_cache[key] = make.call()
		built += 1
	return _cache[key]


## A car's bodywork, without wheels, keyed by "paint" and material names.
static func car_body(kind: String, level: int) -> Dictionary:
	if painted:
		return _shaped("body4 %s %d" % [kind, level], func() -> Dictionary: return _four().car_body(kind, level))
	return _shaped("body %s %d" % [kind, level],
		func() -> Dictionary: return Cars.body(kind, "paint", PLATES[kind], level))


static func car_wheel(kind: String, level: int) -> ArrayMesh:
	if painted:
		return _shaped("wheel4 %s %d" % [kind, level], func() -> ArrayMesh: return _four().car_wheel(kind, level))
	return _shaped("wheel %s %d" % [kind, level], func() -> ArrayMesh: return Cars.wheel(kind, level))


## Where a car's wheels stand, each with the turn that faces its hubcap outwards.
static func car_wheel_places(kind: String) -> Array:
	var s: Dictionary = Cars.STYLES[kind]
	var x: float = s.width * 0.5 - 0.115
	var out := []
	for side in [-1.0, 1.0]:
		for z in s.axles:
			out.append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(side * x, s.wheel, z)))
	return out


## [front end, rear end] of a car, in z.
static func car_ends(kind: String) -> Vector2:
	var s: Dictionary = Cars.STYLES[kind]
	return Vector2(s.front, s.rear)


static func driver(kind: String, who: int) -> ArrayMesh:
	var shirt: int = posmod(who, SHIRTS.size())
	return _shaped("driver %s %d" % [kind, shirt],
		func() -> ArrayMesh: return Cars.driver(kind, SHIRTS[shirt]))


static func _merge(into: Dictionary, key: String, mesh: ArrayMesh, at := Transform3D()) -> void:
	if not into.has(key):
		into[key] = Geo.tool()
	(into[key] as SurfaceTool).append_from(mesh, 0, at)


static func _commit(tools: Dictionary) -> Dictionary:
	var out := {}
	for key in tools:
		out[key] = (tools[key] as SurfaceTool).commit()
	return out


## Body and wheels in one mesh per material.
static func _whole_car(kind: String, level: int) -> Dictionary:
	var tools := {}
	var body := car_body(kind, level)
	for key in body:
		_merge(tools, key, body[key])
	for at in car_wheel_places(kind):
		_merge(tools, wheel_key(), car_wheel(kind, level), at)
	return _commit(tools)


static func _bike_shape(spec: Dictionary) -> Dictionary:
	return {"kind": spec.kind, "square": spec.get("square", false), "paint": "paint", "accent": "accent"}


## A whole motorcycle or scooter, keyed by "paint", "accent" and material names.
static func bike(spec: Dictionary, level: int) -> Dictionary:
	if painted:
		return _four().Bikes4.shape(spec, level)
	var shape := _bike_shape(spec)
	return _shaped("bike %s %s %d" % [shape.kind, shape.square, level],
		func() -> Dictionary: return Bikes.make(shape, true, "94-108-52", level))


## The same without its wheels, for the one being ridden.
static func bike_frame(spec: Dictionary) -> Dictionary:
	if painted:
		return _four().Bikes4.frame(spec)
	var shape := _bike_shape(spec)
	return _shaped("frame %s %s" % [shape.kind, shape.square],
		func() -> Dictionary: return Bikes.make(shape, false))


static func bike_wheel(info: Array) -> ArrayMesh:
	if painted:
		return _four().Bikes4.wheel(info)
	return _shaped("spin %s" % [info], func() -> ArrayMesh: return Bikes.wheel(info))


## The material name behind a mesh key, for this vehicle's colours.
static func colour(spec: Dictionary, key: String) -> String:
	if key == "paint":
		return spec.paint
	if key == "accent":
		return spec.get("accent", "car_white")
	return key


## The meshes of a whole vehicle at one level, still keyed by part.
static func shape(spec: Dictionary, level: int) -> Dictionary:
	if spec.kind != "car":
		return bike(spec, level)
	var kind := style(spec)
	return _shaped("car %s %d %s" % [kind, level, painted], func() -> Dictionary: return _whole_car(kind, level))


## A car's parts with its dents beaten in (the wheels are left round).
static func dented(spec: Dictionary, level: int, dents: Array, apply: Callable) -> Dictionary:
	var tools := {}
	var kind := style(spec)
	var body := car_body(kind, level)
	for key in body:
		_merge(tools, key, apply.call(body[key], dents))
	for at in car_wheel_places(kind):
		_merge(tools, wheel_key(), car_wheel(kind, level), at)
	return _commit(tools)
