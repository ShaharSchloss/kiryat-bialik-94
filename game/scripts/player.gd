extends CharacterBody3D
## On-foot character (shared low-poly model, see character.gd).

const Character := preload("res://scripts/character.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")

const WALK_SPEED := 3.6
const RUN_SPEED := 7.0
const GRAVITY := 18.0

var _body: Node3D
var _parts: Dictionary
var _phase := 0.0
## Seconds since being thrown off a motorbike, -1 when on your feet.
var _thrown := -1.0


## Over the handlebars: fly, lie a moment, get up.
func throw(speed: Vector3) -> void:
	velocity = speed
	_thrown = 0.0


func is_down() -> bool:
	return _thrown >= 0.0


func _tumble(delta: float) -> void:
	_thrown += delta
	velocity.y -= GRAVITY * delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	move_and_slide()
	var tip := clampf(_thrown / 0.35, 0.0, 1.0) if _thrown < 1.9 else 1.0 - clampf((_thrown - 1.9) / 0.7, 0.0, 1.0)
	_body.rotation.x = -tip * PI * 0.48
	_body.position.y = tip * 0.2
	Character.swing(_parts, _thrown * 9.0 if _thrown < 0.5 else 0.0, 1.0 if _thrown < 0.5 else 0.0)
	if _thrown > 2.6:
		_thrown = -1.0
		_body.rotation.x = 0.0
		_body.position.y = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 8 | 16 | 32  # world, curbs, vehicles, fences
	floor_max_angle = deg_to_rad(55.0)
	floor_snap_length = 0.25

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)

	dress()


## In the clothes and the hair chosen in the shops (wardrobe.gd); at first white
## T-shirt, jeans, white trainers and a red backpack.
func dress() -> void:
	if _body:
		_body.queue_free()
	_parts = Character.make(Wardrobe.look())
	_body = _parts.root
	add_child(_body)


## Seated in a shop chair, or up again.
func sit(on: bool) -> void:
	_body.position.y = -0.40 if on else 0.0
	if on:
		Character.seated(_parts, 0, 1.50, 1.40, 0.0, 0.0)
	else:
		Character.swing(_parts, 0.0, 0.0)


func show_body(on: bool) -> void:
	_body.visible = on


func set_enabled(on: bool) -> void:
	visible = on
	velocity = Vector3.ZERO
	collision_layer = 4 if on else 0
	collision_mask = (1 | 2 | 8 | 16 | 32) if on else 0


## Off the ground for a shot or a block; only the figure rises.
func set_jump(height: float) -> void:
	_body.position.y = height


func is_jumping() -> bool:
	return _body.position.y > 0.01


func reach_up() -> void:
	Character.jumpshot(_parts)


## `input` is the joystick vector (y negative = forward), relative to the camera.
func walk(input: Vector2, camera_yaw: float, running: bool, delta: float, pace := 1.0) -> void:
	if _thrown >= 0.0:
		_tumble(delta)
		return
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	var speed := (RUN_SPEED if running else WALK_SPEED) * pace
	velocity.x = move_toward(velocity.x, dir.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 30.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()

	var planar := Vector2(velocity.x, velocity.z).length()
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)
	_phase += planar * delta * 2.4
	Character.swing(_parts, _phase, clampf(planar / RUN_SPEED, 0.0, 1.0) * 1.1)
