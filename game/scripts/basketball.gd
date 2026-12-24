extends Node
## One against one on half of the court, in the spirit of the basketball games
## people played on home computers in the 1990s. Our own rules and figures:
## baskets count two or three, the first to TARGET wins, and whoever wins the ball
## from the other side takes it out past the arc before shooting.

const Character := preload("res://scripts/character.gd")

## The court, FIBA measures of the period (metres).
const MID := Vector2(-23.0, -113.0)
const HALF_WIDTH := 7.5
const HALF_LENGTH := 14.0
const RIM_FROM_END := 1.575
const BOARD_FROM_END := 1.2
const RIM_HEIGHT := 3.05
const ARC := 6.25
const KEY_BASE := 3.0  # half the key's width at the end line
const KEY_TOP := 1.8  # and at the free-throw line
const KEY_LENGTH := 5.8
const CIRCLE := 1.8

const TARGET := 11
const BALL_R := 0.13
const GRAVITY := 11.0
## Thumbs on glass need time: the ball, the jumps and the opponent all run at
## this share of real time, and the player walks and runs to match.
const PACE := 0.72
const YOUR_PACE := 0.80
## The ball and the ring under your feet are drawn larger than life.
const BALL_LOOK := 1.6
## A jump lasts this long, and the best moment to let go is at its top.
const AIR := 0.75
const BEST := 0.35
## A tap is not a held button: the ball leaves the hand no sooner than this.
const SOONEST := 0.27
const YOU := 0
const HIM := 1

var students: Node3D
var active := false
var over := false
var flash := ""
var score := [0, 0]
## 0 for the basket at the south-west end, 1 for the north-east one.
var end := 1
var owner_of_ball := YOU  # -1 while it is loose or in the air
var cleared := true
## The player stands still while jumping or after a failed steal.
var frozen := 0.0

var _rng := RandomNumberGenerator.new()
var _ball: MeshInstance3D
var _pair: Array = []
var _homes: Array = []
var _player: Node3D
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _last := YOU  # who touched the ball last
var _in_shot := false  # a shot is in the air
var _points := 2
var _flash_left := 0.0
var _pause := 0.0
var _next_attack := YOU
# jumps: seconds since take-off, -1 on the ground; [you, him]
var _jump := [-1.0, -1.0]
var _shooting := [false, false]
var _no_pickup := 0.0
var _phase := 0.0
var _think := 0.0
var _goal := Vector3.ZERO
var _rush := false
var _attack_time := 0.0
var _release_at := 0.35
var _block_in := -1.0
var _dribble := 0.0
var _let_go := false  # the button is up, the ball leaves at SOONEST
var _grace := 0.0  # the opponent leaves the ball alone just after you get it
var _ring: MeshInstance3D
var _spot_mark: MeshInstance3D  # under the ball, to tell how high it is


func _ready() -> void:
	_rng.randomize()


static func rim_of(which: int) -> Vector3:
	var z := MID.y + (HALF_LENGTH - RIM_FROM_END) * (1.0 if which == 1 else -1.0)
	return Vector3(MID.x, RIM_HEIGHT, z)


func rim() -> Vector3:
	return rim_of(end)


## From the basket towards the middle of the court.
func inward() -> float:
	return -1.0 if end == 1 else 1.0


func camera_yaw() -> float:
	return PI if end == 1 else 0.0


static func beyond_arc(at: Vector3, which: int) -> bool:
	var hoop := rim_of(which)
	var from_end := HALF_LENGTH - absf(at.z - MID.y)
	if from_end <= RIM_FROM_END:  # in the corner the line runs straight
		return absf(at.x - hoop.x) > ARC
	return Vector2(at.x - hoop.x, at.z - hoop.z).length() > ARC


## A spot on the court, `out` metres from the end line and `side` from the axis.
func _spot(out: float, side: float) -> Vector3:
	var line := MID.y + HALF_LENGTH * (1.0 if end == 1 else -1.0)
	return Vector3(MID.x + side, 0.0, line + inward() * out)


