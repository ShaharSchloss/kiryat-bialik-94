extends Control
## Multi-touch HUD: floating joystick (left half), camera drag (right half),
## two buttons. Keyboard works too for desktop testing.

signal action_pressed
signal look_dragged(relative: Vector2)

const STICK_RADIUS := 110.0
const BUTTON_RADIUS := 68.0

## True when the world comes from OpenStreetMap data: show the required credit.
var on_map := false

## Radar data, filled in by main.gd: footprints [x0, x1, z0, z1].
var blocks: Array = []
var roads: Array = []
var court: Array = []

var _player_at := Vector2.ZERO
var _player_heading := 0.0
var _camera_yaw := 0.0
var _clock := 7.0 * 60.0 + 55.0
var _radio_time := 0.0
var _area_time := 6.0

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _look_finger := -1
var _sprint_finger := -1
var _driving := false
var _near_car := false
var _help_time := 9.0
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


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


func set_view(at: Vector3, heading: float, camera_yaw: float) -> void:
	_player_at = Vector2(at.x, at.z)
	_player_heading = heading
	_camera_yaw = camera_yaw


func set_state(driving: bool, near_car: bool) -> void:
	if driving and not _driving:
		_radio_time = 4.0
	elif not driving:
		_radio_time = 0.0
	_driving = driving
	_near_car = near_car


func _sprint_center() -> Vector2:
	return Vector2(size.x - 110.0, size.y - 120.0)


func _car_center() -> Vector2:
	return Vector2(size.x - 270.0, size.y - 100.0)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = make_input_local(event).position
		if event.pressed:
			_help_time = minf(_help_time, 4.0)
			if (_driving or _near_car) and pos.distance_to(_car_center()) <= BUTTON_RADIUS * 1.15:
				action_pressed.emit()
			elif pos.distance_to(_sprint_center()) <= BUTTON_RADIUS * 1.15:
				_sprint_finger = event.index
			elif pos.x < size.x * 0.45 and _stick_finger == -1:
				_stick_finger = event.index
				_stick_origin = pos
				_stick_value = Vector2.ZERO
			elif _look_finger == -1:
				_look_finger = event.index
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		var local: InputEventScreenDrag = make_input_local(event)
		if event.index == _stick_finger:
			_stick_value = ((local.position - _stick_origin) / STICK_RADIUS).limit_length(1.0)
		elif event.index == _look_finger:
			look_dragged.emit(local.relative)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		action_pressed.emit()


func _release(index: int) -> void:
	if index == _stick_finger:
		_stick_finger = -1
		_stick_value = Vector2.ZERO
	elif index == _look_finger:
		_look_finger = -1
	elif index == _sprint_finger:
		_sprint_finger = -1


func _notification(what: int) -> void:
	# A backgrounded tab never delivers the finger-up events.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for index in [_stick_finger, _look_finger, _sprint_finger]:
			_release(index)


func _process(delta: float) -> void:
	_help_time = maxf(_help_time - delta, 0.0)
	_radio_time = maxf(_radio_time - delta, 0.0)
	_area_time = maxf(_area_time - delta, 0.0)
	_clock = fmod(_clock + delta, 24.0 * 60.0)  # one game minute a second
	queue_redraw()


func _draw() -> void:
	var origin := _stick_origin if _stick_finger != -1 else Vector2(190.0, size.y - 170.0)
	draw_circle(origin, STICK_RADIUS, Color(1, 1, 1, 0.10))
	draw_arc(origin, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true)
	draw_circle(origin + _stick_value * STICK_RADIUS, 46.0, Color(1, 1, 1, 0.38))

	_button(_sprint_center(), "בלם יד" if _driving else "ריצה", _sprint_finger != -1)
	if _driving or _near_car:
		_button(_car_center(), "צא" if _driving else "היכנס", false)

	_centered("קריית ביאליק 94  ·  Lookdev  ·  FPS %d" % Engine.get_frames_per_second(),
		Vector2(size.x * 0.5, 28.0), 18)
	if on_map:
		_centered("© OpenStreetMap contributors  ·  openstreetmap.org/copyright",
			Vector2(size.x * 0.5, size.y - 14.0), 18)
	_radar(Vector2(104.0, 104.0), 84.0)
	_right("%02d:%02d" % [int(_clock / 60.0), int(_clock) % 60], Vector2(size.x - 24.0, 58.0), 46,
		Color(0.98, 0.86, 0.45))
	if _radio_time > 0.0:
		_centered("רדיו ביאליק 94.0 FM", Vector2(size.x * 0.5, 74.0), 34, Color(0.55, 0.85, 1.0, minf(_radio_time, 1.0)))
	if _area_time > 0.0:
		_right("ניר עם, קריית ביאליק", Vector2(size.x - 30.0, size.y - 220.0), 34,
			Color(1.0, 0.95, 0.85, minf(_area_time, 1.0)))
	if size.y > size.x:
		_centered("מומלץ לסובב את הטלפון לרוחב", Vector2(size.x * 0.5, 110.0), 30)
	elif _help_time > 0.0 and _radio_time <= 0.0:
		_centered("אגודל שמאל: תנועה  ·  גרירה בצד ימין: מצלמה", Vector2(size.x * 0.5, 66.0), 22)


## Round radar that turns with the camera; the letter shows where north is.
func _radar(centre: Vector2, radius: float) -> void:
	const SCALE := 1.55  # pixels per metre
	var disc := PackedVector2Array()
	for k in 32:
		disc.append(centre + Vector2.from_angle(TAU * k / 32.0) * radius)
	draw_colored_polygon(disc, Color(0.20, 0.22, 0.16, 0.82))
	var shapes := []
	for r in roads:
		shapes.append([r, Color(0.55, 0.55, 0.55)])
	if not court.is_empty():
		shapes.append([court, Color(0.42, 0.44, 0.48)])
	for r in blocks:
		shapes.append([r, Color(0.86, 0.80, 0.66)])
	for shape in shapes:
		var r: Array = shape[0]
		var poly := PackedVector2Array()
		for p in [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])]:
			poly.append(centre + ((p - _player_at) * SCALE).rotated(_camera_yaw))
		for piece in Geometry2D.intersect_polygons(poly, disc):
			if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
				draw_colored_polygon(piece, shape[1])
	var facing := Vector2(-sin(_player_heading), -cos(_player_heading)).rotated(_camera_yaw)
	var side := facing.orthogonal()
	draw_colored_polygon(PackedVector2Array([centre + facing * 11.0, centre - facing * 7.0 + side * 7.0,
		centre - facing * 7.0 - side * 7.0]), Color(1.0, 0.95, 0.35))
	draw_arc(centre, radius, 0.0, TAU, 48, Color(0.05, 0.05, 0.05, 0.95), 6.0, true)
	# North is between +X (north-west) and +Z (north-east).
	var north := centre + Vector2(1, 1).normalized().rotated(_camera_yaw) * radius
	draw_circle(north, 13.0, Color(0.05, 0.05, 0.05, 0.95))
	_centered("צ", north + Vector2(0, 7), 20)


func _right(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(width, 0)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color(0, 0, 0, color.a * 0.9))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _button(center: Vector2, label: String, down: bool) -> void:
	draw_circle(center, BUTTON_RADIUS, Color(0.95, 0.6, 0.2, 0.65 if down else 0.35))
	draw_arc(center, BUTTON_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 3.0, true)
	_centered(label, center + Vector2(0, 10), 28)


func _centered(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(width * 0.5, 0)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0, 0, 0, color.a * 0.75))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
