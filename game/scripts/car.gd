extends CharacterBody3D
## Arcade vehicle: a saloon, a trail bike or a scooter. Throttle, speed-dependent
## steering, lateral grip and handbrake drift.

const Fleet := preload("res://scripts/fleet.gd")
const Bikes := preload("res://scripts/bike_90s.gd")
const Character := preload("res://scripts/character.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Dents := preload("res://scripts/dents.gd")

## Struck something at `speed` m/s; `normal` points away from it.
signal crashed(other: Object, normal: Vector3, speed: float)

## Top speed, reverse, acceleration, turn rate, grip per kind.
const STATS := {
	"car": [22.0, 7.0, 9.0, 1.9, 9.0],
	"big": [24.0, 3.0, 11.0, 2.3, 11.0],
	"moped": [15.0, 3.0, 6.5, 2.4, 11.0],
	"scooter": [14.0, 3.0, 6.0, 2.6, 11.0],
}
const BRAKE := 20.0
const DRAG := 3.0

## {kind, paint, accent, square, style}; set before the node enters the tree.
var spec := {"kind": "car", "paint": "car_red"}
var active := false
var _visual: Node3D
var _rider: Node3D
var _rider_look := -1  # the Wardrobe.version the rider is dressed in
var _driver: MeshInstance3D
var _wheels: Array[Node3D] = []
var _radius: Array[float] = []
var _front: Array[Node3D] = []
var _tail_mat: StandardMaterial3D
var _headlight: SpotLight3D
## 0 as new, 1 a wreck that can only crawl.
var damage := 0.0
## Lying on its side after a spill.
var fallen := false
var spin := 0.0
var _hit_wait := 0.0
var _body_parts: Array[MeshInstance3D] = []
var _body_meshes: Array[ArrayMesh] = []
var _smoke: CPUParticles3D


## Height of the pavement the wheels stand on (the road and the yard are at 0).
static func pavement(at: Vector3) -> float:
	# The far pavement stops where HaHagana, Hermon and HaGalil come out.
	var mouth: bool = (at.x > -87.5 and at.x < -80.5) or (at.x > -10.7 and at.x < -4.7) or at.x > 73.6
	var on: bool = at.y < 0.5 and ((at.z > 25.0 and at.z < 29.15) or (at.z > 37.85 and at.z < 40.6 and not mouth))
	return 0.12 if on else 0.0


func two_wheels() -> bool:
	return spec.kind != "car"


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 16 | 32  # ignores curbs, collides with buildings and fences

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.0, 1.8)
	shape.position.y = 0.75
	if not two_wheels():
		var ends := Fleet.car_ends(Fleet.style(spec))
		box.size = Vector3(1.8, 1.2, ends.y - ends.x - 0.2)
		shape.position.z = (ends.x + ends.y) * 0.5
	shape.shape = box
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
	var mats: Dictionary = Fleet.materials().duplicate()
	# Its own tail lamps, which light when it brakes.
	_tail_mat = (mats["car_tail"] as StandardMaterial3D).duplicate()
	mats["car_tail"] = _tail_mat
	_tail_mat.emission_enabled = true
	_tail_mat.emission = Color(1.0, 0.05, 0.02)
	_tail_mat.emission_energy_multiplier = 0.4
	if two_wheels():
		_build_bike(mats)
	else:
		_build_car(mats)


func _build_car(mats: Dictionary) -> void:
	var kind := Fleet.style(spec)
	var body := Fleet.car_body(kind, 0)
	for key in body:
		var mi := MeshInstance3D.new()
		mi.mesh = body[key]
		mi.material_override = mats[Fleet.colour(spec, key)]
		_visual.add_child(mi)
		_body_parts.append(mi)
		_body_meshes.append(body[key])
	damage = spec.get("damage", 0.0)
	_show_dents()
	var wheel := Fleet.car_wheel(kind, 0)
	for at in Fleet.car_wheel_places(kind):
		var pivot := Node3D.new()
		pivot.position = at.origin
		_visual.add_child(pivot)
		var spin := Node3D.new()
		pivot.add_child(spin)
		var mi := MeshInstance3D.new()
		mi.mesh = wheel
		mi.material_override = mats["car_detail"]
		mi.basis = at.basis
		spin.add_child(mi)
		_wheels.append(spin)
		_radius.append(at.origin.y)
		if at.origin.z < 0:
			_front.append(pivot)

	_driver = MeshInstance3D.new()
	_driver.mesh = Fleet.driver(kind, 1)
	_driver.material_override = mats["car_detail"]
	_driver.visible = false
	_visual.add_child(_driver)

	_headlight = SpotLight3D.new()
	_headlight.position = Vector3(0, 0.85, Fleet.car_ends(kind).x - 0.1)
	_headlight.rotation.x = deg_to_rad(-8.0)
	_headlight.spot_range = 24.0
	_headlight.spot_angle = 34.0
	_headlight.light_energy = 3.0
	_headlight.light_color = Color(1.0, 0.93, 0.78)
	_headlight.visible = false
	add_child(_headlight)


func _build_bike(mats: Dictionary) -> void:
	var frame := Fleet.bike_frame(spec)
	for key in frame:
		_attach(_visual, frame[key], mats[Fleet.colour(spec, key)])
	for info in Bikes.wheels(spec):
		var spin := Node3D.new()
		spin.position = Vector3(0, info[1], info[0])
		_visual.add_child(spin)
		var hub := Node3D.new()
		hub.position.y = -info[1]
		spin.add_child(hub)
		_attach(hub, Fleet.bike_wheel(info), mats["car_detail"])
		_wheels.append(spin)
		_radius.append(info[1])

	_seat_rider()


