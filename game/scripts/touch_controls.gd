extends Control
## Multi-touch HUD: floating joystick (left half), camera drag (right half),
## two buttons. Keyboard works too for desktop testing. The radar opens into a
## labelled map when tapped.

signal action_pressed
signal action_released
signal match_pressed
signal extra_pressed(name: String)
signal voice_pressed
signal look_dragged(relative: Vector2)
## Pinch or mouse wheel: above 1 moves the camera away, below 1 closer.
signal zoomed(factor: float)

## The streets and footprints come from OpenStreetMap, which asks to be named.
const OSM_CREDIT := "© OpenStreetMap contributors  ·  openstreetmap.org/copyright"

## Two fingers landing this close together are a pinch, not stick and look.
const PINCH_GRACE := 250

const STICK_RADIUS := 132.0
const BUTTON_RADIUS := 86.0
const RADAR_RADIUS := 112.0

## True when the world comes from OpenStreetMap data: show the required credit.
var on_map := false

## Radar data, filled in by main.gd: footprints [x0, x1, z0, z1].
var blocks: Array = []
var roads: Array = []
var court: Array = []
var ovals: Array = []
var fences: Array = []
var hood_places := []
var places: Array = []

var _others := PackedVector2Array()
var _car_at := Vector2.ZERO
var _player_height := 0.0
var _map_open := false

var _player_at := Vector2.ZERO
var _player_heading := 0.0
var _camera_yaw := 0.0
var _clock := 7.0 * 60.0 + 55.0
var _area_time := 6.0

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_value := Vector2.ZERO
## Fingers that are neither on the stick nor on a button: one looks around,
## two pinch.
var _free := {}
var _free_since := 0
var _stick_since := 0
var _stick_moved := false
var _sprint_finger := -1
var _driving := false
var _near_car := false
var _can_talk := false
var _talking := false
## The finger holding the action button, and the match button's words.
var _action_finger := -1
var _match_label := ""
## Further buttons above the two usual ones, and the strength of a shot.
var _extra: Array = []
var _power := 0.0
## One against one: a bigger main button, no radar over the court, and a bar
## that shows when to let go of a shot.
var _duel := false
var _meter := -1.0
var _sweet := 0.5
## Shown on the voice switch; main.gd keeps it in step with the saved choice.
var voice_muted := false
var _speech := ""
var _speaker_at := Vector2(-1, -1)
var _has_ball := false
var _strike := ""
var _score := ""
var _flash := ""
var _jack := false  # the vehicle offered has somebody in it
var _two_wheels := false
var _help_time := 9.0
var _font: Font
## The radar's map is one mesh in map metres, only moved and turned each frame;
## drawing its shapes one by one cost over a hundred draw calls on a phone.
var _radar_map: Node2D
var _radar_top: Node2D  # what moves: people, arrow, rim and letters
var _map_mesh: ArrayMesh
var _map_built_for := 0.0  # the line widths depend on the screen


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_radar_map = Node2D.new()
	var clip := ShaderMaterial.new()
	clip.shader = preload("res://shaders/radar_clip.gdshader")
	_radar_map.material = clip
	_radar_map.draw.connect(func() -> void:
		if _map_mesh:
			_radar_map.draw_mesh(_map_mesh, null))
	add_child(_radar_map)
	_radar_top = Node2D.new()
	_radar_top.draw.connect(_draw_radar_top)
	add_child(_radar_top)


func move_vector() -> Vector2:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	return (_stick_value + keys).limit_length(1.0)


func sprint_held() -> bool:
	return _sprint_finger != -1 or Input.is_physical_key_pressed(KEY_SHIFT) \
		or Input.is_physical_key_pressed(KEY_SPACE)


func set_others(people: PackedVector2Array, car_at: Vector2, player_height: float) -> void:
	_others = people
	_car_at = car_at
	_player_height = player_height


## A phone held upright shrinks the whole canvas, so the controls grow back.
func _ui() -> float:
	return 1.45 if size.y > size.x else 1.0


func _radar_center() -> Vector2:
	return Vector2(RADAR_RADIUS + 18.0, RADAR_RADIUS + 18.0) * _ui()