func _keep(at: Vector3) -> Vector3:
	var near := MID.y + (HALF_LENGTH - 0.4) * (1.0 if end == 1 else -1.0)
	var far := near + inward() * (HALF_LENGTH - 0.1)
	return Vector3(clampf(at.x, MID.x - HALF_WIDTH + 0.3, MID.x + HALF_WIDTH - 0.3), at.y,
		clampf(at.z, minf(near, far), maxf(near, far)))


func start(player: Node3D) -> void:
	active = true
	_player = player
	end = 1 if player.global_position.z > MID.y else 0
	_pair = students.take_players(1)
	_ball = students.ball_of(1)
	_homes = []
	for person in _pair:
		_homes.append(person.root.position)
	_pair[1].root.position = _spot(7.0, HALF_WIDTH + 1.6)
	_pair[1].root.rotation.y = PI * 0.5
	_pair[1].root.reset_physics_interpolation()
	Character.swing(_pair[1], 0.0, 0.0)
	_mark_up()
	restart()


## A ring under the player and a dark spot under the ball.
func _mark_up() -> void:
	_ball.scale = Vector3.ONE * BALL_LOOK
	if _ring == null:
		_ring = _flat_mark(0.52, 0.40, Color(1.0, 0.86, 0.25, 0.9))
		_spot_mark = _flat_mark(0.24, 0.0, Color(0.05, 0.02, 0.02, 0.6))
	_ring.visible = true
	_spot_mark.visible = true


func _flat_mark(outer: float, inner: float, color: Color) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 28:
		var a := Vector3(cos(TAU * k / 28.0), 0, sin(TAU * k / 28.0))
		var b := Vector3(cos(TAU * (k + 1) / 28.0), 0, sin(TAU * (k + 1) / 28.0))
		for p in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(p)
	var mark := MeshInstance3D.new()
	mark.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark.material_override = paint
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mark)
	return mark


## Where the camera stands and what it looks at: behind whoever is further from
## the basket, close enough to read both figures, with the ring in the picture.
func camera() -> Array:
	var hoop := rim()
	var out := 0.0
	for at in [_player.global_position, _pair[0].root.position]:
		out = maxf(out, absf(at.z - hoop.z))
	out = clampf(out, 2.6, 11.0)
	var you := _player.global_position
	var him: Vector3 = _pair[0].root.position
	var mid := lerpf(you.x, him.x, 0.3)
	var side := lerpf(hoop.x, mid, 0.8)
	var back := hoop.z + inward() * (out + 4.1)
	return [Vector3(side, 3.5, back), Vector3(lerpf(hoop.x, mid, 0.62), 1.15, back - inward() * 7.0)]


## How far the shot being held has come, 0 to 1, with BEST at `sweet()`; -1 when
## there is none.
func meter() -> float:
	return clampf(_jump[YOU] / 0.72, 0.0, 1.0) if _shooting[YOU] else -1.0


static func sweet() -> float:
	return BEST / 0.72


func restart() -> void:
	score = [0, 0]
	over = false
	_next_attack = YOU
	_check_ball()
	_say("ראשון ל-%d" % TARGET)


func stop() -> void:
	if not active:
		return
	active = false
	over = false
	flash = ""
	_ball.scale = Vector3.ONE
	_ring.visible = false
	_spot_mark.visible = false
	_player.set_jump(0.0)
	for i in _pair.size():
		var person: Dictionary = _pair[i]
		person.root.position = _homes[i]
		person.root.reset_physics_interpolation()
		Character.swing(person, 0.0, 0.0)
	students.release_players(1)


func _say(text: String, seconds := 1.8) -> void:
	flash = text
	_flash_left = seconds


func score_text() -> String:
	return "אתם %d  ·  %d יריב  ·  עד %d" % [score[YOU], score[HIM], TARGET]


