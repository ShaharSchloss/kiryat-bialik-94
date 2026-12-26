extends Control
## The map of the whole world: Kiryat Bialik and around it as in 1994, what can
## already be played, zoom, "I am here", and the jump to another neighbourhood.
## The streets come from game/map/world.bin, baked by tools/world_map.py from
## OpenStreetMap data, (c) OpenStreetMap contributors, ODbL.
##
## Everything is laid out in map metres (x east, y south) and only the sheet is
## moved and scaled, so zooming costs a phone nothing but a new transform.

signal closed
## A playable neighbourhood was picked to be carried to: an entry of AREAS.
signal chosen(area: Dictionary)

const DATA := "res://map/world.bin"
const Sabinia := preload("res://scripts/sabinia.gd")
const CREDIT := "© OpenStreetMap contributors"

enum {NONE, OUTSIDE, FULL}
## `at` is where the name stands, east and north (`far`: with all of the map on
## the screen, clear of the player). `state` is how much is built.
## To open a neighbourhood for playing give it a state, and `arrive`: where the
## player lands, in game metres, with `yaw`; `road` is the same for a vehicle.
const AREAS := [
	{"name": "ביאליק דרום", "at": Vector2(790, 640), "far": Vector2(1520, 520), "state": FULL, "rank": 0,
		"arrive": Vector3(-19.5, 0.2, 27.5), "road": Vector3(-15.0, 0.1, 33.7), "yaw": 0.0, "road_yaw": PI * 0.5},
	{"name": "ביאליק הוותיקה", "at": Vector2(1330, 2200), "state": NONE, "rank": 1},
	{"name": "סביניה", "at": Vector2(1800, 2950), "state": OUTSIDE, "rank": 1,
		"arrive": Sabinia.ARRIVE, "road": Sabinia.ROAD, "yaw": Sabinia.ARRIVE_YAW, "road_yaw": Sabinia.ROAD_YAW},
	{"name": "אפק", "at": Vector2(2310, 4400), "state": NONE, "rank": 1},
	{"name": "צור שלום", "at": Vector2(2480, 5130), "state": NONE, "rank": 1},
	{"name": "אזור התעשייה", "at": Vector2(2640, 6200), "state": NONE, "rank": 1},
	{"name": "כפר ביאליק", "at": Vector2(1650, 1330), "state": NONE, "rank": 1, "town": true},
	{"name": "קריית חיים", "at": Vector2(420, 1650), "state": NONE, "rank": 1, "town": true},
	{"name": "קריית מוצקין", "at": Vector2(760, 3080), "state": NONE, "rank": 1, "town": true},
	{"name": "קריית ים", "at": Vector2(330, 4650), "state": NONE, "rank": 1, "town": true},
	{"name": "נווה גנים", "note": "עוד בבנייה ב־1994", "at": Vector2(1990, 5210), "state": NONE, "rank": 2, "town": true},
]
## Names that are not neighbourhoods.
const SPOTS := [["הקריון", Vector2(1985, 3880)], ["מחנה כורדני", Vector2(1500, 4600)], ["שדות", Vector2(2600, 2050)]]

const LAND := Color(0.125, 0.180, 0.155)
const GREEN := Color(0.36, 0.84, 0.56)
const ORANGE := Color(0.96, 0.68, 0.25)
const GREY := Color(0.55, 0.61, 0.58)
const YELLOW := Color(1.0, 0.92, 0.30)
const INK := Color(0.055, 0.085, 0.075)

## Where the played part lies on the map (see tools/world_map.py).
const GAME := Transform2D(Vector2(-0.70490, -0.71360), Vector2(0.70899, -0.70986), Vector2(521.514, -544.169))
## The two parts of it, in game metres: the school, and the streets around it.
const SCHOOL := [Vector2(-125, -195), Vector2(0, -195), Vector2(0, -52), Vector2(72.5, -52), Vector2(72.5, 37.7),
	Vector2(-77.5, 37.7), Vector2(-77.5, -52), Vector2(-125, -52)]
