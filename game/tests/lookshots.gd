extends SceneTree
## Screenshots from fixed camera positions, to compare graphics changes.
##   godot --path game -s tests/lookshots.gd -- /tmp/out [view names...]
## Views with a camera use it; the others use the game's own follow camera.

const VIEWS := [
	# name, player position, camera yaw, camera position or null, look-at or null
	["01_courtyard", Vector3(-8, 0.2, 12), 0.0, null, null],
	["02_person", Vector3(-8, 0.2, 8), 0.0, Vector3(-9.2, 1.7, 5.6), Vector3(-8, 1.1, 8)],
	["03_friends", Vector3(1.0, 0.2, -9.5), 0.0, Vector3(2.0, 1.8, -9.6), Vector3(4.6, 1.0, -13.0)],
	["04_building200", Vector3(2, 0.2, 6), -PI * 0.5, null, null],
	["05_street", Vector3(20, 0.2, 33.5), PI * 0.5, null, null],
	["06_bikes", Vector3(55, 0.2, 29.5), 0.5, Vector3(55.5, 2.0, 30.0), Vector3(49.0, 0.6, 25.5)],
	["07_gate", Vector3(-19.5, 0.2, 31), 0.0, null, null],
	["08_pitch", Vector3(-122, 0.2, -40), 0.35, null, null],
	["09_corridor", Vector3(20.5, 0.2, 10), 0.0, null, null],
	["10_skyline", Vector3(-30, 0.2, 22), 0.8, Vector3(-55, 12, 45), Vector3(0, 4, -10)],
]

var main: Node


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/look"
	var only := args.slice(1)
	await _frames(20)
	main.controls.visible = false
	for view in VIEWS:
		if not only.is_empty() and not view[0] in only:
			continue
		main.player.global_position = view[1]
		main.player.rotation.y = view[2]
		main.camera_rig.yaw = view[2]
		var cam: Camera3D
		if view[3] != null:
			cam = Camera3D.new()
			cam.fov = 55.0
			cam.far = 400.0
			root.add_child(cam)
			cam.global_position = view[3]
			cam.look_at(view[4])
			cam.make_current()
		await _frames(45)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, view[0]])
		print("%s: draw calls %d, primitives %d" % [view[0],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if cam:
			cam.queue_free()
			await _frames(2)
	quit()
