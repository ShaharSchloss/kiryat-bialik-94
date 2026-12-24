extends Node3D
## Five against five on the school pitch, seen from the stand side as on a
## broadcast: pass, through ball, a shot that builds up while the button is held,
## tackles, and control that moves to whoever of yours is nearest the ball. The
## teams, kits and rules are our own.

const Character := preload("res://scripts/character.gd")

## The pitch: centre, half width (along x) and half length (along z).
const MID := Vector2(-145.0, -58.0)
const HALF_W := 21.0
const HALF_L := 36.0
const GOAL_HALF := 3.66
const BAR := 2.44
const BALL_R := 0.14
const GRAVITY := 11.0
const ROLL := 0.9  # how fast a rolling ball loses speed
const SECONDS := 180.0
const YOURS := 0  # attacks towards -z
const THEIRS := 1
## Where each stands, as [across, up the pitch from their own goal] in metres.
const SHAPE := [[0.0, 1.2], [0.0, 17.0], [-11.0, 30.0], [11.0, 30.0], [0.0, 46.0]]
const SHIRTS := [Color(0.08, 0.22, 0.68), Color(0.72, 0.08, 0.08)]
const KEEPERS := [Color(0.93, 0.72, 0.05), Color(0.08, 0.52, 0.22)]

var active := false
var over := false
var flash := ""
var score := [0, 0]
var clock := SECONDS
## Which of your players has the stick.
var controlled := 4

var men: Array = []  # 10 players: 0-4 yours, 5-9 theirs; the first of each keeps goal
var owner_of_ball := -1
var ball: MeshInstance3D
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _last_team := YOURS
var _no_catch := {}  # man -> seconds before he can touch the ball again
var _wait := 0.0  # a pause after a goal or before a restart
var _restart := {}  # {team, at, keeper}
var _flash_left := 0.0
var _charging := -1.0
var _switch_wait := 0.0
## After a kick-off or a restart the other side stands off for a moment.
var _calm := 0.0
var _calm_team := YOURS
var _rng := RandomNumberGenerator.new()
var _marker: MeshInstance3D
var _built := false


func _ready() -> void:
	_rng.randomize()
	visible = false


func _build() -> void:
	_built = true
	for i in 10:
		var team := i / 5
		var keeper := i % 5 == 0
		var look := {"shirt": KEEPERS[team] if keeper else SHIRTS[team], "top": 1, "bottom": 2,
			"pants": Color(0.92, 0.92, 0.90) if team == YOURS else Color(0.08, 0.08, 0.10),
			"shoes": 2, "shoe": Color(0.08, 0.08, 0.09), "bag": null, "face": [0, 1, 4, 5][i % 4],
			"hair_style": [0, 1, 10, 2, 1][i % 5], "hair": [Color(0.08, 0.06, 0.05), Color(0.25, 0.15, 0.08), Color(0.55, 0.38, 0.18)][i % 3],
			"skin": [Color(0.80, 0.56, 0.40), Color(0.67, 0.44, 0.29), Color(0.88, 0.66, 0.50), Color(0.45, 0.28, 0.17)][i % 4],
			"height": 1.0 + (i % 3) * 0.02}
		var parts := Character.make(look, true)
		Character.set_range(parts, 90.0)
		# Seen from the stand, and only ten of them: keep their shadows.
		(parts.far as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(parts.root)
		men.append({"parts": parts, "node": parts.root, "team": team, "slot": i % 5, "keeper": keeper,
			"phase": 0.0, "busy": 0.0, "react": 0.0, "lunge": Vector3.ZERO, "speed": 0.0, "think": _rng.randf()})
	ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BALL_R
	sphere.height = BALL_R * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	ball.mesh = sphere
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.94, 0.94, 0.90)
	white.emission_enabled = true
	white.emission = Color(0.25, 0.25, 0.22)
	ball.material_override = white
	add_child(ball)
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.72
	ring.rings = 24
	ring.ring_segments = 4
	_marker.mesh = ring
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(1.0, 0.86, 0.1)
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = yellow
	_marker.scale.y = 0.2
	add_child(_marker)


