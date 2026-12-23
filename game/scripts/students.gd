extends Node3D
## Fictional students (and the gate guard): some walk fixed loops, some stand
## in small groups, two pass a ball on the court. No physics, so they are cheap.

const Character := preload("res://scripts/character.gd")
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
var _talk_at := Vector3.ZERO
var _talk_time := 0.0
var _rng := RandomNumberGenerator.new()
var _shadow_mesh: PlaneMesh
var _shadow_mat: StandardMaterial3D


func _look() -> Dictionary:
	var shirts := [Color(0.86, 0.85, 0.80), Color(0.45, 0.62, 0.85), Color(0.15, 0.25, 0.55),
		Color(0.75, 0.16, 0.14), Color(0.18, 0.45, 0.28), Color(0.95, 0.78, 0.25), Color(0.12, 0.12, 0.13)]
	var pants := [Color(0.13, 0.22, 0.40), Color(0.30, 0.42, 0.62), Color(0.10, 0.10, 0.11), Color(0.50, 0.42, 0.28)]
	var hairs := [Color(0.08, 0.05, 0.03), Color(0.24, 0.13, 0.05), Color(0.45, 0.30, 0.12)]
	var skins := [Color(0.72, 0.50, 0.37), Color(0.82, 0.62, 0.48), Color(0.58, 0.39, 0.28)]
	var girl := _rng.randf() < 0.5
	var bags := [null, Color(0.48, 0.06, 0.07), Color(0.08, 0.14, 0.32), Color(0.06, 0.06, 0.07)]
	var skirt := girl and _rng.randf() < 0.35
	var styles := [4, 5, 4, 1] if girl else [0, 1, 2, 3, 0]
	return {"shirt": shirts[_rng.randi() % shirts.size()], "pants": pants[_rng.randi() % pants.size()],
		"hair": hairs[_rng.randi() % hairs.size()], "skin": skins[_rng.randi() % skins.size()],
		"bag": bags[_rng.randi() % bags.size()], "female": girl, "long_hair": girl, "skirt": skirt,
		"top": _rng.randi() % 4, "bottom": 3 if skirt else [0, 0, 0, 1, 2][_rng.randi() % 5],
		"face": (2 if girl else 0) + _rng.randi() % 2, "hair_style": styles[_rng.randi() % styles.size()]}


func _spawn(look: Dictionary, at: Vector3) -> Dictionary:
	var person := Character.make(look, true)
	var root: Node3D = person.root
	root.position = at
	root.scale = Vector3.ONE * _rng.randf_range(0.93, 1.03)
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
	Character.swing(person, 0.0, 0.0)
	add_child(root)
	person.kind = "student"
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
	_stand(v.call(27.2, 13.5), v.call(27.2, 12.0))
	# A teacher in the teachers' room.
	var teacher := _stand(v.call(4.8, -28.4), v.call(3.6, -29.8), {"shirt": Color(0.55, 0.30, 0.40), "pants": Color(0.14, 0.13, 0.15),
		"hair": Color(0.30, 0.22, 0.16), "long_hair": true, "skirt": true, "bag": null, "top": 1, "face": 2, "hair_style": 4})
	teacher.kind = "teacher"
	# Friends chatting by the planter, at the bikes and at the gate.
	for spot in [[Vector3(4.6, 0, -13.0), [Vector3(5.5, 0, -12.4), Vector3(4.0, 0, -12.0), Vector3(3.7, 0, -13.6)]],
			[Vector3(28, 0, 27.2), [Vector3(27.3, 0, 27.6), Vector3(28.8, 0, 27.4)]],
			[Vector3(-12, 0, 18.0), [Vector3(-11.2, 0, 18.4), Vector3(-12.8, 0, 18.2)]]]:
		for at in spot[1]:
			_stand(at, spot[0])
	var guard := _stand(Vector3(42.9, 0, 24.0), Vector3(38, 0, 28), {"shirt": Color(0.42, 0.52, 0.66), "pants": Color(0.10, 0.11, 0.16),
		"hair": Color(0.35, 0.34, 0.33), "bag": null, "top": 1, "bottom": 1, "face": 1, "hair_style": 0})
	guard.kind = "guard"
	_players = [_stand(Vector3(-90, 0, -16), Vector3(-82, 0, -9)), _stand(Vector3(-82, 0, -9), Vector3(-90, 0, -16))]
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


## The closest person within `reach` metres on the same floor, or -1.
func nearest(from: Vector3, reach: float) -> int:
	var best := -1
	var closest := reach * reach
	for i in _people.size():
		var at: Vector3 = _people[i].root.position
		if absf(at.y - from.y) > 1.2:
			continue
		var d := Vector2(at.x - from.x, at.z - from.z).length_squared()
		if d < closest:
			closest = d
			best = i
	return best


func position_of(index: int) -> Vector3:
	return _people[index].root.position


func head_of(index: int) -> Vector3:
	return _people[index].root.position + Vector3(0, 1.95, 0)


func kind_of(index: int) -> String:
	return _people[index].kind


## They stop, turn to `toward` and talk until hush() is called.
func address(index: int, toward: Vector3) -> void:
	if _talking != index:
		hush()
		var root: Node3D = _people[index].root
		_people[index].facing = root.rotation.y
		_talk_time = 0.0
	_talking = index
	_talk_at = toward


func hush() -> void:
	if _talking < 0:
		return
	var person: Dictionary = _people[_talking]
	person.root.rotation.y = person.facing
	Character.swing(person, 0.0, 0.0)
	_talking = -1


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
		root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.z), 8.0 * delta)
		_talk_time += delta
		Character.talk(talker, _talk_time)
	for w in _walkers:
		var root: Node3D = w.person.root
		if is_same(w.person, talker):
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
	if _ball:
		var t := fmod(_time * 0.7, 2.0)
		var u := t if t < 1.0 else 2.0 - t
		var a: Vector3 = _players[0].root.position
		var b: Vector3 = _players[1].root.position
		_ball.position = a.lerp(b, 0.08 + u * 0.84) + Vector3(0, 1.1 + sin(u * PI) * 1.6, 0)
	if _football:
		var t := fmod(_time * 0.55, 2.0)
		var u := t if t < 1.0 else 2.0 - t
		var a: Vector3 = _kickers[0].root.position
		var b: Vector3 = _kickers[1].root.position
		_football.position = a.lerp(b, 0.05 + u * 0.9) + Vector3(0, 0.14 + sin(u * PI) * 0.9, 0)
