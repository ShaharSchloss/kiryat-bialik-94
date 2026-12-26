extends Node3D
## Things going on in the streets on their own: cars that keep to the right and
## give way at junctions, people on motorbikes and bicycles, passers-by who stop
## to talk, a cat or two and a dog, and now and then a small happening. All of it
## lives around the player and is moved on again once left far behind. A car or a
## motorbike can be taken: its driver is put out on the road, gets up and runs
## off, and the traffic gets a new one somewhere else.

const Character := preload("res://scripts/character.gd")
const TwoWheelers := preload("res://scripts/two_wheelers.gd")
const CarMesh := preload("res://scripts/car_mesh.gd")
const Animals := preload("res://scripts/animals.gd")
const Geo := preload("res://scripts/geo.gd")
const Dents := preload("res://scripts/dents.gd")
const Sabinia := preload("res://scripts/sabinia.gd")

const CARS := 7
const RIDERS := 5
const RIDER_KINDS := ["scooter", "bicycle", "big", "scooter", "big"]
## No more than this many drivers on foot after losing a ride.
const MOST_OUT := 4
const WALKERS := 10
const CATS := 2
## Appear at least this far from the player, and leave beyond that far.
const NEAR := 34.0
const FAR := 150.0

## Junctions of the streets, x and z.
const NODES := {
	"hagana": Vector2(-77.7, 33.5), "hermon": Vector2(-4.0, 33.5),
	"galil": Vector2(77.7, 33.5), "carmel_galil": Vector2(78.9, 110.0), "carmel_hermon": Vector2(-2.7, 112.2),
	"atzmon_hermon": Vector2(-0.5, 247.6), "atzmon_hagana": Vector2(-76.0, 249.9),
	"golan_galil": Vector2(83.6, 417.2), "golan_hermon": Vector2(2.6, 429.6), "golan_hagana": Vector2(-76.0, 443.0),
}
const EDGES := [["hagana", "hermon"], ["hermon", "galil"], ["galil", "carmel_galil"],
	["carmel_galil", "golan_galil"], ["hermon", "carmel_hermon"], ["carmel_hermon", "atzmon_hermon"],
	["atzmon_hermon", "golan_hermon"], ["hagana", "atzmon_hagana"], ["atzmon_hagana", "golan_hagana"],
	["carmel_galil", "carmel_hermon"], ["atzmon_hermon", "atzmon_hagana"],
	["golan_galil", "golan_hermon"], ["golan_hermon", "golan_hagana"]]

const CAR_PAINTS := ["car_white", "car_blue", "car_beige", "car_green", "car_red"]
const CAR_STYLES := ["saloon", "hatch", "wagon", "saloon", "pickup", "hatch"]
const SAYINGS := ["ילדים, לאכול!", "מי חנה על המדרכה?", "תסגור את הדוד!", "יש חלב בבית?", "ארטיק, ארטיק!"]

var students: Node3D
var vehicles: Node3D
var player: Node3D
## The player's own vehicle, which the traffic waits for.
var car: Node3D

var cars: Array = []
var riders: Array = []
var walkers: Array = []
var animals: Array = []
## Drivers and riders who have just lost their ride.
var ejected: Array = []
var _drivers := 0  # alternates, so that drivers are men and women
var _taken := 0
## The last happening, for the tests.
var happened := ""

var _rng := RandomNumberGenerator.new()
var _links := {}  # node -> neighbouring nodes
## Where people stroll just now: the streets, or the paths of another place.
var _nodes := NODES
var _edges := EDGES
var _aside := 4.95  # from the middle of the road to the pavement
## In Sabinia there are people but, so far, no traffic.
var away := false
var _holders := {}  # junction -> the vehicle crossing it
var _time := 0.0
var _next_event := 14.0
var _in_the_way: Array = []  # [who, where], gathered once a tick
var _bubbles: Array = []
var _sounds := {}


func _ready() -> void:
	_rng.seed = 77
	_link_up()
	for name in ["horn", "bark", "meow"]:
		var path := "res://sounds/%s.wav" % name
		if ResourceLoader.exists(path):
			_sounds[name] = load(path)
	for i in CARS:
		cars.append(_make_car(CAR_PAINTS[i % CAR_PAINTS.size()], CAR_STYLES[i % CAR_STYLES.size()]))
	for i in RIDERS:
		riders.append(_make_rider(RIDER_KINDS[i % RIDER_KINDS.size()], i))
	for i in WALKERS:
		walkers.append(_make_walker(i))
	for i in CATS:
		animals.append(_make_animal("cat", i))
	animals.append(_make_animal("dog", 0))
	_place_all()


