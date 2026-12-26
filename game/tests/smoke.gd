extends SceneTree
const CampusBuilder := preload("res://scripts/campus_builder.gd")
## Smoke test: drives the game with synthetic touches and saves screenshots.
## Run: godot --path game -s tests/smoke.gd -- <output_dir> [parts...]
## With part names (school, voices, hood, build, map, duel, streets, shops, crashes, rides, football, sabinia)
## only those run, so that several can run side by side.

var out := "/tmp/shots"
var main: Node
var failures := 0
var parts: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
		parts = args.slice(1)
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run()


func _frames(n: int) -> void:
	# Slow renderers run several physics steps per rendered frame, so also wait
	# for rendered frames to make sure queued input events were delivered.
	await process_frame
	await process_frame
	for i in _ticks(n):
		await physics_frame


## The waits below are written in sixtieths of a second, whatever rate the game
## runs its physics at.
func _ticks(n: int) -> int:
	return ceili(n * Engine.physics_ticks_per_second / 60.0)


func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
		print("%s: draw calls %d, primitives %d" % [shot_name,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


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


## Steer the joystick-forward player along a list of points.
func _walk_route(points: Array, limit := 900) -> void:
	var player: Node3D = main.player
	var size: Vector2 = main.controls.size
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 340), Vector2(0, -140))
	for goal in points:
		for i in limit:
			var to: Vector3 = goal - player.global_position
			if Vector2(to.x, to.z).length() < 0.6:
				break
			main.camera_rig.yaw = atan2(-to.x, -to.z)
			await physics_frame
	_touch(0, Vector2(200, size.y - 340), false)
	await _frames(5)


func _check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	await _frames(40)
	# Passing traffic would get in the way of the other checks.
	main.streets.pause(true)
	var waited := 0
	while main.loading() and waited < 600:
		await _frames(5)
		waited += 5
	_check("everybody gets a body after the start", not main.loading())
	var player: Node3D = main.player
	var car: Node3D = main.car  # changes when another vehicle is taken
	var size: Vector2 = main.controls.size
	await _shot("01_start")

	if _wanted("school"):
		await _school(player, car, size)
	if _wanted("voices"):
		await _recorded_lines()
	if _wanted("hood"):
		await _neighbourhood()
	if _wanted("build"):
		await _build_here()
	if _wanted("map"):
		await _world_map()
	if _wanted("duel"):
		await _one_on_one()
	if _wanted("streets"):
		await _living_streets()
	if _wanted("shops"):
		await _shops()
	if _wanted("crashes"):
		await _bumps_and_crashes()
	if _wanted("rides"):
		await _taking_rides()
	if _wanted("football"):
		await _five_a_side()
	if _wanted("sabinia"):
		await _sabinia()

	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


const Sabinia := preload("res://scripts/sabinia.gd")

## Points of the centre's own frame, as the route to walk.
func _there(points: Array) -> Array:
	return points.map(func(p: Vector2) -> Vector3: return Sabinia.FRAME * Vector3(p.x, 0, p.y))


## The jump to Sabinia, a walk round it, up both flights of stairs, a drive, and
## home again.
func _sabinia() -> void:
	var player: CharacterBody3D = main.player
	var streets: Node3D = main.streets
	var map: Control = main.world_map
	var home := player.global_position
	streets.pause(false)
	await _frames(10)
	await _tap_at(main.controls._radar_center())
	await _tap_map("jump")
	await _shot("90_jump")
	await _tap_at(map._spot_of(map.areas[2]))
	await _frames(30)
	_check("the jump lands by the plaza", not map.is_open() and player.global_position.distance_to(Sabinia.ARRIVE) < 1.5)
	_check("the map knows the place", map.area_at(map.GAME * Vector2(player.global_position.x, player.global_position.z)).name == "סביניה")
	var truly := Vector2((35.088393 - 35.07) * 111320.0 * cos(deg_to_rad(32.83)), -(32.834626 - 32.8085) * 111320.0)
	_check("it lies where the real one does", (map.GAME * Sabinia.flat(Vector2.ZERO)).distance_to(truly) < 1.0)
	_check("people came along and the traffic did not", streets.away and not streets.cars[0].node.visible
		and streets.walkers.all(func(w: Dictionary) -> bool: return Sabinia.near(w.person.root.position)))
	await _shot("91_arrived")
	var before: Array = streets.walkers.map(func(w: Dictionary) -> Vector3: return w.person.root.position)
	for i in _ticks(240):
		await physics_frame
	var strolling := 0
	for i in before.size():
		if (streets.walkers[i].person.root.position as Vector3).distance_to(before[i]) > 1.0:
			strolling += 1
	_check("passers-by stroll there (%d of 10)" % strolling, strolling >= 4)
	var stuck: Array = streets.walkers.filter(func(w: Dictionary) -> bool:
		return not streets._clear(Vector2(w.person.root.position.x, w.person.root.position.z)))
	_check("nobody walks through a wall (%d)" % stuck.size(), stuck.is_empty())
	for pair in Sabinia.JOINED:  # all along the paths, in case nobody is there now
		for k in 21:
			var spot: Vector2 = Sabinia.flat(Sabinia.WALK[pair[0]].lerp(Sabinia.WALK[pair[1]], k / 20.0))
			if not streets._clear(spot):
				_check("the path %s is open at %d" % [pair, k], false)
				break

	# Across the plaza to the stairs, up one flight, round, and up the other.
	await _walk_route(_there([Vector2(39.8, -6), Vector2(39.8, 6.0), Vector2(31.5, 6.9), Vector2(28.9, 6.9), Vector2(28.9, 9.6), Vector2(33, 9.6), Vector2(37.6, 9.6)]))
	_check("the first flight leads to the terrace (%.2f m)" % player.global_position.y, absf(player.global_position.y - 3.7) < 0.15)
	_check("the form has a name for it", PlaceName.of(player.global_position).contains("המדרגות"))
	await _walk_route(_there([Vector2(37.6, 12), Vector2(28.8, 12), Vector2(28.8, 9.6), Vector2(33, 9.6), Vector2(37.6, 9.6)]))
	_check("the second one to the gallery (%.2f m)" % player.global_position.y, absf(player.global_position.y - 7.2) < 0.15)
	main.camera_rig.yaw = Sabinia.YAW + 0.9
	await _shot("92_gallery")
	await _walk_route(_there([Vector2(37.6, 12), Vector2(29.0, 12)]), 240)
	_check("and nobody falls off it (%.2f m)" % player.global_position.y, player.global_position.y > 7.0)

	# The row in the rear parking: up its outside stairs and along the gallery.
	player.global_position = Sabinia.FRAME * Vector3(-30.7, 0.2, 18.65)
	player.reset_physics_interpolation()
	await _walk_route(_there([Vector2(-29.1, 20.0), Vector2(-29.1, 25.9)]))
	_check("half a floor up to the east (%.2f m)" % player.global_position.y, absf(player.global_position.y - Sabinia.ROW_FLOOR * 0.5) < 0.15)
	await _walk_route(_there([Vector2(-27.0, 25.9), Vector2(-27.0, 20.9)]))
	_check("and half a floor back to the west (%.2f m)" % player.global_position.y, absf(player.global_position.y - Sabinia.ROW_FLOOR) < 0.15)
	await _walk_route(_there([Vector2(2.0, 21.2)]))
	_check("the outside stairs lead along the row behind (%.2f m)" % player.global_position.y,
		absf(player.global_position.y - Sabinia.ROW_FLOOR) < 0.15 and Sabinia.local(player.global_position).x > 1.0)
	# The remembered shops, each before the spot it was placed from.
	for shop in [["עולם הספורט", Vector2(48.8, 27.05)], ["סמי בורקס", Vector2(-27.7, -6.9)], ["פישר", Vector2(-27.7, 1.3)]]:
		var there: Vector3 = Sabinia.FRAME * Vector3(shop[1].x, 2.6, shop[1].y)
		_check("%s is where it was remembered" % shop[0], main.world.get_children().any(func(n: Node) -> bool:
			return n is Label3D and n.text == shop[0] and n.global_position.distance_to(there) < 2.4))

	# Through the building to the back, and out along the colonnade.
	player.global_position = Sabinia.FRAME * Vector3(8, 0.2, -15)
	player.reset_physics_interpolation()
	await _walk_route(_there([Vector2(8, 15), Vector2(8, -10.8), Vector2(-26, -10.8)]))
	var here := Sabinia.local(player.global_position)
	_check("the passage and the colonnade are open (%.1f, %.1f)" % [here.x, here.z], here.distance_to(Vector3(-26, 0, -10.8)) < 1.5)
	await _shot("93_colonnade")
	await _walk_route(_there([Vector2(-34, -14), Vector2(-60, -40)]), 400)
	here = Sabinia.local(player.global_position)
	_check("the street ends the walk (%.1f)" % here.z, here.z > -37.6 and here.y > -0.1)

	# A parked car, along Keren HaYesod.
	var index := -1
	for i in main.vehicles.parked.size():
		if main.vehicles.parked[i].spec.get("id", 0) == 60:
			index = i
	player.global_position = main.vehicles.parked[index].pos + Sabinia.FRAME.basis * Vector3(1.6, 0.2, 0)
	player.reset_physics_interpolation()
	await _frames(10)
	main.act()
	await _frames(20)
	_check("a parked car can be taken", main.driving)
	main.reset_car()
	await _frames(5)
	_check("a stuck car goes back to the lane", absf(Sabinia.local(main.car.global_position).z + 27.0) < 0.5)
	var from: Vector3 = main.car.global_position
	_touch(0, Vector2(200, main.controls.size.y - 200), true)
	_drag(0, Vector2(200, main.controls.size.y - 340), Vector2(0, -140))
	await _frames(150)
	_check("it drives along the street (%.0f m)" % from.distance_to(main.car.global_position), from.distance_to(main.car.global_position) > 10.0)
	await _shot("94_driving")
	_touch(0, Vector2(200, main.controls.size.y - 340), false)

	# Home, in the car, and the traffic with it.
	main.travel(map.areas[0])
	await _frames(20)
	_check("and home again, where the traffic is", main.car.global_position.distance_to(map.areas[0].road) < 4.0
		and not streets.away and streets.cars[0].node.visible)
	await _shot("95_home")
	main.act()
	await _frames(20)
	streets.pause(true)
	player.global_position = home
	player.reset_physics_interpolation()


