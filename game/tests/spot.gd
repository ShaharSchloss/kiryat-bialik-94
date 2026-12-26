extends SceneTree
## Stands where a friend stood when they opened the form, and takes a picture.
## Run: godot --path game -s tests/spot.gd -- <pos> <view> <file.png>
## with `pos` and `view` as they came with the form.


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var pos := args[0].split_floats(",")
	var view := args[1].split_floats(",")
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await physics_frame
	main.player.global_position = Vector3(pos[0], pos[1] + 0.05, pos[2])
	main.player.rotation.y = deg_to_rad(view[0])
	main.player.reset_physics_interpolation()
	main.camera_rig.pitch = deg_to_rad(view[1])
	main.camera_rig.zoom = view[2]
	main.camera_rig.snap_to(main.player, deg_to_rad(view[0]))
	while main.loading():
		await process_frame
	for i in 60:
		await physics_frame
	print("%s | %s" % [main.spot().place, main.spot()])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[2])
	quit()