func _link_up() -> void:
	_links.clear()
	for edge in _edges:
		for i in 2:
			if not _links.has(edge[i]):
				_links[edge[i]] = []
			_links[edge[i]].append(edge[1 - i])


## The player is in Sabinia, or back in the streets round the school: the same
## passers-by and animals live wherever that is, and the traffic only here.
func settle(in_sabinia: bool) -> void:
	if in_sabinia == away or not is_physics_processing():
		return
	away = in_sabinia
	var there := Sabinia.stroll()
	_nodes = there.nodes if away else NODES
	_edges = there.edges if away else EDGES
	_aside = 0.5 if away else 4.95
	_link_up()
	for mover in cars + riders:
		(mover.node.get_child(0) as CollisionShape3D).disabled = away
		(mover.node as Node3D).visible = not away
		_release(mover)
	for walker in walkers:
		walker.mate = null
		_respawn_walker(walker)
	for animal in animals:
		_respawn_animal(animal)
	if not away:
		for mover in cars + riders:
			_respawn_mover(mover)


## Where a new game starts: already busy, but nothing on top of the player.
func _place_all() -> void:
	for mover in cars + riders:
		_respawn_mover(mover)
	for walker in walkers:
		_respawn_walker(walker)
	for animal in animals:
		_respawn_animal(animal)


func _focus() -> Vector2:
	return Vector2(player.global_position.x, player.global_position.z)


func _flat(node: Node3D) -> Vector2:
	return Vector2(node.position.x, node.position.z)


func _sound(name: String, at: Vector3) -> void:
	if not _sounds.has(name):
		return
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = _sounds[name]
	speaker.unit_size = 8.0
	speaker.max_distance = 70.0
	add_child(speaker)
	speaker.position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


## A few words above something for a moment.
func say(text: String, over: Node3D, height: float, seconds := 2.6) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 72
	label.pixel_size = 0.005
	label.outline_size = 22
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.visibility_range_end = 40.0
	add_child(label)
	_bubbles.append({"label": label, "over": over, "height": height, "left": seconds})
	label.position = over.global_position + Vector3(0, height, 0)
	label.reset_physics_interpolation()


## Empties the streets and stops them, or brings them back.
func pause(on: bool) -> void:
	set_physics_process(not on)
	visible = not on
	for mover in cars + riders:
		(mover.node.get_child(0) as CollisionShape3D).disabled = on
	for walker in walkers:
		(walker.person.root as Node3D).visible = not on


# ---------------------------------------------------------------- roads

## The closest point of a lane to `from`, for putting a stuck car back.
func nearest_lane(from: Vector3) -> Dictionary:
	if Sabinia.near(from):
		return Sabinia.lane(from)
	var here := Vector2(from.x, from.z)
	var best := {}
	var gap := 60.0
	for edge in EDGES:
		for ends in [[edge[0], edge[1]], [edge[1], edge[0]]]:
			var lane := _lane(ends[0], ends[1], _lane_offset(ends[0], ends[1]))
			var p := Geometry2D.get_closest_point_to_segment(here, lane[0], lane[1])
			if p.distance_to(here) < gap:
				gap = p.distance_to(here)
				var way: Vector2 = lane[1] - lane[0]
				best = {"at": Vector3(p.x, 0.1, p.y), "yaw": atan2(-way.x, -way.y)}
	return best

func _lane_offset(a: String, b: String) -> float:
	var front: bool = NODES[a].y == 33.5 and NODES[b].y == 33.5
	return 1.25 if front else 1.45


## Start and end of the right-hand lane from junction `a` to junction `b`.
func _lane(a: String, b: String, offset: float) -> Array:
	var from: Vector2 = _nodes[a]
	var to: Vector2 = _nodes[b]
	var way := (to - from).normalized()
	var right := Vector2(-way.y, way.x)
	return [from + right * offset, to + right * offset]


## Which way on from `at`, having come from `from`: back only at a dead end.
func next_node(from: String, at: String) -> String:
	var choices: Array = _links[at].filter(func(n: String) -> bool: return n != from)
	if choices.is_empty():
		return from
	return choices[_rng.randi() % choices.size()]


