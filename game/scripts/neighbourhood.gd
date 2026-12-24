extends RefCounted
## The streets north-east of the school, up to Golan street.
##
## Street lines and building footprints were read from OpenStreetMap,
## (c) OpenStreetMap contributors, available under the Open Database Licence:
## https://www.openstreetmap.org/copyright
## The houses are our own design in the manner of the early 1990s, not copies of
## the real ones.
##
## In the tables s is metres along Nir Am from the HaGalil corner towards the
## south-east, and d is metres from Nir Am towards the north-east.

## Unconfirmed: whether HaHagana met Golan at a roundabout in 1992-95. It is a
## plain junction here; a roundabout would sit on the point below.
const HAGANA_GOLAN := Vector2(-92.5, 457.0)

## [name, points in world x/z, road width]
const STREETS := [
	["הגליל", [Vector2(77.7, 29.3), Vector2(74.3, 252.0), Vector2(72.0, 435.0), Vector2(84.0, 476.0)], 7.0],
	["גולן", [Vector2(72.0, 435.0), Vector2(-8.0, 444.0), HAGANA_GOLAN], 7.0],
	["חרמון", [Vector2(-7.7, 37.7), Vector2(-10.3, 443.5)], 6.0],
	["ההגנה", [Vector2(-84.0, 37.7), Vector2(-89.0, 255.0), HAGANA_GOLAN, Vector2(-94.0, 482.0)], 7.0],
	["כרמל", [Vector2(76.6, 115.0), Vector2(-8.5, 115.0)], 6.0],
	["עצמון", [Vector2(-9.0, 255.0), Vector2(-89.0, 255.0)], 6.0],
	["", [Vector2(77.3, 80.0), Vector2(104.0, 80.0)], 5.5],
	["", [Vector2(75.7, 180.0), Vector2(104.0, 180.0)], 5.5],
	["", [Vector2(73.6, 340.0), Vector2(104.0, 340.0)], 5.5],
	["", [Vector2(72.8, 412.0), Vector2(104.0, 412.0)], 5.5],
]
## Footpaths: the alleys named Carmel, Kanaan and Gilboa.
const PATHS := [
	[Vector2(-9.0, 123.0), Vector2(-86.0, 123.0)],
	[Vector2(-37.0, 123.0), Vector2(-37.0, 252.0)],
	[Vector2(-65.0, 123.0), Vector2(-65.0, 252.0)],
]
const NIR_AM := [Vector2(-196.0, 33.5), Vector2(80.0, 33.5)]
## Street signs: [text, x, z]
const SIGNS := [["חרמון", -3.3, 39.6], ["ההגנה", -79.5, 39.6], ["הגליל", 71.8, 39.6],
	["כרמל", -2.8, 109.6], ["כרמל", 71.0, 109.6], ["עצמון", -14.8, 249.6], ["עצמון", -83.3, 249.6],
	["גולן", 67.0, 430.0], ["גולן", -15.6, 437.6], ["סמ׳ כרמל", -13.6, 120.0],
	["סמ׳ כנען", -39.6, 126.5], ["סמ׳ גלבוע", -67.6, 126.5]]

## [s0, s1, d0, d1, floors, kind]; "block" shutters and balconies, "stilts" the
## same raised on columns, "house" a small one with a tiled roof.
const BUILDINGS := [
	# Between HaGalil and Hermon.
	[22.0, 80.0, 5.0, 16.0, 3, "stilts"], [18.5, 29.5, 29.5, 61.5, 3, "block"],
	[65.0, 76.0, 28.0, 59.0, 3, "block"], [40.0, 54.0, 46.0, 62.0, 2, "house"],
	[22.0, 54.0, 109.0, 120.0, 3, "stilts"], [55.0, 72.0, 94.0, 103.0, 2, "house"],
	[19.0, 31.0, 127.0, 162.5, 4, "block"], [64.0, 73.5, 129.0, 161.0, 3, "block"],
	[21.5, 31.0, 170.5, 205.0, 3, "block"], [59.0, 71.0, 168.0, 202.0, 4, "block"],
	[19.0, 30.5, 212.0, 250.0, 4, "block"], [61.0, 72.0, 208.5, 247.5, 3, "block"],
	[24.0, 74.5, 266.0, 278.0, 4, "stilts"], [19.5, 31.5, 309.0, 320.0, 2, "house"],
	[20.5, 32.0, 329.0, 340.0, 2, "house"], [22.5, 34.5, 351.0, 368.5, 2, "house"],
	[51.0, 59.5, 308.5, 321.5, 2, "house"], [74.0, 80.5, 307.0, 317.0, 2, "house"],
	[66.5, 80.0, 288.0, 300.5, 2, "house"], [66.5, 80.0, 330.0, 350.0, 2, "house"],
	[65.0, 77.5, 360.0, 370.0, 2, "house"], [72.0, 81.0, 377.0, 388.0, 2, "house"],
	# Between Hermon and HaHagana.
	[93.5, 112.0, 4.5, 24.0, 3, "block"], [99.0, 112.0, 28.0, 80.0, 4, "block"],
	[140.7, 148.0, 3.5, 14.5, 1, "house"], [140.7, 148.3, 23.0, 34.0, 1, "house"],
	[140.0, 150.5, 40.0, 52.0, 2, "house"], [141.0, 152.0, 57.0, 81.5, 2, "block"],
	[95.0, 110.0, 93.0, 115.5, 3, "block"], [97.0, 111.5, 123.0, 134.0, 2, "block"],
	[96.5, 111.0, 154.0, 179.0, 3, "block"], [97.5, 112.0, 190.0, 205.0, 2, "house"],
	[124.0, 134.0, 138.0, 197.0, 4, "stilts"], [125.0, 135.0, 106.0, 132.0, 3, "block"],
	[146.0, 156.0, 92.0, 113.0, 3, "block"], [147.0, 156.5, 155.5, 181.5, 3, "block"],
	[147.5, 156.5, 186.5, 211.0, 3, "block"], [100.0, 124.5, 224.0, 240.0, 3, "block"],
	[148.5, 160.0, 223.0, 270.0, 4, "stilts"], [102.5, 113.0, 273.0, 299.5, 3, "block"],
	[137.0, 150.5, 277.5, 326.0, 4, "block"], [104.0, 113.5, 313.5, 358.0, 3, "block"],
	[138.5, 151.0, 337.0, 354.0, 2, "block"], [102.5, 130.0, 367.0, 378.5, 3, "block"],
	[104.0, 128.5, 387.0, 398.0, 3, "block"], [146.5, 159.5, 374.5, 400.0, 4, "block"],
]
## Across the surrounding streets: seen, never walked up to.
const BACKDROP := [
	[-44.0, -21.0, 56.0, 76.0, 3], [-43.0, -26.0, 97.0, 113.0, 2], [-36.0, -19.0, 213.0, 228.0, 3],
	[-25.0, -12.5, 147.5, 176.0, 3], [-23.5, -12.0, 239.0, 283.0, 4], [-22.0, -10.0, 320.0, 367.0, 3],
	[-40.0, -9.0, 381.0, 408.0, 4],
	[182.5, 192.5, 3.0, 41.0, 3], [185.0, 194.5, 48.0, 80.0, 4], [184.0, 195.0, 86.5, 111.0, 3],
	[185.0, 195.5, 120.0, 145.0, 3], [184.5, 198.0, 151.5, 175.0, 4], [186.0, 200.0, 242.5, 264.0, 3],
	[188.0, 201.5, 274.0, 293.0, 4], [190.0, 200.5, 309.0, 336.0, 3], [191.0, 202.0, 344.0, 373.0, 4],
	[189.5, 201.0, 392.5, 412.0, 3],
]
## Beyond Golan, turned with the street: [x, z, length, depth, floors, yaw]
const BEYOND_GOLAN := [[24.0, 454.0, 70.0, 10.0, 3, 0.112], [45.0, 470.0, 36.0, 10.0, 4, 0.112],
	[-17.0, 481.0, 46.0, 12.0, 3, 0.15], [-64.0, 484.0, 34.0, 22.0, 3, 0.15]]