## A line with a recording plays it, and the face speaks until it is over.
func _recorded_lines() -> void:
	var talk: Node = main.talk
	main.player.global_position = Vector3(6.6, 0.2, -11.6)
	main.camera_rig.yaw = 0.9
	await _frames(30)
	talk.muted = false
	main.act()
	await _frames(10)
	var shown := {}
	for line in talk._speech:
		shown[talk._speech[line][0]] = line
	var lost: Array = talk._recorded.keys().filter(func(id: String) -> bool: return not shown.has(id))
	_check("%d recordings, each belongs to a line %s" % [talk._recorded.size(), lost],
		talk._recorded.size() >= 12 and lost.is_empty())
	var id: String = talk._recorded.keys()[0]
	talk._rest = [shown[id]]
	talk._said = 0
	talk._next_turn()
	var seconds: float = talk._clip_left
	var words: String = talk.text
	await _frames(30)
	_check("a recorded line plays its recording (%s, %.1f s)" % [talk.playing, seconds],
		talk.playing == id and main.students._speaking and not talk.spoken.is_empty())
	talk._left = 0.01
	await _frames(int(seconds * 60.0) - 90)
	_check("the words and the moving mouth last as long as the recording",
		talk.playing == id and main.students._speaking and talk.text == words)
	await _frames(100)
	_check("and the mouth rests when it is over", talk.playing.is_empty() and not main.students._speaking)
	talk._rest = [shown[id], "שלום."]
	talk._next_turn()
	talk.say(talk.speaker, main.player.global_position)
	_check("the next line cuts a recording short", talk.playing.is_empty() and talk.text.ends_with("שלום."))
	talk._rest = [shown[id]]
	talk._said = 0
	talk._next_turn()
	talk.toggle_mute()
	_check("the voice switch stops a recording", talk.playing.is_empty())
	talk.toggle_mute()
	talk.stop()


func _wanted(part: String) -> bool:
	return parts.is_empty() or part in parts


