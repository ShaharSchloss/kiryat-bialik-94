extends "res://scripts/world_builder.gd"
## ORT Kiryat Bialik campus, blocked out by hand for 1992-1995.
##
## The layout follows a top-down photo of the campus; heights, colours and
## details follow ground photos. Sizes are ESTIMATES: the scale comes from the
## length of the parked cars in the top-down photo (about 0.145 m per pixel).
## Nothing is surveyed. Compass, read from a current satellite view: the front
## street is Nir Am and lies north-east (+Z); -Z is south-west, -X is south-east,
## +X is north-west. The sports ground is south-west; its place is an estimate.
## Beyond the campus fence and street everything is a placeholder.
## Geometry is merged into one mesh per material to keep draw calls low.

const Geo := preload("res://scripts/geo.gd")
const CarMesh := preload("res://scripts/car_mesh.gd")
const TwoWheelers := preload("res://scripts/two_wheelers.gd")
const Fleet := preload("res://scripts/fleet.gd")

const FLOOR_H := 3.4
const FENCE_LAYER := 16  # blocks people and cars, not the camera
## Desks stand three abreast; the first row this far from the blackboard's end
## of the room, the next ones this far apart.
const DESK_FIRST := 3.3
const DESK_GAP := 1.8
const FENCE_Z := 24.9  # front fence; students pass between it and the buildings
const SIDE_FENCE_X := 68.0  # north-west fence, along HaGalil street
const SIDEWALK_Z := 27.0
const ROAD_Z := 33.5
const CARS_Z := 30.4
const UPPER := FLOOR_H  # first floor and terrace level
## Football ground, built around (0, 0) with its long side along X and the stands
## on +Z, then placed by FIELD: long side along world Z, stands towards the school.
## Proportions come from today's aerial photo of the school's track.
## The two buildings that can be walked through. Seen from inside, only their
## doorways and the bridge look out, so with none of those on screen nothing
## outside has to be drawn (see set_inside).
const INSIDE := {
	"200": {"box": AABB(Vector3(17.8, -4.0, -30.6), Vector3(18.3, 17.6, 49.8)), "openings": [
		AABB(Vector3(17.4, 0.0, -15.2), Vector3(0.4, 2.7, 2.6)), AABB(Vector3(17.4, 3.4, -23.0), Vector3(0.4, 2.6, 2.4)),
		AABB(Vector3(36.0, 3.4, -22.0), Vector3(0.4, 2.6, 3.5))]},
	"100": {"box": AABB(Vector3(49.4, -4.0, -27.6), Vector3(13.6, 10.8, 46.8)), "openings": [
		AABB(Vector3(49.0, 0.0, -5.8), Vector3(0.4, 2.5, 2.0)), AABB(Vector3(49.0, 3.4, -22.0), Vector3(0.4, 2.8, 3.5))]},
}
const Hood := preload("res://scripts/neighbourhood.gd")
const Basketball := preload("res://scripts/basketball.gd")
const Sabinia := preload("res://scripts/sabinia.gd")
const PITCH := Vector2.ZERO
const FIELD := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(-88.0, 0, -127.0))
const PITCH_S := 28.5
const TRACK_IN := 23.0
const TRACK_OUT := 28.5

var spawn_player := Vector3(-19.5, 0.2, 27.5)
var spawn_car := Vector3(-15.0, 0.1, 33.7)
var spawn_yaw := 0.0
var car_yaw := PI * 0.5

## Footprints [x0, x1, z0, z1] for the on-screen radar.
var map_blocks := [[17.4, 36.3, -31.0, 19.6], [-37.0, -19.9, -21.0, 22.0],
	[-19.6, 17.4, -30.5, -16.2], [49.0, 63.0, -28.0, 19.6],
	[36.3, 49.0, -22.0, -18.5], [-70.0, -40.0, 9.0, 22.0], [-52.0, -41.0, -20.0, 9.0], [-40.0, -37.0, 14.0, 20.0],
	[-38.0, -20.0, -37.0, -23.0], [-71.0, -55.5, -45.0, -15.0],
	[-53.0, -49.8, -119.0, -87.0], [-53.0, -46.6, -159.0, -123.0]]
var map_roads := [[-77.7, 80.0, 29.3, 37.7]]
var map_fences := [[-72.0, FENCE_Z, -22.6, FENCE_Z], [-16.4, FENCE_Z, 38.0, FENCE_Z], [43.5, FENCE_Z, SIDE_FENCE_X, FENCE_Z],
	[SIDE_FENCE_X, FENCE_Z, SIDE_FENCE_X, -36.0]]
## Named places for the full map: [label, x, z].
var map_places := [["שער ראשי", -19.5, 24.9], ["שער צפון-מערבי", 40.7, 24.9], ["אופנועים", 52.0, 27.0],
	["אופניים", 28.0, 27.0], ["מרפסת", -1.0, -23.0], ["חצר", -6.0, 4.0], ["כדורסל", -23.0, -113.0],
	["בניין 200", 27.0, -5.0], ["בניין 100", 56.0, -5.0], ["גשר", 42.6, -24.5], ["חדר מורים והנהלה", 8.0, -19.0], ["ניר עם", -34.0, 33.5],
	["בניין 300", -28.5, 1.0], ["בניין 400", -52.0, 14.0], ["בית התלמיד", -24.0, -10.0], ["מגרש כדורגל", -88.0, -127.0], ["טריבונה", -50.0, -127.0]]
var map_court := [-37.0, -9.0, -134.0, -92.0]
## Street names north-east of the school, for the neighbourhood's own map.
var hood_places := []
## Rounded shapes for the maps: [outline, colour], outermost first.
var map_ovals := []
## Parked cars, motorcycles and scooters: {kind, paint, pos, yaw, ...}.
var map_vehicles: Array = []

var _tools := {}
## Materials that take the ground shading map.
var _surfaces: Array[ShaderMaterial] = []
## Non-empty while building an interior: its meshes are only drawn from nearby.
var _zone := ""
var _colliders := {}
var _unit_box: ArrayMesh
var _rng := RandomNumberGenerator.new()
var _hood: RefCounted
var _sabinia: RefCounted
## The house blocks across Nir Am, whose shadows are only drawn out among them.
var _street_blocks: Array[MeshInstance3D] = []
var _street_shadows := false
var _flags: Array[MeshInstance3D] = []
var _sun: DirectionalLight3D
const SUN_YAW := 38.0


func build() -> void:
	_rng.seed = 94
	_materials()
	_campus_materials()
	_daylight()
	_ground()
	_street()
	_main_wing()
	_west_wing()
	_building_100()
	_bridge()
	_fourth_row()
	_bridge_300_400()
	_south_blocks()
	_terrace_building()
	_courtyard()
	_sports_court()
	_stadium()
	_benches()
	_fence_and_gate()
	_two_wheelers()
	_parked_cars()
	_surroundings()
	_dressing()
	_commit()
	_bake_ground_shade(Rect2(-200.0, -200.0, 320.0, 688.0), _surfaces)
	var ground := Sabinia.FRAME * AABB(Vector3(-86, 0, -40), Vector3(174, 1, 104))
	_bake_ground_shade(Rect2(ground.position.x, ground.position.z, ground.size.x, ground.size.z), _sabinia.surfaces)
	_bounds_walls()


# ---------------------------------------------------------------- materials

