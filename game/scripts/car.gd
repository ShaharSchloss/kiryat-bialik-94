extends CharacterBody3D
## Arcade car: throttle, speed-dependent steering, lateral grip and handbrake drift.

const MAX_SPEED := 22.0
const MAX_REVERSE := 7.0
const ACCEL := 9.0
const BRAKE := 20.0
const DRAG := 3.0
const TURN_RATE := 1.9

const CarMesh := preload("res://scripts/car_mesh.gd")

var active := false
var _wheels: Array[Node3D] = []
var _front: Array[Node3D] = []
var _tail_mat: StandardMaterial3D
var _headlight: SpotLight3D


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 16  # ignores curbs, collides with buildings and fences

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.2, 4.0)
	shape.shape = box
	shape.position.y = 0.75
	add_child(shape)
	# Thin skid under the body so the car rests on the ground.
	var skid := CollisionShape3D.new()
	var skid_box := BoxShape3D.new()
	skid_box.size = Vector3(1.0, 0.15, 2.0)
	skid.shape = skid_box
	skid.position.y = 0.075
	add_child(skid)

	var mats := CarMesh.materials()
	_tail_mat = mats["car_tail"]
	_tail_mat.emission_enabled = true
	_tail_mat.emission = Color(1.0, 0.05, 0.02)
	_tail_mat.emission_energy_multiplier = 0.4
	_attach(self, CarMesh.body("car_red"), mats)
	var wheel := CarMesh.wheel()
	for side in [-1.0, 1.0]:
		for z in [-CarMesh.WHEEL_Z, CarMesh.WHEEL_Z]:
			var pivot := Node3D.new()
			pivot.position = Vector3(CarMesh.WHEEL_X * side, CarMesh.WHEEL_R, z)
			add_child(pivot)
			var spin := Node3D.new()
			pivot.add_child(spin)
			_attach(spin, wheel, mats)
			_wheels.append(spin)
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
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var speed := velocity.dot(forward)
	var slide := velocity.dot(right)

	var braking := handbrake
	if throttle > 0.05:
		speed += (BRAKE if speed < -0.5 else ACCEL * throttle) * delta
	elif throttle < -0.05:
		if speed > 0.5:
			speed -= BRAKE * delta
			braking = true
		else:
			speed += ACCEL * 0.6 * throttle * delta
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	if handbrake:
		speed = move_toward(speed, 0.0, BRAKE * 0.5 * delta)
	if not active:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	speed = clampf(speed, -MAX_REVERSE, MAX_SPEED)

	var authority := clampf(absf(speed) / 6.0, 0.0, 1.0)
	var turn := -steer * TURN_RATE * authority * signf(speed)
	if handbrake:
		turn *= 1.5
	rotate_y(turn * delta)

	var grip := 1.6 if handbrake else 9.0
	slide = lerpf(slide, 0.0, clampf(grip * delta, 0.0, 1.0))
	forward = -global_transform.basis.z
	right = global_transform.basis.x
	velocity = forward * speed + right * slide + Vector3(0, -4.0, 0)
	move_and_slide()

	for wheel in _wheels:
		wheel.rotate_x(-speed * delta / 0.36)
	for pivot in _front:
		pivot.rotation.y = lerpf(pivot.rotation.y, -steer * 0.45, 10.0 * delta)
	_tail_mat.emission_energy_multiplier = 3.0 if (braking and active) else 0.4
	_headlight.visible = active
