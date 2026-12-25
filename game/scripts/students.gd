extends Node3D
## Fictional students (and the gate guard): some walk fixed loops, some stand
## in small groups, two pass a ball on the court. No physics, so they are cheap.

const Character := preload("res://scripts/character.gd")
const Neighbourhood := preload("res://scripts/neighbourhood.gd")
const CampusBuilder := preload("res://scripts/campus_builder.gd")

var _people: Array = []
var _walkers: Array = []
var _ball: MeshInstance3D
var _players: Array = []
var _kickers: Array = []
var _football: MeshInstance3D
var _time := 0.0
## Who is being talked to (-1 nobody) and whom they face.
var _talking := -1
## How the one being talked with looks, and whether it is their turn to speak.
var _mood := "smile"
var _speaking := false
var _mouth := 0.0
var _talk_at := Vector3.ZERO
var _talk_time := 0.0
var _rng := RandomNumberGenerator.new()
var _count := 0
var _seated: Array = []
## Indoor groups, drawn only while the camera is by their room.
var _zones := {}
## Set while the player is in a game: the pair and ball are moved by it.
var _taken := [false, false]  # football, basketball
var _shadow_mesh: PlaneMesh
var _shadow_mat: StandardMaterial3D


# A mixed Israeli school: skin, hair and features differ from person to person.
# Clothes, shoes, lines and behaviour are picked separately from all of these.
const SKINS := [Color(0.88, 0.68, 0.55), Color(0.85, 0.65, 0.52), Color(0.77, 0.55, 0.41),
	Color(0.68, 0.47, 0.33), Color(0.58, 0.39, 0.27), Color(0.45, 0.29, 0.20), Color(0.35, 0.23, 0.16)]
const HAIRS := [Color(0.06, 0.045, 0.04), Color(0.14, 0.085, 0.05), Color(0.29, 0.17, 0.08),
	Color(0.47, 0.32, 0.16), Color(0.78, 0.60, 0.30), Color(0.60, 0.45, 0.23), Color(0.48, 0.19, 0.08)]
## Ranges that go together loosely: skin, hair colour, boys' and girls' faces
## (the odd ones have lighter eyes) and hair styles.
const COLOURING := [
	{"skin": [0, 0, 1], "hair": [4, 5, 3, 6, 2, 1], "boy": [5, 1, 0], "girl": [7, 3, 2],
		"cut": [0, 1, 3, 7], "long": [4, 5, 8, 1]},
	{"skin": [2, 3, 3, 4], "hair": [0, 1, 1, 2], "boy": [0, 4, 1], "girl": [2, 6, 3],
		"cut": [0, 1, 2, 7, 2], "long": [4, 2, 5, 8]},
	{"skin": [5, 6, 6], "hair": [0, 0, 1], "boy": [0, 4], "girl": [2, 6],
		"cut": [6, 7, 6, 0], "long": [9, 6, 5, 9]},
	{"skin": [1, 2, 3], "hair": [1, 2, 3, 0], "boy": [0, 1, 4, 5], "girl": [2, 3, 6, 7],
		"cut": [0, 1, 2, 3], "long": [4, 5, 1, 8]},
]
## Handed out in turn, so that any group has a mix.
const MIX := [0, 1, 2, 3, 1, 0, 3, 2, 1, 0, 3, 1, 2]
const SHIRTS := [Color(0.86, 0.85, 0.80), Color(0.45, 0.62, 0.85), Color(0.15, 0.25, 0.55),
	Color(0.75, 0.16, 0.14), Color(0.18, 0.45, 0.28), Color(0.95, 0.78, 0.25), Color(0.12, 0.12, 0.13),
	Color(0.88, 0.45, 0.55), Color(0.10, 0.56, 0.56), Color(0.92, 0.46, 0.10), Color(0.45, 0.08, 0.14),
	Color(0.56, 0.46, 0.74), Color(0.42, 0.44, 0.22), Color(0.52, 0.52, 0.54), Color(0.86, 0.85, 0.80)]