## A world-mapped surface; see shaders/world.gdshader.
func _image(file: String, tile_m: float, rough := 0.95, tint := Color.WHITE, grime := 0.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://textures/%s.png" % file))
	m.set_shader_parameter("macro_tex", load("res://textures/clouds.png"))
	m.set_shader_parameter("tile", tile_m)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("grime", grime)
	_surfaces.append(m)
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
	_mats["cream"] = _image("wall_white", 7.0, 0.95, Color(0.95, 0.92, 0.86), 0.9)
	_mats["cream_dark"] = _image("wall_tan", 6.0, 0.95, Color(1.0, 0.97, 0.92), 0.9)
	_mats["concrete"] = _image("concrete", 2.4, 0.95, Color(1.0, 1.0, 1.0), 0.9)
	_mats["asphalt"] = _image("asphalt", 6.0, 0.9, Color(1.0, 1.0, 1.02), 0.8)
	_mats["pavers"] = _image("sidewalk", 2.0, 0.95, Color(0.98, 0.96, 0.94), 0.8)
	_mats["herring"] = _image("herringbone", 3.2, 0.95, Color(0.95, 0.93, 0.92), 0.9)
	_mats["soil"] = _image("dry_ground", 8.0, 1.0, Color(1.0, 0.96, 0.88), 1.0)
	_mats["leaves"] = _image("hedge", 1.3, 1.0, Color(0.58, 0.62, 0.52), 0.5)
	_mats["trunk"] = _image("bark", 0.9, 1.0, Color(1.0, 0.98, 0.95), 0.3)
	_mats["leaf_card"] = _foliage("leaves_card")
	_mats["frond"] = _foliage("palm_frond")
	_mats["frond"].set_shader_parameter("tint", Vector3(0.86, 0.74, 0.80))
	_mats["bougain"] = _foliage("bougain")
	_mats["tuft"] = _foliage("tuft")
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
	_mats["mirror"] = _flat(Color(0.66, 0.71, 0.72), 0.12, 0.35)
	_mats["frame"] = _flat(Color(0.88, 0.87, 0.82), 0.6)
	_mats["teal"] = _flat(Color(0.09, 0.40, 0.42), 0.45, 0.4)
	_mats["fence"] = _flat(Color(0.46, 0.48, 0.50), 0.4, 0.7)
	_mats["wood"] = _image("bark", 0.6, 0.9, Color(1.0, 0.72, 0.55), 0.3)
	_mats["wood"].set_shader_parameter("glow", Color(0.42, 0.38, 0.34))
	_mats["awning"] = _flat(Color(0.16, 0.34, 0.62), 0.7)
	_mats["flower"] = _flat(Color(0.82, 0.12, 0.42), 0.9)
	_mats["terracotta"] = _flat(Color(0.58, 0.28, 0.16), 0.9)
	_mats["court_key"] = _flat(Color(0.40, 0.17, 0.13), 0.95)
	_mats["stream"] = _flat(Color(0.17, 0.27, 0.24), 0.25)
	_mats["grass"] = _image("turf", 2.6, 1.0, Color(0.9, 0.9, 0.8))
	_mats["sign_dark"] = _flat(Color(0.05, 0.05, 0.07), 0.6)
	_mats["flag_blue"] = _flat(Color(0.04, 0.16, 0.60), 0.8)
	_mats["panel"] = _flat(Color(0.08, 0.10, 0.18), 0.12, 0.7)
	_mats["cable"] = _flat(Color(0.07, 0.07, 0.08), 0.8)
	_mats.merge(CarMesh.materials())
	_mats["terrazzo"] = _image("terrazzo", 1.2, 0.6, Color(0.92, 0.90, 0.86), 0.5)
	_mats["terrazzo"].set_shader_parameter("glow", Color(0.66, 0.60, 0.52))
	# Indoors the sun is blocked, so the paint gets a little light of its own.
	_mats["board"] = _flat(Color(0.08, 0.24, 0.17), 0.8)
	_mats["board"].emission_enabled = true
	_mats["board"].emission = Color(0.02, 0.07, 0.05)
	_mats["pitch"] = _image("turf", 11.0, 1.0, Color(0.92, 0.90, 0.80), 1.0)
	_mats["track"] = _image("asphalt", 4.0, 0.95, Color(0.95, 0.82, 0.72))
	_mats["bench_red"] = _flat(Color(0.70, 0.05, 0.04), 0.5)
	_mats["bench_red"].emission_enabled = true
	_mats["bench_red"].emission = Color(0.05, 0.0, 0.0)
	for entry in [["int_wall", Color(0.80, 0.77, 0.66)], ["int_dado", Color(0.34, 0.50, 0.46)],
			["int_door", Color(0.42, 0.26, 0.15)], ["club_red", Color(0.66, 0.10, 0.09)],
			["club_blue", Color(0.10, 0.24, 0.58)], ["club_yellow", Color(0.90, 0.66, 0.08)],
			["club_green", Color(0.12, 0.46, 0.24)], ["club_grey", Color(0.22, 0.22, 0.24)],
			["club_wood", Color(0.52, 0.33, 0.16)], ["tv_screen", Color(0.34, 0.56, 0.78)]]:
		var m := _flat(entry[1], 0.9)
		m.emission_enabled = true
		# (warm, so that the blue of the sky outside does not grey it)
		m.emission = (entry[1] as Color) * Color(0.66, 0.60, 0.50)
		_mats[entry[0]] = m


## A clear summer noon: a high white sun, blue in the shadows, haze only far off.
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
			env.ambient_light_color = Color(0.56, 0.64, 0.78)
			env.ambient_light_energy = 0.80
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			env.tonemap_exposure = 1.0
			env.fog_light_color = Color(0.70, 0.80, 0.90)
			env.fog_density = 0.0022
			env.fog_sky_affect = 0.0
			env.adjustment_enabled = true
			env.adjustment_saturation = 1.06
			env.adjustment_contrast = 1.10
		elif child is DirectionalLight3D:
			_sun = child
			child.rotation = Vector3(deg_to_rad(-46.0), deg_to_rad(SUN_YAW), 0)
			child.light_color = Color(1.0, 0.965, 0.89)
			child.light_energy = 1.28
			# One shadow pass instead of two: far fewer draw calls on phones.
			child.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			child.directional_shadow_max_distance = 45.0


# ---------------------------------------------------------------- batching

## Some parts are laid out in a frame of their own and moved as a whole.
func _frame_of(zone: String) -> Transform3D:
	if zone.begins_with("field|"):
		return FIELD
	return Sabinia.FRAME if zone.begins_with("sab") else Transform3D.IDENTITY


func _tool(mat: String) -> SurfaceTool:
	var key := _zone + mat
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
	return _tools[key]


func _add_mesh(mesh: Mesh, xform: Transform3D, mat: String) -> void:
	_tool(mat).append_from(mesh, 0, xform)


func _solid(shape: Shape3D, xform: Transform3D, layer: int) -> void:
	xform = _frame_of(_zone) * xform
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


## A flag that waves: its own mesh, moved by the shader.
func _flag(at: Vector3) -> void:
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(1.1, 0.8)
	cloth.subdivide_width = 18
	cloth.subdivide_depth = 3
	var wind := ShaderMaterial.new()
	wind.shader = preload("res://shaders/flag.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = cloth
	mi.material_override = wind
	mi.position = at
	mi.custom_aabb = AABB(Vector3(-0.6, -0.55, -0.2), Vector3(1.2, 1.1, 0.4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	add_child(mi)
	_flags.append(mi)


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
		mi.material_override = _mats[(mat as String).get_slice("|", (mat as String).get_slice_count("|") - 1)]
		mi.name = "Batch_" + (mat as String).replace("|", "_")
		# "field|" is only split off so it is skipped when looking the other way.
		mi.transform = _frame_of(mat)
		if (mat as String).begins_with("hood"):
			# The streets come in bands, dropped once the haze has taken them.
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if (mat as String).begins_with("hoodfine"):
				mi.visibility_range_end = 150.0
			elif not (mat as String).begins_with("hoodfar"):
				mi.visibility_range_end = 260.0
				_street_blocks.append(mi)
		elif (mat as String).begins_with("sab"):
			# Only the buildings themselves throw shadows, not every window bar.
			if not (mat as String).begins_with("sab|"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif "|" in (mat as String) and not (mat as String).begins_with("field|") \
				and not (mat as String).begins_with("shell"):
			mi.visibility_range_end = 45.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_tools.clear()


var _inside := ""
var _left_out: Array[GeometryInstance3D] = []


## `building` is the one the camera is shut inside ("" out in the open): all
## that is not part of it is left out until the view opens again.
func set_inside(building: String) -> void:
	if building == _inside:
		return
	_inside = building
	for node in _left_out:
		node.visible = true
	_left_out.clear()
	if building == "":
		return
	var box: AABB = (INSIDE[building].box as AABB).grow(0.7)
	for child in get_children():
		var node := child as GeometryInstance3D
		if node == null or not node.visible:
			continue
		var named := String(node.name)
		if named.begins_with("Batch_"):
			# The shells of both stay: they also keep the sun out.
			if named.begins_with("Batch_in" + building) or named.begins_with("Batch_shell"):
				continue
		elif box.has_point(node.global_transform * node.get_aabb().get_center()):
			continue
		node.visible = false
		_left_out.append(node)


## Sabinia has the sun over the street, as in the afternoon: from where it stands
## over the school its tower would keep the whole plaza in the shade.
func set_sun(in_sabinia: bool) -> void:
	_sun.rotation.y = Sabinia.YAW + deg_to_rad(-154.0) if in_sabinia else deg_to_rad(SUN_YAW)
	_sun.reset_physics_interpolation()


## A shadow pass over the house blocks is only worth its cost from among them.
func set_street_shadows(on: bool) -> void:
	if on == _street_shadows:
		return
	_street_shadows = on
	for mi in _street_blocks:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- ground

## Darkening where things stand on the ground, painted once into a top-down map
## from the solid shapes. It costs one texture read per pixel at run time.
func _bake_ground_shade(area: Rect2, surfaces: Array[ShaderMaterial]) -> void:
	var cell := 0.4
	var w := int(area.size.x / cell)
	var h := int(area.size.y / cell)
	var map := PackedByteArray()
	map.resize(w * h)
	for layer in [1, FENCE_LAYER]:
		if not _colliders.has(layer):
			continue
		for col in _colliders[layer].get_children():
			var shape: Shape3D = col.shape
			var xform: Transform3D = col.transform
			var half := Vector3.ZERO
			if shape is BoxShape3D:
				half = (shape as BoxShape3D).size * 0.5
			elif shape is CylinderShape3D:
				var r := (shape as CylinderShape3D).radius
				half = Vector3(r, (shape as CylinderShape3D).height * 0.5, r)
			else:
				continue
			var top := xform.origin.y + half.y
			if absf(xform.basis.y.y) < 0.99 or xform.origin.y - half.y > 0.6 or top < 0.3:
				continue
			var ax := Vector2(xform.basis.x.x, xform.basis.x.z)
			var az := Vector2(xform.basis.z.x, xform.basis.z.z)
			var reach := clampf(top * 0.6, 0.35, 1.7)
			var strength := 0.95 if top > 2.0 else 0.75
			if minf(half.x, half.z) < 0.16:
				strength *= 0.6
			var centre := Vector2(xform.origin.x, xform.origin.z)
			var ex := absf(ax.x) * half.x + absf(az.x) * half.z + reach
			var ez := absf(ax.y) * half.x + absf(az.y) * half.z + reach
			var x0 := maxi(0, int((centre.x - ex - area.position.x) / cell))
			var x1 := mini(w - 1, int((centre.x + ex - area.position.x) / cell))
			var z0 := maxi(0, int((centre.y - ez - area.position.y) / cell))
			var z1 := mini(h - 1, int((centre.y + ez - area.position.y) / cell))
			for j in range(z0, z1 + 1):
				var dz := area.position.y + (j + 0.5) * cell - centre.y
				for i in range(x0, x1 + 1):
					var dx := area.position.x + (i + 0.5) * cell - centre.x
					var ox := maxf(absf(dx * ax.x + dz * ax.y) - half.x, 0.0)
					var oz := maxf(absf(dx * az.x + dz * az.y) - half.z, 0.0)
					var near := 1.0 - sqrt(ox * ox + oz * oz) / reach
					if near <= 0.0:
						continue
					var value := int(255.0 * strength * near * near)
					if value > map[j * w + i]:
						map[j * w + i] = value
	var image := Image.create_from_data(w, h, false, Image.FORMAT_R8, map)
	var texture := ImageTexture.create_from_image(image)
	for m in surfaces:
		m.set_shader_parameter("ao_tex", texture)
		m.set_shader_parameter("ao_rect", Vector4(area.position.x, area.position.y, w * cell, h * cell))


## Where the ground is left open for the two underground shelters (x, z).
const HOLES := [Rect2(21.4, -30.6, 10.9, 10.6), Rect2(53.36, -27.6, 9.64, 8.4)]


## `whole` (x, z) without the holes, as a list of rectangles.
static func _around(whole: Rect2) -> Array[Rect2]:
	var pieces: Array[Rect2] = [whole]
	for hole in HOLES:
		var next: Array[Rect2] = []
		for piece in pieces:
			var cut: Rect2 = piece.intersection(hole)
			if not cut.has_area():
				next.append(piece)
				continue
			for part in [Rect2(piece.position.x, piece.position.y, cut.position.x - piece.position.x, piece.size.y),
					Rect2(cut.end.x, piece.position.y, piece.end.x - cut.end.x, piece.size.y),
					Rect2(cut.position.x, piece.position.y, cut.size.x, cut.position.y - piece.position.y),
					Rect2(cut.position.x, cut.end.y, cut.size.x, piece.end.y - cut.end.y)]:
				if part.size.x > 0.001 and part.size.y > 0.001:
					next.append(part)
		pieces = next
	return pieces


func _ground() -> void:
	for piece in _around(Rect2(-210, -200, 340, 705)):
		_span(piece.position.x, piece.end.x, -1.0, 0.0, piece.position.y, piece.end.y, "soil", 1)
	# Courtyard, gate path and the passages inside the fences.
	_span(-28.6, 17.4, 0.0, 0.02, -16.2, FENCE_Z, "herring")
	_span(-72, -28.6, 0.0, 0.015, 18.9, FENCE_Z, "concrete")
	_span(17.4, SIDE_FENCE_X, 0.0, 0.016, 19.6, FENCE_Z, "pavers")
	for piece in _around(Rect2(36.3, -36, SIDE_FENCE_X - 36.3, 55.6)):
		_span(piece.position.x, piece.end.x, 0.0, 0.016, piece.position.y, piece.end.y, "pavers")
	_span(SIDE_FENCE_X, 72, 0.0, 0.012, -36, FENCE_Z, "concrete")


func _street() -> void:
	_curb_strip(Vector3(145, 0.12, 4.0), Vector3(-0.5, 0.06, SIDEWALK_Z), "pavers")
	_curb_strip(Vector3(145, 0.14, 0.3), Vector3(-0.5, 0.07, 29.15), "curb_red")
	_span(-74.2, 80, 0.0, 0.02, 29.3, 37.7, "asphalt")
	# The far pavement, broken where the side streets come out.
	for run in [[-73.8, -7.4], [-0.6, 73.6]]:
		var length: float = run[1] - run[0]
		var x: float = (run[0] + run[1]) * 0.5
		_curb_strip(Vector3(length, 0.14, 0.3), Vector3(x, 0.07, 37.85), "curb_blue")
		_curb_strip(Vector3(length, 0.12, 2.6), Vector3(x, 0.06, 39.3), "pavers")
	for i in range(-14, 15):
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
	# Solar water heaters, aerials and a few vents.
	var z := z0 + 3.0
	while z < z1 - 3.0:
		var x := lerpf(x0, x1, _rng.randf_range(0.2, 0.8))
		_add_mesh_box(Vector3(1.9, 0.08, 1.4), Basis(Vector3.BACK, 0.62), Vector3(x, y + 0.95, z), "panel")
		_b(Vector3(0.1, 0.9, 0.1), Vector3(x - 0.55, y + 0.65, z), "fence")
		_add_mesh_box(Vector3(0.62, 0.62, 1.5), Basis(), Vector3(x - 0.95, y + 1.55, z), "frame")
		_cyl(0.035, _rng.randf_range(1.8, 3.4), Vector3(lerpf(x0, x1, _rng.randf()), y + 1.9, z + 2.0), "cable", 0, -1.0, 5)
		_b(Vector3(0.9, 0.5, 0.9), Vector3(lerpf(x0, x1, _rng.randf_range(0.15, 0.85)), y + 0.5, z + 3.5), "concrete")
		z += 7.5


## Building 200, on the right of the courtyard: four walkable floors with a
## corridor, stairs, classrooms and toilets; the first floor opens onto the
## terrace. Room numbers and the inner layout are invented.
func _main_wing() -> void:
	var h := 4 * FLOOR_H
	_zone = "shell|"
	_roof_edge(17.4, 36.3, -31.0, 19.6, h)
	_span(26.0, 35.5, h + 0.25, h + 3.2, -29.5, -18.0, "cream_dark")
	# The solid parts: back of the wing, and the blocks between the open rooms.
	_span(32.0, 36.3, 0, h, -18.5, 19.6, "cream", 1)
	_span(24.0, 32.0, 0, h, -18.5, -16.0, "cream", 1)
	for x in [[24.0, 32.0], [32.0, 36.3]]:
		_span(x[0], x[1], 0, h, -31.0, -22.0, "cream", 1)
		_span(x[0], x[1], 0, UPPER, -22.0, -18.5, "cream", 1)
		_span(x[0], x[1], 2 * FLOOR_H, h, -22.0, -18.5, "cream", 1)
	_span(24.0, 32.0, 0, h, -4.0, -3.0, "cream", 1)
	_span(30.0, 32.0, 0, h, -3.0, 4.2, "cream", 1)
	_span(24.0, 32.0, 0, h, 4.2, 19.6, "cream", 1)
	_span(17.4, 24.0, 0, h, 19.2, 19.6, "cream", 1)
	_span(17.4, 24.0, 0, h, -31.0, -30.6, "cream", 1)
	_span(17.4, 32.0, h - 0.04, h, -31.0, 19.6, "concrete")
	# Courtyard wall: the entrance by the corner and the terrace door upstairs.
	_span(17.4, 17.8, 0, UPPER, -30.6, -15.2, "cream", 1)
	_span(17.4, 17.8, 0, UPPER, -12.6, 19.2, "cream", 1)
	_span(17.4, 17.8, 2.7, UPPER, -15.2, -12.6, "cream", 1)
	_span(17.4, 17.8, UPPER, 2 * FLOOR_H, -30.6, -23.0, "cream", 1)
	_span(17.4, 17.8, UPPER, 2 * FLOOR_H, -20.6, 19.2, "cream", 1)
	_span(17.4, 17.8, 6.0, 2 * FLOOR_H, -23.0, -20.6, "cream", 1)
	_span(17.4, 17.8, 2 * FLOOR_H, h, -30.6, 19.2, "cream", 1)
	_zone = ""
	_ribbons("z", 17.4, -1.0, -12.2, 18.0, [0])
	_ribbons("z", 17.4, -1.0, -15.0, 18.0, [1, 2, 3])
	_ribbons("z", 36.3, 1.0, -29.0, 18.0, [0, 2, 3])
	_ribbons("z", 36.3, 1.0, -29.0, -22.4, [1])
	_ribbons("z", 36.3, 1.0, -18.1, 18.0, [1])
	_zone = "in200|"
	_interior()
	_zone = ""
	# Gable end on the street: mostly blank, one column of windows.
	for f in 4:
		var y := 1.75 + f * FLOOR_H
		_card("ribbon", Vector3(33.0, y, 19.64), Vector3(2.6, 0, 0), Vector3(0, 1.6, 0), Vector3(0, 0, 1),
			Rect2(f * 0.25, 0, 0.25, 1))
		_b(Vector3(3.0, 0.16, 0.5), Vector3(33.0, y + 0.92, 19.8), "cream")
	_label("בית הספר התיכון המקיף אורט", Vector3(24.8, 3.6, 19.68), 0.0, 0.55, Color(0.18, 0.18, 0.2))
	_b(Vector3(5.2, 1.0, 0.12), Vector3(24.8, 7.2, 19.66), "sign_blue")
	_label("בניין 200", Vector3(24.8, 7.2, 19.74), 0.0, 0.75)
	# Entrance frame, open door leaves and awning.
	for z in [-15.2, -12.6]:
		_span(17.3, 17.9, 0, 2.7, z - 0.07, z + 0.07, "teal")
		_span(16.3, 17.35, 0, 2.6, z - 0.04, z + 0.04, "teal")
	_span(17.3, 17.9, 2.66, 2.8, -15.2, -12.6, "teal")
	_span(15.8, 17.4, 2.95, 3.1, -15.9, -11.4, "awning")
	_label("בניין 200", Vector3(15.76, 3.02, -13.9), -PI * 0.5, 0.34)
	for unit in [[0, -8.0], [1, -4.0], [1, 9.0], [2, -8.5], [2, 14.0], [3, 2.0], [0, 13.0]]:
		_aircon(17.4, 0.55 + int(unit[0]) * FLOOR_H + 0.1, unit[1], -1.0)
	for z in [-16.0, 18.8]:
		_span(17.22, 17.38, 0, h, z, z + 0.14, "fence")


## Painted wall panel with the darker school dado, facing whichever way the thin
## side of the box points.
func _painted(x0: float, x1: float, base: float, z0: float, z1: float, height := 3.25) -> void:
	_span(x0, x1, base, base + 1.2, z0, z1, "int_dado")
	_span(x0, x1, base + 1.2, base + height, z0, z1, "int_wall")


## A flight of stairs over a smooth ramp, from z_from (bottom) to z_to (top).
func _flight(base: float, z_from: float, z_to: float, x0 := 21.4) -> void:
	var run := absf(z_to - z_from)
	var toward := signf(z_to - z_from)
	for i in 17:
		var a := z_from + toward * i * run / 17.0
		var b := z_from + toward * (i + 1) * run / 17.0
		_span(x0 + 0.05, x0 + 2.55, base + maxf(i * UPPER / 17.0 - 0.3, 0.0), base + (i + 1) * UPPER / 17.0,
			minf(a, b), maxf(a, b), "terrazzo")
	var ramp := BoxShape3D.new()
	ramp.size = Vector3(2.55, 0.3, sqrt(run * run + UPPER * UPPER))
	var basis := Basis(Vector3.RIGHT, -toward * atan2(UPPER, run))
	var middle := Vector3(x0 + 1.3, base + UPPER * 0.5, (z_from + z_to) * 0.5)
	_solid(ramp, Transform3D(basis, middle - basis.y * 0.15), 1)
	# Handrail beside the flight, and a solid guard round the well above.
	_add_mesh_box(Vector3(0.07, 0.07, ramp.size.z), basis, middle + Vector3(-1.25, 1.0, 0), "teal")
	for k in 9:
		var t := k / 8.0
		_b(Vector3(0.05, 1.05, 0.05), Vector3(x0 + 0.05, base + t * UPPER + 0.52, z_from + toward * t * run), "teal")
		_b(Vector3(0.05, 1.05, 0.05), Vector3(x0 - 0.04, base + UPPER + 0.52, z_from + toward * t * run), "teal")
	_b(Vector3(0.08, 0.07, run), Vector3(x0 - 0.04, base + UPPER + 1.05, middle.z), "teal")
	_b(Vector3(2.6, 0.07, 0.08), Vector3(x0 + 1.3, base + UPPER + 1.05, z_from - toward * 0.04), "teal")
	var side := BoxShape3D.new()
	side.size = Vector3(0.1, 1.1, run)
	_solid(side, Transform3D(Basis(), Vector3(x0 - 0.04, base + UPPER + 0.55, middle.z)), FENCE_LAYER)
	var end := BoxShape3D.new()
	end.size = Vector3(2.6, 1.1, 0.1)
	_solid(end, Transform3D(Basis(), Vector3(x0 + 1.3, base + UPPER + 0.55, z_from - toward * 0.04)), FENCE_LAYER)


## A classroom behind a corridor wall: `west` and `back` are its near and far
## side, z0 its end with the blackboard; it is 12 m long.
func _classroom(base: float, number: int, west := 24.3, back := 32.0, z0 := -16.0) -> void:
	var mid := (west + back) * 0.5
	_painted(back - 0.04, back - 0.005, base, z0, z0 + 12.0)
	_painted(west, back, base, z0 + 0.002, z0 + 0.03)
	_painted(west, back, base, z0 + 11.97, z0 + 11.998)
	# Blackboard on the far-end wall, facing the rows.
	_span(west + 1.0, back - 1.3, base + 0.9, base + 2.3, z0 + 0.03, z0 + 0.07, "board")
	_span(west + 1.0, back - 1.3, base + 0.82, base + 0.9, z0 + 0.03, z0 + 0.15, "wood")
	_label("כיתה %d" % number, Vector3(mid, base + 2.6, z0 + 0.1), 0.0, 0.32, Color(0.12, 0.12, 0.14))
	_label("שלום כיתה!", Vector3(mid, base + 1.75, z0 + 0.1), 0.0, 0.22, Color(0.9, 0.92, 0.88))
	_b(Vector3(1.6, 0.06, 0.7), Vector3(back - 2.4, base + 0.76, z0 + 1.6), "wood", 0)
	_b(Vector3(1.5, 0.7, 0.05), Vector3(back - 2.4, base + 0.38, z0 + 1.9), "wood", 1)
	var across := minf(2.2, (back - west - 2.5) / 2.0)
	var first := west + (1.8 if across > 2.0 else 1.35)
	for spot in _desk_spots("%d" % number):
		_desk(first + spot.x * across, base, z0 + DESK_FIRST + spot.y * DESK_GAP)


## Which rows and columns of a room have a desk: twelve, and in a few rooms
## (drawn once, so they are the same on every visit) fourteen.
var _desk_rng: RandomNumberGenerator
## Desks in each room, by name.
var desks := {}


func _desk_spots(room: String) -> Array:
	if not _desk_rng:
		_desk_rng = RandomNumberGenerator.new()
		_desk_rng.seed = 1994
	var count := 14 if _desk_rng.randf() < 0.35 else 12
	desks[room] = count
	var out := []
	for i in count:
		# The last two take the columns away from the door.
		out.append(Vector2i(i % 3, i / 3) if i < 12 else Vector2i(i - 11, 4))
	return out


## A pupil's desk and chair.
func _desk(x: float, base: float, z: float) -> void:
	_b(Vector3(1.25, 0.05, 0.6), Vector3(x, base + 0.74, z), "wood")
	for leg in [-0.55, 0.55]:
		_b(Vector3(0.05, 0.72, 0.5), Vector3(x + leg, base + 0.37, z), "fence")
	_b(Vector3(0.45, 0.05, 0.42), Vector3(x, base + 0.45, z + 0.55), "int_door")
	_b(Vector3(0.45, 0.5, 0.05), Vector3(x, base + 0.72, z + 0.76), "int_door")
	var desk := BoxShape3D.new()
	desk.size = Vector3(1.25, 0.8, 0.6)
	_solid(desk, Transform3D(Basis(), Vector3(x, base + 0.4, z)), 1)


## Toilets behind a corridor wall, from z0 on for `length`, with the doorway's
## middle at `door`.
func _toilets(base: float, who: String, west := 24.3, back := 30.0, z0 := -3.0, length := 7.2,
		door := 0.7, stalls := 3) -> void:
	var z1 := z0 + length
	_painted(back - 0.04, back - 0.005, base, z0, z1)
	_painted(west, back, base, z0 + 0.002, z0 + 0.03)
	_painted(west, back, base, z1 - 0.03, z1 - 0.002)
	for i in stalls:
		var z := z0 + 2.0 + i * 1.7
		_span(back - 2.0, back, base + 0.15, base + 2.1, z - 0.04, z + 0.04, "frame", 1)
		_cyl(0.24, 0.42, Vector3(back - 0.6, base + 0.21, z + 0.85), "frame")
		_b(Vector3(0.2, 0.45, 0.5), Vector3(back - 0.18, base + 0.65, z + 0.85), "frame")
		_b(Vector3(0.05, 1.9, 0.75), Vector3(back - 2.0, base + 1.1, z + 1.25), "teal")
	var last := z0 + 2.0 + stalls * 1.7
	_span(back - 2.0, back, base + 0.15, base + 2.1, last - 0.04, last + 0.04, "frame")
	# Washbasins and a mirror.
	for i in 3:
		var x := west + 0.7 + i * 1.0
		_b(Vector3(0.6, 0.14, 0.45), Vector3(x, base + 0.85, z0 + 0.3), "frame")
		_b(Vector3(0.04, 0.16, 0.04), Vector3(x, base + 1.0, z0 + 0.14), "car_chrome")
	_span(west + 0.3, west + 3.3, base + 1.25, base + 2.15, z0 + 0.03, z0 + 0.05, "glass")
	_label("שירותים %s" % who, Vector3(west - 0.38, base + 2.65, door), -PI * 0.5, 0.24, Color(0.1, 0.2, 0.35))


## The protected room (ממ"ד) under a building's southern end, down a flight from
## the ground floor, used as a classroom too. The stairs run beside the corridor
## wall at `wall`, down from z_top to a landing that ends at z_end; the room is
## behind that wall as far as `back` and z_far.
func _shelter(building: String, x0: float, wall: float, back: float, z_top: float, z_end: float,
		z_far: float) -> void:
	var deep := -FLOOR_H
	var z_bottom := z_end + 1.8
	var door := z_end + 1.6  # the doorway's far side
	# Walls, floor and ceiling: they keep the sun out, so they cast shadows.
	_zone = "shell|"
	_span(x0 - 0.3, back + 0.3, deep - 0.15, deep, z_end - 0.2, z_far + 0.2, "terrazzo", 1)
	_span(wall, back + 0.3, -0.2, 0.0, z_end, z_far + 0.2, "int_wall", 1)
	_span(x0, wall, -0.2, 0.0, z_end, z_bottom, "int_wall", 1)
	if z_far > z_top:
		_span(x0, wall, -0.2, 0.0, z_top, z_far, "int_wall", 1)
	_span(x0 - 0.3, x0, deep, -0.2, z_end, z_top, "cream", 1)
	_span(x0, back + 0.3, deep, -0.2, z_end - 0.2, z_end, "cream", 1)
	_span(x0, wall, deep, -0.3, z_top, z_top + 0.2, "cream", 1)
	_span(back, back + 0.3, deep, -0.2, z_end, z_far, "cream", 1)
	_span(wall, back, deep, -0.2, z_far, z_far + 0.2, "cream", 1)
	_span(wall, wall + 0.3, deep, -0.2, door, z_far, "cream", 1)
	_span(wall, wall + 0.3, deep + 2.3, -0.2, z_end, door, "cream", 1)
	_zone = "in%s|" % building
	var high := 3.18
	_painted(x0 + 0.005, x0 + 0.04, deep, z_end, z_top, high)
	_painted(x0, wall, deep, z_end + 0.005, z_end + 0.04, high)
	_painted(wall - 0.04, wall - 0.005, deep, door, z_top, high)
	_painted(wall + 0.305, wall + 0.34, deep, door, z_far, high)
	_painted(back - 0.04, back - 0.005, deep, z_end, z_far, high)
	_painted(wall + 0.3, back, deep, z_end + 0.005, z_end + 0.04, high)
	_painted(wall + 0.3, back, deep, z_far - 0.04, z_far - 0.005, high)
	_flight(deep, z_bottom, z_top, x0)
	# The heavy steel door, standing open.
	_span(wall + 0.3, wall + 1.35, deep + 0.03, deep + 2.25, z_end + 0.05, z_end + 0.17, "fence")
	_b(Vector3(0.06, 0.3, 0.06), Vector3(wall + 1.2, deep + 1.1, z_end + 0.2), "car_chrome")
	# Desks face the blackboard on the far wall.
	var mid := (wall + 0.3 + back) * 0.5
	_span(mid - 2.0, mid + 2.0, deep + 0.9, deep + 2.1, z_far - 0.08, z_far - 0.04, "board")
	_label("ממ”ד · כיתה", Vector3(mid, deep + 2.45, z_far - 0.1), PI, 0.3, Color(0.12, 0.12, 0.14))
	# The shorter of the two shelters has its rows closer together.
	var apart := 1.7 if z_far - z_end > 9.0 else 1.35
	var across := 2.2
	if back - wall <= 7.0:  # narrower: closer together, to leave a way in from the door
		across = 1.85
		mid += 0.25
	for spot in _desk_spots("shelter " + building):
		_desk_facing_back(mid + (spot.x - 1) * across, deep, z_far - 2.0 - spot.y * apart)
	_b(Vector3(0.35, 0.08, 1.5), Vector3(mid, -0.25, (z_end + z_far) * 0.5), "glow")
	_b(Vector3(0.35, 0.08, 1.2), Vector3((x0 + wall) * 0.5, -0.25, z_end + 0.9), "glow")
	_label("ממ”ד", Vector3((x0 + wall) * 0.5, deep + 2.55, z_end + 0.07), 0.0, 0.3, Color(0.6, 0.1, 0.08))
	_label("למטה: ממ”ד", Vector3(wall - 0.1, 2.35, z_top - 1.6), -PI * 0.5, 0.26, Color(0.6, 0.1, 0.08))
	_zone = ""


## The same desk, for a pupil who faces +Z.
func _desk_facing_back(x: float, base: float, z: float) -> void:
	_b(Vector3(1.25, 0.05, 0.6), Vector3(x, base + 0.74, z), "wood")
	for leg in [-0.55, 0.55]:
		_b(Vector3(0.05, 0.72, 0.5), Vector3(x + leg, base + 0.37, z), "fence")
	_b(Vector3(0.45, 0.05, 0.42), Vector3(x, base + 0.45, z - 0.55), "int_door")
	_b(Vector3(0.45, 0.5, 0.05), Vector3(x, base + 0.72, z - 0.76), "int_door")
	var desk := BoxShape3D.new()
	desk.size = Vector3(1.25, 0.8, 0.6)
	_solid(desk, Transform3D(Basis(), Vector3(x, base + 0.4, z)), 1)


func _interior() -> void:
	var h := 4 * FLOOR_H
	for floor_index in 4:
		var base: float = floor_index * FLOOR_H
		# Floor slabs, with wells where a staircase arrives.
		if floor_index == 0:
			# Open where the stairs go down to the shelter.
			_span(17.8, 21.4, 0.0, 0.03, -30.6, 19.2, "terrazzo")
			_span(24.0, 32.0, 0.0, 0.03, -30.6, 19.2, "terrazzo")
			_span(21.4, 24.0, 0.0, 0.03, -30.6, -28.8, "terrazzo")
			_span(21.4, 24.0, 0.0, 0.03, -22.0, 19.2, "terrazzo")
		else:
			var well: Array = [-10.0, -2.0] if floor_index % 2 == 1 else [4.0, 12.0]
			_span(17.8, 21.4, base - 0.15, base, -30.6, 19.2, "terrazzo", 1)
			_span(21.4, 24.0, base - 0.15, base, -30.6, well[0], "terrazzo", 1)
			_span(21.4, 24.0, base - 0.15, base, well[1], 19.2, "terrazzo", 1)
			_span(24.0, 32.0, base - 0.15, base, -16.0, -4.0, "terrazzo", 1)
			_span(24.0, 30.0, base - 0.15, base, -3.0, 4.2, "terrazzo", 1)
			# Plaster under each slab, for a ceiling.
			for slab in [[17.8, 21.4, -30.6, 19.2], [21.4, 24.0, -30.6, well[0]], [21.4, 24.0, well[1], 19.2],
					[24.0, 32.0, -16.0, -4.0], [24.0, 30.0, -3.0, 4.2]]:
				_span(slab[0], slab[1], base - 0.17, base - 0.152, slab[2], slab[3], "int_wall")
		if floor_index == 3:
			_span(17.8, 32.0, h - 0.06, h - 0.042, -30.6, 19.2, "int_wall")
		# Corridor wall with the classroom and toilet doorways.
		var top: float = base + FLOOR_H - 0.15
		var bridge_floor := floor_index == 1
		var walls_24: Array = [[-16.0, -14.6], [-13.0, -4.0], [-3.0, 0.0], [1.4, 4.2]]
		for wall in walls_24:
			_span(24.0, 24.3, base, top, wall[0], wall[1], "cream", 1)
		for gap in [[-14.6, -13.0], [0.0, 1.4]]:
			_span(24.0, 24.3, base + 2.45, top, gap[0], gap[1], "cream", 1)
			_span(23.94, 24.33, base, base + 2.45, gap[0] - 0.06, gap[0], "int_door")
			_span(23.94, 24.33, base, base + 2.45, gap[1], gap[1] + 0.06, "int_door")
		var painted_24: Array = [[-30.6, -22.0], [-18.5, -14.6], [-13.0, 0.0], [1.4, 19.2]] if bridge_floor else \
			[[-30.6, -14.6], [-13.0, 0.0], [1.4, 19.2]]
		for wall in painted_24:
			_painted(23.96, 23.995, base, wall[0], wall[1])
		# The rooms' side of the same wall.
		for wall in walls_24:
			_painted(24.305, 24.34, base, wall[0], wall[1])
		for gap in [[-14.6, -13.0], [0.0, 1.4]]:
			_span(24.305, 24.34, base + 2.45, base + 3.23, gap[0], gap[1], "int_wall")
		for wall in ([[-30.6, -15.2], [-12.6, 19.2]] if floor_index == 0 else
				[[-30.6, -23.0], [-20.6, 19.2]] if floor_index == 1 else [[-30.6, 19.2]]):
			_painted(17.805, 17.84, base, wall[0], wall[1])
		for z in [19.18, -30.58]:
			_painted(17.84, 23.96, base, z - 0.015, z + 0.015)
		for z in [-6.0, 0.0, 6.0, 15.0]:
			_card("ribbon", Vector3(17.86, base + 1.85, z), Vector3(0, 0, 3.6), Vector3(0, 1.4, 0),
				Vector3(1, 0, 0), Rect2(0.125, 0, 0.375, 1))
		# Closed classroom doors.
		var number: int = 201 + floor_index * 10
		var other := 1
		# Five or six classrooms a floor, clear of the stairs.
		for z in [[-18.0, 6.0, 10.0, 14.5, 18.0], [-28.0, -24.5, 14.5, 18.0],
				[-28.0, -23.5, -18.0, 14.5, 18.0], [-28.0, -23.5, -18.0, 14.5, 18.0]][floor_index]:
			_span(23.9, 23.96, base, base + 2.3, z - 0.6, z + 0.6, "int_door")
			_b(Vector3(0.04, 0.05, 0.05), Vector3(23.87, base + 1.1, z + 0.4), "car_chrome")
			_label("כיתה %d" % (number + other), Vector3(23.89, base + 2.5, z), -PI * 0.5, 0.2, Color(0.12, 0.12, 0.14))
			other += 1
		_label("כיתה %d" % number, Vector3(23.9, base + 2.65, -13.8), -PI * 0.5, 0.22, Color(0.12, 0.12, 0.14))
		_classroom(base, number)
		_toilets(base, "בנים" if floor_index % 2 == 0 else "בנות")
		for z in range(-27, 19, 7):
			_b(Vector3(0.35, 0.08, 1.5), Vector3(20.3, top - 0.05, z), "glow")
		_b(Vector3(0.35, 0.08, 1.5), Vector3(28.0, top - 0.05, -10.0), "glow")
		var board_z := -26.3 if bridge_floor else -20.7
		_b(Vector3(0.05, 1.0, 1.8), Vector3(23.93, base + 1.75, board_z), "wood")
		for k in 4:
			_b(Vector3(0.02, 0.3, 0.26), Vector3(23.9, base + 1.55 + (k % 2) * 0.35, board_z - 0.6 + k * 0.4), "frame")
		var name_of: String = ["קומת קרקע", "קומה א’", "קומה ב’", "קומה ג’"][floor_index]
		_label(name_of, Vector3(20.0, base + 2.75, 19.15), PI, 0.3, Color(0.1, 0.25, 0.3))
		_label(name_of, Vector3(20.0, base + 2.75, -30.54), 0.0, 0.3, Color(0.1, 0.25, 0.3))
	_flight(0.0, -2.0, -10.0)
	_flight(FLOOR_H, 12.0, 4.0)
	_flight(2 * FLOOR_H, -2.0, -10.0)
	_shelter("200", 21.4, 24.0, 32.0, -22.0, -30.6, -20.0)
	_zone = "in200|"
	_label("יציאה למרפסת", Vector3(17.86, UPPER + 2.75, -21.8), PI * 0.5, 0.22, Color(0.1, 0.25, 0.3))


## Building 100, the westernmost wing, beyond building 200 towards HaGalil
## street. A door leads in to the stairs and the bridge; height and size are estimates.
func _building_100() -> void:
	var h := 3 * FLOOR_H
	var two := 2 * FLOOR_H
	_zone = "shell|"
	# Ground floor: an entrance hall with stairs, behind the door facing building 200.
	# The far side, around a classroom and toilets on each walkable floor.
	for level in [[0.0, UPPER], [UPPER, two]]:
		_span(56.0, 63.0, level[0], level[1], -28.0, -8.6, "cream", 1)
		_span(56.0, 63.0, level[0], level[1], -3.0, -2.0, "cream", 1)
		_span(56.0, 63.0, level[0], level[1], 10.0, 19.6, "cream", 1)
		_span(61.0, 63.0, level[0], level[1], -8.6, -3.0, "cream", 1)
		_span(62.7, 63.0, level[0], level[1], -2.0, 10.0, "cream", 1)
	_span(56.0, 61.0, UPPER - 0.15, UPPER, -8.6, -3.0, "concrete", 1)
	_span(56.0, 62.7, UPPER - 0.15, UPPER, -2.0, 10.0, "concrete", 1)
	_span(49.0, 56.0, 0, UPPER, -28.0, -27.6, "cream", 1)
	_span(49.0, 56.0, 0, UPPER, 19.2, 19.6, "cream", 1)
	_span(49.0, 49.4, 0, UPPER, -27.6, -5.8, "cream", 1)
	_span(49.0, 49.4, 0, UPPER, -3.8, 19.2, "cream", 1)
	_span(49.0, 49.4, 2.5, UPPER, -5.8, -3.8, "cream", 1)
	# First floor slab, open where the stairs arrive.
	_span(49.4, 53.36, UPPER - 0.15, UPPER, -27.6, 19.2, "concrete", 1)
	_span(53.36, 56.0, UPPER - 0.15, UPPER, -27.6, -17.0, "concrete", 1)
	_span(53.36, 56.0, UPPER - 0.15, UPPER, -9.0, 19.2, "concrete", 1)
	_span(49.0, 63.0, two, h, -28.0, 19.6, "cream", 1)
	_span(49.0, 56.0, UPPER, two, -28.0, -27.6, "cream", 1)
	_span(49.0, 56.0, UPPER, two, 19.2, 19.6, "cream", 1)
	_span(49.0, 49.4, UPPER, two, -27.6, -22.0, "cream", 1)
	_span(49.0, 49.4, UPPER, two, -18.5, 19.2, "cream", 1)
	_span(49.0, 49.4, 6.2, two, -22.0, -18.5, "cream", 1)
	_roof_edge(49.0, 63.0, -28.0, 19.6, h)
	_zone = ""
	_ribbons("z", 49.0, -1.0, -25.0, -6.8, [0])
	_ribbons("z", 49.0, -1.0, -2.8, 17.0, [0])
	_ribbons("z", 49.0, -1.0, -25.0, 17.0, [2])
	_ribbons("z", 49.0, -1.0, -16.0, 17.0, [1])
	_ribbons("z", 63.0, 1.0, -25.0, 17.0, [0, 1, 2])
	_b(Vector3(5.2, 1.0, 0.12), Vector3(56.0, 7.2, 19.66), "sign_blue")
	_label("בניין 100", Vector3(56.0, 7.2, 19.74), 0.0, 0.75)
	for z in [-5.86, -3.74]:
		_span(48.9, 49.44, 0, 2.55, z - 0.06, z + 0.06, "teal")
	_span(48.9, 49.44, 2.5, 2.6, -5.9, -3.7, "teal")
	_b(Vector3(1.3, 0.12, 3.4), Vector3(48.4, 2.75, -4.8), "awning")
	_label("בניין 100", Vector3(48.9, 3.15, -4.8), -PI * 0.5, 0.36, Color(0.1, 0.2, 0.35))

	_zone = "in100|"
	_b(Vector3(1.9, 2.4, 0.07), Vector3(50.38, 1.2, -5.76), "int_door")
	# Open where the stairs go down to the shelter.
	_span(49.4, 53.36, 0.015, 0.032, -27.6, 19.2, "terrazzo")
	_span(53.36, 56.0, 0.015, 0.032, -27.6, -25.8, "terrazzo")
	_span(53.36, 56.0, 0.015, 0.032, -19.2, 19.2, "terrazzo")
	_span(49.4, 53.36, UPPER - 0.17, UPPER - 0.152, -27.6, 19.2, "int_wall")
	for slab in [[-27.6, -17.0], [-9.0, 19.2]]:
		_span(53.36, 56.0, UPPER - 0.17, UPPER - 0.152, slab[0], slab[1], "int_wall")
	_painted(49.405, 49.44, 0.0, -27.6, -5.9)
	_painted(49.405, 49.44, 0.0, -3.7, 19.2)
	_painted(49.44, 55.96, 0.0, -27.6, -27.57)
	_painted(49.44, 55.96, 0.0, 19.17, 19.2)
	var ground_room := 102
	for z in [-18.0, 12.5, 16.5]:
		_span(55.9, 55.96, 0.0, 2.3, z - 0.6, z + 0.6, "int_door")
		_label("כיתה %d" % ground_room, Vector3(55.89, 2.5, z), -PI * 0.5, 0.2, Color(0.12, 0.12, 0.14))
		ground_room += 1
	for z in [-20.0, -12.0, -4.0, 4.0, 12.0]:
		_b(Vector3(0.35, 0.08, 1.5), Vector3(51.6, UPPER - 0.2, z), "glow")
	_flight(0.0, -9.0, -17.0, 53.36)
	_label("לגשר ולבניין 200: במדרגות", Vector3(49.46, 2.75, -11.0), PI * 0.5, 0.24, Color(0.1, 0.25, 0.3))
	_label("בניין 100  ·  קומת קרקע", Vector3(52.6, 2.75, 19.14), PI, 0.3, Color(0.1, 0.25, 0.3))
	_span(49.4, 53.36, UPPER - 0.01, UPPER + 0.015, -27.6, 19.2, "terrazzo")
	_span(53.36, 56.0, UPPER - 0.01, UPPER + 0.015, -27.6, -17.0, "terrazzo")
	_span(53.36, 56.0, UPPER - 0.01, UPPER + 0.015, -9.0, 19.2, "terrazzo")
	_span(49.4, 56.0, two - 0.04, two - 0.005, -27.6, 19.2, "int_wall")
	_painted(49.405, 49.44, UPPER, -27.6, -22.0)
	_painted(49.405, 49.44, UPPER, -18.5, 19.2)
	_painted(49.44, 55.96, UPPER, -27.6, -27.57)
	_painted(49.44, 55.96, UPPER, 19.17, 19.2)
	var room := 112
	for z in [-24.5, -20.0, 12.5, 16.5]:
		_span(55.9, 55.96, UPPER, UPPER + 2.3, z - 0.6, z + 0.6, "int_door")
		_label("כיתה %d" % room, Vector3(55.89, UPPER + 2.5, z), -PI * 0.5, 0.2, Color(0.12, 0.12, 0.14))
		room += 1
	for z in [-12.0, -4.0, 4.0, 12.0]:
		_card("ribbon", Vector3(49.46, UPPER + 1.85, z), Vector3(0, 0, -3.6), Vector3(0, 1.4, 0), Vector3(1, 0, 0),
			Rect2(0.5, 0, 0.375, 1))
	for z in range(-24, 19, 7):
		_b(Vector3(0.35, 0.08, 1.5), Vector3(52.6, two - 0.2, z), "glow")
	_label("בניין 100  ·  קומה א’", Vector3(52.6, UPPER + 2.75, 19.14), PI, 0.3, Color(0.1, 0.25, 0.3))
	# A walkable classroom and the toilets by the stairs, on both floors.
	for level in 2:
		var base := level * UPPER
		_span(56.0, 62.7, base + 0.015, base + 0.032, -2.0, 10.0, "terrazzo")
		_span(56.0, 61.0, base + 0.015, base + 0.032, -8.6, -3.0, "terrazzo")
		var top := base + UPPER - (0.17 if level == 0 else 0.0)
		# The corridor wall with its two doorways.
		for wall in [[-8.6, -6.6], [-5.2, -3.0], [-2.0, -0.6], [0.8, 10.0]]:
			_span(56.0, 56.3, base, top, wall[0], wall[1], "cream", 1)
		for gap in [[-6.6, -5.2], [-0.6, 0.8]]:
			_span(56.0, 56.3, base + 2.45, top, gap[0], gap[1], "cream", 1)
			_span(55.94, 56.33, base, base + 2.45, gap[0] - 0.06, gap[0], "int_door")
			_span(55.94, 56.33, base, base + 2.45, gap[1], gap[1] + 0.06, "int_door")
		for wall in [[-27.6, -6.6], [-5.2, -0.6], [0.8, 19.2]]:
			_painted(55.96, 55.995, base, wall[0], wall[1])
		for wall in [[-8.6, -6.6], [-5.2, -3.0], [-2.0, -0.6], [0.8, 10.0]]:
			_painted(56.305, 56.34, base, wall[0], wall[1], top - base - 0.005)
		for gap in [[-6.6, -5.2], [-0.6, 0.8]]:
			_span(56.305, 56.34, base + 2.45, top, gap[0], gap[1], "int_wall")
		var ceiling := base + UPPER - (0.17 if level == 0 else 0.03)
		_span(56.3, 61.0, ceiling, ceiling + 0.015, -8.6, -3.0, "int_wall")
		_span(56.3, 62.7, ceiling, ceiling + 0.015, -2.0, 10.0, "int_wall")
		_classroom(base, 101 + level * 10, 56.3, 62.7, -2.0)
		_label("כיתה %d" % (101 + level * 10), Vector3(55.9, base + 2.65, 0.1), -PI * 0.5, 0.22, Color(0.12, 0.12, 0.14))
		_toilets(base, "בנות" if level == 0 else "בנים", 56.3, 61.0, -8.6, 5.6, -5.9, 2)
		_b(Vector3(0.35, 0.08, 1.5), Vector3(59.5, base + UPPER - 0.2, 4.0), "glow")
	_shelter("100", 53.36, 56.0, 62.7, -19.2, -27.6, -19.2)
	_zone = ""


## Covered bridge between the first floors of buildings 100 and 200, at their
## southern end. Also the hall inside 200 that leads to it.
func _bridge() -> void:
	var two := 2 * FLOOR_H
	_span(24.0, 49.4, UPPER - 0.25, UPPER, -22.0, -18.5, "concrete", 1)
	for z in [[-22.25, -22.0], [-18.5, -18.25]]:
		_span(36.3, 49.0, UPPER, UPPER + 1.0, z[0], z[1], "cream", 1)
		_span(36.3, 49.0, 5.7, 5.95, z[0], z[1], "cream")
		var x := 36.4
		while x <= 48.9:
			_b(Vector3(0.09, 1.75, 0.09), Vector3(x, UPPER + 1.85, (z[0] + z[1]) * 0.5), "teal")
			x += 1.55
		var wall := BoxShape3D.new()
		wall.size = Vector3(12.7, 2.4, 0.25)
		_solid(wall, Transform3D(Basis(), Vector3(42.65, UPPER + 1.2, (z[0] + z[1]) * 0.5)), FENCE_LAYER)
	_span(36.1, 49.2, 5.95, 6.2, -22.5, -18.0, "concrete", 1)
	_shadow(42.6, -20.25, 13.5, 4.5, 0.05)
	_zone = "in200|"
	_span(24.0, 36.3, UPPER - 0.005, UPPER + 0.02, -22.0, -18.5, "terrazzo")
	_painted(24.0, 36.3, UPPER, -21.998, -21.97)
	_painted(24.0, 36.3, UPPER, -18.53, -18.502)
	_span(24.0, 36.3, two - 0.04, two - 0.005, -22.0, -18.5, "int_wall")
	_b(Vector3(1.5, 0.08, 0.35), Vector3(30.0, two - 0.2, -20.25), "glow")
	_label("גשר לבניין 100", Vector3(23.9, UPPER + 2.75, -20.25), -PI * 0.5, 0.24, Color(0.1, 0.25, 0.3))
	_zone = ""
	_label("לבניין 200", Vector3(49.45, UPPER + 2.55, -20.25), PI * 0.5, 0.24, Color(0.1, 0.25, 0.3))


## Building 400, the end of the fourth row by HaHagana: a long leg with a wider
## head towards Nir Am. Footprint from OpenStreetMap; heights and looks are ours.
func _fourth_row() -> void:
	var h := 3 * FLOOR_H
	_span(-70.0, -40.0, 0, h, 9.0, 22.0, "cream", 1)
	_span(-52.0, -41.0, 0, h, -20.0, 9.0, "cream", 1)
	_roof_edge(-70.0, -40.0, 9.0, 22.0, h)
	_roof_edge(-52.0, -41.0, -20.0, 9.0, h)
	_ribbons("z", -41.0, 1.0, -18.0, -12.0, [0, 1, 2])
	_ribbons("z", -41.0, 1.0, -6.0, 7.0, [0, 1, 2])
	_ribbons("z", -52.0, -1.0, -18.0, 7.0, [0, 1, 2])
	_ribbons("x", 9.0, -1.0, -68.0, -54.0, [0, 1, 2])
	_ribbons("z", -70.0, -1.0, 10.5, 20.5, [0, 1, 2])
	_ribbons("x", 22.0, 1.0, -68.0, -42.0, [0, 1])
	_b(Vector3(5.2, 1.0, 0.12), Vector3(-55.0, 7.2, 22.06), "sign_blue")
	_label("בניין 400", Vector3(-55.0, 7.2, 22.14), 0.0, 0.75)
	_b(Vector3(0.12, 0.8, 3.8), Vector3(-40.94, 2.9, -9.0), "sign_blue")
	_label("בניין 400", Vector3(-40.86, 2.9, -9.0), PI * 0.5, 0.55)


## The two buildings south-west of 300 and 400. What they were used for is not
## known, so they carry no sign. Footprints from OpenStreetMap, the rest ours.
func _south_blocks() -> void:
	var low := 2 * FLOOR_H
	_span(-38.0, -20.0, 0, low, -37.0, -23.0, "cream", 1)
	_roof_edge(-38.0, -20.0, -37.0, -23.0, low)
	_ribbons("x", -37.0, -1.0, -36.0, -22.0, [0, 1])
	_ribbons("z", -38.0, -1.0, -35.0, -25.0, [0, 1])
	_ribbons("z", -20.0, 1.0, -35.0, -25.0, [0, 1])
	var h := 3 * FLOOR_H
	_span(-71.0, -55.5, 0, h, -45.0, -15.0, "cream", 1)
	_roof_edge(-71.0, -55.5, -45.0, -15.0, h)
	_ribbons("z", -55.5, 1.0, -43.0, -17.0, [0, 1, 2])
	_ribbons("z", -71.0, -1.0, -43.0, -17.0, [0, 1, 2])
	_ribbons("x", -15.0, 1.0, -69.0, -57.0, [0, 1, 2])


## The bridge between buildings 300 and 400, on the first floor. You walk under
## it; neither building can be entered.
func _bridge_300_400() -> void:
	_span(-40.0, -37.0, UPPER - 0.25, UPPER, 14.0, 20.0, "concrete", 1)
	for z in [[13.75, 14.0], [20.0, 20.25]]:
		_span(-40.0, -37.0, UPPER, UPPER + 1.0, z[0], z[1], "cream")
		_span(-40.0, -37.0, 5.7, 5.95, z[0], z[1], "cream")
		for x in [-39.9, -38.5, -37.1]:
			_b(Vector3(0.09, 1.75, 0.09), Vector3(x, UPPER + 1.85, (z[0] + z[1]) * 0.5), "teal")
	_span(-40.2, -36.8, 5.95, 6.2, 13.5, 20.5, "concrete")
	_shadow(-38.5, 17.0, 4.0, 7.5, 0.05)


## Building 300, the third row. Its ground floor towards the courtyard holds the
## pupils' club; the floors above reach the same face.
func _west_wing() -> void:
	var h := 4 * FLOOR_H
	_span(-37.0, -28.6, 0, h, -21.0, 22.0, "cream", 1)
	_span(-28.6, -19.9, 0, 3.5, -21.0, -16.0, "cream", 1)
	_span(-28.6, -19.9, 0, 3.5, -4.0, 22.0, "cream", 1)
	_span(-28.6, -19.9, 3.5, h, -21.0, 22.0, "cream", 1)
	_roof_edge(-37.0, -19.9, -21.0, 22.0, h)
	_ribbons("z", -19.9, 1.0, -18.0, 20.0, [1, 2, 3])
	_ribbons("z", -19.9, 1.0, -19.6, -11.4, [0])
	_ribbons("z", -19.9, 1.0, -8.6, 20.0, [0])
	_ribbons("z", -37.0, -1.0, -19.0, 11.0, [0, 1, 2, 3])
	_b(Vector3(5.2, 1.0, 0.12), Vector3(-28.5, 7.2, 22.06), "sign_blue")
	_label("בניין 300", Vector3(-28.5, 7.2, 22.14), 0.0, 0.75)
	_club()
	for unit in [[1, -20.0], [2, -6.0], [3, 2.0], [1, 4.0]]:
		_aircon(-37.0, 0.55 + int(unit[0]) * FLOOR_H + 0.1, unit[1], -1.0)


## Under the terrace: the entrance hall, the teachers' room and the principal's
## office. The inner layout is invented.
func _offices() -> void:
	var top := UPPER - 0.1
	_span(-19.6, -4.0, 0, top, -30.5, -16.2, "cream", 1)
	_span(-4.0, 11.4, 0, top, -16.5, -16.2, "cream", 1)
	_span(13.8, 17.4, 0, top, -16.5, -16.2, "cream", 1)
	_span(11.4, 13.8, 2.5, top, -16.5, -16.2, "cream", 1)
	_span(-4.0, 17.4, 0, top, -30.5, -30.2, "cream", 1)
	_span(-4.0, 17.4, 0.0, 0.035, -30.2, -16.2, "terrazzo")
	_span(-4.0, 17.4, top - 0.03, top - 0.002, -30.2, -16.5, "int_wall")
	# Partitions: teachers' room | hall, and hall | principal's office.
	_span(7.9, 8.1, 0, top, -30.2, -20.6, "int_wall", 1)
	_span(7.9, 8.1, 0, top, -19.0, -16.5, "int_wall", 1)
	_span(7.9, 8.1, 2.4, top, -20.6, -19.0, "int_wall", 1)
	_span(8.1, 9.6, 0, top, -23.1, -22.9, "int_wall", 1)
	_span(11.2, 17.4, 0, top, -23.1, -22.9, "int_wall", 1)
	_span(9.6, 11.2, 2.4, top, -23.1, -22.9, "int_wall", 1)
	_painted(-3.995, -3.96, 0.0, -30.2, -16.5)
	_painted(-4.0, 7.9, 0.0, -30.2, -30.17)
	_painted(8.1, 17.4, 0.0, -30.2, -30.17)
	for z in [-20.6, -19.0]:
		_span(7.85, 8.15, 0, 2.4, z - 0.05, z + 0.05, "int_door")
	for x in [9.6, 11.2]:
		_span(x - 0.05, x + 0.05, 0, 2.4, -23.15, -22.85, "int_door")
	_label("חדר מורים", Vector3(8.14, 2.65, -19.8), PI * 0.5, 0.28, Color(0.1, 0.2, 0.35))
	_b(Vector3(2.9, 0.62, 0.05), Vector3(13.6, 1.75, -22.86), "sign_dark")
	_label("משרד המנהל", Vector3(13.6, 1.9, -22.82), 0.0, 0.26)
	_label("ז. פיינשטיין", Vector3(13.6, 1.6, -22.82), 0.0, 0.26)
	# Teachers' room: a long table, chairs, lockers and a coffee corner.
	_b(Vector3(2.0, 0.07, 7.0), Vector3(1.5, 0.76, -24.0), "wood")
	for z in [-26.8, -24.0, -21.2]:
		_b(Vector3(1.6, 0.72, 0.1), Vector3(1.5, 0.38, z), "wood")
	var long_table := BoxShape3D.new()
	long_table.size = Vector3(2.0, 0.85, 7.0)
	_solid(long_table, Transform3D(Basis(), Vector3(1.5, 0.42, -24.0)), 1)
	for i in 5:
		for side in [-1.0, 1.0]:
			var z := -26.8 + i * 1.4
			_b(Vector3(0.45, 0.06, 0.45), Vector3(1.5 + side * 1.35, 0.47, z), "int_door")
			_b(Vector3(0.06, 0.55, 0.45), Vector3(1.5 + side * 1.57, 0.75, z), "int_door")
	for i in 14:
		_span(-3.96, -3.5, 0, 2.0, -29.6 + i * 0.6, -29.05 + i * 0.6, "int_dado", 1)
	_span(3.0, 6.5, 0, 0.9, -30.17, -29.6, "frame", 1)
	_cyl(0.16, 0.36, Vector3(3.6, 1.08, -29.85), "car_chrome")
	_span(-2.5, 1.5, 1.1, 2.2, -30.17, -30.13, "wood")
	for i in 8:
		_b(Vector3(0.32, 0.42, 0.02), Vector3(-2.1 + i * 0.45, 1.5 + (i % 2) * 0.35, -30.11), "frame")
	# The principal's office.
	_b(Vector3(2.2, 0.07, 1.0), Vector3(14.0, 0.78, -27.2), "wood")
	_b(Vector3(2.1, 0.74, 0.06), Vector3(14.0, 0.39, -26.75), "wood", 1)
	_b(Vector3(0.6, 0.1, 0.55), Vector3(14.0, 0.5, -28.3), "sign_dark")
	_b(Vector3(0.6, 0.85, 0.12), Vector3(14.0, 0.95, -28.62), "sign_dark")
	for x in [13.0, 15.0]:
		_b(Vector3(0.5, 0.06, 0.45), Vector3(x, 0.47, -25.7), "int_door")
		_b(Vector3(0.5, 0.5, 0.06), Vector3(x, 0.75, -25.45), "int_door")
	_span(8.2, 8.75, 0, 2.3, -29.8, -26.0, "wood", 1)
	for shelf in 4:
		for i in 11:
			_b(Vector3(0.05, 0.34, 0.2), Vector3(8.77, 0.35 + shelf * 0.55, -29.6 + i * 0.32),
				["flag_blue", "terracotta", "int_dado", "frame"][(i + shelf) % 4])
	_cyl(0.03, 2.2, Vector3(16.6, 1.1, -29.6), "car_chrome")
	_b(Vector3(0.7, 0.48, 0.02), Vector3(16.22, 1.95, -29.6), "frame")
	for stripe in [2.09, 1.81]:
		_b(Vector3(0.7, 0.07, 0.03), Vector3(16.22, stripe, -29.6), "flag_blue")
	_painted(17.36, 17.395, 0.0, -30.2, -16.5)
	for spot in [[1.5, -24.0], [13.0, -19.6], [13.0, -26.8]]:
		_b(Vector3(1.6, 0.07, 0.4), Vector3(spot[0], top - 0.07, spot[1]), "glow")


func _label(text: String, pos: Vector3, yaw: float, height_m: float, color := Color.WHITE) -> void:
	super(text, pos, yaw, height_m, color)
	var label := get_child(get_child_count() - 1) as Label3D
	label.transform = _frame_of(_zone) * label.transform
	if _zone.begins_with("sab"):
		label.visibility_range_end = clampf(height_m * 85.0, 24.0, 140.0)
		return
	label.visibility_range_end = 16.0 if _zone != "" and not _zone.begins_with("hood") else maxf(height_m * 110.0, 24.0)


## A solid guard rail so nobody walks off the terrace.
func _rail(x0: float, x1: float, z0: float, z1: float) -> void:
	var along_x := x1 - x0 > z1 - z0
	var length := x1 - x0 if along_x else z1 - z0
	var n := int(length / 0.45)
	for i in n + 1:
		var t := i * length / n
		_b(Vector3(0.07, 1.05, 0.07), Vector3(x0 + t if along_x else x0, UPPER + 0.52, z0 if along_x else z0 + t), "teal")
	_span(x0 - 0.04, x1 + 0.04, UPPER + 1.05, UPPER + 1.13, z0 - 0.04, z1 + 0.04, "teal")
	var shape := BoxShape3D.new()
	shape.size = Vector3(x1 - x0 + 0.12, 1.4, z1 - z0 + 0.12)
	_solid(shape, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, UPPER + 0.7, (z0 + z1) * 0.5)), FENCE_LAYER)


## The raised terrace opposite the street, with the lettering on its wall.
func _terrace_building() -> void:
	_zone = "office|"
	_offices()
	_zone = ""
	_span(-19.6, 17.4, UPPER - 0.1, UPPER, -30.5, -16.2, "concrete", 1)
	_label("רשת אורט לקידום החינוך המדעי והטכנולוגי", Vector3(-4.5, 2.7, -16.15), 0.0, 0.7, Color(0.12, 0.35, 0.38))
	_rail(-19.55, 17.35, -16.25, -16.25)
	_rail(-19.55, 17.35, -30.45, -30.45)
	_rail(-19.55, -19.55, -30.45, -16.25)
	# Hedge under the lettering.
	_span(-19.4, 6.5, 0, 1.8, -16.2, -15.4, "leaves", 1)
	# Entrance to the offices, doors open, under a blue awning.
	for px in [11.4, 13.8]:
		_span(px - 0.06, px + 0.06, 0, 2.5, -16.55, -16.05, "teal")
		_span(px - 0.04, px + 0.04, 0, 2.4, -16.1, -15.0, "teal")
	for px in [10.2, 15.0]:
		_span(px - 0.8, px + 0.8, 0.9, 2.3, -16.2, -16.14, "glass")
	_label("חדר מורים  ·  משרד המנהל", Vector3(12.6, 3.05, -14.18), 0.0, 0.24)
	_b(Vector3(7.2, 0.12, 2.0), Vector3(12.9, 2.75, -15.2), "awning")
	for i in 3:
		_span(9.8, 16.0, 0.0, 0.02 + 0.008 * (3 - i), -16.2, -15.3 + i * 0.35, "terracotta")
	# Tables with benches and closed umbrellas upstairs.
	for tx in [-13.0, -5.0, 3.0, 11.0]:
		for tz in [-26.0, -20.5]:
			_b(Vector3(1.8, 0.1, 0.9), Vector3(tx + 1.4, UPPER + 0.76, tz), "wood")
			_b(Vector3(1.6, 0.72, 0.12), Vector3(tx + 1.4, UPPER + 0.36, tz), "wood")
			_b(Vector3(1.8, 0.08, 0.35), Vector3(tx + 1.4, UPPER + 0.44, tz + 0.75), "wood")
			var table := BoxShape3D.new()
			table.size = Vector3(1.8, 0.8, 0.9)
			_solid(table, Transform3D(Basis(), Vector3(tx + 1.4, UPPER + 0.4, tz)), 1)
		_cyl(0.05, 3.0, Vector3(tx, UPPER + 1.5, -23.0), "fence", FENCE_LAYER)
		_cyl(0.32, 2.0, Vector3(tx, UPPER + 2.3, -23.0), "frame", 0, 0.05)


# ---------------------------------------------------------------- dressing

## A rounded shrub of leaf cards.
func _bush(x: float, y: float, z: float, size: float, mat := "leaf_card", cards := 11) -> void:
	var st := _tool(mat)
	for i in cards:
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.35, 1), _rng.randf_range(-1, 1)).normalized()
		var at := Vector3(x, y, z) + dir * size * _rng.randf_range(0.2, 0.65)
		var normal := (dir + Vector3(0, 0.5, 0)).normalized()
		var right := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
		var up := right.cross(Vector3(_rng.randf_range(-0.5, 0.5), 1, _rng.randf_range(-0.5, 0.5)).normalized()).cross(right)
		var span := size * _rng.randf_range(0.8, 1.25)
		var a := at - right * span * 0.5 + up * span * 0.5
		var b := at + right * span * 0.5 + up * span * 0.5
		Geo.quad(st, [a, b, b - up * span, a - up * span], [normal, normal, normal, normal],
			[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


## Clumps of dry grass scattered over a rectangle.
func _weeds(x0: float, x1: float, z0: float, z1: float, count: int, y := 0.0) -> void:
	var st := _tool("tuft")
	for i in count:
		var at := Vector3(_rng.randf_range(x0, x1), y, _rng.randf_range(z0, z1))
		var tall := _rng.randf_range(0.18, 0.42)
		var yaw := _rng.randf() * PI
		for k in 2:
			var right := Vector3(cos(yaw + k * PI * 0.5), 0, sin(yaw + k * PI * 0.5)) * tall
			Geo.quad(st, [at - right + Vector3(0, tall, 0), at + right + Vector3(0, tall, 0), at + right, at - right],
				[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP],
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


## A 1990s street lamp: concrete post, curved arm and a lantern over the road.
func _lamp(x: float, z: float, toward: float) -> void:
	_cyl(0.11, 6.2, Vector3(x, 3.1, z), "concrete", FENCE_LAYER, 0.07, 7)
	_b(Vector3(0.09, 0.09, 1.3), Vector3(x, 6.15, z + toward * 0.6), "concrete")
	_b(Vector3(0.34, 0.2, 0.7), Vector3(x, 6.08, z + toward * 1.4), "fence")
	_b(Vector3(0.24, 0.07, 0.5), Vector3(x, 5.96, z + toward * 1.4), "car_lamp")


## A green municipal bin.
func _bin(x: float, z: float) -> void:
	_cyl(0.24, 0.72, Vector3(x, 0.45, z), "teal", FENCE_LAYER, 0.3, 9)
	_cyl(0.32, 0.07, Vector3(x, 0.84, z), "sign_dark", 0, -1.0, 9)


func _dressing() -> void:
	for x in [-66.0, -34.0, -12.0, 14.0, 60.0]:
		_lamp(x, 28.55, 1.0)
	for spot in [[-17.2, 21.5], [12.6, 21.0], [-12.0, -14.9], [19.4, 21.4], [-10.0, 27.6], [36.8, 27.6]]:
		_bin(spot[0], spot[1])
	# Manhole covers and patched tar on the road.
	for x in range(-58, 66, 23):
		_cyl(0.42, 0.012, Vector3(x + 3.0, 0.022, 32.0 + (x % 3) * 0.9), "sign_dark", 0, -1.0, 12)
		_shadow(x + 11.0, 35.4, 3.6, 1.8, 0.03)
	# Shrubs along the fences and the foot of the walls.
	var x := -60.0
	while x < 66.0:
		if (x < -23.5 or x > -15.5) and (x < 20.0 or x > 58.0):
			_bush(x, 0.35, FENCE_Z - 0.55, _rng.randf_range(0.55, 0.85))
		x += 2.6
	# Weeds where nobody walks.
	_weeds(-104.0, -30.0, 19.2, 24.4, 160, 0.01)
	_weeds(-55.0, -52.5, -19.0, 8.0, 50)
	_weeds(-73.0, -70.5, -19.0, 20.0, 40)
	_weeds(64.0, 67.6, -34.0, 24.0, 60, 0.012)
	_weeds(-44.0, -2.0, -88.0, -54.0, 260)
	_weeds(-54.0, -42.0, -50.0, -38.0, 60)
	_weeds(-136.0, -112.0, -50.0, 30.0, 220)
	_weeds(-60.0, 48.0, -36.2, -31.5, 200)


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
	for z in [-9.8, 0.0, 7.3, 15.2]:
		_palm(15.6, z, 5.2 + _rng.randf_range(-0.5, 0.8))
	_palm(-18.3, -2.0, 5.6)
	_broad_tree(-12.8, 18.0, 2.8)
	_broad_tree(-3.0, 17.8, 2.3)
	_broad_tree(6.8, 16.2, 3.0)
	_pergola(-14.5, -2.6)
	_pergola(-14.5, 4.0)
	_pergola(-7.0, -10.5)
	# Flagpoles by the entrance.
	for i in 3:
		var fx := 5.4 + i * 1.7
		_cyl(0.06, 7.0, Vector3(fx, 3.5, -14.6), "fence", FENCE_LAYER)
		_flag(Vector3(fx + 0.6, 6.55, -14.6))
	# Potted bougainvillea.
	for pot in [[-9.0, -13.5], [1.5, -13.8], [8.6, -13.0], [-17.0, 9.0]]:
		_cyl(0.3, 0.6, Vector3(pot[0], 0.3, pot[1]), "terracotta", FENCE_LAYER, 0.45)
		_bush(pot[0], 1.0, pot[1], 0.62, "bougain", 16)


## A plain court, as it was before today's coloured surfaces, south-west of the
## buildings. Its exact distance and size are assumptions.
## A straight painted line on the court.
func _court_line(a: Vector2, b: Vector2, width := 0.07) -> void:
	var mid := (a + b) * 0.5
	_b(Vector3(a.distance_to(b) + width * 0.5, 0.01, width), Vector3(mid.x, 0.027, mid.y), "frame", 0,
		atan2(a.y - b.y, b.x - a.x))


func _court_arc(centre: Vector2, radius: float, from: float, to: float, dashed := false) -> void:
	var steps := maxi(8, int(radius * absf(to - from) / 0.35))
	for i in steps:
		if dashed and i % 2 == 1:
			continue
		var a := lerpf(from, to, i / float(steps))
		var b := lerpf(from, to, (i + 1) / float(steps))
		_court_line(centre + Vector2.from_angle(a) * radius, centre + Vector2.from_angle(b) * radius)


## Markings to the FIBA measures of the early 1990s: a 28 x 15 m court, the
## trapezoid key and the three-point line at 6.25 m (see basketball.gd).
func _sports_court() -> void:
	_span(-37.0, -9.0, 0.0, 0.02, -134.0, -92.0, "asphalt")
	var centre := Basketball.MID
	var half := Vector2(Basketball.HALF_WIDTH, Basketball.HALF_LENGTH)
	var paint := _tool("court_key")
	for side in [-1.0, 1.0]:
		_court_line(centre + Vector2(side * half.x, -half.y), centre + Vector2(side * half.x, half.y))
		_court_line(centre + Vector2(-half.x, side * half.y), centre + Vector2(half.x, side * half.y))
	_court_line(centre - Vector2(half.x, 0), centre + Vector2(half.x, 0))
	_court_arc(centre, Basketball.CIRCLE, 0.0, TAU)
	for which in 2:
		var into := -1.0 if which == 1 else 1.0
		var line := centre.y - into * half.y
		var rim := Basketball.rim_of(which)
		var basket := Vector2(rim.x, rim.z)
		var base := Basketball.KEY_BASE
		var top := Basketball.KEY_TOP
		var throw := line + into * Basketball.KEY_LENGTH
		var key := [Vector3(centre.x - base, 0.023, line), Vector3(centre.x + base, 0.023, line),
			Vector3(centre.x + top, 0.023, throw), Vector3(centre.x - top, 0.023, throw)]
		if which == 0:
			key.reverse()
		Geo.quad(paint, key, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP],
			[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		for side in [-1.0, 1.0]:
			_court_line(Vector2(centre.x + side * base, line), Vector2(centre.x + side * top, throw))
			# The marks where players line up for a free throw.
			for out in [1.75, 2.6, 3.45, 4.3]:
				var x: float = centre.x + side * lerpf(base, top, out / Basketball.KEY_LENGTH)
				_court_line(Vector2(x, line + into * out), Vector2(x + side * 0.22, line + into * out))
			# Three points: straight by the corners, then the arc.
			_court_line(Vector2(basket.x + side * Basketball.ARC, line), Vector2(basket.x + side * Basketball.ARC, basket.y))
		_court_line(Vector2(centre.x - top, throw), Vector2(centre.x + top, throw))
		var front := PI * 0.5 * into  # the angle towards the half-way line
		_court_arc(basket, Basketball.ARC, front - PI * 0.5, front + PI * 0.5)
		_court_arc(Vector2(centre.x, throw), Basketball.CIRCLE, front - PI * 0.5, front + PI * 0.5)
		_court_arc(Vector2(centre.x, throw), Basketball.CIRCLE, front + PI * 0.5, front + PI * 1.5, true)
		# Post behind the end line, board 1.2 m in, ring 3.05 m up.
		var post := line - into * 0.6
		var board := line + into * Basketball.BOARD_FROM_END
		_cyl(0.1, 3.4, Vector3(centre.x, 1.7, post), "fence", 1)
		_b(Vector3(0.1, 0.1, absf(board - post)), Vector3(centre.x, 3.35, (board + post) * 0.5), "fence")
		_b(Vector3(1.8, 1.05, 0.05), Vector3(centre.x, 3.42, board - into * 0.025), "frame")
		# The painted square on the board.
		for edge in [[0.0, 3.05, 0.6, 0.05], [0.0, 3.5, 0.6, 0.05], [-0.3, 3.27, 0.05, 0.5], [0.3, 3.27, 0.05, 0.5]]:
			_b(Vector3(edge[2], edge[3], 0.012), Vector3(centre.x + edge[0], edge[1], board + into * 0.008), "terracotta")
		_b(Vector3(0.1, 0.04, 0.2), Vector3(centre.x, 3.05, board + into * 0.1), "terracotta")
		for k in 12:  # the ring, 45 cm across
			var a := TAU * k / 12.0
			_b(Vector3(0.125, 0.025, 0.025), Vector3(basket.x + cos(a) * 0.225, 3.05, basket.y + sin(a) * 0.225),
				"terracotta", 0, -a - PI * 0.5)
		for k in 8:
			var a := TAU * k / 8.0
			_b(Vector3(0.012, 0.38, 0.012), Vector3(basket.x + cos(a) * 0.17, 2.85, basket.y + sin(a) * 0.17), "frame")
	# Low chain fence on three sides, open towards the school.
	for run in [[-37.0, -37.0, -134.0, -92.0], [-9.0, -9.0, -134.0, -92.0], [-37.0, -9.0, -134.0, -134.0]]:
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

## Railings from (x0, z0) to (x1, z1), axis-aligned.
func _fence_run(x0: float, x1: float, z0: float, z1: float) -> void:
	var along_x := z0 == z1
	var length := x1 - x0 if along_x else z1 - z0
	var mid := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	var size := func(h: float, thick: float) -> Vector3:
		return Vector3(length, h, thick) if along_x else Vector3(thick, h, length)
	_b(size.call(0.35, 0.24), mid + Vector3(0, 0.175, 0), "concrete")
	var t := 0.0
	while t <= length:
		_b(Vector3(0.05, 1.75, 0.05), Vector3(x0 + t if along_x else x0, 1.2, z0 if along_x else z0 + t), "fence")
		t += 0.24
	_b(size.call(0.06, 0.08), mid + Vector3(0, 1.91, 0), "fence")
	_b(size.call(0.06, 0.08), mid + Vector3(0, 0.58, 0), "fence")
	var shape := BoxShape3D.new()
	shape.size = size.call(2.0, 0.2)
	_solid(shape, Transform3D(Basis(), mid + Vector3(0, 1.0, 0)), FENCE_LAYER)


## Gate posts with an open leaf swung inwards.
func _gate(x0: float, x1: float) -> void:
	for x in [x0, x1]:
		_span(x - 0.25, x + 0.25, 0, 2.6, FENCE_Z - 0.25, FENCE_Z + 0.25, "cream", 1)
	for i in 12:
		_b(Vector3(0.05, 1.8, 0.05), Vector3(x0 + 0.05, 1.0, FENCE_Z - 0.3 - i * 0.24), "teal")
	_span(x0 + 0.02, x0 + 0.08, 1.9, 1.96, FENCE_Z - 3.0, FENCE_Z - 0.25, "teal")


func _guard_booth(x: float, z: float) -> void:
	_span(x - 0.95, x + 0.95, 0, 1.1, z - 0.95, z + 0.95, "cream_dark", 1)
	for px in [-0.9, 0.9]:
		for pz in [-0.9, 0.9]:
			_b(Vector3(0.1, 1.2, 0.1), Vector3(x + px, 1.7, z + pz), "teal")
	_span(x - 0.9, x + 0.9, 1.15, 2.25, z - 0.9, z - 0.86, "glass")
	_span(x + 0.86, x + 0.9, 1.15, 2.25, z - 0.9, z + 0.9, "glass")
	_span(x - 0.9, x + 0.9, 1.15, 2.25, z + 0.86, z + 0.9, "glass")
	_span(x - 1.3, x + 1.3, 2.3, 2.45, z - 1.3, z + 1.3, "awning")
	_shadow(x, z, 3.4, 3.4)
	_label("שומר", Vector3(x - 0.97, 0.75, z), -PI * 0.5, 0.28, Color(0.1, 0.15, 0.3))


func _fence_and_gate() -> void:
	_fence_run(-72.0, -22.6, FENCE_Z, FENCE_Z)
	_fence_run(-16.4, 38.0, FENCE_Z, FENCE_Z)
	_fence_run(43.5, SIDE_FENCE_X, FENCE_Z, FENCE_Z)
	_fence_run(SIDE_FENCE_X, SIDE_FENCE_X, -36.0, FENCE_Z)
	_gate(-22.6, -16.4)
	_b(Vector3(3.4, 0.7, 0.1), Vector3(-13.9, 2.35, FENCE_Z + 0.1), "sign_blue")
	_label("אורט ביאליק", Vector3(-13.9, 2.35, FENCE_Z + 0.17), 0.0, 0.5)
	# North-west entrance: gate, raised barrier and the guard's booth.
	_gate(38.0, 43.5)
	_guard_booth(44.6, 22.4)
	_cyl(0.12, 1.1, Vector3(43.0, 0.55, FENCE_Z + 0.6), "frame", FENCE_LAYER)
	for i in 10:
		var t := 0.25 + i * 0.45
		_add_mesh_box(Vector3(0.45, 0.1, 0.08), Basis(Vector3.BACK, -1.05),
			Vector3(43.0 - cos(1.05) * t, 1.05 + sin(1.05) * t, FENCE_Z + 0.6), "flower" if i % 2 == 0 else "frame")
	_b(Vector3(3.4, 0.5, 0.1), Vector3(47.0, 2.3, FENCE_Z + 0.1), "sign_blue")
	_label("כניסה צפון-מערבית", Vector3(47.0, 2.3, FENCE_Z + 0.17), 0.0, 0.3)
	_street_sign("ניר עם", -10.0, 28.4)


func _street_sign(text: String, x: float, z: float) -> void:
	_cyl(0.06, 2.9, Vector3(x, 1.45, z), "teal", FENCE_LAYER)
	_b(Vector3(1.5, 0.45, 0.07), Vector3(x, 2.95, z), "sign_dark")
	_label(text, Vector3(x, 2.95, z + 0.05), 0.0, 0.32)
	_label(text, Vector3(x, 2.95, z - 0.05), PI, 0.32)


func _park(parts: Dictionary, x: float, z: float, yaw: float, lean := 0.0) -> void:
	var place := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean), Vector3(x, 0.12, z))
	for key in parts:
		_add_mesh(parts[key], place, key)


## Motorcycles and scooters outside the fence, pupils' bicycles chained to it.
## The motor ones can be ridden, so they are only listed here (see vehicles.gd).
func _two_wheelers() -> void:
	var bikes := [
		{"kind": "big", "paint": "car_white", "accent": "car_blue", "square": true},  # TSX
		{"kind": "big", "paint": "car_red", "accent": "car_white", "square": true},  # TSW
		{"kind": "moped", "paint": "car_white", "accent": "car_red", "square": false},  # DT50
		{"kind": "scooter", "paint": "car_green", "square": true},  # Typhoon
		{"kind": "scooter", "paint": "car_red", "square": false},  # Sanyang 50
		{"kind": "big", "paint": "car_blue", "accent": "car_white", "square": true},
		{"kind": "scooter", "paint": "car_white", "square": false},
		{"kind": "scooter", "paint": "car_trim", "square": true},
	]
	for i in bikes.size():
		bikes[i].pos = Vector3(46.6 + i * 1.35, 0.12, FENCE_Z + 1.25)
		bikes[i].yaw = PI  # facing the street, ready to ride off
		bikes[i].id = 20 + i
		map_vehicles.append(bikes[i])
	var paints := ["car_red", "car_blue", "car_green", "car_trim", "car_beige", "car_white"]
	var frames := []
	for paint in paints:
		frames.append(TwoWheelers.bicycle(paint))
	var fz := FENCE_Z + 0.42
	for i in 9:
		var x := 21.0 + i * 1.75
		if Fleet.painted:
			var spec := {"kind": "bicycle", "paint": paints[i % paints.size()]}
			for level in 2:
				var parts := Fleet.shape(spec, level)
				for key in parts:
					var mi := MeshInstance3D.new()
					mi.mesh = parts[key]
					mi.material_override = Fleet.material(spec, key)
					mi.transform = Transform3D(Basis(Vector3.UP, PI * (0.5 if i % 3 else -0.5)) * Basis(Vector3.BACK, 0.12), Vector3(x, 0.12, fz))
					mi.visibility_range_begin = 0.0 if level == 0 else 14.0
					mi.visibility_range_end = 14.0 if level == 0 else 70.0
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(mi)
		else:
			_park(frames[i % frames.size()], x, fz, PI * (0.5 if i % 3 else -0.5), 0.12)
		# The chain round the fence.
		_add_mesh_box(Vector3(0.04, 0.04, 0.34), Basis(Vector3.RIGHT, -0.35), Vector3(x + 0.1, 0.78, FENCE_Z + 0.16), "car_chrome")
		_add_mesh_box(Vector3(0.09, 0.11, 0.06), Basis(), Vector3(x + 0.1, 0.72, FENCE_Z + 0.3), "car_beige")
		_shadow(x, fz, 1.9, 0.6, 0.135)
	var rack := BoxShape3D.new()
	rack.size = Vector3(17.0, 1.0, 0.45)
	_solid(rack, Transform3D(Basis(), Vector3(28.0, 0.6, fz)), FENCE_LAYER)


## Cars of the period, parked along the school side. All can be driven.
func _parked_cars() -> void:
	var paints := ["car_white", "car_blue", "car_beige", "car_green", "car_white"]
	var styles := ["saloon", "wagon", "hatch", "saloon", "pickup", "hatch", "saloon", "wagon", "hatch"]
	var i := 0
	for x in [-38.0, -31.0, 1.5, 9.5, 16.0, 22.0, 28.0, 49.0, 56.0]:
		map_vehicles.append({"kind": "car", "paint": paints[i % paints.size()], "style": styles[i],
			"pos": Vector3(x, 0.0, CARS_Z), "yaw": PI * 0.5, "id": 1 + i})
		i += 1


## Wooden poles and sagging wires along the far pavement.
func _power_lines() -> void:
	var xs := [-72.4, -52.0, -34.0, -16.0, 14.0, 36.0, 58.0]
	for i in xs.size():
		var x: float = xs[i]
		_cyl(0.14, 8.0, Vector3(x, 4.0, 40.1), "wood", FENCE_LAYER, 0.1)
		_b(Vector3(0.1, 0.1, 1.5), Vector3(x, 7.7, 40.1), "wood")
		if i + 1 < xs.size():
			var span: float = xs[i + 1] - x
			for dz in [-0.65, 0.0, 0.65]:
				for k in 6:
					var t0 := k / 6.0
					var t1 := (k + 1) / 6.0
					var a := Vector3(x + span * t0, 7.75 - sin(t0 * PI) * 0.45, 40.1 + dz)
					var c := Vector3(x + span * t1, 7.75 - sin(t1 * PI) * 0.45, 40.1 + dz)
					var run := c - a
					_add_mesh_box(Vector3(run.length(), 0.025, 0.025), Basis(Vector3.BACK, atan2(run.y, run.x)),
						(a + c) * 0.5, "cable")


## Placeholders for what lies further out.
func _surroundings() -> void:
	# Flats behind the school and beyond HaGalil street.
	for row in [[-215.0, -190.0, 0.0, 26.0, 15]]:
		for n in int(row[4]):
			var width := 14.0 + (n % 3) * 3.0
			var h := FLOOR_H * (2 + (n * 7) % 3)
			var along: bool = row[2] == 0.0
			var centre := Vector3(row[1] + n * row[3], h * 0.5, row[0]) if along else Vector3(row[1], h * 0.5, -52.0 + n * row[3])
			var size := Vector3(width, h, 8.0) if along else Vector3(8.0, h, width)
			_b(size, centre, "cream_dark" if n % 3 == 0 else "cream")
			var face := Vector3(0, 0, 4.03) if along else Vector3(-4.03, 0, 0)
			_card("house", centre + face, Vector3(width, 0, 0) if along else Vector3(0, 0, width), Vector3(0, h, 0),
				face.normalized(), Rect2(0, 0, width / 6.0, h / (FLOOR_H * 2.0)))
			_b(Vector3(size.x + 0.4, 0.2, size.z + 0.4), centre + Vector3(0, h * 0.5 + 0.1, 0), "concrete")
	for tx in [-55, -41, -22, -2, 19, 40, 55]:
		_broad_tree(tx + 6, -72.0, 2.6)
	_power_lines()
	_hood = Hood.new(self)
	_hood.build()
	_sabinia = Sabinia.new(self, _hood)
	_sabinia.build()


## Invisible walls: the campus and the sports ground south-west of it; the
## neighbourhood builds its own. [x0, x1, z0, z1]
func _bounds_walls() -> void:
	_hood.walls()
	_sabinia.walls()
	for wall in [[72.5, 72.5, -52.0, 29.3], [72.5, 89.5, 29.3, 29.3], [0.0, 72.5, -52.0, -52.0],
			[0.0, 0.0, -195.0, -52.0], [-125.0, 0.0, -195.0, -195.0], [-125.0, -125.0, -195.0, -52.0],
			[-138.0, -125.0, -52.0, -52.0]]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(wall[1] - wall[0] + 1.0, 8, wall[3] - wall[2] + 1.0)
		_solid(shape, Transform3D(Basis(), Vector3((wall[0] + wall[1]) * 0.5, 4, (wall[2] + wall[3]) * 0.5)), 1)


# ---------------------------------------------------------------- football ground

func _oval(r: float, steps := 20) -> PackedVector2Array:
	var points := PackedVector2Array()
	for end in [1.0, -1.0]:
		for i in steps + 1:
			var a: float = -PI * 0.5 + PI * i / steps + (0.0 if end > 0 else PI)
			points.append(PITCH + Vector2(end * PITCH_S + cos(a) * r, sin(a) * r))
	return points


## A flat band between two radii of the running track's shape.
func _ring(r0: float, r1: float, y: float, mat: String) -> void:
	var inner := _oval(r0)
	var outer := _oval(r1)
	var st := _tool(mat)
	var up := Vector3.UP
	var at := func(p: Vector2) -> Vector3: return Vector3(p.x, y, p.y)
	for i in inner.size():
		var j := (i + 1) % inner.size()
		Geo.quad(st, [at.call(inner[i]), at.call(outer[i]), at.call(outer[j]), at.call(inner[j])],
			[up, up, up, up], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])


func _line(x0: float, x1: float, z0: float, z1: float, y := 0.032) -> void:
	_span(x0 - 0.07, x1 + 0.07, y - 0.008, y, z0 - 0.07, z1 + 0.07, "frame")


func _goal(x: float, inward: float) -> void:
	var back := x - inward * 1.8
	for z in [PITCH.y - 3.66, PITCH.y + 3.66]:
		_cyl(0.08, 2.44, Vector3(x, 1.22, z), "frame", FENCE_LAYER)
		_cyl(0.05, 1.8, Vector3(back, 0.9, z), "frame")
		_add_mesh_box(Vector3(Vector2(1.8, 0.64).length(), 0.06, 0.06),
			Basis(Vector3.BACK, atan2(0.64 * inward, 1.8)), Vector3((x + back) * 0.5, 2.12, z), "frame")
		_card("chain", Vector3((x + back) * 0.5, 0.95, z), Vector3(1.8, 0, 0), Vector3(0, 1.9, 0), Vector3(0, 0, 1),
			Rect2(0, 0, 6.0, 6.3))
	_b(Vector3(0.12, 0.12, 7.44), Vector3(x, 2.44, PITCH.y), "frame")
	_card("chain", Vector3(back, 0.9, PITCH.y), Vector3(0, 0, 7.32), Vector3(0, 1.8, 0), Vector3(1, 0, 0),
		Rect2(0, 0, 24.0, 6.0))


## Concrete stand facing the pitch; a hidden ramp lets the player climb it.
func _tribune(x0: float, x1: float, z_front: float, steps: int) -> void:
	var rise := 0.42
	var deep := 0.8
	for i in steps:
		_span(x0, x1, 0, (i + 1) * rise, z_front + i * deep, z_front + (i + 1) * deep, "concrete")
		_span(x0, x1, (i + 1) * rise, (i + 1) * rise + 0.03, z_front + i * deep, z_front + i * deep + 0.14, "frame")
	var top := steps * rise
	var z_back := z_front + steps * deep
	var points := PackedVector3Array()
	for x in [x0, x1]:
		points.append_array([Vector3(x, 0, z_front - deep), Vector3(x, top, z_front + (steps - 1) * deep),
			Vector3(x, top, z_back), Vector3(x, 0, z_back)])
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = points
	_solid(wedge, Transform3D(), 1)
	var x := x0
	while x <= x1 + 0.01:
		_cyl(0.05, 1.0, Vector3(x, top + 0.5, z_back - 0.08), "teal")
		x += 2.0
	_span(x0, x1, top + 0.98, top + 1.05, z_back - 0.12, z_back - 0.04, "teal")
	var rail := BoxShape3D.new()
	rail.size = Vector3(x1 - x0, 1.3, 0.15)
	_solid(rail, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, top + 0.65, z_back - 0.08)), FENCE_LAYER)
	_shadow((x0 + x1) * 0.5, z_back + 0.6, x1 - x0, 2.4, 0.03)