func set_view(at: Vector3, heading: float, camera_yaw: float) -> void:
	_player_at = Vector2(at.x, at.z)
	_player_heading = heading
	_camera_yaw = camera_yaw


func set_state(driving: bool, near_car: bool, two_wheels := false, jack := false) -> void:
	_jack = jack
	_two_wheels = two_wheels
	_driving = driving
	_near_car = near_car


## `at` is the speaker's head on screen, (-1, -1) when it is out of view.
func set_talk(can_talk: bool, talking: bool, speech: String, at: Vector2) -> void:
	_can_talk = can_talk
	_talking = talking
	_speech = speech
	_speaker_at = at


func set_game(has_ball: bool, strike: String, score: String, flash: String) -> void:
	_has_ball = has_ball
	_strike = strike
	_score = score
	_flash = flash


func set_duel(on: bool, meter := -1.0, sweet := 0.5) -> void:
	_duel = on
	_meter = meter
	_sweet = sweet


## Lets go of everything, as when another screen takes the touches over.
func let_go() -> void:
	for index in [_stick_finger, _sprint_finger, _action_finger] + _free.keys():
		_release(index)


## The voice switch sits under the clock.
func _voice_rect() -> Rect2:
	var box := Vector2(172.0, 46.0) * _ui()
	return Rect2(Vector2(size.x - box.x - 18.0, 72.0), box)


## The opening tips are in the way of a match.
func clear_hints() -> void:
	_help_time = 0.0
	_area_time = 0.0


func set_extra(labels: Array, power := 0.0) -> void:
	_extra = labels
	_power = power


func _extra_center(i: int) -> Vector2:
	return size - ([Vector2(306.0, 300.0), Vector2(112.0, 322.0)][i] as Vector2) * _ui()


## "1 על 1" while on the court, "יציאה" during a match; empty to hide it.
func set_match(label: String) -> void:
	_match_label = label


func _match_rect() -> Rect2:
	var box := Vector2(172.0, 58.0) * _ui()
	return Rect2(Vector2(size.x - box.x - 18.0, 72.0 + 46.0 * _ui() + 14.0), box)


func _sprint_center() -> Vector2:
	return size - (Vector2(398.0, 112.0) if _duel else Vector2(130.0, 138.0)) * _ui()


func _car_center() -> Vector2:
	return size - (Vector2(168.0, 172.0) if _duel else Vector2(332.0, 112.0)) * _ui()


## In a match the thumb rests on the shot, and running moves aside.
func _action_radius() -> float:
	return 118.0 if _duel else BUTTON_RADIUS


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = make_input_local(event).position
		if event.pressed:
			_help_time = minf(_help_time, 4.0)
			if _map_open:
				_map_open = false
			elif not places.is_empty() and not _duel and pos.distance_to(_radar_center()) <= RADAR_RADIUS * _ui():
				_map_open = true
			elif _voice_rect().has_point(pos):
				voice_pressed.emit()
			elif not _match_label.is_empty() and _match_rect().has_point(pos):
				match_pressed.emit()
			elif _extra.size() > 0 and pos.distance_to(_extra_center(0)) <= BUTTON_RADIUS * _ui():
				extra_pressed.emit(_extra[0])
			elif _extra.size() > 1 and pos.distance_to(_extra_center(1)) <= BUTTON_RADIUS * _ui():
				extra_pressed.emit(_extra[1])
			elif (_driving or _near_car or _can_talk or _has_ball) and pos.distance_to(_car_center()) <= _action_radius() * _ui() * 1.12:
				_action_finger = event.index
				action_pressed.emit()
			elif pos.distance_to(_sprint_center()) <= BUTTON_RADIUS * _ui() * 1.15:
				_sprint_finger = event.index
			else:
				_press_open(event.index, pos)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		var local: InputEventScreenDrag = make_input_local(event)
		if event.index == _stick_finger:
			_stick_value = ((local.position - _stick_origin) / (STICK_RADIUS * _ui())).limit_length(1.0)
			if local.position.distance_to(_stick_origin) > 24.0:
				_stick_moved = true
		elif _free.has(event.index):
			_drag_free(event.index, local.position, local.relative)
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoomed.emit(0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)
	elif event is InputEventMagnifyGesture:  # a trackpad pinch
		zoomed.emit(1.0 / maxf(event.factor, 0.1))
	elif event is InputEventKey and not event.echo and event.physical_keycode == KEY_E:
		if event.pressed:
			action_pressed.emit()
		else:
			action_released.emit()