func start() -> void:
	if not _built:
		_build()
	active = true
	visible = true
	restart()


func restart() -> void:
	score = [0, 0]
	clock = SECONDS
	over = false
	_kickoff(YOURS)
	_say("בהצלחה!", 1.5)


func stop() -> void:
	active = false
	visible = false
	over = false
	flash = ""
	_charging = -1.0


func _say(text: String, seconds := 1.8) -> void:
	flash = text
	_flash_left = seconds


func score_text() -> String:
	var left := int(ceil(clock))
	return "אתם %d  ·  %d יריב  ·  %d:%02d" % [score[YOURS], score[THEIRS], left / 60, left % 60]


## Which buttons to offer: with the ball or without it.
func buttons() -> Array:
	if over:
		return ["שוב"]
	if _your_ball():
		return ["בעיטה", "מסירה", "עומק"]
	return ["תיקול", "החלפה"]


func power() -> float:
	return clampf(_charging / 0.9, 0.0, 1.0) if _charging >= 0.0 else 0.0


func _your_ball() -> bool:
	return owner_of_ball >= 0 and men[owner_of_ball].team == YOURS


# ---------------------------------------------------------------- the pitch

## +1 for the side attacking towards -z, -1 for the other.
static func _way(team: int) -> float:
	return -1.0 if team == YOURS else 1.0


func _goal_of(team: int) -> Vector3:  # the goal `team` defends
	return Vector3(MID.x, 0, MID.y - _way(team) * HALF_L)


func _spot(team: int, across: float, up: float) -> Vector3:
	return Vector3(MID.x + across * -_way(team), 0, MID.y - _way(team) * HALF_L + _way(team) * up)


func _keep(at: Vector3) -> Vector3:
	return Vector3(clampf(at.x, MID.x - HALF_W - 1.0, MID.x + HALF_W + 1.0), at.y,
		clampf(at.z, MID.y - HALF_L - 0.5, MID.y + HALF_L + 0.5))


func _kickoff(team: int) -> void:
	_pos = Vector3(MID.x, BALL_R, MID.y)
	_vel = Vector3.ZERO
	owner_of_ball = -1
	_restart = {}
	_wait = 0.0
	_no_catch.clear()
	_charging = -1.0
	for i in 10:
		var man: Dictionary = men[i]
		var shape: Array = SHAPE[man.slot]
		var at := _spot(man.team, shape[0], minf(shape[1], HALF_L - 3.0))
		if man.team == team and man.slot == 4:
			at = _pos + Vector3(0, 0, -_way(team) * 0.6)
			at.y = 0.0
		man.node.position = at
		man.node.rotation = Vector3(0, 0.0 if man.team == YOURS else PI, 0)
		man.busy = 0.0
		man.lunge = Vector3.ZERO
		Character.swing(man.parts, 0.0, 0.0)
		man.node.reset_physics_interpolation()
	ball.position = _pos
	ball.reset_physics_interpolation()
	owner_of_ball = (0 if team == YOURS else 5) + 4
	controlled = 4
	_calm = 2.5
	_calm_team = team


# ---------------------------------------------------------------- the buttons

## `name` is the label of the button pressed; `stick` the joystick, camera-wise.
func press(name: String, stick: Vector2) -> void:
	if not active:
		return
	if over:
		if name == "שוב":
			restart()
		return
	if _wait > 0.0:
		return
	var man: Dictionary = men[controlled]
	match name:
		"בעיטה":
			if owner_of_ball == controlled:
				_charging = 0.0
		"מסירה":
			if owner_of_ball == controlled:
				_pass(controlled, _aim(controlled, stick), false)
		"עומק":
			if owner_of_ball == controlled:
				_pass(controlled, _aim(controlled, stick), true)
		"תיקול":
			if man.busy <= 0.0:
				_tackle(controlled)
		"החלפה":
			_switch(true)