const PANTS := [Color(0.13, 0.22, 0.40), Color(0.30, 0.42, 0.62), Color(0.52, 0.64, 0.80),
	Color(0.10, 0.10, 0.11), Color(0.20, 0.25, 0.31), Color(0.23, 0.27, 0.19), Color(0.26, 0.28, 0.36)]
const SHOES := [
	[Color(0.88, 0.87, 0.83), Color(0.88, 0.87, 0.83), Color(0.14, 0.14, 0.15), Color(0.24, 0.35, 0.62), Color(0.68, 0.14, 0.12)],
	[Color(0.12, 0.12, 0.13), Color(0.70, 0.12, 0.12), Color(0.88, 0.86, 0.80), Color(0.12, 0.18, 0.38)],
	[Color(0.10, 0.09, 0.09), Color(0.36, 0.22, 0.12), Color(0.16, 0.12, 0.10)],
	[Color(0.45, 0.28, 0.15), Color(0.26, 0.16, 0.09)],
]


func _pick(list: Array):
	return list[_rng.randi() % list.size()]


func _look() -> Dictionary:
	var kin: Dictionary = COLOURING[MIX[_count % MIX.size()]]
	var girl := (_count * 7 + _rng.randi() % 3) % 2 == 0
	_count += 1
	var bottom: int = _pick([0, 0, 1, 3, 3, 2, 4, 5] if girl else [0, 0, 4, 4, 1, 2, 5, 0])
	var shoes: int = _pick([0, 0, 0, 1, 1, 2, 3])
	var top := _rng.randi() % 8
	var shirt: Color = _pick(SHIRTS)
	if top == 5:  # denim jacket
		shirt = _pick([PANTS[0], PANTS[1], PANTS[2], PANTS[3]])
	var height := _rng.randf_range(0.89, 1.02) if girl else _rng.randf_range(0.92, 1.08)
	return {"female": girl, "skin": SKINS[_pick(kin.skin)], "hair": HAIRS[_pick(kin.hair)],
		"face": _pick(kin.girl if girl else kin.boy), "hair_style": _pick(kin.long if girl else kin.cut),
		"head": Vector3(_rng.randf_range(0.95, 1.06), _rng.randf_range(0.96, 1.04), _rng.randf_range(0.96, 1.03)),
		"height": height, "width": height * _rng.randf_range(0.91, 1.11),
		"shirt": shirt, "top": top, "pants": _pick(PANTS), "bottom": bottom, "skirt": bottom == 3,
		"shoes": shoes, "shoe": _pick(SHOES[shoes]), "glasses": _rng.randf() < 0.14,
		"bag": _pick([null, null, Color(0.48, 0.06, 0.07), Color(0.08, 0.14, 0.32), Color(0.06, 0.06, 0.07),
			Color(0.10, 0.40, 0.36), Color(0.62, 0.20, 0.45)])}


## A grown-up, invented: greying hair, work clothes.
func _teacher_look(woman: bool, grey: Color, style: int, shirt: Color, top: int, glasses: bool) -> Dictionary:
	var height := _rng.randf_range(0.97, 1.0) if woman else _rng.randf_range(1.02, 1.06)
	var bottom := 3 if woman else 0
	return {"female": woman, "face": 9 if woman else 8, "skin": SKINS[_pick([0, 1, 2, 3, 4])], "hair": grey,
		"hair_style": style, "height": height, "width": height * _rng.randf_range(1.06, 1.14),
		"shirt": shirt, "top": top, "pants": _pick([PANTS[3], PANTS[6], Color(0.30, 0.24, 0.18)]),
		"bottom": bottom, "skirt": woman, "shoes": 0, "shoe": Color(0.16, 0.12, 0.10), "glasses": glasses, "bag": null}


