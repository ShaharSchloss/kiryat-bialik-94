extends Control
## The choosing screen of the hairdresser and of the clothes shop: a panel beside
## the player (below, on a phone held upright). Every tap shows at once on the
## player. While it is open no touch reaches the game's own controls.

signal changed(choice: Dictionary)
signal finished(keep: bool)
signal turned(by: float)

const Wardrobe := preload("res://scripts/wardrobe.gd")
const INK := Color(0.98, 0.95, 0.88)
const GOLD := Color(0.98, 0.86, 0.45)

## "hair" or "clothes", empty while shut.
var kind := ""
var choice := {}
var _font: Font
var _spots: Array = []  # [Rect2, Callable], laid out anew with every drawing
var _finger := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	visible = false


func open(what: String) -> void:
	kind = what
	choice = Wardrobe.worn.duplicate()
	visible = true
	_finger = -1
	queue_redraw()


func shut() -> void:
	kind = ""
	visible = false
	_spots.clear()


func upright() -> bool:
	return size.y > size.x


## Where the panel stands; the rest of the screen shows the player.
func frame() -> Rect2:
	if upright():
		var tall := minf(size.y * 0.52, 1180.0)
		return Rect2(20.0, size.y - tall - 20.0, size.x - 40.0, tall)
	var wide := minf(700.0, size.x * 0.52)
	return Rect2(size.x - wide - 20.0, 20.0, wide, size.y - 40.0)


func _pick(key: String, value: int) -> void:
	choice[key] = value
	_tell()


func _step(key: String, by: int) -> void:
	_pick(key, Wardrobe.step(key, choice[key], by))


func _step_set(by: int) -> void:
	var at := Wardrobe.set_of(choice)
	choice = Wardrobe.outfit(posmod((at if at >= 0 else (-1 if by > 0 else 0)) + by, Wardrobe.SETS.size()), choice)
	_tell()


func _tell() -> void:
	changed.emit(choice)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if kind.is_empty():
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = make_input_local(event).position
		if event.pressed:
			if frame().has_point(pos):
				for spot in _spots:
					if (spot[0] as Rect2).has_point(pos):
						(spot[1] as Callable).call()
						break
			else:
				_finger = event.index
		elif event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger:
		turned.emit(make_input_local(event).relative.x)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			finished.emit(false)
		elif event.physical_keycode in [KEY_ENTER, KEY_E]:
			finished.emit(true)
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventKey \
			or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if kind.is_empty():
		return
	_spots.clear()
	var box := frame()
	_plate(box, Color(0.07, 0.05, 0.06, 0.86), 24, GOLD)
	_words("מספרה" if kind == "hair" else "נעליים וביגוד", box.position + Vector2(box.size.x * 0.5, 54.0), 40, GOLD)
	var inner := box.grow_individual(-22.0, -78.0, -22.0, -20.0)
	var foot := 84.0
	var body := Rect2(inner.position, inner.size - Vector2(0, foot + 14.0))
	if kind == "hair":
		_hair_page(body)
	else:
		_clothes_page(body)
	var half := (inner.size.x - 14.0) * 0.5
	var y := inner.end.y - foot
	_button(Rect2(inner.position.x + half + 14.0, y, half, foot), "זה זה!", finished.emit.bind(true), Color(0.85, 0.42, 0.10, 0.95))
	_button(Rect2(inner.position.x, y, half, foot), "ביטול", finished.emit.bind(false), Color(0.24, 0.22, 0.24, 0.95))
	if _finger < 0:
		var free := Vector2(box.position.x * 0.5, size.y - 26.0) if not upright() else Vector2(size.x * 0.5, box.position.y - 22.0)
		_words("גרירה מסובבת", free, 26, Color(1, 1, 1, 0.85))


## The cuts as a wall of tiles, read from the right, and a row of colours.
func _hair_page(area: Rect2) -> void:
	var gap := 12.0
	var colors: float = minf(area.size.y * 0.24, 130.0)
	var rows := 4
	var tile := Vector2((area.size.x - gap * 2.0) / 3.0, (area.size.y - colors - gap * rows) / rows)
	for i in Wardrobe.CUTS.size():
		var cut: Array = Wardrobe.CUTS[i]
		var at := area.position + Vector2((2 - i % 3) * (tile.x + gap), int(i / 3.0) * (tile.y + gap))
		_button(Rect2(at, tile), cut[1], _pick.bind("hair_style", cut[0]),
			Color(0.85, 0.42, 0.10, 0.95) if choice.hair_style == cut[0] else Color(0.20, 0.17, 0.20, 0.95), 30)
	_dots("hair", Rect2(area.position.x, area.end.y - colors, area.size.x, colors))


