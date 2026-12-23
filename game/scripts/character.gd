extends RefCounted
## A low-poly person in the proportions of an early-2000s 3D game: one smooth
## skinned mesh per person (a single draw call) with knees, elbows, a face,
## hair, shoes and an optional backpack. Forward is -Z. Everything is built here.

const SEGMENTS := 10

# Bones: index, parent, rest position in model space.
const HIPS := 0
const CHEST := 1
const HEAD := 2
const THIGH_L := 3
const SHIN_L := 4
const THIGH_R := 5
const SHIN_R := 6
const ARM_L := 7
const FORE_L := 8
const ARM_R := 9
const FORE_R := 10
const BONES := [
	[-1, Vector3(0, 0.92, 0)], [HIPS, Vector3(0, 1.12, 0)], [CHEST, Vector3(0, 1.52, 0)],
	[HIPS, Vector3(-0.092, 0.90, 0)], [THIGH_L, Vector3(-0.098, 0.50, 0)],
	[HIPS, Vector3(0.092, 0.90, 0)], [THIGH_R, Vector3(0.098, 0.50, 0)],
	[CHEST, Vector3(-0.205, 1.42, 0)], [ARM_L, Vector3(-0.245, 1.13, 0)],
	[CHEST, Vector3(0.205, 1.42, 0)], [ARM_R, Vector3(0.245, 1.13, 0)],
]

static var _material: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.albedo_texture = load("res://textures/cloth.png")
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_material.roughness = 0.9
		# Sun from one side still leaves the other side readable.
		_material.rim_enabled = true
		_material.rim = 0.25
		_material.rim_tint = 0.6
	return _material


## A ring of the loft: centre, half width (x), half depth, colour, bones.
static func _ring(centre: Vector3, rx: float, rz: float, color: Color, bone: int, other := -1, mix := 0.0) -> Dictionary:
	return {"c": centre, "rx": rx, "rz": rz, "col": color, "b": bone, "o": bone if other < 0 else other, "w": mix}


static func _vertex(st: SurfaceTool, p: Vector3, n: Vector3, color: Color, ring: Dictionary, uv: Vector2) -> void:
	st.set_color(color)
	st.set_uv(uv)
	st.set_normal(n)
	st.set_bones(PackedInt32Array([ring.b, ring.o, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0 - ring.w, ring.w, 0.0, 0.0]))
	st.add_vertex(p)


