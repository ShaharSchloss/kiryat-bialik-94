extends RefCounted
## The Sabinia shopping centre as it may have looked in the first half of the
## 1990s: the plaza, the long building with its row of tall fins and the
## colonnade under it, the concrete stairs, the parking along Keren HaYesod, and
## the two towers, the back building and the south building from outside.
##
## Building footprints and street lines were read from OpenStreetMap,
## (c) OpenStreetMap contributors, available under the Open Database Licence:
## https://www.openstreetmap.org/copyright
## It is today's map: which of the houses around stood in 1994 was not checked.
## Heights, openings and details are ESTIMATES, and the design is our own.
## No dated picture from the 1990s was found. The shops are invented, but for
## those in REMEMBERED, which stand where somebody who was there placed them.
##
## Everything here is laid out in the centre's own frame: x runs along Keren
## HaYesod to the north, z away from the street to the east, and 0,0 is the
## middle of the long building. FRAME carries that to where it truly lies from
## the school, some 2.6 km away, so the world map needs no special case.

## The colour of the fins. Unknown for 1994: plain light concrete until somebody
## remembers. This is the only place to change it.
const FINS := Color(0.84, 0.82, 0.77)
## The rough render of the walls between them.
const WALLS := Color(0.82, 0.73, 0.61)

const YAW := -1.24883
const FRAME := Transform3D(Basis(Vector3.UP, YAW), Vector3(819.9, 0.0, 2506.3))
## Where somebody carried here lands, and the same for a vehicle.
const ARRIVE := FRAME * Vector3(43.0, 0.2, -18.0)
const ARRIVE_YAW := YAW + 2.62
const ROAD := FRAME * Vector3(-60.0, 0.1, -27.0)
const ROAD_YAW := YAW - PI * 0.5
## What can be walked in, x and z.
const GROUND := Rect2(-83.0, -37.5, 168.0, 98.0)

# The buildings, x and z, from the map.
const LONG := Rect2(-27.7, -12.8, 55.5, 25.6)
const NORTH := Rect2(48.8, -8.0, 17.6, 38.3)
const BACK := Rect2(11.2, 37.3, 40.9, 13.6)
const SOUTH := Rect2(-71.0, 3.9, 36.1, 52.4)
const SOUTH_TOWER := Rect2(-65.0, 30.5, 23.0, 21.9)
## Two floors behind the long building, with shops on both sides of the way
## between them, and stairs outside in two halves at the south end: up to the
## east, and back up to the west. Remembered, and not on the map of today; the
## exact place and the sizes are a guess.
const ROW := Rect2(-26.0, 22.0, 30.0, 9.0)
const ROW_FLOOR := 3.4
const REAR_PARKING := Rect2(-27.8, 16.0, 35.2, 41.0)
## The way through the long building, two bays wide. That it went right through
## to the back is a guess.
const PASSAGE := Vector2(4.02, 11.94)

const BAYS := 14
const CANOPY_UNDER := 2.85
const CANOPY_TOP := 3.7
const UPPER_FROM := 4.1
const UPPER_TO := 10.5
const ARCADE_WALL := -9.0
const TERRACE := 3.7
const GALLERY := 7.2

const STREET_Z := -29.0
const KERB_Z := -25.0
const SHKEDIM_X := 78.0
const ARAZIM_Z := 55.6

## The streets as far as they are seen: [name, from, to, width].
const STREETS := [["קרן היסוד", Vector2(-190, -29), Vector2(190, -29), 8.0],
	["השקדים", Vector2(78, -29), Vector2(78, 190), 6.4],
	["הארזים", Vector2(-20, 55.6), Vector2(78, 55.6), 5.6]]

## Around the centre: [x, z, length, depth, turn, floors]. Floors are a guess.
const AROUND := [
	[-19.3, -52.9, 50.3, 21.8, 0.03, 3], [22.3, -50.7, 18.6, 14.7, 0.03, 3], [62.8, -50.2, 16.0, 10.9, 1.53, 3],
	[79.9, -50.3, 12.2, 14.9, -0.04, 3], [98.8, -57.3, 24.8, 18.8, 1.53, 4], [123.8, -55.3, 18.9, 25.8, -0.04, 4],
	[148.8, -57.7, 26.8, 18.4, 1.53, 4], [-82.2, -58.5, 18.7, 11.6, -1.55, 3], [-119.9, -54.7, 30.7, 12.3, 0.03, 3],
	[-106.9, -74.4, 21.9, 21.3, -1.54, 4], [69.9, -77.5, 23.4, 23.0, -0.04, 4], [22.8, -77.7, 20.7, 21.0, -1.55, 4],
	[-15.6, -92.2, 23.1, 20.7, -1.56, 4], [100.6, 1.0, 17.6, 26.7, -0.04, 3], [120.1, -3.4, 19.3, 12.7, 1.53, 3],
	[137.8, -4.0, 12.2, 15.9, -0.04, 3], [155.2, -4.2, 17.8, 13.7, 1.53, 3], [105.1, 33.0, 21.5, 21.3, -0.04, 4],
	[139.0, 31.5, 22.6, 21.2, 1.53, 4], [56.9, 78.0, 22.2, 21.9, -0.06, 8], [60.3, 132.3, 23.5, 23.0, 1.51, 8],
	[22.7, 101.6, 29.3, 27.2, -0.06, 4], [-36.8, 102.8, 66.4, 47.0, 0.57, 2], [105.2, 95.1, 20.1, 19.9, 1.54, 8],
	[147.6, 75.9, 22.0, 21.6, 1.54, 8], [-146.0, 33.0, 37.4, 14.7, -1.55, 3], [-154.2, -4.8, 37.3, 14.5, 0.02, 3],
	[-137.8, 90.6, 38.2, 42.3, -1.55, 2],
]

## Where people stroll, and which spots are joined, x and z.
const WALK := {"south": Vector2(-60, -15.4), "corner": Vector2(-31, -15.4), "arcade_s": Vector2(-31, -10.7),
	"passage": Vector2(8, -10.7), "arcade_n": Vector2(33, -10.7), "plaza_w": Vector2(39.5, -5),
	"plaza": Vector2(41, 12), "plaza_e": Vector2(41, 32), "back": Vector2(18, 33.6), "behind": Vector2(8, 24),
	"tower": Vector2(45, -11), "north": Vector2(70, -11), "south_shop": Vector2(-31, 1), "alley": Vector2(-31, 14)}
const JOINED := [["south", "corner"], ["corner", "arcade_s"], ["arcade_s", "passage"], ["passage", "arcade_n"],
	["arcade_n", "plaza_w"], ["plaza_w", "plaza"], ["plaza", "plaza_e"], ["plaza_e", "back"], ["back", "behind"],
	["behind", "passage"], ["plaza_w", "tower"], ["tower", "north"], ["arcade_s", "south_shop"], ["south_shop", "alley"]]

## The shops somebody remembered, with the colour of the board (a guess) and
## what stands in the window.
const REMEMBERED := {"עולם הספורט": ["club_red", "balls"], "סמי בורקס": ["club_yellow", "trays"],
	"פישר": ["club_blue", "clothes"]}
## The rest are invented, until somebody remembers what was where.
const ARCADE_SHOPS := ["מכבסה", "צעצועים", "ספרים ועיתונים", "כלי בית", "בדים", "חשמל", "פרחים", "מאפייה",
	"", "", "אופטיקה", "גלידה", "צילום", "קפה"]
const PLAZA_SHOPS := ["מספרה", "סנדלרייה", "ירקות ופירות", ""]
const TOWER_SHOPS := ["בנק", "מתנות", "תיווך", "נעליים", "מסגרות", "עולם הספורט"]
const LANE_SHOPS := ["תיקון נעליים", "", "הכול לתינוק", "ספרי לימוד", "", "מסגרות לתמונות", "רדיו וטייפ", ""]
const ROW_SHOPS := ["חייט", "שטיחים", "", "פינת החיות", "מנעולן", "", "תיקון אופניים"]
const BACK_SHOPS := ["מכולת", "תפירה", "תיקוני טלוויזיה", "קונדיטוריה", "", "חומרי ניקוי", "אביזרי רכב", ""]