const HOOD := [Vector2(-77.5, 37.7), Vector2(72.5, 37.7), Vector2(72.5, 29.3), Vector2(104, 29.3), Vector2(104, 458),
	Vector2(-140, 458), Vector2(-150, 225), Vector2(-142, 12), Vector2(-138, -52), Vector2(-77.5, -52)]
const WORLD := Rect2(7, -6629, 3019, 6629)
const CLOSEST := 7.0  # pixels in a metre
const TAP := 16.0  # a finger that moved less than this has tapped

## Filled in by touch_controls.gd: the game's own shapes and names.
var game_mesh: ArrayMesh
var places: Array = []
var hood_places: Array = []
## A copy that tests may add to.
var areas: Array = AREAS.duplicate(true)

## Pixels in a metre, and the spot in the middle of the screen.
var zoom := 0.1
var centre := WORLD.get_center()
## Waiting for a neighbourhood to be carried to.
var picking := false
var message := ""

var _at := Vector2.ZERO  # the player, in map metres
var _facing := Vector2.UP
var _floor := ""
var _sheet: Node2D
var _marks: Node2D
var _lines: Array[ShaderMaterial] = []
var _streets: Array = []
var _fingers := {}
var _moved := 0.0
var _pressed := ""  # the button under the finger
var _goal := {}  # an eased move: from, to, t
var _message_for := 0.0
var _pulse := 0.0
var _font: Font
var _taken: Array[Rect2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_font = ThemeDB.fallback_font
	visible = false


func is_open() -> bool:
	return visible


## `at` and `heading` are the player's, in game metres.
func open(at: Vector2, heading: float, floor_name: String) -> void:
	if _sheet == null:
		_load()
	_at = GAME * at
	_facing = GAME.basis_xform(Vector2(-sin(heading), -cos(heading))).normalized()
	_floor = floor_name
	_fingers.clear()
	_pressed = ""
	picking = false
	message = ""
	_goal = {}
	visible = true
	zoom = _whole()
	centre = WORLD.get_center()
	_place()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


# ------------------------------------------------------------------- the sheet

func _load() -> void:
	_sheet = Node2D.new()
	add_child(_sheet)
	var packed := FileAccess.get_file_as_bytes(DATA)
	var raw := packed.slice(4).decompress(packed.decode_s32(0), FileAccess.COMPRESSION_DEFLATE)
	var size_of_head := raw.decode_s32(0)
	var head: Dictionary = JSON.parse_string(raw.slice(4, 4 + size_of_head).get_string_from_utf8())
	var start := 4 + size_of_head
	_streets = head.streets
	var part := func(layer: String, key: String) -> PackedByteArray:
		var where: Array = head.layers[layer][key]
		return raw.slice(start + int(where[0]), start + int(where[0]) + int(where[1]))
	for layer in [["land", LAND], ["town", Color(0.165, 0.235, 0.205)], ["parks", Color(0.18, 0.36, 0.24)],
			["schools", Color(0.24, 0.32, 0.43)], ["sites", Color(0.40, 0.33, 0.20, 0.55)]]:
		_filled(part.call(layer[0], "v").to_vector2_array(), part.call(layer[0], "i").to_int32_array(), layer[1])
	var ribbons := {}
	for layer in ["water", "border", "rail", "small", "big"]:
		ribbons[layer] = _ribbon(part.call(layer, "v").to_vector2_array(), part.call(layer, "n").to_vector2_array(),
			part.call(layer, "w").to_vector2_array(), part.call(layer, "i").to_int32_array())
	_drawn(ribbons.water, Color(0.25, 0.45, 0.55), 0.6)
	_drawn(ribbons.small, INK, 0.5, 1.1)
	_drawn(ribbons.small, Color(0.43, 0.49, 0.46), 0.5)
	_filled(part.call("houses", "v").to_vector2_array(), part.call("houses", "i").to_int32_array(), Color(0.40, 0.46, 0.43))
	_drawn(ribbons.rail, INK, 1.0, 1.0)
	_drawn(ribbons.rail, Color(0.60, 0.55, 0.60), 0.6)
	_drawn(ribbons.big, INK, 1.0, 1.3)
	_drawn(ribbons.big, Color(0.72, 0.69, 0.59), 1.0)
	_drawn(ribbons.border, Color(0.91, 0.45, 0.68, 0.85), 1.1)
	# The played part: its two areas, then the game's own streets and buildings.
	for field in [[SCHOOL, GREEN], [HOOD, ORANGE]]:
		var shape := GAME * PackedVector2Array(field[0])
		_filled(shape, Geometry2D.triangulate_polygon(shape), Color(field[1], 0.24).blend(Color(INK, 0.0)))
	if game_mesh:
		var game := _node(game_mesh, null)
		game.transform = GAME
	for field in [[HOOD, ORANGE], [SCHOOL, GREEN]]:
		_drawn(_outline(GAME * PackedVector2Array(field[0])), field[1], 1.2)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_over)
	add_child(_marks)


