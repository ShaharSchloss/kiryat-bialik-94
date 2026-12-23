extends "res://scripts/world_builder.gd"
## Blockout built from OpenStreetMap data (res://map/area.json, written by
## tools/osm_to_map.py). Geometry is merged into one mesh per material to keep
## draw calls low. Building heights without an OSM tag are assumed.
## Map data (c) OpenStreetMap contributors, ODbL.

const CAR_ROADS := ["motorway", "trunk", "primary", "secondary", "tertiary",
	"unclassified", "residential", "living_street", "service"]

var spawn_car := Vector3(0, 0.1, 0)
var spawn_player := Vector3(2.5, 0.1, 0)
var spawn_yaw := 0.0
var triangles := 0

var _tools := {}
var _walls := PackedVector3Array()


func build_map(data: Dictionary) -> void:
	_materials()
	_map_materials()
	_environment()
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_density = 0.0035
	var radius := float(data.radius)
	_box(Vector3(radius * 2 + 40, 1, radius * 2 + 40), Vector3(0, -0.5, 0), "soil")
	var school_grounds := _areas(data.areas)
	_roads(data.roads)
	_buildings(data.buildings, school_grounds)
	_commit()
	_wall_collision()
	_map_bounds(radius)
	_spawn_and_signs(data.roads)


func _map_materials() -> void:
	_mats["grass"] = _textured(Tex.grain(Color(0.24, 0.36, 0.16), 0.2, 0.6, 13), 4.0)
	_mats["pitch"] = _flat(Color(0.45, 0.22, 0.16), 0.9)
	# Facades use explicit UVs here: walls run at any angle, so world triplanar
	# mapping would smear the windows.
	for key in ["school", "stucco_a", "stucco_b"]:
		var m: StandardMaterial3D = _mats[key].duplicate()
		m.uv1_triplanar = false
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE
		_mats["wall_" + key] = m


# ---------------------------------------------------------------- mesh batching

func _tool(mat: String) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	return _tools[mat]


func _vertex(st: SurfaceTool, p: Vector3, normal: Vector3, uv := Vector2.ZERO) -> void:
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(p)


## Horizontal triangle facing up, whatever order the corners arrive in.
## (Godot front faces wind clockwise.)
func _flat_tri(mat: String, a: Vector2, b: Vector2, c: Vector2, y: float) -> void:
	if (b - a).cross(c - a) < 0.0:
		var t := b
		b = c
		c = t
	var st := _tool(mat)
	for p in [a, b, c]:
		_vertex(st, Vector3(p.x, y, p.y), Vector3.UP)
	triangles += 1


func _flat_polygon(mat: String, ring: PackedVector2Array, y: float) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		_flat_tri(mat, ring[idx[i]], ring[idx[i + 1]], ring[idx[i + 2]], y)


func _commit() -> void:
	for mat in _tools:
		var mi := MeshInstance3D.new()
		mi.mesh = _tools[mat].commit()
		mi.material_override = _mats[mat]
		mi.name = "Batch_" + mat
		add_child(mi)
	_tools.clear()


static func _ring(pts: Array) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for p in pts:
		ring.append(Vector2(p[0], p[1]))
	return ring


# ---------------------------------------------------------------- content

## Flat ground patches. Returns the school grounds polygons.
func _areas(areas: Array) -> Array:
	var grounds := []
	var mats := {"school": ["concrete", 0.004], "park": ["grass", 0.006],
		"pitch": ["pitch", 0.009], "parking": ["asphalt", 0.008]}
	for area in areas:
		var ring := _ring(area.pts)
		_flat_polygon(mats[area.kind][0], ring, mats[area.kind][1])
		if area.kind == "school":
			grounds.append(ring)
	return grounds


func _roads(roads: Array) -> void:
	for road in roads:
		var car_road: bool = road.type in CAR_ROADS
		var mat := "asphalt" if car_road else "pavers"
		var half := float(road.w) * 0.5
		# Small per-class height offsets so crossings don't flicker.
		var y := 0.014 if not car_road else (0.018 if road.type == "service" else 0.022)
		y += 0.0005 * CAR_ROADS.find(road.type) if car_road else 0.0
		var pts := _ring(road.pts)
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var side := (b - a).normalized().orthogonal() * half
			_flat_tri(mat, a + side, b + side, b - side, y)
			_flat_tri(mat, a + side, b - side, a - side, y)
			if car_road and float(road.w) >= 7.0:
				_dashes(a, b)
		# Round the joints and ends.
		for p in pts:
			for k in 8:
				_flat_tri(mat, p, p + Vector2.from_angle(TAU * k / 8.0) * half,
					p + Vector2.from_angle(TAU * (k + 1) / 8.0) * half, y - 0.0002)


func _dashes(a: Vector2, b: Vector2) -> void:
	var dir := (b - a).normalized()
	var side := dir.orthogonal() * 0.07
	var d := 1.0
	while d + 2.0 < a.distance_to(b):
		var s := a + dir * d
		var e := s + dir * 2.0
		_flat_tri("line", s + side, e + side, e - side, 0.03)
		_flat_tri("line", s + side, e - side, s - side, 0.03)
		d += 5.0


