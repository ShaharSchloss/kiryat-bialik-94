extends Node3D
## Every parked car, motorcycle and scooter. Parked ones are merged into one mesh
## per material (few draw calls); the one being used is a live node (car.gd).
## Taking a vehicle removes it from the merged meshes, leaving it puts it back
## the next time another one is taken.

const Car := preload("res://scripts/car.gd")
const Dents := preload("res://scripts/dents.gd")
const CarMesh := preload("res://scripts/car_mesh.gd")
const TwoWheelers := preload("res://scripts/two_wheelers.gd")
const Geo := preload("res://scripts/geo.gd")

const PARKED_BIKE_LAYER := 32

## Each entry: {spec, pos (ground point), yaw, body}.
var parked: Array = []
var _mats: Dictionary
var _meshes: Array[MeshInstance3D] = []
var _cache := {}


func _init() -> void:
	_mats = CarMesh.materials()
	var blob := StandardMaterial3D.new()
	blob.albedo_texture = load("res://textures/blob.png")
	blob.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blob.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats["blob"] = blob


static func reach(spec: Dictionary) -> float:
	return 3.8 if spec.kind == "car" else 2.2


func setup(specs: Array) -> void:
	for spec in specs:
		_add(spec, spec.pos, spec.yaw)
	_rebuild()


func _add(spec: Dictionary, pos: Vector3, yaw: float) -> void:
	var car_shaped: bool = spec.kind == "car"
	var body := StaticBody3D.new()
	body.collision_layer = 1 if car_shaped else PARKED_BIKE_LAYER
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.4, 4.2) if car_shaped else Vector3(0.6, 1.1, 1.9)
	col.shape = box
	col.position.y = 0.8 if car_shaped else 0.65
	body.add_child(col)
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	parked.append({"spec": spec, "pos": pos, "yaw": yaw, "body": body})


## Index of the closest vehicle within reach that no fence separates, or -1.
## Returns [index, distance / reach].
func nearest(from: Vector3) -> Array:
	var best := -1
	var best_score := 1.0
	for i in parked.size():
		var entry: Dictionary = parked[i]
		var score: float = from.distance_to(entry.pos) / reach(entry.spec)
		if score < best_score and clear_between(from, entry.pos):
			best = i
			best_score = score
	return [best, best_score]


## No reaching through railings.
func clear_between(a: Vector3, b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.9, 0), b + Vector3(0, 0.9, 0), 16)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A live vehicle that is not part of the parked set.
func spawn(spec: Dictionary, pos: Vector3, yaw: float) -> CharacterBody3D:
	var node := Car.new()
	node.spec = spec
	get_parent().add_child(node)
	node.global_position = pos - Vector3(0, Car.pavement(pos), 0)
	node.rotation.y = yaw
	node.reset_physics_interpolation()
	return node


func take(index: int) -> CharacterBody3D:
	var entry: Dictionary = parked[index]
	parked.remove_at(index)
	entry.body.collision_layer = 0
	entry.body.queue_free()
	_rebuild()
	return spawn(entry.spec, entry.pos, entry.yaw)


func park(node: CharacterBody3D) -> void:
	var pos := node.global_position
	_add(node.spec, pos + Vector3(0, Car.pavement(pos), 0), node.rotation.y)
	node.collision_layer = 0
	node.queue_free()
	_rebuild()


## Vehicles taken from the traffic and left about do not pile up for ever.
func trim_stolen(keep: int, from: Vector3) -> void:
	var left: Array = []
	for i in parked.size():
		if parked[i].spec.get("stolen", false):
			left.append(i)
	var spare := left.size() - keep
	var gone: Array = []
	for i in left:  # the oldest first
		if gone.size() < spare and (parked[i].pos as Vector3).distance_to(from) > 45.0:
			gone.append(i)
	gone.reverse()
	for i in gone:
		parked[i].body.collision_layer = 0
		parked[i].body.queue_free()
		parked.remove_at(i)
	if not gone.is_empty():
		_rebuild()


## Meshes of one vehicle as [material key, mesh, local transform].
func _parts(spec: Dictionary) -> Array:
	var dents: Array = spec.get("dents", [])
	var key := "%s %s %s %s %s" % [spec.kind, spec.paint, spec.get("accent", ""), spec.get("square", false), dents]
	if _cache.has(key):
		return _cache[key]
	var out := []
	if spec.kind == "car":
		var body := CarMesh.body(spec.paint)
		if not dents.is_empty():
			for mat in body:
				body[mat] = Dents.apply(body[mat], dents)
		for mat in body:
			out.append([mat, body[mat], Transform3D()])
		var wheel := CarMesh.wheel()
		for x in [-CarMesh.WHEEL_X, CarMesh.WHEEL_X]:
			for z in [-CarMesh.WHEEL_Z, CarMesh.WHEEL_Z]:
				for mat in wheel:
					out.append([mat, wheel[mat], Transform3D(Basis(), Vector3(x, CarMesh.WHEEL_R, z))])
	else:
		var bike := TwoWheelers.make(spec, true)
		for mat in bike:
			out.append([mat, bike[mat], Transform3D()])
	_cache[key] = out
	return out


func _rebuild() -> void:
	var tools := {}
	for entry in parked:
		var car_shaped: bool = entry.spec.kind == "car"
		var basis := Basis(Vector3.UP, entry.yaw)
		# Two-wheelers lean on their stands.
		var place := Transform3D(basis if car_shaped else basis * Basis(Vector3.BACK, 0.08), entry.pos)
		for part in _parts(entry.spec):
			if not tools.has(part[0]):
				tools[part[0]] = Geo.tool()
			(tools[part[0]] as SurfaceTool).append_from(part[1], 0, place * (part[2] as Transform3D))
		if not tools.has("blob"):
			tools["blob"] = Geo.tool()
		var size := Vector2(2.8, 5.4) if car_shaped else Vector2(1.0, 2.3)
		Geo.card(tools["blob"], entry.pos + Vector3(0, 0.02, 0), basis.x * size.x, -basis.z * size.y, Vector3.UP)
	for mesh in _meshes:
		remove_child(mesh)
		mesh.queue_free()
	_meshes.clear()
	for mat in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[mat] as SurfaceTool).commit()
		mi.material_override = _mats[mat]
		add_child(mi)
		_meshes.append(mi)
