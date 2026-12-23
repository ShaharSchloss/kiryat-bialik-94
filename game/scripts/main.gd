extends Node3D
## Blockout test scene: walk, drive, look around. All geometry and textures are
## generated in code, so the repository holds no third-party assets.

const CampusBuilder := preload("res://scripts/campus_builder.gd")
const Player := preload("res://scripts/player.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const MapBuilder := preload("res://scripts/map_builder.gd")
const Students := preload("res://scripts/students.gd")

## Written by tools/osm_to_map.py. Without it the hand-built ORT campus is used.
const MAP_PATH := "res://map/area.json"

var player: CharacterBody3D
## The vehicle in use (or last used); the others are parked in `vehicles`.
var car: CharacterBody3D
var vehicles: Node3D
var camera_rig: Node3D
var controls: Control
var driving := false
var on_map := false
var students: Node3D


func _ready() -> void:
	on_map = FileAccess.file_exists(MAP_PATH)
	var world: Node3D = MapBuilder.new() if on_map else CampusBuilder.new()
	world.name = "World"
	add_child(world)
	if on_map:
		world.build_map(JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH)))
	else:
		world.build()
		students = Students.new()
		students.name = "Students"
		add_child(students)
		students.build()

	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = world.spawn_player
	player.rotation.y = world.spawn_yaw

	vehicles = Vehicles.new()
	vehicles.name = "Vehicles"
	add_child(vehicles)
	if not on_map:
		vehicles.setup(world.map_vehicles)
	car = vehicles.spawn({"kind": "car", "paint": "car_red"}, world.spawn_car,
		world.spawn_yaw if on_map else world.car_yaw)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.snap_to(player, world.spawn_yaw)

	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_vignette())
	controls = TouchControls.new()
	controls.name = "Controls"
	controls.on_map = on_map
	if not on_map:
		controls.blocks = world.map_blocks
		controls.roads = world.map_roads
		controls.court = world.map_court
		controls.ovals = world.map_ovals
		controls.fences = world.map_fences
		controls.places = world.map_places
	layer.add_child(controls)
	controls.action_pressed.connect(toggle_car)
	controls.look_dragged.connect(camera_rig.add_look)

	get_viewport().size_changed.connect(_apply_render_scale)
	_apply_render_scale()


func _vignette() -> TextureRect:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	fade.colors = PackedColorArray([Color(0.10, 0.04, 0.06, 0.0), Color(0.10, 0.04, 0.06, 0.0),
		Color(0.10, 0.04, 0.06, 0.40)])
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.12, 0.5)
	texture.width = 256
	texture.height = 256
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Phones report very high pixel densities; render 3D at a lower resolution there.
func _apply_render_scale() -> void:
	var size := DisplayServer.window_get_size()
	var short_side := float(mini(size.x, size.y))
	get_viewport().scaling_3d_scale = clampf(800.0 / maxf(short_side, 1.0), 0.5, 1.0)


## What the button would get into: -2 nothing, -1 the live vehicle, else a parked one.
func _target() -> int:
	var found: Array = vehicles.nearest(player.global_position)
	var score: float = player.global_position.distance_to(car.global_position) / Vehicles.reach(car.spec)
	if score < 1.0 and score <= found[1] and vehicles.clear_between(player.global_position, car.global_position):
		return -1
	return found[0] if found[0] >= 0 else -2


func can_enter_car() -> bool:
	return not driving and _target() != -2


func toggle_car() -> void:
	if driving:
		var right: Vector3 = car.global_transform.basis.x
		var back: Vector3 = car.global_transform.basis.z
		var side := 1.15 if car.two_wheels() else 2.0
		var end := 1.7 if car.two_wheels() else 3.2
		for offset in [-right * side, right * side, back * end, -back * end]:
			var spot: Vector3 = car.global_position + offset
			if _is_free(spot):
				driving = false
				car.active = false
				player.set_enabled(true)
				player.global_position = spot + Vector3(0, 0.15, 0)
				player.rotation.y = car.rotation.y
				_radio(false)
				return
	elif can_enter_car():
		var index := _target()
		if index >= 0:
			var previous := car
			car = vehicles.take(index)
			vehicles.park(previous)
		driving = true
		car.active = true
		player.set_enabled(false)
		camera_rig.yaw = car.rotation.y
		_radio(true)


## The radio lives in the web page (web/radio.js). Each vehicle has its own
## number, so it stays tuned to the station last chosen in it.
func _radio(on: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbRadio && window.kbRadio.setDriving(%s, %d)"
			% ["true" if on else "false", car.spec.get("id", 0)])


func _is_free(spot: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), spot + Vector3(0, 1.05, 0))
	query.collision_mask = 1 | 16 | 32
	query.exclude = [car.get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _physics_process(delta: float) -> void:
	var move: Vector2 = controls.move_vector()
	if driving:
		car.drive(-move.y, move.x, controls.sprint_held(), delta)
		player.global_position = car.global_position
		camera_rig.follow(car, delta, true)
	else:
		car.drive(0.0, 0.0, false, delta)
		player.walk(move, camera_rig.yaw, controls.sprint_held(), delta)
		camera_rig.follow(player, delta, false)
	var body: Node3D = car if driving else player
	controls.set_view(body.global_position, body.rotation.y, camera_rig.yaw)
	var target := -2 if driving else _target()
	var two: bool = car.two_wheels() if driving or target == -1 else (target >= 0 and vehicles.parked[target].spec.kind != "car")
	controls.set_state(driving, target != -2, two)
	if students:
		controls.set_others(students.positions(), Vector2(car.global_position.x, car.global_position.z),
			player.global_position.y)