func _node(mesh: ArrayMesh, material: ShaderMaterial) -> Node2D:
	var node := Node2D.new()
	node.material = material
	node.draw.connect(func() -> void: node.draw_mesh(mesh, null))
	_sheet.add_child(node)
	return node


func _filled(points: PackedVector2Array, indices: PackedInt32Array, colour: Color) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_node(mesh, null).self_modulate = colour


## `widths` holds the half width and the side (1 or -1) of each point.
func _ribbon(points: PackedVector2Array, sides: PackedVector2Array, widths: PackedVector2Array,
		indices: PackedInt32Array) -> ArrayMesh:
	var colours := PackedColorArray()
	colours.resize(widths.size())
	for i in widths.size():
		colours[i] = Color(widths[i].x / 16.0, widths[i].y * 0.5 + 0.5, 0.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = sides
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _outline(shape: PackedVector2Array) -> ArrayMesh:
	var points := PackedVector2Array()
	var sides := PackedVector2Array()
	var widths := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in shape.size():
		var a := shape[k]
		var b := shape[(k + 1) % shape.size()]
		var side := (b - a).normalized().orthogonal()
		var first := points.size()
		for p in [a, b]:
			for way in [1.0, -1.0]:
				points.append(p)
				sides.append(side * way)
				widths.append(Vector2(0.5, way))
		indices.append_array(PackedInt32Array([first, first + 1, first + 2, first + 1, first + 3, first + 2]))
	return _ribbon(points, sides, widths, indices)


func _drawn(mesh: ArrayMesh, colour: Color, least: float, rim := 0.0) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/map_line.gdshader")
	material.set_shader_parameter("tint", colour)
	material.set_shader_parameter("least", least)
	material.set_shader_parameter("rim", rim)
	_lines.append(material)
	_node(mesh, material)


# --------------------------------------------------------------------- moving

func _ui() -> float:
	return 1.45 if size.y > size.x else 1.0


## The zoom at which the whole world is on the screen.
func _whole() -> float:
	var free := size - Vector2(40.0, 150.0 if size.x > size.y else 620.0)
	return minf(free.x / WORLD.size.x, free.y / WORLD.size.y)


func to_screen(p: Vector2) -> Vector2:
	return (p - centre) * zoom + size * 0.5


func to_map(p: Vector2) -> Vector2:
	return (p - size * 0.5) / zoom + centre


## Put the sheet where `centre` and `zoom` say.
func _place() -> void:
	zoom = clampf(zoom, _whole() * 0.85, CLOSEST)
	centre = centre.clamp(WORLD.position, WORLD.end)
	_sheet.transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, size * 0.5 - centre * zoom)
	for material in _lines:
		material.set_shader_parameter("metre", 1.0 / zoom)
	queue_redraw()
	_marks.queue_redraw()