const Geo := preload("res://scripts/geo.gd")

var w: Node3D
var _hood: RefCounted
var _rng := RandomNumberGenerator.new()
## The materials that take this place's own ground shading.
var surfaces: Array[ShaderMaterial] = []


func _init(builder: Node3D, hood: RefCounted) -> void:
	w = builder
	_hood = hood
	_rng.seed = 1974


# ---------------------------------------------------------------- where things are

static func local(at: Vector3) -> Vector3:
	return FRAME.affine_inverse() * at


static func flat(spot: Vector2) -> Vector2:
	var at := FRAME * Vector3(spot.x, 0.0, spot.y)
	return Vector2(at.x, at.z)


## True around the centre, in game metres.
static func near(at: Vector3) -> bool:
	return Vector2(at.x - FRAME.origin.x, at.z - FRAME.origin.z).length_squared() < 400.0 * 400.0


## What a spot here is called.
static func place(at: Vector3) -> String:
	var here := local(at)
	var spot := Vector2(here.x, here.z)
	if here.y > 2.5 and spot.x > 27.0:
		return "המדרגות במרכז סביניה"
	if spot.y < KERB_Z:
		return "רחוב קרן היסוד, ליד מרכז סביניה"
	if spot.y < -15.0:
		return "החניה של מרכז סביניה"
	if spot.x > 72.0:
		return "רחוב השקדים, ליד מרכז סביניה"
	if spot.x > PASSAGE.x and spot.x < PASSAGE.y and absf(spot.y) < 12.8:
		return "המעבר במרכז סביניה"
	if spot.y < ARCADE_WALL and spot.x < 31.0 and spot.x > -31.0:
		return "שדרת העמודים במרכז סביניה"
	if spot.y > 52.6 and spot.x > -20.0:
		return "רחוב הארזים, ליד מרכז סביניה"
	if ROW.grow_individual(4.5, 2.5, 1.0, 1.0).has_point(spot):
		return "הבניין בחניה האחורית של מרכז סביניה"
	if REAR_PARKING.grow(4.0).has_point(spot) and spot.x < 8.0:
		return "החניה האחורית של מרכז סביניה"
	if spot.x > 27.0 and spot.x < 49.0:
		return "הרחבה של מרכז סביניה"
	return "מרכז סביניה"


## The lane of Keren HaYesod by `from`, for putting a stuck car back.
static func lane(from: Vector3) -> Dictionary:
	var here := local(from)
	return {"at": FRAME * Vector3(clampf(here.x, -76.0, 70.0), 0.1, -27.0), "yaw": ROAD_YAW}


# ---------------------------------------------------------------- building

func build() -> void:
	# Chance of its own, so that nothing built later round the school changes.
	var chance: int = w._rng.state
	w._rng.seed = 1974
	_materials()
	w._zone = "sab|"
	_ground()
	_long_building()
	_stairs()
	_tower(NORTH, 7.4, 12)
	_north_base()
	_back_building()
	_rear_row()
	_south_building()
	_plaza()
	_parking()
	_street()
	_around()
	_map_data()
	w._zone = ""
	w._rng.state = chance


## This place has materials of its own: the ground shading of the school's
## surfaces is painted for another stretch of ground.
func _surface(name: String, file: String, tile: float, tint: Color, rough := 0.95, grime := 0.8) -> void:
	w._mats[name] = w._image(file, tile, rough, tint, grime)
	w._mats[name].set_shader_parameter("axis", Vector2(FRAME.basis.x.x, FRAME.basis.x.z))
	w._surfaces.erase(w._mats[name])
	surfaces.append(w._mats[name])


func _materials() -> void:
	_surface("s_fin", "wall_white", 3.0, FINS, 0.95, 0.7)
	_surface("s_wall", "wall_white", 1.6, WALLS, 1.0, 1.0)
	_surface("s_concrete", "concrete", 2.4, Color(1.22, 1.19, 1.13), 0.95, 0.6)
	_surface("s_white", "wall_white", 5.0, Color(0.84, 0.83, 0.80))
	_surface("s_yellow", "wall_white", 5.0, Color(0.84, 0.76, 0.58))
	_surface("s_asphalt", "asphalt", 6.0, Color(1.0, 1.0, 1.02), 0.9)
	_surface("s_pavers", "sidewalk", 2.0, Color(0.98, 0.96, 0.94))
	_surface("s_plaza", "herringbone", 3.2, Color(1.12, 1.06, 0.96), 0.95, 0.9)
	_surface("s_soil", "dry_ground", 8.0, Color(1.0, 0.96, 0.88), 1.0, 1.0)
	_surface("s_lawn", "turf", 3.4, Color(0.80, 0.86, 0.60), 1.0)
	w._mats["s_pink"] = w._flat(Color(0.62, 0.53, 0.48), 0.95)
	w._mats["s_pastry"] = w._flat(Color(0.78, 0.52, 0.20), 0.9)
	w._mats["s_dark"] = w._flat(Color(0.10, 0.10, 0.11), 0.9)
	w._mats["s_shade"] = w._flat(Color(0.30, 0.29, 0.27), 0.95)
	w._mats["s_shutter"] = w._flat(Color(0.62, 0.63, 0.62), 0.7, 0.3)


func _fine() -> void:
	w._zone = "sabfine|"


func _solid_again() -> void:
	w._zone = "sab|"


func _block(size: Vector3, at: Vector3, layer := 1) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	w._solid(shape, Transform3D(Basis(), at), layer)


func _ground() -> void:
	w._span(-420, 420, -1.0, 0.0, -420, 420, "s_soil")
	_block(Vector3(260, 1.0, 180), Vector3(0, -0.5, 10))
	# Paving round the buildings; the plaza in larger, warmer slabs.
	w._span(-74.0, 72.0, 0.0, 0.03, -15.6, 52.2, "s_pavers")
	w._span(27.8, 48.8, 0.03, 0.045, -13.2, 37.3, "s_plaza")
	for i in 7:
		w._span(27.8, 48.8, 0.045, 0.05, -13.0 + i * 8.0, -12.7 + i * 8.0, "s_concrete")
	for x in [33.9, 41.2]:
		w._span(x, x + 0.3, 0.045, 0.052, -13.0, 37.3, "s_concrete")


## Shop fronts in a row along x: `out` is which way they look, -1 or 1 in z.
func _fronts_x(x0: float, x1: float, z: float, out: float, names: Array, seed_at := 0) -> void:
	var wide := (x1 - x0) / names.size()
	for i in names.size():
		_front(Vector3(x0 + (i + 0.5) * wide, 0, z), 0.0 if out > 0 else PI, wide, names[i], i + seed_at)


## The same along z, looking to `out` in x.
func _fronts_z(z0: float, z1: float, x: float, out: float, names: Array, seed_at := 0) -> void:
	var wide := (z1 - z0) / names.size()
	for i in names.size():
		_front(Vector3(x, 0, z0 + (i + 0.5) * wide), PI * 0.5 * out, wide, names[i], i + seed_at)


