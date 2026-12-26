extends Node3D
## Blockout test scene: walk, drive, look around. All geometry and textures are
## generated in code, so the repository holds no third-party assets.

const CampusBuilder := preload("res://scripts/campus_builder.gd")
const Player := preload("res://scripts/player.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const MapBuilder := preload("res://scripts/map_builder.gd")
const Students := preload("res://scripts/students.gd")
const Character := preload("res://scripts/character.gd")
const Talk := preload("res://scripts/talk.gd")
const BallGame := preload("res://scripts/ball_game.gd")
const Basketball := preload("res://scripts/basketball.gd")
const StreetLife := preload("res://scripts/street_life.gd")
const Impacts := preload("res://scripts/impacts.gd")
const Football := preload("res://scripts/football.gd")
const Hood := preload("res://scripts/neighbourhood.gd")
const Sabinia := preload("res://scripts/sabinia.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const PlaceName := preload("res://scripts/place_name.gd")
const ShopPanel := preload("res://scripts/shop_panel.gd")

## Written by tools/osm_to_map.py. Without it the hand-built ORT campus is used.
const MAP_PATH := "res://map/area.json"

var player: CharacterBody3D
## The vehicle in use (or last used); the others are parked in `vehicles`.
var car: CharacterBody3D
var vehicles: Node3D
var camera_rig: Node3D
var controls: Control
var driving := false
var on_map := false
var world: Node3D
## The one-against-one basketball match.
var match_ball: Node
var streets: Node3D
var impacts: Node
## The five-a-side match on the pitch.
var football: Node3D
var _traffic = null  # the moving vehicle within reach
var _jack := {}  # while its driver is being pulled out
var _walk_back := Vector3.ZERO
var students: Node3D
var talk: Node
var _unbuilt: Array = []  # bodies still to be built (see Character.build_some)
var _inside := ""  # the building everything else is switched off for
var _inside_for := 0.0
var game: Node
## The choosing screen of the hairdresser and the clothes shop, and the look to
## go back to when nothing is taken.
var shop: Control
## The map of the whole world, and what the game shows under it is not drawn.
var world_map: Control
var _look_before := {}
## The page has a friends' form to open (web/build_here.js). Tests set it.
var has_form := false
var _form_closed: JavaScriptObject  # kept, or the page could not call it
## What each shop's button says.
const SHOP_BUTTON := {"hair": "תספורת", "discs": "דיסקים", "clothes": "בגדים"}
## The person the button would talk to, -1 when it would not.
var _listener := -1


func _ready() -> void:
	on_map = FileAccess.file_exists(MAP_PATH)
	world = MapBuilder.new() if on_map else CampusBuilder.new()
	world.name = "World"
	add_child(world)
	if on_map:
		world.build_map(JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH)))
	else:
		world.build()
		students = Students.new()
		students.name = "Students"
		add_child(students)
		Character.waiting = _unbuilt
		students.build()
		Character.waiting = null
		talk = Talk.new()
		talk.name = "Talk"
		talk.students = students
		add_child(talk)
		game = BallGame.new()
		game.name = "BallGame"
		game.students = students
		add_child(game)
		match_ball = Basketball.new()
		match_ball.name = "Basketball"
		match_ball.students = students
		add_child(match_ball)
		football = Football.new()
		football.name = "Football"
		add_child(football)

	Wardrobe.load_saved()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = world.spawn_player
	player.reset_physics_interpolation()
	player.rotation.y = world.spawn_yaw

	vehicles = Vehicles.new()
	vehicles.name = "Vehicles"
	add_child(vehicles)
	if not on_map:
		vehicles.setup(world.map_vehicles)
	car = vehicles.spawn({"kind": "car", "paint": "car_red"}, world.spawn_car,
		world.spawn_yaw if on_map else world.car_yaw)

	if not on_map:
		streets = StreetLife.new()
		streets.name = "Streets"
		streets.students = students
		streets.vehicles = vehicles
		streets.player = player
		streets.car = car
		Character.waiting = _unbuilt
		add_child(streets)
		Character.waiting = null
		_nearest_last()

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.snap_to(player, world.spawn_yaw)

	if streets:
		impacts = Impacts.new()
		impacts.name = "Impacts"
		impacts.students = students
		impacts.streets = streets
		impacts.vehicles = vehicles
		impacts.player = player
		impacts.camera_rig = camera_rig
		add_child(impacts)
		_watch(car)

	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_vignette())
	controls = TouchControls.new()
	controls.name = "Controls"
	controls.on_map = on_map
	if not on_map:
		controls.blocks = world.map_blocks
		controls.roads = world.map_roads
		controls.court = world.map_court
		controls.ovals = world.map_ovals
		controls.fences = world.map_fences
		controls.places = world.map_places
		controls.hood_places = world.hood_places
	layer.add_child(controls)
	controls.action_pressed.connect(act)
	controls.action_released.connect(action_ended)
	controls.extra_pressed.connect(press_extra)
	controls.match_pressed.connect(toggle_match)
	controls.look_dragged.connect(camera_rig.add_look)
	controls.zoomed.connect(camera_rig.zoom_by)
	if talk:
		controls.voice_muted = talk.muted
	controls.voice_pressed.connect(toggle_voice)
	world_map = WorldMap.new()
	world_map.name = "WorldMap"
	layer.add_child(world_map)
	controls.map = world_map
	controls.map_asked.connect(open_map)
	controls.build_asked.connect(ask_to_build)
	if OS.has_feature("web") and not on_map:
		has_form = bool(JavaScriptBridge.eval("!!(window.kbBuild && window.kbBuild.ready())"))
	world_map.closed.connect(_map_closed)
	world_map.chosen.connect(travel)
	shop = ShopPanel.new()
	shop.name = "Shop"
	layer.add_child(shop)
	shop.changed.connect(_try_on)
	shop.finished.connect(leave_shop)
	shop.turned.connect(func(by: float) -> void: player.rotation.y += by * 0.01)

	get_viewport().size_changed.connect(_apply_render_scale)
	_apply_render_scale()


