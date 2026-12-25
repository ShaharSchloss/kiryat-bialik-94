extends RefCounted
## Every car and two-wheeler with a rounded, painted body. The ends,
## width, wheels and axles are those of car_mesh_90s.gd, so driving, collisions,
## dents and shadows are the same. Meshes and pictures are made by tools/faces/v4.

const Cars := preload("res://scripts/car_mesh_90s.gd")
const Fleet := preload("res://scripts/fleet.gd")
const Forms := preload("res://scripts/forms.gd")
const Geo := preload("res://scripts/geo.gd")
const Bikes4 := preload("res://scripts/bikes4.gd")
const Dents := preload("res://scripts/dents.gd")
const PAINT := {"car_red": Color(0.56, 0.075, 0.06), "car_white": Color(0.76, 0.745, 0.70), "car_blue": Color(0.10, 0.20, 0.42),
	"car_beige": Color(0.60, 0.53, 0.41), "car_green": Color(0.09, 0.27, 0.23), "car_trim": Color(0.07, 0.07, 0.075)}
const ROOF := {"saloon": 1.40, "wagon": 1.44, "hatch": 1.43, "pickup": 1.66}

static var _cache := {}


static func _once(key: String, make: Callable) -> Variant:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func read(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	var out := []
	for i in f.get_32():
		var n := f.get_32()
		var m := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(m * 4).to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.append(mesh)
	return out


static func pic(name: String) -> Texture2D:
	return load("res://cars4/%s.png" % name)


## What the painted shell leaves out: the cabin, mirrors, wipers, rack, exhaust.
static func _details(kind: String, level: int) -> ArrayMesh:
	var s: Dictionary = Cars.STYLES[kind]
	var d := Geo.tool()
	Forms.coarse = level > 0
	if level == 0:
		Cars._interior(d, s, kind, Cars.CLOTH[["saloon", "wagon", "hatch", "pickup"].find(kind)])
	if kind == "wagon":
		Cars._rack(d, s)
	var w: float = s.width * 0.5
	for side in [-1.0, 1.0]:
		var at := Vector3(side * (w + 0.055), s.belt + 0.10, s.cowl + 0.30)
		Forms.rounded(d, Vector3(0.10, 0.03, 0.07), at + Vector3(-side * 0.08, -0.05, 0.0), 0.012, Cars.BLACK, Cars.PLASTIC)
		Forms.rounded(d, Vector3(0.17, 0.115, 0.10), at, 0.030, Cars.BLACK, Cars.PLASTIC)
		Forms.flat(d, [at + Vector3(-0.065, 0.040, 0.051), at + Vector3(0.065, 0.040, 0.051), at + Vector3(0.065, -0.040, 0.051),
			at + Vector3(-0.065, -0.040, 0.051)], Vector3.BACK, Cars.SILVER, Cars.METAL)
	if level == 0:
		Forms.tube(d, PackedVector3Array([Vector3(-w * 0.55, 0.27, s.rear - 0.55), Vector3(-w * 0.55, 0.27, s.rear + 0.05)]),
			0.030, 8, Cars.DARK, Cars.METAL)
		Forms.tube(d, PackedVector3Array([Vector3(w - 0.12, s.belt - 0.03, s.cowl - 0.10), Vector3(w - 0.12, s.belt + 0.55, s.cowl + 0.16)]),
			0.004, 4, Cars.BLACK, Cars.PLASTIC)
	Forms.coarse = false
	return d.commit()


static func car_body(kind: String, level: int) -> Dictionary:
	return _once("body %s %d" % [kind, level], func() -> Dictionary:
		var got := read("res://cars4/%s_%d.bin" % [kind, level])
		return {"paint": got[0], "car_glass" if level == 0 else "car_glass_far": got[1], "car_tail": got[2], "car_detail": _details(kind, level)})


static func car_wheel(kind: String, level: int) -> ArrayMesh:
	return _once("wheel %s %d" % [kind, level], func() -> ArrayMesh: return read("res://cars4/wheel_%s_%d.bin" % [kind, level])[0])


static func shape(spec: Dictionary, level: int) -> Dictionary:
	if spec.kind != "car":
		return Bikes4.shape(spec, level)
	var kind := Fleet.style(spec)
	var out := {}
	var body := car_body(kind, level)
	for key in body:
		out[key] = Dents.apply(body[key], spec.get("dents", []))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at in Fleet.car_wheel_places(kind):
		st.append_from(car_wheel(kind, level), 0, at)
	out["car_wheel"] = st.commit()
	return out


static func _shaded(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % path)
	for key in params:
		m.set_shader_parameter(key, params[key])
	return m


static func material(spec: Dictionary, key: String) -> Material:
	var kind := Fleet.style(spec) if spec.kind == "car" else "bike"
	var colour := Fleet.colour(spec, key)
	if key == "paint" or key == "accent":
		return _once("m %s %s" % [spec.kind if kind == "bike" else kind, colour], func() -> Material:
			if kind == "bike":
				return _shaded("bike4", {"tint": PAINT[colour], "painted": 1.0, "grime": pic("grime"),
					"flap": Vector4(0.44, 0.545, 0.21, 0.085) if spec.kind == "scooter" else Vector4()})
			return _shaded("car4", {"look": pic(kind), "tint": PAINT[colour]}))
	match key:
		"car_glass":
			return _once("g " + kind, func() -> Material: return _shaded("glass4", {"look": pic(kind)}))
		"car_glass_far":
			return _once("f " + kind, func() -> Material: return _shaded("car4", {"look": pic(kind), "tint": Color(0.05, 0.07, 0.08), "far_glass": 1.0}))
		"car_wheel":
			return _once("w", func() -> Material: return _shaded("car4", {"look": pic("wheels"), "tint": Color(0.5, 0.5, 0.5)}))
		"car_tail":
			return _once("t " + kind, func() -> Material:
				var m := StandardMaterial3D.new()
				if kind == "bike":
					m.albedo_color = Color(0.55, 0.03, 0.02)
				else:
					m.albedo_texture = pic(kind)
				m.roughness = 0.3
				return m)
	return _once("d", func() -> Material: return _shaded("bike4", {"painted": 0.0, "grime": pic("grime")}))