## One shop from outside: a window, a door and a board. Without a name its
## shutter is down.
func _front(at: Vector3, yaw: float, wide: float, name: String, index: int) -> void:
	_fine()
	var basis := Basis(Vector3.UP, yaw)
	var box := func(size: Vector3, off: Vector3, mat: String) -> void:
		w._b(size, at + basis * off, mat, 0, yaw)
	var half := wide * 0.5 - 0.18
	if name.is_empty():
		box.call(Vector3(half * 2.0, 2.3, 0.06), Vector3(0, 1.15, 0.04), "s_shutter")
		for k in 9:
			box.call(Vector3(half * 2.0, 0.03, 0.03), Vector3(0, 0.2 + k * 0.25, 0.08), "s_shade")
		_solid_again()
		return
	var door := half - 0.5 if index % 2 == 0 else -half + 0.5
	var pane := -0.5 if index % 2 == 0 else 0.5
	box.call(Vector3(half * 2.0, 2.2, 0.05), Vector3(0, 1.2, 0.03), "glass")
	box.call(Vector3(half * 2.0 - 1.0, 0.45, 0.10), Vector3(pane, 0.24, 0.05), ["teal", "s_concrete", "wood", "frame"][index % 4])
	for x in [-half, half, door - signf(door) * 0.48]:
		box.call(Vector3(0.07, 2.3, 0.1), Vector3(x, 1.15, 0.06), "frame")
	box.call(Vector3(half * 2.0, 0.07, 0.1), Vector3(0, 2.28, 0.06), "frame")
	box.call(Vector3(0.05, 0.3, 0.06), Vector3(door - signf(door) * 0.32, 1.1, 0.1), "car_chrome")
	# Something in the window.
	var known: Array = REMEMBERED.get(name, ["", ""])
	_window_goods(known[1], box, at, basis, pane, half)
	var goods := ["club_red", "club_yellow", "frame", "club_blue", "club_green", "flower", "awning", "terracotta"]
	for k in 5 if known[1] == "" else 0:
		var x := pane - (half - 0.5) + 0.3 + k * (half * 2.0 - 1.6) / 4.0
		var tall := 0.25 + 0.12 * ((k * 3 + index) % 4)
		box.call(Vector3(0.32, tall, 0.03), Vector3(x, 0.55 + tall * 0.5, 0.065), goods[(k * 3 + index * 5) % goods.size()])
	var boards := ["sign_dark", "awning", "club_red", "club_green", "frame"]
	var board: String = known[0] if known[0] != "" else boards[(index * 3) % boards.size()]
	box.call(Vector3(half * 2.0 - 0.1, 0.48, 0.09), Vector3(0, 2.58, 0.10), board)
	w._label(name, at + basis * Vector3(0, 2.58, 0.16), yaw, 0.32, Color(0.12, 0.12, 0.2) if board in ["frame", "club_yellow"] else Color(1, 0.97, 0.88))
	_solid_again()


## The windows of the remembered shops: balls, trays of pastry or clothes.
func _window_goods(kind: String, box: Callable, at: Vector3, basis: Basis, pane: float, half: float) -> void:
	var wide := half * 2.0 - 1.3
	var left := pane - wide * 0.5
	match kind:
		"balls":
			var ball := SphereMesh.new()
			ball.radius = 0.13
			ball.height = 0.26
			ball.radial_segments = 10
			ball.rings = 5
			for row in 2:
				box.call(Vector3(wide, 0.04, 0.12), Vector3(pane, 0.62 + row * 0.62, 0.1), "frame")
				for k in 6:
					var mat: String = ["terracotta", "frame", "club_yellow", "club_blue"][(k + row * 2) % 4]
					w._add_mesh(Geo.plain(ball), Transform3D(Basis(), at + basis * Vector3(left + (k + 0.5) * wide / 6.0, 0.77 + row * 0.62, 0.12)), mat)
			for k in 3:  # shirts with a number, no club's
				_shirt(box, left + (k + 0.5) * wide / 3.0, 1.98, ["club_green", "club_red", "club_blue"][k])
				box.call(Vector3(0.07, 0.17, 0.02), Vector3(left + (k + 0.5) * wide / 3.0, 1.96, 0.10), "frame")
		"trays":
			for row in 3:
				box.call(Vector3(wide, 0.05, 0.16), Vector3(pane, 0.66 + row * 0.42, 0.11), "car_chrome")
				for k in 9:
					box.call(Vector3(0.17, 0.09, 0.13), Vector3(left + (k + 0.5) * wide / 9.0, 0.73 + row * 0.42, 0.12),
						"terracotta" if (k + row) % 3 == 0 else "s_pastry")
		"clothes":
			box.call(Vector3(wide, 0.03, 0.03), Vector3(pane, 2.05, 0.08), "car_chrome")
			var cloth := ["frame", "awning", "club_red", "s_pink", "club_green", "sign_dark"]
			for k in 5:
				var x := left + (k + 0.5) * wide / 5.0
				_shirt(box, x, 1.78, cloth[k])
				for side in [-0.07, 0.07]:  # trousers or a skirt under it
					box.call(Vector3(0.12 if k % 2 == 0 else 0.15, 0.62 if k % 2 == 0 else 0.4, 0.03),
						Vector3(x + side, 1.2 if k % 2 == 0 else 1.31, 0.07), cloth[(k + 3) % cloth.size()])


func _shirt(box: Callable, x: float, y: float, mat: String) -> void:
	box.call(Vector3(0.28, 0.42, 0.04), Vector3(x, y, 0.08), mat)
	for side in [-0.19, 0.19]:
		box.call(Vector3(0.11, 0.17, 0.04), Vector3(x + side, y + 0.12, 0.08), mat)


## A canopy slab with a deep concrete edge.
func _canopy(x0: float, x1: float, z0: float, z1: float) -> void:
	w._span(x0, x1, CANOPY_UNDER, CANOPY_TOP, z0, z1, "s_concrete", 1)


func _long_building() -> void:
	var x0 := LONG.position.x
	var x1 := LONG.end.x
	var z0 := LONG.position.y
	var z1 := LONG.end.y
	var bay := (x1 - x0) / BAYS
	# The shops' floor: two blocks with the passage between them.
	for part in [[x0, PASSAGE.x], [PASSAGE.y, x1]]:
		w._span(part[0], part[1], 0, UPPER_FROM, ARCADE_WALL, z1, "s_wall", 1)
	w._span(PASSAGE.x, PASSAGE.y, 0.03, 0.045, z0, z1, "s_plaza")
	# Above it one long closed volume, standing a little proud of the canopy.
	w._span(x0, x1, UPPER_FROM, UPPER_TO, z0 + 0.3, z1, "s_wall", 1)
	w._span(x0 + 0.3, x1 - 0.3, UPPER_TO, UPPER_TO + 0.25, z0 + 0.6, z1 - 0.3, "s_concrete")
	# The dark slot under it, and the canopy between the fins.
	w._span(x0, PASSAGE.x, CANOPY_TOP, UPPER_FROM, z0 + 1.2, ARCADE_WALL, "s_dark")
	w._span(PASSAGE.y, x1, CANOPY_TOP, UPPER_FROM, z0 + 1.2, ARCADE_WALL, "s_dark")
	_canopy(x0 - 2.2, PASSAGE.x - 0.2, z0 - 1.6, ARCADE_WALL)
	_canopy(PASSAGE.y + 0.2, x1 + 2.6, z0 - 1.6, ARCADE_WALL)
	for i in BAYS + 1:
		if i == 9:  # over the passage
			continue
		var x := x0 + i * bay
		w._span(x - 0.21, x + 0.21, 0, 11.15, z0 - 0.75, z0 + 0.55, "s_fin", 1)
		w._shadow(x, z0 - 0.1, 1.3, 2.2, 0.06)
	_fronts_x(x0, PASSAGE.x, ARCADE_WALL, -1.0, ARCADE_SHOPS.slice(0, 8))
	_fronts_x(PASSAGE.y, x1, ARCADE_WALL, -1.0, ARCADE_SHOPS.slice(10), 9)
	# The end that looks on the plaza: the canopy goes round the corner.
	_canopy(x1, x1 + 2.6, ARCADE_WALL, 8.2)
	_fronts_z(ARCADE_WALL, 7.8, x1, 1.0, PLAZA_SHOPS, 3)
	# And the south end, facing the small square.
	_canopy(x0 - 2.2, x0, ARCADE_WALL, 10.0)
	_fronts_z(ARCADE_WALL, 9.0, x0, -1.0, ["סמי בורקס", "", "פישר", "מוכר הגרעינים"], 5)
	_fine()
	# Posts under the two side canopies, and a door on the terrace.
	for z in [-6.0, 0.0, 5.6]:
		w._cyl(0.11, CANOPY_UNDER, Vector3(x1 + 2.3, CANOPY_UNDER * 0.5, z), "s_fin", w.FENCE_LAYER)
		w._cyl(0.11, CANOPY_UNDER, Vector3(x0 - 1.9, CANOPY_UNDER * 0.5, z), "s_fin", w.FENCE_LAYER)
	w._b(Vector3(0.08, 2.1, 1.1), Vector3(x1 + 0.03, TERRACE + 1.05, 11.4), "int_door")
	w._b(Vector3(0.05, 2.2, 1.3), Vector3(x1 + 0.02, TERRACE + 1.08, 11.4), "frame")
	# Small high windows at the ends only: the long front was closed.
	for z in [-7.0, -2.0, 3.0]:
		_window(Vector3(x1, 8.4, z), PI * 0.5, 1.6, 0.8)
		_window(Vector3(x0, 9.2, z), -PI * 0.5, 1.6, 0.6)
	# The back, along the lane: shops under a ledge, then service doors.
	_solid_again()
	_fronts_x(x0 + 0.3, PASSAGE.x - 0.3, z1, 1.0, LANE_SHOPS, 4)
	w._span(x0, PASSAGE.x, 2.95, 3.25, z1, z1 + 1.5, "s_concrete", 1)
	_fine()
	for i in BAYS:
		var x := x0 + (i + 0.5) * bay
		if x > PASSAGE.x and x < PASSAGE.y:
			continue
		if x < PASSAGE.x:
			pass
		elif i % 3 == 0:
			w._b(Vector3(1.2, 2.1, 0.07), Vector3(x, 1.05, z1 + 0.04), "s_shutter")
		elif i % 3 == 1:
			w._b(Vector3(0.9, 0.9, 0.5), Vector3(x, 0.45, z1 + 0.3), "wood", w.FENCE_LAYER)
		_window(Vector3(x, 7.4, z1), 0.0, 1.9, 1.1)
		if i % 4 == 2 and x > PASSAGE.y:
			w._cyl(0.06, UPPER_TO, Vector3(x + 1.6, UPPER_TO * 0.5, z1 + 0.09), "s_shade")
	# On the roof: tanks, vents and masts.
	for i in 5:
		w._b(Vector3(1.8, 1.0, 1.2), Vector3(x0 + 6.0 + i * 10.4, UPPER_TO + 0.75, 5.0 - (i % 2) * 6.0), "s_white")
	for x in [-9.0, 17.0]:
		w._cyl(0.05, 7.0, Vector3(x, UPPER_TO + 3.5, 2.0), "cable")
	# Lamps under the canopy, and the boxes over the passage.
	for i in BAYS:
		if i < 8 or i > 9:
			w._b(Vector3(1.2, 0.06, 0.18), Vector3(x0 + (i + 0.5) * bay, CANOPY_UNDER - 0.03, -10.9), "frame")
	for x in [PASSAGE.x + 2.0, PASSAGE.y - 2.0]:
		for z in [-7.0, 0.0, 7.0]:
			w._b(Vector3(0.18, 0.06, 1.2), Vector3(x, UPPER_FROM - 0.03, z), "frame")
	_solid_again()