## A random place on the network, away from the player.
func _spot(far_enough: float, not_beyond := FAR * 0.8) -> Dictionary:
	var focus := _focus()
	var best := {}
	for attempt in 60:
		var edge: Array = _edges[_rng.randi() % _edges.size()]
		var ends := [edge[0], edge[1]] if _rng.randf() < 0.5 else [edge[1], edge[0]]
		var along := _rng.randf_range(0.1, 0.9)
		var at: Vector2 = (_nodes[ends[0]] as Vector2).lerp(_nodes[ends[1]], along)
		var gap := at.distance_to(focus)
		best = {"from": ends[0], "to": ends[1], "along": along, "at": at}
		if gap > far_enough and gap < not_beyond:
			return best
	return best


# ---------------------------------------------------------------- traffic

## A passing car, with its driver.
func _car_body(spec: Dictionary, who: int) -> Node3D:
	var visual: Node3D = vehicles.dress(spec, 100.0, who)
	visual.add_child(_shadow(2.8, 5.4))
	return visual


## The soft contact shadow under a moving vehicle.
func _shadow(width: float, length: float) -> MeshInstance3D:
	var tool := Geo.tool()
	Geo.card(tool, Vector3(0, 0.06, 0), Vector3(width, 0, 0), Vector3(0, 0, -length), Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.mesh = tool.commit()
	mi.material_override = vehicles._mats["blob"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	return mi


func _make_car(paint: String, style: String) -> Dictionary:
	var body := AnimatableBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.sync_to_physics = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.3, 4.1)
	shape.shape = box
	shape.position.y = 0.8
	body.add_child(shape)
	_drivers += 1
	var visual := _car_body({"kind": "car", "paint": paint, "style": style}, _drivers)
	body.add_child(visual)
	add_child(body)
	return {"node": body, "visual": visual, "kind": "car", "paint": paint, "style": style, "driver": _drivers,
		"cruise": _rng.randf_range(6.0, 9.0), "speed": 0.0,
		"from": "", "to": "", "target": Vector2.ZERO, "honked": 0.0, "stuck": 0.0, "junction": ""}


func _make_rider(kind: String, index: int) -> Dictionary:
	var node := AnimatableBody3D.new()
	node.collision_layer = 32
	node.collision_mask = 0
	node.sync_to_physics = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.2, 1.7)
	shape.shape = box
	shape.position.y = 0.8
	node.add_child(shape)
	var spec := {"kind": kind, "paint": ["car_red", "car_green", "car_blue"][index % 3], "accent": "car_white", "square": index == 0}
	var visual: Node3D
	if kind == "bicycle" and not vehicles.Fleet.painted:
		visual = Node3D.new()
		var mats := CarMesh.materials()
		var parts := TwoWheelers.bicycle(spec.paint)
		for key in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = parts[key]
			mi.material_override = mats[key]
			mi.visibility_range_end = 70.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			visual.add_child(mi)
	else:
		visual = vehicles.dress(spec, 70.0)
	node.add_child(visual)
	visual.add_child(_shadow(0.9, 2.2))
	add_child(node)
	var mover := {"node": node, "visual": visual, "rider": {}, "kind": kind, "spec": spec,
		"cruise": {"scooter": 7.5, "bicycle": 3.8, "big": 9.0}[kind], "speed": 0.0,
		"from": "", "to": "", "target": Vector2.ZERO, "honked": 0.0, "stuck": 0.0, "junction": "", "phase": 0.0}
	_seat_rider(mover)
	return mover


## Somebody in the saddle.
func _seat_rider(mover: Dictionary) -> void:
	var kind: String = mover.kind
	var rider := Character.make(students.make_look(), true)
	Character.set_range(rider, 45.0)
	var seat := Vector2(0.80, 0.36) if kind == "scooter" else Vector2(0.93, 0.22 if kind == "bicycle" else 0.28)
	(rider.root as Node3D).position = Vector3(0, seat.x - 0.84, seat.y - 0.03)
	if kind == "scooter":
		Character.sit(rider, 1.45, 1.35, 0.82, 0.45, 0.22)
	else:
		Character.sit(rider, 1.22, 1.20, 0.60, 0.70, 0.30)
	(mover.visual as Node3D).add_child(rider.root)
	(rider.root as Node3D).reset_physics_interpolation()
	mover.rider = rider


