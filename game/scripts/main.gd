extends Node3D
## Blockout test scene: walk, drive, look around. All geometry and textures are
## generated in code, so the repository holds no third-party assets.

const CampusBuilder := preload("res://scripts/campus_builder.gd")
const Player := preload("res://scripts/player.gd")
const Car := preload("res://scripts/car.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const MapBuilder := preload("res://scripts/map_builder.gd")
const Students := preload("res://scripts/students.gd")

## Written by tools/osm_to_map.py. Without it the hand-built ORT campus is used.
const MAP_PATH := "res://map/area.json"

var player: CharacterBody3D
var car: CharacterBody3D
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

	car = Car.new()
	car.name = "Car"
	add_child(car)
	car.global_position = world.spawn_car
	car.rotation.y = world.spawn_yaw if on_map else world.car_yaw

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.snap_to(player, world.spawn_yaw)

	var layer := CanvasLayer.new()
	add_child(layer)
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


## Phones report very high pixel densities; render 3D at a lower resolution there.
func _apply_render_scale() -> void:
	var size := DisplayServer.window_get_size()
	var short_side := float(mini(size.x, size.y))
	get_viewport().scaling_3d_scale = clampf(800.0 / maxf(short_side, 1.0), 0.5, 1.0)


func can_enter_car() -> bool:
	return not driving and player.global_position.distance_to(car.global_position) < 3.8


func toggle_car() -> void:
	if driving:
		var side: Vector3 = car.global_transform.basis.x
		var spot: Vector3 = car.global_position - side * 2.0
		if not _is_free(spot):
			spot = car.global_position + side * 2.0
		if not _is_free(spot):
			return
		driving = false
		car.active = false
		player.set_enabled(true)
		player.global_position = spot + Vector3(0, 0.1, 0)
		player.rotation.y = car.rotation.y
		_radio(false)
	elif can_enter_car():
		driving = true
		car.active = true
		player.set_enabled(false)
		_radio(true)


## The car radio lives in the web page (web/radio.js).
func _radio(on: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbRadio && window.kbRadio.setDriving(%s)" % ("true" if on else "false"))


func _is_free(spot: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), spot + Vector3(0, 1.05, 0))
	query.collision_mask = 1 | 16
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
	controls.set_state(driving, can_enter_car())
	if students:
		controls.set_others(students.positions(), Vector2(car.global_position.x, car.global_position.z),
			player.global_position.y)