## A framed window lying on a wall; `at` is on the wall's face.
func _window(at: Vector3, yaw: float, wide: float, tall: float, under := "") -> void:
	var basis := Basis(Vector3.UP, yaw)
	var right := basis * Vector3(wide, 0, 0)
	var out := basis * Vector3(0, 0, 1)
	var up := Vector3(0, tall, 0)
	if not under.is_empty():  # the strip of the wall it sits in
		w._card(under, at + out * 0.05, right * 1.45, up * 1.45, out)
	w._card("frame", at + out * 0.09, right + right.normalized() * 0.14, up + Vector3(0, 0.14, 0), out)
	for side in [-0.25, 0.25]:
		w._card("glass", at + out * 0.13 + right * side, right * 0.47, up, out)


# ---------------------------------------------------------------- the stairs

## Two straight flights, one right above the other, in heavy concrete, and the
## tall blank slab behind them: from the plaza to the terrace over the canopy,
## and from the terrace to the gallery.
func _stairs() -> void:
	var foot := 30.2
	var head := 36.4
	var z0 := 8.6
	var z1 := 10.6
	_flight(foot, head, z0, z1, 0.0, TERRACE)
	_flight(foot, head, z0, z1, TERRACE, GALLERY)
	# The terrace: behind the flights, back to their foot and to the long building.
	w._span(27.8, head + 2.2, TERRACE - 0.3, TERRACE, z1, 13.4, "s_concrete", 1)
	w._span(head, head + 2.2, TERRACE - 0.3, TERRACE, z0 - 0.25, z1, "s_concrete", 1)
	w._span(27.8, foot, TERRACE - 0.3, TERRACE, z0 - 0.25, z1, "s_concrete", 1)
	# The gallery, along the slab.
	w._span(head, head + 2.2, GALLERY - 0.3, GALLERY, z0 - 0.25, 13.4, "s_concrete", 1)
	w._span(31.2, head, GALLERY - 0.3, GALLERY, z1 + 0.05, 13.4, "s_concrete", 1)
	# Parapets. The canopy beside the terrace is a roof, not a place to stand.
	_parapet(Vector2(27.8, z0 - 0.35), Vector2(foot, z0 - 0.35), TERRACE)
	for level in [TERRACE, GALLERY]:
		_parapet(Vector2(head, z0 - 0.35), Vector2(head + 2.3, z0 - 0.35), level)
		_parapet(Vector2(head + 2.3, z0 - 0.35), Vector2(head + 2.3, 13.4), level)
	_parapet(Vector2(31.2, 11.0), Vector2(31.2, 13.4), GALLERY)
	_parapet(Vector2(31.2, z1 + 0.12), Vector2(head, z1 + 0.12), GALLERY)
	# Between the first flight's opening and the terrace beside it.
	_parapet(Vector2(foot + 0.1, z1 + 0.12), Vector2(head, z1 + 0.12), TERRACE)
	# The slab, and the closed block behind it.
	w._span(27.8, 39.2, 0, 11.6, 13.4, 14.0, "s_white", 1)
	w._span(28.4, 37.0, 0, 10.2, 14.0, 18.6, "s_wall", 1)
	w._span(28.2, 37.2, 10.2, 10.45, 13.9, 18.8, "s_concrete")
	# What carries it.
	w._span(head + 1.7, head + 2.1, 0, GALLERY - 0.3, z0 - 0.1, z0 + 0.3, "s_concrete", 1)
	w._span(head + 1.7, head + 2.1, 0, GALLERY - 0.3, 12.9, 13.4, "s_concrete", 1)
	_fine()
	for level in [TERRACE, GALLERY]:
		w._b(Vector3(1.0, 2.1, 0.08), Vector3(33.0, level + 1.05, 13.36), "int_door")
		w._b(Vector3(1.2, 2.2, 0.05), Vector3(33.0, level + 1.09, 13.37), "frame")
	for x in [30.0, 33.0, 36.0]:
		_window(Vector3(x, 7.6, 18.6), 0.0, 1.4, 1.0)
	_solid_again()
	w._shadow(33.0, 10.5, 9.0, 5.5, 0.06)


func _flight(x0: float, x1: float, z0: float, z1: float, base: float, top: float) -> void:
	var steps := 21
	var rise := (top - base) / steps
	var tread := (x1 - x0) / steps
	for i in steps:
		var y := base + (i + 1) * rise
		w._span(x0 + i * tread, x0 + (i + 1) * tread + 0.02, maxf(y - rise - 0.22, base if base == 0.0 else 0.0), y, z0, z1, "s_concrete")
	var run := Vector2(x1 - x0, top - base)
	var tilt := Basis(Vector3.BACK, atan2(run.y, run.x))
	var middle := Vector3((x0 + x1) * 0.5, (base + top) * 0.5, (z0 + z1) * 0.5)
	var ramp := BoxShape3D.new()
	ramp.size = Vector3(run.length(), 0.3, z1 - z0)
	w._solid(ramp, Transform3D(tilt, middle - tilt.y * 0.15), 1)
	# Solid concrete parapets, deeper than the steps, are what one sees from afar.
	for z in [z0 - 0.1, z1 + 0.1]:
		var size := Vector3(run.length() + 0.1, 1.35, 0.2)
		var at := Vector3(middle.x, middle.y + 0.42, z)
		w._add_mesh_box(size, tilt, at, "s_fin")
		var side := BoxShape3D.new()
		side.size = Vector3(run.length(), 1.35, 0.2)
		w._solid(side, Transform3D(tilt, at), w.FENCE_LAYER)