## Zoom by `factor`, keeping what is under `spot` where it is.
func zoom_at(spot: Vector2, factor: float) -> void:
	var held := to_map(spot)
	zoom = clampf(zoom * factor, _whole() * 0.85, CLOSEST)
	centre = held - (spot - size * 0.5) / zoom
	_place()


func _glide(to: Vector2, scale_to: float) -> void:
	_goal = {"t": 0.0, "from": centre, "to": to, "zoom": zoom, "zoom_to": clampf(scale_to, _whole() * 0.85, CLOSEST)}


func show_me() -> void:
	_glide(_at, maxf(zoom, 1.6))


func show_all() -> void:
	_glide(WORLD.get_center(), _whole())


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse = fmod(_pulse + delta, 1.6)
	if _message_for > 0.0:
		_message_for -= delta
		if _message_for <= 0.0:
			message = ""
	if not _goal.is_empty():
		_goal.t = minf(_goal.t + delta / 0.45, 1.0)
		var ease_to: float = smoothstep(0.0, 1.0, _goal.t)
		# The zoom moves in equal steps to the eye, and the place along with it.
		zoom = _goal.zoom * pow(_goal.zoom_to / _goal.zoom, ease_to)
		var along := ease_to
		if absf(_goal.zoom_to / _goal.zoom - 1.0) > 0.01:
			along = (1.0 / _goal.zoom - 1.0 / zoom) / (1.0 / _goal.zoom - 1.0 / _goal.zoom_to)
		centre = (_goal.from as Vector2).lerp(_goal.to, along)
		if _goal.t >= 1.0:
			_goal = {}
		_place()
	_marks.queue_redraw()


# ---------------------------------------------------------------------- touch

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = make_input_local(event).position
		if event.pressed:
			if _fingers.is_empty():
				_moved = 0.0
				_pressed = button_at(pos)
			else:
				_pressed = ""
				_moved = INF  # a pinch is never a tap
			_goal = {}
			_fingers[event.index] = pos
		elif _fingers.has(event.index):
			_fingers.erase(event.index)
			if _fingers.is_empty():
				if not _pressed.is_empty():
					if button_at(pos) == _pressed:
						press(_pressed)
				elif _moved < TAP * _ui():
					_tapped(pos)
				_pressed = ""
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_dragged(event.index, make_input_local(event).position)
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_goal = {}
		zoom_at(make_input_local(event).position, 1.18 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18)
	elif event is InputEventMagnifyGesture:
		_goal = {}
		zoom_at(make_input_local(event).position, event.factor)
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode in [KEY_ESCAPE, KEY_M]:
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _dragged(index: int, pos: Vector2) -> void:
	var before := _middle()
	var spread := _spread()
	var was: Vector2 = _fingers[index]
	_fingers[index] = pos
	if not _pressed.is_empty():
		return
	_moved += was.distance_to(pos)
	if _fingers.size() == 1 and _moved < TAP * _ui():
		return
	centre -= (_middle() - before) / zoom
	if spread > 30.0 and _spread() > 30.0:
		zoom_at(_middle(), _spread() / spread)
	else:
		_place()


func _middle() -> Vector2:
	var sum := Vector2.ZERO
	for index in _fingers:
		sum += _fingers[index]
	return sum / maxf(_fingers.size(), 1.0)


func _spread() -> float:
	if _fingers.size() < 2:
		return 0.0
	var all := _fingers.values()
	return (all[0] as Vector2).distance_to(all[1])


## The buttons: id -> where.
func buttons() -> Dictionary:
	var u := _ui()
	var edge := size.x - 24.0
	var tall := 62.0 * u
	var out := {"exit": Rect2(edge - 178.0 * u, 20.0, 178.0 * u, tall)}
	var y := 20.0 + tall + 22.0
	for id in ["in", "out"]:
		out[id] = Rect2(edge - 84.0 * u, y, 84.0 * u, 76.0 * u)
		y += 86.0 * u
	y += 8.0
	for id in ["me", "all"]:
		out[id] = Rect2(edge - 150.0 * u, y, 150.0 * u, 58.0 * u)
		y += 68.0 * u
	var wide := (190.0 if picking else 330.0) * u
	out["jump"] = Rect2(edge - wide, size.y - 24.0 - tall, wide, tall)
	return out