func _respawn_mover(mover: Dictionary) -> void:
	var spot := {}
	for attempt in 8:
		spot = _spot(NEAR + 6.0)
		var clear := true
		for other in cars + riders:
			if not is_same(other, mover) and _flat(other.node).distance_to(spot.at) < 14.0:
				clear = false
		if clear:
			break
	_release(mover)
	mover.stopped = 0.0
	# A wreck left behind comes back mended.
	if mover.has("dents"):
		vehicles.remesh(mover.visual, {"kind": "car", "paint": mover.paint, "style": mover.style})
	mover.erase("dents")
	mover.erase("hurt")
	mover.from = spot.from
	mover.to = spot.to
	var offset: float = _lane_offset(spot.from, spot.to) if mover.kind == "car" else 2.35
	var lane := _lane(spot.from, spot.to, offset)
	var at: Vector2 = (lane[0] as Vector2).lerp(lane[1], spot.along)
	mover.target = lane[1]
	mover.speed = mover.cruise * 0.6
	mover.stuck = 0.0
	var node: Node3D = mover.node
	node.position = Vector3(at.x, 0, at.y)
	var way: Vector2 = lane[1] - at
	node.rotation.y = atan2(-way.x, -way.y)
	node.reset_physics_interpolation()


func _release(mover: Dictionary) -> void:
	if mover.junction != "" and _holders.get(mover.junction) == mover.node:
		_holders.erase(mover.junction)
	mover.junction = ""


## Something in the way just ahead: the player, their car, people, traffic.
func _blocked(mover: Dictionary, forward: Vector2, length: float) -> bool:
	var at := _flat(mover.node)
	var half := 1.15 if mover.kind == "car" else 0.6
	for entry in _in_the_way:
		if is_same(entry[0], mover):
			continue
		var to: Vector2 = entry[1] - at
		var ahead := to.dot(forward)
		if ahead > 0.6 and ahead < length and absf(to.dot(forward.orthogonal())) < half:
			return true
	return false


## The player, their car, people, traffic and animals, where they are now.
func _look_around() -> void:
	_in_the_way = [[null, _focus()]]
	if car:
		_in_the_way.append([null, Vector2(car.global_position.x, car.global_position.z)])
	for walker in walkers:
		_in_the_way.append([null, _flat(walker.person.root)])
	for other in cars + riders:
		_in_the_way.append([other, _flat(other.node)])
	for animal in animals:
		_in_the_way.append([null, _flat(animal.root)])


## Struck: it slides and turns until friction has it, then finds its way again.
func knock(mover: Dictionary, velocity: Vector3, spin: float) -> void:
	mover.slide = velocity
	mover.spin = spin
	mover.stopped = 2.5
	mover.speed = 0.0


func dent(mover: Dictionary, from: Vector3, speed: float) -> void:
	var node: Node3D = mover.node
	var at: Vector3 = node.to_local(from)
	at = Vector3(clampf(at.x, -0.95, 0.95), 0.75, clampf(at.z, -2.15, 2.15))
	mover.hurt = minf(mover.get("hurt", 0.0) + speed * 0.04, 1.0)
	var spec := {"kind": "car", "paint": mover.paint, "style": mover.style, "dents": mover.get("dents", [])}
	Dents.add(spec, at, -Vector3(at.x, 0, at.z * 0.55), speed * 0.022)
	mover.dents = spec.dents
	vehicles.remesh(mover.visual, spec)


func _skid(mover: Dictionary, delta: float) -> bool:
	if mover.get("stopped", 0.0) <= 0.0:
		return false
	var node: Node3D = mover.node
	var slide: Vector3 = mover.get("slide", Vector3.ZERO)
	var next := node.position + slide * delta
	if _clear(Vector2(next.x, next.z) + Vector2(slide.x, slide.z).normalized() * 2.0):
		node.position = next
	else:
		slide = -slide * 0.4
	mover.slide = slide * exp(-2.2 * delta)
	node.rotate_y(mover.get("spin", 0.0) * delta)
	mover.spin = mover.get("spin", 0.0) * exp(-2.6 * delta)
	if slide.length() < 0.6:
		mover.stopped -= delta
	return true