func _parapet(a: Vector2, b: Vector2, level: float) -> void:
	var size := Vector3(absf(b.x - a.x) + 0.2, 1.05, absf(b.y - a.y) + 0.2)
	w._b(size, Vector3((a.x + b.x) * 0.5, level + 0.4, (a.y + b.y) * 0.5), "s_fin", w.FENCE_LAYER)


# ---------------------------------------------------------------- the towers

## A block of flats in unpainted light panels: rows of windows in pinkish
## strips, and on both narrow ends a deep column of balconies.
func _tower(foot: Rect2, base: float, floors: int) -> void:
	var storey := 2.9
	var top := base + floors * storey
	var x0 := foot.position.x
	var x1 := foot.end.x
	var z0 := foot.position.y
	var z1 := foot.end.y
	var mid := (x0 + x1) * 0.5
	var deep := 1.6
	var gap := 2.4
	w._span(x0, x1, base, top, z0 + deep, z1 - deep, "s_white", 1)
	for x in [[x0, mid - gap], [mid + gap, x1]]:
		w._span(x[0], x[1], base, top, z0, z0 + deep, "s_white")
		w._span(x[0], x[1], base, top, z1 - deep, z1, "s_white")
	# The edge of the roof, the lift room and the tanks.
	w._span(x0 - 0.1, x1 + 0.1, top, top + 0.9, z0 - 0.1, z0 + 0.2, "s_concrete")
	w._span(x0 - 0.1, x1 + 0.1, top, top + 0.9, z1 - 0.2, z1 + 0.1, "s_concrete")
	w._span(x0 - 0.1, x0 + 0.2, top, top + 0.9, z0, z1, "s_concrete")
	w._span(x1 - 0.2, x1 + 0.1, top, top + 0.9, z0, z1, "s_concrete")
	w._span(mid - 3.0, mid + 3.0, top, top + 3.0, (z0 + z1) * 0.5 - 3.5, (z0 + z1) * 0.5 + 3.5, "s_white")
	_fine()
	for i in 6:
		w._b(Vector3(1.0, 1.2, 1.0), Vector3(mid - 5.0 + (i % 2) * 10.0, top + 0.8, z0 + 5.0 + i * (z1 - z0 - 10.0) / 5.0), "frame")
	var along := int((z1 - z0) / 3.4)
	for floor_at in floors:
		var y := base + floor_at * storey
		# The joint between two rows of panels.
		w._span(x0 - 0.05, x1 + 0.05, y - 0.12, y + 0.10, z0 + deep, z1 - deep, "s_concrete")
		for i in along:
			var z := z0 + (i + 0.5) * (z1 - z0) / along
			for side in [[x0, -PI * 0.5], [x1, PI * 0.5]]:
				var small: bool = i % 4 == 2
				_window(Vector3(side[0], y + 1.6, z), side[1], 0.7 if small else 1.5, 0.7 if small else 1.15, "s_pink")
				if not small and _rng.randf() < 0.45:  # shutters some way down
					var down := _rng.randf_range(0.3, 1.0)
					var out := Vector3(signf(side[0] - mid), 0, 0)
					w._card("frame", Vector3(side[0], y + 2.17 - down * 0.5, z) + out * 0.16, Vector3(0, 0, -1.5 * out.x), Vector3(0, down, 0), out)
		for end in [[z0, -1.0, PI], [z1, 1.0, 0.0]]:
			var z: float = end[0]
			var out: float = end[1]
			for x in [(x0 + mid - gap) * 0.5, (x1 + mid + gap) * 0.5]:
				_window(Vector3(x, y + 1.6, z), end[2], 1.5, 1.15, "s_pink")
			# The balcony: a slab, a door in the dark behind, white bars.
			w._span(mid - gap, mid + gap, y - 0.12, y + 0.06, minf(z, z - out * deep), maxf(z, z - out * deep), "s_concrete")
			w._card("s_shade", Vector3(mid, y + storey * 0.5, z - out * (deep - 0.05)), Vector3(gap * 2.0 * out, 0, 0),
				Vector3(0, storey, 0), Vector3(0, 0, out))
			w._card("glass", Vector3(mid - 0.8, y + 1.15, z - out * (deep - 0.12)), Vector3(1.6 * out, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, out))
			w._b(Vector3(gap * 2.0, 0.07, 0.07), Vector3(mid, y + 1.08, z - out * 0.06), "frame")
			for k in 13:
				w._b(Vector3(0.16, 0.92, 0.04), Vector3(mid - gap + 0.18 + k * (gap * 2.0 - 0.36) / 12.0, y + 0.58, z - out * 0.06), "frame")
	_solid_again()


## Under the north tower: shops, a canopy round them, and an open floor.
func _north_base() -> void:
	var x0 := NORTH.position.x
	var x1 := NORTH.end.x
	var z0 := NORTH.position.y
	var z1 := NORTH.end.y
	w._span(x0, x1, 0, CANOPY_TOP, z0, z1, "s_wall", 1)
	w._span(x0 - 2.0, x1 + 1.2, CANOPY_UNDER, CANOPY_TOP, z0 - 2.0, z1 + 1.0, "s_concrete", 1)
	w._span(x0 + 3.0, x1 - 3.0, CANOPY_TOP, 7.4, z0 + 4.0, z1 - 4.0, "s_wall", 1)
	w._span(x0, x1, 7.1, 7.4, z0, z1, "s_concrete", 1)
	for i in 9:
		var z := z0 + 0.5 + i * (z1 - z0 - 1.0) / 8.0
		for x in [x0 + 0.5, x1 - 0.5]:
			w._span(x - 0.25, x + 0.25, CANOPY_TOP, 7.1, z - 0.4, z + 0.4, "s_concrete")
	_fronts_z(z0 + 0.5, z1 - 0.5, x0, -1.0, TOWER_SHOPS)
	_fronts_x(x0 + 0.5, x1 - 0.5, z0, -1.0, ["קופת חיסכון", "", "משקפיים"], 7)
	_fine()
	# The railing of the open floor.
	for x in [x0 - 1.9, x1 + 1.1]:
		w._span(x - 0.04, x + 0.04, CANOPY_TOP + 0.95, CANOPY_TOP + 1.03, z0 - 1.9, z1 + 0.9, "frame")
		for i in 60:
			w._b(Vector3(0.04, 0.95, 0.04), Vector3(x, CANOPY_TOP + 0.47, z0 - 1.9 + i * (z1 - z0 + 2.8) / 59.0), "frame")
	for i in 3:
		w._span(x0 + 3.1, x1 - 3.1, 4.6, 5.8, z0 + 3.94, z0 + 3.98, "glass")
	# The way in to the flats, on the side of HaShkedim.
	w._b(Vector3(0.1, 2.3, 2.2), Vector3(x1 + 0.03, 1.15, 11.0), "frame")
	w._b(Vector3(0.12, 2.15, 1.9), Vector3(x1 + 0.05, 1.1, 11.0), "glass")
	_solid_again()


# ---------------------------------------------------------------- behind and to the south

## Three floors at the back of the plaza: shops below, flats above.
func _back_building() -> void:
	var x0 := BACK.position.x
	var x1 := BACK.end.x
	var z0 := BACK.position.y
	var z1 := BACK.end.y
	w._span(x0, x1, 0, 10.2, z0, z1, "s_yellow", 1)
	w._span(x0 - 0.2, x1 + 0.2, 10.2, 10.6, z0 - 0.2, z1 + 0.2, "s_concrete")
	w._span(x0 - 0.3, x1 + 0.3, CANOPY_UNDER, 3.35, z0 - 2.4, z0, "s_concrete", 1)
	_fronts_x(x0 + 0.4, x1 - 0.4, z0, -1.0, BACK_SHOPS, 2)
	_fine()
	for i in 9:
		w._cyl(0.1, CANOPY_UNDER, Vector3(x0 + 0.3 + i * (x1 - x0 - 0.6) / 8.0, CANOPY_UNDER * 0.5, z0 - 2.1), "s_fin", w.FENCE_LAYER)
	for level in 2:
		var y := 5.4 + level * 3.1
		for i in 10:
			var x := x0 + (i + 0.5) * (x1 - x0) / 10.0
			if i % 3 == 1:  # a balcony, closed in or open
				w._b(Vector3(3.2, 0.14, 1.0), Vector3(x, y - 1.35, z0 - 0.5), "s_concrete")
				w._b(Vector3(3.2, 0.95, 0.08), Vector3(x, y - 0.85, z0 - 0.98), "s_white")
				if i % 2 == 0:
					w._b(Vector3(3.1, 1.3, 0.04), Vector3(x, y + 0.27, z0 - 0.96), "glass")
					for k in 5:
						w._b(Vector3(0.06, 1.3, 0.06), Vector3(x - 1.5 + k * 0.75, y + 0.27, z0 - 0.98), "frame")
				_window(Vector3(x, y + 0.05, z0), PI, 1.4, 1.9)
			else:
				_window(Vector3(x, y, z0), PI, 1.5, 1.15)
			_window(Vector3(x, y, z1), 0.0, 1.4 if i % 2 else 0.8, 1.0)
	for i in 6:
		w._b(Vector3(1.5, 0.9, 0.9), Vector3(x0 + 4.0 + i * 6.6, 11.1, 44.0), "frame")
	_solid_again()