func _buildings(buildings: Array, school_grounds: Array) -> void:
	var n := 0
	for b in buildings:
		var ring := _ring(b.pts)
		var centre := Vector2.ZERO
		var area := 0.0
		for i in ring.size():
			centre += ring[i] / ring.size()
			area += ring[i].cross(ring[(i + 1) % ring.size()])
		if area < 0.0:
			ring.reverse()
		var school: bool = b.kind == "school"
		for ground in school_grounds:
			school = school or Geometry2D.is_point_in_polygon(centre, ground)
		var mat := "wall_school" if school else ("wall_stucco_a" if n % 2 == 0 else "wall_stucco_b")
		n += 1
		var h := float(b.h)
		var st := _tool(mat)
		var run := 0.0
		for i in ring.size():
			var p0 := ring[i]
			var p1 := ring[(i + 1) % ring.size()]
			var d := p1 - p0
			var length := d.length()
			var normal := Vector3(d.y, 0, -d.x).normalized()
			var b0 := Vector3(p0.x, 0, p0.y)
			var b1 := Vector3(p1.x, 0, p1.y)
			var t0 := b0 + Vector3.UP * h
			var t1 := b1 + Vector3.UP * h
			var u0 := run / 12.0
			var u1 := (run + length) / 12.0
			var quad := [[b1, u1, 0.0], [t1, u1, h], [t0, u0, h], [b1, u1, 0.0], [t0, u0, h], [b0, u0, 0.0]]
			for v in quad:
				_vertex(st, v[0], normal, Vector2(v[1], -float(v[2]) / 12.0))
				_walls.append(v[0])
			triangles += 2
			run += length
		_flat_polygon("concrete", ring, h)


func _wall_collision() -> void:
	if _walls.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_walls)
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _map_bounds(radius: float) -> void:
	var edge := radius + 4.0
	for x in [-edge, edge]:
		_box(Vector3(1, 6, edge * 2), Vector3(x, 3, 0), "metal").visible = false
	for z in [-edge, edge]:
		_box(Vector3(edge * 2, 6, 1), Vector3(0, 3, z), "metal").visible = false


## Start on the drivable road closest to the school (Nir Am if it is close),
## and put a school sign and a few street names at the roadside.
func _spawn_and_signs(roads: Array) -> void:
	var best := INF
	var best_point := Vector2.ZERO
	var best_dir := Vector2(1, 0)
	var best_width := 7.0
	var named := {}
	for road in roads:
		if not road.type in CAR_ROADS:
			continue
		var pts := _ring(road.pts)
		for i in pts.size() - 1:
			var p := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, pts[i], pts[i + 1])
			var score := p.length() - (60.0 if "ניר עם" in str(road.name) else 0.0)
			if score < best and pts[i].distance_to(pts[i + 1]) > 1.0:
				best = score
				best_point = p
				best_dir = (pts[i + 1] - pts[i]).normalized()
				best_width = float(road.w)
			var mid := (pts[i] + pts[i + 1]) * 0.5
			var length := pts[i].distance_to(pts[i + 1])
			if road.name != "" and (not named.has(road.name) or length > named[road.name][2]):
				named[road.name] = [mid, (pts[i + 1] - pts[i]).normalized(), length, float(road.w)]
	var right := best_dir.orthogonal()
	var car := best_point + right * best_width * 0.25
	var walker := best_point + right * (best_width * 0.5 + 1.2)
	spawn_car = Vector3(car.x, 0.1, car.y)
	spawn_player = Vector3(walker.x, 0.1, walker.y)
	spawn_yaw = atan2(-best_dir.x, -best_dir.y)

	var toward := -best_point if best_point.length() > 1.0 else -right
	var post := best_point - toward.normalized() * (best_width * 0.5 + 1.5) + best_dir * 8.0
	_sign("אורט ביאליק", post, atan2(toward.x, toward.y), 0.6, 3.6)

	var count := 0
	for road_name in named:
		var info: Array = named[road_name]
		var side: Vector2 = info[1].orthogonal()
		var at: Vector2 = info[0] + side * (info[3] * 0.5 + 0.8)
		_sign(str(road_name), at, atan2(-side.x, -side.y), 0.34, 3.0)
		count += 1
		if count >= 12:
			break


## Blue sign on a pole, readable from the side that `yaw` faces.
func _sign(text: String, at: Vector2, yaw: float, letters: float, height: float) -> void:
	var pos := Vector3(at.x, height, at.y)
	var face := Vector3(sin(yaw), 0, cos(yaw))
	_cylinder(0.06, height, Vector3(at.x, height * 0.5, at.y), "metal", true)
	var board := _box(Vector3(maxf(text.length() * letters * 0.6, 1.2), letters * 1.6, 0.08), pos, "sign_blue", 0)
	board.rotation.y = yaw
	_label(text, pos + face * 0.06, yaw, letters)
	_label(text, pos - face * 0.06, yaw + PI, letters)
