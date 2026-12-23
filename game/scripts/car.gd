extends CharacterBody3D
## Arcade vehicle: a saloon, a trail bike or a scooter. Throttle, speed-dependent
## steering, lateral grip and handbrake drift.

const CarMesh := preload("res://scripts/car_mesh.gd")
const TwoWheelers := preload("res://scripts/two_wheelers.gd")
const Character := preload("res://scripts/character.gd")

## Top speed, reverse, acceleration, turn rate, grip per kind.
const STATS := {
	"car": [22.0, 7.0, 9.0, 1.9, 9.0],
	"big": [24.0, 3.0, 11.0, 2.3, 11.0],
	"moped": [15.0, 3.0, 6.5, 2.4, 11.0],
	"scooter": [14.0, 3.0, 6.0, 2.6, 11.0],
}
const BRAKE := 20.0
const DRAG := 3.0

## {kind, paint, accent, square}; set before the node enters the tree.
var spec := {"kind": "car", "paint": "car_red"}
var active := false
var _visual: Node3D
var _rider: Node3D
var _wheels: Array[Node3D] = []
var _radius: Array[float] = []
var _front: Array[Node3D] = []
var _tail_mat: StandardMaterial3D
var _headlight: SpotLight3D


## Height of the pavement the wheels stand on (the road and the yard are at 0).
static func pavement(at: Vector3) -> float:
	var on: bool = at.y < 0.5 and ((at.z > 25.0 and at.z < 29.15) or (at.z > 37.85 and at.z < 40.6))
	return 0.12 if on else 0.0


func two_wheels() -> bool:
	return spec.kind != "car"


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 16 | 32  # ignores curbs, collides with buildings and fences

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.0, 1.8) if two_wheels() else Vector3(1.8, 1.2, 4.0)
	shape.shape = box
	shape.position.y = 0.75
	add_child(shape)
	# Thin skid under the body so the vehicle rests on the ground.
	var skid := CollisionShape3D.new()
	var skid_box := BoxShape3D.new()
	skid_box.size = Vector3(0.4, 0.25, 1.0) if two_wheels() else Vector3(1.0, 0.15, 2.0)
	skid.shape = skid_box
	skid.position.y = skid_box.size.y * 0.5
	add_child(skid)

	_visual = Node3D.new()
	add_child(_visual)
	var mats := CarMesh.materials()
	_tail_mat = mats["car_tail"]
	_tail_mat.emission_enabled = true
	_tail_mat.emission = Color(1.0, 0.05, 0.02)
	_tail_mat.emission_energy_multiplier = 0.4
	if two_wheels():
		_build_bike(mats)
	else:
		_build_car(mats)


func _build_car(mats: Dictionary) -> void:
	_attach(_visual, CarMesh.body(spec.paint), mats)
	var wheel := CarMesh.wheel()
	for side in [-1.0, 1.0]:
		for z in [-CarMesh.WHEEL_Z, CarMesh.WHEEL_Z]:
			var pivot := Node3D.new()
			pivot.position = Vector3(CarMesh.WHEEL_X * side, CarMesh.WHEEL_R, z)
			_visual.add_child(pivot)
			var spin := Node3D.new()
			pivot.add_child(spin)
			_attach(spin, wheel, mats)
			_wheels.append(spin)
			_radius.append(CarMesh.WHEEL_R)
			if z < 0:
				_front.append(pivot)

	_headlight = SpotLight3D.new()
	_headlight.position = Vector3(0, 0.85, -2.2)
	_headlight.rotation.x = deg_to_rad(-8.0)
	_headlight.spot_range = 24.0
	_headlight.spot_angle = 34.0
	_headlight.light_energy = 3.0
	_headlight.light_color = Color(1.0, 0.93, 0.78)
	_headlight.visible = false
	add_child(_headlight)