## The row in the rear parking, in the manner of the long building opposite: a
## shops below, and an open gallery above that the stairs lead to.
func _rear_row() -> void:
	var x0 := ROW.position.x
	var x1 := ROW.end.x
	var z0 := ROW.position.y
	var z1 := ROW.end.y
	var top := ROW_FLOOR * 2.0 + 0.3
	var edge := z0 - 1.7
	w._span(x0, x1, 0, top, z0, z1, "s_wall", 1)
	w._span(x0 - 0.2, x1 + 0.2, top, top + 0.35, z0 - 1.9, z1 + 0.2, "s_concrete", 1)
	w._span(x0 - 2.0, x1 + 0.6, 0.0, 0.045, z0 - 2.6, z1 + 0.8, "s_pavers")
	_two_halves(x0, edge)
	w._span(x0, x1, ROW_FLOOR - 0.3, ROW_FLOOR, edge - 0.2, z0, "s_concrete", 1)
	_parapet(Vector2(x0 + 0.1, edge - 0.1), Vector2(x1 - 0.1, edge - 0.1), ROW_FLOOR)
	_parapet(Vector2(x1 - 0.1, edge - 0.1), Vector2(x1 - 0.1, z0), ROW_FLOOR)
	for i in 8:
		var x := x0 + 0.2 + i * (x1 - x0 - 0.4) / 7.0
		w._span(x - 0.14, x + 0.14, 0, ROW_FLOOR - 0.3, edge - 0.15, edge + 0.13, "s_fin", 1)
		w._span(x - 0.1, x + 0.1, ROW_FLOOR + 0.8, top, edge - 0.15, edge + 0.05, "s_fin", w.FENCE_LAYER)
	_fronts_x(x0 + 0.3, x1 - 0.3, z0, -1.0, ROW_SHOPS, 6)
	_fine()
	for i in 7:
		var x := x0 + 2.4 + i * 4.2
		w._b(Vector3(1.1, 2.2, 0.05), Vector3(x - 0.9, ROW_FLOOR + 1.1, z0 - 0.02), "frame")
		w._b(Vector3(0.95, 2.1, 0.08), Vector3(x - 0.9, ROW_FLOOR + 1.05, z0 - 0.03), "int_door")
		_window(Vector3(x + 0.7, ROW_FLOOR + 1.6, z0), PI, 1.3, 1.0)
	for i in 7:
		var x := x0 + 2.4 + i * 4.2
		_window(Vector3(x, ROW_FLOOR + 1.7, z1), 0.0, 1.6, 0.9)
		_window(Vector3(x, 1.9, z1), 0.0, 1.2, 0.7)
	for z in [z0 + 2.6, z0 + 6.4]:
		_window(Vector3(x0, ROW_FLOOR + 1.7, z), -PI * 0.5, 1.6, 0.9)
		_window(Vector3(x1, ROW_FLOOR + 1.7, z), PI * 0.5, 1.6, 0.9)
	for i in 3:
		w._b(Vector3(1.4, 0.8, 0.9), Vector3(x0 + 6.0 + i * 9.0, top + 0.75, z0 + 5.0), "frame")
	_solid_again()


## Half a floor up to the east, a landing, and half a floor back to the west,
## against the south wall of the row, whose gallery starts at the top.
func _two_halves(wall: float, edge: float) -> void:
	var half := ROW_FLOOR * 0.5
	var foot := edge + 1.3
	var turn := foot + 3.4
	var back := turn + 1.9
	var south := wall - 4.0
	var mid := wall - 2.05
	_half_flight(south, mid - 0.1, foot, turn, 0.0, half)
	w._span(south - 0.2, wall, 0.0, half, turn, back, "s_concrete", 1)
	_half_flight(mid + 0.1, wall, turn, foot, half, ROW_FLOOR)
	w._span(mid - 0.1, wall, ROW_FLOOR - 0.3, ROW_FLOOR, edge - 0.2, foot, "s_concrete", 1)
	w._span(mid - 0.05, mid + 0.25, 0, ROW_FLOOR - 0.3, edge - 0.15, edge + 0.13, "s_fin", 1)
	_parapet(Vector2(south - 0.1, back - 0.1), Vector2(wall - 0.1, back - 0.1), half)
	_parapet(Vector2(south - 0.1, turn), Vector2(south - 0.1, back - 0.1), half)
	_parapet(Vector2(mid, edge - 0.1), Vector2(wall, edge - 0.1), ROW_FLOOR)
	_parapet(Vector2(mid, edge - 0.1), Vector2(mid, foot), ROW_FLOOR)


## Steps along z from `z0` to `z1`, either way, with a solid parapet at the side
## of smaller x, and at the other side too when it starts from the ground.
func _half_flight(x0: float, x1: float, z0: float, z1: float, base: float, top: float) -> void:
	var steps := 10
	var rise := (top - base) / steps
	var tread := (z1 - z0) / steps
	for i in steps:
		var y := base + (i + 1) * rise
		var a := z0 + i * tread
		var b := a + tread * 1.02
		w._span(x0, x1, maxf(y - rise - 0.25, 0.0), y, minf(a, b), maxf(a, b), "s_concrete")
	var run := Vector2(absf(z1 - z0), top - base)
	var tilt := Basis(Vector3.RIGHT, -signf(z1 - z0) * atan2(run.y, run.x))
	var middle := Vector3((x0 + x1) * 0.5, (base + top) * 0.5, (z0 + z1) * 0.5)
	var ramp := BoxShape3D.new()
	ramp.size = Vector3(x1 - x0, 0.3, run.length())
	w._solid(ramp, Transform3D(tilt, middle - tilt.y * 0.15), 1)
	for x in [x0 - 0.1, x1 + 0.1] if base == 0.0 else [x0 - 0.1]:
		var size := Vector3(0.16, 1.3, run.length() + 0.1)
		var at := Vector3(x, middle.y + 0.42, middle.z)
		w._add_mesh_box(size, tilt, at, "s_fin")
		var side := BoxShape3D.new()
		side.size = size
		w._solid(side, Transform3D(tilt, at), w.FENCE_LAYER)


