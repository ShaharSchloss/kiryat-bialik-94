extends SceneTree
## Close-up screenshots of a line of characters in the courtyard light, to judge
## their detail: front, back, walking and two head close-ups.
##   godot --path game -s tests/charshots.gd -- /tmp/out [view names...]

const Character := preload("res://scripts/character.gd")

const LOOKS := [
	{"bag": Color(0.48, 0.06, 0.07)},  # the player
	{"shirt": Color(0.45, 0.62, 0.85), "pants": Color(0.50, 0.42, 0.28), "hair": Color(0.24, 0.13, 0.05),
		"skin": Color(0.82, 0.62, 0.48), "top": 1, "hair_style": 1},
	{"shirt": Color(0.75, 0.16, 0.14), "pants": Color(0.13, 0.22, 0.40), "hair": Color(0.45, 0.30, 0.12),
		"long_hair": true, "skin": Color(0.72, 0.50, 0.37), "female": true, "top": 0, "hair_style": 4},
	{"shirt": Color(0.18, 0.45, 0.28), "pants": Color(0.10, 0.10, 0.11), "hair": Color(0.08, 0.05, 0.03),
		"skin": Color(0.58, 0.39, 0.28), "top": 2, "hair_style": 2},
	{"shirt": Color(0.86, 0.85, 0.80), "pants": Color(0.30, 0.42, 0.62), "hair": Color(0.08, 0.05, 0.03),
		"long_hair": true, "skirt": true, "female": true, "top": 3, "hair_style": 5},
]
const BASE := Vector3(-8, 0.0, 10)

var main: Node
var people: Array = []


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/charshots"
	var only := args.slice(1)
	await _frames(20)
	main.controls.visible = false
	main.player.global_position = Vector3(60, 0.2, 60)
	for i in LOOKS.size():
		var person := Character.make(LOOKS[i])
		person.root.position = BASE + Vector3((i - 2) * 0.82, 0, 0)
		root.add_child(person.root)
		Character.swing(person, 0.0, 0.0)
		people.append(person)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.far = 400.0
	root.add_child(cam)
	cam.make_current()
	# name, camera offset from the middle of the line, look-at offset, yaw, walk amount
	for view in [
			["front", Vector3(0.0, 1.45, -6.6), Vector3(0, 0.95, 0), 0.0, 0.0],
			["back", Vector3(0.0, 1.45, -6.6), Vector3(0, 0.95, 0), PI, 0.0],
			["walk", Vector3(1.6, 1.45, -6.2), Vector3(0, 0.95, 0), PI * 0.35, 0.8],
			["faces", Vector3(-0.82, 1.68, -2.3), Vector3(-0.82, 1.55, 0), 0.0, 0.0],
			["faces2", Vector3(0.95, 1.68, -2.3), Vector3(0.82, 1.55, 0), 0.25, 0.0],
			["head", Vector3(1.64 - 0.3, 1.7, -1.15), Vector3(1.64, 1.62, 0), -0.1, 0.0],
			["player_front", Vector3(-1.64 - 0.9, 1.6, -3.0), Vector3(-1.64, 1.05, 0), 0.0, 0.0],
			["player_back", Vector3(-1.64, 1.9, -3.2), Vector3(-1.64, 1.1, 0), PI, 0.0]]:
		if not only.is_empty() and not view[0] in only:
			continue
		for i in people.size():
			people[i].root.rotation.y = view[3]
			Character.swing(people[i], 1.1 + i * 0.7, view[4])
		cam.global_position = BASE + view[1]
		cam.look_at(BASE + view[2])
		await _frames(30)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, view[0]])
		print("saved ", view[0])
	quit()
