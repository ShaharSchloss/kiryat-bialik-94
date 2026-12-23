extends SceneTree
## Smoke test: drives the game with synthetic touches and saves screenshots.
## Run: godot --path game -s tests/smoke.gd -- <output_dir>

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
	# Slow renderers run several physics steps per rendered frame, so also wait
	# for rendered frames to make sure queued input events were delivered.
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


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = root.get_final_transform() * pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(index: int, pos: Vector2, relative: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = root.get_final_transform() * pos
	e.relative = root.get_final_transform().basis_xform(relative)
	Input.parse_input_event(e)


func _check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	await _frames(40)
	var player: Node3D = main.player
	var car: Node3D = main.car
	var size: Vector2 = main.controls.size
	await _shot("01_start")

	var start := player.global_position
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(60)
	_check("joystick walks forward", player.global_position.z < start.z - 2.0)

	var yaw: float = main.camera_rig.yaw
	_touch(1, Vector2(size.x * 0.7, 300), true)
	_drag(1, Vector2(size.x * 0.7 + 100, 300), Vector2(100, 0))
	await _frames(5)
	_check("second finger turns camera while walking", absf(main.camera_rig.yaw - yaw) > 0.3)
	_touch(1, Vector2(size.x * 0.7 + 100, 300), false)
	_touch(0, Vector2(200, size.y - 320), false)
	await _frames(10)

	# Curb: walk from the road up onto the south sidewalk.
	player.global_position = Vector3(-12, 0.1, 3.5)
	main.camera_rig.yaw = PI
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(50)
	_touch(0, Vector2(200, size.y - 320), false)
	_check("character steps onto the curb", player.global_position.z > 6.0 and player.global_position.y > 0.08)

	# School yard view.
	player.global_position = Vector3(-6, 0.1, -13)
	main.camera_rig.yaw = 0.0
	await _frames(60)
	await _shot("02_school")

	player.global_position = car.global_position + Vector3(0, 0, 2.2)
	await _frames(10)
	_check("enter button offered next to car", main.can_enter_car())
	_touch(2, Vector2(size.x - 270, size.y - 100), true)
	_touch(2, Vector2(size.x - 270, size.y - 100), false)
	await _frames(5)
	_check("button enters car", main.driving)

	var car_start := car.global_position
	main.camera_rig.yaw = car.rotation.y
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(120)
	await _shot("03_driving")
	_check("car accelerates", car.global_position.distance_to(car_start) > 10.0)
	_check("car stays on the ground", absf(car.global_position.y) < 0.3)
	_drag(0, Vector2(300, size.y - 300), Vector2(100, 20))
	await _frames(60)
	_check("car steers", absf(angle_difference(car.rotation.y, PI * 0.5)) > 0.3)
	_touch(0, Vector2(300, size.y - 300), false)
	await _frames(150)
	_touch(2, Vector2(size.x - 270, size.y - 100), true)
	_touch(2, Vector2(size.x - 270, size.y - 100), false)
	await _frames(20)
	_check("button exits car", not main.driving and player.visible)

	player.global_position = Vector3(14, 0.1, -3)
	main.camera_rig.yaw = PI + 0.5
	await _frames(60)
	await _shot("04_street")

	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