func release(name: String, stick: Vector2) -> void:
	if active and name == "בעיטה" and _charging >= 0.0:
		if owner_of_ball == controlled:
			_shoot(controlled, power(), _stick_world(stick).x)
		_charging = -1.0


## The joystick in the world: the camera looks across the pitch towards -x.
static func _stick_world(stick: Vector2) -> Vector3:
	return Vector3(stick.y, 0.0, -stick.x)


func _aim(index: int, stick: Vector2) -> Vector3:
	if stick.length() > 0.3:
		return _stick_world(stick).normalized()
	return -(men[index].node as Node3D).global_transform.basis.z


## The team-mate best placed in the direction aimed.
func _target(index: int, aim: Vector3) -> int:
	var man: Dictionary = men[index]
	var from: Vector3 = man.node.position
	var best := -1
	var rating := INF
	for j in 10:
		var other: Dictionary = men[j]
		if j == index or other.team != man.team or other.keeper:
			continue
		var to: Vector3 = other.node.position - from
		var value := aim.angle_to(to.normalized()) * 14.0 + to.length() * 0.35
		if _crowded(other.node.position, man.team) < 2.0:
			value += 5.0
		if value < rating:
			rating = value
			best = j
	return best


func _pass(index: int, aim: Vector3, through: bool) -> void:
	var mate := _target(index, aim)
	if mate < 0:
		return
	var man: Dictionary = men[index]
	var target: Vector3 = men[mate].node.position
	if through:  # into the space ahead of him
		target += Vector3(0, 0, _way(man.team) * 8.0)
		target = _keep(target)
		men[mate].run_to = target
		men[mate].run = 2.0
	var to := target - _pos
	to.y = 0.0
	var far := to.length()
	var spread := _rng.randfn(0.0, 0.018 if man.team == YOURS else 0.045)
	_release_ball(index, to.normalized().rotated(Vector3.UP, spread) * (far * ROLL + 5.0) + Vector3(0, 0.6, 0))


func _shoot(index: int, strength: float, lean: float) -> void:
	var man: Dictionary = men[index]
	var goal := _goal_of(1 - man.team)
	# The stick picks the corner; otherwise the far side from the keeper.
	var keeper: Node3D = men[(1 - man.team) * 5].node
	var side := clampf(lean * 1.6, -1.0, 1.0)
	if absf(side) < 0.25:
		side = -0.8 if keeper.position.x > MID.x else 0.8
	var mouth := goal + Vector3(side * (GOAL_HALF - 0.35), 0, 0)
	var to := mouth - _pos
	to.y = 0.0
	var speed := 15.0 + strength * 12.0
	var wild := 0.015 + maxf(strength - 0.75, 0.0) * 0.12 + to.length() * 0.0012
	if _crowded(man.node.position, man.team) < 1.8:  # shooting under pressure
		wild += 0.035
	var line := to.normalized().rotated(Vector3.UP, _rng.randfn(0.0, wild))
	var lift := 0.8 + strength * strength * 4.2 + _rng.randfn(0.0, 0.4)
	_release_ball(index, line * speed + Vector3(0, lift, 0))


func _release_ball(index: int, velocity: Vector3) -> void:
	owner_of_ball = -1
	_vel = velocity
	_calm = 0.0
	_last_team = men[index].team
	_no_catch[index] = 0.5


## A lunge at the ball: it wins it or leaves him off balance.
func _tackle(index: int) -> void:
	var man: Dictionary = men[index]
	var to: Vector3 = _pos - man.node.position
	to.y = 0.0
	var way := to.normalized() if to.length() < 4.0 else -(man.node as Node3D).global_transform.basis.z
	man.lunge = way * 8.0
	man.busy = 0.75
	man.hunting = 0.3