## Where the joystick is drawn when no finger is on it.
func _stick_rest() -> Vector2:
	var reach := STICK_RADIUS * _ui()
	return Vector2(reach + 80.0, size.y - reach - 56.0)


## A finger that hit no button. A finger on the left half steers, unless it
## comes down together with a second one away from the joystick: that is a pinch.
func _press_open(index: int, pos: Vector2) -> void:
	var now := Time.get_ticks_msec()
	var on_stick := pos.distance_to(_stick_rest()) <= STICK_RADIUS * _ui() * 1.15
	var partner := _free.size() == 1 and now - _free_since <= PINCH_GRACE
	if pos.x < size.x * 0.45 and _stick_finger == -1 and (on_stick or not partner):
		_stick_finger = index
		_stick_origin = pos
		_stick_value = Vector2.ZERO
		_stick_since = now
		_stick_moved = false
		return
	if _free.is_empty() and _stick_finger != -1 and not _stick_moved and now - _stick_since <= PINCH_GRACE \
			and _stick_origin.distance_to(_stick_rest()) > STICK_RADIUS * _ui() * 1.15:
		_free[_stick_finger] = _stick_origin
		_stick_finger = -1
		_stick_value = Vector2.ZERO
	if _free.size() < 2:
		_free[index] = pos
		_free_since = now


func _drag_free(index: int, pos: Vector2, relative: Vector2) -> void:
	if _free.size() < 2:
		_free[index] = pos
		look_dragged.emit(relative)
		return
	var fingers := _free.keys()
	var before: float = (_free[fingers[0]] as Vector2).distance_to(_free[fingers[1]])
	_free[index] = pos
	var after: float = (_free[fingers[0]] as Vector2).distance_to(_free[fingers[1]])
	if before > 20.0 and after > 20.0:
		zoomed.emit(before / after)


func _release(index: int) -> void:
	if index == _action_finger:
		_action_finger = -1
		action_released.emit()
	elif index == _stick_finger:
		_stick_finger = -1
		_stick_value = Vector2.ZERO
	elif _free.has(index):
		_free.erase(index)
	elif index == _sprint_finger:
		_sprint_finger = -1


func _notification(what: int) -> void:
	# A backgrounded tab never delivers the finger-up events.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for index in [_stick_finger, _sprint_finger, _action_finger] + _free.keys():
			_release(index)


func _process(delta: float) -> void:
	_help_time = maxf(_help_time - delta, 0.0)
	_area_time = maxf(_area_time - delta, 0.0)
	_clock = fmod(_clock + delta, 24.0 * 60.0)  # one game minute a second
	queue_redraw()


