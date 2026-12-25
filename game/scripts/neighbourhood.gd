extends RefCounted
## The streets north-east of the school, up to Golan street, and the far side of
## HaHagana down to the Gedora stream.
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
const HAGANA_GOLAN := Vector2(-76.0, 443.0)

## [name, points in world x/z, road width]
const STREETS := [
	["הגליל", [Vector2(77.7, 33.5), Vector2(78.9, 109.9), Vector2(79.8, 172.4), Vector2(82.2, 327.5),
		Vector2(83.6, 417.2), Vector2(92.3, 445.5)], 7.0],
	["גולן", [Vector2(83.6, 417.2), Vector2(2.6, 429.6), HAGANA_GOLAN], 7.0],
	["חרמון", [Vector2(-4.0, 33.5), Vector2(-2.7, 112.2), Vector2(-0.5, 247.6), Vector2(2.6, 429.6)], 6.0],
	["ההגנה", [Vector2(-77.5, -50.0), Vector2(-77.7, 33.5), Vector2(-77.0, 123.4), Vector2(-76.0, 249.9),
		Vector2(-76.2, 436.5), HAGANA_GOLAN, Vector2(-78.5, 456.0)], 7.0],
	["כרמל", [Vector2(78.9, 109.9), Vector2(-2.7, 112.2)], 6.0],
	["עצמון", [Vector2(-0.5, 247.6), Vector2(-28.8, 248.8), Vector2(-76.0, 249.9)], 6.0],
	["", [Vector2(78.5, 73.7), Vector2(104.0, 74.0)], 5.5],
	["", [Vector2(79.8, 172.4), Vector2(104.0, 171.0)], 5.5],
	["", [Vector2(82.2, 327.5), Vector2(104.0, 326.7)], 5.5],
	["", [Vector2(82.6, 397.4), Vector2(104.0, 395.6)], 5.5],
]
## Footpaths: the alleys named Carmel, Kanaan and Gilboa.
const PATHS := [
	[Vector2(-4.0, 120.7), Vector2(-77.0, 123.4)],
	[Vector2(-29.8, 121.6), Vector2(-28.8, 248.8)],
	[Vector2(-55.7, 122.6), Vector2(-55.4, 249.4)],
]
const NIR_AM := [Vector2(-77.7, 33.5), Vector2(80.0, 33.5)]
## Street signs: [text, x, z]
const SIGNS := [["חרמון", 0.6, 39.6], ["ההגנה", -72.6, 39.6], ["הגליל", 71.8, 39.6],
	["כרמל", 2.3, 106.4], ["כרמל", 73.0, 104.8], ["עצמון", -6.4, 242.9], ["עצמון", -70.4, 244.4],
	["גולן", 76.0, 413.0], ["גולן", 9.0, 423.5], ["סמ’ כרמל", -8.5, 118.6],
	["סמ’ כנען", -32.2, 126.5], ["סמ’ גלבוע", -58.2, 126.5]]