## The small commercial centre behind the long house that faces Nir Am, where the
## game's owner marked the Casino kiosk. Only that name and place are known; the
## rest of the row, and how it all looks, is our own design.
const CENTRE := Rect2(17.0, 59.0, 24.0, 5.0)
## Paved: the forecourt, and the way to it from Nir Am between the columns.
const FORECOURT := Rect2(16.0, 52.8, 26.0, 6.2)
const WAY_IN := Rect2(36.5, 39.6, 2.6, 13.2)
## Where people stand (x, z): three behind their counters, one at the shoe window.
const KIOSK := Vector2(29.0, 59.85)
const PIZZA := Vector2(33.8, 59.85)
const VIDEO := Vector2(24.2, 59.85)
const AT_WINDOW := Vector2(38.6, 58.3)

const TINTS := [Color(1.0, 0.98, 0.93), Color(1.0, 0.89, 0.72), Color(0.99, 0.84, 0.77),
	Color(0.88, 0.93, 0.96), Color(0.92, 0.95, 0.84), Color(1.0, 0.93, 0.83)]
const STOREY := 3.0
const STILTS := 2.6

const Geo := preload("res://scripts/geo.gd")

var w: Node3D  # the campus builder, whose batching and helpers are used
var _rng := RandomNumberGenerator.new()
var _rects: Array[Rect2] = []


static func at(s: float, d: float) -> Vector2:
	return Vector2(78.0 - s, 37.0 + d)


static func rect_of(entry: Array) -> Rect2:
	var a := at(entry[1], entry[2])
	var b := at(entry[0], entry[3])
	return Rect2(a, b - a)


func _init(builder: Node3D) -> void:
	w = builder
	_rng.seed = 1993


func build() -> void:
	_materials()
	for entry in BUILDINGS:
		_rects.append(rect_of(entry))
	_streets()
	_footpaths()
	for i in BUILDINGS.size():
		_house(i)
		_yard(i)
	_rects.append(CENTRE)
	_centre()
	_backdrop()
	_trees()
	_furniture()
	_map_data()
	w._zone = ""


func _materials() -> void:
	for name in ["hood_front", "hood_side", "hood_stair"]:
		var m: StandardMaterial3D = w._decal(name, 0.95)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		w._mats[name] = m
	w._mats["lawn"] = w._image("turf", 3.4, 1.0, Color(0.72, 0.98, 0.56))
	var tiles: StandardMaterial3D = w._decal("roof_tile", 0.85)
	tiles.cull_mode = BaseMaterial3D.CULL_DISABLED
	w._mats["roof_tile"] = tiles


## Which batch things at depth `z` go into; "fine" details are dropped sooner.
func _chunk(z: float, kind := "hood") -> void:
	w._zone = "%s%d|" % [kind, clampi(int((z - 37.0) / 110.0), 0, 3)]


# ---------------------------------------------------------------- geometry

## Distance from `p` to a polyline.
static func _reach(p: Vector2, points: Array) -> float:
	var best := INF
	for i in points.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1])))
	return best


## On a road or footpath other than street `skip`, give or take `margin`.
func on_street(p: Vector2, margin: float, skip := -1) -> bool:
	if _reach(p, NIR_AM) < 4.2 + margin:
		return true
	for i in STREETS.size():
		if i != skip and _reach(p, STREETS[i][1]) < STREETS[i][2] * 0.5 + margin:
			return true
	for path in PATHS:
		if _reach(p, path) < 1.6 + margin:
			return true
	return false


func _in_building(p: Vector2, margin: float, skip := -1) -> bool:
	for i in _rects.size():
		if i != skip and _rects[i].grow(margin).has_point(p):
			return true
	return false


