extends Control
## Multi-touch HUD: floating joystick (left half), camera drag (right half),
## two buttons. Keyboard works too for desktop testing.

signal action_pressed
signal look_dragged(relative: Vector2)

const STICK_RADIUS := 110.0
const BUTTON_RADIUS := 68.0

## True when the world comes from OpenStreetMap data: show the required credit.
var on_map := false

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


func set_state(driving: bool, near_car: bool) -> void:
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
	queue_redraw()


func _draw() -> void:
	var origin := _stick_origin if _stick_finger != -1 else Vector2(190.0, size.y - 170.0)
	draw_circle(origin, STICK_RADIUS, Color(1, 1, 1, 0.10))
	draw_arc(origin, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true)
	draw_circle(origin + _stick_value * STICK_RADIUS, 46.0, Color(1, 1, 1, 0.38))

	_button(_sprint_center(), "בלם יד" if _driving else "ריצה", _sprint_finger != -1)
	if _driving or _near_car:
		_button(_car_center(), "צא" if _driving else "היכנס", false)

	var stage := "Blockout מהמפה" if on_map else "אורט, Blockout לפי תמונות"
	_centered("קריית ביאליק 94  ·  %s  ·  FPS %d" % [stage, Engine.get_frames_per_second()],
		Vector2(size.x * 0.5, 40.0), 24)
	if on_map:
		_centered("© OpenStreetMap contributors  ·  openstreetmap.org/copyright",
			Vector2(size.x * 0.5, size.y - 14.0), 18)
	if size.y > size.x:
		_centered("מומלץ לסובב את הטלפון לרוחב", Vector2(size.x * 0.5, 90.0), 30)
	elif _help_time > 0.0:
		_centered("אגודל שמאל: תנועה  ·  גרירה בצד ימין: מצלמה", Vector2(size.x * 0.5, 84.0), 26)


func _button(center: Vector2, label: String, down: bool) -> void:
	draw_circle(center, BUTTON_RADIUS, Color(0.95, 0.6, 0.2, 0.65 if down else 0.35))
	draw_arc(center, BUTTON_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 3.0, true)
	_centered(label, center + Vector2(0, 10), 28)


func _centered(text: String, at: Vector2, font_size: int) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(width * 0.5, 0)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0, 0, 0, 0.7))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