func _school(player: Node3D, car: Node3D, size: Vector2) -> void:
	var start := player.global_position
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(60)
	_check("joystick walks forward, through the gate", player.global_position.z < start.z - 2.0)

	var yaw: float = main.camera_rig.yaw
	_touch(1, Vector2(size.x * 0.7, 300), true)
	_drag(1, Vector2(size.x * 0.7 + 100, 300), Vector2(100, 0))
	await _frames(5)
	_check("second finger turns camera while walking", absf(main.camera_rig.yaw - yaw) > 0.3)
	_touch(1, Vector2(size.x * 0.7 + 100, 300), false)
	_touch(0, Vector2(200, size.y - 320), false)
	await _frames(10)

	# The fence stops the player away from the gate.
	player.global_position = Vector3(0, 0.2, 27.0)
	main.camera_rig.yaw = 0.0
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(90)
	_touch(0, Vector2(200, size.y - 320), false)
	_check("fence blocks the player", player.global_position.z > 24.9)

	for view in [["02_courtyard", Vector3(-9, 0.2, 13), -0.45], ["03_main_wing", Vector3(-12, 0.2, -3), -1.57],
			["04_terrace", Vector3(-3, 0.2, 9), 0.0], ["05_from_street", Vector3(27, 0.2, 33), 0.35],
			["08_court", Vector3(-10, 0.2, -95), 0.644]]:
		player.global_position = view[1]
		main.camera_rig.yaw = view[2]
		await _frames(60)
		await _shot(view[0])

	# The far end of the front passage is reachable on foot along the fence.
	player.global_position = Vector3(-18.0, 0.2, 23.4)
	main.camera_rig.yaw = PI * 0.5
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(1020)
	_touch(0, Vector2(200, size.y - 320), false)
	_check("walks along the front of buildings 300 and 400 (x %.1f)" % player.global_position.x, player.global_position.x < -72.0)

	# In through the north-west gate, past the guard's booth.
	player.global_position = Vector3(40.7, 0.2, 28.0)
	await _walk_route([Vector3(40.7, 0, 21.0)])
	_check("enters by the north-west gate", player.global_position.z < 23.0)
	player.global_position = Vector3(48, 0.2, 29.0)
	main.camera_rig.yaw = 0.75
	await _frames(40)
	await _shot("09_motorbikes")
	player.global_position = Vector3(36, 0.2, 28.4)
	main.camera_rig.yaw = 1.15
	await _frames(40)
	await _shot("10_bicycles")

	# Into building 200, up all three flights, then out onto the terrace.
	player.global_position = Vector3(11, 0.2, -13.9)
	await _walk_route([Vector3(19.5, 0, -13.9)])
	_check("walks into building 200 (x %.1f)" % player.global_position.x, player.global_position.x > 18.5)
	main.camera_rig.yaw = PI
	await _frames(40)
	await _shot("11_corridor")
	await _walk_route([Vector3(19.5, 0, 0.0), Vector3(22.7, 0, 0.5), Vector3(22.7, 0, -6.0)])
	await _shot("12_stairs")
	await _walk_route([Vector3(22.7, 0, -11.5)])
	_check("climbs to the first floor (y %.2f)" % player.global_position.y, absf(player.global_position.y - 3.4) < 0.2)
	await _walk_route([Vector3(19.5, 0, -11.5), Vector3(19.5, 0, 13.5), Vector3(22.7, 0, 13.5), Vector3(22.7, 0, 2.5)])
	_check("climbs to the second floor (y %.2f)" % player.global_position.y, absf(player.global_position.y - 6.8) < 0.2)
	await _walk_route([Vector3(19.5, 0, 2.5), Vector3(19.5, 0, 0.0), Vector3(22.7, 0, 0.0), Vector3(22.7, 0, -11.5)])
	_check("climbs to the third floor (y %.2f)" % player.global_position.y, absf(player.global_position.y - 10.2) < 0.2)
	await _walk_route([Vector3(19.5, 0, -11.5), Vector3(19.5, 0, -13.8), Vector3(25.5, 0, -13.8), Vector3(25.0, 0, -9.5)])
	_check("enters a classroom (x %.1f)" % player.global_position.x, player.global_position.x > 24.5)
	main.camera_rig.yaw = 0.25
	await _frames(40)
	await _shot("15_classroom")
	await _walk_route([Vector3(25.5, 0, -13.8), Vector3(19.5, 0, -13.8), Vector3(19.5, 0, 0.7), Vector3(25.8, 0, 0.7)])
	_check("enters the toilets (x %.1f)" % player.global_position.x, player.global_position.x > 24.5)
	main.camera_rig.yaw = -1.9
	await _frames(40)
	await _shot("16_toilets")

	# Down into the protected room under the southern end, and back up.
	player.global_position = Vector3(19.5, 0.1, -20.5)
	await _walk_route([Vector3(22.7, 0, -21.0), Vector3(22.7, 0, -29.5), Vector3(25.5, 0, -29.8), Vector3(27.0, 0, -27.0)])
	_check("goes down to the protected room (x %.1f y %.2f)" % [player.global_position.x, player.global_position.y],
		player.global_position.x > 24.5 and player.global_position.y < -3.2)
	main.camera_rig.yaw = PI * 0.9
	await _frames(40)
	_check("nothing outside is drawn down there", main._inside == "200" and not main.vehicles.visible)
	await _shot("16b_shelter")
	await _walk_route([Vector3(25.5, 0, -29.8), Vector3(22.7, 0, -29.6), Vector3(22.7, 0, -21.0), Vector3(19.5, 0, -20.0)])
	_check("comes back up (y %.2f)" % player.global_position.y, absf(player.global_position.y) < 0.2)

	# First floor to the terrace.
	player.global_position = Vector3(19.5, 3.5, -12.0)
	await _walk_route([Vector3(19.5, 0, -21.8), Vector3(12.0, 0, -21.8), Vector3(8.0, 0, -18.0)])
	_check("walks out to the terrace (x %.1f y %.2f)" % [player.global_position.x, player.global_position.y],
		player.global_position.x < 12.0 and player.global_position.y > 3.2)
	main.camera_rig.yaw = 2.2
	await _frames(40)
	await _shot("13_terrace_top")
	# The rail holds: walking at the edge stays upstairs.
	await _walk_route([Vector3(8.0, 0, -10.0)], 150)
	_check("terrace rail holds", player.global_position.z < -16.0 and player.global_position.y > 3.2)

	# Over the bridge into building 100, at first-floor level.
	player.global_position = Vector3(19.5, 3.5, -12.0)
	await _walk_route([Vector3(19.5, 0, -20.2), Vector3(33.0, 0, -20.2)])
	await _walk_route([Vector3(40.0, 0, -20.2)])
	main.camera_rig.yaw = -PI * 0.5
	await _frames(30)
	await _shot("20_bridge_inside")
	await _walk_route([Vector3(52.5, 0, -20.2), Vector3(52.5, 0, -10.0)])
	_check("crosses the bridge to building 100 (x %.1f y %.2f)" % [player.global_position.x, player.global_position.y],
		player.global_position.x > 50.0 and absf(player.global_position.y - 3.4) < 0.2)
	main.camera_rig.yaw = PI
	await _frames(30)
	await _shot("21_building100")
	player.global_position = Vector3(42.5, 0.2, -2.0)
	main.camera_rig.yaw = 0.0
	await _frames(40)
	await _shot("22_bridge_outside")

	# Red benches in the courtyard.
	player.global_position = Vector3(3.0, 0.2, 8.0)
	main.camera_rig.yaw = PI * 0.72
	await _frames(40)
	await _shot("23_benches")

	# The pupils' club.
	player.global_position = Vector3(-15.0, 0.2, -10.0)
	main.camera_rig.yaw = PI * 0.5
	await _frames(40)
	await _shot("24_club_sign")
	await _walk_route([Vector3(-18.5, 0, -10.0), Vector3(-22.5, 0, -10.0)])
	_check("enters the pupils' club (x %.1f z %.1f)" % [player.global_position.x, player.global_position.z],
		player.global_position.x < -21.5)
	await _walk_route([Vector3(-23.5, 0, -8.8)])
	main.camera_rig.yaw = PI * 0.22
	await _frames(30)
	await _shot("25_club_tv")
	main.camera_rig.yaw = PI * 0.85
	await _frames(30)
	await _shot("26_club_poufs")

	# Out to the football ground: past the court and through the gap in the stands.
	player.global_position = Vector3(-50.0, 0.2, -33.0)
	await _walk_route([Vector3(-50.0, 0, -60.0), Vector3(-80.0, 0, -90.0), Vector3(-86.0, 0, -100.0)], 1800)
	_check("walks to the football pitch (x %.1f z %.1f)" % [player.global_position.x, player.global_position.z],
		absf(player.global_position.x + 88.0) < 21.0 and player.global_position.z < -91.0)
	main.camera_rig.yaw = 0.0
	await _frames(40)
	await _shot("27_pitch")
	player.global_position = Vector3(-59.0, 0.2, -139.0)
	await _walk_route([Vector3(-47.6, 0, -139.0)], 700)
	_check("climbs the stand (y %.2f)" % player.global_position.y, player.global_position.y > 2.6)
	main.camera_rig.yaw = PI * 0.62
	await _frames(40)
	await _shot("28_tribune_top")
	player.global_position = Vector3(-57.0, 0.2, -89.0)
	main.camera_rig.yaw = PI * 0.12
	await _frames(40)
	await _shot("29_tribune_side")

	# Building 100: in through the door, up the stairs, over the bridge to 200.
	player.global_position = Vector3(45.0, 0.2, -4.8)
	main.camera_rig.yaw = -PI * 0.5
	await _frames(40)
	await _shot("31_door100")
	await _walk_route([Vector3(51.0, 0, -4.8)])
	_check("enters building 100 by the door (x %.1f)" % player.global_position.x, player.global_position.x > 50.0)
	main.camera_rig.yaw = -0.35
	await _frames(30)
	await _shot("32_lobby100")
	await _walk_route([Vector3(52.0, 0, -5.9), Vector3(58.0, 0, -5.9)])
	_check("enters the toilets in building 100 (x %.1f)" % player.global_position.x, player.global_position.x > 57.0)
	await _walk_route([Vector3(52.0, 0, -5.9), Vector3(51.5, 0, -18.4), Vector3(54.7, 0, -18.4), Vector3(54.7, 0, -26.8),
		Vector3(56.9, 0, -26.8), Vector3(56.9, 0, -22.5)])
	_check("goes down to the protected room of building 100 (y %.2f)" % player.global_position.y,
		player.global_position.x > 56.5 and player.global_position.y < -3.2)
	await _shot("32b_shelter100")
	await _walk_route([Vector3(56.9, 0, -26.8), Vector3(54.7, 0, -26.8), Vector3(54.7, 0, -18.4), Vector3(52.0, 0, -18.4),
		Vector3(52.0, 0, -7.4)])
	_check("comes back up in building 100 (y %.2f)" % player.global_position.y, absf(player.global_position.y) < 0.2)
	await _walk_route([Vector3(54.6, 0, -7.4), Vector3(54.6, 0, -18.2)])
	_check("climbs the stairs in building 100 (y %.2f)" % player.global_position.y,
		absf(player.global_position.y - 3.4) < 0.2)
	await _walk_route([Vector3(52.0, 0, -20.2), Vector3(40.0, 0, -20.2), Vector3(21.0, 0, -20.2)])
	_check("crosses to building 200 (x %.1f y %.2f)" % [player.global_position.x, player.global_position.y],
		player.global_position.x < 24.0 and absf(player.global_position.y - 3.4) < 0.2)

	# Every vehicle, parked or passing, has its detailed version for close by.
	var complete := 0
	for entry in main.vehicles.parked:
		var seen := {}
		for mi in entry.visual.get_children():
			if mi.has_meta("level"):
				seen[mi.get_meta("level")] = true
		complete += 1 if seen.size() == 2 else 0
	_check("parked vehicles have their detailed versions (%d)" % complete, complete == main.vehicles.parked.size())
	var manned := 0
	for mover in main.streets.cars:
		var driver := false
		for mi in mover.visual.get_children():
			driver = driver or (mi.has_meta("level") and not mi.has_meta("key"))
		manned += 1 if driver else 0
	_check("passing cars have somebody at the wheel (%d)" % manned, manned == main.streets.cars.size())

	# A motorcycle: get on, ride off, get off.
	var button := Vector2(size.x - 332, size.y - 112)
	player.global_position = Vector3(52.0, 0.2, 28.0)
	await _frames(20)
	_check("motorcycle button offered", main.can_enter_car())
	var fleet: int = main.vehicles.parked.size()
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(10)
	_check("gets on a motorcycle", main.driving and main.car.two_wheels())
	_check("other vehicles stay parked (%d)" % main.vehicles.parked.size(), main.vehicles.parked.size() == fleet)
	var bike_start: Vector3 = main.car.global_position
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 340), Vector2(0, -140))
	await _frames(40)
	await _shot("33_riding")
	await _frames(30)
	_touch(0, Vector2(200, size.y - 340), false)
	_check("motorcycle rides off (%.1f m)" % main.car.global_position.distance_to(bike_start),
		main.car.global_position.distance_to(bike_start) > 3.0)
	await _frames(150)
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(10)
	_check("gets off the motorcycle", not main.driving and player.visible)
	# A fast ride can end in a spill: the rider has to be up before going on.
	await _until(func() -> bool: return not player.is_down(), 300)
	await _shot("34_parked_bike")

	# A parked car.
	player.global_position = Vector3(49.0, 0.2, 32.6)
	await _frames(20)
	_check("parked car button offered", main.can_enter_car())
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(10)
	_check("gets into a parked car", main.driving and not main.car.two_wheels()
		and absf(main.car.global_position.x - 49.0) < 1.0)
	_check("the motorcycle is left behind (%d)" % main.vehicles.parked.size(), main.vehicles.parked.size() == fleet)
	var car_from: Vector3 = main.car.global_position
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 340), Vector2(0, -140))
	await _frames(40)
	await _shot("35_parked_car_driving")
	await _frames(30)
	_touch(0, Vector2(200, size.y - 340), false)
	_check("parked car drives (%.1f m)" % main.car.global_position.distance_to(car_from),
		main.car.global_position.distance_to(car_from) > 3.0)
	await _frames(150)
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(10)
	_check("gets out of it", not main.driving and player.visible)

	# Buildings 300 and 400: their signs, and the way south under the bridge.
	player.global_position = Vector3(-47.0, 0.2, 31.0)
	main.camera_rig.yaw = 0.0
	await _frames(40)
	await _shot("30_building400")
	player.global_position = Vector3(-38.5, 0.2, 23.4)
	await _walk_route([Vector3(-38.5, 0, 9.0), Vector3(-38.5, 0, -8.0)], 900)
	_check("walks under the bridge between 300 and 400 (x %.1f z %.1f)" % [player.global_position.x,
		player.global_position.z], player.global_position.z < -6.0 and player.global_position.y < 1.0)
	main.camera_rig.yaw = PI
	await _frames(40)
	await _shot("30b_bridge_300_400")
	player.global_position = Vector3(-46.0, 0.2, -52.0)
	main.camera_rig.yaw = PI
	await _frames(40)
	await _shot("30c_south_blocks")

	# Offices under the terrace.
	player.global_position = Vector3(12.6, 0.2, -13.0)
	await _walk_route([Vector3(12.6, 0, -19.8)])
	_check("enters the office hall (z %.1f)" % player.global_position.z, player.global_position.z < -18.0)
	main.camera_rig.yaw = 0.15
	await _frames(40)
	await _shot("17_office_hall")
	await _walk_route([Vector3(10.4, 0, -21.0), Vector3(10.4, 0, -24.8), Vector3(11.6, 0, -25.0)])
	_check("enters the principal's office (z %.1f)" % player.global_position.z, player.global_position.z < -23.5)
	main.camera_rig.yaw = -0.8
	await _frames(40)
	await _shot("18_principal")
	await _walk_route([Vector3(10.4, 0, -24.8), Vector3(10.4, 0, -19.8), Vector3(5.5, 0, -19.8)])
	_check("enters the teachers' room (x %.1f)" % player.global_position.x, player.global_position.x < 7.0)
	main.camera_rig.yaw = 0.75
	await _frames(40)
	await _shot("19_teachers")
	_check("teachers are there in their room", main.students._zones["teachers"][0].root.visible)

	# The map of the world opens from the radar and closes with its own button.
	_touch(3, main.controls._radar_center(), true)
	_touch(3, main.controls._radar_center(), false)
	await _frames(5)
	_check("radar opens the full map", main.controls._map_open)
	await _shot("14_full_map")
	await _tap_map("exit")
	_check("the exit button closes the map", not main.controls._map_open and not paused)

	# Walking up to someone offers a talk; walking away ends it.
	player.global_position = Vector3(6.6, 0.2, -11.6)
	main.camera_rig.yaw = 0.9
	await _frames(30)
	_check("talk button offered next to a student", main._listener >= 0)
	main.talk.muted = false
	main.controls.voice_muted = false
	_touch(4, main.controls._car_center(), true)
	_touch(4, main.controls._car_center(), false)
	await _frames(20)
	_check("the student answers (%s)" % main.talk.text, main.talk.speaker >= 0 and not main.talk.text.is_empty())
	await _shot("36_talk")
	var first: String = main.talk.text
	_touch(4, main.controls._car_center(), true)
	_touch(4, main.controls._car_center(), false)
	await _frames(10)
	_check("pressing again brings another line", main.talk.text != first and not main.talk.text.is_empty())
	_check("the line is also handed to the voice", not main.talk.spoken.is_empty())
	# An exchange of two or more turns still goes turn by turn.
	main.talk._rest = ["שלום.", "מה נשמע?", "הכל טוב."]
	main.talk._said = 0
	main.talk._next_turn()
	main.talk._left = 0.01
	await _frames(5)
	_check("an exchange goes on to the player's own turn (%s)" % main.talk.text, main.talk.text.begins_with("אני: "))
	main.talk._left = 0.01
	await _frames(5)
	_check("and back again", main.talk.text == "הכל טוב." and main.talk._rest.is_empty())
	var unread: Array = []
	var spoken_lines := 0
	for group in main.talk._groups.values():
		for line in group:
			spoken_lines += 1
			for female in [false, true]:
				var said: String = main.talk.reading(line, female)
				if said == line or said.contains("{") or said.contains("|"):
					unread.append(line)
	_check("all %d lines have their voweled reading text %s" % [spoken_lines, unread.slice(0, 2)],
		spoken_lines == 149 and unread.is_empty())
	var silent: Array = []
	for i in main.students._people.size():
		var who: Dictionary = main.students._people[i]
		for table in [main.talk.INSIDE_TALK, main.talk.STREET_TALK]:
			for name in main.talk._cycle(table.get(who.kind, ["school"]), who.female):
				if not main.talk._groups.has(name):
					silent.append([who.kind, name])
	_check("everybody has something to say %s" % [silent.slice(0, 3)], silent.is_empty())
	_touch(4, main.controls._voice_rect().get_center(), true)
	_touch(4, main.controls._voice_rect().get_center(), false)
	await _frames(5)
	_check("the voice switch turns the voice off", main.talk.muted and main.controls.voice_muted)
	main.act()
	await _frames(5)
	_check("switched off, lines are shown and not spoken", not main.talk.text.is_empty() and main.talk.spoken.is_empty())
	_touch(4, main.controls._voice_rect().get_center(), true)
	_touch(4, main.controls._voice_rect().get_center(), false)
	await _frames(5)
	_check("the voice switch turns it on again", not main.talk.muted)
	player.global_position = Vector3(12.0, 0.2, -3.0)
	await _frames(20)
	_check("walking away ends the talk", main.talk.speaker < 0 and main.talk.text.is_empty())

	# Someone on a bench answers without getting up; the teachers are only
	# drawn when the camera is by their room.
	player.global_position = Vector3(5.9, 0.2, 13.0)
	await _frames(20)
	var sitter: int = main._listener
	_check("talk offered next to a bench", sitter >= 0 and main.students._people[sitter].seated)
	if sitter >= 0:
		var seat_at: Vector3 = main.students._people[sitter].root.position
		main.act()
		await _frames(30)
		_check("a seated student answers from their seat", main.talk.speaker == sitter
			and main.students._people[sitter].root.position.is_equal_approx(seat_at))
		await _shot("39_bench_talk")
		main.talk.stop()
	_check("teachers are not drawn from the yard", not main.students._zones["teachers"][0].root.visible)

	# Pinch zoom: two free fingers; the stick with a look finger must not zoom.
	var rig: Node3D = main.camera_rig
	_touch(5, Vector2(size.x * 0.55, size.y * 0.4), true)
	_touch(6, Vector2(size.x * 0.70, size.y * 0.4), true)
	_drag(6, Vector2(size.x * 0.88, size.y * 0.4), Vector2(size.x * 0.18, 0))
	await _frames(5)
	_check("pinching apart moves the camera closer (%.2f)" % rig.zoom, rig.zoom < 0.9)
	_drag(6, Vector2(size.x * 0.58, size.y * 0.4), Vector2(-size.x * 0.30, 0))
	await _frames(5)
	_check("pinching together moves it away (%.2f)" % rig.zoom, rig.zoom > 1.2)
	_touch(5, Vector2(size.x * 0.55, size.y * 0.4), false)
	_touch(6, Vector2(size.x * 0.58, size.y * 0.4), false)
	rig.zoom = 1.0
	var stick: Vector2 = main.controls._stick_rest()
	_touch(5, stick, true)
	_touch(6, Vector2(size.x * 0.70, size.y * 0.4), true)
	_drag(6, Vector2(size.x * 0.85, size.y * 0.4), Vector2(size.x * 0.15, 0))
	_drag(5, stick + Vector2(0, -60), Vector2(0, -60))
	await _frames(5)
	_check("stick plus look finger does not zoom", is_equal_approx(rig.zoom, 1.0))
	_touch(5, stick, false)
	_touch(6, Vector2(size.x * 0.85, size.y * 0.4), false)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await _frames(5)
	_check("mouse wheel zooms", rig.zoom > 1.05)
	rig.zoom = 1.0

	# Basketball: walking onto the court gets a pass, the button shoots.
	player.global_position = Vector3(-23.0, 0.2, -120.0)
	player.rotation.y = 0.0
	main.camera_rig.yaw = 0.0
	await _frames(20)
	_check("basketball starts on the court", main.game.sport == 1)
	for i in _ticks(600):
		if main.game.holding:
			break
		await physics_frame
	_check("a student passes the ball", main.game.holding)
	await _shot("37_basketball")
	_touch(4, main.controls._car_center(), true)
	_touch(4, main.controls._car_center(), false)
	await _frames(8)
	_check("button shoots", not main.game.holding)
	# A close shot goes in more often than not.
	for n in 12:
		main.game.holding = true
		player.global_position = Vector3(-23.0, 0.2, -124.0)
		player.rotation.y = 0.0
		await _frames(2)
		main.game.holding = true
		main.game.strike(player)
		await _frames(100)
		if main.game.score[1] > 0:
			break
	_check("scores a basket", main.game.score[1] > 0)

	# Football: the same on the pitch, towards a goal with a keeper in it.
	player.global_position = Vector3(-88.0, 0.2, -103.0)
	player.rotation.y = PI
	main.camera_rig.yaw = PI
	await _frames(30)
	_check("football starts on the pitch", main.game.sport == 0)
	for i in _ticks(900):
		if main.game.holding:
			break
		await physics_frame
	_check("gets the football", main.game.holding)
	await _shot("38_football")
	for n in 12:
		player.global_position = Vector3(-88.0, 0.2, -100.0)
		player.rotation.y = PI
		main.game.holding = true
		await _frames(2)
		main.game.holding = true
		main.game.strike(player)
		await _frames(80)
		if main.game.score[0] > 0:
			break
	_check("scores a goal", main.game.score[0] > 0)
	player.global_position = Vector3(12.0, 0.2, -3.0)
	await _frames(10)
	_check("leaving ends the game", main.game.sport < 0)

	# Overview from above, like the top-down photo.
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	cam.far = 900.0
	cam.global_position = Vector3(-42, 265, 40)
	cam.look_at(Vector3(-42, 0, -70))
	cam.make_current()
	await _frames(5)
	await _shot("06_overview")
	cam.queue_free()
	await _frames(5)

	car = main.car
	# A clear stretch of road, away from the parked vehicles.
	car.global_position = Vector3(-80.0, 0.1, 33.7)
	car.rotation.y = PI * 0.5
	car.velocity = Vector3.ZERO
	await _frames(5)
	player.global_position = car.global_position + car.global_transform.basis.x * 2.2 + Vector3(0, 0.2, 0)
	await _frames(10)
	_check("enter button offered next to car", main.can_enter_car())
	_touch(2, Vector2(size.x - 332, size.y - 112), true)
	_touch(2, Vector2(size.x - 332, size.y - 112), false)
	await _frames(5)
	_check("button enters car", main.driving)

	var car_start := car.global_position
	main.camera_rig.yaw = car.rotation.y
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(120)
	await _shot("07_driving")
	_check("car accelerates", car.global_position.distance_to(car_start) > 10.0)
	_check("car stays on the ground", absf(car.global_position.y) < 0.3)
	_drag(0, Vector2(300, size.y - 300), Vector2(100, 20))
	await _frames(60)
	_check("car steers", absf(angle_difference(car.rotation.y, PI * 0.5)) > 0.3)
	_touch(0, Vector2(300, size.y - 300), false)
	await _frames(150)
	_touch(2, Vector2(size.x - 332, size.y - 112), true)
	_touch(2, Vector2(size.x - 332, size.y - 112), false)
	await _frames(20)
	_check("button exits car", not main.driving and player.visible)


