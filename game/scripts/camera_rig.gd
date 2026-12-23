extends Node3D
## Third-person orbit camera with wall avoidance; swings behind the car while driving.

var yaw := 0.0
var pitch := deg_to_rad(-13.0)
var _arm: SpringArm3D
var _camera: Camera3D
var _idle := 10.0


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.collision_mask = 1
	_arm.spring_length = 5.5
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	_arm.shape = probe
	add_child(_arm)
	_camera = Camera3D.new()
	_camera.fov = 68.0
	_camera.far = 400.0
	_arm.add_child(_camera)
	_camera.make_current()


func add_look(relative: Vector2) -> void:
	yaw = wrapf(yaw - relative.x * 0.006, -PI, PI)
	pitch = clampf(pitch - relative.y * 0.004, deg_to_rad(-60.0), deg_to_rad(12.0))
	_idle = 0.0


func snap_to(target: Node3D, new_yaw: float) -> void:
	yaw = new_yaw
	global_position = target.global_position + Vector3(0, 1.7, 0)
	rotation = Vector3(pitch, yaw, 0)


func follow(target: Node3D, delta: float, is_car: bool) -> void:
	_idle += delta
	var size := get_viewport().get_visible_rect().size
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.y > size.x else Camera3D.KEEP_HEIGHT
	_arm.spring_length = lerpf(_arm.spring_length, 8.0 if is_car else 5.0, 4.0 * delta)
	if is_car and _idle > 1.5 and absf(target.forward_speed()) > 1.0:
		yaw = lerp_angle(yaw, target.rotation.y, 2.5 * delta)
	var goal := target.global_position + Vector3(0, 2.0 if is_car else 1.7, 0)
	global_position = global_position.lerp(goal, clampf(14.0 * delta, 0.0, 1.0))
	rotation = Vector3(pitch, yaw, 0)