## A flat strip from `a` to `b` whose top is at `top`.
func _strip(a: Vector2, b: Vector2, width: float, top: float, mat: String, thick := 0.03) -> void:
	var mid := (a + b) * 0.5
	_chunk(mid.y)
	w._b(Vector3(a.distance_to(b), thick, width), Vector3(mid.x, top - thick * 0.5, mid.y), mat,
		0, atan2(a.y - b.y, b.x - a.x))


## Cut a segment into pieces no longer than `step`, as [from, to] pairs.
static func _pieces(a: Vector2, b: Vector2, step: float) -> Array:
	var n := maxi(1, int(ceil(a.distance_to(b) / step)))
	var out := []
	for i in n:
		out.append([a.lerp(b, i / float(n)), a.lerp(b, (i + 1) / float(n))])
	return out


# ---------------------------------------------------------------- streets

func _streets() -> void:
	for i in STREETS.size():
		var points: Array = STREETS[i][1]
		var width: float = STREETS[i][2]
		var top := 0.023 + i * 0.0025
		for k in points.size() - 1:
			var a: Vector2 = points[k]
			var b: Vector2 = points[k + 1]
			var along := (b - a).normalized()
			var side := along.orthogonal()
			# A little past each end so that bends close up.
			for piece in _pieces(a - along * 0.3, b + along * 0.3, 24.0):
				_strip(piece[0], piece[1], width, top, "asphalt", 0.04)
			for piece in _pieces(a, b, 3.0):
				var mid: Vector2 = (piece[0] + piece[1]) * 0.5
				for turn in [-1.0, 1.0]:
					var walk: Vector2 = side * turn * (width * 0.5 + 1.0)
					if not on_street(mid + walk, 0.2, i):
						_strip(piece[0] + walk, piece[1] + walk, 2.0, 0.018, "pavers")
					var kerb: Vector2 = side * turn * (width * 0.5 + 0.09)
					if not on_street(mid + kerb, 0.3, i):
						_strip(piece[0] + kerb, piece[1] + kerb, 0.18, 0.085, "concrete", 0.09)
			if width > 6.5:
				for piece in _pieces(a, b, 5.0):
					var mid: Vector2 = (piece[0] + piece[1]) * 0.5
					if not on_street(mid, 0.5, i):
						_strip(piece[0].lerp(piece[1], 0.3), piece[0].lerp(piece[1], 0.7), 0.13, top + 0.004, "frame", 0.01)


func _footpaths() -> void:
	for path in PATHS:
		for piece in _pieces(path[0], path[1], 4.0):
			_strip(piece[0], piece[1], 3.0, 0.014, "pavers")
		# A post in the middle: people and scooters pass, cars do not.
		for end in [path[0].move_toward(path[1], 5.5), path[1].move_toward(path[0], 5.5)]:
			if not on_street_only(end, 1.0):
				_chunk(end.y)
				w._cyl(0.09, 0.8, Vector3(end.x, 0.4, end.y), "sign_dark", w.FENCE_LAYER, 0.09, 8)
				w._cyl(0.1, 0.1, Vector3(end.x, 0.72, end.y), "frame")


## On asphalt (not merely on a footpath).
func on_street_only(p: Vector2, margin: float) -> bool:
	for street in STREETS:
		if _reach(p, street[1]) < street[2] * 0.5 + margin:
			return true
	return false


# ---------------------------------------------------------------- houses

## One wall card of a building: `centre` and `normal` in the building's frame,
## the picture repeating every `tile` metres along and every two storeys up.
func _wall(frame: Transform3D, centre: Vector3, normal: Vector3, width: float, height: float,
		mat: String, tint: Color, tile := 6.0) -> void:
	var st: SurfaceTool = w._tool(mat)
	var right := Vector3.UP.cross(normal).normalized() * width * 0.5
	var up := Vector3(0, height * 0.5, 0)
	var corners := [centre - right + up, centre + right + up, centre + right - up, centre - right - up]
	var u := width / tile if mat != "hood_stair" else 1.0
	var v := height / (STOREY * 2.0)
	var uvs := [Vector2(0, 0), Vector2(u, 0), Vector2(u, v), Vector2(0, v)]
	var n := frame.basis * normal
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(tint)
		st.set_normal(n)
		st.set_uv(uvs[i])
		st.add_vertex(frame * (corners[i] as Vector3))


## A box given in the building's frame.
func _box(frame: Transform3D, yaw: float, size: Vector3, pos: Vector3, mat: String, layer := 0) -> void:
	w._b(size, frame * pos, mat, layer, yaw)


## The side of the building that looks at the nearest street, as a yaw.
func _facing(rect: Rect2) -> float:
	var centre := rect.get_center()
	var along_x := rect.size.x >= rect.size.y
	var best := 0.0
	var best_gap := INF
	for turn in ([0.0, PI] if along_x else [PI * 0.5, -PI * 0.5]):
		var out := Vector2(sin(turn), cos(turn))
		var edge := centre + out * (rect.size.y if along_x else rect.size.x) * 0.5
		var gap := 60.0
		for step in range(1, 30):
			if on_street(edge + out * step * 2.0, 0.5):
				gap = step * 2.0
				break
		if gap < best_gap:
			best = turn
			best_gap = gap
	return best