const Hood := preload("res://scripts/neighbourhood.gd")


## The streets north-east of the school.
func _neighbourhood() -> void:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 16
	# Every street and alley can be walked from end to end. The kerb lane is
	# left to the parked cars, so sample just left and right of the middle.
	var blocked: Array = []
	var lines: Array = []
	for i in 6:
		lines.append(Hood.STREETS[i][1])
	lines.append_array(Hood.PATHS)
	for line in lines:
		for k in line.size() - 1:
			var a: Vector2 = line[k]
			var b: Vector2 = line[k + 1]
			var steps := int(a.distance_to(b) / 2.0)
			for n in steps + 1:
				var p: Vector2 = a.lerp(b, n / float(maxi(steps, 1)))
				# Past the invisible wall, the streets are only scenery.
				if p.y < -48.0 or p.y > 420.0 or p.x > 87.0 or p.x < -96.0:
					continue
				var side := (b - a).normalized().orthogonal()
				var free := false
				for off in [0.7, -0.7]:
					query.transform = Transform3D(Basis(), Vector3(p.x + side.x * off, 1.0, p.y + side.y * off))
					free = free or space.intersect_shape(query, 1).is_empty()
				if not free:
					blocked.append(p)
	_check("streets and alleys are clear of walls and houses %s" % [blocked.slice(0, 4)], blocked.is_empty())
	# No house stands in a road.
	var trespass := 0
	for entry in Hood.BUILDINGS:
		var rect: Rect2 = Hood.rect_of(entry)
		for i in 6:
			var street: Array = Hood.STREETS[i]
			var grown := rect.grow(street[2] * 0.5)
			for k in street[1].size() - 1:
				for n in 201:
					if grown.has_point((street[1][k] as Vector2).lerp(street[1][k + 1], n / 200.0)):
						trespass += 1
	_check("no house stands in a road (%d)" % trespass, trespass == 0)
	var ray := func(a: Vector3, b: Vector3) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 16))
	_check("Hermon street opens off Nir Am", ray.call(Vector3(-3.6, 1.0, 30.0), Vector3(-3.6, 1.0, 58.0)).is_empty())
	_check("a wall closes the far side of Golan", not ray.call(Vector3(30.0, 1.5, 420.0), Vector3(30.0, 1.5, 500.0)).is_empty())
	_check("a wall stands before the stream", not ray.call(Vector3(-125.0, 1.5, 200.0), Vector3(-160.0, 1.5, 200.0)).is_empty())

	# Out in the streets: stand, walk, and see the neighbourhood map with its credit.
	var player: CharacterBody3D = main.player
	var size := Vector2(1280, 720)
	player.global_position = Vector3(-3.9, 0.2, 70.0)
	main.camera_rig.yaw = PI
	await _frames(30)
	_check("standing on the ground in Hermon street", absf(player.global_position.y) < 0.2)
	_check("in the streets the map credit is shown", main.controls.in_hood() and main.controls.OSM_CREDIT.contains("OpenStreetMap"))
	await _shot("50_hermon")
	var walked_from := player.global_position.z
	_touch(0, Vector2(200, size.y - 200), true)
	_drag(0, Vector2(200, size.y - 320), Vector2(0, -120))
	await _frames(90)
	_touch(0, Vector2(200, size.y - 320), false)
	_check("walking up Hermon moves north-east", player.global_position.z > walked_from + 1.0)
	player.global_position = Vector3(30.0, 0.2, 115.0)
	main.camera_rig.yaw = PI * 0.5
	await _frames(30)
	await _shot("51_carmel")
	_touch(3, main.controls._radar_center(), true)
	_touch(3, main.controls._radar_center(), false)
	await _frames(10)
	_check("the radar opens the neighbourhood map", main.controls._map_open and main.controls.hood_places.size() > 5)
	await _shot("52_hood_map")
	await _tap_map("exit")
	_check("and it closes again", not main.controls._map_open)


