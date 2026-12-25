extends SceneTree
## Someone being talked to, close up, at a few moments.
var main: Node
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for i in 5: await physics_frame
	load("res://scripts/character.gd").build_some(main._unbuilt, 60000.0)
	main.controls.visible = false
	var cam := Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	cam.make_current()
	var S = main.students
	var n := 0
	for i in S._people.size():
		if S.kind_of(i) != "student" or S.person(i).seated == (n < 2) or n > 3: continue
		var p: Vector3 = S.position_of(i)
		var r: Node3D = S.person(i).root
		var at := p + r.global_basis * Vector3(0.35, 1.45, -1.5)
		main.player.global_position = p + r.global_basis * Vector3(0, 0.1, -3)
		main.talk.say(i, at)
		for k in 14: await physics_frame
		p = S.position_of(i)
		cam.global_position = p + Vector3(at.x - p.x, 0, at.z - p.z).normalized() * 1.5 + Vector3(0, 1.45, 0)
		cam.look_at(p + Vector3(0, 1.15 if S.person(i).seated else 1.35, 0))
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/t%d.png" % [out, n])
		if n == 3:
			cam.global_position = p + Vector3(1.5, 2.6, 1.5)
			cam.look_at(p + Vector3(0, 0.8, 0))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/t4.png" % out)
		n += 1
	quit()
