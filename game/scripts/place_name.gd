extends RefCounted
## What a spot in the game is called, in the words a friend would use: "רחוב
## הגליל, ליד פינת כרמל". Goes into the friends' form (see web/build_here.js).

const Campus := preload("res://scripts/campus_builder.gd")
const Hood := preload("res://scripts/neighbourhood.gd")
const Sabinia := preload("res://scripts/sabinia.gd")

## When nothing better is known.
const SOMEWHERE := "קריית ביאליק"
const FLOORS := ["קומת קרקע", "קומה א’", "קומה ב’", "קומה ג’"]
## Around the school: [words, x, z]. The nearest one names the spot.
const SCHOOL := [["השער הראשי של אורט", -19.5, 24.9], ["השער הצפון-מערבי של אורט", 40.7, 24.9],
	["חניית האופנועים של אורט", 52.0, 27.0], ["חניית האופניים של אורט", 28.0, 27.0], ["המרפסת של אורט", -1.0, -23.0],
	["החצר של אורט", -6.0, 4.0], ["בניין 200", 27.0, -5.0], ["בניין 100", 56.0, -5.0], ["הגשר בין בניין 100 לבניין 200", 42.6, -24.5],
	["חדר המורים", 8.0, -19.0], ["בניין 300", -28.5, 1.0], ["בניין 400", -52.0, 14.0], ["בית התלמיד", -24.0, -10.0],
	["מגרש הכדורסל של אורט", -23.0, -92.0], ["הטריבונה", -50.0, -127.0]]
const COURT := Rect2(-37.0, -134.0, 28.0, 42.0)
## Where the school ends and the streets begin: this side of Nir Am, and
## HaHagana's pavement.
const NIR_AM := 28.5
const HAGANA := -72.0
const SHOP_NAMES := {"hair": "המספרה", "discs": "חנות הדיסקים", "clothes": "חנות הבגדים"}


static func of(at: Vector3) -> String:
	if Sabinia.near(at):
		return Sabinia.place(at)
	var spot := Vector2(at.x, at.z)
	for building in Campus.INSIDE:
		var box: AABB = Campus.INSIDE[building].box
		if box.has_point(at + Vector3(0, 0.3, 0)):
			if at.y < -1.0:
				return "הממ״ד בבניין %s" % building
			return "בתוך בניין %s, %s" % [building, FLOORS[clampi(roundi(at.y / 3.4), 0, 3)]]
	if COURT.has_point(spot):
		return "מגרש הכדורסל של אורט"
	var on_field := _on_field(at)
	if not on_field.is_empty():
		return on_field
	if spot.y < NIR_AM and spot.x > HAGANA:
		var best := ""
		var least := 45.0
		for place in SCHOOL:
			var away := spot.distance_to(Vector2(place[1], place[2]))
			if away < least:
				least = away
				best = place[0]
		return "השטח של אורט ביאליק" if best.is_empty() else "ליד " + best
	return _in_streets(at)


static func _on_field(at: Vector3) -> String:
	var here := Campus.FIELD.affine_inverse() * at
	var off := Vector2(maxf(absf(here.x) - Campus.PITCH_S, 0.0), here.z).length()
	if off < Campus.TRACK_IN:
		return "מגרש הכדורגל"
	if off < Campus.TRACK_OUT:
		var stand := Vector2(at.x, at.z).distance_to(Vector2(-50.0, clampf(at.z, -159.0, -87.0)))
		return "מסלול הריצה, ליד הטריבונה" if stand < 16.0 else "מסלול הריצה"
	return ""


static func _in_streets(at: Vector3) -> String:
	var spot := Vector2(at.x, at.z)
	var shop := Hood.shop_at(at)
	if not shop.is_empty():
		return "%s במרכז המסחרי" % SHOP_NAMES[shop]
	if spot.distance_to(Hood.KIOSK) < 5.0:
		return "קיוסק הקזינו"
	if Hood.CENTRE.merge(Hood.FORECOURT).grow(2.0).has_point(spot):
		return "המרכז המסחרי"
	# Every street by how far its kerb is, and then the one it meets here.
	var streets := [["רחוב ניר עם", _reach(spot, Hood.NIR_AM) - 4.2]]
	for street in Hood.STREETS:
		if not str(street[0]).is_empty():
			streets.append(["רחוב " + street[0], _reach(spot, street[1]) - street[2] * 0.5])
	var alleys := ["כרמל", "כנען", "גלבוע"]
	for i in alleys.size():
		streets.append(["סמטת " + alleys[i], _reach(spot, Hood.PATHS[i]) - 1.0])
	streets.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var first: Array = streets[0]
	if first[1] > 70.0:
		return SOMEWHERE
	var name: String = first[0] if first[1] < 6.0 else "ליד " + first[0]
	if streets[1][1] < 14.0:
		name += ", ליד פינת " + str(streets[1][0]).trim_prefix("רחוב ")
	return name


static func _reach(p: Vector2, line: Array) -> float:
	var least := INF
	for k in line.size() - 1:
		least = minf(least, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
	return least