func _tap_at(at: Vector2) -> void:
	_touch(3, at, true)
	_touch(3, at, false)
	await _frames(5)


## Press one of the big map's buttons, and let an eased move end.
func _tap_map(button: String) -> void:
	await _tap_at((main.world_map.buttons()[button] as Rect2).get_center())
	await create_timer(0.6).timeout


const PlaceName := preload("res://scripts/place_name.gd")

## The button for the friends' form: where it stands, when it is there, and what
## the game calls the places it is pressed in.
func _build_here() -> void:
	var controls: Control = main.controls
	var asked := [0]
	controls.build_asked.connect(func() -> void: asked[0] += 1)
	await _tap_at(controls._build_center())
	_check("without a form there is no button", asked[0] == 0 and not controls.can_build)
	controls.let_go()
	main.has_form = true
	await _frames(5)
	await _shot("70_build_here")
	for shape in [Vector2i(1280, 720), Vector2i(915, 412), Vector2i(1024, 768), Vector2i(412, 915)]:
		root.size = shape
		await _frames(5)
		var u: float = controls._ui()
		var at: Vector2 = controls._build_center()
		var reach: float = controls.BUILD_RADIUS * u
		var clear: bool = at.distance_to(controls._radar_center()) > reach + controls.RADAR_RADIUS * u + 8.0 \
			and at.distance_to(controls._stick_rest()) > reach + controls.STICK_RADIUS * u + 20.0 \
			and at.distance_to(controls._sprint_center()) > reach + controls.BUTTON_RADIUS * u + 20.0 \
			and not controls._voice_rect().grow(reach).has_point(at)
		_check("the button is clear of the other controls at %s" % shape, clear)
		await _shot("71_build_%dx%d" % [shape.x, shape.y])
		var before: int = asked[0]
		await _tap_at(controls._build_center())
		_check("a tap on it asks for the form, once", asked[0] == before + 1 and not controls._map_open)
	root.size = Vector2i(1280, 720)
	await _frames(5)
	var here: int = asked[0]
	_touch(3, controls._build_center(), true)
	_touch(3, controls.size * 0.5, false)
	await _frames(5)
	_check("sliding off the button asks for nothing", asked[0] == here)
	main.match_ball.start(main.player)
	await _frames(5)
	_check("no button during a match", not controls.can_build)
	main.match_ball.stop()
	controls.set_duel(false)
	for spot in [["החצר", -6.0, 0.0, 4.0], ["השער הראשי", -19.5, 0.0, 24.0], ["בניין 200, קומה א", 27.0, 3.4, -5.0],
			["הממ״ד", 27.0, -3.0, -25.0], ["בית התלמיד", -24.0, 0.0, -10.0], ["מגרש הכדורסל", -23.0, 0.0, -113.0],
			["מגרש הכדורגל", -88.0, 0.0, -127.0], ["מסלול הריצה, ליד הטריבונה", -62.0, 0.0, -127.0],
			["ליד הטריבונה", -48.0, 2.0, -127.0], ["רחוב ניר עם", -34.0, 0.0, 33.5], ["רחוב הגליל", 81.0, 0.0, 240.0],
			["רחוב הגליל, ליד פינת כרמל", 79.0, 0.0, 104.0], ["רחוב חרמון", -1.5, 0.0, 180.0], ["סמטת כנען", -29.5, 0.0, 180.0],
			["קיוסק הקזינו", 29.0, 0.0, 57.0], ["חנות הדיסקים", 24.2, 0.0, 58.0], ["קריית ביאליק", 900.0, 0.0, 900.0]]:
		var said: String = PlaceName.of(Vector3(spot[1], spot[2], spot[3]))
		_check("%s is called %s" % [spot[0], said], said.contains(spot[0]))
	var sent: Dictionary = main.spot()
	_check("the form gets place, position and view: %s" % sent, sent.pos.split(",").size() == 3 and sent.view.split(",").size() == 3)
	main.has_form = false


