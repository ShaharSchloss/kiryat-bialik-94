extends Node3D
## Greybox block around a school: road, sidewalks, school yard, apartment blocks,
## street props. The layout is invented; it is NOT yet based on real map data.

const Tex := preload("res://scripts/textures.gd")

var _mats := {}


func build() -> void:
	_materials()
	_environment()
	_ground_and_road()
	_school()
	_apartments()
	_props()
	_bounds()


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


func _ground_and_road() -> void:
	_box(Vector3(160, 1, 120), Vector3(0, -0.5, 0), "soil")
	# Main street runs east-west.
	_box(Vector3(160, 0.02, 10), Vector3(0, 0.01, 0), "asphalt", 0)
	for i in range(-19, 20):
		_box(Vector3(2.2, 0.01, 0.14), Vector3(i * 4.0, 0.025, 0), "line", 0)
	# Crosswalk in front of the school gate.
	for i in 8:
		_box(Vector3(4.0, 0.012, 0.6), Vector3(-6, 0.027, -4.2 + i * 1.2), "line", 0)
	for side in [-1.0, 1.0]:
		var curb_mat := "curb_red" if side < 0 else "curb_blue"
		_curb_strip(Vector3(160, 0.12, 0.3), Vector3(0, 0.06, side * 5.15), curb_mat)
		_curb_strip(Vector3(160, 0.11, 3.2), Vector3(0, 0.055, side * 6.9), "pavers")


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


func _school() -> void:
	_box(Vector3(56, 0.04, 32), Vector3(0, 0.02, -25), "concrete", 0)
	# Fence with a gate opening in the middle.
	for i in range(-28, 29):
		var x := float(i)
		if x > -9.0 and x < -3.0:
			continue
		_box(Vector3(0.07, 1.6, 0.07), Vector3(x, 0.8, -9.2), "metal", 0)
	for seg in [[-18.5, 19.0], [12.5, 31.0]]:
		_box(Vector3(seg[1], 0.08, 0.08), Vector3(seg[0], 1.55, -9.2), "metal", 0)
		_box(Vector3(seg[1], 1.6, 0.2), Vector3(seg[0], 0.8, -9.2), "metal", 1).visible = false
	for x in [-9.0, -3.0]:
		_box(Vector3(0.5, 3.8, 0.5), Vector3(x, 1.9, -9.2), "concrete")
	_box(Vector3(6.6, 0.9, 0.25), Vector3(-6, 4.2, -9.2), "sign_blue", 0)
	_label("אורט ביאליק", Vector3(-6, 4.2, -9.05), 0.0, 0.62)
	# Main wing and side wing.
	_box(Vector3(34, 9, 10), Vector3(4, 4.5, -32), "school")
	_box(Vector3(34.6, 0.35, 10.6), Vector3(4, 9.15, -32), "concrete", 0)
	_box(Vector3(10, 6, 18), Vector3(-20, 3, -28), "school")
	_box(Vector3(10.6, 0.35, 18.6), Vector3(-20, 6.15, -28), "concrete", 0)
	# Entrance canopy.
	_box(Vector3(9, 0.3, 3.5), Vector3(-4, 3.2, -25.4), "concrete", 0)
	for x in [-8.0, 0.0]:
		_cylinder(0.14, 3.1, Vector3(x, 1.55, -24.0), "metal", true)
	_box(Vector3(2.8, 2.6, 0.1), Vector3(-4, 1.3, -26.96), "metal", 0)
	_label("בית ספר תיכון", Vector3(-4, 3.95, -26.9), 0.0, 0.7, Color(0.15, 0.12, 0.1))
	# Basketball hoop in the yard.
	_cylinder(0.1, 3.2, Vector3(22, 1.6, -18), "metal", true)
	_box(Vector3(0.12, 1.1, 1.8), Vector3(21.7, 3.3, -18), "white", 0)