## The low south building, with the supermarket, and the tower standing on it.
func _south_building() -> void:
	var x0 := SOUTH.position.x
	var x1 := SOUTH.end.x
	var z0 := SOUTH.position.y
	var z1 := SOUTH.end.y
	w._span(x0, x1, 0, 9.4, z0, z1, "s_wall", 1)
	w._span(x0 - 0.15, x1 + 0.15, 9.4, 9.9, z0 - 0.15, z1 + 0.15, "s_concrete")
	_canopy(x0 - 0.4, x1 + 1.6, z0 - 2.4, z0)
	_canopy(x1, x1 + 1.6, z0, 26.0)
	w._span(SOUTH_TOWER.position.x + 1.0, SOUTH_TOWER.end.x - 1.0, 9.4, 11.0, SOUTH_TOWER.position.y + 1.0,
		SOUTH_TOWER.end.y - 1.0, "s_concrete")
	_tower(SOUTH_TOWER, 11.0, 11)
	_fine()
	# The supermarket: glass all along, tall round letters on the canopy.
	w._span(x0 + 2.0, x0 + 24.0, 0.45, 2.75, z0 - 0.06, z0 - 0.01, "glass")
	for i in 12:
		w._b(Vector3(0.09, 2.6, 0.12), Vector3(x0 + 2.0 + i * 2.0, 1.4, z0 - 0.08), "frame")
	w._span(x0 + 12.0, x0 + 15.0, 0, 2.6, z0 - 0.11, z0 - 0.07, "s_dark")
	w._label("סופרמרקט", Vector3(x0 + 9.0, 4.55, z0 - 2.0), PI, 1.5, Color(0.78, 0.13, 0.10))
	w._span(x0 + 5.0, x0 + 13.0, CANOPY_TOP, CANOPY_TOP + 0.12, z0 - 2.1, z0 - 1.9, "fence")
	# Dark diamonds set in the wall, and a band of windows above them.
	for i in 9:
		var at := Vector3(x0 + 2.6 + i * 3.9, 5.9, z0 - 0.02)
		w._add_mesh_box(Vector3(0.75, 0.75, 0.06), Basis(Vector3.BACK, PI * 0.25), at, "s_shade")
	for i in 8:
		_window(Vector3(x0 + 3.0 + i * 4.3, 7.9, z0), PI, 3.2, 1.0)
		_window(Vector3(x1, 7.9, z0 + 4.0 + i * 6.2), PI * 0.5, 2.4, 1.0)
	_solid_again()
	_fronts_x(x0 + 25.0, x1 - 0.4, z0, -1.0, ["דגים", "", "תבלינים"], 1)
	_fronts_z(z0 + 1.0, 25.0, x1, 1.0, ["רוקחות", "", "וידאו", "צבעים", ""], 4)
	# Trolleys by the wall, bicycles against the canopy's posts.
	_fine()
	for i in 5:
		w._b(Vector3(0.5, 0.45, 0.75), Vector3(x0 + 9.0 + i * 0.32, 0.75, z0 - 0.75), "fence")
		w._b(Vector3(0.42, 0.06, 0.7), Vector3(x0 + 9.0 + i * 0.32, 0.25, z0 - 0.75), "fence")
	_block(Vector3(2.2, 1.0, 0.8), Vector3(x0 + 9.7, 0.5, z0 - 0.75), w.FENCE_LAYER)
	for i in 6:
		w._cyl(0.12, CANOPY_UNDER, Vector3(x0 + 0.4 + i * 7.2, CANOPY_UNDER * 0.5, z0 - 2.1), "s_fin", w.FENCE_LAYER)
	_solid_again()


# ---------------------------------------------------------------- the plaza

## What stood in the middle is not known: raised beds, benches, lamps with round
## heads and trees younger than those of today.
func _plaza() -> void:
	for bed in [[34.4, -4.6, 4.6, 2.4], [45.2, 18.0, 2.4, 5.0], [36.6, 24.6, 4.6, 2.4], [45.4, 1.4, 2.2, 5.0]]:
		var at := Vector3(bed[0], 0, bed[1])
		w._b(Vector3(bed[2], 0.5, bed[3]), at + Vector3(0, 0.25, 0), "s_concrete", 1)
		w._b(Vector3(bed[2] - 0.4, 0.06, bed[3] - 0.4), at + Vector3(0, 0.5, 0), "s_soil")
		_fine()
		for i in 5:
			w._bush(at.x + _rng.randf_range(-0.4, 0.4) * bed[2], 0.7, at.z + _rng.randf_range(-0.4, 0.4) * bed[3], _rng.randf_range(0.5, 0.8))
		_solid_again()
	w._palm(34.4, -4.6, 4.2)
	w._palm(45.4, 1.4, 4.8)
	w._palm(45.2, 18.0, 4.4)
	w._broad_tree(36.6, 24.6, 1.8)
	w._broad_tree(31.0, 29.5, 1.7)
	# The square by the supermarket, with its big ficus.
	w._broad_tree(-47.0, -6.5, 3.4)
	w._span(-49.4, -44.6, 0.03, 0.4, -8.9, -4.1, "s_concrete")
	_block(Vector3(4.8, 0.4, 4.8), Vector3(-47.0, 0.2, -6.5), w.FENCE_LAYER)
	w._broad_tree(-69.0, -10.5, 1.8)
	w._palm(-35.5, -10.0, 4.6)
	_fine()
	for seat in [[38.2, 3.6, 0.4], [42.9, 5.6, PI * 0.5], [41.6, 27.6, 0.0], [-52.0, -1.8, PI], [-41.0, -11.5, 0.0]]:
		_bench(Vector3(seat[0], 0.04, seat[1]), seat[2])
	for spot in [[42.6, -2.6], [47.2, -10.6], [43.6, 9.0], [34.8, 21.0], [47.0, 33.5], [-38.0, -4.0], [-56.0, -12.0]]:
		_globe(spot[0], spot[1])
	for spot in [[37.0, -11.6], [43.8, 23.0], [-54.0, -4.2], [3.2, -14.9]]:
		w._bin(spot[0], spot[1])
	# A round pillar for notices.
	w._cyl(0.55, 2.4, Vector3(41.4, 1.2, 0.0), "s_concrete", 1, -1.0, 14)
	w._cyl(0.7, 0.14, Vector3(41.4, 2.45, 0.0), "teal", 0, -1.0, 14)
	var papers := ["frame", "club_yellow", "frame", "flower", "car_beige", "awning", "frame"]
	for i in 7:
		var turn := TAU * i / 7.0
		var out := Vector3(sin(turn), 0, cos(turn))
		w._b(Vector3(0.36, 0.52, 0.02), Vector3(41.4, 1.35 + 0.25 * (i % 2), 0.0) + out * 0.56, papers[i], 0, turn)
	_solid_again()


## Concrete legs and wooden slats.
func _bench(at: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	for x in [-0.95, 0.95]:
		w._b(Vector3(0.22, 0.42, 0.5), at + basis * Vector3(x, 0.21, 0), "s_concrete", 0, yaw)
	for k in 4:
		w._b(Vector3(2.4, 0.06, 0.11), at + basis * Vector3(0, 0.45, -0.2 + k * 0.135), "wood", 0, yaw)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 0.5, 0.55)
	w._solid(shape, Transform3D(basis, at + Vector3(0, 0.25, 0)), w.FENCE_LAYER)
	w._shadow(at.x, at.z, 2.8, 1.2, 0.06)


func _globe(x: float, z: float) -> void:
	w._cyl(0.06, 3.3, Vector3(x, 1.65, z), "s_shade", w.FENCE_LAYER, 0.045)
	w._ball(0.24, Vector3(x, 3.45, z), "car_lamp")


# ---------------------------------------------------------------- parking and streets

const PAINTS := ["car_white", "car_beige", "car_blue", "car_red", "car_white", "car_green"]
const STYLES := ["saloon", "hatch", "wagon", "hatch", "saloon", "pickup"]

func _parking() -> void:
	# In front: an aisle, and bays nose to the shops.
	w._span(-73.0, 70.0, 0.0, 0.035, KERB_Z + 1.4, -16.2, "s_asphalt")
	for x in [-46.0, 44.0]:  # the two ways in from the street
		w._span(x - 3.0, x + 3.0, 0.0, 0.036, KERB_Z - 0.2, KERB_Z + 1.5, "s_asphalt")
	_kerbs(-73.0, 70.0, -16.1, [])
	_kerbs(-190.0, 74.8, KERB_Z, [-46.0, 44.0])
	_kerbs(-73.0, 70.0, KERB_Z + 1.4, [-46.0, 44.0])
	for part in [[-73.0, -49.0], [-43.0, 41.0], [47.0, 70.0]]:
		w._span(part[0], part[1], 0.0, 0.05, KERB_Z + 0.1, KERB_Z + 1.3, "s_pavers")
	_fine()
	var bays := 0
	for i in 40:
		var x := -40.0 + i * 2.6
		if x > 38.0:
			break
		w._span(x - 0.05, x + 0.05, 0.036, 0.042, -20.9, -16.3, "frame")
		bays += 1
	var id := 60
	for i in [1, 2, 4, 7, 8, 11, 13, 14, 18, 20, 23, 24, 27]:
		_car(id, Vector3(-40.0 + (i + 0.5) * 2.6, 0, -18.6 + _rng.randf_range(-0.25, 0.25)), PI if i % 4 else 0.0)
		id += 1
	# At the back.
	var rear := REAR_PARKING
	w._span(rear.position.x, rear.end.x, 0.0, 0.035, ROW.end.y + 0.8, rear.end.y, "s_asphalt")
	for i in 12:
		w._span(rear.position.x + 1.5 + i * 2.7, rear.position.x + 1.6 + i * 2.7, 0.036, 0.042, 41.0, 45.6, "frame")
	for i in [0, 2, 3, 6, 9]:
		_car(id, Vector3(rear.position.x + 2.9 + i * 2.7, 0, 43.3), 0.0 if i % 2 else PI)
		id += 1
	for spot in [[-24.0, 34.5], [-4.0, 34.3]]:
		w._b(Vector3(1.7, 1.2, 1.1), Vector3(spot[0], 0.65, spot[1]), "teal", 1)
	_solid_again()