## [s0, s1, d0, d1, floors, kind]; "block" shutters and balconies, "stilts" the
## same raised on columns, "house" a small one with a tiled roof.
const BUILDINGS := [
	[20.7, 68.7, 4.0, 14.6, 3, "stilts"], [134.9, 142.9, 5.3, 16.9, 1, "house"],
	[88.8, 107.9, 4.7, 24.3, 3, "block"], [134.4, 142.7, 24.0, 35.8, 1, "house"],
	[61.3, 72.4, 26.7, 57.1, 3, "block"], [16.1, 27.8, 26.2, 58.4, 3, "block"],
	[133.5, 144.5, 40.7, 52.8, 2, "house"], [37.2, 51.1, 43.3, 59.2, 2, "house"],
	[93.7, 106.6, 27.7, 77.7, 4, "block"], [133.8, 145.2, 56.7, 81.6, 2, "block"],
	[50.3, 67.6, 90.0, 99.2, 2, "house"], [137.7, 148.7, 90.5, 112.2, 3, "block"],
	[88.7, 104.0, 89.9, 112.9, 3, "block"], [18.3, 49.6, 103.8, 114.8, 3, "stilts"],
	[117.4, 127.8, 103.4, 129.6, 3, "block"], [89.7, 106.4, 119.0, 131.0, 2, "block"],
	[14.5, 26.8, 120.8, 155.7, 4, "block"], [58.0, 67.6, 124.0, 155.9, 3, "block"],
	[88.4, 103.1, 149.2, 174.1, 3, "block"], [115.4, 125.5, 134.9, 192.4, 4, "stilts"],
	[137.1, 147.8, 151.8, 178.0, 3, "block"], [51.9, 64.2, 160.8, 195.0, 4, "block"],
	[15.8, 25.6, 162.4, 196.9, 3, "block"], [88.7, 103.4, 183.3, 198.8, 2, "house"],
	[136.9, 146.5, 181.7, 206.7, 3, "block"], [52.9, 64.2, 200.1, 238.5, 3, "block"],
	[12.1, 24.2, 202.3, 239.9, 4, "block"], [90.0, 114.9, 216.5, 232.5, 3, "block"],
	[136.9, 149.3, 216.5, 263.5, 4, "stilts"], [15.9, 65.8, 254.9, 267.2, 4, "stilts"],
	[91.5, 102.5, 263.5, 289.9, 3, "block"], [56.4, 70.3, 276.5, 289.9, 2, "house"],
	[124.5, 138.0, 268.8, 316.5, 4, "block"], [62.9, 70.4, 295.0, 305.9, 2, "house"],
	[10.8, 23.2, 295.3, 307.1, 2, "house"], [41.0, 50.2, 296.0, 309.5, 2, "house"],
	[11.1, 23.2, 314.6, 326.3, 2, "house"], [91.5, 101.5, 302.4, 346.4, 3, "block"],
	[55.4, 69.0, 317.2, 337.6, 2, "house"], [124.5, 137.6, 326.1, 343.2, 2, "house"],
	[12.4, 24.9, 336.2, 353.8, 2, "house"], [52.9, 66.2, 345.8, 356.7, 2, "house"],
	[89.1, 116.4, 354.0, 366.2, 3, "block"], [59.4, 69.4, 362.2, 373.8, 2, "house"],
	[131.2, 145.6, 362.4, 388.5, 3, "block"], [90.0, 114.5, 373.2, 384.5, 3, "block"],
]
## Across HaGalil: seen, never walked up to.
const BACKDROP := [
	[-92.2, -10.6, 362.9, 388.4, 3],
	[-44.0, -21.2, 50.4, 70.2, 4],
	[-85.1, -57.7, 56.5, 81.1, 3],
	[-47.3, -26.7, 89.4, 112.1, 3],
	[-29.7, -17.0, 304.4, 350.9, 4],
	[-72.5, -51.9, 273.4, 297.1, 3],
	[-29.2, -17.6, 226.8, 269.7, 3],
	[-51.1, -26.7, 191.3, 216.5, 4],
	[-28.3, -15.9, 138.7, 181.1, 3],
]
## Beyond Golan, turned with the street: [x, z, length, depth, floors, yaw]
const BEYOND_GOLAN := [
	[68.7, 502.2, 50.7, 11.1, 3, 0.257], [-2.3, 464.1, 46.4, 11.2, 4, 0.221],
	[36.5, 434.4, 67.2, 12.2, 3, 0.194], [56.8, 451.2, 34.7, 12.6, 3, -0.055],
	[-48.0, 467.6, 35.9, 42.5, 4, -0.000],
]
## The houses on the far side of HaHagana: [x, z, width, length, floors]. You can
## walk round them; nobody goes in.
const FAR_SIDE := [
	[-102.0, -0.7, 9.9, 76.1, 2], [-102.0, 62.1, 10.3, 37.8, 3],
	[-103.1, 102.6, 10.0, 31.8, 2], [-102.2, 135.9, 11.7, 24.3, 3],
	[-102.3, 168.9, 10.5, 25.2, 2], [-102.1, 198.3, 13.7, 23.7, 3],
	[-101.6, 284.7, 14.7, 21.9, 2], [-102.4, 314.2, 14.1, 19.3, 3],
	[-102.2, 351.4, 10.8, 27.3, 2], [-102.5, 385.9, 11.1, 28.6, 3],
	[-103.1, 409.1, 10.6, 9.2, 2], [-100.1, 428.2, 12.3, 19.5, 3],
]
## The Gedora stream, the eastern edge of the neighbourhood.
const STREAM := [Vector2(-145.5, -52.0), Vector2(-143.0, 12.0), Vector2(-153.5, 225.0),
	Vector2(-148.7, 365.8), Vector2(-134.6, 476.0), Vector2(-126.4, 513.0)]

