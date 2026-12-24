extends Node3D
## Third-person orbit camera with wall avoidance; swings behind the car while driving.

var yaw := 0.0
var pitch := deg_to_rad(-9.0)
var _arm: SpringArm3D
var _camera: Camera3D
var _idle := 10.0
## Chosen with a pinch or the mouse wheel: 1 is the usual distance.
var zoom := 1.0
var _shake := 0.0


## A jolt, dying away.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(delta: float) -> void:
	_shake *= exp(-7.0 * delta)
	if _camera:
		_camera.h_offset = randf_range(-_shake, _shake) if _shake > 0.004 else 0.0
		_camera.v_offset = randf_range(-_shake, _shake) if _shake > 0.004 else 0.0

const ZOOM_NEAR := 0.55
const ZOOM_FAR := 2.0


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.collision_mask = 1
	_arm.spring_length = 4.2
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	_arm.shape = probe
	add_child(_arm)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.far = 400.0
	_arm.add_child(_camera)
	_camera.make_current()


func add_look(relative: Vector2) -> void:
	yaw = wrapf(yaw - relative.x * 0.006, -PI, PI)
	pitch = clampf(pitch - relative.y * 0.004, deg_to_rad(-60.0), deg_to_rad(12.0))
	_idle = 0.0


func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, ZOOM_NEAR, ZOOM_FAR)


func snap_to(target: Node3D, new_yaw: float) -> void:
	yaw = new_yaw
	global_position = target.global_position + Vector3(0, 1.6, 0)
	rotation = Vector3(pitch, yaw, 0)
	reset_physics_interpolation()


## The fixed view of a match: from `from`, looking at `at`.
func watch(from: Vector3, at: Vector3, delta: float, angle := 70.0, quick := 5.0) -> void:
	_camera.fov = angle
	var size := get_viewport().get_visible_rect().size
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.y > size.x else Camera3D.KEEP_HEIGHT
	_arm.spring_length = 0.0
	global_position = global_position.lerp(from, clampf(quick * delta, 0.0, 1.0))
	var way := at - global_position
	rotation = Vector3(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z), 0)
	_camera.rotation = Vector3.ZERO


func follow(target: Node3D, delta: float, is_car: bool) -> void:
	var bike: bool = is_car and target.two_wheels()
	_idle += delta
	var size := get_viewport().get_visible_rect().size
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.y > size.x else Camera3D.KEEP_HEIGHT
	# A car is long: however close the player zooms, stay behind its tail.
	var usual := (5.0 if bike else 6.8) if is_car else 4.2
	var wanted := maxf(usual * zoom, 4.2 if is_car and not bike else 2.2)
	_arm.spring_length = lerpf(_arm.spring_length, wanted, 6.0 * delta)
	_camera.fov = 70.0
	if is_car and _idle > 1.5 and absf(target.forward_speed()) > 1.0:
		yaw = lerp_angle(yaw, target.rotation.y, 2.5 * delta)
	var goal := target.global_position + Vector3(0, 1.9 if is_car else 1.6, 0)
	global_position = global_position.lerp(goal, clampf(14.0 * delta, 0.0, 1.0))
	rotation = Vector3(pitch, yaw, 0)
	# Pressed against a wall the camera would sit inside the walker's head.
	if not is_car:
		var length := _arm.get_hit_length()
		target.show_body(length <= 0.0 or length > 0.85)