func _house(index: int) -> void:
	var entry: Array = BUILDINGS[index]
	var rect := _rects[index]
	var floors: int = entry[4]
	var kind: String = entry[5]
	var yaw := _facing(rect)
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var depth := rect.size.y if along_x else rect.size.x
	var centre := rect.get_center()
	var frame := Transform3D(Basis(Vector3.UP, yaw), Vector3(centre.x, 0, centre.y))
	var tint: Color = TINTS[(index * 5 + floors) % TINTS.size()]
	var base := STILTS if kind == "stilts" else 0.0
	var height := floors * STOREY
	var top := base + height
	_chunk(centre.y)
	for face in [1.0, -1.0]:
		_wall(frame, Vector3(0, base + height * 0.5, face * depth * 0.5), Vector3(0, 0, face), length, height, "hood_front", tint)
		_wall(frame, Vector3(face * length * 0.5, base + height * 0.5, 0), Vector3(face, 0, 0), depth, height, "hood_side", tint)
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, height, depth)
	w._solid(shape, Transform3D(frame.basis, frame * Vector3(0, base + height * 0.5, 0)), 1)
	if kind == "stilts":
		_stilts(frame, yaw, length, depth)
	var stairs := maxi(1, int(length / 17.0))
	var doors: Array[float] = []
	for i in stairs:
		doors.append(-length * 0.5 + (i + 0.5) * length / stairs)
	if kind == "house":
		doors = [-length * 0.22]
		_tiled_roof(frame, yaw, length, depth, top, tint)
	else:
		_flat_roof(frame, yaw, length, depth, top, doors, tint)
		if length > 14.0 or floors > 2:
			for x in doors:
				_wall(frame, Vector3(x, base + height * 0.5, depth * 0.5 + 0.05), Vector3(0, 0, 1), 2.4, height, "hood_stair", tint, 2.4)
		_balconies(frame, yaw, length, depth, base, floors, doors)
	_entrances(frame, yaw, depth, doors, kind)
	_garden(index, frame, yaw, length, depth, doors)


func _stilts(frame: Transform3D, yaw: float, length: float, depth: float) -> void:
	var across := maxi(2, int(length / 7.0) + 1)
	for i in across:
		var x := -length * 0.5 + 0.3 + i * (length - 0.6) / (across - 1)
		for z in [-depth * 0.5 + 0.3, depth * 0.5 - 0.3]:
			_box(frame, yaw, Vector3(0.4, STILTS, 0.4), Vector3(x, STILTS * 0.5, z), "concrete", 1)
	_box(frame, yaw, Vector3(length + 0.1, 0.2, depth + 0.1), Vector3(0, STILTS, 0), "concrete")
	# The meter room and bicycle store between the columns.
	_box(frame, yaw, Vector3(minf(6.0, length * 0.3), STILTS, depth * 0.45), Vector3(length * 0.18, STILTS * 0.5, -depth * 0.2), "cream", 1)


func _flat_roof(frame: Transform3D, yaw: float, length: float, depth: float, top: float,
		doors: Array, tint: Color) -> void:
	_box(frame, yaw, Vector3(length + 0.1, 0.16, depth + 0.1), Vector3(0, top + 0.08, 0), "concrete")
	for face in [-1.0, 1.0]:
		_box(frame, yaw, Vector3(length + 0.2, 0.45, 0.14), Vector3(0, top + 0.3, face * depth * 0.5), "cream_dark")
		_box(frame, yaw, Vector3(0.14, 0.45, depth), Vector3(face * length * 0.5, top + 0.3, 0), "cream_dark")
	for x in doors:
		_box(frame, yaw, Vector3(2.6, 2.0, 2.6), Vector3(x, top + 1.16, depth * 0.5 - 1.7), "cream")
		_box(frame, yaw, Vector3(2.9, 0.12, 2.9), Vector3(x, top + 2.2, depth * 0.5 - 1.7), "concrete")
	# Solar water heaters, every one tilted to the south.
	var south := Vector3(-1, 0, 1).normalized()
	var panel := frame.basis.inverse() * Basis(south, 0.7) * Basis(Vector3.UP, -PI * 0.75)
	var count := maxi(1, int(length / 6.0))
	for i in count:
		var x := -length * 0.5 + (i + 0.5) * length / count + _rng.randf_range(-0.8, 0.8)
		var z := -depth * 0.22 + _rng.randf_range(-0.6, 0.6)
		var spot := frame * Vector3(x, top + 0.75, z)
		w._add_mesh_box(Vector3(1.5, 0.07, 1.8), Basis(south, 0.7) * Basis(Vector3.UP, -PI * 0.75), spot, "panel")
		var tank := CylinderMesh.new()
		tank.top_radius = 0.33
		tank.bottom_radius = 0.33
		tank.height = 1.4
		tank.radial_segments = 8
		tank.rings = 0
		w._add_mesh(Geo.plain(tank), Transform3D(Basis(south, PI * 0.5), spot + Vector3(0.55, 0.85, 0.55)), "frame")
		w._add_mesh_box(Vector3(0.06, 0.9, 0.06), Basis(), spot + Vector3(0.55, 0.15, 0.55), "fence")
	# Television aerials.
	_chunk(frame.origin.z, "hoodfine")
	for i in maxi(1, int(length / 11.0)):
		var x := _rng.randf_range(-length * 0.45, length * 0.45)
		var z := _rng.randf_range(0.0, depth * 0.35)
		_box(frame, yaw, Vector3(0.04, 1.9, 0.04), Vector3(x, top + 1.1, z), "cable")
		for k in 4:
			_box(frame, yaw, Vector3(0.75 - k * 0.12, 0.025, 0.025), Vector3(x, top + 2.0 - k * 0.14, z), "cable")
	_chunk(frame.origin.z)


