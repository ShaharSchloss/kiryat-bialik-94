extends "res://scripts/world_builder.gd"
## ORT Kiryat Bialik campus, blocked out by hand for 1992-1995.
##
## The layout follows a top-down photo of the campus; heights, colours and
## details follow ground photos. Sizes are ESTIMATES: the scale comes from the
## length of the parked cars in the top-down photo (about 0.145 m per pixel).
## Nothing is surveyed. Compass, read from a current satellite view: the front
## street is Nir Am and lies north-east (+Z); -Z is south-west, -X is south-east,
## +X is north-west. The sports court is south-east, as a pupil of the time
## remembers it. Beyond the campus fence and street everything is a placeholder.
## Geometry is merged into one mesh per material to keep draw calls low.

const Geo := preload("res://scripts/geo.gd")
const CarMesh := preload("res://scripts/car_mesh.gd")

const FLOOR_H := 3.4
const FENCE_LAYER := 16  # blocks people and cars, not the camera
const SIDEWALK_Z := 23.5
const ROAD_Z := 30.0

var spawn_player := Vector3(-19.5, 0.2, 24.0)
var spawn_car := Vector3(-15.0, 0.1, 30.2)
var spawn_yaw := 0.0
var car_yaw := PI * 0.5

## Footprints [x0, x1, z0, z1] for the on-screen radar.
var map_blocks := [[17.4, 36.3, -31.0, 19.6], [-46.4, -28.6, -31.0, 7.7], [-46.4, -27.0, 7.7, 18.9],
	[-28.6, -19.9, -27.5, 7.7], [-19.6, 17.4, -30.5, -16.2]]
var map_roads := [[-82.0, 62.0, 25.8, 34.2]]
var map_court := [-78.0, -50.0, -34.0, 8.0]

var _tools := {}
var _colliders := {}
var _unit_box: ArrayMesh
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 94
	_materials()
	_campus_materials()
	_daylight()
	_ground()
	_street()
	_main_wing()
	_west_wing()
	_terrace_building()
	_courtyard()
	_sports_court()
	_fence_and_gate()
	_parked_cars()
	_surroundings()
	_commit()
	_bounds_walls()


# ---------------------------------------------------------------- materials

