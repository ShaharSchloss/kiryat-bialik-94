extends Node3D
## Materials and helpers shared by the world builders
## (campus_builder.gd and map_builder.gd).

const Tex := preload("res://scripts/textures.gd")

var _mats := {}


# ---------------------------------------------------------------- materials

func _textured(tex: Texture2D, tile_m: float, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	return m


func _flat(color: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _facade(wall: Color, window: Vector2i, shutter: bool, seed_value: int) -> StandardMaterial3D:
	var maps := Tex.facade(wall, window, shutter, seed_value)
	var m := _textured(maps[0], 12.0)
	m.emission_enabled = true
	m.emission_texture = maps[1]
	m.emission = Color.BLACK
	m.emission_energy_multiplier = 1.3
	return m


func _materials() -> void:
	_mats["asphalt"] = _textured(Tex.asphalt(), 8.0, 0.8)
	_mats["pavers"] = _textured(Tex.pavers(), 2.0)
	_mats["soil"] = _textured(Tex.grain(Color(0.50, 0.44, 0.32), 0.12, 0.5, 21), 6.0)
	_mats["concrete"] = _textured(Tex.grain(Color(0.64, 0.62, 0.58), 0.08, 0.35, 5), 4.0)
	_mats["curb_red"] = _textured(Tex.curb(Color(0.72, 0.10, 0.08), Color(0.90, 0.90, 0.86)), 1.6)
	_mats["curb_blue"] = _textured(Tex.curb(Color(0.08, 0.25, 0.65), Color(0.90, 0.90, 0.86)), 1.6)
	_mats["school"] = _facade(Color(0.74, 0.70, 0.62), Vector2i(48, 26), false, 31)
	_mats["stucco_a"] = _facade(Color(0.82, 0.74, 0.62), Vector2i(30, 28), true, 41)
	_mats["stucco_b"] = _facade(Color(0.76, 0.78, 0.74), Vector2i(26, 28), true, 43)
	_mats["line"] = _flat(Color(0.86, 0.86, 0.82), 0.7)
	_mats["metal"] = _flat(Color(0.24, 0.26, 0.28), 0.5, 0.7)
	_mats["white"] = _flat(Color(0.88, 0.88, 0.85))
	_mats["trunk"] = _flat(Color(0.34, 0.25, 0.17), 1.0)
	_mats["leaves"] = _textured(Tex.grain(Color(0.17, 0.31, 0.13), 0.35, 0.8, 9, 64), 1.5)
	_mats["sign_blue"] = _flat(Color(0.05, 0.20, 0.45), 0.6)
	_mats["bus_yellow"] = _flat(Color(0.90, 0.68, 0.08), 0.6)
	var glow := _flat(Color(1.0, 0.8, 0.45))
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.72, 0.35)
	glow.emission_energy_multiplier = 2.5
	_mats["glow"] = glow


# ---------------------------------------------------------------- helpers

## Box resting with its centre at `pos`. layer 0 = visual only.
func _box(size: Vector3, pos: Vector3, mat: String, layer := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _mats[mat]
	mi.position = pos
	add_child(mi)
	if layer > 0:
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		mi.add_child(body)
	return mi


func _cylinder(radius: float, height: float, pos: Vector3, mat: String, solid := false) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = _mats[mat]
	mi.position = pos
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = height
		shape.shape = cyl
		body.add_child(shape)
		mi.add_child(body)


func _label(text: String, pos: Vector3, yaw: float, height_m: float, color := Color.WHITE) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = height_m / 96.0
	label.outline_size = 12
	label.modulate = color
	label.position = pos
	label.rotation.y = yaw
	label.double_sided = false
	add_child(label)


# ---------------------------------------------------------------- world

func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.24, 0.45)
	sky_mat.sky_horizon_color = Color(0.93, 0.58, 0.36)
	sky_mat.ground_horizon_color = Color(0.55, 0.40, 0.32)
	sky_mat.ground_bottom_color = Color(0.18, 0.14, 0.12)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.52, 0.66)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.52, 0.42)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.15
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-26.0), deg_to_rad(52.0), 0)
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


## Low slab with sloped edges, so the character can step on it. Cars ignore it.
func _curb_strip(size: Vector3, pos: Vector3, mat: String) -> void:
	_box(size, pos, mat, 0)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = Vector3(pos.x, 0, pos.z)
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x in [-size.x * 0.5, size.x * 0.5]:
		points.append(Vector3(x, -0.05, -size.z * 0.5 - 0.15))
		points.append(Vector3(x, -0.05, size.z * 0.5 + 0.15))
		points.append(Vector3(x, size.y, -size.z * 0.5))
		points.append(Vector3(x, size.y, size.z * 0.5))
	hull.points = points
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)
	add_child(body)