func _drive(mover: Dictionary, delta: float) -> void:
	if mover.get("off", false) or _skid(mover, delta):
		return
	var node: Node3D = mover.node
	var at := _flat(node)
	var junction: Vector2 = NODES[mover.to]
	var gap := at.distance_to(junction)
	var forward := Vector2(-sin(node.rotation.y), -cos(node.rotation.y))
	var want: float = mover.cruise
	# Give way: one vehicle at a time inside a junction.
	if gap < 14.0:
		want = minf(want, 4.2)
		if mover.junction != mover.to and gap < 10.0:
			var holder = _holders.get(mover.to)
			if holder == null or not is_instance_valid(holder) or _flat(holder).distance_to(junction) > 11.0:
				_holders[mover.to] = node
				mover.junction = mover.to
			elif gap < 8.5:
				want = 0.0
	mover.honked -= delta
	# Somebody on foot right beside the door: hold on a moment.
	var beside := at.distance_to(_focus())
	if player.visible and beside < (3.4 if mover.kind == "car" else 2.6) and mover.kind != "bicycle" \
			and mover.get("waited", 0.0) < 5.0:
		want = 0.0
		mover.waited = mover.get("waited", 0.0) + delta
	elif beside > 6.0:
		mover.waited = 0.0
	# A car is long: it has to stop sooner than a two-wheeler.
	if _blocked(mover, forward, (4.7 if mover.kind == "car" else 3.4) + mover.speed * 0.7):
		want = 0.0
		mover.stuck += delta
		if mover.stuck > 1.6 and mover.honked <= 0.0 and mover.kind == "car" and at.distance_to(_focus()) < 16.0:
			mover.honked = 5.0
			_sound("horn", node.position + Vector3(0, 1, 0))
			say("ביפ ביפ!", node, 2.2, 1.4)
		# Two that block each other for good are moved on, out of sight.
		if mover.stuck > 9.0 and at.distance_to(_focus()) > NEAR:
			_respawn_mover(mover)
			return
	else:
		mover.stuck = 0.0
	mover.speed = move_toward(mover.speed, want, (14.0 if want < mover.speed else 3.5) * delta)

	var to: Vector2 = mover.target - at
	if to.length() < maxf(3.2, mover.speed * 0.45):
		# Past this junction: on to the next lane.
		var next := next_node(mover.from, mover.to)
		var offset: float = _lane_offset(mover.to, next) if mover.kind == "car" else 2.35
		var lane := _lane(mover.to, next, offset)
		mover.from = mover.to
		mover.to = next
		mover.target = lane[1]
		to = mover.target - at
	var heading := atan2(-to.x, -to.y)
	node.rotation.y = rotate_toward(node.rotation.y, heading, (2.4 if mover.speed > 1.0 else 0.8) * delta)
	forward = Vector2(-sin(node.rotation.y), -cos(node.rotation.y))
	node.position += Vector3(forward.x, 0, forward.y) * mover.speed * delta
	if mover.junction != "" and _flat(node).distance_to(NODES[mover.junction]) > 9.0 and mover.to != mover.junction:
		_release(mover)
	if mover.has("rider") and mover.kind == "bicycle":  # pedalling
		mover.phase += mover.speed * delta * 2.2
		Character.pedal(mover.rider, mover.phase)


# ---------------------------------------------------------------- passers-by

func _make_walker(index: int) -> Dictionary:
	var grown := index % 3 != 0
	var person: int = students.add_passer(students.make_look(grown, index))
	return {"index": person, "person": students.person(person), "from": "", "to": "", "side": 1.0,
		"speed": _rng.randf_range(1.0, 1.5), "target": Vector2.ZERO, "wait": 0.0, "mate": null, "errand": Vector2.INF}


## The pavement of the road from `a` to `b`, on the given side.
func _walk_line(a: String, b: String, side: float) -> Array:
	var front: bool = _nodes[a].y == 33.5 and _nodes[b].y == 33.5
	if front:  # the two pavements of Nir Am are not evenly spaced
		var from: Vector2 = NODES[a]
		var to: Vector2 = NODES[b]
		var z := 39.3 if side > 0.0 else 27.2
		return [Vector2(from.x, z), Vector2(to.x, z)]
	return _lane(a, b, side * _aside)  # clear of cars parked on the kerb


func _respawn_walker(walker: Dictionary) -> void:
	# Close enough to make the streets feel lived in.
	var spot := _spot(16.0, 60.0)
	walker.from = spot.from
	walker.to = spot.to
	walker.side = 1.0 if _rng.randf() < 0.5 else -1.0
	var line := _walk_line(spot.from, spot.to, walker.side)
	var at: Vector2 = (line[0] as Vector2).lerp(line[1], spot.along)
	walker.target = line[1]
	walker.wait = 0.0
	walker.errand = Vector2.INF
	var root: Node3D = walker.person.root
	root.position = Vector3(at.x, 0, at.y)
	root.reset_physics_interpolation()