func button_at(pos: Vector2) -> String:
	var all := buttons()
	for id in all:
		if (all[id] as Rect2).grow(6.0).has_point(pos):
			return id
	return ""


func press(id: String) -> void:
	match id:
		"exit":
			close()
		"in":
			_glide(centre, zoom * 1.9)
		"out":
			_glide(centre, zoom / 1.9)
		"me":
			show_me()
		"all":
			show_all()
		"jump":
			picking = not picking
			message = ""
			if picking:
				if _others_open() == 0:
					say("כרגע אפשר לשחק רק ב%s. השיגור ייפתח כשתיבנה שכונה נוספת" % areas[0].name)
				if zoom > _whole() * 1.4:
					show_all()


## How many neighbourhoods can be played besides the one the player is in.
func _others_open() -> int:
	var here := area_at(_at)
	return areas.filter(func(a: Dictionary) -> bool: return a.has("arrive") and a.name != here.get("name", "")).size()


## The neighbourhood a spot belongs to: the one whose name is nearest, but the
## played part has its true outline.
func area_at(spot: Vector2) -> Dictionary:
	for part in [SCHOOL, HOOD]:
		if Geometry2D.is_point_in_polygon(spot, GAME * PackedVector2Array(part)):
			return areas[0]
	var best := {}
	var least := 1000.0
	for area in areas:
		var away: float = spot.distance_to(Vector2(area.at.x, -area.at.y))
		if away < least:
			least = away
			best = area
	return best


func _tapped(pos: Vector2) -> void:
	# On a small map a name is what the finger aims at.
	var spot := to_map(pos)
	var area := area_at(spot)
	if area.is_empty():
		return
	if not picking:
		say("%s: %s" % [area.name, _state_of(area)])
	elif area.name == area_at(_at).get("name", ""):
		say("כבר נמצאים ב%s" % area.name)
	elif area.has("arrive"):
		chosen.emit(area)
	else:
		say("%s עוד לא במשחק. כשהאזור ייבנה אפשר יהיה לשגר לשם" % area.name)


func _spot_of(area: Dictionary) -> Vector2:
	var at: Vector2 = area.get("far", area.at) if zoom < 0.35 else area.at
	return to_screen(Vector2(at.x, -at.y))


func _state_of(area: Dictionary) -> String:
	if area.state == FULL:
		return "בית הספר בנוי בפירוט, הרחובות והבתים בנויים מבחוץ"
	if area.state == OUTSIDE:
		return "הרחובות והבתים בנויים מבחוץ"
	return area.get("note", "עוד לא בנוי במשחק")


func say(text: String) -> void:
	message = text
	_message_for = 5.0


# -------------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)


## Names, the player and the buttons, over the sheet.
func _draw_over() -> void:
	_taken.clear()
	var u := _ui()
	for id in buttons():
		_taken.append(buttons()[id])
	var here := to_screen(_at)
	_taken.append(Rect2(here - Vector2(70, 26) * u, Vector2(140, 84) * u))
	if picking:
		_targets(u)
	for rank in 3:
		for area in areas:
			if area.rank != rank:
				continue
			var open: bool = area.has("arrive")
			var tone := Color(0.93, 0.95, 0.90) if not area.get("town", false) else Color(0.70, 0.76, 0.73)
			if open:
				tone = GREEN
			_name(area.name, _spot_of(area), int((25 if rank == 0 or open else 21) * u), tone, rank == 0)
	for spot in SPOTS:
		_name(spot[0], to_screen(Vector2(spot[1].x, -spot[1].y)), int(18 * u), Color(0.80, 0.74, 0.55))
	if zoom > 1.0:
		_near_names(u)
	if zoom > 0.42:
		_street_names(u)
	_player(here, u)
	_panel(u)