## Bodies are built a few a frame, those by the player first (build_some takes
## from the end of the list).
func _nearest_last() -> void:
	var from := player.global_position
	for job in _unbuilt:
		var away := (job.mesh as Node3D).global_position.distance_to(from)
		# The detailed body only shows close by.
		job.order = away if not job.detail or away < 12.0 else away + 200.0
	_unbuilt.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order > b.order)


## True until everybody has a body.
func loading() -> bool:
	return not _unbuilt.is_empty()


func _process(delta: float) -> void:
	if loading():
		Character.build_some(_unbuilt, 4.0)
	if not on_map:
		_leave_out_the_unseen(delta)


## The building the camera is in with no way out on screen, or "".
func _shut_in() -> String:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return ""
	for building in CampusBuilder.INSIDE:
		var here: Dictionary = CampusBuilder.INSIDE[building]
		if not (here.box as AABB).has_point(eye.global_position):
			continue
		var view := eye.get_frustum()
		# Underground there is no way out to see.
		for opening in here.openings if eye.global_position.y >= 0.0 else []:
			# A floor or more above or below it, the slabs are in the way.
			var height := eye.global_position.y
			if height > (opening as AABB).end.y + 3.4 or height < (opening as AABB).position.y - 3.4:
				continue
			if _on_screen(view, (opening as AABB).grow(0.6)):
				return ""
		return building
	return ""


static func _on_screen(view: Array[Plane], box: AABB) -> bool:
	for side in view:
		# Off screen when the corner furthest inwards is still beyond a side.
		var corner := box.position
		for axis in 3:
			if side.normal[axis] < 0.0:
				corner[axis] += box.size[axis]
		if side.is_point_over(corner):
			return false
	return true