## The small commercial centre behind the long house that faces Nir Am, with the
## Casino kiosk. Its place is an estimate; the rest of the row, and how it all
## looks, is our own design.
const CENTRE := Rect2(17.0, 59.0, 24.0, 5.0)
## Paved: the forecourt, and the way to it from Nir Am between the columns.
const FORECOURT := Rect2(16.0, 52.8, 26.0, 6.2)
const WAY_IN := Rect2(36.5, 39.6, 2.6, 13.2)
## Where people stand (x, z): three behind their counters, one at the shoe window.
const KIOSK := Vector2(29.0, 59.85)
const PIZZA := Vector2(33.8, 59.85)
const VIDEO := Vector2(24.2, 59.85)
const AT_WINDOW := Vector2(39.7, 58.3)
const BARBER := Vector2(20.35, 61.0)
## The shops where something can be chosen, by the middle of their front, and
## the hairdresser's chair.
const SHOPS := {"hair": 19.4, "discs": 24.2, "clothes": 38.6}
const CHAIR := Vector3(19.4, 0.0, 61.1)


## The shop someone at (x, z) is standing at, or "".
static func shop_at(at: Vector3) -> String:
	if at.y > 1.5 or at.z < CENTRE.position.y - 2.3 or at.z > CENTRE.end.y:
		return ""
	for name in SHOPS:
		if absf(at.x - SHOPS[name]) < 2.2:
			return name
	return ""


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
	_far_side()
	_stream()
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
	# This picture holds two stretches of wall side by side.
	w._mats["hood_front"].uv1_scale = Vector3(0.5, 1.0, 1.0)
	w._mats["lawn"] = w._image("turf", 3.4, 1.0, Color(0.80, 0.86, 0.60))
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


func _far_side() -> void:
	var index := 0
	for entry in FAR_SIDE:
		var centre := Vector2(entry[0], entry[1])
		var frame := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(centre.x, 0, centre.y))
		_chunk(clampf(centre.y, 40.0, 440.0), "hood")
		_shell(frame, PI * 0.5, entry[3], entry[2], entry[4], index + 3)
		var shape := BoxShape3D.new()
		shape.size = Vector3(entry[2], entry[4] * STOREY, entry[3])
		w._solid(shape, Transform3D(Basis(), Vector3(centre.x, entry[4] * STOREY * 0.5, centre.y)), 1)
		index += 1


## Water between two earth banks, with reeds. The walls stop short of it.
func _stream() -> void:
	w._zone = "hoodfar|"
	for k in STREAM.size() - 1:
		var a: Vector2 = STREAM[k]
		var b: Vector2 = STREAM[k + 1]
		var side := (b - a).normalized().orthogonal()
		var mid := (a + b) * 0.5
		var yaw := atan2(a.y - b.y, b.x - a.x)
		var length := a.distance_to(b) + 0.6
		w._b(Vector3(length, 0.02, 5.0), Vector3(mid.x, 0.012, mid.y), "stream", 0, yaw)
		for turn in [-3.2, 3.2]:
			var bank: Vector2 = mid + side * float(turn)
			w._b(Vector3(length, 0.45, 1.4), Vector3(bank.x, 0.2, bank.y), "soil", 0, yaw)
		var n := int(a.distance_to(b) / 7.0)
		for i in n:
			var p: Vector2 = a.lerp(b, (i + 0.5) / n) + side * (4.2 if i % 2 == 0 else -4.2)
			w._bush(p.x, 0.5, p.y, _rng.randf_range(0.7, 1.3))