## A look for someone out in the streets: a young person, or with `grown` an adult.
func make_look(grown := false, index := 0) -> Dictionary:
	if not grown:
		return _look()
	var woman := index % 2 == 0
	var hair: Color = _pick([Color(0.10, 0.07, 0.05), Color(0.22, 0.13, 0.07), Color(0.45, 0.44, 0.43), Color(0.36, 0.22, 0.10)])
	var look := _teacher_look(woman, hair, _pick([2, 5, 8] if woman else [0, 1, 10]), _pick(SHIRTS), _pick([0, 1, 7, 2]), _rng.randf() < 0.3)
	look.bag = _pick([null, null, null, Color(0.30, 0.18, 0.10)])
	return look


## Someone who is moved about by the streets (street_life.gd), not from here, and
## who can be spoken to like anyone else.
func add_passer(look: Dictionary) -> int:
	var person := _spawn(look, Vector3.ZERO)
	person.kind = "student" if look.get("height", 1.0) < 1.01 and look.get("face", 0) < 8 else "neighbour"
	return _people.size() - 1


func person(index: int) -> Dictionary:
	return _people[index]


func is_talking(index: int) -> bool:
	return _talking == index


func _spawn(look: Dictionary, at: Vector3) -> Dictionary:
	var person := Character.make(look, true)
	var root: Node3D = person.root
	root.position = at
	var height: float = look.get("height", 1.0)
	var width: float = look.get("width", 1.0)
	root.scale = Vector3(width, height, width)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Character.set_range(person, 48.0)
	var blob := MeshInstance3D.new()
	blob.mesh = _shadow_mesh
	blob.material_override = _shadow_mat
	blob.position.y = 0.04
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.visibility_range_end = 25.0
	root.add_child(blob)
	if Character.waiting != null:
		# No shadow before there is somebody to cast it.
		blob.scale = Vector3.ZERO
		Character.waiting.back().shadow = blob
	Character.swing(person, 0.0, 0.0)
	add_child(root)
	person.kind = "student"
	person.female = look.get("female", false)
	person.height = height
	person.blob = blob
	person.seated = false
	person.busy = false
	person.down = false  # knocked over, moved by impacts.gd
	_people.append(person)
	return person


func _walk(points: Array, speed: float) -> void:
	var start := _rng.randi() % points.size()
	var person := _spawn(_look(), points[start])
	_walkers.append({"person": person, "points": points, "next": (start + 1) % points.size(),
		"speed": speed, "phase": _rng.randf() * TAU, "wait": 0.0})


func _stand(at: Vector3, facing: Vector3, look := {}) -> Dictionary:
	var person := _spawn(look if not look.is_empty() else _look(), at)
	person.root.rotation.y = atan2(-(facing.x - at.x), -(facing.z - at.z))
	return person


## With the camera shut inside a building only those in it are worth drawing;
## with no box everybody is.
func set_inside(box: Variant) -> void:
	for person in _people:
		var here: bool = box == null or (box as AABB).has_point(person.root.position)
		(person.skeleton as Node3D).visible = here
		(person.blob as VisualInstance3D).layers = 1 if here else 0