## Walls hide the whole yard, but it would still be drawn: inside a building
## with no doorway in view, the school outside, the streets and the people in
## them are switched off.
func _leave_out_the_unseen(delta: float) -> void:
	var building := _shut_in()
	_inside_for -= delta
	if building == _inside and (building == "" or _inside_for > 0.0):
		return
	_inside = building
	_inside_for = 0.3  # people walk in and out
	world.set_inside(building)
	students.set_inside(null if building == "" else CampusBuilder.INSIDE[building].box)
	vehicles.visible = building == ""
	# (a paused street stays hidden)
	streets.visible = building == "" and streets.is_physics_processing()


func _vignette() -> TextureRect:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	fade.colors = PackedColorArray([Color(0.03, 0.05, 0.09, 0.0), Color(0.03, 0.05, 0.09, 0.0),
		Color(0.03, 0.05, 0.09, 0.24)])
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.12, 0.5)
	texture.width = 256
	texture.height = 256
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Phones report very high pixel densities; render 3D at a lower resolution there.
func _apply_render_scale() -> void:
	var size := DisplayServer.window_get_size()
	var short_side := float(mini(size.x, size.y))
	get_viewport().scaling_3d_scale = clampf(800.0 / maxf(short_side, 1.0), 0.5, 1.0)


## What the button would get into: -2 nothing, -1 the live vehicle, -3 one in
## the traffic (`_traffic`), else a parked one.
func _target() -> int:
	_traffic = null
	if not _jack.is_empty():
		return -2
	var found: Array = vehicles.nearest(player.global_position)
	var pick: int = found[0] if found[0] >= 0 else -2
	var best: float = found[1]
	var score: float = player.global_position.distance_to(car.global_position) / Vehicles.reach(car.spec)
	if score < 1.0 and score <= best and vehicles.clear_between(player.global_position, car.global_position):
		pick = -1
		best = score
	if streets:
		var moving: Array = streets.nearest_takeable(player.global_position)
		if moving[0] != null and moving[1] < best:
			_traffic = moving[0]
			pick = -3
	return pick


func can_enter_car() -> bool:
	return not driving and _target() != -2


## The one action button: kick or shoot with the ball, else talk to whoever is
## closest, else the vehicle.
func act() -> void:
	if football and football.active:
		football.press(football.buttons()[0], controls.move_vector())
	elif match_ball and match_ball.active:
		match_ball.press()
	elif game and game.holding:
		game.strike(player)
	elif _listener >= 0:
		talk.say(_listener, player.global_position)
	else:
		toggle_car()


## The game waits while the map is open, and only the map is drawn: that is what
## keeps the zoom smooth on a phone.
func open_map() -> void:
	if talk:
		talk.stop()
	controls.open_map()
	controls.visible = false
	get_tree().paused = true
	get_viewport().disable_3d = true
	_tell_page_of_map(true)


func _map_closed() -> void:
	get_viewport().disable_3d = false
	get_tree().paused = false
	controls.visible = true
	_tell_page_of_map(false)