## Skin over a series of rings stacked along Y (or along Z when `flat` is true).
## `from`..`to` limits the angle (0 = +X, PI/2 = the second half axis).
static func _loft(st: SurfaceTool, rings: Array, flat := false, from := 0.0, to := TAU,
		segments := SEGMENTS) -> void:
	var side := Vector3(1, 0, 0)
	var other := Vector3(0, 1, 0) if flat else Vector3(0, 0, 1)
	var steps := maxi(3, int(ceil(segments * (to - from) / TAU)))
	var points := []
	var normals := []
	for i in rings.size():
		var ring: Dictionary = rings[i]
		var before: Dictionary = rings[maxi(i - 1, 0)]
		var after: Dictionary = rings[mini(i + 1, rings.size() - 1)]
		var run: Vector3 = after.c - before.c
		var along: float = run.z if flat else run.y
		var axis := Vector3(0, 0, signf(along)) if flat else Vector3(0, signf(along), 0)
		var slope := 0.0
		if absf(along) > 0.001:
			slope = ((before.rx + before.rz) - (after.rx + after.rz)) * 0.5 / absf(along)
		var row := PackedVector3Array()
		var norm := PackedVector3Array()
		for k in steps + 1:
			var a := from + (to - from) * k / steps
			row.append(ring.c + side * cos(a) * ring.rx + other * sin(a) * ring.rz)
			var outward: Vector3 = (side * cos(a) / maxf(ring.rx, 0.005) + other * sin(a) / maxf(ring.rz, 0.005)).normalized()
			norm.append((outward + axis * slope).normalized())
		points.append(row)
		normals.append(norm)
	for i in rings.size() - 1:
		for k in steps:
			var corners := [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a: Array = corners[tri[0]]
				var b: Array = corners[tri[1]]
				var c: Array = corners[tri[2]]
				var pa: Vector3 = points[a[0]][a[1]]
				var pb: Vector3 = points[b[0]][b[1]]
				var pc: Vector3 = points[c[0]][c[1]]
				# Godot's front faces wind clockwise: the cross product points inwards.
				var facing: Vector3 = normals[a[0]][a[1]] + normals[b[0]][b[1]] + normals[c[0]][c[1]]
				var order := [a, b, c] if (pb - pa).cross(pc - pa).dot(facing) < 0.0 else [a, c, b]
				for v in order:
					var ring: Dictionary = rings[v[0]]
					var p: Vector3 = points[v[0]][v[1]]
					_vertex(st, p, normals[v[0]][v[1]], ring.col, ring,
						Vector2(float(v[1]) / steps * 2.0, p.y * 2.0 + p.z))


## A small flat patch facing forward, for eyes, brows, mouth and the like.
static func _patch(st: SurfaceTool, centre: Vector3, w: float, h: float, color: Color, bone: int) -> void:
	var r := Vector3(w * 0.5, 0, 0)
	var u := Vector3(0, h * 0.5, 0)
	var ring := _ring(centre, 0, 0, color, bone)
	# Clockwise as seen from -Z (the viewer's right is -X there).
	for p in [centre + r + u, centre - r + u, centre - r - u, centre + r + u, centre - r - u, centre + r - u]:
		_vertex(st, p, Vector3.FORWARD, color, ring, Vector2(0.1, 0.1))


static func _head(st: SurfaceTool, skin: Color, hair: Color, long_hair: bool) -> void:
	var shade := skin.darkened(0.12)
	_loft(st, [_ring(Vector3(0, 1.46, 0.004), 0.052, 0.052, shade, CHEST, HEAD, 0.3),
		_ring(Vector3(0, 1.56, 0.0), 0.048, 0.050, shade, HEAD)])
	_loft(st, [_ring(Vector3(0, 1.545, -0.025), 0.030, 0.040, skin, HEAD),
		_ring(Vector3(0, 1.575, -0.014), 0.066, 0.078, skin, HEAD),
		_ring(Vector3(0, 1.620, -0.006), 0.085, 0.094, skin, HEAD),
		_ring(Vector3(0, 1.675, 0.000), 0.091, 0.100, skin, HEAD),
		_ring(Vector3(0, 1.730, 0.004), 0.089, 0.098, skin, HEAD),
		_ring(Vector3(0, 1.775, 0.006), 0.066, 0.075, skin, HEAD),
		_ring(Vector3(0, 1.795, 0.006), 0.004, 0.004, skin, HEAD)], false, 0.0, TAU, 12)
	# Face.
	for x in [-0.033, 0.033]:
		_patch(st, Vector3(x, 1.668, -0.1015), 0.025, 0.009, skin.lerp(Color(0.90, 0.88, 0.84), 0.7), HEAD)
		_patch(st, Vector3(x, 1.668, -0.1025), 0.010, 0.010, Color(0.16, 0.10, 0.07), HEAD)
		_patch(st, Vector3(x, 1.6745, -0.1028), 0.028, 0.0035, skin.darkened(0.45), HEAD)
		_patch(st, Vector3(x * 1.05, 1.690, -0.1005), 0.034, 0.0055, hair.lerp(skin, 0.35), HEAD)
	_loft(st, [_ring(Vector3(0, 1.625, -0.100), 0.020, 0.018, shade, HEAD),
		_ring(Vector3(0, 1.668, -0.096), 0.008, 0.008, skin, HEAD)], false, PI, TAU, 8)
	_patch(st, Vector3(0, 1.594, -0.0955), 0.034, 0.008, skin.lerp(Color(0.55, 0.20, 0.18), 0.6), HEAD)
	_patch(st, Vector3(0, 1.585, -0.0935), 0.024, 0.006, skin.darkened(0.14), HEAD)
	for side in [-1.0, 1.0]:
		_loft(st, [_ring(Vector3(side * 0.092, 1.640, 0.008), 0.012, 0.018, shade, HEAD),
			_ring(Vector3(side * 0.095, 1.690, 0.012), 0.014, 0.022, shade, HEAD)], false, 0.0, TAU, 6)
	# Hair: a cap over the top, falling further at the back than on the face.
	var dark := hair.darkened(0.15)
	_loft(st, [_ring(Vector3(0, 1.716, 0.010), 0.096, 0.104, dark, HEAD),
		_ring(Vector3(0, 1.750, 0.002), 0.098, 0.111, hair, HEAD),
		_ring(Vector3(0, 1.788, 0.000), 0.082, 0.096, hair.lightened(0.07), HEAD),
		_ring(Vector3(0, 1.812, 0.002), 0.052, 0.062, hair.lightened(0.10), HEAD),
		_ring(Vector3(0, 1.824, 0.004), 0.004, 0.004, hair, HEAD)], false, 0.0, TAU, 12)
	var fall := 1.455 if long_hair else 1.615
	_loft(st, [_ring(Vector3(0, fall, 0.030), 0.085 if long_hair else 0.070, 0.086, dark, HEAD, CHEST, 0.5 if long_hair else 0.0),
		_ring(Vector3(0, 1.640, 0.010), 0.101, 0.110, hair, HEAD),
		_ring(Vector3(0, 1.725, 0.006), 0.097, 0.108, hair, HEAD)], false, -0.12, PI + 0.12, 14)


## look: shirt, pants, skin, hair (Color), bag (Color or null), long_hair, skirt.
static func make(look: Dictionary) -> Dictionary:
	var shirt: Color = look.get("shirt", Color(0.83, 0.82, 0.77))
	var pants: Color = look.get("pants", Color(0.19, 0.27, 0.43))
	var skin: Color = look.get("skin", Color(0.72, 0.50, 0.37))
	var hair: Color = look.get("hair", Color(0.12, 0.07, 0.04))
	var skirt: bool = look.get("skirt", false)
	var long_hair: bool = look.get("long_hair", false)
	var shoe: Color = look.get("shoe", Color(0.84, 0.83, 0.79))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Torso in an untucked T-shirt, then the hips.
	var low := shirt.darkened(0.14)
	_loft(st, [_ring(Vector3(0, 0.955, 0), 0.142, 0.100, low, HIPS, CHEST, 0.2),
		_ring(Vector3(0, 1.060, 0), 0.130, 0.092, shirt, HIPS, CHEST, 0.6),
		_ring(Vector3(0, 1.200, -0.006), 0.152, 0.108, shirt, CHEST),
		_ring(Vector3(0, 1.340, -0.008), 0.180, 0.112, shirt, CHEST),
		_ring(Vector3(0, 1.415, 0), 0.214, 0.094, shirt, CHEST),
		_ring(Vector3(0, 1.462, 0), 0.172, 0.076, shirt, CHEST),
		_ring(Vector3(0, 1.488, 0), 0.095, 0.064, shirt, CHEST),
		_ring(Vector3(0, 1.495, 0), 0.055, 0.052, low, CHEST)], false, 0.0, TAU, 12)
	_loft(st, [_ring(Vector3(0, 0.815, 0), 0.090, 0.075, pants.darkened(0.2), HIPS),
		_ring(Vector3(0, 0.890, 0.004), 0.150, 0.102, pants, HIPS),
		_ring(Vector3(0, 0.975, 0), 0.132, 0.092, pants, HIPS),
		_ring(Vector3(0, 0.990, 0), 0.134, 0.094, Color(0.12, 0.09, 0.06), HIPS)], false, 0.0, TAU, 12)
	if skirt:
		_loft(st, [_ring(Vector3(0, 0.610, 0), 0.215, 0.165, pants.darkened(0.12), HIPS),
			_ring(Vector3(0, 0.900, 0), 0.158, 0.112, pants, HIPS),
			_ring(Vector3(0, 0.985, 0), 0.136, 0.096, pants, HIPS)], false, 0.0, TAU, 12)

	_head(st, skin, hair, long_hair)

	for side in [-1.0, 1.0]:
		var thigh: int = THIGH_L if side < 0 else THIGH_R
		var shin: int = SHIN_L if side < 0 else SHIN_R
		var leg := skin if skirt else pants
		var ankle := 0.030 if skirt else 0.045
		_loft(st, [_ring(Vector3(side * 0.090, 0.920, 0), 0.084, 0.092, leg.darkened(0.1), HIPS, thigh, 0.5),
			_ring(Vector3(side * 0.095, 0.800, 0), 0.080, 0.086, leg, thigh),
			_ring(Vector3(side * 0.097, 0.640, 0), 0.063, 0.068, leg, thigh),
			_ring(Vector3(side * 0.098, 0.500, -0.004), 0.054, 0.058, leg.darkened(0.08), thigh, shin, 0.5),
			_ring(Vector3(side * 0.098, 0.360, 0.008), 0.055, 0.062, leg, shin),
			_ring(Vector3(side * 0.098, 0.120, 0.004), ankle, ankle + 0.003, leg, shin),
			_ring(Vector3(side * 0.098, 0.070, 0.004), ankle + 0.003, ankle + 0.007, leg.darkened(0.25), shin)])
		# Trainers: a sole and an upper, lofted from heel to toe.
		var x: float = side * 0.100
		var sole := Color(0.30, 0.28, 0.26)
		_loft(st, [_ring(Vector3(x, 0.050, 0.075), 0.004, 0.004, shoe, shin),
			_ring(Vector3(x, 0.058, 0.060), 0.048, 0.052, shoe, shin),
			_ring(Vector3(x, 0.060, -0.010), 0.053, 0.058, shoe, shin),
			_ring(Vector3(x, 0.042, -0.110), 0.052, 0.038, shoe, shin),
			_ring(Vector3(x, 0.034, -0.165), 0.036, 0.026, shoe.darkened(0.1), shin),
			_ring(Vector3(x, 0.030, -0.180), 0.004, 0.004, shoe, shin)], true)
		_loft(st, [_ring(Vector3(x, 0.020, 0.072), 0.050, 0.022, sole, shin),
			_ring(Vector3(x, 0.018, -0.060), 0.056, 0.020, sole, shin),
			_ring(Vector3(x, 0.018, -0.170), 0.038, 0.018, sole, shin)], true)

		var upper: int = ARM_L if side < 0 else ARM_R
		var fore: int = FORE_L if side < 0 else FORE_R
		_loft(st, [_ring(Vector3(side * 0.165, 1.445, 0), 0.020, 0.030, shirt, CHEST),
			_ring(Vector3(side * 0.212, 1.405, 0), 0.052, 0.058, shirt, CHEST, upper, 0.5),
			_ring(Vector3(side * 0.232, 1.300, 0), 0.047, 0.051, shirt.darkened(0.06), upper),
			_ring(Vector3(side * 0.234, 1.280, 0), 0.040, 0.043, skin, upper),
			_ring(Vector3(side * 0.245, 1.130, 0.002), 0.033, 0.035, skin, upper, fore, 0.5),
			_ring(Vector3(side * 0.250, 1.050, 0), 0.037, 0.040, skin, fore),
			_ring(Vector3(side * 0.260, 0.875, 0), 0.023, 0.028, skin, fore),
			_ring(Vector3(side * 0.262, 0.830, -0.004), 0.021, 0.042, skin, fore),
			_ring(Vector3(side * 0.262, 0.765, -0.008), 0.017, 0.035, skin.darkened(0.06), fore),
			_ring(Vector3(side * 0.262, 0.745, -0.008), 0.004, 0.008, skin, fore)], false, 0.0, TAU, 8)

	var bag = look.get("bag")
	if bag != null:
		var trim: Color = (bag as Color).darkened(0.35)
		_loft(st, [_ring(Vector3(0, 1.040, 0.135), 0.004, 0.004, trim, CHEST),
			_ring(Vector3(0, 1.055, 0.155), 0.115, 0.060, trim, CHEST),
			_ring(Vector3(0, 1.090, 0.168), 0.138, 0.078, bag, CHEST),
			_ring(Vector3(0, 1.180, 0.172), 0.140, 0.084, bag, CHEST),
			_ring(Vector3(0, 1.190, 0.172), 0.141, 0.085, trim, CHEST),
			_ring(Vector3(0, 1.320, 0.164), 0.130, 0.074, bag, CHEST),
			_ring(Vector3(0, 1.385, 0.135), 0.085, 0.035, bag, CHEST),
			_ring(Vector3(0, 1.395, 0.125), 0.004, 0.004, bag, CHEST)])
		for x in [-0.11, 0.11]:
			_patch(st, Vector3(x, 1.33, -0.118), 0.032, 0.20, bag, CHEST)

	var skeleton := Skeleton3D.new()
	for i in BONES.size():
		skeleton.add_bone("b%d" % i)
		var parent: int = BONES[i][0]
		var at: Vector3 = BONES[i][1]
		if parent >= 0:
			skeleton.set_bone_parent(i, parent)
			at -= BONES[parent][1]
		skeleton.set_bone_rest(i, Transform3D(Basis(), at))
	skeleton.reset_bone_poses()

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material()
	skeleton.add_child(mi)
	mi.skin = skeleton.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	# The mesh is skinned at run time, so give it bounds that always hold it.
	mi.custom_aabb = AABB(Vector3(-0.9, -0.2, -0.9), Vector3(1.8, 2.2, 1.8))

	var root := Node3D.new()
	root.add_child(skeleton)
	return {"root": root, "skeleton": skeleton, "mesh": mi}


static func _turn(skeleton: Skeleton3D, bone: int, x: float, z := 0.0) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion(Vector3.BACK, z) * Quaternion(Vector3.RIGHT, x))