func _chain_run(x0: float, x1: float, z0: float, z1: float) -> void:
	var along_x := z0 == z1
	var length := x1 - x0 if along_x else z1 - z0
	var t := 0.0
	while t <= length + 0.01:
		_cyl(0.06, 2.4, Vector3(x0 + t if along_x else x0, 1.2, z0 if along_x else z0 + t), "fence")
		t += 4.0
	_card("chain", Vector3((x0 + x1) * 0.5, 1.2, (z0 + z1) * 0.5),
		Vector3(length, 0, 0) if along_x else Vector3(0, 0, length), Vector3(0, 2.2, 0),
		Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0), Rect2(0, 0, length / 0.6, 2.2 / 0.6))


## The football pitch, running track and stands, plainer than today's: patchy
## grass, one full pitch, concrete steps. South-west of the buildings, long side
## along HaHagana. Its place and its 1990s look are estimates.
func _stadium() -> void:
	var c := PITCH
	_zone = "field|"
	_ring(0.0, TRACK_IN, 0.012, "pitch")
	_ring(TRACK_IN, TRACK_OUT, 0.020, "track")
	for r in [TRACK_IN + 0.1, TRACK_IN + 1.45, TRACK_IN + 2.8, TRACK_IN + 4.15, TRACK_OUT - 0.1]:
		_ring(r - 0.05, r + 0.05, 0.028, "frame")
	# The sprint straight in front of the stands runs on past both bends.
	var half := PITCH_S + TRACK_OUT
	_span(c.x - half, c.x + half, 0.0, 0.018, c.y + TRACK_OUT, c.y + TRACK_OUT + 5.4, "track")
	for k in 5:
		_line(c.x - half, c.x + half, c.y + TRACK_OUT + 0.1 + k * 1.3, c.y + TRACK_OUT + 0.1 + k * 1.3, 0.03)
	_line(c.x - half + 3.0, c.x - half + 3.0, c.y + TRACK_OUT, c.y + TRACK_OUT + 5.4, 0.033)
	_line(c.x + half - 6.0, c.x + half - 6.0, c.y + TRACK_OUT, c.y + TRACK_OUT + 5.4, 0.033)
	# Football lines.
	var x0 := c.x - 36.0
	var x1 := c.x + 36.0
	var z0 := c.y - 21.0
	var z1 := c.y + 21.0
	_line(x0, x1, z0, z0)
	_line(x0, x1, z1, z1)
	_line(x0, x0, z0, z1)
	_line(x1, x1, z0, z1)
	_line(c.x, c.x, z0, z1)
	for end in [[x0, 1.0], [x1, -1.0]]:
		var gx: float = end[0]
		var inward: float = end[1]
		for box in [[13.0, 16.0], [5.0, 8.0]]:
			var reach: float = gx + inward * float(box[0])
			_line(minf(gx, reach), maxf(gx, reach), c.y - box[1], c.y - box[1])
			_line(minf(gx, reach), maxf(gx, reach), c.y + box[1], c.y + box[1])
			_line(reach, reach, c.y - box[1], c.y + box[1])
		_goal(gx, inward)
		# Worn earth in front of the goal.
		for patch in [[1.8, 0.0, 3.2], [3.4, 1.6, 2.0], [2.6, -2.0, 1.8]]:
			_cyl(patch[2], 0.01, Vector3(gx + inward * patch[0], 0.014, c.y + patch[1]), "soil", 0, -1.0, 14)
	for i in 32:
		var a := TAU * i / 32.0
		_add_mesh_box(Vector3(1.6, 0.008, 0.12), Basis(Vector3.UP, -a - PI * 0.5),
			Vector3(c.x + cos(a) * 8.0, 0.028, c.y + sin(a) * 8.0), "frame")
	_cyl(2.6, 0.01, Vector3(c.x, 0.014, c.y), "soil", 0, -1.0, 14)
	# Stands: a low section and a deeper one, as in the photo.
	# The gap between them is the way in from the school side.
	_tribune(-40.0, -8.0, c.y + 35.0, 4)
	_tribune(-4.0, 32.0, c.y + 35.0, 8)
	_zone = ""
	# Fence on the far side and behind the south goal, and a belt of trees there.
	_chain_run(-122.0, -122.0, -192.0, -62.0)
	_chain_run(-122.0, -58.0, -192.0, -192.0)
	var z := -186.0
	while z <= -66.0:
		_broad_tree(-127.0 + _rng.randf_range(-1.2, 1.2), z, _rng.randf_range(2.6, 3.6))
		z += 7.5
	var outlines := []
	for r in [TRACK_OUT, TRACK_IN]:
		var outline := PackedVector2Array()
		for p in _oval(r, 10):
			var at := FIELD * Vector3(p.x, 0, p.y)
			outline.append(Vector2(at.x, at.z))
		outlines.append(outline)
	map_ovals = [[outlines[0], Color(0.62, 0.55, 0.50)], [outlines[1], Color(0.32, 0.52, 0.26)]]