## The map of the whole world: zoom, "I am here", what a tap says, the jump.
func _world_map() -> void:
	var map: Control = main.world_map
	var player: Node3D = main.player
	var from := player.global_position
	await _tap_at(main.controls._radar_center())
	_check("the map stops the game and is all that is drawn", paused and root.disable_3d and not main.controls.visible)
	var whole: float = map.zoom
	var seen := Rect2(Vector2.ZERO, map.size)
	_check("it opens on the whole world", seen.has_point(map.to_screen(map.WORLD.position)) and seen.has_point(map.to_screen(map.WORLD.end)))
	await _shot("80_world")
	await _tap_at(map.to_screen(Vector2(1800, -2950)))
	_check("a tap on a neighbourhood says how much of it is built", map.message.contains("סביניה") and map.is_open())
	await _tap_map("in")
	_check("plus comes closer", map.zoom > whole * 1.7)
	await _tap_map("out")
	_check("minus goes back", absf(map.zoom / whole - 1.0) < 0.05)
	# Two fingers apart: what was between them stays between them.
	var middle := Vector2(620, 380)
	var held: Vector2 = map.to_map(middle)
	_touch(4, middle - Vector2(60, 0), true)
	_touch(5, middle + Vector2(60, 0), true)
	for i in 10:
		_drag(4, middle - Vector2(66 + i * 12, 0), Vector2(-12, 0))
		_drag(5, middle + Vector2(66 + i * 12, 0), Vector2(12, 0))
	_touch(4, middle - Vector2(174, 0), false)
	_touch(5, middle + Vector2(174, 0), false)
	await _frames(5)
	_check("a pinch zooms about the fingers (x%.2f)" % (map.zoom / whole), map.zoom > whole * 2.4 and map.to_map(middle).distance_to(held) < 20.0)
	var centre: Vector2 = map.centre
	_touch(4, middle, true)
	for i in 6:
		_drag(4, middle + Vector2(i * 20, 0), Vector2(20, 0))
	_touch(4, middle + Vector2(100, 0), false)
	await _frames(5)
	_check("one finger moves the map", map.centre.x < centre.x - 50.0 and map.is_open())
	await _shot("81_moved")
	await _tap_map("me")
	_check("'I am here' brings the player to the middle", map.to_screen(map.GAME * Vector2(from.x, from.z)).distance_to(map.size * 0.5) < 5.0 and map.zoom >= 1.6)
	await _shot("82_me")
	map.zoom = 3.4
	map._place()
	await _shot("83_close")
	await _tap_map("jump")
	_check("the jump asks where to", map.picking)
	await create_timer(0.5).timeout
	await _shot("84_jump")
	await _tap_at(map.to_screen(Vector2(2480, -5130)))
	_check("what is not built cannot be jumped to", map.is_open() and map.message.contains("צור שלום") and player.global_position.distance_to(from) < 1.0)
	await _shot("85_not_built")
	await _tap_at(map.to_screen(map._at))
	_check("nor the neighbourhood one is in", map.is_open() and map.message.begins_with("כבר"))
	# A second neighbourhood, as if it were built: the north end of Hermon.
	map.areas[3].merge({"state": map.OUTSIDE, "arrive": Vector3(-1.0, 0.2, 380.0), "yaw": PI,
		"road": Vector3(-1.0, 0.1, 360.0), "road_yaw": PI})
	await _shot("86_two_open")
	await _tap_at(map.to_screen(Vector2(2310, -4400)))
	_check("a built one closes the map and carries the player there", not map.is_open() and not paused and not root.disable_3d
		and player.global_position.distance_to(Vector3(-1.0, 0.2, 380.0)) < 2.0)
	await _frames(20)
	await _shot("87_arrived")
	map.areas[3].erase("arrive")
	player.global_position = from
	player.reset_physics_interpolation()


const Basketball := preload("res://scripts/basketball.gd")


func _tap(at: Vector2) -> void:
	_touch(2, at, true)
	_touch(2, at, false)


## One against one on the court.
func _one_on_one() -> void:
	var player: CharacterBody3D = main.player
	var ball: Node = main.match_ball
	_check("three points only beyond the arc", Basketball.beyond_arc(Vector3(-23.0, 0, -108.0), 1)
		and not Basketball.beyond_arc(Vector3(-23.0, 0, -105.0), 1) and Basketball.beyond_arc(Vector3(-16.4, 0, -99.5), 1)
		and not Basketball.beyond_arc(Vector3(-17.0, 0, -99.5), 1))
	_check("a shot released at the top of the jump is steadier",
		Basketball.spread_of(6.0, 0.35, 0.0, false) < Basketball.spread_of(6.0, 0.7, 0.0, false)
		and Basketball.spread_of(6.0, 0.35, 0.0, false) < Basketball.spread_of(6.0, 0.35, 1.0, false))
	player.global_position = Vector3(-23.0, 0.2, -105.0)
	await _frames(30)
	_check("a match is offered on the court", main.controls._match_label == "1 על 1")
	_tap(main.controls._match_rect().get_center())
	await _frames(20)
	_check("the match starts with the ball in your hands", ball.active and ball.owner_of_ball == 0
		and ball.button_label() == "זריקה" and main.controls._match_label == "יציאה")
	await _shot("53_match")
	_check("the court is seen from close behind", main.camera_rig.global_position.distance_to(player.global_position) < 6.5
		and not main.controls._radar_map.visible)
	var him: Node3D = ball._pair[0].root
	var from := player.global_position
	_touch(0, Vector2(200, main.controls.size.y - 200), true)
	_drag(0, Vector2(200, main.controls.size.y - 40), Vector2(0, 160))
	await _frames(60)
	_check("walking on the court is slower than in the street (%.1f m/s)" % player.velocity.length(),
		player.velocity.length() > 2.0 and player.velocity.length() < 3.2)
	_touch(0, Vector2(200, main.controls.size.y - 40), false)
	await _frames(20)
	ball._check_ball()
	_check("the opponent leaves you room at the start (%.1f m)" % him.position.distance_to(player.global_position),
		him.position.distance_to(player.global_position) > 1.9)
	_touch(3, main.controls._car_center(), true)
	_touch(3, main.controls._car_center(), false)
	await _frames(6)
	_check("a quick tap is a shot too, let go near the top", ball._let_go and main.controls._meter >= 0.0)
	await _frames(40)
	_check("and it leaves the hand", ball.owner_of_ball != 0 or ball._in_shot)
	ball._rng.seed = 7
	var scored := 0
	for attempt in 8:
		ball._next_attack = 0
		ball._check_ball()
		ball._pair[0].root.position += Vector3(5.0, 0, 0)
		await _frames(1)
		main.act()
		for i in _ticks(21):
			await physics_frame
		ball.release()
		for i in _ticks(150):
			await physics_frame
			if ball.score[0] > 0:
				break
		scored += ball.score[0]
		ball.score = [0, 0]
		ball._pause = 0.0
	_check("open shots from the arc go in now and then (%d points from 8)" % scored, scored >= 4 and scored < 24)
	ball.restart()
	ball._next_attack = 1
	ball._check_ball()
	player.global_position = Vector3(-17.0, 0.2, -112.0)
	for i in _ticks(1200):
		await physics_frame
		if ball.score[1] > 0:
			break
	_check("the opponent attacks and scores on an open court", ball.score[1] >= 2)
	ball.score = [10, 0]
	ball._last = 0
	ball._points = 2
	ball._made()
	await _frames(3)
	_check("reaching %d ends the match" % Basketball.TARGET, ball.over and ball.button_label() == "שוב" and ball.flash == "ניצחון!")
	await _shot("54_match_won")
	main.act()
	await _frames(3)
	_check("and a new one can be started", not ball.over and ball.score == [0, 0])
	_tap(main.controls._match_rect().get_center())
	await _frames(20)
	_check("leaving gives back the walking and the casual game", not ball.active and main.game.sport == 1
		and main.controls._match_label == "1 על 1")


const Wardrobe := preload("res://scripts/wardrobe.gd")


