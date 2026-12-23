extends CharacterBody3D
## Arcade car: throttle, speed-dependent steering, lateral grip and handbrake drift.

const MAX_SPEED := 22.0
const MAX_REVERSE := 7.0
const ACCEL := 9.0
const BRAKE := 20.0
const DRAG := 3.0
const TURN_RATE := 1.9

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

	var paint := _mat(Color(0.62, 0.10, 0.08), 0.35, 0.4)
	var glass := _mat(Color(0.08, 0.11, 0.15), 0.08, 0.6)
	var rubber := _mat(Color(0.04, 0.04, 0.04), 0.95, 0.0)
	var chrome := _mat(Color(0.65, 0.65, 0.68), 0.25, 0.9)
	_box(Vector3(1.8, 0.5, 4.1), Vector3(0, 0.62, 0), paint)
	_box(Vector3(1.62, 0.5, 2.0), Vector3(0, 1.10, 0.25), glass)
	_box(Vector3(1.66, 0.10, 1.7), Vector3(0, 1.40, 0.32), paint)
	_box(Vector3(1.86, 0.16, 0.18), Vector3(0, 0.48, -2.08), chrome)
	_box(Vector3(1.86, 0.16, 0.18), Vector3(0, 0.48, 2.08), chrome)

	var lamp := _mat(Color(1.0, 0.95, 0.75), 0.3, 0.0)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.92, 0.7)
	_tail_mat = _mat(Color(0.5, 0.02, 0.02), 0.3, 0.0)
	_tail_mat.emission_enabled = true
	_tail_mat.emission = Color(1.0, 0.05, 0.02)
	_tail_mat.emission_energy_multiplier = 0.4
	for side in [-1.0, 1.0]:
		_box(Vector3(0.34, 0.16, 0.04), Vector3(0.6 * side, 0.68, -2.07), lamp)
		_box(Vector3(0.34, 0.16, 0.04), Vector3(0.6 * side, 0.68, 2.07), _tail_mat)
		for z in [-1.35, 1.35]:
			var pivot := Node3D.new()
			pivot.position = Vector3(0.86 * side, 0.36, z)
			add_child(pivot)
			var spin := Node3D.new()
			pivot.add_child(spin)
			_wheel(spin, rubber, 0.36, 0.26)
			_wheel(spin, chrome, 0.18, 0.28)
			_box_on(spin, Vector3(0.29, 0.08, 0.30), Vector3.ZERO, rubber)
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


func _mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	_box_on(self, size, pos, mat)


func _box_on(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _wheel(parent: Node3D, mat: Material, radius: float, width: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 14
	mi.mesh = mesh
	mi.material_override = mat
	mi.rotation.z = PI * 0.5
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
