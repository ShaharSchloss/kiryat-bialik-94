extends Node
## Football on the pitch and basketball on the court with the students. Walk in
## and they pass you the ball; the action button kicks or shoots.

const Character := preload("res://scripts/character.gd")
const CampusBuilder := preload("res://scripts/campus_builder.gd")

const FOOTBALL := 0
const BASKETBALL := 1
const GRAVITY := 11.0
## Walk-in areas [x0, x1, z0, z1]; the ball stays inside them.
const AREAS := [[-111.0, -65.0, -166.0, -88.0], [-36.5, -9.5, -133.5, -92.5]]
const RADIUS := [0.14, 0.13]
const HOOPS := [Vector3(-23.0, 3.05, -125.425), Vector3(-23.0, 3.05, -100.575)]
## Goal mouths: z of the line, and which way is into the net. Centred on x -88.
const GOALS := [[-163.0, -1.0], [-91.0, 1.0]]
const GOAL_X := -88.0
const GOAL_HALF := 3.66

var students: Node3D
## Which game is on, -1 when none.
var sport := -1
var holding := false
var score := [0, 0]
var flash := ""

var _rng := RandomNumberGenerator.new()
var _ball: MeshInstance3D
var _pair: Array = []
var _homes: Array = []
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _flash_left := 0.0
var _carry_wait := 0.0  # time a student has had the ball
var _carrier := -1
var _no_catch := 0.0  # just after a kick the ball cannot be picked up again
var _phase := [0.0, 0.0]
var _keeper_goal := 1
var _dribble := 0.0
var _shot := false


func _ready() -> void:
	_rng.randomize()


func label() -> String:
	return "בעיטה" if sport == FOOTBALL else "זריקה"


func score_text() -> String:
	if sport < 0:
		return ""
	return ("כדורגל · שערים: %d" if sport == FOOTBALL else "כדורסל · סלים: %d") % score[sport]


static func _inside(area: Array, at: Vector3, margin := 0.0) -> bool:
	return at.x > area[0] - margin and at.x < area[1] + margin and at.z > area[2] - margin and at.z < area[3] + margin


func _start(which: int) -> void:
	sport = which
	holding = false
	_shot = false
	_pair = students.take_players(which)
	_ball = students.ball_of(which)
	_homes = []
	for person in _pair:
		_homes.append(person.root.position)
	_pos = _ball.position
	_vel = Vector3.ZERO
	_carrier = 0
	_carry_wait = 0.0


func stop() -> void:
	if sport < 0:
		return
	for i in _pair.size():
		var person: Dictionary = _pair[i]
		person.root.position = _homes[i]
		Character.swing(person, 0.0, 0.0)
	students.release_players(sport)
	sport = -1
	holding = false
	flash = ""


## The player kicks or shoots, towards where they are facing.
func strike(player: Node3D) -> void:
	if not holding:
		return
	holding = false
	_no_catch = 0.7
	_shot = true
	var facing := -player.global_transform.basis.z
	facing.y = 0.0
	facing = facing.normalized()
	if sport == BASKETBALL:
		var hoop := _hoop_for(player.global_position, facing)
		var flat := Vector2(hoop.x - _pos.x, hoop.z - _pos.z).length()
		if flat < 10.0:
			# Aim at the ring; the further away, the wider the spread.
			var spread := 0.035 + flat * 0.026
			var aim := hoop + Vector3(_rng.randfn(0.0, spread), 0.0, _rng.randfn(0.0, spread))
			_vel = _lob(_pos, aim, 0.75 + flat * 0.05)
			return
		_vel = facing * 8.0 + Vector3(0, 4.5, 0)
		return
	var goal: Array = GOALS[0] if facing.z < 0.0 else GOALS[1]
	var mouth := Vector3(GOAL_X, 0.0, goal[0])
	var to := mouth - _pos
	to.y = 0.0
	if to.length() < 32.0 and facing.angle_to(to.normalized()) < deg_to_rad(38.0):
		mouth.x += _rng.randf_range(-GOAL_HALF, GOAL_HALF) * 1.08
		var line := mouth - _pos
		line.y = 0.0
		_vel = line.normalized() * 17.0 + Vector3(0, _rng.randf_range(1.5, 4.2), 0)
	else:
		_vel = facing * 14.0 + Vector3(0, 3.5, 0)


## The velocity that carries the ball from `from` to `to` in `time` seconds.
static func _lob(from: Vector3, to: Vector3, time: float) -> Vector3:
	var v := (to - from) / time
	v.y += GRAVITY * time * 0.5
	return v


