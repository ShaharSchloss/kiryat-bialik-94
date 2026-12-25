extends SceneTree
## Every kind of clothing, face and haircut of the game's people. -- out mode
const Character := preload("res://scripts/character.gd")
const People := preload("res://scripts/people.gd")
var main: Node

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()

func shot(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in 20:
		await physics_frame
	main.controls.visible = false
	main.player.global_position = Vector3(20, 0.2, 60)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for n in [main.students, main.streets, main.vehicles, main.car]:
		n.visible = false
	var cam := Camera3D.new()
	cam.far = 500
	root.add_child(cam)
	cam.make_current()
	var skins := [Color(0.80, 0.60, 0.47), Color(0.84, 0.65, 0.53), Color(0.47, 0.31, 0.22), Color(0.72, 0.52, 0.39)]
	var hairs := [Color(0.10, 0.07, 0.05), Color(0.30, 0.18, 0.09), Color(0.72, 0.54, 0.26), Color(0.45, 0.44, 0.43), Color(0.52, 0.20, 0.07)]
	var cloth := [Color(0.75, 0.16, 0.14), Color(0.45, 0.62, 0.85), Color(0.18, 0.45, 0.28), Color(0.15, 0.25, 0.55), Color(0.45, 0.08, 0.14), Color(0.30, 0.42, 0.62), Color(0.10, 0.56, 0.56), Color(0.95, 0.78, 0.25)]
	var pants := [Color(0.21, 0.31, 0.50), Color(0.26, 0.30, 0.19), Color(0.62, 0.53, 0.36), Color(0.45, 0.08, 0.14), Color(0.52, 0.64, 0.80), Color(0.10, 0.10, 0.11)]
	var made := []
	var yaw := 4.8
	var turn := Basis(Vector3.UP, yaw)
	var base := Vector3(-3.0, 0.02, 34.4)
	if args[1] == "all":
		for i in 16:
			var girl := i >= 8
			var look := {"female": girl, "top": i % 8, "shirt": cloth[i % 8], "bottom": [0, 1, 2, 4, 0, 5, 1, 2, 3, 0, 5, 3, 4, 1, 2, 3][i], "face": [0, 1, 4, 5, 8, 1, 0, 4, 2, 3, 6, 7, 9, 3, 2, 7][i],
				"hair_style": [1, 0, 6, 11, 10, 12, 3, 7, 4, 8, 9, 5, 8, 2, 5, 4][i], "hair": hairs[i % 5], "shoes": i % 4, "skin": skins[2] if i in [2, 7, 10] else skins[i % 2],
				"bag": Color(0.08, 0.14, 0.32) if i % 3 == 0 else null, "glasses": i in [1, 4, 12]}
			look.pants = pants[look.bottom]
			var p := Character.make(look)
			root.add_child(p.root)
			p.root.position = base + turn * Vector3(((i % 8) - 3.5) * 0.72, 0, (i / 8) * 40.0)
			p.root.rotation.y = yaw + float(args[2]) if args.size() > 2 else yaw
			Character.swing(p, 1.2 + i * 0.7, 0.55 if args.size() > 3 else 0.0)
			made.append(p)
		cam.fov = 26
		for row in 2:
			for p in made:
				p.root.visible = (made.find(p) / 8) == row
				p.root.position.x = p.root.position.x
				if row == 1 and p.root.visible:
					p.root.position -= turn * Vector3(0, 0, 40.0)
			for half in 2:
				var x := -1.44 if half == 0 else 1.44
				cam.global_position = base + turn * Vector3(x, 1.25, -5.0)
				cam.look_at(base + turn * Vector3(x, 0.94, 0))
				await shot("%s/people_%d%d.png" % [args[0], row, half])
	if args[1] == "heads":
		cam.fov = 15
		for i in 13:
			var girl := i in [4, 5, 8, 9]
			var p := Character.make({"female": girl, "top": i % 8, "shirt": cloth[i % 8], "face": [0, 1, 4, 5, 2, 7, 4, 1, 9, 6, 8, 5, 0][i], "hair_style": i, "hair": hairs[i % 5], "skin": skins[2] if i in [2, 6, 9] else skins[i % 2], "glasses": i == 10})
			root.add_child(p.root)
			p.root.position = base
			p.root.rotation.y = yaw
			Character.swing(p, 0, 0)
			if args.size() > 2:
				Character.animate(p, true)
				Character.express(p, People.MOODS[args[2]])
			cam.global_position = base + turn * Vector3(-0.55, 1.72, -1.40)
			cam.look_at(base + turn * Vector3(0, 1.655, 0))
			await shot("%s/head_%d.png" % [args[0], i])
			p.root.free()
	if args[1] == "back":  # from behind, and the feet
		cam.fov = 24
		for i in 4:
			var p := Character.make({"female": i % 2 == 1, "top": [0, 1, 5, 2][i], "shirt": cloth[i], "bottom": [0, 3, 2, 1][i], "face": i, "hair_style": [5, 9, 0, 4][i],
				"hair": hairs[i], "skin": skins[0], "shoes": i, "bag": Color(0.08, 0.14, 0.32) if i < 3 else null, "pants": pants[i]})
			root.add_child(p.root)
			p.root.position = base + turn * Vector3((i - 1.5) * 0.75, 0, 0)
			p.root.rotation.y = yaw + PI * 0.9
			Character.swing(p, 1.2 + i, 0.5)
			made.append(p)
		cam.global_position = base + turn * Vector3(0, 1.25, -4.6)
		cam.look_at(base + turn * Vector3(0, 0.94, 0))
		await shot("%s/back.png" % args[0])
		for p in made:
			p.root.rotation.y = yaw + 0.6
		cam.global_position = base + turn * Vector3(0, 0.6, -2.6)
		cam.look_at(base + turn * Vector3(0, 0.2, 0))
		cam.fov = 40
		await shot("%s/feet.png" % args[0])
	quit()