func _stroll(walker: Dictionary, delta: float) -> void:
	var person: Dictionary = walker.person
	var root: Node3D = person.root
	if students.is_talking(walker.index) or person.down:
		return
	var near := _flat(root).distance_to(_focus()) < 60.0
	if walker.wait > 0.0:
		walker.wait -= delta
		if walker.mate != null:
			var to: Vector2 = _flat(walker.mate.person.root) - _flat(root)
			root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.y), 6.0 * delta)
			if near:
				# They take turns.
				if int(_time / 2.4) % 2 == walker.index % 2:
					Character.talk(person, _time + walker.index)
				else:
					Character.swing(person, 0.0, 0.0)
		if walker.wait <= 0.0:
			walker.mate = null
		return
	var goal: Vector2 = walker.errand if walker.errand != Vector2.INF else walker.target
	var to := goal - _flat(root)
	var speed: float = walker.speed * (2.4 if walker.errand != Vector2.INF else 1.0)
	if to.length() < speed * delta + 0.05:
		if walker.errand != Vector2.INF:
			walker.errand = Vector2.INF
			return
		# At the corner: another street, now and then over the road.
		var next := next_node(walker.from, walker.to)
		walker.from = walker.to
		walker.to = next
		if _rng.randf() < 0.25:
			walker.side = -walker.side
		walker.target = _walk_line(walker.from, walker.to, walker.side)[1]
		return
	var step := to.normalized() * speed * delta
	root.position += Vector3(step.x, 0, step.y)
	root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.y), 8.0 * delta)
	walker.phase = walker.get("phase", 0.0) + speed * delta * 3.6
	if near:
		Character.swing(person, walker.phase, 0.95 if speed > 2.5 else 0.5)


## Two who meet may stop for a word.
func _meetings(delta: float) -> void:
	for i in walkers.size():
		var a: Dictionary = walkers[i]
		if a.wait > 0.0 or a.errand != Vector2.INF:
			continue
		for j in range(i + 1, walkers.size()):
			var b: Dictionary = walkers[j]
			if b.wait > 0.0 or b.errand != Vector2.INF:
				continue
			var gap := _flat(a.person.root).distance_to(_flat(b.person.root))
			if gap < 2.2 and gap > 0.7 and _rng.randf() < 0.5 * delta:
				var time := _rng.randf_range(6.0, 12.0)
				a.wait = time
				b.wait = time
				a.mate = b
				b.mate = a


# ---------------------------------------------------------------- animals

func _make_animal(kind: String, coat: int) -> Dictionary:
	var animal := Animals.make(kind, coat)
	add_child(animal.root)
	animal.merge({"goal": Vector2.INF, "wait": 0.0, "speed": 0.0, "owner": null, "quiet": 0.0})
	return animal


func _respawn_animal(animal: Dictionary) -> void:
	var spot := _spot(14.0)
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var line := _walk_line(spot.from, spot.to, side)
	var at: Vector2 = (line[0] as Vector2).lerp(line[1], spot.along)
	var root: Node3D = animal.root
	root.position = Vector3(at.x, 0, at.y)
	root.reset_physics_interpolation()
	animal.goal = Vector2.INF
	animal.wait = _rng.randf_range(1.0, 5.0)
	if animal.kind == "dog":  # out with someone
		animal.owner = walkers[_rng.randi() % walkers.size()]


