extends Node3D
## Every parked car, motorcycle and scooter; the one being used is a live node
## (car.gd). Each parked one is drawn in detail close by and lightly further off,
## from meshes shared by all of its shape.

const Car := preload("res://scripts/car.gd")
const Dents := preload("res://scripts/dents.gd")
const Fleet := preload("res://scripts/fleet.gd")
const Geo := preload("res://scripts/geo.gd")

const PARKED_BIKE_LAYER := 32

## Each entry: {spec, pos (ground point), yaw, body, visual}.
var parked: Array = []
var _mats: Dictionary
var _meshes: Array[MeshInstance3D] = []
## Vehicles still waiting for their detailed version.
var _bare: Array = []


func _init() -> void:
	_mats = Fleet.materials().duplicate()
	var blob := StandardMaterial3D.new()
	blob.albedo_texture = load("res://textures/blob.png")
	blob.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blob.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats["blob"] = blob
	var shade := StandardMaterial3D.new()
	shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["shade"] = shade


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
	box.size = Vector3(0.6, 1.1, 1.9)
	col.position.y = 0.65
	if car_shaped:
		var ends := Fleet.car_ends(Fleet.style(spec))
		box.size = Vector3(1.8, 1.4, ends.y - ends.x)
		col.position = Vector3(0, 0.8, (ends.x + ends.y) * 0.5)
	col.shape = box
	body.add_child(col)
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	var entry := {"spec": spec, "pos": pos, "yaw": yaw, "body": body}
	entry.visual = dress(spec)
	(entry.visual as Node3D).transform = _place(entry)
	add_child(entry.visual)
	parked.append(entry)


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


func _drop(entry: Dictionary) -> void:
	entry.body.collision_layer = 0
	entry.body.queue_free()
	entry.visual.visible = false
	entry.visual.queue_free()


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
	_drop(entry)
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
		_drop(parked[i])
		parked.remove_at(i)
	if not gone.is_empty():
		_rebuild()


## A vehicle to look at: a light version of it, and the detailed one that takes
## its place close by. `far_end` is how far it is drawn at all (0: always), and
## `who` >= 0 seats somebody at the wheel of a car.
func dress(spec: Dictionary, far_end := 0.0, who := -1) -> Node3D:
	var visual := Node3D.new()
	visual.set_meta("spec", spec)
	visual.set_meta("far_end", far_end)
	visual.set_meta("who", who)
	_add_level(visual, 1)
	_bare.append(visual)
	return visual


func _add_level(visual: Node3D, level: int) -> void:
	var spec: Dictionary = visual.get_meta("spec")
	var meshes := _meshes_of(spec, level)
	var far_end: float = visual.get_meta("far_end")
	for key in meshes:
		var mi := _instance(meshes[key], Fleet.material(spec, key), level, far_end)
		mi.set_meta("key", key)
		visual.add_child(mi)