func _tiled_roof(frame: Transform3D, yaw: float, length: float, depth: float, top: float, tint: Color) -> void:
	var over := 0.45
	var rise := depth * 0.24
	var half_l := length * 0.5 + over
	var half_d := depth * 0.5 + over
	var slope := Vector2(half_d, rise).length()
	var st: SurfaceTool = w._tool("roof_tile")
	for face in [-1.0, 1.0]:
		var p := [Vector3(-half_l, top + rise, 0), Vector3(half_l, top + rise, 0),
			Vector3(half_l, top - 0.05, face * half_d), Vector3(-half_l, top - 0.05, face * half_d)]
		var n := frame.basis * Vector3(0, half_d, face * rise).normalized()
		Geo.quad(st, [frame * p[0], frame * p[1], frame * p[2], frame * p[3]], [n, n, n, n],
			[Vector2(0, 0), Vector2(length * 0.5, 0), Vector2(length * 0.5, slope * 0.5), Vector2(0, slope * 0.5)])
	var gable: SurfaceTool = w._tool("cream")
	for face in [-1.0, 1.0]:
		var x: float = face * length * 0.5
		var a := frame * Vector3(x, top, -face * -depth * 0.5)
		var b := frame * Vector3(x, top, -face * depth * 0.5)
		var c := frame * Vector3(x, top + rise * depth * 0.5 / half_d + 0.05, 0)
		var n := frame.basis * Vector3(face, 0, 0)
		Geo.tri(gable, [a, b, c], [n, n, n], [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
		Geo.tri(gable, [b, a, c], [n, n, n], [Vector2.RIGHT, Vector2.ZERO, Vector2.DOWN])
	_box(frame, yaw, Vector3(0.6, 1.1, 0.6), Vector3(length * 0.25, top + rise * 0.7, -depth * 0.12), "cream_dark")


## Closed and open balconies, each flat having done its own.
func _balconies(frame: Transform3D, yaw: float, length: float, depth: float, base: float,
		floors: int, doors: Array) -> void:
	var bays := int(length / 4.4)
	for i in bays:
		var x := -length * 0.5 + (i + 0.5) * length / bays
		if doors.any(func(door: float) -> bool: return absf(door - x) < 3.2):
			continue
		for level in floors:
			var y := base + level * STOREY
			if level == 0 and base == 0.0:
				continue
			if _rng.randf() > 0.72:
				continue
			var z := depth * 0.5 + 0.42
			_box(frame, yaw, Vector3(3.3, 0.14, 0.85), Vector3(x, y + 0.02, z), "concrete")
			_box(frame, yaw, Vector3(3.3, 0.9, 0.08), Vector3(x, y + 0.54, z + 0.38), "cream" if i % 3 else "cream_dark")
			for end in [-1.62, 1.62]:
				_box(frame, yaw, Vector3(0.08, 0.9, 0.8), Vector3(x + end, y + 0.54, z), "cream")
			if _rng.randf() < 0.55:
				# Closed in with aluminium windows.
				_box(frame, yaw, Vector3(3.2, 1.25, 0.04), Vector3(x, y + 1.62, z + 0.36), "glass")
				for k in 5:
					_box(frame, yaw, Vector3(0.06, 1.25, 0.06), Vector3(x - 1.6 + k * 0.8, y + 1.62, z + 0.38), "frame")
				_box(frame, yaw, Vector3(3.4, 0.14, 0.9), Vector3(x, y + 2.32, z), "frame")
			else:
				_box(frame, yaw, Vector3(3.3, 0.06, 0.06), Vector3(x, y + 1.08, z + 0.42), "fence")
	# Washing on lines at the back.
	_chunk(frame.origin.z, "hoodfine")
	var cloths := ["car_red", "car_white", "car_blue", "car_green", "car_beige"]
	for i in maxi(1, int(length / 9.0)):
		var x := _rng.randf_range(-length * 0.4, length * 0.4)
		var y := base + _rng.randi_range(0, floors - 1) * STOREY + 0.95
		var z := -depth * 0.5 - 0.35
		_box(frame, yaw, Vector3(2.2, 0.015, 0.015), Vector3(x, y, z), "cable")
		for k in 4:
			var size := Vector3(_rng.randf_range(0.3, 0.5), _rng.randf_range(0.35, 0.65), 0.02)
			_box(frame, yaw, size, Vector3(x - 0.8 + k * 0.53, y - size.y * 0.5, z), cloths[_rng.randi() % cloths.size()])
	_chunk(frame.origin.z)


func _entrances(frame: Transform3D, yaw: float, depth: float, doors: Array, kind: String) -> void:
	var front := depth * 0.5
	for x in doors:
		if kind == "stilts":
			front = depth * 0.5 - 0.6
			_box(frame, yaw, Vector3(2.6, STILTS, 0.25), Vector3(x, STILTS * 0.5, front), "cream", 1)
		var face := front + (0.14 if kind == "stilts" else 0.07)
		_box(frame, yaw, Vector3(1.4, 2.25, 0.08), Vector3(x, 1.13, face), "frame")
		_box(frame, yaw, Vector3(1.2, 2.15, 0.1), Vector3(x, 1.08, face + 0.01), "wood")
		_box(frame, yaw, Vector3(0.06, 0.2, 0.04), Vector3(x + 0.4, 1.1, face + 0.08), "car_chrome")
		if kind != "stilts":
			_box(frame, yaw, Vector3(2.4, 0.12, 0.95), Vector3(x, 2.5, front + 0.45), "concrete")
		_box(frame, yaw, Vector3(0.7, 0.5, 0.1), Vector3(x + 1.05, 1.35, face + 0.02), "teal")
	# Gas cylinders against one end.
	_box(frame, yaw, Vector3(0.9, 0.95, 0.4), Vector3(doors[0] - 2.4, 0.5, -depth * 0.5 - 0.22), "fence")


## A low wall with a hedge along the front, a path to every door and grass.
func _garden(index: int, frame: Transform3D, yaw: float, length: float, depth: float, doors: Array) -> void:
	var line := depth * 0.5 + 2.6
	var count := int(length + 1.0)
	for i in count:
		var x := -length * 0.5 - 0.5 + (i + 0.5) * (length + 1.0) / count
		var spot := frame * Vector3(x, 0, line)
		var flat := Vector2(spot.x, spot.z)
		# Clear of pavements, the one along Nir Am included.
		if flat.y < 40.8 or on_street(flat, 2.1) or _in_building(flat, 0.5, index):
			continue
		var door := false
		for d in doors:
			door = door or absf(x - d) < 1.4
		if door:
			continue
		var piece := (length + 1.0) / count
		_box(frame, yaw, Vector3(piece, 0.55, 0.22), Vector3(x, 0.275, line), "cream_dark", 1)
		_box(frame, yaw, Vector3(piece + 0.05, 0.07, 0.3), Vector3(x, 0.58, line), "concrete")
		_box(frame, yaw, Vector3(piece, 0.5, 0.45), Vector3(x, 0.62, line - 0.34), "leaves")
	for d in doors:
		var end := frame * Vector3(d, 0, line + 0.6)
		if not _in_building(Vector2(end.x, end.z), 0.0, index):
			_box(frame, yaw, Vector3(1.4, 0.03, line - depth * 0.5 + 0.6), Vector3(d, 0.012, (depth * 0.5 + line + 0.6) * 0.5), "pavers")
	var lawn := frame * Vector3(0, 0, depth * 0.5 + 1.2)
	if lawn.z > 41.5 and not on_street(Vector2(lawn.x, lawn.z), 2.8):
		_box(frame, yaw, Vector3(length, 0.02, 2.4), Vector3(0, 0.004, depth * 0.5 + 1.2), "lawn")


## Lawn and weeds round a house. The slab lies under the streets and pavements,
## which simply cover whatever of it reaches them.
func _yard(index: int) -> void:
	var yard := _rects[index].grow(3.6)
	if yard.position.y < 40.6:
		yard.size.y -= 40.6 - yard.position.y
		yard.position.y = 40.6
	var mid := yard.get_center()
	_chunk(mid.y)
	w._b(Vector3(yard.size.x, 0.02, yard.size.y), Vector3(mid.x, -0.002 + (index % 4) * 0.001, mid.y), "lawn")
	_chunk(mid.y, "hoodfine")
	var st_count := int((yard.size.x + yard.size.y) * 0.5)
	for i in st_count:
		var p := Vector2(_rng.randf_range(yard.position.x, yard.end.x), _rng.randf_range(yard.position.y, yard.end.y))
		if _clear(p, 2.2):
			w._weeds(p.x - 0.3, p.x + 0.3, p.y - 0.3, p.y + 0.3, 2)


func _backdrop() -> void:
	w._zone = "hoodfar|"
	var index := 0
	for entry in BACKDROP:
		var rect := rect_of(entry)
		var along_x := rect.size.x >= rect.size.y
		_shell(Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI * 0.5), Vector3(rect.get_center().x, 0, rect.get_center().y)),
			0.0 if along_x else PI * 0.5, rect.size.x if along_x else rect.size.y, rect.size.y if along_x else rect.size.x,
			entry[4], index)
		index += 1
	for entry in BEYOND_GOLAN:
		_shell(Transform3D(Basis(Vector3.UP, entry[5]), Vector3(entry[0], 0, entry[1])), entry[5], entry[2], entry[3], entry[4], index)
		index += 1


