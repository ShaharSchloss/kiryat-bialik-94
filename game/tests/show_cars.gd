extends SceneTree
## Renders the present vehicles and the reworked ones from the same views.

const CarMesh := preload("res://scripts/car_mesh.gd")
const New := preload("res://scripts/car_mesh_90s.gd")
const Bikes := preload("res://scripts/bike_90s.gd")
const TwoWheelers := preload("res://scripts/two_wheelers.gd")

var main: Node


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _put(at: Node3D, meshes: Dictionary, mats: Dictionary, x := Transform3D()) -> void:
	for key in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[key]
		mi.material_override = mats[key]
		mi.transform = x
		at.add_child(mi)


func _old_car(paint: String, mats: Dictionary) -> Node3D:
	var node := Node3D.new()
	_put(node, CarMesh.body(paint), mats)
	var wheel := CarMesh.wheel()
	for x in [-CarMesh.WHEEL_X, CarMesh.WHEEL_X]:
		for z in [-CarMesh.WHEEL_Z, CarMesh.WHEEL_Z]:
			_put(node, wheel, mats, Transform3D(Basis(), Vector3(x, CarMesh.WHEEL_R, z)))
	return node


func _new_car(style: String, paint: String, number: String, mats: Dictionary) -> Node3D:
	var node := Node3D.new()
	_put(node, New.body(style, paint, number, int(OS.get_environment("LEVEL"))), mats)
	var spec: Dictionary = New.STYLES[style]
	var wheel := New.wheel(style, int(OS.get_environment("LEVEL")))
	for x in [-1.0, 1.0]:
		for z in spec.axles:
			_put(node, {"car_detail": wheel}, mats, Transform3D(Basis(Vector3.UP, 0.0 if x > 0.0 else PI),
				Vector3(x * (spec.width * 0.5 - 0.115), spec.wheel, z)))
	return node


func _triangles(node: Node3D) -> Array:
	var tris := 0
	var kinds := {}
	for mi in node.get_children():
		var mesh: ArrayMesh = mi.mesh
		for s in mesh.get_surface_count():
			tris += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		kinds[mi.material_override] = true
	return [tris, kinds.size()]


func _run() -> void:
	for i in 30:
		await process_frame
	while main.loading():
		await process_frame
	main.streets.pause(true)
	main.controls.visible = false
	main.students.visible = false
	main.player.visible = false
	# Only the vehicles being compared.
	main.vehicles.visible = false
	main.car.visible = false
	var mats := New.materials()
	var old := Node3D.new()
	var new := Node3D.new()
	root.add_child(old)
	root.add_child(new)
	var paints := ["car_white", "car_red", "car_blue", "car_beige"]
	var styles := ["saloon", "wagon", "hatch", "pickup"]
	var numbers := ["94-214-06", "94-587-31", "94-032-77", "94-761-18"]
	# A row in the road, side by side, noses towards the camera's side.
	for i in 4:
		var at := Vector3(-24.0 + i * 3.0, 0.0, 33.6)
		var a := _old_car(paints[i], mats)
		a.position = at
		old.add_child(a)
		var b := _new_car(styles[i], paints[i], numbers[i], mats)
		b.position = at
		new.add_child(b)
		print("RESULT %s: old %s new %s (triangles, materials)" % [styles[i], _triangles(a), _triangles(b)])
	# Two-wheelers on the pavement: a scooter, a trail bike and a rugged scooter.
	var bikes := [{"kind": "scooter", "paint": "car_red", "square": false},
		{"kind": "big", "paint": "car_blue", "accent": "car_white", "square": true},
		{"kind": "scooter", "paint": "car_green", "square": true}]
	for i in bikes.size():
		var turn := Transform3D(Basis(Vector3.UP, PI * 0.62), Vector3(-31.0 + i * 2.1, 0.12, 27.4))
		var a := Node3D.new()
		_put(a, TwoWheelers.make(bikes[i], true), mats)
		a.transform = turn
		old.add_child(a)
		var b := Node3D.new()
		_put(b, Bikes.make(bikes[i]), mats)
		b.transform = turn
		new.add_child(b)
		print("RESULT bike %s: old %s new %s" % [bikes[i].kind, _triangles(a), _triangles(b)])
	var cam := Camera3D.new()
	cam.far = 400.0
	root.add_child(cam)
	cam.make_current()
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	for view in [["front", Vector3(-27.5, 2.3, 25.6), Vector3(-19.3, 0.6, 33.6), 50.0],
			["rear", Vector3(-12.0, 2.3, 41.4), Vector3(-19.8, 0.6, 33.6), 52.0],
			["side", Vector3(-24.0, 1.3, 27.4), Vector3(-23.0, 0.8, 33.6), 45.0],
			["close", Vector3(-26.6, 1.5, 29.8), Vector3(-23.8, 0.7, 33.6), 45.0],
			["hero", Vector3(-26.3, 1.45, 30.6), Vector3(-24.0, 0.72, 33.4), 40.0],
			["tail", Vector3(-21.6, 1.55, 37.2), Vector3(-23.9, 0.75, 33.8), 40.0],
			["bikes", Vector3(-28.9, 1.45, 31.2), Vector3(-28.9, 0.55, 27.4), 48.0],
			["scooter", Vector3(-30.3, 1.15, 29.4), Vector3(-31.0, 0.62, 27.4), 40.0],
			["enduro", Vector3(-28.1, 1.25, 29.7), Vector3(-28.9, 0.65, 27.4), 42.0],
			["far", Vector3(-30.5, 3.2, 14.0), Vector3(-19.0, 0.6, 33.6), 40.0],
			["pickup", Vector3(-11.4, 2.0, 38.6), Vector3(-15.2, 0.8, 33.8), 45.0]]:
		cam.fov = view[3]
		cam.global_position = view[1]
		cam.look_at(view[2])
		for set in [[old, "before"], [new, "after"]]:
			old.visible = set[0] == old
			new.visible = set[0] == new
			for i in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, view[0], set[1]], 0.9)
	quit()
