extends RefCounted
## The ready pieces that people are made of (people/pieces.bin): clothes, arms,
## faces and hair, each at two levels, and heads that can move (people/live_N.bin).
## Everything is painted in one shared picture, textures/people3.png.

const TOPS := ["tee", "shirt", "sweat", "striped", "flannel", "denim", "wind", "polo"]
const SLEEVES := ["tee", "shirt", "sweat", "tee", "shirt", "denim", "sweat", "tee"]
## Which of them close round the neck.
const COLLARS := [false, true, true, false, true, true, true, true]
const BOTTOMS := ["jeans", "cargo", "shorts", "skirt", "baggy", "track"]
const HAIR := ["crop", "curtains", "curls", "mullet", "long", "pony", "coils", "buzz", "bob", "braids", "receding", "spikes", "bowl"]
const HAIR_SLOT := 3
const SHAPES := ["blink", "squint", "smile", "grin", "open", "round", "brows_up", "brows_in", "brows_down", "frown", "press"]
## Whole-face moods: mouth, cheeks, lids and brows together. fold = lines on the
## forehead, between the brows, beside the mouth. gaze in eye units.
const MOODS := {
	"calm": {"smile": 0.10},
	"smile": {"smile": 0.68, "squint": 0.22, "brows_up": 0.10, "fold": Vector3(0, 0, 0.45)},
	"laugh": {"smile": 0.60, "grin": 0.34, "open": 0.46, "squint": 0.42, "brows_up": 0.25, "fold": Vector3(0.12, 0, 0.65)},
	"talk": {"open": 0.26, "round": 0.18, "smile": 0.16, "brows_up": 0.18},
	"ask": {"brows_up": 0.45, "smile": 0.20, "open": 0.05, "fold": Vector3(0.15, 0, 0.1)},
	"surprise": {"brows_up": 1.05, "open": 0.50, "round": 0.22, "blink": -0.10, "fold": Vector3(0.70, 0, 0)},
	"anger": {"brows_down": 0.85, "press": 0.65, "frown": 0.15, "squint": 0.12, "fold": Vector3(0, 0.9, 0.2)},
	"sad": {"brows_in": 0.95, "frown": 0.42, "blink": 0.20, "fold": Vector3(0.35, 0.2, 0.1), "gaze": Vector2(0.10, -0.22)},
	"blink": {"blink": 1.0, "smile": 0.10},
}
## How open each face's lids rest, and the colour of its eyes.
const LIDS := [-0.22, -0.12, -0.06, -0.12, -0.14, -0.12, -0.12, -0.12, -0.20, -0.08]
const IRIS := [Vector3(0.20, 0.115, 0.06), Vector3(0.30, 0.18, 0.09), Vector3(0.34, 0.25, 0.12), Vector3(0.20, 0.115, 0.06),
	Vector3(0.20, 0.115, 0.06), Vector3(0.30, 0.40, 0.42), Vector3(0.20, 0.115, 0.06), Vector3(0.30, 0.40, 0.42),
	Vector3(0.30, 0.18, 0.09), Vector3(0.20, 0.115, 0.06)]

static var _all := []
static var _heads := {}