func _switch(manual := false) -> void:
	if _your_ball():
		controlled = owner_of_ball
		return
	if not manual and _switch_wait > 0.0:
		return
	var best := -1
	var gap := INF
	for i in range(1, 5):
		var d: float = (men[i].node.position as Vector3).distance_to(_pos + _vel * 0.3)
		if manual and i == controlled:
			continue
		if d < gap:
			gap = d
			best = i
	if best < 0 or best == controlled:
		return
	if manual or (men[controlled].node.position as Vector3).distance_to(_pos) > gap + 2.5 or controlled == 0:
		controlled = best
		_switch_wait = 0.7


# ---------------------------------------------------------------- play

func _crowded(at: Vector3, team: int) -> float:
	var gap := INF
	for other in men:
		if other.team != team:
			gap = minf(gap, (other.node.position as Vector3).distance_to(at))
	return gap


func _nearest(team: int, at: Vector3, except := -1) -> int:
	var best := -1
	var gap := INF
	for i in 10:
		if i != except and men[i].team == team and not men[i].keeper and men[i].busy <= 0.0:
			var d: float = (men[i].node.position as Vector3).distance_to(at)
			if d < gap:
				gap = d
				best = i
	return best


## Where a man without the stick wants to be, and how fast he goes there.
func _plan(i: int, delta: float) -> Array:
	var man: Dictionary = men[i]
	var node: Node3D = man.node
	var team: int = man.team
	var way := _way(team)
	if man.keeper:
		var goal := _goal_of(team)
		var post := goal + Vector3(clampf(_pos.x - MID.x, -3.0, 3.0), 0, way * 1.0)
		var close := _pos.distance_to(goal) < 11.0 and owner_of_ball < 0 and _vel.length() < 9.0
		if owner_of_ball == i:
			man.think -= delta
			if man.think <= 0.0:
				_pass(i, Vector3(0, 0, way), false)
				man.think = 1.0
			return [node.position, 0.0]
		man.think = 1.0
		# A shot: a moment to see it, then across to where it will arrive.
		if owner_of_ball < 0 and _vel.z * way < -9.0:
			man.react += delta
			if man.react < 0.15:
				return [node.position, 0.0]
			var time := absf((goal.z - _pos.z) / _vel.z)
			return [goal + Vector3(clampf(_pos.x + _vel.x * time - MID.x, -3.6, 3.6), 0, way * 0.8), 4.5]
		man.react = 0.0
		return [_pos if close else post, 4.5]
	if man.get("run", 0.0) > 0.0:
		man.run -= delta
		return [man.run_to, 6.6]
	var holder: int = owner_of_ball
	if holder == i:
		return _carry(i, delta)
	if _calm > 0.0 and team != _calm_team:
		return [node.position, 0.0]
	var shape: Array = SHAPE[man.slot]
	var home := _spot(team, shape[0], shape[1])
	# The whole side moves with the ball.
	home.z += (_pos.z - MID.y) * 0.5
	home.x += (_pos.x - MID.x) * 0.25
	if holder >= 0 and men[holder].team == team:
		home.z += way * 7.0
	# A team-mate goes for the ball as well as the man with the stick.
	var mine := _nearest(team, _pos, controlled if team == YOURS else -1)
	if (holder < 0 or men[holder].team != team) and i == mine:
		return [_pos + _vel * 0.25, 5.6]
	# The other side sends a second man to get between your ball and the goal.
	if team == THEIRS and holder >= 0 and men[holder].team == YOURS and i == _nearest(team, _pos, mine):
		return [_pos + (_goal_of(team) - _pos).normalized() * 3.5, 5.4]
	if holder >= 0 and men[holder].team != team and man.slot == 1:
		# The last defender stays between the ball and the goal.
		home = _pos.lerp(_goal_of(team), 0.45)
	return [_keep(home), 4.6]