func _build_bike(mats: Dictionary) -> void:
	_attach(_visual, TwoWheelers.make(spec, false), mats)
	for info in TwoWheelers.wheels(spec.kind == "scooter", spec.get("square", false)):
		var spin := Node3D.new()
		spin.position = Vector3(0, info[1], info[0])
		_visual.add_child(spin)
		var hub := Node3D.new()
		hub.position.y = -info[1]
		spin.add_child(hub)
		_attach(hub, TwoWheelers.wheel(info[1], info[2]), mats)
		_wheels.append(spin)
		_radius.append(info[1])

	# The player in the saddle, leaning to the handlebar.
	var scooter: bool = spec.kind == "scooter"
	var rider := Character.make({"bag": Color(0.48, 0.06, 0.07)})
	_rider = rider.root
	var seat := Vector2(0.78, 0.38) if scooter else Vector2(0.93, 0.30)  # height, z
	_rider.position = Vector3(0, seat.x - 0.86, seat.y - 0.05)
	var hip := Transform3D(Basis(), Vector3(0, 0.9, 0))
	var lean := hip * Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3.ZERO) * hip.affine_inverse()
	(_rider.get_child(0) as Node3D).transform = lean
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leg: Node3D = rider.legs[i]
		leg.rotation = Vector3(1.02 if scooter else 0.88, 0, 0.14 * side)
		var arm: Node3D = rider.arms[i]
		arm.position = lean * arm.position
		arm.rotation = Vector3(1.12 if scooter else 0.95, 0, 0.04 * side)
	_rider.visible = false
	_visual.add_child(_rider)


func _attach(parent: Node3D, parts: Dictionary, mats: Dictionary) -> void:
	for key in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = parts[key]
		mi.material_override = mats[key]
		parent.add_child(mi)


func forward_speed() -> float:
	return velocity.dot(-global_transform.basis.z)


## throttle and steer are in [-1, 1].
func drive(throttle: float, steer: float, handbrake: bool, delta: float) -> void:
	var stats: Array = STATS[spec.kind]
	var accel: float = stats[2]
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var speed := velocity.dot(forward)
	var slide := velocity.dot(right)

	var braking := handbrake
	if throttle > 0.05:
		speed += (BRAKE if speed < -0.5 else accel * throttle) * delta
	elif throttle < -0.05:
		if speed > 0.5:
			speed -= BRAKE * delta
			braking = true
		else:
			speed += accel * 0.6 * throttle * delta
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	if handbrake:
		speed = move_toward(speed, 0.0, BRAKE * 0.5 * delta)
	if not active:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	speed = clampf(speed, -stats[1], stats[0])

	var authority := clampf(absf(speed) / (3.0 if two_wheels() else 6.0), 0.0, 1.0)
	var turn: float = -steer * stats[3] * authority * signf(speed)
	if handbrake:
		turn *= 1.5
	rotate_y(turn * delta)

	var grip: float = (4.0 if two_wheels() else 1.6) if handbrake else stats[4]
	slide = lerpf(slide, 0.0, clampf(grip * delta, 0.0, 1.0))
	forward = -global_transform.basis.z
	right = global_transform.basis.x
	velocity = forward * speed + right * slide + Vector3(0, -4.0, 0)
	move_and_slide()

	for i in _wheels.size():
		_wheels[i].rotate_x(-speed * delta / _radius[i])
	for pivot in _front:
		pivot.rotation.y = lerpf(pivot.rotation.y, -steer * 0.45, 10.0 * delta)
	_visual.position.y = pavement(global_position)
	if two_wheels():
		# Lean into the turn; rest on the stand when nobody is aboard.
		var lean := -steer * clampf(absf(speed) / 10.0, 0.0, 1.0) * 0.42 if active else 0.08
		_visual.rotation.z = lerpf(_visual.rotation.z, lean, clampf(6.0 * delta, 0.0, 1.0))
		_rider.visible = active
	_tail_mat.emission_energy_multiplier = 3.0 if (braking and active) else 0.4
	if _headlight:
		_headlight.visible = active