static func _load() -> void:
	if _all.is_empty():
		var f := FileAccess.open_compressed("res://people/pieces.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		_all = f.get_var()


static func fact(name: String) -> Dictionary:
	_load()
	return _all[1][name]


## Copies a piece into an empty part of character.gd.
static func fill(part: RefCounted, name: String, level: int) -> void:
	_load()
	var a: Array = _all[0]["%s_%d" % [name, level]]
	part.v = a[0].duplicate()
	part.n = a[1]
	part.uv = a[2]
	part.col = a[3].duplicate()
	part.bones = a[4]
	part.weights = a[5]
	part.index = a[6]


## Height of the hairline, in degrees above the eyes' level, at `deg` from the front.
static func _line(table: Array, deg: float) -> float:
	for i in table.size() - 1:
		if deg <= table[i + 1][0]:
			return lerpf(table[i][1], table[i + 1][1], (deg - table[i][0]) / maxf(table[i + 1][0] - table[i][0], 0.01))
	return table[-1][1]


## How much of a point of the scalp is covered by the roots of the hair: soft at
## the edge, so that the hairline is no hard cut.
static func _roots(p: Vector3, eye: Array, table: Array) -> float:
	var q := p - Vector3(0, eye[0] + 0.030, eye[1] + 0.070)
	if q.length() > 0.17 or p.y < 1.54 or (absf(p.x) > 0.079 and absf(q.y + 0.05) < 0.052 and absf(q.z) < 0.05):
		return 0.0
	var up := rad_to_deg(asin(clampf(q.y / q.length(), -1.0, 1.0)))
	var wave := 1.6 * sin(p.x * 310.0) * sin(p.z * 270.0 + p.y * 190.0)
	return smoothstep(-3.5, 7.0, up - _line(table, absf(rad_to_deg(atan2(q.x, -q.z)))) + wave)


## Under a buttoned collar the foot of the neck sinks out of its way.
static func _sunk(p: Vector3, middle: float) -> Vector3:
	if p.y < 1.56:
		p.y -= 0.024 * clampf((Vector2(p.x, p.z - middle).length() - 0.064) / 0.012, 0.0, 1.0)
	return p


static func head(part: RefCounted, face: int, style: int, collar: bool, level: int) -> void:
	fill(part, "face_%d" % face, level)
	if collar:
		var middle: float = fact("face%d" % face).nk
		for i in part.v.size():
			part.v[i] = _sunk(part.v[i], middle)
	if style < 0:
		return
	var eye: Array = fact("face%d" % face).eye
	var table: Array = fact("hair_" + HAIR[style]).line
	for i in part.v.size():
		var c: Color = part.col[i]
		var r := _roots(part.v[i], eye, table)
		part.col[i] = Color(c.r, c.g * (1.0 - 0.10 * r), r)


## The hair, moved from the head it was combed on to this one.
static func hair(part: RefCounted, style: int, face: int, level: int) -> void:
	fill(part, "hair_" + HAIR[style], level)
	var from: Dictionary = fact("face0" if fact("hair_" + HAIR[style]).head == "boy" else "face2")
	var to: Dictionary = fact("face%d" % face)
	if from == to:
		return
	var a := Vector3(from.lo[0], from.eye[0], from.lo[2])
	var b := Vector3(to.lo[0], to.eye[0], to.lo[2])
	var scale := (Vector3(to.hi[0], to.hi[1], to.hi[2]) - b) / (Vector3(from.hi[0], from.hi[1], from.hi[2]) - a)
	for i in part.v.size():
		var p: Vector3 = part.v[i]
		var q := (p - a) * scale + b
		# What hangs below follows the head's place, not its size.
		var low := clampf((a.y - 0.03 - p.y) / 0.10, 0.0, 1.0)
		q.y = lerpf(q.y, p.y + b.y - a.y, clampf((a.y - p.y) / 0.03, 0.0, 1.0))
		part.v[i] = q.lerp(Vector3(p.x, q.y, p.z + (b.z - a.z) * 0.5), low)


static func _live_mesh(face: int, style: int, collar: bool) -> ArrayMesh:
	var key := "%d_%d_%s" % [face, style, collar]
	if _heads.has(key):
		return _heads[key]
	var f := FileAccess.open_compressed("res://people/live_%d.bin" % face, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var n := f.get_32()
	var tris := f.get_32()
	var count := f.get_32()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := f.get_buffer(n * 12).to_vector3_array()
	var nm := f.get_buffer(n * 12).to_vector3_array()
	if collar:
		var middle: float = fact("face%d" % face).nk
		for i in n:
			v[i] = _sunk(v[i], middle)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nm
	a[Mesh.ARRAY_TANGENT] = f.get_buffer(n * 16).to_float32_array()
	a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
	var col := f.get_buffer(n * 16).to_color_array()
	a[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(n * 16).to_float32_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(tris * 12).to_int32_array()
	if style >= 0:
		var eye: Array = fact("face%d" % face).eye
		var table: Array = fact("hair_" + HAIR[style]).line
		for i in n:
			if col[i].r < 0.05:
				var r := _roots(v[i], eye, table)
				col[i] = Color(col[i].r, col[i].g * (1.0 - 0.10 * r), col[i].b, r)
	a[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	var shapes := []
	for s in count:
		m.add_blend_shape(SHAPES[s])
		var sv := v.duplicate()
		var sn := nm.duplicate()
		var k := f.get_32()
		var at := f.get_buffer(k * 4).to_int32_array()
		var bytes := k * 6 + (k * 6) % 4
		var dv := f.get_buffer(bytes)
		var dn := f.get_buffer(bytes)
		for i in k:
			var j := at[i]
			sv[j] += Vector3(dv.decode_s16(i * 6), dv.decode_s16(i * 6 + 2), dv.decode_s16(i * 6 + 4)) / 200000.0
			sn[j] += Vector3(dn.decode_s16(i * 6), dn.decode_s16(i * 6 + 2), dn.decode_s16(i * 6 + 4)) / 16000.0
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = sv
		b[Mesh.ARRAY_NORMAL] = sn
		b[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
		shapes.append(b)
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes)
	_heads[key] = m
	return m


## A head that can blink, talk and change its mood, in the colours of `like`.
static func live_head(face: int, style: int, collar: bool, like: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _live_mesh(face, style, collar)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/live_head.gdshader")
	m.set_shader_parameter("atlas", like.get_shader_parameter("atlas"))
	m.set_shader_parameter("cell", Vector4((face % 5) * 408 + 4.5, 1156.5 + (face / 5) * 406, 399, 399))
	var palette: PackedVector3Array = like.get_shader_parameter("palette")
	m.set_shader_parameter("skin", palette[0])
	m.set_shader_parameter("hair", palette[HAIR_SLOT])
	m.set_shader_parameter("iris", IRIS[face])
	m.set_shader_parameter("lash", 0.75 if face in [2, 3, 6, 7, 9] else 0.5)
	mi.material_override = m
	mi.set_meta("lids", LIDS[face])
	pose(mi, MOODS.calm)
	return mi


static func pose(mi: MeshInstance3D, w: Dictionary) -> void:
	var look: Vector2 = w.get("gaze", Vector2.ZERO)
	for i in SHAPES.size():
		mi.set_blend_shape_value(i, w.get(SHAPES[i], 0.0))
	# Lids follow the eyes up and down.
	var shut: float = w.get("blink", 0.0)
	mi.set_blend_shape_value(0, shut + mi.get_meta("lids", 0.0) * (1.0 - shut)
		- look.y * (0.55 if look.y < 0.0 else 0.30) * (1.0 - shut))
	mi.material_override.set_shader_parameter("fold", w.get("fold", Vector3.ZERO))
	mi.material_override.set_shader_parameter("gaze", look)


## Blend of several moods, each with its own strength: [[mood, amount], ...].
static func mix(parts: Array) -> Dictionary:
	var out := {}
	for part in parts:
		var mood: Dictionary = part[0]
		for key in mood:
			out[key] = out.get(key, mood[key] * 0.0) + mood[key] * part[1]
	return out