func _image(file: String, tile_m: float, rough := 0.92) -> StandardMaterial3D:
	var m := _textured(load("res://textures/%s.png" % file), tile_m, rough)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _wall(file: String, tile_m: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wall.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://textures/%s.png" % file))
	m.set_shader_parameter("tile", tile_m)
	return m


func _foliage(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://textures/%s.png" % file))
	return m


## Flat-mapped texture for quads that carry their own UVs.
func _decal(file: String, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/%s.png" % file)
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _campus_materials() -> void:
	_mats["cream"] = _wall("wall_white", 7.0)
	_mats["cream_dark"] = _wall("wall_tan", 6.0)
	_mats["concrete"] = _image("concrete", 2.4)
	_mats["asphalt"] = _image("asphalt", 6.0, 0.85)
	_mats["pavers"] = _image("sidewalk", 2.0)
	_mats["herring"] = _image("herringbone", 3.2)
	_mats["soil"] = _image("dry_ground", 8.0)
	_mats["leaves"] = _image("hedge", 1.3)
	_mats["leaves"].albedo_color = Color(0.62, 0.66, 0.58)
	_mats["trunk"] = _image("bark", 0.9)
	_mats["leaf_card"] = _foliage("leaves_card")
	_mats["frond"] = _foliage("palm_frond")
	_mats["ribbon"] = _decal("ribbon_window", 0.18, 0.35)
	_mats["house"] = _decal("house_facade", 0.9)
	var chain := _decal("chain_link", 0.5, 0.6)
	chain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	chain.alpha_scissor_threshold = 0.3
	chain.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["chain"] = chain
	var blob := _decal("blob", 1.0)
	blob.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blob.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats["blob"] = blob
	_mats["glass"] = _flat(Color(0.16, 0.24, 0.29), 0.1, 0.6)
	_mats["frame"] = _flat(Color(0.88, 0.87, 0.82), 0.6)
	_mats["teal"] = _flat(Color(0.09, 0.40, 0.42), 0.45, 0.4)
	_mats["fence"] = _flat(Color(0.46, 0.48, 0.50), 0.4, 0.7)
	_mats["wood"] = _image("bark", 0.6)
	_mats["wood"].albedo_color = Color(1.0, 0.72, 0.55)
	_mats["awning"] = _flat(Color(0.16, 0.34, 0.62), 0.7)
	_mats["flower"] = _flat(Color(0.82, 0.12, 0.42), 0.9)
	_mats["terracotta"] = _flat(Color(0.58, 0.28, 0.16), 0.9)
	_mats["grass"] = _image("hedge", 2.6)
	_mats["grass"].albedo_color = Color(0.7, 0.72, 0.6)
	_mats["sign_dark"] = _flat(Color(0.05, 0.05, 0.07), 0.6)
	_mats["flag_blue"] = _flat(Color(0.04, 0.16, 0.60), 0.8)
	_mats["panel"] = _flat(Color(0.08, 0.10, 0.18), 0.12, 0.7)
	_mats["cable"] = _flat(Color(0.07, 0.07, 0.08), 0.8)
	_mats.merge(CarMesh.materials())


## Warm, hazy light: a low-ish sun, orange haze on the horizon, richer colour.
func _daylight() -> void:
	_environment()
	for child in get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = load("res://shaders/sky.gdshader")
			sky_mat.set_shader_parameter("clouds", load("res://textures/clouds.png"))
			env.sky.sky_material = sky_mat
			env.sky.radiance_size = Sky.RADIANCE_SIZE_64
			env.ambient_light_color = Color(0.56, 0.56, 0.72)
			env.ambient_light_energy = 0.46
			env.tonemap_exposure = 0.9
			env.fog_light_color = Color(0.88, 0.70, 0.52)
			env.fog_density = 0.0055
			env.fog_sky_affect = 0.0
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.adjustment_enabled = true
			env.adjustment_saturation = 1.18
			env.adjustment_contrast = 1.08
		elif child is DirectionalLight3D:
			child.rotation = Vector3(deg_to_rad(-36.0), deg_to_rad(38.0), 0)
			child.light_color = Color(1.0, 0.83, 0.60)
			child.light_energy = 0.95
			# One shadow pass instead of two: far fewer draw calls on phones.
			child.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			child.directional_shadow_max_distance = 45.0


# ---------------------------------------------------------------- batching

func _tool(mat: String) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	return _tools[mat]


func _add_mesh(mesh: Mesh, xform: Transform3D, mat: String) -> void:
	_tool(mat).append_from(mesh, 0, xform)


func _solid(shape: Shape3D, xform: Transform3D, layer: int) -> void:
	if not _colliders.has(layer):
		var body := StaticBody3D.new()
		body.name = "Solid%d" % layer
		body.collision_layer = layer
		body.collision_mask = 0
		add_child(body)
		_colliders[layer] = body
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = xform
	_colliders[layer].add_child(col)


## Box centred at `pos`, turned `yaw` around Y. layer 0 = visual only.
func _b(size: Vector3, pos: Vector3, mat: String, layer := 0, yaw := 0.0) -> void:
	if _unit_box == null:
		var box := BoxMesh.new()
		_unit_box = ArrayMesh.new()
		_unit_box.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
		_unit_box = Geo.plain(_unit_box)
	var basis := Basis(Vector3.UP, yaw)
	_add_mesh(_unit_box, Transform3D(basis * Basis.from_scale(size), pos), mat)
	if layer > 0:
		var shape := BoxShape3D.new()
		shape.size = size
		_solid(shape, Transform3D(basis, pos), layer)


## Box spanning x0..x1, y0..y1, z0..z1.
func _span(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: String, layer := 0) -> void:
	_b(Vector3(x1 - x0, y1 - y0, z1 - z0),
		Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), mat, layer)


func _cyl(radius: float, height: float, pos: Vector3, mat: String, layer := 0, top := -1.0, sides := 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	_add_mesh(Geo.plain(mesh), Transform3D(Basis(), pos), mat)
	if layer > 0:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		_solid(shape, Transform3D(Basis(), pos), layer)


func _card(mat: String, centre: Vector3, right: Vector3, up: Vector3, normal: Vector3,
		uv := Rect2(0, 0, 1, 1)) -> void:
	Geo.card(_tool(mat), centre, right, up, normal, uv)


## Soft contact shadow lying just above the ground.
func _shadow(x: float, z: float, width: float, depth: float, y := 0.04) -> void:
	_card("blob", Vector3(x, y, z), Vector3(width, 0, 0), Vector3(0, 0, -depth), Vector3.UP)


## A box with any orientation, merged into the batch.
func _add_mesh_box(size: Vector3, basis: Basis, pos: Vector3, mat: String) -> void:
	if _unit_box == null:
		_b(Vector3.ONE * 0.001, pos, mat)
	_add_mesh(_unit_box, Transform3D(basis * Basis.from_scale(size), pos), mat)


func _ball(radius: float, pos: Vector3, mat: String) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.6
	mesh.radial_segments = 9
	mesh.rings = 5
	_add_mesh(Geo.plain(mesh), Transform3D(Basis(), pos), mat)


func _commit() -> void:
	for mat in _tools:
		var mi := MeshInstance3D.new()
		mi.mesh = _tools[mat].commit()
		mi.material_override = _mats[mat]
		mi.name = "Batch_" + mat
		add_child(mi)
	_tools.clear()


# ---------------------------------------------------------------- ground

func _ground() -> void:
	_span(-90, 90, -1.0, 0.0, -90, 70, "soil", 1)
	# Courtyard, gate path and the strip along the fence.
	_span(-28.6, 17.4, 0.0, 0.02, -16.2, 21.5, "herring")
	_span(-82, -28.6, 0.0, 0.015, 18.9, 21.5, "concrete")
	_span(36.3, 62, 0.0, 0.015, -36, 21.5, "concrete")


func _street() -> void:
	_curb_strip(Vector3(144, 0.12, 4.0), Vector3(-10, 0.06, SIDEWALK_Z), "pavers")
	_curb_strip(Vector3(144, 0.14, 0.3), Vector3(-10, 0.07, 25.65), "curb_red")
	_span(-82, 62, 0.0, 0.02, 25.8, 34.2, "asphalt")
	_curb_strip(Vector3(144, 0.14, 0.3), Vector3(-10, 0.07, 34.35), "curb_blue")
	_curb_strip(Vector3(144, 0.12, 2.6), Vector3(-10, 0.06, 35.8), "pavers")
	for i in range(-16, 13):
		_b(Vector3(2.2, 0.01, 0.13), Vector3(i * 5.0, 0.03, ROAD_Z), "frame")


# ---------------------------------------------------------------- buildings

## Horizontal ribbon windows on one face. `axis` is the direction the face runs
## ("x" or "z"), `at` its plane, `out` which way it looks (+1 or -1).
func _ribbons(axis: String, at: float, out: float, from: float, to: float, floors: Array) -> void:
	var length := to - from
	var mid := (from + to) * 0.5
	var normal := Vector3(0, 0, out) if axis == "x" else Vector3(out, 0, 0)
	var right := Vector3.UP.cross(normal) * length
	var box := func(y: float, height: float, depth: float, extra: float, mat: String) -> void:
		var off := at + out * depth * 0.5
		if axis == "x":
			_b(Vector3(length + extra, height, depth), Vector3(mid, y, off), mat)
		else:
			_b(Vector3(depth, height, length + extra), Vector3(off, y, mid), mat)
	for f in floors:
		var y: float = 1.75 + float(f) * FLOOR_H
		var face := at + out * 0.04
		var centre := Vector3(mid, y, face) if axis == "x" else Vector3(face, y, mid)
		# Start each floor at a different pane so the rows don't repeat.
		_card("ribbon", centre, right, Vector3(0, 1.6, 0), normal, Rect2(float(f) * 0.375, 0, length / 12.0, 1))
		box.call(y + 0.95, 0.16, 0.55, 0.3, "cream")
		box.call(y - 0.85, 0.12, 0.22, 0.2, "cream_dark")
		var along := from
		while along <= to + 0.01:
			var p := Vector3(along, y, at + out * 0.14) if axis == "x" else Vector3(at + out * 0.14, y, along)
			_b(Vector3(0.36, 1.62, 0.28) if axis == "x" else Vector3(0.28, 1.62, 0.36), p, "cream")
			along += length / maxf(roundf(length / 4.5), 1.0)


## Air-conditioner unit and its drip stain pipe.
func _aircon(x: float, y: float, z: float, out: float) -> void:
	_b(Vector3(0.34, 0.55, 0.85), Vector3(x + out * 0.17, y, z), "frame")
	for k in 4:
		_b(Vector3(0.02, 0.04, 0.7), Vector3(x + out * 0.35, y - 0.16 + k * 0.11, z), "fence")
	_b(Vector3(0.04, y - 0.3, 0.04), Vector3(x + out * 0.05, (y - 0.3) * 0.5, z + 0.3), "fence")


func _roof_edge(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	_span(x0 - 0.2, x1 + 0.2, y, y + 0.25, z0 - 0.2, z1 + 0.2, "concrete")
	for side in [[x0, x1, z0, z0 + 0.25], [x0, x1, z1 - 0.25, z1], [x0, x0 + 0.25, z0, z1], [x1 - 0.25, x1, z0, z1]]:
		_span(side[0], side[1], y + 0.25, y + 1.0, side[2], side[3], "cream")


## The long four-storey wing on the right of the courtyard.
func _main_wing() -> void:
	var h := 4 * FLOOR_H
	_span(17.4, 36.3, 0, h, -31.0, 19.6, "cream", 1)
	_roof_edge(17.4, 36.3, -31.0, 19.6, h)
	_span(26.0, 35.5, h + 0.25, h + 3.2, -29.5, -18.0, "cream_dark")
	_ribbons("z", 17.4, -1.0, -15.0, 18.0, [0, 1, 2, 3])
	_ribbons("z", 36.3, 1.0, -29.0, 18.0, [0, 1, 2, 3])
	# Gable end on the street: mostly blank, one column of windows.
	for f in 4:
		var y := 1.75 + f * FLOOR_H
		_card("ribbon", Vector3(33.0, y, 19.64), Vector3(2.6, 0, 0), Vector3(0, 1.6, 0), Vector3(0, 0, 1),
			Rect2(f * 0.25, 0, 0.25, 1))
		_b(Vector3(3.0, 0.16, 0.5), Vector3(33.0, y + 0.92, 19.8), "cream")
	_label("בית הספר התיכון המקיף אורט", Vector3(24.8, 3.6, 19.68), 0.0, 0.55, Color(0.18, 0.18, 0.2))
	# Door and awning from the courtyard.
	_span(17.28, 17.42, 0, 2.6, 2.0, 5.0, "teal")
	_span(15.8, 17.4, 3.0, 3.15, 0.5, 6.5, "awning")
	for unit in [[0, -11.0], [1, -4.0], [1, 9.0], [2, -8.5], [2, 14.0], [3, 2.0], [0, 13.0]]:
		_aircon(17.4, 0.55 + int(unit[0]) * FLOOR_H + 0.1, unit[1], -1.0)
	for z in [-15.6, 18.8]:
		_span(17.22, 17.38, 0, h, z, z + 0.14, "fence")


## The wing across the courtyard, with the low one-storey strip in front of it.
func _west_wing() -> void:
	var h := 4 * FLOOR_H
	_span(-46.4, -28.6, 0, h, -31.0, 7.7, "cream", 1)
	_roof_edge(-46.4, -28.6, -31.0, 7.7, h)
	_span(-46.4, -27.0, 0, h - FLOOR_H, 7.7, 18.9, "cream", 1)
	_roof_edge(-46.4, -27.0, 7.7, 18.9, h - FLOOR_H)
	_ribbons("z", -28.6, 1.0, -29.0, 6.0, [1, 2, 3])
	_ribbons("z", -27.0, 1.0, 9.0, 18.0, [0, 1, 2])
	_ribbons("z", -46.4, -1.0, -29.0, 17.0, [0, 1, 2])
	_span(-28.6, -19.9, 0, 3.5, -27.5, 7.7, "cream", 1)
	_span(-28.8, -19.7, 3.5, 3.75, -27.7, 7.9, "concrete")
	_ribbons("z", -19.9, 1.0, -15.0, 6.0, [0])
	for unit in [[1, -20.0], [2, -6.0], [3, 2.0], [1, 4.0]]:
		_aircon(-28.6, 0.55 + int(unit[0]) * FLOOR_H + 0.1, unit[1], 1.0)


## The raised terrace opposite the street, with the lettering on its wall.
func _terrace_building() -> void:
	_span(-19.6, 17.4, 0, 3.8, -30.5, -16.2, "cream", 1)
	_span(-19.8, 17.4, 3.8, 3.98, -30.7, -16.0, "concrete")
	_label("רשת אורט לקידום החינוך המדעי והטכנולוגי", Vector3(-4.5, 2.85, -16.15), 0.0, 0.78, Color(0.12, 0.35, 0.38))
	# Window strip and railing on the edge of the terrace.
	var x := -19.4
	while x <= 17.2:
		_b(Vector3(0.09, 1.05, 0.09), Vector3(x, 4.5, -16.2), "teal")
		x += 0.45
	_span(-19.6, 17.4, 5.0, 5.1, -16.27, -16.13, "teal")
	# Hedge under the lettering.
	_span(-19.4, 6.5, 0, 1.9, -16.2, -15.4, "leaves", 1)
	# Entrance with a blue awning.
	_span(10.6, 14.6, 0, 2.7, -16.22, -16.1, "glass")
	for px in [10.6, 12.6, 14.6]:
		_span(px - 0.06, px + 0.06, 0, 2.7, -16.2, -16.02, "teal")
	_b(Vector3(7.2, 0.12, 2.0), Vector3(12.9, 3.0, -15.2), "awning")
	for i in 3:
		_span(9.8, 16.0, 0.0, 0.07 * (3 - i), -16.2, -15.3 + i * 0.35, "terracotta")
	# Tables and closed umbrellas upstairs.
	for tx in [-13.0, -5.0, 3.0, 11.0]:
		for tz in [-26.0, -20.5]:
			_b(Vector3(1.8, 0.1, 0.9), Vector3(tx + 1.4, 4.75, tz), "wood")
			_b(Vector3(1.6, 0.6, 0.12), Vector3(tx + 1.4, 4.35, tz), "wood")
		_cyl(0.05, 3.0, Vector3(tx, 5.5, -23.0), "fence")
		_cyl(0.32, 2.0, Vector3(tx, 6.3, -23.0), "frame", 0, 0.05)


# ---------------------------------------------------------------- courtyard

func _palm(x: float, z: float, height: float) -> void:
	_cyl(0.24, height, Vector3(x, height * 0.5, z), "trunk", 1, 0.17)
	for k in int(height / 0.45):
		_cyl(0.27 - k * 0.006, 0.09, Vector3(x, 0.3 + k * 0.45, z), "trunk")
	_cyl(0.19, 0.6, Vector3(x, height + 0.1, z), "trunk", 0, 0.3)
	var st := _tool("frond")
	for i in 14:
		var yaw := TAU * i / 14.0 + _rng.randf_range(-0.2, 0.2)
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var side := Vector3(out.z, 0, -out.x)
		var rise := 0.9 if i % 2 == 0 else 0.35
		var reach := _rng.randf_range(2.6, 3.4)
		var prev := Vector3(x, height + 0.3, z)
		for k in 4:
			var t := (k + 1) / 4.0
			var next := Vector3(x, height + 0.3, z) + out * reach * t + Vector3(0, rise * sin(t * PI) - 1.5 * t * t, 0)
			var w0 := 0.62 if k > 0 else 0.3
			var w1 := 0.62 if k < 3 else 0.15
			var n := (next - prev).cross(side).normalized()
			if n.y < 0:
				n = -n
			Geo.quad(st, [prev - side * w0, prev + side * w0, next + side * w1, next - side * w1], [n, n, n, n],
				[Vector2(0, 1.0 - k / 4.0), Vector2(1, 1.0 - k / 4.0), Vector2(1, 1.0 - t), Vector2(0, 1.0 - t)])
			prev = next
	_shadow(x, z, 2.6, 2.6)


## Ficus-like street tree: a trunk, three limbs and a crown of leaf cards.
func _broad_tree(x: float, z: float, size: float) -> void:
	_cyl(0.26, 3.0, Vector3(x, 1.5, z), "trunk", 1, 0.18)
	var crown := Vector3(x, 4.3, z)
	for k in 3:
		var yaw := TAU * k / 3.0 + 0.4
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.65)
		var limb := CylinderMesh.new()
		limb.bottom_radius = 0.14
		limb.top_radius = 0.06
		limb.height = 1.9
		limb.radial_segments = 6
		limb.rings = 0
		_add_mesh(Geo.plain(limb), Transform3D(basis, Vector3(x, 2.9, z) + basis * Vector3(0, 0.8, 0)), "trunk")
	var st := _tool("leaf_card")
	var radius := Vector3(size * 1.05, size * 0.72, size * 1.05)
	for i in int(14 + size * 9):
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.75, 1), _rng.randf_range(-1, 1)).normalized()
		var at := crown + dir * radius * _rng.randf_range(0.45, 1.0)
		var normal := (dir + Vector3(0, 0.45, 0)).normalized()
		var facing := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 1), _rng.randf_range(-1, 1)).normalized()
		var right := facing.cross(Vector3.UP if absf(facing.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := right.cross(facing)
		var span := _rng.randf_range(1.3, 2.0)
		var a := at - right * span * 0.5 + up * span * 0.5
		var b := at + right * span * 0.5 + up * span * 0.5
		var c := at + right * span * 0.5 - up * span * 0.5
		var d := at - right * span * 0.5 - up * span * 0.5
		Geo.quad(st, [a, b, c, d], [normal, normal, normal, normal],
			[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	_shadow(x, z, size * 2.6, size * 2.6)


func _pergola(x: float, z: float) -> void:
	for px in [-1.3, 1.3]:
		for pz in [-1.3, 1.3]:
			_cyl(0.07, 2.6, Vector3(x + px, 1.3, z + pz), "teal", FENCE_LAYER)
	for i in 9:
		_b(Vector3(3.2, 0.1, 0.2), Vector3(x, 2.68, z - 1.5 + i * 0.375), "wood")
	for px in [-1.3, 1.3]:
		_b(Vector3(0.12, 0.14, 3.0), Vector3(x + px, 2.58, z), "teal")
	_shadow(x, z, 4.0, 4.0)


func _courtyard() -> void:
	# Round planter with a palm, ringed by curved benches.
	var centre := Vector3(-1.7, 0, 1.0)
	_cyl(2.2, 0.45, centre + Vector3(0, 0.22, 0), "cream_dark", 1, -1.0, 20)
	_cyl(2.0, 0.06, centre + Vector3(0, 0.48, 0), "grass", 0, -1.0, 20)
	_palm(centre.x, centre.z, 4.6)
	for quarter in 4:
		var start := quarter * PI * 0.5 + PI * 0.12
		for i in 6:
			var a := start + i * 0.17
			_b(Vector3(0.82, 0.45, 0.5), centre + Vector3(cos(a) * 4.6, 0.24, sin(a) * 4.6),
				"cream", FENCE_LAYER, -a + PI * 0.5)
	# Painted court lines.
	for line in [[3.6, 3.7, -8.7, 11.6], [12.2, 12.3, -8.7, 11.6], [3.6, 12.3, -8.7, -8.6],
			[3.6, 12.3, 11.5, 11.6], [3.6, 12.3, 1.4, 1.5], [6.0, 9.9, -6.1, -6.0], [6.0, 6.1, -8.7, -6.0],
			[9.8, 9.9, -8.7, -6.0], [6.0, 9.9, 8.9, 9.0], [6.0, 6.1, 9.0, 11.6], [9.8, 9.9, 9.0, 11.6]]:
		_span(line[0], line[1], 0.02, 0.028, line[2], line[3], "frame")
	for z in [-11.6, 0.0, 7.3, 15.2]:
		_palm(15.6, z, 5.2 + _rng.randf_range(-0.5, 0.8))
	_palm(-18.3, -2.0, 5.6)
	_broad_tree(-12.8, 18.0, 2.8)
	_broad_tree(-3.0, 17.8, 2.3)
	_broad_tree(6.8, 16.2, 3.0)
	_pergola(-14.5, -9.5)
	_pergola(-14.5, 4.0)
	_pergola(-7.0, -10.5)
	# Flagpoles by the entrance.
	for i in 3:
		var fx := 5.4 + i * 1.7
		_cyl(0.06, 7.0, Vector3(fx, 3.5, -14.6), "fence", FENCE_LAYER)
		_b(Vector3(1.1, 0.75, 0.03), Vector3(fx + 0.6, 6.55, -14.6), "frame")
		for stripe in [6.78, 6.32]:
			_b(Vector3(1.1, 0.1, 0.045), Vector3(fx + 0.6, stripe, -14.6), "flag_blue")
		_b(Vector3(0.24, 0.24, 0.05), Vector3(fx + 0.6, 6.55, -14.6), "flag_blue")
	# Potted bougainvillea.
	for pot in [[-9.0, -13.5], [1.5, -13.8], [8.6, -12.0], [-17.0, 9.0]]:
		_cyl(0.3, 0.6, Vector3(pot[0], 0.3, pot[1]), "terracotta", FENCE_LAYER, 0.45)
		for i in 5:
			_ball(0.32, Vector3(pot[0] + _rng.randf_range(-0.35, 0.35), 0.95 + _rng.randf_range(-0.2, 0.35),
				pot[1] + _rng.randf_range(-0.35, 0.35)), "flower")


## A plain court, as it was before today's coloured surfaces, south-east of the
## buildings. Its exact distance and size are assumptions.
func _sports_court() -> void:
	_span(-78.0, -50.0, 0.0, 0.02, -34.0, 8.0, "asphalt")
	var mid_x := -64.0
	var mid_z := -13.0
	var x0 := mid_x - 8.0
	var x1 := mid_x + 8.0
	var z0 := mid_z - 14.0
	var z1 := mid_z + 14.0
	for line in [[x0, x1, z0, z0], [x0, x1, z1, z1], [x0, x0, z0, z1], [x1, x1, z0, z1], [x0, x1, mid_z, mid_z],
			[mid_x - 2.4, mid_x - 2.4, z0, z0 + 5.8], [mid_x + 2.4, mid_x + 2.4, z0, z0 + 5.8],
			[mid_x - 2.4, mid_x + 2.4, z0 + 5.8, z0 + 5.8], [mid_x - 2.4, mid_x - 2.4, z1 - 5.8, z1],
			[mid_x + 2.4, mid_x + 2.4, z1 - 5.8, z1], [mid_x - 2.4, mid_x + 2.4, z1 - 5.8, z1 - 5.8]]:
		_span(line[0] - 0.05, line[1] + 0.05, 0.02, 0.03, line[2] - 0.05, line[3] + 0.05, "frame")
	for end in [[z0 - 0.8, 1.0], [z1 + 0.8, -1.0]]:
		var pz: float = end[0]
		var inward: float = end[1]
		_cyl(0.1, 3.3, Vector3(mid_x, 1.65, pz), "fence", 1)
		_b(Vector3(0.08, 0.08, 0.9), Vector3(mid_x, 3.2, pz + inward * 0.45), "fence")
		_b(Vector3(1.8, 1.05, 0.08), Vector3(mid_x, 3.35, pz + inward * 0.95), "frame")
		_b(Vector3(0.45, 0.05, 0.45), Vector3(mid_x, 3.05, pz + inward * 1.22), "terracotta")
	# Low chain fence on three sides, open towards the school.
	for run in [[-78.0, -78.0, -34.0, 8.0], [-78.0, -50.0, -34.0, -34.0], [-78.0, -50.0, 8.0, 8.0]]:
		var along_x: bool = run[2] == run[3]
		var from: float = run[0] if along_x else run[2]
		var to: float = run[1] if along_x else run[3]
		var t := from
		while t <= to + 0.01:
			_cyl(0.05, 2.2, Vector3(t if along_x else run[0], 1.1, run[2] if along_x else t), "fence")
			t += 2.0
		_span(run[0] - 0.03, run[1] + 0.03, 2.17, 2.23, run[2] - 0.03, run[3] + 0.03, "fence")
		var mid := Vector3((run[0] + run[1]) * 0.5, 1.15, (run[2] + run[3]) * 0.5)
		var length := to - from
		var across := Vector3(length, 0, 0) if along_x else Vector3(0, 0, length)
		_card("chain", mid, across, Vector3(0, 2.0, 0), Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0),
			Rect2(0, 0, length / 0.6, 2.0 / 0.6))
		var shape := BoxShape3D.new()
		shape.size = Vector3(absf(run[1] - run[0]) + 0.2, 2.2, absf(run[3] - run[2]) + 0.2)
		_solid(shape, Transform3D(Basis(), Vector3((run[0] + run[1]) * 0.5, 1.1, (run[2] + run[3]) * 0.5)), FENCE_LAYER)


# ---------------------------------------------------------------- street side

func _fence_run(x0: float, x1: float, z: float) -> void:
	_span(x0, x1, 0, 0.35, z - 0.12, z + 0.12, "concrete")
	var x := x0
	while x <= x1:
		_b(Vector3(0.05, 1.75, 0.05), Vector3(x, 1.2, z), "fence")
		x += 0.24
	_span(x0, x1, 1.88, 1.94, z - 0.04, z + 0.04, "fence")
	_span(x0, x1, 0.55, 0.61, z - 0.04, z + 0.04, "fence")
	var shape := BoxShape3D.new()
	shape.size = Vector3(x1 - x0, 2.0, 0.2)
	_solid(shape, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, 1.0, z)), FENCE_LAYER)


func _fence_and_gate() -> void:
	_fence_run(-82.0, -22.6, 21.4)
	_fence_run(-16.4, 62.0, 21.4)
	for x in [-22.6, -16.4]:
		_span(x - 0.25, x + 0.25, 0, 2.6, 21.15, 21.65, "cream", 1)
	# Gate leaf standing open.
	for i in 12:
		_b(Vector3(0.05, 1.8, 0.05), Vector3(-22.55, 1.0, 21.1 - i * 0.24), "teal")
	_span(-22.58, -22.52, 1.9, 1.96, 18.4, 21.15, "teal")
	_b(Vector3(3.4, 0.7, 0.1), Vector3(-13.9, 2.35, 21.5), "sign_blue")
	_label("אורט ביאליק", Vector3(-13.9, 2.35, 21.57), 0.0, 0.5)
	_street_sign("ניר עם", -10.0, 24.9)
	_street_sign("חרמון", -27.0, 35.2)


func _street_sign(text: String, x: float, z: float) -> void:
	_cyl(0.06, 2.9, Vector3(x, 1.45, z), "teal", FENCE_LAYER)
	_b(Vector3(1.5, 0.45, 0.07), Vector3(x, 2.95, z), "sign_dark")
	_label(text, Vector3(x, 2.95, z + 0.05), 0.0, 0.32)
	_label(text, Vector3(x, 2.95, z - 0.05), PI, 0.32)


## Saloons of the period, parked along the school side.
func _parked_cars() -> void:
	var paints := ["car_white", "car_blue", "car_beige", "car_green", "car_white"]
	var wheel := CarMesh.wheel()
	var i := 0
	for x in [-38.0, -31.0, 1.5, 9.5, 16.0, 22.0, 28.0, 38.0, 45.0]:
		var place := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.0, 26.9))
		var parts := CarMesh.body(paints[i % paints.size()])
		for key in parts:
			_add_mesh(parts[key], place, key)
		for wx in [-CarMesh.WHEEL_X, CarMesh.WHEEL_X]:
			for wz in [-CarMesh.WHEEL_Z, CarMesh.WHEEL_Z]:
				for key in wheel:
					_add_mesh(wheel[key], place * Transform3D(Basis(), Vector3(wx, CarMesh.WHEEL_R, wz)), key)
		_shadow(x, 26.9, 5.4, 2.8, 0.035)
		var shape := BoxShape3D.new()
		shape.size = Vector3(4.2, 1.4, 1.8)
		_solid(shape, Transform3D(Basis(), Vector3(x, 0.8, 26.9)), 1)
		i += 1