## A computer player with the ball: shoot, pass or run at goal.
func _carry(i: int, delta: float) -> Array:
	var man: Dictionary = men[i]
	var node: Node3D = man.node
	var goal := _goal_of(1 - man.team)
	var from_goal := node.position.distance_to(goal)
	var pressed := _crowded(node.position, man.team)
	man.think -= delta
	if man.think <= 0.0:
		man.think = _rng.randf_range(0.35, 0.8)
		if from_goal < 18.0 and (_rng.randf() < 0.55 or from_goal < 10.0):
			_shoot(i, _rng.randf_range(0.4, 0.8), _rng.randf_range(-0.7, 0.7))
			return [node.position, 0.0]
		if pressed < 2.6 and _rng.randf() < 0.65:
			_pass(i, (goal - node.position).normalized(), _rng.randf() < 0.3)
			return [node.position, 0.0]
	# Round whoever is in the way.
	var aim := goal + Vector3(clampf(node.position.x - MID.x, -5.0, 5.0), 0, 0)
	var way := (aim - node.position).normalized()
	for other in men:
		if other.team != man.team:
			var to: Vector3 = other.node.position - node.position
			if to.length() < 3.0 and way.angle_to(to) < 0.9:
				var side := way.cross(Vector3.UP)
				way = (way + side * (-1.0 if side.dot(to) > 0.0 else 1.0)).normalized()
	return [_keep(node.position + way * 3.0), 4.9 if man.team == THEIRS else 5.2]


func _move(i: int, stick: Vector2, sprint: bool, delta: float) -> void:
	var man: Dictionary = men[i]
	var node: Node3D = man.node
	if man.busy > 0.0:
		man.busy -= delta
		node.position = _keep(node.position + man.lunge * delta)
		man.lunge *= exp(-5.0 * delta)
		# Down low in the slide, then back up.
		node.rotation.x = clampf((man.busy - 0.35) * 2.5, 0.0, 1.0) * -0.9
		if man.get("hunting", 0.0) > 0.0:
			man.hunting -= delta
			var reach: float = Vector2(_pos.x - node.position.x, _pos.z - node.position.z).length()
			if reach < 1.0 and _pos.y < 0.9 and owner_of_ball != i \
					and (owner_of_ball < 0 or men[owner_of_ball].team != man.team):
				if owner_of_ball >= 0:
					_no_catch[owner_of_ball] = 0.8
				_last_team = man.team
				man.hunting = 0.0
				if _rng.randf() < 0.6:  # comes away with it
					owner_of_ball = i
					man.think = 0.5
				else:
					_vel = -node.global_transform.basis.z * 7.0 + Vector3(0, 0.8, 0)
					owner_of_ball = -1
		if man.busy <= 0.0:
			node.rotation.x = 0.0
		return
	var goal := node.position
	var speed := 0.0
	# A keeper does not hold on for ever, even with your stick on him.
	if man.keeper and owner_of_ball == i:
		man.held = man.get("held", 0.0) + delta
		if man.held > 4.0:
			_pass(i, Vector3(0, 0, _way(man.team)), false)
			man.held = 0.0
			return
	else:
		man.held = 0.0
	if i == controlled and not over:
		var dir := _stick_world(stick)
		if dir.length() > 0.12:
			speed = (7.0 if sprint else 5.2) * minf(dir.length(), 1.0)
			goal = node.position + dir.normalized() * 2.0
	else:
		var plan := _plan(i, delta)
		goal = plan[0]
		speed = plan[1]
	var to := goal - node.position
	to.y = 0.0
	var step := speed * delta
	var moving := speed > 0.0 and to.length() > maxf(step, 0.15)
	if moving:
		node.position = _keep(node.position + to.normalized() * step)
		man.phase += step * 3.0
		Character.swing(man.parts, man.phase, 0.95 if speed > 4.0 else 0.6)
	else:
		Character.swing(man.parts, 0.0, 0.0)
	var face := to if moving else _pos - node.position
	face.y = 0.0
	if face.length() > 0.1:
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-face.x, -face.z), 12.0 * delta)


## No two in the same place.
func _apart() -> void:
	for i in 10:
		for j in range(i + 1, 10):
			var a: Node3D = men[i].node
			var b: Node3D = men[j].node
			var gap := b.position - a.position
			gap.y = 0.0
			var d := gap.length()
			if d < 0.75 and d > 0.001:
				var push := gap / d * (0.75 - d) * 0.5
				a.position -= push
				b.position += push