## The player in the saddle, leaning to the handlebar.
func _seat_rider() -> void:
	if _rider:
		_rider.queue_free()
	_rider_look = Wardrobe.version
	var scooter: bool = spec.kind == "scooter"
	var rider := Character.make(Wardrobe.look())
	_rider = rider.root
	var seat := Vector2(0.80, 0.36) if scooter else Vector2(0.93, 0.28)  # height, z
	_rider.position = Vector3(0, seat.x - 0.84, seat.y - 0.03)
	if scooter:
		Character.sit(rider, 1.45, 1.35, 0.82, 0.45, 0.22)
	else:
		Character.sit(rider, 1.22, 1.20, 0.60, 0.70, 0.30)
	_rider.visible = false
	_visual.add_child(_rider)


func _attach(parent: Node3D, mesh: ArrayMesh, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)


func _show_dents() -> void:
	for i in _body_parts.size():
		_body_parts[i].mesh = Dents.apply(_body_meshes[i], spec.get("dents", []))
	if damage > 0.55 and not _smoke:
		_smoke = _make_smoke()
		add_child(_smoke)
	if _smoke:
		_smoke.emitting = damage > 0.55


func _make_smoke() -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0, 1.0, -1.6)
	smoke.amount = 14
	smoke.lifetime = 1.6
	smoke.direction = Vector3.UP
	smoke.spread = 22.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.3
	smoke.gravity = Vector3(0.2, 0.4, 0)
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.2
	var puff := SphereMesh.new()
	puff.radius = 0.16
	puff.height = 0.32
	puff.radial_segments = 6
	puff.rings = 3
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.22, 0.21, 0.22, 0.45)
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = grey
	smoke.mesh = puff
	return smoke


## Take a blow: `from` is where it landed, in world coordinates.
func hurt(from: Vector3, speed: float) -> void:
	damage = minf(damage + maxf(speed - 3.0, 0.0) * 0.028, 1.0)
	spec.damage = damage
	if two_wheels():
		return
	var at := to_local(from)
	at = Vector3(clampf(at.x, -0.95, 0.95), 0.75, clampf(at.z, -2.15, 2.15))
	var way := -Vector3(at.x, 0, at.z * 0.55)
	Dents.add(spec, at, way, speed * 0.02)
	_show_dents()


func repair() -> void:
	damage = 0.0
	spec.erase("damage")
	spec.erase("dents")
	fallen = false
	if not two_wheels():
		_show_dents()


func forward_speed() -> float:
	return velocity.dot(-global_transform.basis.z)


## throttle and steer are in [-1, 1].
func drive(throttle: float, steer: float, handbrake: bool, delta: float) -> void:
	var stats: Array = STATS[spec.kind]
	# A battered car is slower and pulls to one side.
	var sound := 1.0 - 0.5 * damage
	var accel: float = stats[2] * sound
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
	speed = clampf(speed, -stats[1], stats[0] * sound)

	var authority := clampf(absf(speed) / (3.0 if two_wheels() else 6.0), 0.0, 1.0)
	var turn: float = -steer * stats[3] * authority * signf(speed)
	if handbrake:
		turn *= 1.5
	if damage > 0.3 and active:
		turn += (damage - 0.3) * 0.22 * clampf(absf(speed) / 6.0, 0.0, 1.0)
	rotate_y((turn + spin) * delta)
	spin *= exp(-3.5 * delta)

	var grip: float = (4.0 if two_wheels() else 1.6) if handbrake else stats[4]
	slide = lerpf(slide, 0.0, clampf(grip * delta, 0.0, 1.0))
	forward = -global_transform.basis.z
	right = global_transform.basis.x
	velocity = forward * speed + right * slide + Vector3(0, -4.0, 0)
	var before := velocity
	move_and_slide()
	_hit_wait -= delta
	_collide(before)

	for i in _wheels.size():
		_wheels[i].rotate_x(-speed * delta / _radius[i])
	for pivot in _front:
		pivot.rotation.y = lerpf(pivot.rotation.y, -steer * 0.45, 10.0 * delta)
	_visual.position.y = pavement(global_position)
	if two_wheels():
		# Lean into the turn; rest on the stand when nobody is aboard.
		var lean := -steer * clampf(absf(speed) / 10.0, 0.0, 1.0) * 0.42 if active else 0.08
		if fallen:
			lean = 1.38
		_visual.rotation.z = lerpf(_visual.rotation.z, lean, clampf(6.0 * delta, 0.0, 1.0))
		if active and _rider_look != Wardrobe.version:  # been to the shops since
			_seat_rider()
		_rider.visible = active
	else:
		_driver.visible = active
	_tail_mat.emission_energy_multiplier = 3.0 if (braking and active) else 0.4
	if _headlight:
		_headlight.visible = active and damage < 0.5


## The hardest thing run into this frame: bounce off it and turn, as weight does.
func _collide(before: Vector3) -> void:
	if _hit_wait > 0.0:
		return
	var hardest := 3.0
	var normal := Vector3.ZERO
	var point := Vector3.ZERO
	var other: Object = null
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var n := hit.get_normal()
		if absf(n.y) > 0.6:
			continue
		var into := -before.dot(n)
		if into > hardest:
			hardest = into
			normal = n
			point = hit.get_position()
			other = hit.get_collider()
	if other == null:
		return
	_hit_wait = 0.45
	velocity += normal * hardest * 0.32  # a short bounce back
	var arm := point - global_position
	spin = clampf(arm.cross(normal * hardest).y * 0.16, -2.6, 2.6)
	hurt(point, hardest)
	crashed.emit(other, normal, hardest)
