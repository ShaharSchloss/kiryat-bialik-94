extends SceneTree
## Pictures of the street from fixed places. godot -s tests/streets.gd -- out x,y,z,tx,ty,tz ...
var main: Node

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	for i in 20:
		await physics_frame
	main.controls.visible = false
	var cam := Camera3D.new()
	cam.far = 500
	root.add_child(cam)
	cam.make_current()
	cam.fov = 62
	for k in range(1, args.size()):
		var n := (args[k] as String).split_floats(",")
		main.player.global_position = Vector3(n[0], 0.2, n[2]) + (Vector3(n[0] - n[3], 0, n[2] - n[5])).normalized() * 3.0
		cam.global_position = Vector3(n[0], n[1], n[2])
		cam.look_at(Vector3(n[3], n[4], n[5]))
		for i in 8:
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/st%d.png" % [args[0], k])
	print("mem tex %.1f MB buf %.1f" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)/1048576.0])
	quit()