func _shell(frame: Transform3D, yaw: float, length: float, depth: float, floors: int, index: int) -> void:
	var height := floors * STOREY
	var tint: Color = TINTS[(index * 7 + 2) % TINTS.size()]
	for face in [1.0, -1.0]:
		_wall(frame, Vector3(0, height * 0.5, face * depth * 0.5), Vector3(0, 0, face), length, height, "hood_front", tint)
		_wall(frame, Vector3(face * length * 0.5, height * 0.5, 0), Vector3(face, 0, 0), depth, height, "hood_side", tint)
	_box(frame, yaw, Vector3(length + 0.2, 0.3, depth + 0.2), Vector3(0, height + 0.15, 0), "concrete")
	for i in int(length / 9.0):
		_box(frame, yaw, Vector3(1.4, 0.9, 0.9), Vector3(-length * 0.5 + 5.0 + i * 9.0, height + 0.75, 0), "frame")


# ---------------------------------------------------------------- planting and fittings

func _clear(p: Vector2, room: float) -> bool:
	return not on_street(p, room) and not _in_building(p, room) \
		and not FORECOURT.grow(room).has_point(p) and not WAY_IN.grow(room * 0.5).has_point(p)


func _in_backdrop(p: Vector2) -> bool:
	return BACKDROP.any(func(entry: Array) -> bool: return rect_of(entry).grow(3.0).has_point(p))


func _trees() -> void:
	var planted: Array[Vector2] = []
	var tries := 0
	while planted.size() < 130 and tries < 6000:
		tries += 1
		var p := Vector2(_rng.randf_range(-78.0, 68.0), _rng.randf_range(44.0, 428.0))
		if not _clear(p, 3.2) or planted.any(func(q: Vector2) -> bool: return q.distance_to(p) < 9.0):
			continue
		planted.append(p)
		_chunk(p.y)
		if planted.size() % 7 == 0:
			w._palm(p.x, p.y, _rng.randf_range(5.0, 7.0))
		else:
			w._broad_tree(p.x, p.y, _rng.randf_range(1.5, 2.3))
	# Treetops further out, so that the streets do not end in bare ground.
	w._zone = "hoodfar|"
	for i in 34:
		for x in [_rng.randf_range(91.0, 126.0), _rng.randf_range(-138.0, -106.0)]:
			var p := Vector2(x, 50.0 + i * 13.0 + _rng.randf_range(-5.0, 5.0))
			if _clear(p, 3.0) and not _in_backdrop(p):
				w._broad_tree(p.x, p.y, _rng.randf_range(1.9, 2.8))
	# The garden between the houses north of Carmel, where the map has open ground.
	for i in 40:
		var p := at(_rng.randf_range(58.0, 81.0), _rng.randf_range(101.0, 122.0))
		if _clear(p, 0.6):
			_chunk(p.y)
			w._bush(p.x, 0.3, p.y, _rng.randf_range(0.5, 0.9))


func _lamp(p: Vector2, toward: Vector2) -> void:
	_chunk(p.y)
	var yaw := atan2(toward.x, toward.y)
	w._cyl(0.11, 6.2, Vector3(p.x, 3.1, p.y), "concrete", w.FENCE_LAYER, 0.07, 7)
	var arm := p + toward * 0.6
	w._b(Vector3(0.09, 0.09, 1.3), Vector3(arm.x, 6.15, arm.y), "concrete", 0, yaw)
	var head := p + toward * 1.4
	w._b(Vector3(0.34, 0.2, 0.7), Vector3(head.x, 6.08, head.y), "fence", 0, yaw)
	w._b(Vector3(0.24, 0.07, 0.5), Vector3(head.x, 5.96, head.y), "car_lamp", 0, yaw)


