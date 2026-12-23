extends Node
## Bumps and crashes. People who are knocked into stagger or fall, get up again
## and say what they think of it; nobody is ever hurt. Cars that are struck slide
## and spin, riders tumble off and climb back on, and parked vehicles give way.

const Character := preload("res://scripts/character.gd")

const NUDGED := ["אופס!", "היי, לאט!", "סליחה...", "נו, באמת!", "תסתכלו לאן אתם הולכים!"]
const KNOCKED := ["איפה הבלמים?", "וואו, זה היה קרוב!", "ראיתם את זה?!", "אני בסדר, אני בסדר!", "זה לא מגרש מרוצים!"]
const RIDER := ["האופנוע שלי!", "בסדר, קמתי.", "מי לימד אותך לנהוג?"]
const DRIVER := ["מה נראה לך?!", "הפגוש שלי!", "יש פה רמזור?"]

var students: Node3D
var streets: Node3D
var vehicles: Node3D
var player: Node3D
var camera_rig: Node3D

var _rng := RandomNumberGenerator.new()
var _down := {}  # person index -> {t, fall, vel, home, yaw, roll}
var _knocked: Array = []  # traffic sliding after a blow
var _tumbled: Array = []  # riders off their saddles
var _shoved: Array = []  # parked vehicles set moving
var _sounds := {}
var _bumped := {}  # person index -> time before they can be bumped again


func _ready() -> void:
	_rng.randomize()
	for name in ["crash", "thud", "horn"]:
		var path := "res://sounds/%s.wav" % name
		if ResourceLoader.exists(path):
			_sounds[name] = load(path)


func _sound(name: String, at: Vector3, loud := 0.0) -> void:
	if not _sounds.has(name):
		return
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = _sounds[name]
	speaker.unit_size = 10.0
	speaker.volume_db = loud
	add_child(speaker)
	speaker.global_position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


func _pick(list: Array) -> String:
	return list[_rng.randi() % list.size()]


# ---------------------------------------------------------------- people

## `push` is the velocity of whatever ran into them.
func strike_person(index: int, push: Vector3, hard: bool) -> void:
	if _down.has(index) or _bumped.get(index, 0.0) > 0.0:
		return
	var person: Dictionary = students.person(index)
	if person.seated:
		_bumped[index] = 2.0
		streets.say(_pick(NUDGED), person.root, 1.7)
		return
	if students.is_talking(index):
		students.hush()
	var root: Node3D = person.root
	var flat := Vector3(push.x, 0, push.z)
	if flat.length() > 6.0:
		flat = flat.normalized() * 6.0
	person.down = true
	_down[index] = {"t": 0.0, "fall": hard, "vel": flat * (0.75 if hard else 0.45), "home": root.position,
		"yaw": root.rotation.y, "scale": root.scale}
	# They topple the way they were pushed, so face the blow first.
	if hard and flat.length() > 0.1:
		root.rotation.y = atan2(flat.x, flat.z)
	Character.swing(person, 0.0, 0.0)
	_sound("thud", root.position + Vector3(0, 1, 0), -4.0 if not hard else 2.0)


func is_down(index: int) -> bool:
	return _down.has(index)


func _people(delta: float) -> void:
	for index in _bumped.keys():
		_bumped[index] -= delta
		if _bumped[index] <= 0.0:
			_bumped.erase(index)
	for index in _down.keys():
		var state: Dictionary = _down[index]
		var person: Dictionary = students.person(index)
		var root: Node3D = person.root
		state.t += delta
		var t: float = state.t
		var next := root.position + (state.vel as Vector3) * delta
		if _open(next):
			root.position = next
		state.vel *= exp(-(3.0 if state.fall else 6.0) * delta)
		var tip := 0.0
		var done := false
		if state.fall:
			# Over, a moment on the ground, and up again.
			if t < 0.35:
				tip = t / 0.35
			elif t < 1.7:
				tip = 1.0
			elif t < 2.5:
				tip = 1.0 - (t - 1.7) / 0.8
			else:
				done = true
			root.rotation.x = -tip * PI * 0.48
			root.position.y = tip * 0.16
		else:
			done = t > 0.8
			root.rotation.x = -sin(t * 14.0) * 0.16 * maxf(1.0 - t / 0.8, 0.0)
		if done:
			root.rotation.x = 0.0
			root.position.y = state.home.y
			root.rotation.y = state.yaw
			person.down = false
			_bumped[index] = 1.6
			_down.erase(index)
			streets.say(_pick(KNOCKED if state.fall else NUDGED), root, 2.0)