func _near_names(u: float) -> void:
	for place in places + hood_places if zoom > 2.2 else hood_places:
		_name(place[0], to_screen(GAME * Vector2(place[1], place[2])), int(18 * u), Color(1.0, 0.95, 0.75))


## Along the streets, the longest first.
func _street_names(u: float) -> void:
	var font_size := int(17 * u)
	for street in _streets:
		var major: bool = street[4] == 1
		if not major and zoom < 0.9:
			continue
		var at := to_screen(Vector2(street[1], street[2]))
		if not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var wide := _font.get_string_size(street[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if wide > street[5] * zoom:
			continue
		var angle: float = wrapf(street[3], -PI * 0.5, PI * 0.5)
		var reach := Vector2(absf(cos(angle)) * wide + 16.0, absf(sin(angle)) * wide + 18.0)
		if not _free(Rect2(at - reach * 0.5, reach)):
			continue
		_marks.draw_set_transform(at, angle)
		_text(street[0], Vector2(0, 6 * u), font_size, Color(0.85, 0.87, 0.80) if major else Color(0.72, 0.77, 0.73))
	_marks.draw_set_transform(Vector2.ZERO)


## True, and the room is taken, when nothing stands there yet.
func _free(box: Rect2) -> bool:
	for other in _taken:
		if other.intersects(box):
			return false
	_taken.append(box)
	return true


func _name(text: String, at: Vector2, font_size: int, colour: Color, always := false) -> void:
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Rect2(at - Vector2(wide * 0.5 + 4.0, font_size * 0.7), Vector2(wide + 8.0, font_size * 1.35))
	if not Rect2(Vector2.ZERO, size).intersects(box):
		return
	if _free(box) or always:
		_text(text, at + Vector2(0, font_size * 0.35), font_size, colour)


func _text(text: String, at: Vector2, font_size: int, colour := Color.WHITE) -> void:
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(wide * 0.5, 0)
	_marks.draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(INK, 0.95))
	_marks.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


## Rings on the neighbourhoods while one is being picked.
func _targets(u: float) -> void:
	var here := area_at(_at)
	for area in areas:
		var at := _spot_of(area) - Vector2(0, 24.0 * u)
		var open: bool = area.has("arrive") and area.name != here.get("name", "")
		if open:
			_marks.draw_circle(at, (11.0 + 5.0 * sin(_pulse * TAU / 1.6)) * u, Color(GREEN, 0.35))
			_marks.draw_circle(at, 7.0 * u, GREEN)
		elif area.name != here.get("name", ""):
			_marks.draw_arc(at, 6.0 * u, 0.0, TAU, 20, GREY, 2.0, true)


func _player(at: Vector2, u: float) -> void:
	var grown := _pulse / 1.6
	_marks.draw_arc(at, (14.0 + 26.0 * grown) * u, 0.0, TAU, 40, Color(YELLOW, 1.0 - grown), 3.0, true)
	var side := _facing.orthogonal()
	var long := 17.0 * u
	var tip := PackedVector2Array([at + _facing * long, at - _facing * long * 0.65 + side * long * 0.65,
		at - _facing * long * 0.30, at - _facing * long * 0.65 - side * long * 0.65])
	_marks.draw_colored_polygon(tip, YELLOW)
	tip.append(tip[0])
	_marks.draw_polyline(tip, Color.BLACK, 2.5, true)
	var text := "אני כאן" if _floor.is_empty() or zoom < 1.0 else "אני כאן · %s" % _floor
	_text(text, at + Vector2(0, 44.0 * u), int(21 * u), YELLOW)


func _plate(box: Rect2, colour: Color, line := Color(1, 1, 1, 0.25)) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = colour
	plate.border_color = line
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(int(16 * _ui()))
	_marks.draw_style_box(plate, box)


func _panel(u: float) -> void:
	var all := buttons()
	var dark := Color(0.10, 0.15, 0.14, 0.92)
	for id in all:
		var box: Rect2 = all[id]
		var mid := box.get_center()
		var down: bool = _pressed == id
		match id:
			"exit":
				_plate(box, Color(0.78, 0.24, 0.17) if not down else Color(0.60, 0.16, 0.11), Color(1, 1, 1, 0.6))
				var x := Vector2(box.end.x - 34.0 * u, mid.y)
				for way in [Vector2(9, 9), Vector2(9, -9)]:
					_marks.draw_line(x - way * u, x + way * u, Color.WHITE, 5.0 * u, true)
				_text("יציאה", mid + Vector2(-20.0, 10.0) * u, int(29 * u))
			"in", "out":
				_plate(box, dark if not down else GREY)
				_marks.draw_line(mid - Vector2(17, 0) * u, mid + Vector2(17, 0) * u, Color.WHITE, 6.0 * u)
				if id == "in":
					_marks.draw_line(mid - Vector2(0, 17) * u, mid + Vector2(0, 17) * u, Color.WHITE, 6.0 * u)
			"me":
				_plate(box, dark if not down else GREY, Color(YELLOW, 0.7))
				_text("אני כאן", mid + Vector2(0, 8.0) * u, int(24 * u), YELLOW)
			"all":
				_plate(box, dark if not down else GREY)
				_text("כל העולם", mid + Vector2(0, 8.0) * u, int(24 * u))
			"jump":
				_plate(box, Color(0.85, 0.42, 0.10) if not picking else dark, Color(1, 1, 1, 0.5))
				_text("ביטול" if picking else "שגר אותי לשכונה אחרת", mid + Vector2(0, 9.0) * u, int(26 * u))
	var wide := size.x > size.y
	_text("קריית ביאליק והסביבה, 1994", Vector2(size.x * 0.5 if wide else 250.0 * u, 42.0 * u), int(27 * u))
	# What the colours mean.
	var y := size.y - 50.0 - 29.0 * u * 4.0 if wide else 100.0 * u
	var x := 24.0 + 215.0 * u
	_plate(Rect2(8.0, y - 27.0 * u, x + 20.0 * u, 153.0 * u), Color(INK, 0.80), Color(1, 1, 1, 0.10))
	for row in [[GREEN, "בנוי בפירוט, גם מבפנים"], [ORANGE, "רחובות ובתים מבחוץ"], [GREY, "עוד לא בנוי"],
			[Color(0.60, 0.50, 0.28), "היה בבנייה ב־1994"], [Color(0.91, 0.45, 0.68), "גבול העיר היום"]]:
		_marks.draw_rect(Rect2(Vector2(x, y - 14.0 * u), Vector2(17, 17) * u), row[0])
		var long := _font.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * u)).x
		_text(row[1], Vector2(x - 10.0 * u - long * 0.5, y), int(19 * u), Color(0.90, 0.92, 0.88))
		y += 29.0 * u
	var note := _font.get_string_size(CREDIT, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_text(CREDIT, Vector2(20.0 + note * 0.5, size.y - 16.0), 17, Color(0.75, 0.79, 0.76))
	var line := message
	if picking and line.is_empty():
		line = "לאן לשגר? נגיעה בשכונה"
	if not line.is_empty():
		var font_size := int(24 * u)
		var room := size.x - 60.0
		var text_wide := _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if text_wide > room:
			font_size = int(font_size * room / text_wide)
			text_wide = room
		var mid := Vector2(size.x * 0.5, 88.0 * u if wide else size.y - 130.0 * u)
		_plate(Rect2(mid - Vector2(text_wide * 0.5 + 22.0, 27.0 * u), Vector2(text_wide + 44.0, 50.0 * u)), Color(0.08, 0.11, 0.10, 0.94), Color(YELLOW, 0.8))
		_text(line, mid + Vector2(0, 7.0 * u), font_size, Color(1.0, 0.96, 0.80))