func _furniture() -> void:
	for i in 6:  # the named streets
		var points: Array = STREETS[i][1]
		var width: float = STREETS[i][2]
		var turn := 1.0
		for k in points.size() - 1:
			for piece in _pieces(points[k], points[k + 1], 34.0):
				var side: Vector2 = (piece[1] - piece[0]).normalized().orthogonal() * turn
				var spot: Vector2 = (piece[0] + piece[1]) * 0.5 + side * (width * 0.5 + 1.6)
				turn = -turn
				if not on_street(spot, 0.3, i) and not _in_building(spot, 0.3):
					_lamp(spot, -side)
	for sign in SIGNS:
		var x: float = sign[1]
		var z: float = sign[2]
		_chunk(z)
		w._cyl(0.06, 2.9, Vector3(x, 1.45, z), "teal", w.FENCE_LAYER)
		w._b(Vector3(1.7, 0.45, 0.07), Vector3(x, 2.95, z), "sign_dark")
		w._label(sign[0], Vector3(x, 2.95, z + 0.05), 0.0, 0.3)
		w._label(sign[0], Vector3(x, 2.95, z - 0.05), PI, 0.3)
	for p in [Vector2(-3.4, 66.0), Vector2(-14.6, 180.0), Vector2(70.4, 130.0), Vector2(30.0, 110.6), Vector2(-50.0, 250.2)]:
		_chunk(p.y)
		w._bin(p.x, p.y)
	# Cars left at the kerb; like the others they can be driven.
	var parked := [["car_white", Vector2(-4.7, 66.0), 0.0], ["car_blue", Vector2(-12.4, 160.0), PI],
		["car_beige", Vector2(-6.7, 300.0), 0.0], ["car_green", Vector2(40.0, 118.1), PI * 0.5],
		["car_red", Vector2(-52.0, 251.6), -PI * 0.5], ["car_blue", Vector2(34.0, 435.9), PI * 0.5 + 0.112]]
	var styles := ["hatch", "saloon", "pickup", "wagon", "saloon", "hatch"]
	for i in parked.size():
		var p: Vector2 = parked[i][1]
		w.map_vehicles.append({"kind": "car", "paint": parked[i][0], "style": styles[i], "pos": Vector3(p.x, 0.0, p.y),
			"yaw": parked[i][2], "id": 40 + i})


# ---------------------------------------------------------------- the commercial centre

## Five units in a low row, open to the south (towards Nir Am).
func _centre() -> void:
	_chunk(CENTRE.get_center().y)
	var x0 := CENTRE.position.x
	var x1 := CENTRE.end.x
	var front := CENTRE.position.y
	var back := CENTRE.end.y
	for paved in [FORECOURT, WAY_IN]:
		var mid: Vector2 = paved.get_center()
		w._b(Vector3(paved.size.x, 0.03, paved.size.y), Vector3(mid.x, 0.008, mid.y), "pavers")
	# Back wall, the walls between the units, and the flat roof that shades the front.
	w._span(x0, x1, 0, 3.0, back - 0.15, back, "cream", 1)
	var wide := (x1 - x0) / 5.0
	for i in 6:
		var x := x0 + i * wide
		w._span(x - 0.1, x + 0.1, 0, 3.0, front, back - 0.15, "cream", 1)
	w._span(x0 - 0.2, x1 + 0.2, 3.0, 3.2, front - 0.8, back + 0.2, "concrete")
	w._span(x0 - 0.2, x1 + 0.2, 3.2, 3.55, front - 0.8, front - 0.65, "cream_dark")
	var names := ["מספרה", "קלטות ווידאו", "קיוסק הקזינו", "פיצה", "נעליים"]
	var boards := ["sign_dark", "sign_dark", "sign_blue", "sign_dark", "sign_dark"]
	for i in 5:
		var mid := x0 + (i + 0.5) * wide
		w._b(Vector3(wide - 0.5, 0.5, 0.08), Vector3(mid, 2.68, front - 0.05), boards[i])
		w._label(names[i], Vector3(mid, 2.68, front - 0.11), PI, 0.34)
		w._shadow(mid, front + 0.5, wide, 2.4)
	_counter(x0 + 1.5 * wide, front, wide, ["sign_dark", "car_red", "frame"])
	_counter(x0 + 2.5 * wide, front, wide, ["flower", "teal", "awning", "cream_dark"])
	_counter(x0 + 3.5 * wide, front, wide, [])
	_barber(x0 + 0.5 * wide, front, wide)
	_window(x0 + 4.5 * wide, front, wide)
	_bench(KIOSK.x - 3.2, FORECOURT.position.y + 1.5)
	# A post by the pavement, so that the way in can be found from the street.
	var post := Vector2(WAY_IN.end.x + 0.5, WAY_IN.position.y + 0.3)
	w._cyl(0.06, 2.5, Vector3(post.x, 1.25, post.y), "teal", w.FENCE_LAYER)
	w._b(Vector3(1.7, 0.45, 0.07), Vector3(post.x, 2.55, post.y), "sign_dark")
	w._label("מרכז מסחרי", Vector3(post.x, 2.55, post.y - 0.05), PI, 0.28)
	w._label("מרכז מסחרי", Vector3(post.x, 2.55, post.y + 0.05), 0.0, 0.28)