## Wooden poles and sagging wires along the far pavement.
func _power_lines() -> void:
	var xs := [-74.0, -52.0, -30.0, -8.0, 14.0, 36.0, 58.0]
	for i in xs.size():
		var x: float = xs[i]
		_cyl(0.14, 8.0, Vector3(x, 4.0, 36.6), "wood", FENCE_LAYER, 0.1)
		_b(Vector3(0.1, 0.1, 1.5), Vector3(x, 7.7, 36.6), "wood")
		if i + 1 < xs.size():
			var span: float = xs[i + 1] - x
			for dz in [-0.65, 0.0, 0.65]:
				for k in 6:
					var t0 := k / 6.0
					var t1 := (k + 1) / 6.0
					var a := Vector3(x + span * t0, 7.75 - sin(t0 * PI) * 0.45, 36.6 + dz)
					var c := Vector3(x + span * t1, 7.75 - sin(t1 * PI) * 0.45, 36.6 + dz)
					var run := c - a
					_add_mesh_box(Vector3(run.length(), 0.025, 0.025), Basis(Vector3.BACK, atan2(run.y, run.x)),
						(a + c) * 0.5, "cable")


## Placeholders across the street: low blocks with shutters and solar heaters.
func _surroundings() -> void:
	_span(-82, 62, 0, 1.3, 37.2, 38.0, "leaves", 1)
	var x := -73.0
	for n in 7:
		var width := 13.0 + (n % 3) * 2.0
		var h := FLOOR_H * (2 + n % 2)
		_span(x - width * 0.5, x + width * 0.5, 0, h, 42.0, 50.0, "cream_dark" if n % 2 == 0 else "cream")
		_card("house", Vector3(x, h * 0.5, 41.97), Vector3(-width, 0, 0), Vector3(0, h, 0), Vector3(0, 0, -1),
			Rect2(0, 0, width / 6.0, h / (FLOOR_H * 2.0)))
		_span(x - width * 0.5 - 0.2, x + width * 0.5 + 0.2, h, h + 0.2, 41.8, 50.2, "concrete")
		for k in 3:
			var hx := x - width * 0.3 + k * width * 0.3
			_add_mesh_box(Vector3(1.5, 0.08, 1.9), Basis(Vector3.RIGHT, -0.62), Vector3(hx, h + 0.85, 43.6), "panel")
			_cyl(0.34, 1.5, Vector3(hx, h + 1.55, 44.6), "frame")
		x += 21.0
	for tx in [-55, -41, -22, -2, 19, 40, 55]:
		_broad_tree(tx, 39.6, 1.8)
		_broad_tree(tx + 6, -72.0, 2.6)
	_power_lines()


func _bounds_walls() -> void:
	for x in [-82.5, 62.5]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(1, 8, 80)
		_solid(shape, Transform3D(Basis(), Vector3(x, 4, 2)), 1)
	for z in [-36.5, 40.0]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(146, 8, 1)
		_solid(shape, Transform3D(Basis(), Vector3(-10, 4, z)), 1)