## Walk and run cycle; amount 0 is standing at ease.
static func swing(parts: Dictionary, phase: float, amount: float) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	var step := sin(phase) * amount * 0.75
	var lift := cos(phase) * amount
	_turn(skeleton, THIGH_L, step, -0.02)
	_turn(skeleton, THIGH_R, -step, 0.02)
	# A knee bends while its leg swings forward.
	_turn(skeleton, SHIN_L, -0.04 - maxf(lift, 0.0) * 1.15 - amount * 0.12)
	_turn(skeleton, SHIN_R, -0.04 - maxf(-lift, 0.0) * 1.15 - amount * 0.12)
	_turn(skeleton, ARM_L, -step * 0.9, -0.07)
	_turn(skeleton, ARM_R, step * 0.9, 0.07)
	_turn(skeleton, FORE_L, 0.20 + amount * 0.5 + maxf(-step, 0.0) * 0.5)
	_turn(skeleton, FORE_R, 0.20 + amount * 0.5 + maxf(step, 0.0) * 0.5)
	_turn(skeleton, CHEST, -amount * 0.14)
	_turn(skeleton, HEAD, amount * 0.10)
	skeleton.set_bone_pose_position(HIPS, BONES[HIPS][1] + Vector3(0, absf(cos(phase)) * amount * 0.045 - amount * 0.02, 0))


## Seated on a saddle, hands towards the handlebar.
static func sit(parts: Dictionary, thigh: float, knee: float, arm: float, elbow: float, lean: float) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	_turn(skeleton, CHEST, -lean)
	_turn(skeleton, HEAD, lean)
	for side in [-1.0, 1.0]:
		var left: bool = side < 0
		_turn(skeleton, THIGH_L if left else THIGH_R, thigh, 0.10 * side)
		_turn(skeleton, SHIN_L if left else SHIN_R, -knee)
		_turn(skeleton, ARM_L if left else ARM_R, arm, 0.03 * side)
		_turn(skeleton, FORE_L if left else FORE_R, elbow)