func button_label() -> String:
	if over:
		return "שוב"
	if owner_of_ball == YOU:
		return "זריקה" if cleared else "לקשת"
	if _shooting[HIM]:
		return "חסימה"
	return "חטיפה"


## The ball to the side whose turn it is, at the top of the arc.
func _check_ball() -> void:
	var attack: int = _next_attack
	var top := _spot(9.0, 0.0)
	var guard := _spot(6.9, 0.0)
	_player.global_position = (top if attack == YOU else guard) + Vector3(0, 0.05, 0)
	_player.velocity = Vector3.ZERO
	_player.rotation.y = camera_yaw() if attack == YOU else camera_yaw() + PI
	var him: Node3D = _pair[0].root
	him.position = guard if attack == YOU else top
	him.rotation.y = camera_yaw() + (PI if attack == YOU else 0.0)
	_player.reset_physics_interpolation()
	him.reset_physics_interpolation()
	owner_of_ball = attack
	_last = attack
	cleared = true
	_in_shot = false
	_shooting = [false, false]
	_jump = [-1.0, -1.0]
	_block_in = -1.0
	frozen = 0.0
	_attack_time = 0.0
	_think = 0.9
	_grace = 2.0
	_let_go = false
	_goal = him.position


# ---------------------------------------------------------------- the player's button

func press() -> void:
	if not active:
		return
	if over:
		restart()
		return
	if _pause > 0.0 or _jump[YOU] >= 0.0 or frozen > 0.0:
		return
	if owner_of_ball == YOU:
		if not cleared:
			_say("קודם אל מעבר לקשת", 1.2)
			return
		_shooting[YOU] = true
		_let_go = false
		_jump[YOU] = 0.0
		# The defender may go up with you.
		var him: Vector3 = _pair[0].root.position
		if him.distance_to(_player.global_position) < 2.0 and _rng.randf() < 0.35:
			_block_in = _rng.randf_range(0.10, 0.34)
	elif _shooting[HIM]:
		_jump[YOU] = 0.0
	else:
		_steal()


func release() -> void:
	if active and _shooting[YOU]:
		if _jump[YOU] < SOONEST:
			_let_go = true
		else:
			_shoot(YOU)


func _steal() -> void:
	var him: Vector3 = _pair[0].root.position
	var at := _player.global_position
	if owner_of_ball == HIM and at.distance_to(him) < 1.7 and _rng.randf() < 0.5:
		_take(YOU)
		_say("חטיפה!", 1.0)
	else:
		frozen = 0.3


# ---------------------------------------------------------------- shooting

func _where(side: int) -> Vector3:
	return _player.global_position if side == YOU else _pair[0].root.position


## How close the other one is, 0 (free) to 1 (hand in the face).
func _contest(side: int) -> float:
	return clampf((2.2 - _where(side).distance_to(_where(1 - side))) / 1.4, 0.0, 1.0)


## `timing` is how long after take-off the ball left the hand.
static func spread_of(distance: float, timing: float, contest: float, layup: bool) -> float:
	if layup:
		return 0.07 + contest * 0.12
	var off := clampf(absf(timing - BEST) / 0.35, 0.0, 1.0)
	return 0.085 + distance * 0.013 + off * 0.17 + contest * 0.10


