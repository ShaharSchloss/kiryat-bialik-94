extends CharacterBody3D
## On-foot character built from primitives (placeholder until a real model exists).

const WALK_SPEED := 3.6
const RUN_SPEED := 7.0
const GRAVITY := 18.0

var _body: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _phase := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 16  # world + curbs + fences
	floor_max_angle = deg_to_rad(55.0)
	floor_snap_length = 0.25

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)

	_body = Node3D.new()
	add_child(_body)
	var shirt := _mat(Color(0.86, 0.85, 0.80))
	var jeans := _mat(Color(0.13, 0.22, 0.40))
	var skin := _mat(Color(0.72, 0.50, 0.37))
	var hair := _mat(Color(0.12, 0.07, 0.04))
	var shoe := _mat(Color(0.90, 0.90, 0.88))
	var bag := _mat(Color(0.48, 0.06, 0.07))
	var belt := _mat(Color(0.10, 0.07, 0.05))
	# 1990s pupil: white T-shirt, jeans, white trainers, red backpack.
	_part(_body, _capsule(0.21, 0.72), Vector3(0, 1.19, 0), shirt, Vector3(1.12, 1.0, 0.72))
	_part(_body, _taper(0.175, 0.19, 0.14), Vector3(0, 0.88, 0), jeans, Vector3(1.05, 1.0, 0.75))
	_part(_body, _taper(0.19, 0.19, 0.04), Vector3(0, 0.955, 0), belt, Vector3(1.04, 1.0, 0.75))
	_part(_body, _taper(0.06, 0.07, 0.10), Vector3(0, 1.54, 0), skin)
	_part(_body, _ball(0.135), Vector3(0, 1.68, 0), skin, Vector3(0.95, 1.1, 1.0))
	_part(_body, _ball(0.145), Vector3(0, 1.735, 0.025), hair, Vector3(1.0, 0.85, 1.02))
	_part(_body, _ball(0.028), Vector3(0, 1.66, -0.135), skin)
	_part(_body, _capsule(0.14, 0.42), Vector3(0, 1.22, 0.20), bag, Vector3(1.05, 1.0, 0.7))
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.105 * side, 0.88, 0)
		_body.add_child(hip)
		_part(hip, _taper(0.072, 0.108, 0.80), Vector3(0, -0.40, 0), jeans)
		_part(hip, _capsule(0.075, 0.28), Vector3(0, -0.82, -0.055), shoe, Vector3(1.0, 1.0, 0.85),
			Vector3(PI * 0.5, 0, 0))
		_legs.append(hip)
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.285 * side, 1.42, 0)
		shoulder.rotation.z = 0.08 * side
		_body.add_child(shoulder)
		_part(shoulder, _capsule(0.072, 0.30), Vector3(0, -0.09, 0), shirt)
		_part(shoulder, _taper(0.036, 0.055, 0.46), Vector3(0, -0.39, 0), skin)
		_part(shoulder, _ball(0.048), Vector3(0, -0.64, 0), skin)
		_arms.append(shoulder)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	m.rim_enabled = true
	m.rim = 0.25
	return m


func _capsule(radius: float, height: float) -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 4
	return m


func _ball(radius: float) -> Mesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 12
	m.rings = 7
	return m


func _taper(bottom: float, top: float, height: float) -> Mesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 10
	m.rings = 0
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, stretch := Vector3.ONE,
		turn := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = turn
	mi.scale = stretch
	parent.add_child(mi)


func set_enabled(on: bool) -> void:
	visible = on
	velocity = Vector3.ZERO
	collision_layer = 4 if on else 0
	collision_mask = (1 | 2 | 16) if on else 0


## `input` is the joystick vector (y negative = forward), relative to the camera.
func walk(input: Vector2, camera_yaw: float, running: bool, delta: float) -> void:
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	var speed := RUN_SPEED if running else WALK_SPEED
	velocity.x = move_toward(velocity.x, dir.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 30.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()

	var planar := Vector2(velocity.x, velocity.z).length()
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)
	_phase += planar * delta * 2.4
	var swing := sin(_phase) * clampf(planar / RUN_SPEED, 0.0, 1.0) * 1.1
	_legs[0].rotation.x = swing
	_legs[1].rotation.x = -swing
	_arms[0].rotation.x = -swing
	_arms[1].rotation.x = swing