## A counter open to the front. With `goods` it has shelves of packets behind the
## one serving; without, it is the pizza oven.
func _counter(x: float, front: float, wide: float, goods: Array) -> void:
	var half := wide * 0.5 - 0.1
	w._span(x - half, x + half, 0, 1.02, front, front + 0.25, "cream_dark", 1)
	w._span(x - half, x + half, 1.02, 1.08, front - 0.08, front + 0.33, "frame")
	var wall := front + 2.0
	w._span(x - half, x + half, 0, 3.0, wall, wall + 0.12, "int_wall", 1)
	if goods.is_empty():
		w._span(x - 1.0, x + 1.0, 0, 1.7, wall - 0.65, wall, "terracotta", 1)
		w._b(Vector3(0.8, 0.45, 0.06), Vector3(x, 1.2, wall - 0.67), "sign_dark")
		for i in 3:
			w._cyl(0.22, 0.04, Vector3(x - 0.9 + i * 0.55, 1.11, front + 0.12), "terracotta", 0, -1.0, 10)
		return
	for h in [1.0, 1.45, 1.9]:
		w._span(x - half, x + half, h, h + 0.05, wall - 0.22, wall, "frame")
		for i in 15:
			w._b(Vector3(0.17, 0.3 - 0.06 * (i % 2), 0.14), Vector3(x - half + 0.2 + i * (half * 2 - 0.4) / 14.0,
				h + 0.2 - 0.03 * (i % 2), wall - 0.11), goods[(i + int(h * 2)) % goods.size()])
	for i in 4:
		w._cyl(0.05, 0.3, Vector3(x - half + 0.25 + i * 0.17, 1.23, front + 0.12), "teal" if i % 2 == 0 else "flower")
		w._cyl(0.09, 0.18, Vector3(x + 0.7 + i * 0.22, 1.17, front + 0.12), "flower" if i % 2 == 0 else "awning")


## A shoe shop's window with pairs on two steps.
func _window(x: float, front: float, wide: float) -> void:
	var half := wide * 0.5 - 0.1
	w._span(x - half, x + half, 0, 0.55, front, front + 0.9, "cream_dark", 1)
	w._span(x - half, x + half, 0.55, 0.95, front + 0.5, front + 0.9, "cream_dark")
	var leathers := ["sign_dark", "terracotta", "frame", "car_red", "sign_dark", "awning"]
	for row in 2:
		for i in 5:
			var y := 0.55 + row * 0.4
			for side in [-0.11, 0.11]:
				w._b(Vector3(0.16, 0.16, 0.34), Vector3(x - half + 0.45 + i * (half * 2 - 0.9) / 4.0 + side, y + 0.08,
					front + 0.25 + row * 0.45), leathers[(i + row * 3) % leathers.size()])
	for edge in [-half, -half / 3.0, half / 3.0, half]:
		w._span(x + edge - 0.03, x + edge + 0.03, 0.55, 2.4, front - 0.02, front + 0.04, "frame")
	w._span(x - half, x + half, 2.4, 3.0, front, front + 0.1, "cream", 1)
	var shape := BoxShape3D.new()
	shape.size = Vector3(half * 2, 2.4, 0.1)
	w._solid(shape, Transform3D(Basis(), Vector3(x, 1.2, front)), 1)


## The barber's: a shut glass front and the striped pole.
func _barber(x: float, front: float, wide: float) -> void:
	var half := wide * 0.5 - 0.1
	w._span(x - half, x + half, 0, 2.4, front + 0.3, front + 0.36, "glass", 1)
	w._span(x - half, x + half, 2.4, 3.0, front + 0.25, front + 0.4, "cream", 1)
	for edge in [-half, -0.55, 0.55, half]:
		w._span(x + edge - 0.04, x + edge + 0.04, 0, 2.4, front + 0.26, front + 0.32, "frame")
	for i in 8:
		w._cyl(0.09, 0.12, Vector3(x + half - 0.25, 1.1 + i * 0.12, front + 0.02), ["car_red", "frame", "awning", "frame"][i % 4])


func _bench(x: float, z: float) -> void:
	w._span(x - 0.9, x + 0.9, 0.42, 0.5, z - 0.25, z + 0.25, "wood")
	w._span(x - 0.9, x + 0.9, 0.62, 0.95, z - 0.3, z - 0.24, "wood")
	for side in [-0.75, 0.75]:
		w._span(x + side - 0.04, x + side + 0.04, 0, 0.62, z - 0.3, z + 0.2, "fence")
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 0.7, 0.55)
	w._solid(shape, Transform3D(Basis(), Vector3(x, 0.35, z)), w.FENCE_LAYER)


# ---------------------------------------------------------------- walls and maps

## Invisible walls round the streets: west of HaGalil, east of HaHagana and
## along the far side of Golan.
func walls() -> void:
	var line := [Vector2(83.5, 29.3), Vector2(83.5, 440.5), Vector2(-8.0, 450.8), Vector2(-99.0, 465.0), Vector2(-99.0, 43.5)]
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var shape := BoxShape3D.new()
		shape.size = Vector3(a.distance_to(b) + 0.6, 8, 1.0)
		var mid := (a + b) * 0.5
		w._solid(shape, Transform3D(Basis(Vector3.UP, atan2(a.y - b.y, b.x - a.x)), Vector3(mid.x, 4, mid.y)), 1)


func _band(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var side := (b - a).normalized().orthogonal() * width * 0.5
	return PackedVector2Array([a + side, b + side, b - side, a - side])


func _map_data() -> void:
	for street in STREETS:
		for k in street[1].size() - 1:
			w.map_roads.append(_band(street[1][k], street[1][k + 1], street[2]))
	for path in PATHS:
		w.map_roads.append(_band(path[0], path[1], 2.0))
	w.map_roads.append(_band(Vector2(WAY_IN.get_center().x, WAY_IN.position.y),
		Vector2(WAY_IN.get_center().x, FORECOURT.get_center().y), WAY_IN.size.x))
	for rect in _rects:
		w.map_blocks.append([rect.position.x, rect.end.x, rect.position.y, rect.end.y])
	for label in [["חרמון", -9.0, 205.0], ["הגליל", 74.0, 235.0], ["ההגנה", -88.0, 185.0], ["כרמל", 34.0, 115.0],
			["עצמון", -50.0, 255.0], ["גולן", 30.0, 440.0], ["אורט", -10.0, 33.5],
			["קיוסק הקזינו", KIOSK.x, KIOSK.y]]:
		w.hood_places.append(label)