func _shoot(side: int) -> void:
	var timing: float = maxf(_jump[side], 0.0)
	_shooting[side] = false
	var from := _where(side) + Vector3(0, 2.15, 0)
	var hoop := rim()
	var flat := Vector2(hoop.x - from.x, hoop.z - from.z).length()
	_points = 3 if beyond_arc(_where(side), end) else 2
	_last = side
	owner_of_ball = -1
	_no_pickup = 0.35
	_pos = from
	# Blocked: the defender is up, close, and on the basket's side.
	var other := 1 - side
	var reach := _where(other) - _where(side)
	reach.y = 0.0
	var to_hoop := Vector3(hoop.x - from.x, 0.0, hoop.z - from.z)
	if _jump[other] > 0.06 and _jump[other] < 0.55 and reach.length() < 1.4 \
			and (reach.length() < 0.5 or reach.angle_to(to_hoop) < 1.1):
		_vel = -to_hoop.normalized() * 3.5 + Vector3(_rng.randf_range(-2.0, 2.0), 1.5, 0)
		_last = other
		_say("חסימה!", 1.0)
		return
	var moving := 0.0
	if side == YOU:
		moving = Vector3(_player.velocity.x, 0, _player.velocity.z).length()
	var layup := flat < 2.4 and (moving > 1.0 or side == HIM)
	var spread := spread_of(flat, timing if side == YOU else _release_at, _contest(side), layup)
	if side == HIM:
		spread += 0.06
	var aim := hoop + Vector3(_rng.randfn(0.0, spread), 0.0, _rng.randfn(0.0, spread))
	if flat < 0.9:  # too close under the ring to arc it
		aim = hoop + Vector3(_rng.randfn(0.0, spread * 0.7), 0.0, _rng.randfn(0.0, spread * 0.7))
	var time := 0.75 + flat * 0.05
	_vel = (aim - from) / time
	_vel.y += GRAVITY * time * 0.5
	_in_shot = true


func _made() -> void:
	var side := _last
	score[side] += _points
	_in_shot = false
	_next_attack = 1 - side
	if score[side] >= TARGET:
		over = true
		_say("ניצחון!" if side == YOU else "הפסד", 9999.0)
		owner_of_ball = -1
		_vel = Vector3(0, -2.0, 0)
		return
	_say("%s %d" % ["סל!" if side == YOU else "סל ליריב", _points])
	_pause = 1.3


# ---------------------------------------------------------------- each frame

func update(real: float) -> void:
	var delta := real * PACE
	_grace -= delta
	_flash_left -= delta
	if _flash_left <= 0.0:
		flash = ""
	frozen -= delta
	_no_pickup -= delta
	_player.global_position = _keep(_player.global_position)
	_jumps(delta)
	if _pause > 0.0:
		_pause -= delta
		_fly(delta)
		if _pause <= 0.0:
			_check_ball()
	elif not over:
		_clearing()
		_opponent(delta)
		if owner_of_ball < 0:
			_fly(delta)
			_pick_up()
		else:
			_held(delta)
	else:
		_fly(delta)
		Character.swing(_pair[0], 0.0, 0.0)
	_ball.position = _pos
	_ball.rotate_x(maxf(_vel.length(), 2.0) * delta * 3.0)
	_ring.position = Vector3(_player.global_position.x, 0.05, _player.global_position.z)
	_spot_mark.position = Vector3(_pos.x, 0.045, _pos.z)


func _jumps(delta: float) -> void:
	if _block_in >= 0.0:
		_block_in -= delta
		if _block_in < 0.0 and _jump[HIM] < 0.0:
			_jump[HIM] = 0.0
	for side in 2:
		if _jump[side] < 0.0:
			continue
		_jump[side] += delta
		if _shooting[side] and _jump[side] >= ((SOONEST if _let_go else 0.72) if side == YOU else _release_at):
			_shoot(side)
		if _jump[side] > AIR:
			_jump[side] = -1.0
	var height := [0.0, 0.0]
	for side in 2:
		if _jump[side] >= 0.0:
			height[side] = sin(PI * _jump[side] / AIR) * 0.5
	_player.set_jump(height[YOU])
	if _jump[YOU] >= 0.0:
		_player.reach_up()
	var him: Node3D = _pair[0].root
	him.position.y = height[HIM]


## Taking the ball out past the arc.
func _clearing() -> void:
	if owner_of_ball >= 0 and not cleared and beyond_arc(_where(owner_of_ball), end):
		cleared = true