func _dots(key: String, area: Rect2) -> void:
	var list: Array = Wardrobe.COLORS[key]
	var wide := area.size.x / list.size()
	for i in list.size():
		var spot := Rect2(area.end.x - (i + 1) * wide, area.position.y, wide, area.size.y)
		var radius := minf(wide, area.size.y) * 0.40
		draw_circle(spot.get_center(), radius, list[i])
		var on: bool = choice[key] == i
		draw_arc(spot.get_center(), radius + (3.0 if on else 0.0), 0.0, TAU, 40, GOLD if on else Color(1, 1, 1, 0.5), 7.0 if on else 2.0, true)
		_spots.append([spot, _pick.bind(key, i)])


## A row for each piece: its kind between two arrows, and its colour on the left.
func _clothes_page(area: Rect2) -> void:
	var rows := [["תלבושת", "", ""], ["חולצה", "top", "shirt"], ["מכנסיים", "bottom", "pants"], ["נעליים", "shoes", "shoe"], ["תיק", "", "bag"]]
	var gap := 12.0
	var tall := (area.size.y - gap * (rows.size() - 1)) / rows.size()
	var mine := Wardrobe.set_of(choice)
	for i in rows.size():
		var row := Rect2(area.position.x, area.position.y + i * (tall + gap), area.size.x, tall)
		_plate(row, Color(0.17, 0.14, 0.17, 0.95), 16)
		var color: String = rows[i][2]
		var key: String = rows[i][1]
		_words(rows[i][0], Vector2(row.end.x - 74.0, row.get_center().y + 11.0), 30, GOLD)
		var swatch := 118.0
		var arrow := 84.0
		var from := row.position.x + swatch
		var to := row.end.x - 150.0
		var turn: Callable = _step_set if i == 0 else (_step.bind("bag") if key.is_empty() else _step.bind(key))
		var value := ""
		if i == 0:
			value = Wardrobe.SETS[mine][0] if mine >= 0 else "שילוב שלי"
		elif key.is_empty():
			value = "בלי" if choice.bag < 0 else "על הגב"
		else:
			value = Wardrobe.name_of(key, choice[key])
		# In Hebrew the next one is on the left.
		var next := Rect2(from, row.position.y, arrow, tall)
		var last := Rect2(to - arrow, row.position.y, arrow, tall)
		_arrow(next, -1.0)
		_arrow(last, 1.0)
		if key.is_empty() and i > 0:
			_spots.append([next, _step.bind("bag", 1)])
			_spots.append([last, _step.bind("bag", -1)])
		elif i == 0:
			_spots.append([next, _step_set.bind(1)])
			_spots.append([last, _step_set.bind(-1)])
		else:
			_spots.append([next, _step.bind(key, 1)])
			_spots.append([last, _step.bind(key, -1)])
		_words(value, Vector2((from + to) * 0.5, row.get_center().y + 11.0), 30, INK)
		if not color.is_empty() and choice[color] >= 0:
			var at := Vector2(row.position.x + swatch * 0.5, row.get_center().y)
			var radius := minf(tall * 0.36, 40.0)
			draw_circle(at, radius, Wardrobe.COLORS[color][choice[color]])
			draw_arc(at, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 3.0, true)
			_spots.append([Rect2(row.position, Vector2(swatch, tall)), _step.bind(color, 1)])


func _arrow(box: Rect2, way: float) -> void:
	var c := box.get_center()
	draw_colored_polygon(PackedVector2Array([c + Vector2(way * 15.0, 0), c + Vector2(-way * 11.0, -19.0), c + Vector2(-way * 11.0, 19.0)]), GOLD)


func _plate(box: Rect2, color: Color, round: int, edge := Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(round)
	if edge.a > 0.0:
		style.border_color = edge
		style.set_border_width_all(2)
	draw_style_box(style, box)


func _button(box: Rect2, text: String, call: Callable, color: Color, font_size := 34) -> void:
	_plate(box, color, 16)
	_words(text, box.get_center() + Vector2(0, font_size * 0.36), font_size, INK)
	_spots.append([box, call])


func _words(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, at - Vector2(width * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