func _hoop_for(at: Vector3, facing: Vector3) -> Vector3:
	var best: Vector3 = HOOPS[0]
	var rating := INF
	for hoop in HOOPS:
		var to: Vector3 = hoop - at
		to.y = 0.0
		var value := to.length() + facing.angle_to(to.normalized()) * 6.0
		if value < rating:
			rating = value
			best = hoop
	return best


func _cheer(text: String) -> void:
	flash = text
	_flash_left = 2.0


func update(player: Node3D, driving: bool, delta: float) -> void:
	var at := player.global_position
	if sport >= 0 and (driving or not _inside(AREAS[sport], at, 2.5)):
		stop()
	if sport < 0:
		if driving or at.y > 1.5:
			return
		for which in [FOOTBALL, BASKETBALL]:
			if _inside(AREAS[which], at):
				_start(which)
				break
		if sport < 0:
			return
	_flash_left -= delta
	if _flash_left <= 0.0:
		flash = ""
	_no_catch -= delta
	if holding:
		_carried(player, delta)
	else:
		_free(player, delta)
	_move_students(at, delta)
	_ball.position = _pos
	_ball.rotate_x(_vel.length() * delta * 4.0)


## In the player's feet, or bouncing at their hand.
func _carried(player: Node3D, delta: float) -> void:
	var basis := player.global_transform.basis
	var ahead := -basis.z
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_dribble += delta * (2.0 + speed)
	if sport == FOOTBALL:
		var reach := 0.62 + 0.18 * absf(sin(_dribble * 2.2)) * clampf(speed / 3.0, 0.0, 1.0)
		_pos = player.global_position + ahead * reach
		_pos.y = RADIUS[sport] + 0.03
	else:
		_pos = player.global_position + ahead * 0.42 + basis.x * 0.30
		_pos.y = RADIUS[sport] + absf(sin(_dribble * 1.9)) * 0.86
	_vel = player.velocity


func _free(player: Node3D, delta: float) -> void:
	var at := player.global_position
	if _carrier >= 0:
		var holder: Node3D = _pair[_carrier].root
		var to := at - holder.position
		to.y = 0.0
		_pos = holder.position + to.normalized() * 0.42
		_pos.y = 1.05 if sport == BASKETBALL else RADIUS[sport] + 0.03
		_carry_wait += delta
		if _carry_wait > 1.1 and to.length() < 45.0:
			# A pass to the player's feet or hands.
			var aim := at + Vector3(0, 0.95 if sport == BASKETBALL else 0.15, 0)
			_vel = _lob(_pos, aim, clampf(to.length() / 11.0, 0.45, 2.2))
			_carrier = -1
			_shot = false
			_no_catch = 0.0
		return

	# Worked out in sixtieths whatever the tick rate, so that a kick or a shot
	# flies as it always did.
	var steps := maxi(ceili(delta * 60.0 - 0.01), 1)
	var step := delta / steps
	for i in steps:
		var before := _pos
		_vel.y -= GRAVITY * step
		_pos += _vel * step
		var floor_y: float = RADIUS[sport] + 0.02
		if _pos.y < floor_y:
			_pos.y = floor_y
			if _vel.y < -1.2:
				_vel.y = -_vel.y * 0.55
			else:
				_vel.y = 0.0
			var roll := exp(-(1.1 if sport == FOOTBALL else 1.6) * step)
			_vel.x *= roll
			_vel.z *= roll

		if sport == FOOTBALL:
			_keeper(before, step)
		else:
			_rings(before)
		_keep_inside()

		# Picked up by the player.
		if _no_catch <= 0.0 and Vector2(_pos.x - at.x, _pos.z - at.z).length() < 1.05 and _pos.y < at.y + 1.7:
			holding = true
			_shot = false
			return


func _keep_inside() -> void:
	var area: Array = AREAS[sport]
	if _pos.x < area[0] + 0.3 or _pos.x > area[1] - 0.3:
		_pos.x = clampf(_pos.x, area[0] + 0.3, area[1] - 0.3)
		_vel.x = -_vel.x * 0.5
	if _pos.z < area[2] + 0.3 or _pos.z > area[3] - 0.3:
		_pos.z = clampf(_pos.z, area[2] + 0.3, area[3] - 0.3)
		_vel.z = -_vel.z * 0.5


