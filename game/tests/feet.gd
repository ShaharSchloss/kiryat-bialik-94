extends SceneTree
## Shoes and hems close up. godot -s tests/feet.gd -- out
const Character := preload("res://scripts/character.gd")
var main: Node
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _shot(path: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for i in 5: await physics_frame
	main.controls.visible = false
	main.player.global_position = Vector3(20, 0.2, 60)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for n in [main.students, main.streets, main.vehicles, main.car]: n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var turn := Basis(Vector3.UP, 4.8)
	var base := Vector3(14, 0, 34)
	for row in 2:
		var made := []
		for i in 8:
			var p := Character.make({"female": i % 2 == 1, "top": i if row == 0 else (i + 3) % 8, "shirt": Color.from_hsv(i / 8.0, 0.6, 0.7), "bottom": [0, 3, 2, 3, 1, 0, 2, 3][i] if row == 0 else [4, 5, 0, 1, 2, 4, 5, 3][i],
				"face": [0, 2][i % 2], "hair_style": [0, 4][i % 2], "shoes": [0, 0, 1, 1, 2, 3, 3, 3][i] if row == 0 else [3, 2, 1, 3, 0, 1, 0, 2][i], "pants": Color(0.25, 0.32, 0.48)})
			root.add_child(p.root)
			p.root.position = base + turn * Vector3((i - 3.5) * 0.52, 0, 0)
			p.root.rotation.y = 4.8 + 0.55
			Character.swing(p, i * 0.8, 0.45 if i % 3 else 0.0)
			made.append(p)
		cam.fov = 34
		cam.global_position = base + turn * Vector3(0, 0.75, -3.6)
		cam.look_at(base + turn * Vector3(0, 0.16, 0))
		cam.fov = 60 * 9.0 / 16.0
		await _shot("%s/feet%d.png" % [out, row])
		cam.global_position = base + turn * Vector3(0, 1.15, -3.4)
		cam.look_at(base + turn * Vector3(0, 0.98, 0))
		await _shot("%s/hem%d.png" % [out, row])
		for p in made: p.root.free()
	quit()