func _held(delta: float) -> void:
	_dribble += delta * 7.0
	var side := owner_of_ball
	var body: Node3D = _player if side == YOU else _pair[0].root
	var forward := -body.global_transform.basis.z
	var right := body.global_transform.basis.x
	if _shooting[side]:
		_pos = _where(side) + Vector3(0, 2.15, 0) + forward * 0.15
	else:
		_pos = _where(side) + forward * 0.4 + right * 0.3
		_pos.y = BALL_R + absf(sin(_dribble)) * 0.85
	_vel = Vector3.ZERO


func _take(side: int) -> void:
	# Winning it from the other side means taking it out again.
	cleared = side == _last or beyond_arc(_where(side), end)
	owner_of_ball = side
	_last = side
	_in_shot = false
	_attack_time = 0.0
	_think = 0.35
	_grace = 1.6
	_goal = _where(HIM)


func _pick_up() -> void:
	if _no_pickup > 0.0 or _pos.y > 2.5 or (_in_shot and _pos.y > 1.9):
		return
	for side in [YOU, HIM]:
		var at := _where(side)
		if side == YOU and frozen > 0.0:
			continue
		if Vector2(_pos.x - at.x, _pos.z - at.z).length() < (1.15 if side == YOU else 0.75):
			_take(side)
			return


func _fly(delta: float) -> void:
	# Worked out in sixtieths whatever the tick rate, so that a kick or a shot
	# flies as it always did.
	var steps := maxi(ceili(delta * 60.0 - 0.01), 1)
	for i in steps:
		_flight(delta / steps)


func _flight(delta: float) -> void:
	var before := _pos
	_vel.y -= GRAVITY * delta
	_pos += _vel * delta
	if _pos.y < BALL_R + 0.02:
		_pos.y = BALL_R + 0.02
		_in_shot = false
		if _vel.y < -1.2:
			_vel.y = -_vel.y * 0.55
		else:
			_vel.y = 0.0
		var roll := exp(-1.8 * delta)
		_vel.x *= roll
		_vel.z *= roll
	var hoop := rim()
	if before.y >= hoop.y and _pos.y < hoop.y:
		var k := (before.y - hoop.y) / maxf(before.y - _pos.y, 0.0001)
		var cross := before.lerp(_pos, k)
		var miss := Vector2(cross.x - hoop.x, cross.z - hoop.z).length()
		if miss < 0.23 and _in_shot:
			_pos.x = hoop.x
			_pos.z = hoop.z
			_vel = Vector3(0, -2.0, 0)
			_made()
		elif miss < 0.38:  # off the ring
			_vel = Vector3((cross.x - hoop.x) * 6.0 + _rng.randf_range(-1.0, 1.0), 3.0,
				(cross.z - hoop.z) * 6.0 + inward() * 1.5)
			_pos.y = hoop.y
			_in_shot = false
	var board := hoop.z - inward() * (RIM_FROM_END - BOARD_FROM_END)
	if (before.z - board) * (_pos.z - board) < 0.0 and absf(_pos.x - hoop.x) < 0.9 \
			and _pos.y > 2.9 and _pos.y < 3.95:
		_pos.z = before.z
		_vel.z = -_vel.z * 0.45
	# Off the half court: a new ball for the side that did not touch it last.
	var kept := _keep(_pos)
	if not _pos.is_equal_approx(kept):
		if owner_of_ball < 0 and _pause <= 0.0 and not over and _pos.y < 1.0:
			_next_attack = 1 - _last
			_pause = 0.9
			_say("חוץ", 1.0)
		_vel.x *= -0.4
		_vel.z *= -0.4
		_pos = kept