func build() -> void:
	_rng.seed = 1994
	_shadow_mesh = PlaneMesh.new()
	_shadow_mesh.size = Vector2(0.9, 0.9)
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.albedo_texture = load("res://textures/blob.png")
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var v := func(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x, y, z)
	# Courtyard, gate path, the passage behind the front fence and the NW side.
	_walk([v.call(-10, 9), v.call(-10, -7), v.call(2.5, -7), v.call(2.5, 9)], 1.3)
	_walk([v.call(-19.5, 22), v.call(-19.5, 12), v.call(-8, 11), v.call(12, 13), v.call(-8, 11), v.call(-19.5, 12)], 1.5)
	_walk([v.call(-12, 22.6), v.call(30, 22.6), v.call(41, 22.0), v.call(30, 22.6)], 1.4)
	_walk([v.call(40.5, 21), v.call(40.5, -24), v.call(43, -24), v.call(43, 21)], 1.2)
	# Upstairs terrace and the ground-floor corridor.
	_walk([v.call(-15, -18, 3.4), v.call(9, -18, 3.4), v.call(9, -28.4, 3.4), v.call(-15, -28.4, 3.4)], 1.1)
	_walk([v.call(19.5, 16), v.call(19.5, -27)], 1.2)
	for level in [1, 2, 3]:
		_walk([v.call(19.0, 17, 3.4 * level), v.call(19.0, -28, 3.4 * level)], 1.1)
	_walk([v.call(30, -20.2, 3.4), v.call(48, -20.2, 3.4)], 1.0)
	_walk([v.call(52.5, 16, 3.4), v.call(52.5, -25, 3.4)], 1.2)
	_stand(v.call(27.2, 2.2), v.call(27.2, 0.7))
	_teachers()
	_bench_groups()
	_terrace_groups()
	_classrooms()
	# Friends chatting by the planter, at the bikes and at the gate.
	for spot in [[Vector3(4.6, 0, -13.0), [Vector3(5.5, 0, -12.4), Vector3(4.0, 0, -12.0), Vector3(3.7, 0, -13.6)]],
			[Vector3(28, 0, 27.2), [Vector3(27.3, 0, 27.6), Vector3(28.8, 0, 27.4)]],
			[Vector3(-12, 0, 18.0), [Vector3(-11.2, 0, 18.4), Vector3(-12.8, 0, 18.2)]]]:
		for at in spot[1]:
			_stand(at, spot[0])
	var guard := _stand(Vector3(42.9, 0, 24.0), Vector3(38, 0, 28), {
		"face": 8, "height": 1.03, "width": 1.14, "hair_style": 10, "skin": SKINS[3],"shirt": Color(0.42, 0.52, 0.66), "pants": Color(0.10, 0.11, 0.16),
		"hair": Color(0.35, 0.34, 0.33), "bag": null, "top": 1, "bottom": 1, })
	guard.kind = "guard"
	_players = [_stand(Vector3(-27, 0, -116), Vector3(-19, 0, -109)), _stand(Vector3(-19, 0, -109), Vector3(-27, 0, -116))]
	# The football ground: runners on the track, a kick-about and a few on the stands.
	# Positions are given in the field's own frame and turned with it.
	var f := func(x: float, z: float, y := 0.0) -> Vector3: return CampusBuilder.FIELD * Vector3(x, y, z)
	var lap := []
	for i in 24:
		var a := -PI * 0.5 + PI * (i % 12) / 11.0 + (0.0 if i < 12 else PI)
		var end := 28.5 if i < 12 else -28.5
		lap.append(f.call(end + cos(a) * 25.7, sin(a) * 25.7))
	var first := _people.size()
	for i in 3:
		_walk(lap, 3.4 + i * 0.4)
		_walkers[-1].run = true
	var kickers := [_stand(f.call(-9, -4), f.call(4, 4)), _stand(f.call(4, 4), f.call(-9, -4))]
	_stand(f.call(-33, 0), f.call(-20, 0))
	for seat in [[12.0, 2], [13.2, 2], [21.0, 5], [-22.0, 1]]:
		var step: int = seat[1]
		_stand(f.call(seat[0], 35.0 + step * 0.8 + 0.45, (step + 1) * 0.42), f.call(seat[0], 0.0))
	for i in range(first, _people.size()):
		Character.set_range(_people[i], 110.0)
	# Friends in the pupils' club.
	_stand(Vector3(-25.8, 0, -9.6), Vector3(-24.6, 0, -10.4))
	_stand(Vector3(-23.6, 0, -10.6), Vector3(-25.8, 0, -9.6))
	_kickers = kickers
	_football = MeshInstance3D.new()
	var leather := SphereMesh.new()
	leather.radius = 0.14
	leather.height = 0.28
	leather.radial_segments = 10
	leather.rings = 6
	_football.mesh = leather
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.92, 0.92, 0.88)
	_football.material_override = white
	_football.visibility_range_end = 110.0
	add_child(_football)
	_ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	sphere.radial_segments = 10
	sphere.rings = 6
	_ball.mesh = sphere
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color(0.85, 0.38, 0.06)
	_ball.material_override = orange
	add_child(_ball)
	# At the commercial centre: the kiosk, the pizza place and the disc shop
	# each have someone serving, and someone looks at the shoes. Added last, so
	# that the others keep the looks they had.
	for trade in [["kiosk", Neighbourhood.KIOSK, Color(0.45, 0.44, 0.43), 10, Color(0.82, 0.78, 0.66)],
			["pizza", Neighbourhood.PIZZA, Color(0.10, 0.07, 0.05), 1, Color(0.86, 0.85, 0.80)],
			["video", Neighbourhood.VIDEO, Color(0.22, 0.13, 0.07), 0, Color(0.18, 0.45, 0.28)]]:
		var at: Vector2 = trade[1]
		var seller := _stand(Vector3(at.x, 0, at.y), Vector3(at.x, 0, 0), _teacher_look(false, trade[2], trade[3], trade[4], 0, false))
		seller.kind = trade[0]
	var girl := _look()
	while not (girl.female and girl.skirt):
		girl = _look()
	var shopper := _stand(Vector3(Neighbourhood.AT_WINDOW.x, 0, Neighbourhood.AT_WINDOW.y),
		Vector3(Neighbourhood.AT_WINDOW.x, 0, 90), girl)
	shopper.kind = "window"
	var barber := _stand(Vector3(Neighbourhood.BARBER.x, 0, Neighbourhood.BARBER.y), Neighbourhood.CHAIR + Vector3(0, 0, -1.2),
		_teacher_look(false, Color(0.12, 0.09, 0.07), 1, Color(0.86, 0.88, 0.90), 1, false))
	barber.kind = "barber"
	# The two dummies in the clothes window.
	var grey := Color(0.72, 0.70, 0.66)
	for dummy in [[-1.3, {"top": 5, "shirt": Color(0.45, 0.62, 0.85), "pants": Color(0.21, 0.31, 0.50)}],
			[0.4, {"top": 4, "shirt": Color(0.75, 0.16, 0.14), "bottom": 4, "pants": Color(0.10, 0.10, 0.11)}]]:
		var look: Dictionary = dummy[1]
		look.merge({"skin": grey, "hair": grey, "hair_style": 7, "glasses": false})
		var figure := Character.make(look, true)
		(figure.root as Node3D).position = Vector3(Neighbourhood.SHOPS.clothes + dummy[0], 0.12, Neighbourhood.CENTRE.position.y + 1.45)
		Character.set_range(figure, 40.0, 7.0)
		Character.swing(figure, 0.0, 0.0)
		add_child(figure.root)