## Through a ring from above scores; the backboard sends the ball back.
func _rings(before: Vector3) -> void:
	for i in HOOPS.size():
		var hoop: Vector3 = HOOPS[i]
		if before.y >= hoop.y and _pos.y < hoop.y:
			var k := (before.y - hoop.y) / maxf(before.y - _pos.y, 0.0001)
			var cross := before.lerp(_pos, k)
			var miss := Vector2(cross.x - hoop.x, cross.z - hoop.z).length()
			if miss < 0.23 and _shot:
				score[sport] += 1
				_cheer("סל!")
				_shot = false
				_vel = Vector3(0, -2.0, 0)
				_pos.x = hoop.x
				_pos.z = hoop.z
			elif miss < 0.38:  # off the ring
				_vel = Vector3((cross.x - hoop.x) * 7.0, 3.0, (cross.z - hoop.z) * 7.0)
				_pos.y = hoop.y
		var board := hoop.z + (-0.375 if i == 0 else 0.375)
		if (before.z - board) * (_pos.z - board) < 0.0 and absf(_pos.x - hoop.x) < 0.9 \
				and _pos.y > 2.82 and _pos.y < 3.9:
			_pos.z = before.z
			_vel.z = -_vel.z * 0.45


func _keeper(before: Vector3, delta: float) -> void:
	var goal: Array = GOALS[_keeper_goal]
	var keeper: Node3D = _pair[1].root
	var near := Vector2(_pos.x - keeper.position.x, _pos.z - keeper.position.z).length()
	if _shot and near < 0.85 and _pos.y < 2.1:
		_vel = Vector3(_rng.randf_range(-3.0, 3.0), 3.0, -goal[1] * 6.0)
		_shot = false
		_cheer("נהדף!")
		return
	for g in GOALS:
		var line: float = g[0]
		if (before.z - line) * (_pos.z - line) <= 0.0 and before.z != _pos.z:
			if absf(_pos.x - GOAL_X) < GOAL_HALF and _pos.y < 2.44:
				if _shot:
					score[sport] += 1
					_cheer("גול!")
					_shot = false
				# The net stops it.
				_pos.z = line + g[1] * 0.9
				_vel = Vector3.ZERO
				_carrier = 1
				_carry_wait = -0.8


func _walk_to(i: int, goal: Vector3, speed: float, look_at: Vector3, delta: float) -> void:
	var person: Dictionary = _pair[i]
	var root: Node3D = person.root
	var to := goal - root.position
	to.y = 0.0
	var step := speed * delta
	var moving := to.length() > maxf(step, 0.12)
	if moving:
		root.position += to.normalized() * step
		_phase[i] += step * 3.2
		Character.swing(person, _phase[i], 0.95 if speed > 3.0 else 0.55)
	else:
		Character.swing(person, 0.0, 0.0)
		to = look_at - root.position
	if to.length() > 0.05:
		root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.z), 9.0 * delta)


func _move_students(at: Vector3, delta: float) -> void:
	var loose := not holding and _carrier < 0
	if sport == FOOTBALL:
		# One keeps the goal nearer to the player, one fetches and passes.
		_keeper_goal = 0 if at.z < -127.0 else 1
		var goal: Array = GOALS[_keeper_goal]
		var post := Vector3(clampf(_pos.x, GOAL_X - 2.8, GOAL_X + 2.8), 0.0, goal[0] - goal[1] * 0.7)
		var far: bool = (_pair[1].root.position as Vector3).distance_to(post) > 8.0
		_walk_to(1, post, 7.0 if far else 3.1, _pos, delta)
		var slow := Vector2(_vel.x, _vel.z).length() < 6.0
		var fetch: bool = loose and slow and at.distance_to(_pos) > 4.0
		var spot := Vector3(clampf(at.x + 7.0 * (1.0 if at.x < GOAL_X else -1.0), -107.0, -69.0), 0.0, at.z)
		if _carrier == 1:  # the keeper throws it out after a goal
			spot = (_pair[0].root as Node3D).position
		_walk_to(0, _pos if fetch else spot, 5.2 if fetch else 3.0, at, delta)
		if fetch and (_pair[0].root.position as Vector3).distance_to(_pos) < 0.7:
			_take(0)
	else:
		var nearest := 0
		if (_pair[1].root.position as Vector3).distance_to(_pos) < (_pair[0].root.position as Vector3).distance_to(_pos):
			nearest = 1
		var fetch: bool = loose and _pos.y < 1.3 and Vector2(_vel.x, _vel.z).length() < 6.0 and at.distance_to(_pos) > 3.0
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var spot := Vector3(clampf(-23.0 + side * 5.0, -35.0, -11.0), 0.0, clampf(at.z + side * 3.0, -130.0, -96.0))
			var chase := fetch and i == nearest
			_walk_to(i, _pos if chase else spot, 4.6 if chase else 2.6, at, delta)
			if chase and (_pair[i].root.position as Vector3).distance_to(Vector3(_pos.x, 0.0, _pos.z)) < 0.7:
				_take(i)


func _take(i: int) -> void:
	_carrier = i
	_carry_wait = 0.0
	_vel = Vector3.ZERO
	_shot = false