## Three red benches along the street side of the courtyard.
func _benches() -> void:
	var z := 14.3
	for x in [-11.5, -2.8, 5.9]:
		for k in 3:
			_b(Vector3(2.0, 0.06, 0.13), Vector3(x, 0.46, z - 0.16 + k * 0.16), "bench_red")
		for k in 2:
			_b(Vector3(2.0, 0.13, 0.05), Vector3(x, 0.66 + k * 0.18, z + 0.28 + k * 0.03), "bench_red")
		for dx in [-0.85, 0.85]:
			_b(Vector3(0.08, 0.44, 0.45), Vector3(x + dx, 0.22, z), "sign_dark")
			_b(Vector3(0.07, 0.5, 0.06), Vector3(x + dx, 0.68, z + 0.27), "sign_dark")
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.0, 0.95, 0.55)
		_solid(shape, Transform3D(Basis(), Vector3(x, 0.48, z + 0.08)), FENCE_LAYER)
		_shadow(x, z, 2.4, 0.9)


# ---------------------------------------------------------------- student club

func _chair(x: float, z: float, yaw: float, mat: String) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var at := Vector3(x, 0, z)
	_add_mesh_box(Vector3(0.48, 0.07, 0.46), basis, at + Vector3(0, 0.46, 0), mat)
	_add_mesh_box(Vector3(0.48, 0.46, 0.06), basis, at + basis * Vector3(0, 0.74, 0.21), mat)
	for dx in [-0.2, 0.2]:
		for dz in [-0.19, 0.19]:
			_add_mesh_box(Vector3(0.04, 0.45, 0.04), basis, at + basis * Vector3(dx, 0.23, dz), "club_grey")
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 0.9, 0.5)
	_solid(shape, Transform3D(basis, at + Vector3(0, 0.45, 0)), FENCE_LAYER)