## The radio's buttons are part of the page and would cover the map's.
func _tell_page_of_map(open: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbRadio && window.kbRadio.underMap && window.kbRadio.underMap(%s)" % ("true" if open else "false"))
	_dock_music("match" if open or football.active or match_ball.active else "")


## Where the camera looks from, for the form: enough to stand there again
## (tests/spot.gd). Position in metres; yaw and pitch in degrees, then the zoom.
func spot() -> Dictionary:
	var at := (car if driving else player).global_position as Vector3
	return {"place": PlaceName.of(at), "pos": "%.1f,%.1f,%.1f" % [at.x, at.y, at.z],
		"view": "%.0f,%.0f,%.2f" % [rad_to_deg(camera_rig.yaw), rad_to_deg(camera_rig.pitch), camera_rig.zoom]}


## The friends' form opens in the page, over the game, which waits meanwhile.
func ask_to_build() -> void:
	if talk:
		talk.stop()
	controls.let_go()
	if not OS.has_feature("web"):
		return
	get_tree().paused = true
	get_viewport().disable_3d = true
	if _form_closed == null:
		_form_closed = JavaScriptBridge.create_callback(func(_args: Array) -> void: _back_from_form())
	var here := spot()
	JavaScriptBridge.get_interface("kbBuild").open(here.place, here.pos, here.view, _form_closed)


func _back_from_form() -> void:
	controls.let_go()
	get_viewport().disable_3d = false
	get_tree().paused = false


## Carried to another neighbourhood, in the vehicle if there is one. `area` is
## an entry of WorldMap.AREAS.
func travel(area: Dictionary) -> void:
	if football.active or match_ball.active or player.is_down() or not _jack.is_empty():
		world_map.say("אפשר לשגר אחרי שמסיימים את מה שקורה עכשיו")
		return
	world_map.close()
	var body: Node3D = car if driving else player
	body.velocity = Vector3.ZERO
	body.global_position = area.get("road", area.arrive) if driving else area.arrive
	body.rotation.y = area.get("road_yaw", area.yaw) if driving else area.yaw
	body.reset_physics_interpolation()
	if driving:
		car.spin = 0.0
		player.global_position = car.global_position
	camera_rig.yaw = body.rotation.y
	camera_rig.snap_to(body, body.rotation.y)
	controls.arrived(area.name if area.name == "סביניה" else "ניר עם, קריית ביאליק")


func toggle_voice() -> void:
	if talk:
		talk.toggle_mute()
		controls.voice_muted = talk.muted


## The shop whose button is offered here, or "".
func _shop_here() -> String:
	if on_map or driving or player.is_down() or not _jack.is_empty():
		return ""
	return Hood.shop_at(player.global_position)


## Tells the music player in the page (web/discs.js) which corner is free.
func _dock_music(where: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbDiscs && window.kbDiscs.dock('%s')" % where)


func enter_shop(name: String) -> void:
	if talk:
		talk.stop()
	if name == "discs":  # a page over the game, see web/discs.js
		controls.let_go()
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.kbDiscs && window.kbDiscs.open()")
		return
	controls.let_go()
	_dock_music("shop")
	controls.visible = false
	_look_before = Wardrobe.worn.duplicate()
	player.velocity = Vector3.ZERO
	player.global_position = Hood.CHAIR if name == "hair" else Vector3(Hood.SHOPS.clothes - 0.4, 0.05, Hood.CENTRE.position.y - 1.5)
	player.rotation.y = 0.0  # facing the street
	player.reset_physics_interpolation()
	player.sit(name == "hair")
	player.show_body(true)
	shop.open(name)


func _try_on(choice: Dictionary) -> void:
	Wardrobe.wear(choice)
	player.dress()
	player.sit(shop.kind == "hair")
	player.reset_physics_interpolation()


## Out again, in the new look when `keep`, otherwise as before.
func leave_shop(keep: bool) -> void:
	if keep:
		Wardrobe.save()
	else:
		_try_on(_look_before)
	var middle: float = Hood.SHOPS[shop.kind]
	shop.shut()
	_dock_music("")
	controls.visible = true
	player.sit(false)
	player.global_position = Vector3(middle, 0.05, Hood.CENTRE.position.y - 1.5)
	player.rotation.y = 0.0
	player.reset_physics_interpolation()
	camera_rig.yaw = PI
	camera_rig.snap_to(player, PI)


## The camera in front of the player, who stands in the part of the screen the
## panel leaves free.
func _in_shop(delta: float) -> void:
	var hair: bool = shop.kind == "hair"
	var at := player.global_position + Vector3(0, 1.22 if hair else 0.92, 0)
	var away := 0.98 if hair else 3.0
	var size := get_viewport().get_visible_rect().size
	var angle := 45.0
	# How far to look past the player, in metres at the player's distance.
	var high := 2.0 * away * tan(deg_to_rad(angle * 0.5))
	var free: Rect2 = shop.frame()
	var shift := Vector2.ZERO
	if shop.upright():
		high *= size.y / size.x  # the angle is then the width's
		shift.y = -(0.5 - free.position.y * 0.5 / size.y) * high
	else:
		shift.x = -(0.5 - free.position.x * 0.5 / size.x) * high * size.x / size.y
	# Looking towards +Z, the screen's right is -X.
	var eye := at + Vector3(shift.x, shift.y, -away)
	camera_rig.watch(eye, eye + Vector3(0, 0, 1), delta, angle, 9.0)


func press_extra(name: String) -> void:
	for here in SHOP_BUTTON:
		if SHOP_BUTTON[here] == name:
			if _shop_here() == here:
				enter_shop(here)
			return
	if football and football.active:
		football.press(name, controls.move_vector())


func action_ended() -> void:
	if football:
		football.release("בעיטה", controls.move_vector())
	if match_ball:
		match_ball.release()


## Listen for what the vehicle in hand runs into.
func _watch(node: Node3D) -> void:
	if impacts and not node.crashed.is_connected(_crashed):
		node.crashed.connect(_crashed.bind(node))


func _crashed(other: Object, normal: Vector3, speed: float, node: Node3D) -> void:
	if not driving or node != car:
		return
	impacts.crash(car, other, normal, speed)
	# A motorbike does not survive a hard knock upright.
	if car.two_wheels() and speed > 6.0:
		var ahead: Vector3 = -normal * speed
		driving = false
		car.active = false
		car.fallen = true
		player.set_enabled(true)
		player.global_position = car.global_position + normal * 0.5 + Vector3(0, 0.9, 0)
		player.reset_physics_interpolation()
		player.rotation.y = car.rotation.y
		player.throw(ahead * 0.4 + Vector3(0, 4.0, 0))
		_radio(false)


## Back on its wheels and whole again, on the nearest road if it is wedged.
func reset_car() -> void:
	car.repair()
	car.velocity = Vector3.ZERO
	car.spin = 0.0
	var spot: Dictionary = streets.nearest_lane(car.global_position)
	if not spot.is_empty():
		car.global_position = spot.at
		car.rotation = Vector3(0, spot.yaw, 0)
		car.reset_physics_interpolation()
		camera_rig.yaw = spot.yaw


func start_football() -> void:
	if talk:
		talk.stop()
	game.stop()
	for person in students.take_players(0):
		person.root.visible = false
	students.ball_of(0).visible = false
	_walk_back = player.global_position
	player.set_enabled(false)
	football.start()
	controls.clear_hints()


func stop_football() -> void:
	football.stop()
	for person in students.take_players(0):
		person.root.visible = true
	students.release_players(0)
	students.ball_of(0).visible = true
	player.set_enabled(true)
	player.global_position = _walk_back
	player.reset_physics_interpolation()
	camera_rig.yaw = player.rotation.y
	controls.set_extra([])


## The match from the broadcast seat.
func _play_football(delta: float) -> void:
	football.update(controls.move_vector(), controls.sprint_held(), delta)
	var view: Array = football.camera(camera_rig.zoom)
	camera_rig.watch(view[0], view[1], delta, 48.0)
	var man: Node3D = football.men[football.controlled].node
	controls.set_view(man.position, man.rotation.y, PI * 0.5)
	controls.set_state(false, false)
	controls.set_talk(false, false, "", Vector2(-1, -1))
	var offered: Array = football.buttons()
	controls.set_game(true, offered[0], football.score_text(), football.flash)
	controls.set_extra(offered.slice(1), football.power())
	controls.set_match("יציאה")
	var dots := PackedVector2Array()
	for other in football.men:
		dots.append(Vector2(other.node.position.x, other.node.position.z))
	controls.set_others(dots, Vector2(car.global_position.x, car.global_position.z), 0.0)
	_listener = -1


## The "start a match" and "leave" button, and "fix the car" while driving.
func toggle_match() -> void:
	if driving:
		reset_car()
		return
	if football.active:
		stop_football()
	elif match_ball.active:
		match_ball.stop()
		controls.set_duel(false)
		_dock_music("")
		camera_rig.yaw = player.rotation.y
	elif not driving and game.sport == BallGame.FOOTBALL:
		start_football()
	elif not driving and game.sport == BallGame.BASKETBALL:
		if talk:
			talk.stop()
		game.stop()
		match_ball.start(player)
		_dock_music("match")
		controls.clear_hints()
		camera_rig.yaw = match_ball.camera_yaw()


## A match takes over the walking, the camera and the buttons.
func _play_match(move: Vector2, delta: float) -> void:
	var input := move if match_ball.frozen <= 0.0 and match_ball.button_label() != "שוב" else Vector2.ZERO
	if match_ball.button_label() == "שוב" or player.is_jumping():
		input = Vector2.ZERO
	player.walk(input, match_ball.camera_yaw(), controls.sprint_held(), delta, Basketball.YOUR_PACE)
	match_ball.update(delta)
	var view: Array = match_ball.camera()
	camera_rig.watch(view[0], view[1], delta, 62.0, 2.5)
	player.show_body(true)
	controls.set_view(player.global_position, player.rotation.y, match_ball.camera_yaw())
	controls.set_state(false, false)
	controls.set_talk(false, false, "", Vector2(-1, -1))
	controls.set_game(true, match_ball.button_label(), match_ball.score_text(), match_ball.flash)
	controls.set_duel(true, match_ball.meter(), Basketball.sweet())
	controls.set_others(students.positions(), Vector2(car.global_position.x, car.global_position.z),
		player.global_position.y)
	_listener = -1


## Who the button would talk to: someone nearer than any vehicle in reach.
func _person(target: int) -> int:
	if driving or not talk:
		return -1
	var at := player.global_position
	var index: int = students.nearest(at, Talk.REACH)
	if index < 0:
		return -1
	var there: Vector3 = students.position_of(index)
	if target != -2:
		var ride: Vector3 = car.global_position if target == -1 else vehicles.parked[target].pos
		if at.distance_to(ride) < at.distance_to(there):
			return -1
	return index if _sees(at, there) else -1


## No wall or fence between the two.
func _sees(a: Vector3, b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.3, 0), b + Vector3(0, 1.3, 0), 1 | 16)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Pull the driver out of the car or off the motorbike in `mover`. The one you
## had before stays where it was left.
func _take_over(mover: Dictionary) -> void:
	var got: Dictionary = streets.take(mover)
	var previous := car
	car = vehicles.spawn(got.spec, got.pos, got.yaw)
	vehicles.park(previous)
	vehicles.trim_stolen(6, got.pos)
	_watch(car)
	var basis := Basis(Vector3.UP, got.yaw)
	# The driver sits on the left; the other side if a wall is in the way.
	var side: Vector3 = -basis.x
	if not _is_free(got.pos + side * 1.9):
		side = basis.x
	streets.eject(got.driver, got.pos, side)
	var door: Vector3 = got.pos + side * (0.8 if car.two_wheels() else 1.6) + basis.z * 0.9
	if not _is_free(door):
		door = got.pos + basis.z * (1.7 if car.two_wheels() else 3.0)
	player.global_position = Vector3(door.x, player.global_position.y, door.z)
	player.reset_physics_interpolation()
	player.rotation.y = atan2(-(got.pos.x - door.x), -(got.pos.z - door.z))
	if talk:
		talk.stop()
	_jack = {"t": 0.7}


## A moment at the door, then in.
func _jacking(delta: float) -> void:
	_jack.t -= delta
	if _jack.t <= 0.0:
		_jack = {}
		_get_in()


func _get_in() -> void:
	if talk:
		talk.stop()
	driving = true
	car.active = true
	car.fallen = false
	player.set_enabled(false)
	camera_rig.yaw = car.rotation.y
	_radio(true)


func toggle_car() -> void:
	if not _jack.is_empty():
		return
	if driving:
		var right: Vector3 = car.global_transform.basis.x
		var back: Vector3 = car.global_transform.basis.z
		var side := 1.15 if car.two_wheels() else 2.0
		var end := 1.7 if car.two_wheels() else 3.2
		for offset in [-right * side, right * side, back * end, -back * end]:
			var spot: Vector3 = car.global_position + offset
			if _is_free(spot):
				driving = false
				car.active = false
				player.set_enabled(true)
				player.global_position = spot + Vector3(0, 0.15, 0)
				player.reset_physics_interpolation()
				player.rotation.y = car.rotation.y
				_radio(false)
				return
	elif can_enter_car() and not player.is_down():
		var index := _target()
		if index == -3:
			_take_over(_traffic)
			return
		if index >= 0:
			var previous := car
			car = vehicles.take(index)
			vehicles.park(previous)
			_watch(car)
		_get_in()


## The radio lives in the web page (web/radio.js). Each vehicle has its own
## number, so it stays tuned to the station last chosen in it.
func _radio(on: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbRadio && window.kbRadio.setDriving(%s, %d)"
			% ["true" if on else "false", car.spec.get("id", 0)])


func _is_free(spot: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), spot + Vector3(0, 1.05, 0))
	query.collision_mask = 1 | 16 | 32
	query.exclude = [car.get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _physics_process(delta: float) -> void:
	var move: Vector2 = controls.move_vector()
	controls.can_build = has_form and not football.active and not match_ball.active
	if shop and not shop.kind.is_empty():
		car.drive(0.0, 0.0, false, delta)
		_in_shop(delta)
		return
	if football and football.active:
		car.drive(0.0, 0.0, false, delta)
		_play_football(delta)
		return
	if match_ball and match_ball.active:
		car.drive(0.0, 0.0, false, delta)
		_play_match(move, delta)
		controls.set_match("יציאה")
		return
	if driving:
		car.drive(-move.y, move.x, controls.sprint_held(), delta)
		player.global_position = car.global_position
		camera_rig.follow(car, delta, true)
	else:
		car.drive(0.0, 0.0, false, delta)
		if _jack.is_empty():
			player.walk(move, camera_rig.yaw, controls.sprint_held(), delta)
		else:
			_jacking(delta)
		camera_rig.follow(player, delta, false)
	if impacts:
		impacts.update(driving, car, delta)
	var body: Node3D = car if driving else player
	controls.set_view(body.global_position, body.rotation.y, camera_rig.yaw)
	if not on_map:
		var away := Sabinia.near(body.global_position)
		world.set_street_shadows(body.global_position.z > 40.0 and not away)
		if away != streets.away:
			world.set_sun(away)
			streets.settle(away)
		streets.car = car
	var target := -2 if driving else _target()
	var two: bool = car.two_wheels() if driving or target == -1 else (target >= 0 and vehicles.parked[target].spec.kind != "car")
	if target == -3:
		two = _traffic.kind != "car"
	controls.set_state(driving, target != -2, two, target == -3)
	_listener = -1 if player.is_down() else _person(target)
	if game:
		game.update(player, driving, delta)
		if game.holding:
			_listener = -1
		controls.set_game(game.holding, game.label(), game.score_text(), game.flash)
		var fix: bool = driving and car.damage > 0.05 and absf(car.forward_speed()) < 1.5
		var offer := ""
		if fix:
			offer = "תקן רכב"
		elif not driving and game.sport == BallGame.BASKETBALL:
			offer = "1 על 1"
		elif not driving and game.sport == BallGame.FOOTBALL:
			offer = "5 על 5"
		controls.set_match(offer)
	if talk:
		talk.update(player.global_position, delta)
		var anchor := Vector2(-1, -1)
		var eye := camera_rig.get_viewport().get_camera_3d()
		if talk.speaker >= 0:
			var head: Vector3 = students.head_of(talk.speaker)
			if not eye.is_position_behind(head):
				anchor = eye.unproject_position(head)
		controls.set_talk(_listener >= 0, _listener >= 0 and _listener == talk.speaker, talk.text, anchor)
	var here := _shop_here()
	controls.set_extra([] if here.is_empty() else [SHOP_BUTTON[here]])
	if students:
		controls.set_others(students.positions(), Vector2(car.global_position.x, car.global_position.z),
			player.global_position.y)