## Sit someone on a seat: `spot` is on the floor under it, `top` is the seat's
## height, `yaw` the way they face. See Character.seated() for the poses.
func _sit(spot: Vector3, top: float, yaw: float, pose: int, look := {}, reach := 48.0) -> Dictionary:
	var chosen: Dictionary = look if not look.is_empty() else _look()
	chosen.bag = null
	var height: float = chosen.get("height", 1.0)
	# The hip joint rides just above the seat; the knees bend so the shoes
	# come down to the floor.
	var hip := top + 0.09
	var drop := hip - 0.09 * height
	var thigh_length := 0.40 * height
	var shin_length := 0.41 * height
	var thigh := 1.5
	var knee := 1.5
	if drop >= shin_length:
		thigh = acos(clampf((drop - shin_length) / thigh_length, 0.0, 1.0))
		knee = thigh
	else:
		knee = thigh - acos(clampf((drop - thigh_length * cos(thigh)) / shin_length, -1.0, 1.0))
	var person := _spawn(chosen, spot + Vector3(0, hip - 0.90 * height, 0))
	person.root.rotation.y = yaw
	person.blob.visible = false
	person.seated = true
	person.pose = pose
	person.thigh = thigh
	person.knee = knee
	person.floor = spot.y
	person.phase = _rng.randf() * TAU
	person.look = _rng.randf_range(-0.35, 0.35)
	Character.set_range(person, reach, 9.0)
	Character.seated(person, pose, thigh, knee, person.look, person.phase)
	_seated.append(person)
	return person