## Nothing solid there.
func _open(at: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = Vector3(at.x, 0.6, at.z)
	query.collision_mask = 1 | 16
	query.collide_with_areas = false
	return (get_parent() as Node3D).get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


## Who is touched by the player on foot, or by the vehicle being driven.
func contacts(driving: bool, car: Node3D) -> void:
	var body: CharacterBody3D = car if driving else player
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	if speed < (2.0 if driving else 1.2):
		return
	var half_w := 0.6 if driving and car.two_wheels() else (1.15 if driving else 0.0)
	var half_l := 1.2 if driving and car.two_wheels() else (2.35 if driving else 0.0)
	var way := Vector3(body.velocity.x, 0, body.velocity.z).normalized()
	var reach := 4.0 if driving else 1.0
	for index in students.people_near(body.global_position, reach):
		var at: Vector3 = students.person(index).root.position - body.global_position
		if absf(at.y) > 1.2:
			continue
		var touched := false
		if driving:
			var local: Vector3 = body.global_transform.basis.inverse() * at
			touched = absf(local.x) < half_w + 0.25 and absf(local.z) < half_l + 0.2 and at.dot(way) > 0.0
		else:
			touched = Vector2(at.x, at.z).length() < 0.62 and at.dot(way) > 0.0
		if not touched:
			continue
		if driving:
			# Thrown clear to the side, never under the wheels.
			var side := way.cross(Vector3.UP)
			if side.dot(at) < 0.0:
				side = -side
			strike_person(index, side * 4.0 + way * speed * 0.25, true)
		else:
			strike_person(index, way * speed, speed > 5.5)
	if not driving:
		return
	for animal in streets.animals:
		var root: Node3D = animal.root
		if root.position.distance_to(body.global_position) < 4.0:
			var side: Vector3 = way.cross(Vector3.UP)
			if side.dot(root.position - body.global_position) < 0.0:
				side = -side
			animal.goal = Vector2(root.position.x + side.x * 5.0, root.position.z + side.z * 5.0)
			animal.speed = 7.0


# ---------------------------------------------------------------- vehicles

## The player's vehicle ran into `other` at `speed`, bouncing along `normal`.
func crash(car: Node3D, other: Object, normal: Vector3, speed: float) -> void:
	var at: Vector3 = car.global_position
	_sound("crash" if speed > 6.0 else "thud", at + Vector3(0, 1, 0), clampf(speed - 9.0, -8.0, 4.0))
	camera_rig.shake(clampf(speed * 0.014, 0.03, 0.25))
	var push := -normal * speed
	for mover in streets.cars + streets.riders:
		if mover.node == other:
			if mover.kind == "car":
				_knock(mover, push, at)
			else:
				_unseat(mover, push)
			return
	for i in vehicles.parked.size():
		if vehicles.parked[i].body == other and speed > 4.0:
			var node: Node3D = vehicles.take(i)
			node.velocity = push * (0.55 if node.spec.kind == "car" else 0.8)
			node.spin = _rng.randf_range(-1.2, 1.2)
			node.hurt(at, speed)
			if node.two_wheels():
				node.fallen = true
			_shoved.append({"node": node, "t": 0.0})
			return


func _knock(mover: Dictionary, push: Vector3, from: Vector3) -> void:
	var node: Node3D = mover.node
	var arm := from - node.position
	var spin := clampf(arm.cross(push).y * 0.07, -3.0, 3.0)
	streets.knock(mover, push * 0.6, spin)
	streets.dent(mover, from, push.length())
	streets.say(_pick(DRIVER), node, 2.3)
	_sound("horn", node.position + Vector3(0, 1, 0), -3.0)


func _unseat(mover: Dictionary, push: Vector3) -> void:
	if mover.get("off", false):
		return
	mover.off = true
	mover.speed = 0.0
	var visual: Node3D = mover.visual
	var rider: Node3D = mover.rider.root
	var seat := rider.position
	var world := rider.global_position
	visual.remove_child(rider)
	add_child(rider)
	rider.global_position = world
	Character.swing(mover.rider, 0.0, 0.0)
	var flat := Vector3(push.x, 0, push.z)
	_tumbled.append({"mover": mover, "rider": rider, "seat": seat, "vel": flat * 0.6 + Vector3(0, 3.5, 0), "t": 0.0})


func _fallers(delta: float) -> void:
	for entry in _tumbled.duplicate():
		var rider: Node3D = entry.rider
		var mover: Dictionary = entry.mover
		entry.t += delta
		var t: float = entry.t
		var visual: Node3D = mover.visual
		visual.rotation.z = move_toward(visual.rotation.z, 1.4 if t < 3.6 else 0.0, 5.0 * delta)
		var vel: Vector3 = entry.vel
		vel.y -= 11.0 * delta
		var next := rider.position + vel * delta
		if not _open(next):
			vel.x = 0.0
			vel.z = 0.0
			next = rider.position + Vector3(0, vel.y * delta, 0)
		if next.y <= 0.12:
			next.y = 0.12
			vel = Vector3(vel.x, 0.0, vel.z) * exp(-6.0 * delta)
		entry.vel = vel
		rider.position = next
		var tip := clampf(t / 0.4, 0.0, 1.0) if t < 2.4 else 1.0 - clampf((t - 2.4) / 0.8, 0.0, 1.0)
		rider.rotation.x = -tip * PI * 0.48
		if t > 3.4 and not entry.get("said", false):
			entry.said = true
			streets.say(_pick(RIDER), rider, 2.0)
		if t > 4.6:
			# Back in the saddle.
			remove_child(rider)
			visual.add_child(rider)
			rider.position = entry.seat
			rider.rotation = Vector3.ZERO
			Character.sit(mover.rider, 1.22, 1.20, 0.60, 0.70, 0.30)
			visual.rotation.z = 0.0
			mover.off = false
			_tumbled.erase(entry)


func _rolling(delta: float) -> void:
	for entry in _shoved.duplicate():
		var node: Node3D = entry.node
		if not is_instance_valid(node):
			_shoved.erase(entry)
			continue
		entry.t += delta
		node.drive(0.0, 0.0, false, delta)
		if (entry.t > 0.6 and node.velocity.length() < 0.6) or entry.t > 5.0:
			node.velocity = Vector3.ZERO
			vehicles.park(node)
			_shoved.erase(entry)


func update(driving: bool, car: Node3D, delta: float) -> void:
	contacts(driving, car)
	_people(delta)
	_fallers(delta)
	_rolling(delta)