func _roam(animal: Dictionary, delta: float) -> void:
	var root: Node3D = animal.root
	var at := _flat(root)
	var from_player := at.distance_to(_focus())
	animal.quiet -= delta
	var speed := 0.0
	if animal.kind == "cat":
		if from_player < 3.2 and animal.speed < 3.0:
			# Off it goes, away from you.
			var away := (at - _focus()).normalized()
			animal.goal = at + away.rotated(_rng.randf_range(-0.5, 0.5)) * 7.0
			animal.speed = 5.0
			if animal.quiet <= 0.0:
				animal.quiet = 4.0
				_sound("meow", root.position)
				say("מיאו", root, 0.8, 1.2)
		if animal.goal != Vector2.INF:
			speed = animal.speed
		else:
			animal.wait -= delta
			if animal.wait <= 0.0:
				animal.goal = at + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(1.0, 4.0)
				animal.speed = 0.9
	else:
		var owner: Node3D = animal.owner.person.root
		var beside := _flat(owner) + Vector2(cos(owner.rotation.y), -sin(owner.rotation.y)) * 0.8
		if at.distance_to(beside) > 0.5:
			animal.goal = beside
			speed = clampf(at.distance_to(beside) * 1.6, 0.6, 4.0)
		else:
			animal.goal = Vector2.INF
		if from_player < 4.0 and animal.quiet <= 0.0:
			animal.quiet = 7.0
			_sound("bark", root.position)
			say("הב הב!", root, 1.0, 1.4)
	if animal.goal != Vector2.INF and speed > 0.0:
		var to: Vector2 = animal.goal - at
		if to.length() < speed * delta + 0.05:
			animal.goal = Vector2.INF
			animal.speed = 0.0
			animal.wait = _rng.randf_range(2.0, 8.0)
		else:
			var step := to.normalized() * speed * delta
			# Walls and houses stop a cat as they stop anyone.
			if _clear(at + step):
				root.position += Vector3(step.x, 0, step.y)
				root.rotation.y = lerp_angle(root.rotation.y, atan2(-to.x, -to.y), 10.0 * delta)
			else:
				animal.goal = Vector2.INF
				animal.speed = 0.0
				animal.wait = 1.0
	Animals.move(animal, speed, _time, delta)
	if from_player > FAR:
		_respawn_animal(animal)


func _clear(p: Vector2) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = Vector3(p.x, 0.3, p.y)
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


# ---------------------------------------------------------------- happenings

## Every so often something happens near the player, out in the streets.
func _happen() -> void:
	var focus := _focus()
	var near: Array = walkers.filter(func(w: Dictionary) -> bool:
		var gap := _flat(w.person.root).distance_to(focus)
		return gap < 40.0 and gap > 4.0 and w.wait <= 0.0)
	var kind := _rng.randi() % 3
	if kind == 0 or near.is_empty():
		# A voice from a window.
		var from := Node3D.new()
		add_child(from)
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		from.position = Vector3(focus.x + side * _rng.randf_range(8.0, 14.0), 0, focus.y + _rng.randf_range(-12.0, 12.0))
		from.reset_physics_interpolation()
		say(SAYINGS[_rng.randi() % SAYINGS.size()], from, 5.5, 3.2)
		get_tree().create_timer(4.0).timeout.connect(from.queue_free)
		happened = "voice"
	elif kind == 1:
		# Someone remembers something and runs for it.
		var runner: Dictionary = near[_rng.randi() % near.size()]
		var at := _flat(runner.person.root)
		runner.errand = at + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 6.0
		if not _clear(runner.errand):
			runner.errand = runner.target
		say("רגע, שכחתי את המפתח!", runner.person.root, 2.2)
		happened = "run"
	else:
		# A cat bolts across.
		var cat: Dictionary = animals[0]
		var ahead := focus + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0))
		if _clear(ahead):
			(cat.root as Node3D).position = Vector3(ahead.x, 0, ahead.y)
			(cat.root as Node3D).reset_physics_interpolation()
			cat.goal = ahead + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 8.0
			cat.speed = 5.5
			_sound("meow", cat.root.position)
		happened = "cat"


# ---------------------------------------------------------------- each frame

func _physics_process(delta: float) -> void:
	_flee(delta)
	_time += delta
	var focus := _focus()
	_look_around()
	for mover in cars + riders if not away else []:
		if _flat(mover.node).distance_to(focus) > FAR:
			_respawn_mover(mover)
		_drive(mover, delta)
	for walker in walkers:
		if _flat(walker.person.root).distance_to(focus) > 80.0 and not students.is_talking(walker.index):
			_respawn_walker(walker)
		_stroll(walker, delta)
	_meetings(delta)
	for animal in animals:
		_roam(animal, delta)
	_next_event -= delta
	if _next_event <= 0.0:
		_next_event = _rng.randf_range(18.0, 35.0)
		if focus.y > 36.0:
			_happen()
	for bubble in _bubbles.duplicate():
		bubble.left -= delta
		if bubble.left <= 0.0 or not is_instance_valid(bubble.over):
			bubble.label.queue_free()
			_bubbles.erase(bubble)
		else:
			bubble.label.position = (bubble.over as Node3D).global_position + Vector3(0, bubble.height, 0)