func _in_zone(zone: String, person: Dictionary) -> void:
	if not _zones.has(zone):
		_zones[zone] = []
	_zones[zone].append(person)


## Friends on the red benches, one standing to talk to them.
func _bench_groups() -> void:
	for seat in [[-12.0, 0, 0.35], [-11.0, 2, -0.55], [-3.45, 0, 0.5], [-2.8, 2, 0.0], [-2.15, 0, -0.5],
			[5.45, 2, 0.45], [6.35, 0, -0.45]]:
		_sit(Vector3(seat[0], 0.0, 14.3), 0.49, 0.0, seat[1]).look = seat[2]
	_stand(Vector3(-2.3, 0, 12.7), Vector3(-2.9, 0, 14.3))
	_stand(Vector3(-10.6, 0, 12.8), Vector3(-11.5, 0, 14.3))


## Round the tables upstairs, and a few leaning by the rail over the yard.
func _terrace_groups() -> void:
	var y: float = CampusBuilder.UPPER
	for table in [[-13.0, -26.0], [-5.0, -20.5], [3.0, -20.5], [11.0, -26.0]]:
		for side in [-0.45, 0.45]:
			_sit(Vector3(table[0] + 1.4 + side, y, table[1] + 0.73), 0.48, 0.0, 2 if side > 0.0 and table[0] < 0.0 else 1).look = -side
	for group in [[Vector3(-9.0, y, -17.0), [Vector3(-9.7, y, -16.8), Vector3(-8.2, y, -16.8), Vector3(-9.0, y, -17.8)]],
			[Vector3(7.0, y, -17.0), [Vector3(6.3, y, -16.9), Vector3(7.7, y, -16.9)]]]:
		for at in group[1]:
			_stand(at, group[0])


## A few still at their desks on every floor of building 200.
func _classrooms() -> void:
	var taken := [[[0, 0], [1, 0], [1, 1], [2, 2]], [[0, 1], [1, 1], [2, 0], [0, 2], [2, 1]],
		[[1, 0], [2, 1], [0, 2], [1, 2]], [[0, 0], [2, 0], [1, 1], [0, 1], [2, 2]]]
	for floor_index in 4:
		var y: float = floor_index * CampusBuilder.FLOOR_H
		var zone := "class%d" % floor_index
		for i in taken[floor_index].size():
			var desk: Array = taken[floor_index][i]
			var person := _sit(Vector3(26.1 + desk[0] * 2.2, y,
				-16.0 + CampusBuilder.DESK_FIRST + desk[1] * CampusBuilder.DESK_GAP + 0.54), 0.475, 0.0,
				2 if i == 1 else 1, {}, 30.0)
			person.look = 0.6 if i == 1 else (-0.55 if i == 2 else 0.1)
			_in_zone(zone, person)
		var standing := _stand(Vector3(25.2, y, -13.9), Vector3(26.4, y, -11.5))
		Character.set_range(standing, 30.0)
		_in_zone(zone, standing)