# ---------------------------------------------------------------- planting and fittings

func _clear(p: Vector2, room: float) -> bool:
	return not on_street(p, room) and not _in_building(p, room) \
		and not FORECOURT.grow(room).has_point(p) and not WAY_IN.grow(room * 0.5).has_point(p)


func _in_backdrop(p: Vector2) -> bool:
	return BACKDROP.any(func(entry: Array) -> bool: return rect_of(entry).grow(3.0).has_point(p)) \
		or FAR_SIDE.any(func(e: Array) -> bool:
			return Rect2(e[0] - e[2] * 0.5, e[1] - e[3] * 0.5, e[2], e[3]).grow(3.0).has_point(p))


func _trees() -> void:
	var planted: Array[Vector2] = []
	var tries := 0
	while planted.size() < 130 and tries < 6000:
		tries += 1
		var p := Vector2(_rng.randf_range(-73.0, 73.0), _rng.randf_range(44.0, 414.0))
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
		for x in [_rng.randf_range(91.0, 126.0), _rng.randf_range(-134.0, -112.0)]:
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
	for p in [Vector2(0.8, 66.0), Vector2(-6.4, 180.0), Vector2(74.8, 130.0), Vector2(30.0, 106.6), Vector2(-50.0, 244.6)]:
		_chunk(p.y)
		w._bin(p.x, p.y)
	# Cars left at the kerb; like the others they can be driven.
	var parked := [["car_white", Vector2(-0.3, 66.0), 0.0], ["car_blue", Vector2(-5.5, 160.0), PI],
		["car_beige", Vector2(2.6, 300.0), 0.0], ["car_green", Vector2(40.0, 114.2), PI * 0.5],
		["car_red", Vector2(-52.0, 246.0), -PI * 0.5], ["car_blue", Vector2(34.0, 421.4), PI * 0.5 + 0.152]]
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
	var names := ["מספרה", "דיסקים", "קיוסק הקזינו", "פיצה", "נעליים וביגוד"]
	var boards := ["sign_dark", "sign_dark", "sign_blue", "sign_dark", "sign_dark"]
	for i in 5:
		var mid := x0 + (i + 0.5) * wide
		w._b(Vector3(wide - 0.5, 0.5, 0.08), Vector3(mid, 2.68, front - 0.05), boards[i])
		w._label(names[i], Vector3(mid, 2.68, front - 0.11), PI, 0.34)
		w._shadow(mid, front + 0.5, wide, 2.4)
	_discs(x0 + 1.5 * wide, front, wide)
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