## The hairdresser, the disc shop and the clothes shop.
func _shops() -> void:
	var player: CharacterBody3D = main.player
	var kept: Dictionary = Wardrobe.worn.duplicate()
	var file := FileAccess.get_file_as_bytes(Wardrobe.PATH) if FileAccess.file_exists(Wardrobe.PATH) else PackedByteArray()
	Wardrobe.wear(Wardrobe.FRESH)
	player.dress()
	for name in Hood.SHOPS:
		player.global_position = Vector3(Hood.SHOPS[name], 0.2, 57.6)
		main.camera_rig.snap_to(player, PI)
		await _frames(15)
		_check("the %s shop offers its button" % name, main.controls._extra == [main.SHOP_BUTTON[name]])
		await _shot("70_%s" % name)
	player.global_position = Vector3(Hood.PIZZA.x, 0.2, 57.6)
	await _frames(10)
	_check("the pizza place offers none", main.controls._extra.is_empty())

	# Through the open front to the chair, on foot.
	player.global_position = Vector3(18.6, 0.2, 57.0)
	await _walk_route([Vector3(18.6, 0, 60.4)], 300)
	_check("one can walk into the hairdresser's", player.global_position.z > 59.7)
	_tap(main.controls._extra_center(0))
	await _frames(20)
	var shop: Control = main.shop
	_check("the button seats you in the chair", shop.kind == "hair" and player.global_position.distance_to(Hood.CHAIR) < 0.3
		and not main.controls.visible)
	var tile: Array = shop._spots[2]
	_tap((tile[0] as Rect2).get_center())
	await _frames(6)
	_check("a tap on a cut shows it (%s)" % Wardrobe.name_of("hair_style", Wardrobe.worn.hair_style),
		Wardrobe.worn.hair_style == Wardrobe.CUTS[2][0])
	await _shot("71_hair")
	_tap((shop._spots[-1][0] as Rect2).get_center())
	await _frames(10)
	_check("changing your mind brings the old cut back", shop.kind.is_empty() and Wardrobe.worn == Wardrobe.FRESH
		and main.controls.visible)
	_tap(main.controls._extra_center(0))
	await _frames(20)
	_tap((shop._spots[3][0] as Rect2).get_center())
	await _frames(6)
	_tap((shop._spots[-2][0] as Rect2).get_center())
	await _frames(10)
	_check("taking it keeps it", shop.kind.is_empty() and Wardrobe.worn.hair_style == Wardrobe.CUTS[3][0])

	player.global_position = Vector3(38.0, 0.2, 57.6)
	await _frames(10)
	_tap(main.controls._extra_center(0))
	await _frames(20)
	_check("the clothes shop opens", shop.kind == "clothes")
	var before: Dictionary = Wardrobe.worn.duplicate()
	_tap((shop._spots[0][0] as Rect2).get_center())
	await _frames(6)
	_check("the next outfit goes on, the hair stays", Wardrobe.set_of(Wardrobe.worn) == 1
		and Wardrobe.worn.hair_style == before.hair_style and Wardrobe.worn.top != before.top)
	await _shot("72_clothes")
	for i in Wardrobe.SETS.size():
		shop._step_set(1)
	_check("the outfits go round", Wardrobe.set_of(shop.choice) == 1)
	for key in ["top", "bottom", "shoes", "bag"]:
		var first: int = shop.choice[key]
		var n: int = Wardrobe.KINDS[key].size() if Wardrobe.KINDS.has(key) else Wardrobe.COLORS[key].size() + 1
		for i in n:
			shop._step(key, 1)
		_check("and so do the %s" % key, shop.choice[key] == first)
	_tap((shop._spots[-2][0] as Rect2).get_center())
	await _frames(10)
	var chosen: Dictionary = Wardrobe.worn.duplicate()
	Wardrobe.wear(Wardrobe.FRESH)
	Wardrobe.load_saved()
	_check("the look is still there on the next visit", Wardrobe.worn == chosen and chosen != Wardrobe.FRESH)
	await _walk_route([Vector3(38.0, 0, 55.0)], 200)
	_check("and you walk on in it", player.global_position.z < 56.2)
	# The tests leave the device's own choice as it was.
	if file.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Wardrobe.PATH))
	else:
		FileAccess.open(Wardrobe.PATH, FileAccess.WRITE).store_buffer(file)
	Wardrobe.wear(kept)
	player.dress()


## Traffic, passers-by and animals out in the streets.
func _living_streets() -> void:
	var player: CharacterBody3D = main.player
	var streets: Node3D = main.streets
	player.global_position = Vector3(1.5, 0.2, 100.0)
	streets.pause(false)
	var car_at := {}
	for mover in streets.cars + streets.riders:
		car_at[mover.node] = mover.node.position
	var walker_at: Array = streets.walkers.map(func(w: Dictionary) -> Vector3: return w.person.root.position)
	for i in _ticks(900):
		await physics_frame
	var moving := 0
	for mover in streets.cars + streets.riders:
		if (mover.node.position as Vector3).distance_to(car_at[mover.node]) > 8.0:
			moving += 1
	_check("cars and riders are out driving (%d of 12)" % moving, moving >= 8)
	var walking := 0
	for i in streets.walkers.size():
		if (streets.walkers[i].person.root.position as Vector3).distance_to(walker_at[i]) > 2.0:
			walking += 1
	_check("passers-by are walking (%d of 10)" % walking, walking >= 5)
	_check("there are cats and a dog", streets.animals.size() == 3)
	await _shot("55_streets")

	# A car stops for someone standing in its lane.
	var lane_car: Dictionary = streets.cars[0]
	streets._release(lane_car)
	lane_car.from = "carmel_hermon"
	lane_car.to = "hermon"
	lane_car.target = Vector2(-5.5, 33.5)
	lane_car.node.position = Vector3(-4.35, 0, 100.0)
	lane_car.node.rotation.y = 0.0
	lane_car.speed = 7.0
	player.global_position = Vector3(-4.55, 0.2, 86.0)
	for i in _ticks(240):
		await physics_frame
	var gap: float = lane_car.node.position.z - player.global_position.z
	_check("a car waits for someone in the road (%.1f m, %.1f m/s)" % [gap, lane_car.speed], gap > 2.0 and lane_car.speed < 0.3)

	# The commercial centre behind the house on Nir Am: walked to from the street
	# between the columns, then the kiosk and its neighbours.
	var way := Hood.WAY_IN.get_center().x
	player.global_position = Vector3(way, 0.2, 38.8)
	main.camera_rig.yaw = PI
	await _frames(20)
	await _walk_route([Vector3(way, 0, 56.6), Vector3(Hood.KIOSK.x, 0, 56.8), Vector3(Hood.KIOSK.x, 0, 58.3)])
	var off := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(Hood.KIOSK.x, 58.3))
	_check("the kiosk can be walked to from Nir Am (%.1f m short)" % off, off < 0.9)
	for trade in [["kiosk", Hood.KIOSK], ["pizza", Hood.PIZZA], ["video", Hood.VIDEO], ["window", Hood.AT_WINDOW]]:
		var at: Vector2 = trade[1]
		player.global_position = Vector3(at.x + (1.0 if trade[0] == "window" else 0.0), 0.2, at.y - (0.2 if trade[0] == "window" else 1.5))
		main.camera_rig.yaw = PI
		await _frames(40)
		var one: int = main._listener
		var found: bool = one >= 0 and main.students.kind_of(one) == trade[0]
		_check("at the centre the %s can be spoken to" % trade[0], found)
		if found:
			main.act()
			await _frames(10)
			var group: String = trade[0] + (" f" if main.students.female_of(one) else " m")
			_check("and says one of its own lines (%s)" % main.talk.text, main.talk._groups[group].has(main.talk.text))
			if trade[0] == "kiosk":
				await _shot("57_kiosk")
			main.talk.stop()
			await _frames(2)

	# Passers-by can be spoken to.
	var walker: Dictionary = streets.walkers[1]
	player.global_position = Vector3(3.8, 0.2, 140.0)
	walker.person.root.position = Vector3(2.8, 0, 140.0)
	walker.wait = 20.0
	walker.mate = null
	await _frames(20)
	_check("a passer-by can be spoken to", main._listener == walker.index)
	main.act()
	await _frames(10)
	_check("and answers (%s)" % main.talk.text, main.talk.speaker == walker.index and not main.talk.text.is_empty())
	await _shot("56_passer")
	main.talk.stop()
	streets.pause(true)


func _until(done: Callable, frames: int) -> bool:
	for i in _ticks(frames):
		await physics_frame
		if done.call():
			return true
	return false