func _ball_step(delta: float) -> void:
	if owner_of_ball >= 0:
		var man: Dictionary = men[owner_of_ball]
		var ahead: Vector3 = -(man.node as Node3D).global_transform.basis.z
		_pos = man.node.position + ahead * (0.55 + 0.15 * absf(sin(man.phase * 1.5)))
		_pos.y = BALL_R
		_vel = Vector3.ZERO
		if man.keeper:
			_pos.y = 1.0
		# The computer goes in for the ball when close.
		for j in 10:
			var other: Dictionary = men[j]
			if other.team == man.team or other.keeper or j == controlled or other.busy > 0.0 or man.keeper:
				continue
			if _calm > 0.0 and other.team != _calm_team:
				continue
			var keen := 2.4 if other.team == THEIRS else 0.8
			if (other.node.position as Vector3).distance_to(_pos) < 1.7 and _rng.randf() < keen * delta:
				_tackle(j)
		return
	# Worked out in sixtieths whatever the tick rate, so that a kick or a shot
	# flies as it always did.
	var steps := maxi(ceili(delta * 60.0 - 0.01), 1)
	for i in steps:
		if owner_of_ball >= 0 or _wait > 0.0:
			break
		_flight(delta / steps)


## A loose ball, one step.
func _flight(delta: float) -> void:
	var before := _pos
	_vel.y -= GRAVITY * delta
	_pos += _vel * delta
	if _pos.y < BALL_R:
		_pos.y = BALL_R
		if _vel.y < -1.5:
			_vel.y = -_vel.y * 0.45
		else:
			_vel.y = 0.0
		var keep := exp(-ROLL * delta)
		_vel.x *= keep
		_vel.z *= keep
	_keepers_hands(delta)
	if _goal_line(before):
		return
	_first_touch()


func _keepers_hands(_delta: float) -> void:
	for k in [0, 5]:
		var man: Dictionary = men[k]
		if _no_catch.get(k, 0.0) > 0.0 or owner_of_ball >= 0:
			continue
		var at: Vector3 = man.node.position
		if Vector2(_pos.x - at.x, _pos.z - at.z).length() < 1.3 and _pos.y < 2.3:
			var speed := _vel.length()
			# The harder it comes, the less likely he holds it.
			var chance := clampf(1.25 - speed * 0.03, 0.3, 1.0)
			if _rng.randf() < chance:
				owner_of_ball = k
				man.think = 1.1
				_last_team = man.team
				if speed > 10.0:
					_say("הצלה!", 1.0)
			else:
				_vel = Vector3(_rng.randf_range(-6.0, 6.0), 3.0, _way(man.team) * speed * 0.35)
				_no_catch[k] = 0.6
				_last_team = man.team
				_say("הדף!", 1.0)


## A goal, or out of play.
func _goal_line(before: Vector3) -> bool:
	for team in 2:
		var line := _goal_of(team).z  # the goal `team` defends
		if (before.z - line) * (_pos.z - line) <= 0.0 and before.z != _pos.z:
			if absf(_pos.x - MID.x) < GOAL_HALF and _pos.y < BAR:
				score[1 - team] += 1
				_say("גול!" if team == THEIRS else "גול ליריב", 2.0)
				_vel = Vector3.ZERO
				_pos.z = line - _way(team) * 1.0
				_restart = {"kickoff": team}
				_wait = 2.2
				return true
			# Over the line: the keeper's ball.
			_restart = {"team": team, "at": _goal_of(team) + Vector3(0, BALL_R, _way(team) * 5.0), "keeper": true}
			_say("החוצה", 1.0)
			_wait = 1.0
			_vel = Vector3.ZERO
			return true
	if absf(_pos.x - MID.x) > HALF_W:
		var spot := Vector3(MID.x + signf(_pos.x - MID.x) * (HALF_W - 0.3), BALL_R, clampf(_pos.z, MID.y - HALF_L + 1.0, MID.y + HALF_L - 1.0))
		_restart = {"team": 1 - _last_team, "at": spot, "keeper": false}
		_say("חוץ", 1.0)
		_wait = 0.9
		_pos = spot
		_vel = Vector3.ZERO
		return true
	return false