func _draw() -> void:
	var reach := STICK_RADIUS * _ui()
	var origin := _stick_origin if _stick_finger != -1 else _stick_rest()
	draw_circle(origin, reach, Color(1, 1, 1, 0.12))
	draw_arc(origin, reach, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 4.0, true)
	draw_circle(origin + _stick_value * reach, 58.0 * _ui(), Color(1, 1, 1, 0.42))

	_button(_sprint_center(), ("בלם" if _two_wheels else "בלם יד") if _driving else "ריצה", _sprint_finger != -1)
	if _has_ball:
		_button(_car_center(), _strike, _action_finger != -1, _action_radius())
		if _meter >= 0.0:
			_shot_meter()
	elif _can_talk:
		_button(_car_center(), "עוד" if _talking else "לדבר", false)
	elif _driving or _near_car:
		_button(_car_center(), ("לרדת" if _two_wheels else "צא") if _driving else
			("לחטוף" if _jack else ("לרכוב" if _two_wheels else "היכנס")), false)

	_centered("קריית ביאליק 94  ·  Lookdev  ·  FPS %d" % Engine.get_frames_per_second(),
		Vector2(size.x * 0.5, 28.0), 18)
	if (on_map or in_hood()) and not _map_open:
		_centered(OSM_CREDIT, Vector2(size.x * 0.5, size.y - 14.0), 18)
	if not _duel:
		_radar(_radar_center(), RADAR_RADIUS * _ui())
	_right("%02d:%02d" % [int(_clock / 60.0), int(_clock) % 60], Vector2(size.x - 24.0, 58.0), 46,
		Color(0.98, 0.86, 0.45))
	var voice := _voice_rect()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.07, 0.05, 0.06, 0.62)
	plate.set_corner_radius_all(14)
	draw_style_box(plate, voice)
	for i in _extra.size():
		_button(_extra_center(i), _extra[i], false)
	if _power > 0.0:
		var bar := Rect2(_car_center() + Vector2(-70.0, -BUTTON_RADIUS * _ui() - 30.0), Vector2(140.0, 16.0))
		draw_rect(bar, Color(0.05, 0.05, 0.05, 0.75))
		draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * _power, bar.size.y - 4)),
			Color(1.0, 0.85, 0.2) if _power < 0.75 else Color(1.0, 0.35, 0.15))
	if not _match_label.is_empty():
		var go := _match_rect()
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color(0.85, 0.42, 0.10, 0.85)
		panel.set_corner_radius_all(16)
		draw_style_box(panel, go)
		_centered(_match_label, go.get_center() + Vector2(0, 11.0 * _ui()), int(32 * _ui()))
	_centered("קול: כבוי" if voice_muted else "קול: פועל", voice.get_center() + Vector2(0, 9.0 * _ui()),
		int(26 * _ui()), Color(0.75, 0.73, 0.70) if voice_muted else Color(0.98, 0.93, 0.80))
	# (where a shop's button stands there is no room for the name)
	if _area_time > 0.0 and _extra.is_empty():
		_right("ניר עם, קריית ביאליק", Vector2(size.x - 30.0, size.y - 250.0), 34,
			Color(1.0, 0.95, 0.85, minf(_area_time, 1.0)))
	if size.y > size.x:
		_centered("מומלץ לסובב את הטלפון לרוחב", Vector2(size.x * 0.5, RADAR_RADIUS * _ui() * 2.0 + 80.0), 40)
	elif _help_time > 0.0:
		_centered("אגודל שמאל: תנועה  ·  גרירה בצד ימין: מצלמה  ·  שתי אצבעות: זום  ·  נגיעה ברדאר: מפה", Vector2(size.x * 0.5, 66.0), 22)
	if not _score.is_empty():
		_centered(_score, Vector2(size.x * 0.5, 74.0 if _duel else (66.0 if _help_time <= 0.0 else 100.0)), 40 if _duel else 30)
	if not _flash.is_empty():
		if _duel:  # low, between the thumbs, so that it never hides the basket
			var left := _stick_rest().x + STICK_RADIUS * _ui()
			var right := _sprint_center().x - BUTTON_RADIUS * _ui()
			_centered(_flash, Vector2((left + right) * 0.5, size.y - 40.0), 52, Color(1.0, 0.88, 0.45))
		else:
			_centered(_flash, Vector2(size.x * 0.5, size.y * 0.3), 96)
	if not _speech.is_empty():
		_bubble()
	_radar_map.visible = not _map_open and not _duel
	_radar_top.visible = not _map_open and not _duel
	_radar_top.queue_redraw()
	if _map_open:
		_full_map()


## Fills while the shot is held: let go in the green.
func _shot_meter() -> void:
	var box := Vector2(46.0, 300.0) * _ui()
	var at := _car_center() + Vector2(-_action_radius() * _ui() - box.x - 34.0, _action_radius() * _ui() - box.y)
	# Clear of the running button.
	at.y = minf(at.y, _sprint_center().y - BUTTON_RADIUS * _ui() - box.y - 12.0)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.05, 0.06, 0.8)
	back.border_color = Color(1, 1, 1, 0.8)
	back.set_border_width_all(3)
	back.set_corner_radius_all(12)
	draw_style_box(back, Rect2(at, box))
	var inner := Rect2(at + Vector2(6, 6), box - Vector2(12, 12))
	var good := 0.14
	draw_rect(Rect2(inner.position + Vector2(0, inner.size.y * (1.0 - _sweet - good)),
		Vector2(inner.size.x, inner.size.y * good * 2.0)), Color(0.20, 0.75, 0.30))
	var level := inner.position.y + inner.size.y * (1.0 - _meter)
	draw_rect(Rect2(Vector2(at.x - 10.0, level - 6.0), Vector2(box.x + 20.0, 12.0)), Color(1.0, 0.92, 0.35))