## Knocks, falls, dents and spills.
func _bumps_and_crashes() -> void:
	var player: CharacterBody3D = main.player
	var streets: Node3D = main.streets
	var impacts: Node = main.impacts
	var screen := Vector2(1280, 720)
	var press := func() -> void:
		_touch(0, Vector2(200, screen.y - 200), true)
		_drag(0, Vector2(200, screen.y - 340), Vector2(0, -140))
	var lift := func() -> void:
		_touch(0, Vector2(200, screen.y - 340), false)
	streets.pause(false)

	var walker: Dictionary = streets.walkers[1]
	walker.wait = 60.0
	walker.mate = null
	walker.person.root.position = Vector3(-3.4, 0, 70.0)
	player.global_position = Vector3(-3.4, 0.2, 66.5)
	main.camera_rig.yaw = PI
	main.controls._sprint_finger = 9
	press.call()
	var knocked: bool = await _until(func() -> bool: return impacts.is_down(walker.index), 150)
	lift.call()
	main.controls._sprint_finger = -1
	_check("running into someone knocks them over", knocked)
	var up: bool = await _until(func() -> bool: return not impacts.is_down(walker.index), 300)
	_check("and they get up again", up and is_zero_approx(walker.person.root.rotation.x))
	_check("with nothing said about it", not streets._bubbles.any(
		func(b: Dictionary) -> bool: return b.over == walker.person.root))

	var car: CharacterBody3D = main.car
	car.repair()
	car.global_position = Vector3(-1.1, 0.1, 120.0)
	car.rotation.y = PI
	car.velocity = Vector3.ZERO
	player.global_position = car.global_position + Vector3(-2.2, 0.2, 0)
	await _frames(10)
	main.toggle_car()
	var other: Dictionary = streets.cars[0]
	streets._release(other)
	other.node.position = Vector3(-0.8, 0, 140.0)
	other.node.rotation.y = 0.0
	other.speed = 0.0
	var cruise: float = other.cruise
	other.cruise = 0.0
	var before: Vector3 = other.node.position
	press.call()
	var hit: bool = await _until(func() -> bool: return car.damage > 0.0, 300)
	lift.call()
	_check("driving into a car damages yours (%.2f)" % car.damage, main.driving and hit and car.spec.get("dents", []).size() > 0)
	for i in _ticks(200):
		await physics_frame
	_check("the other car is shoved", (other.node.position as Vector3).distance_to(before) > 0.5)
	_check("and its driver keeps quiet", not streets._bubbles.any(
		func(b: Dictionary) -> bool: return b.over == other.node))
	other.cruise = cruise
	await _shot("57_crash")
	await _until(func() -> bool: return absf(car.forward_speed()) < 1.0, 300)
	await _frames(5)
	_check("a damaged car can be fixed", main.controls._match_label == "תקן רכב")
	var button: Vector2 = main.controls._match_rect().get_center()
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(10)
	_check("fixing it clears the damage and the dents", car.damage == 0.0 and not car.spec.has("dents"))
	main.toggle_car()
	await _frames(20)

	var index := -1
	for i in main.vehicles.parked.size():
		if main.vehicles.parked[i].spec.kind == "big":
			index = i
			break
	var bike: Node3D = main.vehicles.take(index)
	main.vehicles.park(main.car)
	main.car = bike
	main._watch(bike)
	bike.global_position = Vector3(-1.4, 0.1, 160.0)
	bike.rotation.y = PI * 0.5
	player.global_position = bike.global_position + Vector3(0, 0.2, 1.4)
	await _frames(10)
	main.toggle_car()
	press.call()
	var thrown: bool = await _until(func() -> bool: return player.is_down(), 400)
	lift.call()
	_check("a motorbike that hits a wall throws its rider", thrown and not main.driving and bike.fallen)
	var risen: bool = await _until(func() -> bool: return not player.is_down(), 400)
	_check("who gets up unhurt", risen and player.visible and absf(player.global_position.y) < 0.3)
	streets.pause(true)


## Five against five on the pitch.
func _five_a_side() -> void:
	var player: CharacterBody3D = main.player
	var football: Node3D = main.football
	main.streets.pause(true)
	if main.driving:
		main.toggle_car()
	player.global_position = Vector3(-88.0, 0.2, -119.0)
	await _frames(30)
	_check("a match is offered on the pitch", main.controls._match_label == "5 על 5")
	var button: Vector2 = main.controls._match_rect().get_center()
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(20)
	_check("ten players take the pitch", football.active and football.men.size() == 10 and not player.visible)
	_check("with the ball the buttons shoot, pass and send through", football.buttons() == ["בעיטה", "מסירה", "עומק"]
		and football.owner_of_ball == football.controlled)
	await _shot("58_kickoff")
	football.restart()
	await _frames(1)
	var passer: int = football.controlled
	var pass_at: Vector2 = main.controls._extra_center(0)
	_touch(2, pass_at, true)
	_touch(2, pass_at, false)
	# The touch is delivered with the next drawn frame, several physics frames on.
	var sent: bool = await _until(func() -> bool: return football.owner_of_ball != passer, 40)
	_check("the pass button sends the ball away", sent)
	var arrived: bool = await _until(func() -> bool:
		return football.owner_of_ball >= 0 and football.owner_of_ball != passer, 240)
	_check("another player takes it, and yours is the one with the ball when it is yours", arrived
		and (football.men[football.owner_of_ball].team != 0 or football.controlled == football.owner_of_ball))
	football.restart()
	await _frames(2)
	var shooter: int = football.controlled
	football.men[shooter].node.position = Vector3(-88.0, 0, -151.0)
	football.men[shooter].node.rotation.y = 0.0
	for j in 10:
		if j != shooter and j != 5:
			football.men[j].node.position = Vector3(-78.0 + j, 0, -99.0)
	await _frames(1)
	football.press("בעיטה", Vector2.ZERO)
	for i in _ticks(40):
		await physics_frame
	var built: float = football.power()
	football.release("בעיטה", Vector2.ZERO)
	_check("holding the button builds up a shot (%.2f)" % built, built > 0.5 and football.owner_of_ball != shooter)
	football._kickoff(1)
	var from: Array = football.men.map(func(m: Dictionary) -> Vector3: return m.node.position)
	for i in _ticks(300):
		await physics_frame
	var ran := 0
	for i in range(5, 10):
		if (football.men[i].node.position as Vector3).distance_to(from[i]) > 3.0:
			ran += 1
	_check("the other side plays on its own (%d moving)" % ran, ran >= 3)
	football._kickoff(0)
	await _frames(1)
	football.owner_of_ball = -1
	football._pos = Vector3(-88.0, 0.3, -162.8)
	football._vel = Vector3(0, 0, -20.0)
	football.men[5].node.position = Vector3(-78.0, 0, -159.0)
	football._no_catch[5] = 1.0
	var goals: int = football.score[0]
	for i in _ticks(4):
		await physics_frame
	_check("a ball over the line between the posts is a goal", football.score[0] == goals + 1)
	football.clock = 0.05
	football._wait = 0.0
	await _frames(5)
	_check("time up ends the match", football.over and football.buttons() == ["שוב"])
	await _shot("59_match_over")
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(20)
	_check("leaving gives you back your own legs", not football.active and player.visible
		and player.global_position.distance_to(Vector3(-88.0, 0.0, -119.0)) < 1.0)


## Taking a car or a motorbike out of the traffic.
func _taking_rides() -> void:
	var player: CharacterBody3D = main.player
	var streets: Node3D = main.streets
	streets.pause(false)
	if main.driving:
		main.toggle_car()
	var women := 0
	var men := 0
	for mover in streets.cars:
		if mover.driver % 2 == 0:
			women += 1
		else:
			men += 1
	_check("there are %d cars and %d on two wheels" % [streets.cars.size(), streets.riders.size()],
		streets.cars.size() == 7 and streets.riders.size() == 5)
	_check("men and women drive (%d and %d)" % [men, women], women > 0 and men > 0)
	var z := 75.0
	for mover in [streets.cars[1], streets.riders[0]]:
		var two: bool = mover.kind != "car"
		streets._release(mover)
		var cruise: float = mover.cruise
		mover.node.position = Vector3(-1.5, 0, z)
		mover.node.rotation.y = 0.0
		mover.speed = 0.0
		mover.cruise = 0.0
		var paint: String = mover.spec.paint if two else mover.paint
		player.global_position = mover.node.position + Vector3(-1.7, 0.2, 0.3)
		await _frames(10)
		_check("walking up to %s offers to take it" % ("a motorbike" if two else "a car"), main.controls._jack)
		var parked: int = main.vehicles.parked.size()
		var taken: Node = main.car
		_touch(4, main.controls._car_center(), true)
		_touch(4, main.controls._car_center(), false)
		var out: bool = await _until(func() -> bool: return main.car != taken, 60)
		_check("the driver is put out", out and streets.ejected.size() >= 1)
		var person: Node3D = streets.ejected[-1].parts.root
		await _shot("60_taking_%s" % mover.kind)
		var in_it: bool = await _until(func() -> bool: return main.driving, 150)
		_check("and you drive off in it (in %s, paint %s of %s, two %s, down %s)"
			% [in_it, main.car.spec.paint, paint, main.car.two_wheels(), player.is_down()],
			in_it and main.car.spec.paint == paint and main.car.two_wheels() == two)
		_check("your last one stays where it was", main.vehicles.parked.size() == parked + 1)
		_check("the traffic gets another far off (%.0f m)" % (mover.node.position as Vector3).distance_to(main.car.global_position), (mover.node.position as Vector3).distance_to(main.car.global_position) > 25.0
			and streets.cars.size() == 7 and streets.riders.size() == 5)
		if two:
			_check("with a new rider in the saddle", mover.rider.root.get_parent() == mover.visual and mover.rider.root != person)
		var from := Vector3(-1.5, 0, z)
		var up: bool = await _until(func() -> bool:
			return is_instance_valid(person) and is_zero_approx(person.rotation.x) and person.position.distance_to(from) > 3.0, 300)
		_check("who gets up and runs off", up)
		mover.cruise = cruise
		main.toggle_car()
		await _frames(10)
		z += 25.0
	streets.pause(true)