func _first_touch() -> void:
	var best := -1
	var gap := 0.85
	for i in 10:
		if _no_catch.get(i, 0.0) > 0.0 or men[i].busy > 0.0:
			continue
		var at: Vector3 = men[i].node.position
		var d := Vector2(_pos.x - at.x, _pos.z - at.z).length()
		if d < gap and _pos.y < 1.3:
			gap = d
			best = i
	if best >= 0:
		# A very hard ball bounces off instead of sticking.
		if _vel.length() > 21.0 and not men[best].keeper:
			_vel = -_vel * 0.25
			_no_catch[best] = 0.4
			return
		owner_of_ball = best
		_last_team = men[best].team
		men[best].think = _rng.randf_range(0.3, 0.7)
		men[best].erase("run")


func _resume() -> void:
	if _restart.has("kickoff"):
		_kickoff(_restart.kickoff)
		return
	var team: int = _restart.team
	var taker: int = team * 5 if _restart.keeper else _nearest(team, _restart.at)
	if taker < 0:
		taker = team * 5 + 1
	_pos = _restart.at
	var node: Node3D = men[taker].node
	node.position = Vector3(_pos.x, 0, _pos.z + -_way(team) * 0.5)
	node.rotation = Vector3(0, atan2(-(MID.x - _pos.x), -(MID.y - _pos.z)), 0)
	node.reset_physics_interpolation()
	ball.position = _pos
	ball.reset_physics_interpolation()
	men[taker].busy = 0.0
	men[taker].think = 0.9
	owner_of_ball = taker
	_restart = {}
	_calm = 1.5
	_calm_team = team


# ---------------------------------------------------------------- each frame

func update(stick: Vector2, sprint: bool, delta: float) -> void:
	_flash_left -= delta
	if _flash_left <= 0.0:
		flash = ""
	_switch_wait -= delta
	_calm -= delta
	for key in _no_catch.keys():
		_no_catch[key] -= delta
		if _no_catch[key] <= 0.0:
			_no_catch.erase(key)
	if _charging >= 0.0:
		_charging += delta
		if owner_of_ball != controlled:
			_charging = -1.0
	if over:
		for man in men:
			Character.swing(man.parts, 0.0, 0.0)
			man.node.rotation.x = 0.0
	elif _wait > 0.0:
		_wait -= delta
		for i in 10:
			Character.swing(men[i].parts, 0.0, 0.0)
			men[i].node.rotation.x = 0.0
		if _wait <= 0.0:
			_resume()
	else:
		clock = maxf(clock - delta, 0.0)
		for i in 10:
			_move(i, stick, sprint, delta)
		_apart()
		_ball_step(delta)
		_switch()
		if clock <= 0.0:
			over = true
			_charging = -1.0
			var lead: int = score[YOURS] - score[THEIRS]
			_say("ניצחון!" if lead > 0 else ("הפסד" if lead < 0 else "תיקו"), 9999.0)
	ball.position = _pos
	ball.rotate_x(maxf(_vel.length(), 1.0) * delta * 3.0)
	var at: Vector3 = men[controlled].node.position
	_marker.position = Vector3(at.x, 0.05, at.z)


## Where the broadcast camera stands and what it looks at.
func camera(zoom: float) -> Array:
	var focus := Vector3(lerpf(MID.x, _pos.x, 0.45), 0.0, clampf(_pos.z, MID.y - HALF_L + 9.0, MID.y + HALF_L - 9.0))
	return [focus + Vector3(20.0 * zoom, 11.5 * zoom, 0.0), focus + Vector3(-1.0, 0.0, 0.0)]