## What the person being talked to says, above their head where it fits.
func _bubble() -> void:
	var scale := _ui()
	var font_size := int(30 * scale)
	var width := minf(560.0 * scale, size.x * 0.62)
	var text_size := _font.get_multiline_string_size(_speech, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
	var box := Vector2(width, text_size.y) + Vector2(40, 28)
	var at := _speaker_at if _speaker_at.x >= 0.0 else Vector2(size.x * 0.5, size.y * 0.42)
	# Kept on screen, clear of the radar and the clock.
	var left := clampf(at.x - box.x * 0.5, 12.0, size.x - box.x - 12.0)
	var top := clampf(at.y - box.y - 24.0, 126.0, size.y - box.y - 260.0 * scale)
	if left < _radar_center().x + RADAR_RADIUS * scale + 8.0:
		top = maxf(top, _radar_center().y + RADAR_RADIUS * scale + 12.0)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.07, 0.05, 0.06, 0.82)
	panel.border_color = Color(0.98, 0.86, 0.45, 0.9)
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(18)
	draw_style_box(panel, Rect2(Vector2(left, top), box))
	draw_multiline_string(_font, Vector2(left + 20.0, top + 14.0 + _font.get_ascent(font_size)), _speech,
		HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, Color(0.98, 0.97, 0.93))


## World shapes, projected by `to_screen`, clipped to `frame`.
func _shapes(to_screen: Callable, frame: PackedVector2Array) -> void:
	var rects := []
	var seen := _bounds(frame)
	for r in roads:
		if r is PackedVector2Array:  # a street at an angle
			var road := PackedVector2Array()
			for p in r:
				road.append(to_screen.call(p))
			if seen.intersects(_bounds(road)):
				for piece in Geometry2D.intersect_polygons(road, frame):
					if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
						draw_colored_polygon(piece, Color(0.50, 0.50, 0.52))
		else:
			rects.append([r, Color(0.50, 0.50, 0.52)])
	for oval in ovals:
		var outline := PackedVector2Array()
		for p in oval[0]:
			outline.append(to_screen.call(p))
		for piece in Geometry2D.intersect_polygons(outline, frame):
			if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
				draw_colored_polygon(piece, oval[1])
	if not court.is_empty():
		rects.append([court, Color(0.24, 0.50, 0.40)])
	for r in blocks:
		rects.append([r, Color(0.93, 0.85, 0.66)])
	for entry in rects:
		var r: Array = entry[0]
		var poly := PackedVector2Array()
		for p in [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])]:
			poly.append(to_screen.call(p))
		# The radar is redrawn every frame: skip what is nowhere near it.
		if not seen.intersects(_bounds(poly)):
			continue
		for piece in Geometry2D.intersect_polygons(poly, frame):
			if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
				draw_colored_polygon(piece, entry[1])
				piece.append(piece[0])
				draw_polyline(piece, Color(0.1, 0.1, 0.1, 0.9), 2.0, true)
	for f in fences:
		for piece in Geometry2D.intersect_polyline_with_polygon(
				PackedVector2Array([to_screen.call(Vector2(f[0], f[1])), to_screen.call(Vector2(f[2], f[3]))]), frame):
			draw_polyline(piece, Color(1.0, 1.0, 1.0, 0.85), 2.5, true)
	for p in _others:
		var at: Vector2 = to_screen.call(p)
		if Geometry2D.is_point_in_polygon(at, frame):
			draw_circle(at, 4.0, Color(0.35, 0.85, 1.0))
	var car_at: Vector2 = to_screen.call(_car_at)
	if not _driving and Geometry2D.is_point_in_polygon(car_at, frame):
		draw_rect(Rect2(car_at - Vector2(6, 6), Vector2(12, 12)), Color(0.95, 0.15, 0.10))


