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
	var shirt := _mat(Color(0.12, 0.12, 0.13))
	var jeans := _mat(Color(0.16, 0.24, 0.40))
	var skin := _mat(Color(0.80, 0.60, 0.47))
	var hair := _mat(Color(0.14, 0.09, 0.06))
	_box(_body, Vector3(0.52, 0.66, 0.28), Vector3(0, 1.18, 0), shirt)
	_box(_body, Vector3(0.30, 0.30, 0.30), Vector3(0, 1.67, 0), skin)
	_box(_body, Vector3(0.33, 0.12, 0.33), Vector3(0, 1.85, 0), hair)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.13 * side, 0.85, 0)
		_body.add_child(hip)
		_box(hip, Vector3(0.21, 0.85, 0.23), Vector3(0, -0.425, 0), jeans)
		_legs.append(hip)
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.35 * side, 1.46, 0)
		_body.add_child(shoulder)
		_box(shoulder, Vector3(0.14, 0.62, 0.16), Vector3(0, -0.31, 0), skin)
		_arms.append(shoulder)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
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