## The disc shop: a counter, racks of thin cases on edge, posters, and a big disc
## over the counter. All covers are plain colours.
func _discs(x: float, front: float, wide: float) -> void:
	var half := wide * 0.5 - 0.1
	w._span(x - half, x + half, 0, 1.02, front, front + 0.25, "club_grey", 1)
	w._span(x - half, x + half, 1.02, 1.08, front - 0.08, front + 0.33, "frame")
	var wall := front + 2.0
	w._span(x - half, x + half, 0, 3.0, wall, wall + 0.12, "int_wall", 1)
	var covers := ["club_red", "sign_dark", "club_yellow", "club_blue", "frame", "club_green", "club_grey", "flower"]
	for row in 4:
		var y := 0.95 + row * 0.36
		w._span(x - half, x + half, y - 0.03, y, wall - 0.2, wall, "club_wood")
		for i in 22:
			# Every few cases one is turned to show its cover.
			var at := x - half + 0.13 + i * (half * 2 - 0.26) / 21.0
			w._b(Vector3(0.16, 0.15, 0.02), Vector3(at, y + 0.09, wall - 0.1 - 0.05 * (i % 2)), covers[(i * 5 + row * 3) % covers.size()])
			w._b(Vector3(0.05, 0.05, 0.005), Vector3(at, y + 0.10, wall - 0.112 - 0.05 * (i % 2)), covers[(i * 3 + row + 4) % covers.size()])
	# Two trays on the counter to flick through, and the till between them.
	for side in [-1.35, 1.35]:
		w._span(x + side - 0.6, x + side + 0.6, 1.08, 1.13, front - 0.02, front + 0.3, "club_wood")
		for i in 12:
			w._b(Vector3(0.012 + 0.006 * (i % 3), 0.14, 0.15), Vector3(x + side - 0.52 + i * 0.095, 1.20, front + 0.14),
				covers[(i * 3 + int(side)) % covers.size()], 0, 0.12 * (i % 3 - 1))
	# The disc, turned to the street.
	for i in 5:
		w._add_mesh_box(Vector3(0.70, 0.225, 0.03), Basis(Vector3.BACK, PI * i / 5.0), Vector3(x + half - 0.45, 2.02, front + 0.12), "frame")
	for i in 3:
		w._add_mesh_box(Vector3(0.24, 0.14, 0.04), Basis(Vector3.BACK, PI * i / 3.0), Vector3(x + half - 0.45, 2.02, front + 0.12), "club_blue")
	w._b(Vector3(0.07, 0.07, 0.05), Vector3(x + half - 0.45, 2.02, front + 0.12), "sign_dark")
	w._cyl(0.008, 0.6, Vector3(x + half - 0.45, 2.66, front + 0.12), "fence", 0, -1.0, 5)
	# Posters on the side walls.
	for side in [-1.0, 1.0]:
		w._b(Vector3(0.02, 0.85, 0.6), Vector3(x + side * (half - 0.02), 1.75, front + 1.1), "club_yellow" if side < 0 else "club_red")
		w._b(Vector3(0.03, 0.3, 0.34), Vector3(x + side * (half - 0.025), 1.82, front + 1.1), "sign_dark")


## A shoe and clothes shop's window: pairs on two steps, and a rail behind them.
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
	# Shirts and trousers on a rail, folded ones on the shelf behind.
	var wall := front + 2.6
	w._span(x - half, x + half, 0, 3.0, wall, wall + 0.12, "int_wall", 1)
	w._span(x - half + 0.1, x + half - 0.1, 2.02, 2.05, wall - 0.62, wall - 0.59, "car_chrome")
	var cloth := ["club_red", "awning", "frame", "club_green", "sign_dark", "club_yellow", "flag_blue", "terracotta", "club_grey"]
	for i in 20:
		var at := x - half + 0.35 + i * (half * 2 - 0.7) / 19.0
		if absf(at - x + 1.3) < 0.4 or absf(at - x - 0.4) < 0.4:  # where the two dummies stand
			continue
		w._b(Vector3(0.05, 0.66 + 0.25 * (i % 3 / 2), 0.46), Vector3(at, 1.62 - 0.12 * (i % 3 / 2), wall - 0.6), cloth[(i * 4) % cloth.size()], 0, 0.1 * (i % 3 - 1))
	for i in 7:
		for k in 3:
			w._b(Vector3(0.42, 0.07, 0.3), Vector3(x - half + 0.5 + i * (half * 2 - 1.0) / 6.0, 2.43 + k * 0.075, wall - 0.2), cloth[(i * 2 + k * 5) % cloth.size()])
	w._span(x - half, x + half, 2.36, 2.39, wall - 0.4, wall, "club_wood")
	for edge in [-half, -half / 3.0, half / 3.0, half]:
		w._span(x + edge - 0.03, x + edge + 0.03, 0.55, 2.4, front - 0.02, front + 0.04, "frame")
	w._span(x - half, x + half, 2.4, 3.0, front, front + 0.1, "cream", 1)
	var shape := BoxShape3D.new()
	shape.size = Vector3(half * 2, 2.4, 0.1)
	w._solid(shape, Transform3D(Basis(), Vector3(x, 1.2, front)), 1)