func _apartment(x: float, z: float, width: float, floors: int, mat: String) -> void:
	var height := floors * 3.0
	# Raised on pillars, as many Israeli blocks are.
	for px in [-width * 0.5 + 0.4, 0.0, width * 0.5 - 0.4]:
		for pz in [-3.6, 3.6]:
			_cylinder(0.25, 3.0, Vector3(x + px, 1.5, z + pz), "concrete", true)
	_box(Vector3(3.0, 3.0, 4.0), Vector3(x, 1.5, z + 1.0), "concrete")
	_box(Vector3(width, height, 9), Vector3(x, 3.0 + height * 0.5, z), mat)
	# Balconies facing the street.
	for f in floors:
		for bx in [-width * 0.25, width * 0.25]:
			_box(Vector3(3.6, 1.0, 1.0), Vector3(x + bx, 3.5 + f * 3.0, z - 5.0), "concrete", 0)
	var roof := 3.0 + height
	_box(Vector3(width + 0.3, 0.4, 9.3), Vector3(x, roof + 0.2, z), "concrete", 0)
	# Solar water heaters.
	var count := int(width / 3.5)
	for i in count:
		var hx := x - width * 0.5 + 2.0 + i * 3.5
		var panel := _box(Vector3(1.8, 0.1, 1.5), Vector3(hx, roof + 0.95, z - 0.6), "sign_blue", 0)
		panel.rotation.x = deg_to_rad(-32.0)
		_cylinder(0.32, 1.6, Vector3(hx, roof + 1.75, z + 0.5), "white")
		var tank := get_child(get_child_count() - 1) as MeshInstance3D
		tank.rotation.z = PI * 0.5


func _apartments() -> void:
	_apartment(-26, 21, 17, 4, "stucco_a")
	_apartment(-4, 22, 19, 3, "stucco_b")
	_apartment(20, 21, 17, 4, "stucco_a")
	_apartment(44, 21, 19, 4, "stucco_b")
	_apartment(-50, 21, 19, 3, "stucco_b")
	_apartment(44, -22, 18, 4, "stucco_a")
	_apartment(-46, -22, 16, 4, "stucco_b")


func _tree(x: float, z: float) -> void:
	_cylinder(0.22, 2.6, Vector3(x, 1.3, z), "trunk", true)
	for part in [[Vector3(0, 3.3, 0), 1.5], [Vector3(0.9, 2.9, 0.4), 1.0], [Vector3(-0.8, 3.0, -0.5), 1.1]]:
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = part[1]
		mesh.height = part[1] * 1.6
		mesh.radial_segments = 10
		mesh.rings = 6
		mi.mesh = mesh
		mi.material_override = _mats["leaves"]
		mi.position = Vector3(x, 0, z) + part[0]
		add_child(mi)


func _streetlamp(x: float, z: float, toward: float) -> void:
	_cylinder(0.09, 5.4, Vector3(x, 2.7, z), "metal", true)
	_box(Vector3(0.12, 0.12, 1.4), Vector3(x, 5.4, z + toward * 0.65), "metal", 0)
	_box(Vector3(0.36, 0.14, 0.55), Vector3(x, 5.32, z + toward * 1.25), "glow", 0)


func _props() -> void:
	for x in [-58, -40, -22, 14, 32, 50]:
		_tree(x, 7.6)
	for x in [-30, -18, 8, 20]:
		_tree(x, -11.5)
	for x in range(-60, 61, 24):
		_streetlamp(x, -5.9, 1.0)
		_streetlamp(x + 12, 5.9, -1.0)
	# Bollards by the gate.
	for i in 7:
		_cylinder(0.11, 0.9, Vector3(-9.0 + i, 0.45, -5.7), "metal", i == 0 or i == 6)
	# Bus stop.
	_box(Vector3(3.6, 0.12, 1.5), Vector3(9, 2.6, 7.6), "bus_yellow", 0)
	_box(Vector3(3.6, 2.4, 0.1), Vector3(9, 1.3, 8.35), "metal")
	_box(Vector3(2.8, 0.1, 0.45), Vector3(9, 0.55, 8.05), "bus_yellow", 0)
	_box(Vector3(0.1, 2.5, 0.1), Vector3(7.3, 1.3, 6.95), "metal", 0)
	_box(Vector3(0.1, 2.5, 0.1), Vector3(10.7, 1.3, 6.95), "metal", 0)
	_label("תחנת אוטובוס", Vector3(9, 2.3, 8.28), PI, 0.3)
	# Street name sign.
	_cylinder(0.06, 3.0, Vector3(4, 1.5, -5.8), "metal", true)
	_box(Vector3(2.4, 0.6, 0.08), Vector3(4, 3.1, -5.8), "sign_blue", 0)
	_label("רחוב ניר עם", Vector3(4, 3.1, -5.75), 0.0, 0.36)
	_label("רחוב ניר עם", Vector3(4, 3.1, -5.85), PI, 0.36)


## Invisible walls so nobody walks off the edge of the world.
func _bounds() -> void:
	for x in [-66.0, 66.0]:
		_box(Vector3(1, 6, 90), Vector3(x, 3, 0), "metal").visible = false
	for z in [-42.0, 34.0]:
		_box(Vector3(134, 6, 1), Vector3(0, 3, z), "metal").visible = false