func _car(id: int, at: Vector3, turn: float) -> void:
	w.map_vehicles.append({"kind": "car", "paint": PAINTS[id % PAINTS.size()], "style": STYLES[(id * 5 + 1) % STYLES.size()],
		"pos": FRAME * at, "yaw": YAW + turn, "id": id})


## Kerbstones along x, left open round each of `gaps`.
func _kerbs(x0: float, x1: float, z: float, gaps: Array) -> void:
	var at := x0
	while at < x1 - 0.01:
		var next := minf(at + 3.0, x1)
		var mid := (at + next) * 0.5
		if not gaps.any(func(g: float) -> bool: return absf(g - mid) < 3.6):
			w._span(at, next, 0.0, 0.09, z - 0.09, z + 0.09, "s_concrete")
		at = next


func _street() -> void:
	# Laid at slightly different heights where they meet.
	w._span(-190, 190, 0.0, 0.040, STREET_Z - 4.0, STREET_Z + 4.0, "s_asphalt")
	w._span(SHKEDIM_X - 3.2, SHKEDIM_X + 3.2, 0.0, 0.038, STREET_Z, 190, "s_asphalt")
	w._span(-20.0, SHKEDIM_X, 0.0, 0.034, ARAZIM_Z - 2.8, ARAZIM_Z + 2.8, "s_asphalt")
	w._span(-190, 190, 0.0, 0.03, -36.4, STREET_Z - 4.0, "s_pavers")
	_kerbs(-190, 190, STREET_Z - 4.0, [])
	_kerbs(81.2, 190, KERB_Z, [])
	w._span(81.2, 83.6, 0.0, 0.03, KERB_Z, 190, "s_pavers")
	w._span(72.0, 74.8, 0.0, 0.028, KERB_Z, 52.8, "s_pavers")
	w._span(72.0, 74.8, 0.0, 0.028, 58.4, 190, "s_pavers")
	w._span(-20.0, 74.8, 0.0, 0.028, 58.4, 60.6, "s_pavers")
	_fine()
	for i in range(-38, 39):
		if absf(i * 5.0 - SHKEDIM_X) > 5.0:
			w._b(Vector3(2.2, 0.01, 0.13), Vector3(i * 5.0, 0.045, STREET_Z), "frame")
	for i in range(-5, 38):
		if absf(i * 5.0 - ARAZIM_Z) > 5.0 and i * 5.0 > -20.0:
			w._b(Vector3(0.12, 0.01, 2.2), Vector3(SHKEDIM_X, 0.043, i * 5.0), "frame")
	# A crossing by the plaza.
	for i in 8:
		w._span(38.0, 41.0, 0.041, 0.046, STREET_Z - 3.7 + i, STREET_Z - 3.2 + i, "frame")
	_solid_again()
	for i in 9:
		w._lamp(-72.0 + i * 18.0, KERB_Z + 0.7, -1.0)
	_fine()
	for sign in [["קרן היסוד", 71.6, -23.0], ["השקדים", 73.6, -21.6], ["הארזים", 73.6, 51.4]]:
		var at := Vector3(sign[1], 0, sign[2])
		w._cyl(0.06, 2.9, at + Vector3(0, 1.45, 0), "teal", w.FENCE_LAYER)
		var turn := 0.0 if sign[0] != "השקדים" else PI * 0.5
		w._b(Vector3(1.7, 0.45, 0.07), at + Vector3(0, 2.95, 0), "sign_dark", 0, turn)
		for face in [0.0, PI]:
			w._label(sign[0], at + Vector3(0, 2.95, 0) + Basis(Vector3.UP, turn + face) * Vector3(0, 0, 0.05), turn + face, 0.3)
	_solid_again()


## The houses and trees around: seen, never walked up to.
func _around() -> void:
	w._zone = "sabfar|"
	var index := 0
	for entry in AROUND:
		var turn := -float(entry[4])
		_hood._shell(Transform3D(Basis(Vector3.UP, turn), Vector3(entry[0], 0, entry[1])), turn, entry[2], entry[3], entry[5], index)
		w._b(Vector3(entry[2] + 7.0, 0.02, entry[3] + 7.0), Vector3(entry[0], 0.004 + (index % 4) * 0.002, entry[1]), "s_lawn", 0, turn)
		index += 1
	var planted: Array[Vector2] = []
	for i in 700:
		if planted.size() >= 46:
			break
		var p := Vector2(_rng.randf_range(-130, 130), _rng.randf_range(-72, 90))
		if GROUND.grow(2.5).has_point(p) or _in_house(p, 2.6) or absf(p.y - STREET_Z) < 8.0 or absf(p.x - SHKEDIM_X) < 7.0:
			continue
		if planted.any(func(q: Vector2) -> bool: return q.distance_to(p) < 9.0):
			continue
		planted.append(p)
		w._broad_tree(p.x, p.y, _rng.randf_range(1.6, 2.6))
	_solid_again()


func _in_house(p: Vector2, room: float) -> bool:
	for entry in AROUND:
		var off := (p - Vector2(entry[0], entry[1])).rotated(-float(entry[4]))
		if absf(off.x) < entry[2] * 0.5 + room and absf(off.y) < entry[3] * 0.5 + room:
			return true
	return false


## Invisible walls round it all.
func walls() -> void:
	w._zone = "sab|"
	var g := GROUND
	for wall in [[g.position.x, g.end.x, g.position.y, g.position.y], [g.position.x, g.end.x, g.end.y, g.end.y],
			[g.position.x, g.position.x, g.position.y, g.end.y], [g.end.x, g.end.x, g.position.y, g.end.y]]:
		_block(Vector3(wall[1] - wall[0] + 1.0, 10, wall[3] - wall[2] + 1.0), Vector3((wall[0] + wall[1]) * 0.5, 5, (wall[2] + wall[3]) * 0.5))
	w._zone = ""


# ---------------------------------------------------------------- maps

static func _outline(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([flat(r.position), flat(Vector2(r.end.x, r.position.y)), flat(r.end), flat(Vector2(r.position.x, r.end.y))])


func _map_data() -> void:
	for road in [Rect2(-84, -33, 170, 8), Rect2(74.8, -25, 6.4, 86), Rect2(-20, 52.8, 95, 5.6), Rect2(-73, -23.6, 143, 7.4), Rect2(-27.8, 31.8, 35.2, 25.2)]:
		w.map_roads.append(_outline(road))
	for house in [LONG, NORTH, BACK, SOUTH, ROW, Rect2(28.4, 13.4, 8.6, 5.2)]:
		w.map_blocks.append(_outline(house))
	for label in [["הרחבה", 41.0, 8.0], ["הבניין הארוך", -8.0, 0.0], ["סופרמרקט", -53.0, 8.0], ["חניה", -10.0, -20.0],
			["קרן היסוד", 0.0, -29.0], ["השקדים", 78.0, 20.0]]:
		var at := flat(Vector2(label[1], label[2]))
		w.hood_places.append([label[0], at.x, at.y])


## The strolling network in game metres: {"nodes": {}, "edges": []}.
static func stroll() -> Dictionary:
	var nodes := {}
	for name in WALK:
		nodes[name] = flat(WALK[name])
	return {"nodes": nodes, "edges": JOINED}