func _walk(goal: Vector3, speed: float, face: Vector3, delta: float) -> void:
	var root: Node3D = _pair[0].root
	var height := root.position.y
	var to := goal - root.position
	to.y = 0.0
	var step := speed * delta
	var moving: bool = to.length() > maxf(step, 0.1) and _jump[HIM] < 0.0
	if moving:
		root.position += to.normalized() * step
		root.position = _keep(root.position)
		_phase += step * 3.2
		Character.swing(_pair[0], _phase, 0.95 if speed > 3.4 else 0.6)
	elif _jump[HIM] >= 0.0:
		Character.jumpshot(_pair[0])
	else:
		Character.swing(_pair[0], 0.0, 0.0)
	root.position.y = height
	var look := to if moving and owner_of_ball == HIM else face - root.position
	look.y = 0.0
	if look.length() > 0.05:
		root.rotation.y = lerp_angle(root.rotation.y, atan2(-look.x, -look.z), 10.0 * delta)


func _opponent(delta: float) -> void:
	var him: Vector3 = _pair[0].root.position
	var you := _player.global_position
	var hoop := Vector3(rim().x, 0.0, rim().z)
	_think -= delta
	if owner_of_ball == HIM:
		_attack(delta, him, you, hoop)
	elif owner_of_ball == YOU:
		# Stand between you and the basket, a moment behind.
		if _think <= 0.0:
			_think = _rng.randf_range(0.2, 0.45)
			var toward := (hoop - you)
			toward.y = 0.0
			_goal = you + toward.normalized() * minf(1.5, toward.length() * 0.6)
		_walk(_goal, 3.9, you, delta)
		var still := Vector2(_player.velocity.x, _player.velocity.z).length() < 0.6
		if still and _grace <= 0.0 and not _shooting[YOU] and him.distance_to(you) < 1.6 and _rng.randf() < 0.12 * delta:
			_take(HIM)
			_say("היריב חטף", 1.0)
	else:
		# To where the ball is coming down.
		var drop := Vector3(_pos.x + _vel.x * 0.3, 0.0, _pos.z + _vel.z * 0.3)
		_walk(_keep(drop), 3.9 if not _in_shot else 2.2, _pos, delta)


func _attack(delta: float, him: Vector3, you: Vector3, hoop: Vector3) -> void:
	if _shooting[HIM]:
		_walk(him, 0.0, hoop, delta)
		return
	_attack_time += delta
	var from_hoop := Vector2(him.x - hoop.x, him.z - hoop.z).length()
	if not cleared:
		var away := him - hoop
		away.y = 0.0
		_walk(_keep(hoop + away.normalized() * (ARC + 1.0)), 4.0, hoop, delta)
		return
	if _think <= 0.0:
		var open := him.distance_to(you) > 1.7
		var chance := 0.0
		if from_hoop < 2.4:
			chance = 0.95
		elif _attack_time > 1.2:
			chance = (0.55 if open else 0.2) if from_hoop < 7.2 else 0.05
		if _attack_time > 6.0 and from_hoop < 8.5:
			chance = 1.0
		if _rng.randf() < chance:
			_shooting[HIM] = true
			_jump[HIM] = 0.0
			_release_at = _rng.randf_range(0.22, 0.45)
			return
		_think = _rng.randf_range(0.6, 1.3)
		_rush = _rng.randf() < 0.45
		if _rush:  # to the basket, round the defender
			var side := 1.0 if you.x < him.x else -1.0
			_goal = _keep(hoop + Vector3(side * 0.8, 0, inward() * 1.3))
		else:
			_goal = _spot(_rng.randf_range(3.0, 8.3), _rng.randf_range(-5.5, 5.5))
	# He cannot walk through the defender: he has to go round.
	var next := _goal
	var ahead := next - him
	ahead.y = 0.0
	var wall := you - him
	wall.y = 0.0
	if wall.length() < 1.1 and ahead.length() > 0.1 and wall.angle_to(ahead) < 0.8:
		var round := ahead.normalized().cross(Vector3.UP)
		if round.dot(wall) > 0.0:
			round = -round
		next = him + round * 1.5 + ahead.normalized() * 0.3
	_walk(next, 4.4 if _rush else 3.1, hoop, delta)
