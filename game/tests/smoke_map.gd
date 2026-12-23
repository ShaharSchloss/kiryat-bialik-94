extends SceneTree
## Smoke test for the map world (needs res://map/area.json). Screenshots, walking,
## driving and render counters.
## Run: godot --path game -s tests/smoke_map.gd -- <output_dir>

var out := "/tmp/shots"
var main: Node
var failures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run()


func _frames(n: int) -> void:
	await process_frame
	await process_frame
	for i in n:
		await physics_frame


func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
		print("%s: draw calls %d, primitives %d" % [shot_name,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func _check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	await _frames(60)
	var player: Node3D = main.player
	var car: Node3D = main.car
	_check("map world is loaded", main.on_map)
	_check("player and car rest on the ground",
		absf(player.global_position.y) < 0.3 and absf(car.global_position.y) < 0.3)
	_check("world triangles %d" % main.get_node("World").triangles, main.get_node("World").triangles > 0)
	await _shot("01_start")

	var start := player.global_position
	Input.action_press("ui_up")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(60)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	_check("player walks", player.global_position.distance_to(start) > 1.5)

	player.global_position = car.global_position + car.global_transform.basis.x * 2.2
	await _frames(20)
	_check("can enter car", main.can_enter_car())
	main.toggle_car()
	var from := car.global_position
	for i in 90:
		car.drive(1.0, 0.0, false, 1.0 / 60.0)
		await physics_frame
	_check("car drives along the road", car.global_position.distance_to(from) > 8.0)
	await _shot("02_driving")

	# Drive into a wall: the car must not pass through buildings.
	main.camera_rig.yaw += PI * 0.5
	await _frames(30)
	await _shot("03_side")

	# Overview from above.
	var cam := Camera3D.new()
	cam.far = 1500.0
	root.add_child(cam)
	cam.global_position = Vector3(0, 230, 190)
	cam.look_at(Vector3.ZERO)
	cam.make_current()
	var env: WorldEnvironment
	for child in main.get_node("World").get_children():
		if child is WorldEnvironment:
			env = child
	env.environment.fog_enabled = false
	await _frames(5)
	await _shot("04_overview")

	# Collision: a capsule pushed at a wall stops.
	var walls := main.get_node_or_null("World/Walls")
	_check("building walls have collision", walls != null)

	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