func _teachers() -> void:
	var greys := [Color(0.62, 0.60, 0.57), Color(0.78, 0.76, 0.73), Color(0.34, 0.30, 0.28), Color(0.46, 0.42, 0.38)]
	var room: Array = []
	# Seats at the long table: side of the table, place along it, pose.
	for seat in [[1.0, 1, 2, _teacher_look(false, greys[0], 10, Color(0.62, 0.70, 0.82), 1, true)],
			[1.0, 3, 1, _teacher_look(true, greys[2], 8, Color(0.62, 0.22, 0.30), 7, false)],
			[-1.0, 2, 1, _teacher_look(false, greys[1], 10, Color(0.40, 0.34, 0.24), 1, false)],
			[-1.0, 0, 2, _teacher_look(true, greys[3], 2, Color(0.82, 0.80, 0.72), 1, true)]]:
		var side: float = seat[0]
		var person := _sit(Vector3(1.5 + side * 1.33, 0.0, -26.8 + seat[1] * 1.4), 0.50, side * PI * 0.5,
			seat[2], seat[3], 30.0)
		person.look = -0.35 * side
		room.append(person)
	var coffee := _stand(Vector3(4.8, 0, -28.4), Vector3(3.6, 0, -29.8),
		_teacher_look(true, greys[0], 5, Color(0.30, 0.46, 0.42), 7, true))
	room.append(coffee)
	for person in room:
		person.kind = "teacher"
		_in_zone("teachers", person)


static func _zone_shown(zone: String, eye: Vector3) -> bool:
	if zone == "teachers":
		return eye.y < 3.4 and eye.x > -6.0 and eye.x < 11.0 and eye.z > -31.5 and eye.z < -12.0
	var base := int(zone.substr(5)) * CampusBuilder.FLOOR_H
	return eye.y > base and eye.y < base + 3.7 and eye.x > 15.0 and eye.x < 34.0 and eye.z > -20.0 and eye.z < 2.0


## The closest person within `reach` metres on the same floor, or -1.
func nearest(from: Vector3, reach: float) -> int:
	var best := -1
	var closest := reach * reach
	for i in _people.size():
		if not _people[i].root.visible or _people[i].busy:
			continue
		var at := position_of(i)
		if absf(at.y - from.y) > 1.2:
			continue
		var d := Vector2(at.x - from.x, at.z - from.z).length_squared()
		if d < closest:
			closest = d
			best = i
	return best


## Where they are, at the height of the floor under them.
func position_of(index: int) -> Vector3:
	var person: Dictionary = _people[index]
	var at: Vector3 = person.root.position
	if person.seated:
		at.y = person.floor
	return at


func head_of(index: int) -> Vector3:
	var person: Dictionary = _people[index]
	return position_of(index) + Vector3(0, (1.62 if person.seated else 1.95) * person.height, 0)


## Those within `reach` who are up and about and could be run into.
func people_near(at: Vector3, reach: float) -> Array:
	var out := []
	var most := reach * reach
	for i in _people.size():
		var person: Dictionary = _people[i]
		if person.busy or not person.root.visible:
			continue
		var p: Vector3 = person.root.position
		if Vector2(p.x - at.x, p.z - at.z).length_squared() < most:
			out.append(i)
	return out


func kind_of(index: int) -> String:
	return _people[index].kind


func female_of(index: int) -> bool:
	return _people[index].female


## They stop, turn to `toward` and talk until hush() is called.
func address(index: int, toward: Vector3) -> void:
	if _talking != index:
		hush()
		_people[index].facing = _people[index].root.rotation.y
		_talk_time = 0.0
		_mood = "smile"
		_speaking = false
		_mouth = 0.0
		Character.animate(_people[index], true)
	_talking = index
	_talk_at = toward


func hush() -> void:
	if _talking < 0:
		return
	var person: Dictionary = _people[_talking]
	Character.animate(person, false)
	if person.seated:
		Character.seated(person, person.pose, person.thigh, person.knee, person.look, person.phase)
	else:
		person.root.rotation.y = person.facing
		Character.swing(person, 0.0, 0.0)
	_talking = -1


## The mood of what is being said, and whether they are the one saying it.
func feel(mood: String, speaking: bool) -> void:
	_mood = mood
	_speaking = speaking