static func _bounds(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box


## Past the far pavement of Nir Am, out among the houses.
func in_hood() -> bool:
	return _player_at.y > 45.0 and _player_at.x > -101.0


func _arrow(at: Vector2, facing: Vector2, length: float) -> void:
	var side := facing.orthogonal()
	var tip := PackedVector2Array([at + facing * length, at - facing * length * 0.65 + side * length * 0.65,
		at - facing * length * 0.65 - side * length * 0.65])
	draw_colored_polygon(tip, Color(1.0, 0.95, 0.20))
	tip.append(tip[0])
	draw_polyline(tip, Color.BLACK, 2.0, true)


## Round radar that turns with the camera; the letter shows where north is.
func _radar(centre: Vector2, radius: float) -> void:
	var zoom := 2.3 * _ui()  # pixels per metre
	if _map_mesh == null or not is_equal_approx(_map_built_for, zoom):
		_build_map_mesh(zoom)
	var disc := PackedVector2Array()
	for k in 40:
		disc.append(centre + Vector2.from_angle(TAU * k / 40.0) * radius)
	draw_colored_polygon(disc, Color(0.13, 0.17, 0.12, 0.92))
	_radar_map.transform = Transform2D(_camera_yaw, Vector2(zoom, zoom), 0.0, centre) * Transform2D(0.0, -_player_at)
	var clip: ShaderMaterial = _radar_map.material
	clip.set_shader_parameter("centre", get_global_transform() * centre)
	clip.set_shader_parameter("radius", radius)


## Every street, field and building, once, as coloured triangles.
func _build_map_mesh(zoom: float) -> void:
	_map_built_for = zoom
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var fill := func(shape: PackedVector2Array, color: Color) -> void:
		for i in Geometry2D.triangulate_polygon(shape):
			points.append(shape[i])
			colors.append(color)
	var line := func(from: Vector2, to: Vector2, width: float, color: Color) -> void:
		var side := (to - from).orthogonal().normalized() * width * 0.5
		for p in [from + side, to + side, to - side, from + side, to - side, from - side]:
			points.append(p)
			colors.append(color)
	var corners := func(r: Array) -> PackedVector2Array:
		return PackedVector2Array([Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])])
	var grey := Color(0.50, 0.50, 0.52)
	for r in roads:
		if r is PackedVector2Array:  # a street at an angle
			fill.call(r, grey)
	for oval in ovals:
		fill.call(PackedVector2Array(oval[0]), oval[1])
	for r in roads:
		if not r is PackedVector2Array:
			fill.call(corners.call(r), grey)
	if not court.is_empty():
		fill.call(corners.call(court), Color(0.24, 0.50, 0.40))
	for r in blocks:
		var shape: PackedVector2Array = corners.call(r)
		fill.call(shape, Color(0.93, 0.85, 0.66))
		for k in 4:
			line.call(shape[k], shape[(k + 1) % 4], 2.0 / zoom, Color(0.1, 0.1, 0.1, 0.9))
	for f in fences:
		line.call(Vector2(f[0], f[1]), Vector2(f[2], f[3]), 2.5 / zoom, Color(1.0, 1.0, 1.0, 0.85))
	_map_mesh = ArrayMesh.new()
	if not points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = colors
		_map_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_radar_map.queue_redraw()