## "Beit HaTalmid", the pupils' club: chairs, poufs, books and a television.
func _club() -> void:
	# Shell, inside the low strip.
	_span(-20.1, -19.9, 0, 3.5, -16.0, -10.7, "cream", 1)
	_span(-20.1, -19.9, 0, 3.5, -9.3, -4.0, "cream", 1)
	_span(-20.1, -19.9, 2.5, 3.5, -10.7, -9.3, "cream", 1)
	_span(-28.6, -28.4, 0, 3.5, -16.0, -4.0, "cream", 1)
	for z in [-10.76, -9.24]:
		_span(-20.14, -19.86, 0, 2.55, z - 0.06, z + 0.06, "teal")
	_span(-20.14, -19.86, 2.5, 2.6, -10.8, -9.2, "teal")
	_b(Vector3(0.08, 0.62, 3.4), Vector3(-19.66, 3.14, -10.0), "sign_blue")
	_label("בית התלמיד", Vector3(-19.6, 3.14, -10.0), PI * 0.5, 0.46)

	_zone = "club|"
	_span(-28.4, -20.1, 0.02, 0.035, -16.0, -4.0, "terrazzo")
	_span(-28.4, -20.1, 3.42, 3.49, -16.0, -4.0, "int_wall")
	_painted(-28.4, -28.37, 0.0, -16.0, -4.0, 3.42)
	_painted(-20.13, -20.1, 0.0, -16.0, -10.7, 3.42)
	_painted(-20.13, -20.1, 0.0, -9.3, -4.0, 3.42)
	_painted(-28.4, -20.1, 0.0, -16.0, -15.97, 3.42)
	_painted(-28.4, -20.1, 0.0, -4.03, -4.0, 3.42)
	_b(Vector3(1.3, 2.4, 0.07), Vector3(-20.8, 1.2, -10.73), "int_door")
	for z in [-13.0, -7.0]:
		_b(Vector3(0.35, 0.07, 1.8), Vector3(-24.2, 3.36, z), "glow")
	# Bookshelves along the back wall.
	var covers := ["club_red", "club_blue", "club_yellow", "club_green", "club_grey"]
	for unit in 3:
		var z := -14.6 + unit * 2.5
		for side in [-1.05, 1.05]:
			_b(Vector3(0.36, 2.0, 0.07), Vector3(-28.18, 1.0, z + side), "club_wood")
		for shelf in 5:
			_b(Vector3(0.36, 0.05, 2.1), Vector3(-28.18, 0.12 + shelf * 0.45, z), "club_wood")
		for shelf in 4:
			var at := z - 0.98
			while at < z + 0.9:
				var w := _rng.randf_range(0.07, 0.15)
				var h := _rng.randf_range(0.24, 0.36)
				_b(Vector3(0.24, h, w - 0.01), Vector3(-28.18, 0.145 + shelf * 0.45 + h * 0.5, at + w * 0.5),
					covers[_rng.randi() % covers.size()])
				at += w
	var books := BoxShape3D.new()
	books.size = Vector3(0.45, 2.0, 7.3)
	_solid(books, Transform3D(Basis(), Vector3(-28.18, 1.0, -12.1)), FENCE_LAYER)
	# The television, a deep set of the period, on a low cabinet.
	_b(Vector3(1.4, 0.6, 0.6), Vector3(-24.4, 0.3, -15.6), "club_wood", FENCE_LAYER)
	_b(Vector3(0.95, 0.74, 0.55), Vector3(-24.4, 0.97, -15.62), "club_grey")
	_b(Vector3(0.68, 0.52, 0.02), Vector3(-24.48, 0.99, -15.335), "tv_screen")
	for k in 3:
		_b(Vector3(0.07, 0.07, 0.03), Vector3(-24.02, 0.78 + k * 0.13, -15.33), "frame")
	for dx in [-0.2, 0.2]:
		_add_mesh_box(Vector3(0.02, 0.5, 0.02), Basis(Vector3.BACK, -dx * 2.5), Vector3(-24.4 + dx, 1.55, -15.62), "club_grey")
	_b(Vector3(3.6, 0.012, 3.2), Vector3(-24.4, 0.044, -13.2), "club_red")
	for i in 3:
		_chair(-25.5 + i * 1.1, -12.6, 0.0, "club_blue")
	_chair(-26.8, -13.6, 0.7, "club_blue")
	_chair(-22.0, -13.6, -0.7, "club_blue")
	# Poufs round a low table at the other end.
	_cyl(0.55, 0.06, Vector3(-24.6, 0.42, -6.6), "club_wood", 0, -1.0, 14)
	_cyl(0.08, 0.4, Vector3(-24.6, 0.21, -6.6), "club_grey", FENCE_LAYER)
	for pouf in [[-26.0, -6.2, "club_red"], [-24.9, -5.0, "club_yellow"], [-23.2, -5.9, "club_green"],
			[-25.4, -8.0, "club_blue"], [-23.4, -7.6, "club_red"], [-27.0, -5.0, "club_yellow"]]:
		_cyl(0.42, 0.42, Vector3(pouf[0], 0.24, pouf[1]), pouf[2], FENCE_LAYER, 0.3, 12)
	_label("בית התלמיד", Vector3(-24.2, 2.7, -4.04), PI, 0.3, Color(0.1, 0.2, 0.4))
	_zone = ""