# ---------------------------------------------------------------- taking a ride

## The car or motorbike within reach of someone on foot, as [mover, distance /
## reach]; [null, 1.0] when there is none. Bicycles are left to their riders.
func nearest_takeable(from: Vector3) -> Array:
	var best = null
	var score := 1.0
	if away or not is_physics_processing():
		return [best, score]
	for mover in cars + riders:
		if mover.kind == "bicycle" or mover.get("off", false):
			continue
		var node: Node3D = mover.node
		var gap: float = from.distance_to(node.position) / (3.8 if mover.kind == "car" else 2.4)
		if gap < score and vehicles.clear_between(from, node.position):
			best = mover
			score = gap
	return [best, score]


## Hand over `mover`'s vehicle: what it is, where it stands, and whoever was
## driving it. The traffic gets another one, far from here.
func take(mover: Dictionary) -> Dictionary:
	var node: Node3D = mover.node
	_taken += 1
	var got := {"pos": node.position, "yaw": node.rotation.y}
	if mover.kind == "car":
		got.spec = {"kind": "car", "paint": mover.paint, "style": mover.style,
			"dents": mover.get("dents", []).duplicate(),
			"damage": mover.get("hurt", 0.0) * 0.5}
		var driver := Character.make(students.make_look(true, mover.driver), true)
		Character.set_range(driver, 60.0)
		add_child(driver.root)
		got.driver = driver
		_drivers += 1
		mover.driver = _drivers
	else:
		got.spec = (mover.spec as Dictionary).duplicate()
		var rider: Dictionary = mover.rider
		var root: Node3D = rider.root
		(mover.visual as Node3D).remove_child(root)
		add_child(root)
		(mover.visual as Node3D).rotation.z = 0.0
		got.driver = rider
		_seat_rider(mover)
	got.spec.stolen = true
	got.spec.id = 100 + _taken
	_respawn_mover(mover)
	return got


## Put `driver` out at `from`, the side of the vehicle away from `side`.
func eject(driver: Dictionary, from: Vector3, side: Vector3) -> void:
	var root: Node3D = driver.root
	root.position = Vector3(from.x + side.x * 0.9, 0.0, from.z + side.z * 0.9)
	root.rotation = Vector3(0, atan2(side.x, side.z), 0)  # facing what was theirs
	root.reset_physics_interpolation()
	Character.swing(driver, 0.0, 0.0)
	ejected.append({"parts": driver, "t": 0.0, "side": side, "way": Vector2.ZERO, "phase": 0.0})
	while ejected.size() > MOST_OUT:
		(ejected.pop_front().parts.root as Node3D).queue_free()


## Down, up again, and away from there.
func _flee(delta: float) -> void:
	for entry in ejected.duplicate():
		var parts: Dictionary = entry.parts
		var root: Node3D = parts.root
		entry.t += delta
		var t: float = entry.t
		if t < 1.5:  # a tumble, and straight back up
			var tip := clampf(t / 0.3, 0.0, 1.0) if t < 0.8 else 1.0 - clampf((t - 0.8) / 0.7, 0.0, 1.0)
			if t < 0.5:
				var next := _flat(root) + Vector2(entry.side.x, entry.side.z) * 2.2 * delta
				if _clear(next):
					root.position = Vector3(next.x, root.position.y, next.y)
			root.rotation.x = tip * PI * 0.46  # over backwards
			root.position.y = tip * 0.16
			continue
		root.rotation.x = 0.0
		root.position.y = 0.0
		var at := _flat(root)
		if entry.way == Vector2.ZERO:
			var away := (at - _focus()).normalized()
			if away == Vector2.ZERO:
				away = Vector2(entry.side.x, entry.side.z)
			entry.way = away.rotated(_rng.randf_range(-0.6, 0.6))
		var step: Vector2 = entry.way * 4.6 * delta
		if _clear(at + step * 6.0):
			root.position += Vector3(step.x, 0, step.y)
		else:
			entry.way = (entry.way as Vector2).rotated(PI * 0.5)
		root.rotation.y = lerp_angle(root.rotation.y, atan2(-entry.way.x, -entry.way.y), 10.0 * delta)
		entry.phase += 4.6 * delta * 3.0
		Character.swing(parts, entry.phase, 0.95)
		if t > 14.0 or _flat(root).distance_to(_focus()) > 45.0:
			root.queue_free()
			ejected.erase(entry)