## Above the map: everyone as dots in one batch, then the arrow, rim and letters.
func _draw_radar_top() -> void:
	var centre := _radar_center()
	var radius := RADAR_RADIUS * _ui()
	var zoom := 2.3 * _ui()
	var item := _radar_top.get_canvas_item()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var patch := func(at: Vector2, size: float, sides: int, color: Color) -> void:
		var first := points.size()
		for k in sides:
			points.append(at + Vector2.from_angle(TAU * (k + 0.5) / sides) * size)
			colors.append(color)
		for k in range(1, sides - 1):
			indices.append_array(PackedInt32Array([first, first + k, first + k + 1]))
	for p in _others:
		var at := centre + ((p - _player_at) * zoom).rotated(_camera_yaw)
		if at.distance_to(centre) < radius - 3.0:
			patch.call(at, 4.2, 8, Color(0.35, 0.85, 1.0))
	var car_at := centre + ((_car_at - _player_at) * zoom).rotated(_camera_yaw)
	if not _driving and car_at.distance_to(centre) < radius - 6.0:
		patch.call(car_at, 8.5, 4, Color(0.95, 0.15, 0.10))
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item, indices, points, colors)
	for place in places:
		if str(place[0]).begins_with("בניין"):
			var at := centre + ((Vector2(place[1], place[2]) - _player_at) * zoom).rotated(_camera_yaw)
			if at.distance_to(centre) < radius - 22.0:
				_label(_radar_top, str(place[0]).trim_prefix("בניין "), at + Vector2(0, 8), int(22 * _ui()), Color(0.1, 0.1, 0.12))
	var facing := Vector2(-sin(_player_heading), -cos(_player_heading)).rotated(_camera_yaw)
	var side := facing.orthogonal()
	var length := 14.0 * _ui()
	var tip := PackedVector2Array([centre + facing * length, centre - facing * length * 0.65 + side * length * 0.65,
		centre - facing * length * 0.65 - side * length * 0.65])
	_radar_top.draw_colored_polygon(tip, Color(1.0, 0.95, 0.20))
	tip.append(tip[0])
	_radar_top.draw_polyline(tip, Color.BLACK, 2.0, true)
	_radar_top.draw_arc(centre, radius, 0.0, TAU, 56, Color(0.95, 0.86, 0.45), 4.0, true)
	_radar_top.draw_arc(centre, radius + 4.0, 0.0, TAU, 56, Color(0.05, 0.05, 0.05, 0.95), 4.0, true)
	# North is between +X (north-west) and +Z (north-east).
	var north := centre + Vector2(1, 1).normalized().rotated(_camera_yaw) * radius
	_radar_top.draw_circle(north, 17.0, Color(0.05, 0.05, 0.05, 0.95))
	_label(_radar_top, "צ", north + Vector2(0, 9), 26)


## The whole campus, turned so the front street (north-east) is at the bottom.
func _full_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	# Two sheets: the school, or the streets when you are out in them.
	var out := in_hood()
	var world := Rect2(-142.0, 22.0, 236.0, 448.0) if out else Rect2(-198.0, -196.0, 282.0, 242.0)
	var zoom := minf(size.x * 0.92 / world.size.x, size.y * 0.80 / world.size.y)
	var origin := size * 0.5 - world.get_center() * zoom
	var to_screen := func(p: Vector2) -> Vector2: return origin + p * zoom
	var frame := PackedVector2Array()
	for p in [world.position, Vector2(world.end.x, world.position.y), world.end, Vector2(world.position.x, world.end.y)]:
		frame.append(to_screen.call(p))
	draw_colored_polygon(frame, Color(0.16, 0.20, 0.14))
	_shapes(to_screen, frame)
	var font := int(clampf(zoom * 2.4, 15.0, 30.0))
	for place in (hood_places if out else places):
		_centered(place[0], to_screen.call(Vector2(place[1], place[2])), font, Color(1.0, 0.95, 0.75))
	_arrow(to_screen.call(_player_at), Vector2(-sin(_player_heading), -cos(_player_heading)), 15.0)
	var floor_name: String = ["קומת קרקע", "קומה א’ / מרפסת", "קומה ב’", "קומה ג’"][clampi(roundi(_player_height / 3.4), 0, 3)]
	_centered("מפת השכונה  ·  נגיעה לסגירה" if out else "מפת הקמפוס  ·  %s  ·  נגיעה לסגירה" % floor_name,
		Vector2(size.x * 0.5, 62.0), 28)
	if out:
		_centered(OSM_CREDIT, Vector2(size.x * 0.5, size.y - 40.0), 20)


func _right(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(width, 0)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color(0, 0, 0, color.a * 0.9))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _button(center: Vector2, label: String, down: bool, across := BUTTON_RADIUS) -> void:
	var radius := across * _ui()
	draw_circle(center, radius, Color(0.95, 0.6, 0.2, 0.75 if down else 0.48))
	draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.8), 4.0, true)
	_centered(label, center + Vector2(0, 13 * _ui()), int(38 * _ui()))


func _centered(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	_label(self, text, at, font_size, color)


func _label(on: CanvasItem, text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(width * 0.5, 0)
	on.draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0, 0, 0, color.a * 0.75))
	on.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