## The hairdresser's: open to the front, a chair before a wall of mirrors, a
## second one for those waiting, and the striped pole.
func _barber(x: float, front: float, wide: float) -> void:
	var half := wide * 0.5 - 0.1
	var wall := CENTRE.end.y - 0.15
	w._span(x - half, x + half, 0.0, 0.02, front - 0.05, wall, "terrazzo")
	w._span(x - half, x + half, 0, 3.0, wall - 0.06, wall, "int_wall")
	for side in [-1.0, 1.0]:
		w._span(x + side * half - 0.02, x + side * half + 0.02, 0, 3.0, front + 0.05, wall, "int_wall")
	# Mirrors over a long shelf of bottles.
	for i in 3:
		var mid := x + (i - 1) * 1.5
		w._span(mid - 0.62, mid + 0.62, 1.12, 2.32, wall - 0.10, wall - 0.06, "frame")
		w._span(mid - 0.57, mid + 0.57, 1.17, 2.27, wall - 0.115, wall - 0.10, "mirror")
	w._span(x - half, x + half, 0.86, 0.92, wall - 0.42, wall - 0.06, "club_wood", 1)
	for i in 16:
		w._cyl(0.03 + 0.012 * (i % 2), 0.16 + 0.05 * (i % 3), Vector3(x - half + 0.35 + i * 0.27, 1.02, wall - 0.24),
			["club_green", "flower", "club_blue", "club_yellow", "frame"][i % 5], 0, 0.018, 6)
	# The chair: a foot, a seat, arms and a back, facing the street.
	w._cyl(0.26, 0.05, CHAIR + Vector3(0, 0.05, 0.05), "car_chrome", 0, -1.0, 14)
	w._cyl(0.05, 0.4, CHAIR + Vector3(0, 0.25, 0.05), "car_chrome")
	w._b(Vector3(0.56, 0.12, 0.54), CHAIR + Vector3(0, 0.45, 0.02), "club_red", 1)
	w._add_mesh_box(Vector3(0.52, 0.62, 0.10), Basis(Vector3.RIGHT, 0.12), CHAIR + Vector3(0, 0.80, 0.31), "club_red")
	for side in [-0.32, 0.32]:
		w._b(Vector3(0.07, 0.05, 0.44), CHAIR + Vector3(side, 0.70, 0.04), "sign_dark")
		w._b(Vector3(0.04, 0.22, 0.04), CHAIR + Vector3(side, 0.58, 0.06), "car_chrome")
	# Somewhere to wait, and pictures of haircuts nobody asks for.
	for i in 2:
		w._chair(x - half + 0.45, front + 1.2 + i * 0.8, -PI * 0.5, "club_blue")
	for i in 3:
		w._b(Vector3(0.02, 0.42, 0.32), Vector3(x - half + 0.03, 1.75, front + 1.0 + i * 0.55), ["club_yellow", "club_grey", "club_green"][i])
	w._b(Vector3(1.6, 0.06, 0.3), Vector3(x, 2.94, front + 2.0), "glow")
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

## Invisible walls round the streets: west of HaGalil, along the far side of
## Golan and this side of the stream.
func walls() -> void:
	var line := [Vector2(89.5, 29.3), Vector2(89.5, 424.0), Vector2(2.6, 438.0), Vector2(-76.0, 456.0),
		Vector2(-138.0, 456.0), Vector2(-138.0, -52.0)]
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
	for e in FAR_SIDE:
		w.map_blocks.append([e[0] - e[2] * 0.5, e[0] + e[2] * 0.5, e[1] - e[3] * 0.5, e[1] + e[3] * 0.5])
	for label in [["חרמון", -1.2, 205.0], ["הגליל", 80.6, 235.0], ["ההגנה", -76.5, 185.0], ["כרמל", 38.0, 111.0],
			["עצמון", -45.0, 249.2], ["גולן", 30.0, 425.4], ["אורט", -10.0, 33.5],
			["קיוסק הקזינו", KIOSK.x, KIOSK.y], ["מספרה", SHOPS.hair - 3.0, 62.5], ["דיסקים", SHOPS.discs, 65.5],
			["ביגוד", SHOPS.clothes + 3.0, 62.5]]:
		w.hood_places.append(label)