## 0 football, 1 basketball.
func take_players(sport: int) -> Array:
	_taken[sport] = true
	var pair: Array = _kickers if sport == 0 else _players
	if _talking >= 0 and _people[_talking] in pair:
		hush()
	for person in pair:
		person.busy = true
	return pair


func release_players(sport: int) -> void:
	_taken[sport] = false
	for person in (_kickers if sport == 0 else _players):
		person.busy = false


func ball_of(sport: int) -> MeshInstance3D:
	return _football if sport == 0 else _ball


func positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	for person in _people:
		out.append(Vector2(person.root.position.x, person.root.position.z))
	return out


func _physics_process(delta: float) -> void:
	_time += delta
	var eye := get_viewport().get_camera_3d()
	var talker: Dictionary = {}
	if _talking >= 0:
		talker = _people[_talking]
		var root: Node3D = talker.root
		var to := _talk_at - root.position
		_talk_time += delta
		if talker.seated:  # they stay in their seat and turn their head
			var turn := clampf(angle_difference(root.rotation.y, atan2(-to.x, -to.z)), -1.25, 1.25)
			Character.seated(talker, 2, talker.thigh, talker.knee, turn, _talk_time)
		else:
			root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.z), 8.0 * delta)
			Character.talk(talker, _talk_time)
		_mouth = move_toward(_mouth, 1.0 if _speaking else 0.0, delta * 5.0)
		Character.chat(talker, _mood, _mouth, _talk_time)
	if eye != null:
		for zone in _zones:
			var shown := _zone_shown(zone, eye.global_position)
			for person in _zones[zone]:
				person.root.visible = shown
		# Those sitting close by look round at each other now and then.
		for person in _seated:
			if is_same(person, talker) or not person.root.visible \
					or eye.global_position.distance_squared_to(person.root.position) > 196.0:
				continue
			var wave := sin(_time * 0.45 + person.phase)
			var turn: float = person.look * smoothstep(-0.2, 0.4, wave)
			if person.pose == 2:
				Character.seated(person, 2, person.thigh, person.knee, turn, _time + person.phase)
			else:
				Character.glance(person, turn, 0.05 * sin(_time * 1.7 + person.phase))
	for w in _walkers:
		var root: Node3D = w.person.root
		if is_same(w.person, talker) or w.person.down:
			continue
		if w.wait > 0.0:
			w.wait -= delta
			Character.swing(w.person, w.phase, 0.0)
			continue
		var goal: Vector3 = w.points[w.next]
		var to := goal - root.position
		var step: float = w.speed * delta
		if to.length() <= step:
			root.position = goal
			w.next = (w.next + 1) % w.points.size()
			if _rng.randf() < 0.3 and not w.get("run", false):
				w.wait = _rng.randf_range(1.0, 4.0)
			continue
		root.position += to.normalized() * step
		root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.z), 8.0 * delta)
		w.phase += step * 3.6
		# Far-off walkers glide: posing them would not be seen.
		if eye == null or eye.global_position.distance_squared_to(root.position) < 3600.0:
			Character.swing(w.person, w.phase, 0.9 if w.get("run", false) else 0.5)
	if _ball and not _taken[1]:
		var t := fmod(_time * 0.7, 2.0)
		var u := t if t < 1.0 else 2.0 - t
		var a: Vector3 = _players[0].root.position
		var b: Vector3 = _players[1].root.position
		_ball.position = a.lerp(b, 0.08 + u * 0.84) + Vector3(0, 1.1 + sin(u * PI) * 1.6, 0)
	if _football and not _taken[0]:
		var t := fmod(_time * 0.55, 2.0)
		var u := t if t < 1.0 else 2.0 - t
		var a: Vector3 = _kickers[0].root.position
		var b: Vector3 = _kickers[1].root.position
		_football.position = a.lerp(b, 0.05 + u * 0.9) + Vector3(0, 0.14 + sin(u * PI) * 0.9, 0)