func _instance(mesh: ArrayMesh, material: Material, level: int, far_end: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.set_meta("level", level)
	# Shadows come from the merged mesh below and the blobs.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if level == 0:
		mi.visibility_range_end = Fleet.NEAR
	else:
		mi.visibility_range_end = far_end
	return mi


func _meshes_of(spec: Dictionary, level: int) -> Dictionary:
	var dents: Array = spec.get("dents", [])
	if spec.kind == "car" and not dents.is_empty():
		return Fleet.dented(spec, level, dents, Dents.apply)
	return Fleet.shape(spec, level)


## The same vehicle with other dents (or none).
func remesh(visual: Node3D, spec: Dictionary) -> void:
	visual.set_meta("spec", spec)
	var levels := {}
	for mi in visual.get_children():
		if mi.has_meta("key"):
			var level: int = mi.get_meta("level")
			if not levels.has(level):
				levels[level] = _meshes_of(spec, level)
			mi.mesh = levels[level][mi.get_meta("key")]


## Add the detailed version, after which the light one is for further off.
func _fill_near(visual: Node3D) -> void:
	for mi in visual.get_children():
		if mi.has_meta("level"):
			mi.visibility_range_begin = Fleet.NEAR
	_add_level(visual, 0)
	var spec: Dictionary = visual.get_meta("spec")
	var who: int = visual.get_meta("who")
	if who >= 0 and spec.kind == "car":
		visual.add_child(_instance(Fleet.driver(Fleet.style(spec), who), Fleet.material(spec, "car_detail"), 0, 0.0))


## The detailed shapes are built one a frame, so that the game does not stall
## while it starts.
func _process(_delta: float) -> void:
	while not _bare.is_empty():
		var visual = _bare.pop_front()
		if not is_instance_valid(visual):
			continue
		var before: int = Fleet.built
		_fill_near(visual)
		if Fleet.built != before:
			return


## The blobs under the parked vehicles, and one mesh that casts all their shadows.
func _rebuild() -> void:
	var blobs := Geo.tool()
	var shade := Geo.tool()
	for entry in parked:
		var basis := Basis(Vector3.UP, entry.yaw)
		var size := Vector2(1.0, 2.3)
		var centre: Vector3 = entry.pos
		if entry.spec.kind == "car":
			var ends := Fleet.car_ends(Fleet.style(entry.spec))
			size = Vector2(2.8, ends.y - ends.x + 1.2)
			centre += basis.z * (ends.x + ends.y) * 0.5
		Geo.card(blobs, centre + Vector3(0, 0.02, 0), basis.x * size.x, -basis.z * size.y, Vector3.UP)
		var place := _place(entry)
		if entry.spec.kind == "car":
			_cast_car(shade, Fleet.style(entry.spec), place)
		else:
			var meshes := Fleet.shape(entry.spec, 1)
			for key in meshes:
				_cast(shade, meshes[key], place)
	for mesh in _meshes:
		remove_child(mesh)
		mesh.queue_free()
	_meshes.clear()
	if parked.is_empty():
		return
	for made in [[blobs, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "blob"],
			[shade, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "car_trim"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (made[0] as SurfaceTool).commit()
		mi.cast_shadow = made[1]
		mi.material_override = _mats[made[2]]
		if made[1] == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			mi.material_override = _mats["shade"]
		add_child(mi)
		_meshes.append(mi)


## Two-wheelers lean on their stands.
func _place(entry: Dictionary) -> Transform3D:
	var basis := Basis(Vector3.UP, entry.yaw)
	return Transform3D(basis if entry.spec.kind == "car" else basis * Basis(Vector3.BACK, 0.08), entry.pos)


## Only the outline matters to a shadow: a car casts that of its side view,
## with the body as wide as it is and the cabin a little narrower.
static func _cast_car(shade: SurfaceTool, kind: String, place: Transform3D) -> void:
	var c: Dictionary = Fleet.Cars.STYLES[kind]
	_cast_slab(shade, [Vector2(c.front, 0.34), Vector2(c.front, c.belt - 0.17), Vector2(c.cowl, c.belt),
		Vector2(c.rear, c.belt - 0.04), Vector2(c.rear, 0.34)], c.width * 0.5, place)
	_cast_slab(shade, [Vector2(c.cowl, c.belt), Vector2(c.roof0, c.roof), Vector2(c.roof1, c.roof),
		Vector2(c.back, c.belt)], c.width * 0.5 - 0.16, place)


## A convex side outline of (z, y) points, as thick as twice `half`.
static func _cast_slab(shade: SurfaceTool, outline: Array, half: float, place: Transform3D) -> void:
	var at := func(p: Vector2, side: float) -> Vector3: return place * Vector3(side * half, p.y, p.x)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		for v in [at.call(a, -1.0), at.call(b, 1.0), at.call(b, -1.0), at.call(a, -1.0), at.call(a, 1.0), at.call(b, 1.0)]:
			shade.add_vertex(v)
	for i in range(1, outline.size() - 1):
		for v in [at.call(outline[0], 1.0), at.call(outline[i + 1], 1.0), at.call(outline[i], 1.0),
				at.call(outline[0], -1.0), at.call(outline[i], -1.0), at.call(outline[i + 1], -1.0)]:
			shade.add_vertex(v)


## A two-wheeler's light version casts its shadow as it is.
static func _cast(shade: SurfaceTool, mesh: ArrayMesh, place: Transform3D) -> void:
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order = arrays[Mesh.ARRAY_INDEX]
		if order == null or order.is_empty():
			for v in vertices:
				shade.add_vertex(place * v)
		else:
			for i in order:
				shade.add_vertex(place * vertices[i])
