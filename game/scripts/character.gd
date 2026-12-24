extends RefCounted
## A person in the detail of an early-2000s open-world game: one skinned mesh
## per person (a single draw call) with a shaped head, hair, hands with
## fingers, clothes with cuffs, collars and pockets, and a painted atlas for
## faces and fabric (tools/make_people.py). Forward is -Z. Built here in code.
##
## Look keys: shirt, pants, skin, hair, shoe (Color), bag (Color or null),
## female, long_hair, skirt, glasses (bool), head (Vector3 scale of the head),
## top (0 tee, 1 shirt, 2 sweatshirt, 3 striped, 4 flannel, 5 denim jacket,
## 6 windbreaker, 7 polo), bottom (0 jeans, 1 cargo, 2 shorts, 3 skirt,
## 4 baggy jeans, 5 track pants), shoes (0 trainers, 1 high-tops, 2 boots,
## 3 sandals), face (0, 1, 4, 5 boys; 2, 3, 6, 7 girls; 8 man, 9 woman),
## hair_style (0 crop, 1 curtains, 2 curls, 3 mullet, 4 long, 5 ponytail,
## 6 coils, 7 buzz, 8 bob, 9 braids, 10 receding, 11 gelled spikes, 12 bowl cut).

const Person := preload("res://shaders/person.gdshader")
const Atlas := preload("res://textures/people.png")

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
const FOOT_L := 11
const FOOT_R := 12
const BONES := [
	[-1, Vector3(0, 0.92, 0)], [HIPS, Vector3(0, 1.12, 0)], [CHEST, Vector3(0, 1.52, 0)],
	[HIPS, Vector3(-0.092, 0.90, 0)], [THIGH_L, Vector3(-0.100, 0.50, 0)],
	[HIPS, Vector3(0.092, 0.90, 0)], [THIGH_R, Vector3(0.100, 0.50, 0)],
	[CHEST, Vector3(-0.205, 1.42, 0)], [ARM_L, Vector3(-0.262, 1.135, 0)],
	[CHEST, Vector3(0.205, 1.42, 0)], [ARM_R, Vector3(0.262, 1.135, 0)],
	[SHIN_L, Vector3(-0.102, 0.09, 0.01)], [SHIN_R, Vector3(0.102, 0.09, 0.01)],
]

# Palette slots.
const SKIN := 0
const TOP := 1
const BOTTOM := 2
const HAIR := 3
const SHOE := 4
const BAG := 5

# Atlas rectangles in pixels (see tools/make_people.py).
const HIPS_RECT := Rect2(0, 768, 256, 96)
const SHOE_RECT := Rect2(0, 864, 256, 160)
const HAIR_RECT := Rect2(256, 768, 256, 256)
const ARM_RECT := Rect2(512, 768, 128, 256)
const BAG_RECT := Rect2(640, 768, 256, 256)
const PLAIN_RECT := Rect2(896, 768, 128, 128)
const HAND_RECT := Rect2(896, 896, 64, 128)
const WATCH_RECT := Rect2(960, 896, 64, 128)

const HIGHTOP_RECT := Rect2(1536, 256, 256, 160)
const BOOT_RECT := Rect2(1792, 256, 256, 160)


static func _top_rect(top: int) -> Rect2:
	return Rect2(256 * top if top < 4 else 1024 + 256 * (top - 4), 0, 256, 256)


static func _face_rect(face: int) -> Rect2:
	if face >= 8:
		return Rect2(1024 + 256 * (face - 8), 768, 256, 256)
	return Rect2(256 * face if face < 4 else 1024 + 256 * (face - 4), 512, 256, 256)


const HEAD_Y0 := 1.534  # under the chin
const HEAD_Y1 := 1.815  # crown
# Skull profile: height 0..1, half width, z of the front, z of the back.
const HEAD_PROFILE := [
	[0.00, 0.022, -0.074, -0.030], [0.07, 0.046, -0.090, 0.000], [0.16, 0.063, -0.091, 0.030],
	[0.26, 0.073, -0.093, 0.062], [0.38, 0.082, -0.095, 0.084], [0.50, 0.086, -0.093, 0.099],
	[0.62, 0.087, -0.096, 0.106], [0.74, 0.087, -0.092, 0.106], [0.86, 0.077, -0.076, 0.093],
	[0.95, 0.053, -0.049, 0.067], [1.00, 0.004, -0.004, 0.012],
]
## Where each hair style starts: height on the skull by angle from the face.
const HAIRLINES := [
	[[0, 0.80], [35, 0.78], [65, 0.66], [90, 0.60], [120, 0.42], [180, 0.28]],
	[[0, 0.84], [14, 0.76], [34, 0.66], [62, 0.60], [90, 0.50], [120, 0.34], [180, 0.24]],
	[[0, 0.79], [35, 0.77], [65, 0.62], [90, 0.52], [120, 0.34], [180, 0.24]],
	[[0, 0.80], [35, 0.78], [65, 0.64], [90, 0.58], [120, 0.30], [180, 0.14]],
	[[0, 0.82], [20, 0.78], [45, 0.68], [68, 0.46], [90, 0.30], [120, 0.20], [180, 0.14]],
	[[0, 0.82], [35, 0.78], [65, 0.62], [90, 0.52], [120, 0.32], [180, 0.22]],
	[[0, 0.80], [35, 0.79], [65, 0.66], [90, 0.55], [120, 0.34], [180, 0.22]],
	[[0, 0.81], [35, 0.79], [65, 0.68], [90, 0.62], [120, 0.42], [180, 0.28]],
	[[0, 0.80], [20, 0.77], [45, 0.66], [68, 0.44], [90, 0.26], [120, 0.18], [180, 0.14]],
	[[0, 0.83], [35, 0.80], [65, 0.66], [90, 0.56], [120, 0.34], [180, 0.22]],
	[[0, 0.985], [35, 0.95], [55, 0.80], [90, 0.60], [120, 0.42], [180, 0.30]],
	[[0, 0.82], [35, 0.79], [65, 0.67], [90, 0.60], [120, 0.42], [180, 0.28]],
	[[0, 0.665], [40, 0.66], [65, 0.60], [90, 0.545], [120, 0.50], [180, 0.47]],
]
const HAIR_THICK := [0.009, 0.019, 0.030, 0.013, 0.017, 0.011, 0.032, 0.0035, 0.018, 0.008, 0.006, 0.012, 0.026]


class Part:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()


static var _meshes := {}
static var _parts := {}


static func _uv(rect: Rect2, u: float, v: float) -> Vector2:
	return (rect.position + Vector2(1.5, 1.5) + Vector2(clampf(u, 0.0, 1.0), clampf(v, 0.0, 1.0))
		* (rect.size - Vector2(3, 3))) / Vector2(2048.0, 1024.0)


static func _bind(bone: int, other := -1, mix := 0.0) -> Array:
	return [bone, bone if other < 0 else other, mix]


## A surface through rows of points. `uvs` matches `rows`; `cols` and `binds`
## hold one entry per row, or one per point when the entry is itself a list.
static func _grid(part: Part, rows: Array, uvs: Array, cols: Array, binds: Array,
		closed := true, two_sided := false) -> void:
	var height := rows.size()
	var width: int = rows[0].size()
	var normals := []
	var flip := 0.0
	for i in height:
		var row: PackedVector3Array = rows[i]
		var centre := Vector3.ZERO
		for p in row:
			centre += p / row.size()
		var line := PackedVector3Array()
		for j in width:
			var left := j - 1
			var right := j + 1
			if left < 0:
				left = width - 2 if closed else 0
			if right > width - 1:
				right = 1 if closed else width - 1
			var down: Vector3 = rows[mini(i + 1, height - 1)][j] - rows[maxi(i - 1, 0)][j]
			var round: Vector3 = row[right] - row[left]
			var normal := down.cross(round)
			if normal.length_squared() < 1e-12:  # a closed tip
				normal = centre - (rows[i - 1 if i > 0 else i + 1][j] as Vector3)
				normal = normal.normalized()
			else:
				normal = normal.normalized()
				flip += normal.dot(row[j] - centre)
			line.append(normal)
		normals.append(line)
	var sign := -1.0 if flip < 0.0 else 1.0
	for side in (2 if two_sided else 1):
		var facing := sign if side == 0 else -sign
		var base := part.v.size()
		for i in height:
			var shared_col: bool = not (cols[i] is Array)
			var shared_bind: bool = not (binds[i][0] is Array)
			for j in width:
				var normal: Vector3 = normals[i][j] * facing
				# Tips take their direction as found, whichever way the grid runs.
				if rows[i][0].distance_squared_to(rows[i][width / 2]) < 1e-10:
					normal = normals[i][j] * (1.0 if side == 0 else -1.0)
				var bind: Array = binds[i] if shared_bind else binds[i][j]
				part.v.append(rows[i][j])
				part.n.append(normal)
				part.uv.append(uvs[i][j])
				part.col.append(cols[i] if shared_col else cols[i][j])
				part.bones.append_array(PackedInt32Array([bind[0], bind[1], 0, 0]))
				part.weights.append_array(PackedFloat32Array([1.0 - bind[2], bind[2], 0.0, 0.0]))
		for i in height - 1:
			for j in width - 1:
				var quad := [base + i * width + j, base + (i + 1) * width + j,
					base + (i + 1) * width + j + 1, base + i * width + j + 1]
				for tri in [[0, 1, 2], [0, 2, 3]]:
					var a: int = quad[tri[0]]
					var b: int = quad[tri[1]]
					var c: int = quad[tri[2]]
					var face := (part.v[b] - part.v[a]).cross(part.v[c] - part.v[a])
					if face.length_squared() < 1e-14:
						continue
					# Godot's front faces wind clockwise: the cross product points inwards.
					var out := part.n[a] + part.n[b] + part.n[c]
					if face.dot(out) < 0.0:
						part.index.append_array(PackedInt32Array([a, b, c]))
					else:
						part.index.append_array(PackedInt32Array([a, c, b]))


static func _colour(slot: int, shade := 1.0) -> Color:
	return Color8(slot, clampi(roundi(shade * 204.0), 0, 255), 0)


static func _super(c: float, power: float) -> float:
	return signf(c) * pow(absf(c), 2.0 / power)


## Rings stacked up a vertical tube. Each ring is
## [y, centre x, centre z, half width, half depth, bind, shade, slot (optional)].
## u is 0 at the back seam and 0.5 at the front; v comes from the height.
static func _tube(part: Part, rings: Array, rect: Rect2, slot: int, v_top: float, v_bottom: float,
		segments: int, power := 2.0, u_from := 0.0, u_span := 1.0, wrinkle := 0.0, seam := PI * 0.5) -> void:
	var rows := []
	var uvs := []
	var cols := []
	var binds := []
	for ring in rings:
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for k in segments + 1:
			var a: float = seam - TAU * (k % segments) / segments
			var r := 1.0 + wrinkle * sin(a * 3.0 + ring[0] * 47.0) * sin(a * 5.0 - ring[0] * 29.0)
			row.append(Vector3(ring[1] + _super(cos(a), power) * ring[3] * r, ring[0],
				ring[2] + _super(sin(a), power) * ring[4] * r))
			uv.append(_uv(rect, u_from + u_span * k / segments, (v_top - ring[0]) / (v_top - v_bottom)))
		rows.append(row)
		uvs.append(uv)
		cols.append(_colour(ring[7] if ring.size() > 7 else slot, ring[6]))
		binds.append(ring[5])
	_grid(part, rows, uvs, cols, binds)


static func _profile(t: float) -> Vector3:
	for i in HEAD_PROFILE.size() - 1:
		var a: Array = HEAD_PROFILE[i]
		var b: Array = HEAD_PROFILE[i + 1]
		if t <= b[0]:
			var k: float = (t - a[0]) / (b[0] - a[0])
			return Vector3(lerpf(a[1], b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k))
	var last: Array = HEAD_PROFILE[-1]
	return Vector3(last[1], last[2], last[3])


static func _bump(x: float, centre: float, spread: float) -> float:
	var d := (x - centre) / spread
	return exp(-d * d)


## A point of the skull, `deg` from the front (positive towards +X).
static func _head_point(deg: float, t: float) -> Vector3:
	var shape := _profile(t)
	var zc := (shape.y + shape.z) * 0.5
	var a := -PI * 0.5 + deg_to_rad(deg)
	var p := Vector3(_super(cos(a), 2.25) * shape.x * 1.05, lerpf(HEAD_Y0, HEAD_Y1, t),
		zc + _super(sin(a), 2.25) * (shape.z - shape.y) * 0.5)
	var front := 0.0
	# Nose, eye sockets, brow, lips and chin.
	var ridge := 0.0
	if t > 0.31 and t < 0.62:
		ridge = lerpf(0.0, 0.028, (t - 0.31) / 0.055) if t < 0.365 else lerpf(0.028, 0.0, (t - 0.365) / 0.255)
	front += ridge * _bump(deg, 0.0, 8.0)
	front -= 0.010 * (_bump(deg, 21.0, 9.0) + _bump(deg, -21.0, 9.0)) * _bump(t, 0.52, 0.055)
	front += 0.006 * _bump(deg, 0.0, 34.0) * _bump(t, 0.60, 0.035)
	front += 0.005 * _bump(deg, 0.0, 13.0) * _bump(t, 0.245, 0.030)
	front += 0.005 * _bump(deg, 0.0, 16.0) * _bump(t, 0.085, 0.050)
	p.z -= front
	return p


static func _face_u(deg: float) -> float:
	return 0.5 - signf(deg) * 0.5 * pow(absf(deg) / 180.0, 0.6)


static func _head(part: Part, face: int, detail: bool) -> void:
	var half := [0.0, 5.0, 10.5, 17.0, 24.0, 32.0, 42.0, 54.0, 68.0, 85.0, 102.0, 122.0, 142.0, 162.0, 180.0]
	var heights := [0.0, 0.04, 0.085, 0.13, 0.17, 0.215, 0.245, 0.28, 0.32, 0.355, 0.40, 0.45,
		0.50, 0.53, 0.565, 0.61, 0.68, 0.76, 0.84, 0.91, 0.96, 1.0]
	if not detail:
		half = [0.0, 11.0, 24.0, 45.0, 70.0, 105.0, 142.0, 180.0]
		heights = [0.0, 0.085, 0.215, 0.36, 0.45, 0.53, 0.61, 0.76, 0.91, 1.0]
	var angles := []
	for i in range(half.size() - 1, 0, -1):
		angles.append(-half[i])
	angles.append_array(half)
	var rect := _face_rect(face)
	var rows := []
	var uvs := []
	var cols := []
	var binds := []
	for t in heights:
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for deg in angles:
			row.append(_head_point(deg, t))
			uv.append(_uv(rect, _face_u(deg), 1.0 - t))
		rows.append(row)
		uvs.append(uv)
		cols.append(_colour(SKIN))
		binds.append(_bind(HEAD))
	_grid(part, rows, uvs, cols, binds)

	var segments := 10 if detail else 6
	_tube(part, [[1.455, 0.0, 0.004, 0.060, 0.056, _bind(CHEST, HEAD, 0.2), 0.86],
		[1.515, 0.0, 0.002, 0.049, 0.050, _bind(CHEST, HEAD, 0.6), 0.88],
		[1.575, 0.0, 0.004, 0.049, 0.052, _bind(HEAD), 0.86]], PLAIN_RECT, SKIN, 1.6, 1.4, segments)
	if detail:
		for side in [-1.0, 1.0]:
			# Ears: a rim standing off the side of the head, hollow in the middle.
			_tube(part, [[1.634, side * 0.086, 0.014, 0.004, 0.008, _bind(HEAD), 0.90],
				[1.647, side * 0.092, 0.014, 0.009, 0.016, _bind(HEAD), 0.96],
				[1.678, side * 0.095, 0.016, 0.011, 0.022, _bind(HEAD), 0.92],
				[1.704, side * 0.092, 0.018, 0.008, 0.017, _bind(HEAD), 0.96],
				[1.712, side * 0.088, 0.018, 0.002, 0.004, _bind(HEAD), 0.96]], PLAIN_RECT, SKIN, 1.712, 1.634, 8)


static func _hairline(style: int, deg: float) -> float:
	var table: Array = HAIRLINES[style]
	var x := absf(deg)
	for i in table.size() - 1:
		if x <= table[i + 1][0]:
			return lerpf(table[i][1], table[i + 1][1], (x - table[i][0]) / float(table[i + 1][0] - table[i][0]))
	return table[-1][1]


## The hair itself: a shell over the skull from the hairline to the crown.
static func _hair(part: Part, style: int, detail: bool) -> void:
	var columns := 40 if detail else 16
	var steps := 9 if detail else 4
	var thick: float = HAIR_THICK[style]
	var rows := []
	var uvs := []
	var cols := []
	var binds := []
	for i in steps + 1:
		var f := float(i) / steps
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for k in columns + 1:
			var deg := -180.0 + 360.0 * (k % columns) / columns
			var t := lerpf(_hairline(style, deg), 1.0, f)
			var p := _head_point(deg, t)
			var out := (p - Vector3(0, 1.658, 0.008)).normalized()
			var depth := thick * smoothstep(0.0, 0.28, f) + 0.003
			if style == 1:  # a middle parting with the fringe swept to both sides
				depth *= 1.0 - 0.6 * _bump(deg, 0.0, 9.0)
				depth += 0.010 * (_bump(deg, 28.0, 16.0) + _bump(deg, -28.0, 16.0)) * sin(f * PI)
			elif style == 2 and detail:  # curls
				depth *= 1.0 + 0.42 * sin(k * 2.35 + i * 1.1) * sin(i * 2.6 + k * 0.9)
			elif style == 6:  # tight coils: a rounded shape with small, even bumps
				depth = thick * (0.45 + 0.55 * smoothstep(0.0, 0.35, f)) + 0.003
				if detail:
					depth *= 1.0 + 0.13 * sin(k * 3.0 + i * 1.9) * sin(i * 3.4 + k * 1.7)
			elif style == 9 and detail:  # rows of small braids close to the head
				depth *= 1.0 + 0.55 * absf(sin(k * PI * 0.5))
			elif style == 11 and f > 0.25:  # gel: tufts standing up on top
				var top := smoothstep(0.25, 0.75, f) * (1.0 - 0.45 * absf(deg) / 180.0)
				depth += 0.030 * top * absf(sin(k * PI / 4.0 + (i % 2) * PI * 0.5))
			elif style == 12:  # one length all round, thick right down to its edge
				depth = thick * (0.55 + 0.45 * sin(clampf(f * 1.5, 0.0, 1.0) * PI * 0.5)) + 0.002
				if detail:
					depth *= 1.0 + 0.05 * sin(k * 2.6)
			elif i > 0 and i < steps and detail:
				depth *= 1.0 + 0.16 * sin(k * 2.1 + i * 0.7)
			var at := p + out * depth
			if i == steps:
				at = Vector3(0, HEAD_Y1 + thick * 0.95, 0.006)
			row.append(at)
			uv.append(_uv(HAIR_RECT, float(k) / columns, 1.0 - f))
		rows.append(row)
		uvs.append(uv)
		cols.append(_colour(HAIR, 0.80 + 0.28 * f))
		binds.append(_bind(HEAD))
	_grid(part, rows, uvs, cols, binds)
	if style == 9:
		# Braids hanging behind the ears and down the back.
		var segments := 7 if detail else 4
		for spot in [[-0.085, 0.050], [-0.052, 0.098], [-0.012, 0.110], [0.030, 0.108], [0.068, 0.084], [0.088, 0.046]]:
			var x: float = spot[0]
			var z: float = spot[1]
			var rings := []
			for i in (9 if detail else 4):
				var f := i / (8.0 if detail else 3.0)
				var r := 0.014 * (1.0 - 0.3 * f) * (1.18 if i % 2 == 0 else 0.86)
				rings.append([1.68 - f * 0.36, x * (1.0 + f * 0.15), z + f * 0.05, r, r,
					_bind(HEAD, CHEST, clampf(f * 1.4, 0.0, 0.9)), 0.95])
			_tube(part, rings, HAIR_RECT, HAIR, 1.70, 1.30, segments)
	elif style == 3 or style == 4 or style == 8:
		# Hair falling behind the neck (and at the sides when long).
		var long := style == 4
		var bob := style == 8
		var wrap := 0.20 if long or bob else -0.55
		var drop := [[1.69, 0.093, 0.108, 0.012, 0.0], [1.62, 0.100, 0.108, 0.014, 0.0],
			[1.55, 0.098, 0.098, 0.026, 0.25], [1.47, 0.112, 0.086, 0.052, 0.65], [1.40, 0.096, 0.070, 0.066, 0.9]]
		if bob:  # cut level with the chin
			drop = [[1.69, 0.093, 0.108, 0.012, 0.0], [1.63, 0.103, 0.108, 0.012, 0.0],
				[1.565, 0.108, 0.104, 0.016, 0.0], [1.535, 0.098, 0.096, 0.018, 0.1]]
		elif not long:
			drop = [[1.68, 0.093, 0.108, 0.012, 0.0], [1.61, 0.078, 0.096, 0.018, 0.0],
				[1.545, 0.062, 0.086, 0.022, 0.2], [1.49, 0.030, 0.082, 0.028, 0.5]]
		var segments := 14 if detail else 7
		var srows := []
		var suvs := []
		var scols := []
		var sbinds := []
		for d in drop:
			var row := PackedVector3Array()
			var uv := PackedVector2Array()
			for k in segments + 1:
				var a := -wrap + (PI + wrap * 2.0) * k / segments
				var ragged := 0.012 * sin(k * 2.7) if d == drop[-1] else 0.0
				row.append(Vector3(cos(a) * d[1], d[0] + ragged, d[3] + sin(a) * d[2]))
				uv.append(_uv(HAIR_RECT, float(k) / segments, (1.72 - d[0]) / 0.34))
			srows.append(row)
			suvs.append(uv)
			scols.append(_colour(HAIR, 0.92))
			sbinds.append(_bind(HEAD, CHEST, d[4]))
		_grid(part, srows, suvs, scols, sbinds, false, true)
	elif style == 5:
		_tube(part, [[1.44, 0.0, 0.162, 0.004, 0.004, _bind(HEAD, CHEST, 0.7), 0.95],
			[1.52, 0.0, 0.160, 0.030, 0.026, _bind(HEAD, CHEST, 0.45), 1.0],
			[1.62, 0.0, 0.156, 0.045, 0.036, _bind(HEAD, CHEST, 0.15), 1.05],
			[1.70, 0.0, 0.135, 0.040, 0.034, _bind(HEAD), 0.95],
			[1.725, 0.0, 0.112, 0.022, 0.022, _bind(HEAD), 0.7]], HAIR_RECT, HAIR, 1.73, 1.44, 10 if detail else 6)


# Torso: height, z, half width, half depth, chest bone share, shade.
const TORSO := [
	[0.895, 0.002, 0.160, 0.119, 0.08, 0.86], [0.915, 0.002, 0.164, 0.122, 0.10, 1.0],
	[0.990, 0.000, 0.148, 0.106, 0.35, 0.98], [1.055, 0.000, 0.139, 0.100, 0.60, 1.0],
	[1.115, -0.002, 0.140, 0.103, 0.85, 1.0], [1.175, -0.004, 0.151, 0.112, 1.0, 1.0],
	[1.245, -0.008, 0.167, 0.124, 1.0, 1.0], [1.320, -0.008, 0.180, 0.126, 1.0, 1.0],
	[1.380, -0.004, 0.198, 0.116, 1.0, 1.0], [1.428, 0.000, 0.212, 0.099, 1.0, 1.0],
	[1.465, 0.004, 0.182, 0.084, 1.0, 1.0], [1.494, 0.006, 0.122, 0.072, 1.0, 0.96],
	[1.515, 0.005, 0.066, 0.058, 1.0, 0.80],
]


## Thick clothes stand further off the body.
static func _bulk(top: int) -> float:
	return 1.07 if top == 2 or top == 6 else (1.045 if top == 5 else 1.0)


## Half width, half depth and z of the torso at height `y`.
static func _torso_at(y: float, female: bool, bulk: float) -> Vector3:
	var i := 0
	while i < TORSO.size() - 2 and y > TORSO[i + 1][0]:
		i += 1
	var a: Array = TORSO[i]
	var b: Array = TORSO[i + 1]
	var k := clampf((y - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var slim := 1.0
	if female:
		slim = 0.97 if y < 1.0 else (0.90 if y < 1.16 else 0.92)
	return Vector3(lerpf(a[2], b[2], k) * slim * bulk, lerpf(a[3], b[3], k) * bulk, lerpf(a[1], b[1], k))


static func _torso(part: Part, top: int, female: bool, detail: bool) -> void:
	var bulk := _bulk(top)
	var rect := _top_rect(top)
	var rings := []
	for row in (TORSO if detail else [TORSO[0], TORSO[2], TORSO[4], TORSO[6], TORSO[8], TORSO[10], TORSO[12]]):
		var at := _torso_at(row[0], female, bulk)
		rings.append([row[0], 0.0, at.z, at.x, at.y, _bind(HIPS, CHEST, row[4]), row[5]])
	_tube(part, rings, rect, TOP, 1.50, 0.92, 22 if detail else 10, 2.4, 0.0, 1.0, 0.035 if detail else 0.0)
	# The neckline: a band for tees, a stand collar otherwise.
	var segments := 14 if detail else 7
	_tube(part, [[1.488, 0.0, 0.004, 0.078, 0.066, _bind(CHEST), 0.82],
		[1.512 if top == 0 or top == 3 else 1.530, 0.0, 0.004, 0.058, 0.056, _bind(CHEST), 0.90],
		[1.502, 0.0, 0.004, 0.050, 0.050, _bind(CHEST), 0.55]], PLAIN_RECT, TOP, 1.53, 1.48, segments)
	if top in [1, 4, 5, 7] and detail:  # collar points
		for side in [-1.0, 1.0]:
			var rows := [PackedVector3Array([Vector3(side * 0.008, 1.522, -0.058), Vector3(side * 0.052, 1.520, -0.040)]),
				PackedVector3Array([Vector3(side * 0.050, 1.452, -0.108), Vector3(side * 0.100, 1.484, -0.078)])]
			var uv := _uv(PLAIN_RECT, 0.5, 0.5)
			_grid(part, rows, [PackedVector2Array([uv, uv]), PackedVector2Array([uv, uv])],
				[_colour(TOP, 1.14), _colour(TOP, 1.05)], [_bind(CHEST), _bind(CHEST)], false, true)
	if top == 2 and detail:  # the hood lying on the back
		_tube(part, [[1.335, 0.0, 0.125, 0.004, 0.004, _bind(CHEST), 0.8],
			[1.375, 0.0, 0.112, 0.085, 0.036, _bind(CHEST), 0.86],
			[1.440, 0.0, 0.092, 0.120, 0.050, _bind(CHEST), 0.98],
			[1.490, 0.0, 0.066, 0.102, 0.048, _bind(CHEST), 1.05],
			[1.515, 0.0, 0.045, 0.060, 0.034, _bind(CHEST), 0.7]], rect, TOP, 1.50, 0.92, 14)


static func _arm(part: Part, side: float, top: int, detail: bool) -> void:
	var upper := ARM_L if side < 0 else ARM_R
	var fore := FORE_L if side < 0 else FORE_R
	var segments := 12 if detail else 6
	var rect := _top_rect(top)
	var shoulder := [[1.458, side * 0.146, 0.0, 0.024, 0.040, _bind(CHEST), 1.0],
		[1.444, side * 0.194, 0.0, 0.050, 0.062, _bind(CHEST, upper, 0.3), 1.0],
		[1.402, side * 0.213, 0.0, 0.056, 0.066, _bind(CHEST, upper, 0.65), 1.0],
		[1.340, side * 0.231, 0.0, 0.054, 0.060, _bind(upper), 1.0]]
	var long := top in [1, 2, 4, 5, 6]
	var sleeve: Array = shoulder.duplicate()
	if top in [2, 5, 6]:  # sweatshirt: sleeves to the wrist, gathered at a ribbed cuff
		sleeve.append_array([[1.230, side * 0.246, 0.0, 0.052, 0.055, _bind(upper), 1.0],
			[1.150, side * 0.260, 0.002, 0.047, 0.050, _bind(upper, fore, 0.3), 0.90],
			[1.115, side * 0.264, 0.0, 0.051, 0.054, _bind(upper, fore, 0.7), 1.02],
			[1.020, side * 0.272, 0.0, 0.049, 0.051, _bind(fore), 1.0],
			[0.940, side * 0.280, 0.0, 0.045, 0.046, _bind(fore), 0.96],
			[0.915, side * 0.282, 0.0, 0.033, 0.036, _bind(fore), 0.72],
			[0.878, side * 0.285, 0.0, 0.031, 0.034, _bind(fore), 0.80],
			[0.876, side * 0.285, 0.0, 0.022, 0.026, _bind(fore), 0.50]])
	elif top == 1 or top == 4:  # shirts: sleeves rolled to the elbow
		sleeve.append_array([[1.235, side * 0.245, 0.0, 0.049, 0.052, _bind(upper), 1.0],
			[1.180, side * 0.254, 0.0, 0.046, 0.049, _bind(upper), 0.96],
			[1.170, side * 0.256, 0.0, 0.052, 0.055, _bind(upper), 1.08],
			[1.135, side * 0.262, 0.0, 0.050, 0.053, _bind(upper, fore, 0.5), 0.92],
			[1.130, side * 0.262, 0.0, 0.034, 0.038, _bind(upper, fore, 0.5), 0.55]])
	else:  # short sleeves with a hem
		sleeve.append_array([[1.275, side * 0.240, 0.0, 0.054, 0.057, _bind(upper), 1.0],
			[1.262, side * 0.242, 0.0, 0.056, 0.059, _bind(upper), 0.74],
			[1.252, side * 0.243, 0.0, 0.041, 0.044, _bind(upper), 0.55]])
	if not detail:
		sleeve = [sleeve[0], sleeve[2], sleeve[3], sleeve[4], sleeve[-2], sleeve[-1]] if long else \
			[sleeve[0], sleeve[2], sleeve[3], sleeve[-2], sleeve[-1]]
	_tube(part, sleeve, rect, TOP, 1.50, 0.92, segments, 2.0, 0.19, 0.14, 0.05 if long and detail else 0.0)

	# The bare arm: biceps, elbow, forearm, wrist.
	var skin := [[1.300, side * 0.234, 0.0, 0.040, 0.043, _bind(upper), 0.85],
		[1.220, side * 0.247, 0.0, 0.041, 0.045, _bind(upper), 1.0],
		[1.165, side * 0.256, 0.002, 0.035, 0.038, _bind(upper, fore, 0.15), 1.0],
		[1.130, side * 0.262, 0.004, 0.034, 0.037, _bind(upper, fore, 0.6), 0.96],
		[1.060, side * 0.269, 0.0, 0.040, 0.042, _bind(fore), 1.0],
		[0.970, side * 0.277, 0.0, 0.031, 0.034, _bind(fore), 1.0],
		[0.900, side * 0.283, -0.002, 0.021, 0.028, _bind(fore), 1.0],
		[0.868, side * 0.286, -0.004, 0.019, 0.029, _bind(fore), 1.0]]
	if top in [2, 5, 6]:
		skin = skin.slice(6)
	elif top == 1 or top == 4:
		skin = skin.slice(3)
	_tube(part, skin, ARM_RECT, SKIN, 1.45, 0.83, segments)

	# Hand: palm, four fingers and a thumb. The palm faces the body.
	var palm := [[0.872, side * 0.286, -0.004, 0.018, 0.029, _bind(fore), 1.0],
		[0.842, side * 0.288, -0.006, 0.019, 0.040, _bind(fore), 1.0],
		[0.806, side * 0.288, -0.006, 0.016, 0.041, _bind(fore), 0.98]]
	if not detail:
		palm.append([0.750, side * 0.284, -0.006, 0.010, 0.030, _bind(fore), 1.0])
		palm.append([0.735, side * 0.282, -0.006, 0.003, 0.008, _bind(fore), 1.0])
		_tube(part, palm, HAND_RECT, SKIN, 0.88, 0.73, 6)
		return
	palm.append([0.797, side * 0.288, -0.006, 0.006, 0.034, _bind(fore), 0.8])
	_tube(part, palm, HAND_RECT, SKIN, 0.88, 0.73, 10, 2.6)
	var lengths := [0.070, 0.078, 0.073, 0.056]
	for f in 4:
		var z := -0.036 + 0.0205 * f
		var tip: float = 0.808 - lengths[f]
		_tube(part, [[0.812, side * 0.288, z, 0.0095, 0.0100, _bind(fore), 0.92],
			[0.808 - lengths[f] * 0.5, side * 0.284, z, 0.0092, 0.0097, _bind(fore), 1.0],
			[tip + 0.008, side * 0.275, z, 0.0083, 0.0088, _bind(fore), 1.0],
			[tip, side * 0.272, z, 0.003, 0.004, _bind(fore), 1.0]], HAND_RECT, SKIN, 0.81, tip, 6)
	_tube(part, [[0.852, side * 0.280, -0.028, 0.014, 0.016, _bind(fore), 0.96],
		[0.818, side * 0.276, -0.050, 0.0125, 0.013, _bind(fore), 1.0],
		[0.790, side * 0.272, -0.059, 0.010, 0.010, _bind(fore), 1.0],
		[0.778, side * 0.271, -0.061, 0.003, 0.004, _bind(fore), 1.0]], HAND_RECT, SKIN, 0.85, 0.775, 7)


## Thin frames in front of the eyes, with arms back to the ears.
static func _glasses(part: Part) -> void:
	var uv := _uv(WATCH_RECT, 0.03, 0.03)  # the dark corner of the watch region
	var t := (1.668 - HEAD_Y0) / (HEAD_Y1 - HEAD_Y0)
	for side in [-1.0, 1.0]:
		var centre := _head_point(side * 21.0, t)
		centre.z = _head_point(0.0, t).z - 0.006
		var outer := PackedVector3Array()
		var inner := PackedVector3Array()
		var uvs := PackedVector2Array()
		for k in 11:
			var a := TAU * (k % 10) / 10.0
			var at := Vector3(_super(cos(a), 3.0), _super(sin(a), 3.0), 0)
			var back := Vector3(0, 0, absf(at.x) * 0.006 if at.x * side > 0.0 else 0.0)
			outer.append(centre + at * Vector3(0.026, 0.018, 0) + back)
			inner.append(centre + at * Vector3(0.022, 0.0145, 0) + back)
			uvs.append(uv)
		_grid(part, [outer, inner], [uvs, uvs], [_colour(SKIN), _colour(SKIN)], [_bind(HEAD), _bind(HEAD)], false, true)
		var hinge := centre + Vector3(side * 0.026, 0.008, 0.005)
		var ear := _head_point(side * 92.0, t + 0.02) + Vector3(side * 0.012, 0, 0)
		_grid(part, [PackedVector3Array([hinge, ear]), PackedVector3Array([hinge - Vector3(0, 0.0045, 0), ear - Vector3(0, 0.0045, 0)])],
			[PackedVector2Array([uv, uv]), PackedVector2Array([uv, uv])], [_colour(SKIN), _colour(SKIN)],
			[_bind(HEAD), _bind(HEAD)], false, true)
	var bridge := _head_point(0.0, t)
	bridge.z -= 0.008
	_grid(part, [PackedVector3Array([bridge + Vector3(-0.006, 0.006, 0), bridge + Vector3(0.006, 0.006, 0)]),
		PackedVector3Array([bridge + Vector3(-0.006, 0.002, 0), bridge + Vector3(0.006, 0.002, 0)])],
		[PackedVector2Array([uv, uv]), PackedVector2Array([uv, uv])], [_colour(SKIN), _colour(SKIN)],
		[_bind(HEAD), _bind(HEAD)], false, true)


static func _watch(part: Part) -> void:
	_tube(part, [[0.888, -0.284, -0.002, 0.0225, 0.0298, _bind(FORE_L), 1.0],
		[0.912, -0.282, -0.002, 0.0240, 0.0310, _bind(FORE_L), 1.0]], WATCH_RECT, TOP, 0.912, 0.888, 12)


## Hips, legs or skirt, and socks.
static func _legs(part: Part, bottom: int, female: bool, detail: bool) -> void:
	var segments := 16 if detail else 8
	var hip := 1.0 if not female else 1.02
	if bottom != 3:
		_tube(part, [[0.800, 0.0, 0.026, 0.040, 0.026, _bind(HIPS), 0.9],
			[0.835, 0.0, 0.022, 0.105, 0.062, _bind(HIPS), 0.95],
			[0.880, 0.0, 0.018, 0.150 * hip, 0.090, _bind(HIPS), 1.0],
			[0.935, 0.0, 0.008, 0.147 * hip, 0.100, _bind(HIPS), 1.0],
			[0.990, 0.0, 0.000, 0.132, 0.091, _bind(HIPS, CHEST, 0.3), 1.0],
			[0.998, 0.0, 0.000, 0.120, 0.082, _bind(HIPS, CHEST, 0.3), 0.6]],
			HIPS_RECT, BOTTOM, 0.995, 0.80, 20 if detail else 10, 2.3)
	var rect := Rect2(256 * (2 if bottom == 3 else bottom), 256, 256, 256)
	if bottom == 4:
		rect = Rect2(0, 256, 256, 256)
	elif bottom == 5:
		rect = Rect2(1024, 256, 256, 256)
	for side in [-1.0, 1.0]:
		var thigh := THIGH_L if side < 0 else THIGH_R
		var shin := SHIN_L if side < 0 else SHIN_R
		var bare := bottom == 2 or bottom == 3  # shorts and skirts
		var rings := [[0.940, side * 0.069, 0.004, 0.073, 0.096, _bind(HIPS, thigh, 0.25), 0.96],
			[0.870, side * 0.086, 0.002, 0.086, 0.104, _bind(HIPS, thigh, 0.6), 1.0],
			[0.780, side * 0.095, 0.002, 0.081, 0.089, _bind(thigh), 1.0],
			[0.670, side * 0.098, 0.000, 0.069, 0.076, _bind(thigh), 1.0],
			[0.570, side * 0.100, -0.002, 0.060, 0.066, _bind(thigh, shin, 0.1), 1.0]]
		var lower := [[0.520, side * 0.100, -0.005, 0.059, 0.066, _bind(thigh, shin, 0.4), 1.0],
			[0.480, side * 0.100, -0.004, 0.057, 0.064, _bind(thigh, shin, 0.7), 0.96],
			[0.390, side * 0.101, 0.008, 0.059, 0.069, _bind(shin), 1.0],
			[0.280, side * 0.101, 0.008, 0.054, 0.060, _bind(shin), 1.0],
			[0.175, side * 0.102, 0.004, 0.050, 0.054, _bind(shin), 1.0],
			[0.125, side * 0.102, 0.004, 0.061 if bottom == 0 else 0.055, 0.065 if bottom == 0 else 0.059, _bind(shin), 0.94],
			[0.082, side * 0.102, 0.006, 0.053, 0.060, _bind(shin), 0.90],
			[0.078, side * 0.102, 0.006, 0.036, 0.042, _bind(shin), 0.5]]
		if bare:
			if bottom == 2:
				rings.append_array([[0.540, side * 0.100, -0.004, 0.064, 0.070, _bind(thigh, shin, 0.25), 0.96],
					[0.528, side * 0.100, -0.004, 0.066, 0.072, _bind(thigh, shin, 0.3), 0.76],
					[0.526, side * 0.100, -0.004, 0.048, 0.054, _bind(thigh, shin, 0.3), 0.55]])
				for r in rings:
					r.append(BOTTOM)
				rings.append([0.545, side * 0.100, -0.004, 0.050, 0.056, _bind(thigh, shin, 0.3), 0.8, SKIN])
			lower = [[0.490, side * 0.100, -0.006, 0.046, 0.052, _bind(thigh, shin, 0.55), 1.0, SKIN],
				[0.440, side * 0.100, 0.000, 0.043, 0.048, _bind(thigh, shin, 0.8), 0.96, SKIN],
				[0.370, side * 0.101, 0.010, 0.050, 0.058, _bind(shin), 1.0, SKIN],
				[0.270, side * 0.101, 0.008, 0.040, 0.045, _bind(shin), 1.0, SKIN],
				[0.170, side * 0.102, 0.006, 0.033, 0.037, _bind(shin), 1.0, SKIN],
				[0.162, side * 0.102, 0.006, 0.037, 0.041, _bind(shin), 1.0, SKIN],
				[0.080, side * 0.102, 0.006, 0.037, 0.041, _bind(shin), 0.9, SKIN]]
		rings.append_array(lower)
		if bottom == 4 or bottom == 5:  # loose trousers, wider the lower they go
			var loose := 1.24 if bottom == 4 else 1.12
			for r in rings:
				if r[0] < 0.70:
					r[3] *= loose
					r[4] *= loose
		if bottom == 3:  # hidden above the knee-length hem
			rings = [[0.700, side * 0.098, 0.000, 0.052, 0.058, _bind(thigh), 0.7, SKIN]] + lower
		if not detail:
			var keep := []
			for i in rings.size():
				if i % 2 == 0 or i == rings.size() - 1:
					keep.append(rings[i])
			rings = keep
		_tube(part, rings, rect, SKIN if bare else BOTTOM, 0.93, 0.06, segments, 2.0, 0.0, 1.0,
			0.045 if detail and not bare else 0.0)
	if bottom == 3:
		_skirt(part, detail)


## A knee-length skirt whose lower rows follow the thighs.
static func _skirt(part: Part, detail: bool) -> void:
	var segments := 24 if detail else 12
	var rings := [[0.995, 0.128, 0.090, 0.0], [0.952, 0.142, 0.103, 0.08], [0.880, 0.176, 0.134, 0.45],
		[0.750, 0.192, 0.158, 0.80], [0.600, 0.208, 0.178, 0.92], [0.580, 0.210, 0.180, 0.94]]
	var rows := []
	var uvs := []
	var cols := []
	var binds := []
	var rect := Rect2(768, 256, 256, 256)
	for ring in rings:
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		var bind := []
		for k in segments + 1:
			var a := PI * 0.5 - TAU * (k % segments) / segments
			var pleat := 1.0 + (0.035 * sin(a * 10.0) if ring[0] < 0.9 else 0.0)
			var x: float = cos(a) * ring[1] * pleat
			row.append(Vector3(x, ring[0], 0.004 + sin(a) * ring[2] * pleat))
			uv.append(_uv(rect, float(k) / segments, (0.995 - ring[0]) / 0.415))
			# Each side follows its own leg, less so at the middle.
			var share: float = ring[3] * clampf(0.55 + absf(x) / 0.10, 0.0, 1.0)
			bind.append(_bind(HIPS, THIGH_L if x < 0 else THIGH_R, share))
		rows.append(row)
		uvs.append(uv)
		cols.append(_colour(BOTTOM, 0.7 if ring[0] < 0.59 else 1.0))
		binds.append(bind)
	_grid(part, rows, uvs, cols, binds, true, false)


## Footwear: 0 trainers, 1 high-tops, 2 boots, 3 sandals.
static func _shoe(part: Part, side: float, kind: int, detail: bool) -> void:
	var foot := FOOT_L if side < 0 else FOOT_R
	var segments := 16 if detail else 8
	var x := side * 0.104
	var upper := [[0.092, 0.050, 0.006, 0.006], [0.082, 0.060, 0.040, 0.046], [0.055, 0.068, 0.052, 0.058],
		[0.010, 0.066, 0.055, 0.060], [-0.045, 0.054, 0.056, 0.048], [-0.100, 0.044, 0.058, 0.038],
		[-0.150, 0.040, 0.053, 0.031], [-0.180, 0.036, 0.040, 0.023], [-0.192, 0.032, 0.006, 0.006]]
	var sole := [[0.094, 0.018, 0.010, 0.010], [0.080, 0.016, 0.053, 0.019], [-0.040, 0.016, 0.062, 0.019],
		[-0.140, 0.016, 0.062, 0.019], [-0.188, 0.018, 0.038, 0.016], [-0.200, 0.020, 0.004, 0.004]]
	if not detail:
		upper = [upper[0], upper[2], upper[5], upper[8]]
	var uv_rect := SHOE_RECT
	if kind == 1:
		uv_rect = HIGHTOP_RECT
	elif kind == 2:
		uv_rect = BOOT_RECT
	if kind == 3:
		# A bare foot with a row of toes, held by leather straps.
		upper = [[0.072, 0.040, 0.004, 0.004], [0.060, 0.050, 0.038, 0.036], [0.010, 0.054, 0.042, 0.040],
			[-0.080, 0.040, 0.047, 0.024], [-0.140, 0.034, 0.050, 0.017], [-0.165, 0.030, 0.040, 0.012],
			[-0.170, 0.028, 0.004, 0.004]]
		if not detail:
			upper = [upper[0], upper[2], upper[4], upper[6]]
		_tube(part, [[0.155, x - side * 0.002, 0.008, 0.033, 0.037, _bind(foot), 1.0],
			[0.070, x, 0.012, 0.036, 0.044, _bind(foot), 1.0]], PLAIN_RECT, SKIN, 0.16, 0.06, segments / 2 + 2)
		for strap in [[0.012, 0.058, 0.049], [-0.105, 0.036, 0.055]]:
			var rows := [PackedVector3Array(), PackedVector3Array()]
			var uvs := [PackedVector2Array(), PackedVector2Array()]
			for k in 9:
				var a := PI * k / 8.0
				for edge in 2:
					rows[edge].append(Vector3(x + cos(a) * strap[2], 0.022 + sin(a) * strap[1], strap[0] + edge * 0.026))
					uvs[edge].append(_uv(PLAIN_RECT, 0.5, 0.5))
			_grid(part, rows, uvs, [_colour(SHOE), _colour(SHOE)], [_bind(foot), _bind(foot)], false, true)
	elif kind > 0:  # the shaft around the ankle
		var top := 0.175 if kind == 1 else 0.235
		_tube(part, [[top, x, 0.006, 0.054, 0.058, _bind(SHIN_L if side < 0 else SHIN_R, foot, 0.2), 0.75],
			[top - 0.012, x, 0.006, 0.060, 0.066, _bind(foot), 1.0],
			[0.055, x, 0.010, 0.059, 0.070, _bind(foot), 1.0]], uv_rect, SHOE, top, 0.02, segments, 2.0, 0.25, 0.5)
	for pass_index in 2:
		var rings: Array = upper if pass_index == 0 else sole
		var rows := []
		var uvs := []
		var cols := []
		var binds := []
		for ring in rings:
			var row := PackedVector3Array()
			var uv := PackedVector2Array()
			for k in segments + 1:
				var a := TAU * (k % segments) / segments
				var y: float = ring[1] + _super(sin(a), 2.4) * ring[3]
				row.append(Vector3(x + _super(cos(a), 2.4) * ring[2], maxf(y, 0.004), ring[0]))
				var v: float = (0.094 - ring[0]) / 0.294
				if pass_index == 0 and kind == 3:
					uv.append(_uv(HAND_RECT, float(k) / segments, v))
				elif pass_index == 0:
					uv.append(_uv(uv_rect, float(k) / segments, v))
				else:  # the sole strip of the atlas region
					uv.append(_uv(uv_rect, 0.68 + 0.14 * float(k) / segments, v))
			rows.append(row)
			uvs.append(uv)
			cols.append(_colour(SKIN if kind == 3 and pass_index == 0 else SHOE))
			binds.append(_bind(foot))
		_grid(part, rows, uvs, cols, binds)


static func _bag_body(part: Part, female: bool, bulk: float, detail: bool) -> void:
	var rings := []
	for ring in [[1.030, 0.165, 0.004, 0.004], [1.042, 0.168, 0.108, 0.048], [1.085, 0.180, 0.140, 0.074],
			[1.180, 0.190, 0.148, 0.088], [1.290, 0.184, 0.140, 0.082], [1.370, 0.164, 0.108, 0.060],
			[1.405, 0.140, 0.050, 0.028], [1.410, 0.135, 0.004, 0.004]]:
		rings.append([ring[0], 0.0, ring[1] + (bulk - 1.0) * 0.12, ring[2], ring[3], _bind(CHEST), 1.0])
	# The seam sits at a side, so the pocket (u 0.25) faces backwards.
	_tube(part, rings, BAG_RECT, BAG, 1.41, 1.03, 16 if detail else 8, 3.4, 0.0, 1.0, 0.0, PI)
	# Straps over the shoulders, lying on the shirt.
	for side in [-1.0, 1.0]:
		var path := [[1.105, 0.150, -1.0], [1.180, 0.122, -1.0], [1.260, 0.104, -1.0], [1.340, 0.097, -1.0],
			[1.420, 0.100, -1.0], [1.468, 0.102, -1.0], [1.505, 0.102, 0.0], [1.470, 0.104, 1.0],
			[1.400, 0.108, 1.0], [1.320, 0.110, 1.0]]
		var rows := []
		var uvs := []
		var cols := []
		var binds := []
		for i in path.size():
			var p: Array = path[i]
			var row := PackedVector3Array()
			var uv := PackedVector2Array()
			for edge in [-0.019, 0.019]:
				var sx: float = side * p[1] + edge
				var y: float = p[0]
				var at := _torso_at(y, female, bulk)
				var across := clampf(absf(sx) / at.x, 0.0, 0.98)
				var surface := at.y * pow(1.0 - pow(across, 2.4), 1.0 / 2.4)
				var lift := 0.011
				row.append(Vector3(sx, y + (0.010 if p[2] == 0.0 else 0.0), at.z + p[2] * (surface + lift)))
				uv.append(_uv(BAG_RECT, 0.74 + edge, float(i) / path.size()))
			rows.append(row)
			uvs.append(uv)
			cols.append(_colour(BAG, 0.8))
			binds.append(_bind(CHEST))
		_grid(part, rows, uvs, cols, binds, false, true)


static func _add(whole: Part, key: String, build: Callable) -> void:
	if not _parts.has(key):
		var fresh := Part.new()
		build.call(fresh)
		_parts[key] = fresh
	var piece: Part = _parts[key]
	var base := whole.v.size()
	whole.v.append_array(piece.v)
	whole.n.append_array(piece.n)
	whole.uv.append_array(piece.uv)
	whole.col.append_array(piece.col)
	whole.bones.append_array(piece.bones)
	whole.weights.append_array(piece.weights)
	var from := whole.index.size()
	whole.index.resize(from + piece.index.size())
	for i in piece.index.size():
		whole.index[from + i] = piece.index[i] + base


static func _mesh(female: bool, top: int, bottom: int, face: int, style: int, bag: bool,
		watch: bool, shoes: int, glasses: bool, detail: bool) -> ArrayMesh:
	if not detail:  # far off these cannot be told apart
		face = 2 if female else 0
		watch = false
		glasses = false
	var key := "%d_%d_%d_%d_%d_%d_%d_%d_%d_%d" % [int(female), top, bottom, face, style, int(bag), int(watch),
		shoes, int(glasses), int(detail)]
	if _meshes.has(key):
		return _meshes[key]
	# Each piece is built once and shared by everyone who wears it.
	var part := Part.new()
	var lod := int(detail)
	_add(part, "torso%d%d%d" % [top, int(female), lod], func(p: Part): _torso(p, top, female, detail))
	_add(part, "head%d_%d" % [face, lod], func(p: Part): _head(p, face, detail))
	_add(part, "hair%d_%d" % [style, lod], func(p: Part): _hair(p, style, detail))
	_add(part, "legs%d%d%d" % [bottom, int(female), lod], func(p: Part): _legs(p, bottom, female, detail))
	_add(part, "arms%d%d" % [top, lod], func(p: Part):
		for side in [-1.0, 1.0]:
			_arm(p, side, top, detail))
	_add(part, "shoes%d%d" % [shoes, lod], func(p: Part):
		for side in [-1.0, 1.0]:
			_shoe(p, side, shoes, detail))
	if watch:
		_add(part, "watch", func(p: Part): _watch(p))
	if glasses:
		_add(part, "glasses", func(p: Part): _glasses(p))
	if bag:
		var bulk := _bulk(top)
		_add(part, "bag%d_%.3f_%d" % [int(female), bulk, lod], func(p: Part): _bag_body(p, female, bulk, detail))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.v
	arrays[Mesh.ARRAY_NORMAL] = part.n
	arrays[Mesh.ARRAY_TEX_UV] = part.uv
	arrays[Mesh.ARRAY_COLOR] = part.col
	arrays[Mesh.ARRAY_BONES] = part.bones
	arrays[Mesh.ARRAY_WEIGHTS] = part.weights
	arrays[Mesh.ARRAY_INDEX] = part.index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[key] = mesh
	return mesh


## While a list is set here, make() leaves the bodies empty and notes them in it,
## so that the school can show before everyone in it is built. build_some()
## fills them in afterwards.
static var waiting = null


static func _dress(skeleton: Skeleton3D, body: Array, detail: bool, material: Material) -> MeshInstance3D:
	var later: bool = waiting != null
	var mi := _instance(skeleton, null if later else _mesh(body[0], body[1], body[2], body[3], body[4],
			body[5], body[6], body[7], body[8], detail), material)
	if later:
		waiting.append({"mesh": mi, "body": body, "detail": detail, "shadow": null})
	return mi


## Builds bodies from such a list, taking them from its end, for about `msec`
## milliseconds (at least one).
static func build_some(list: Array, msec: float) -> void:
	var until := Time.get_ticks_usec() + int(msec * 1000.0)
	while not list.is_empty():
		var job: Dictionary = list.pop_back()
		var body: Array = job.body
		(job.mesh as MeshInstance3D).mesh = _mesh(body[0], body[1], body[2], body[3], body[4],
				body[5], body[6], body[7], body[8], job.detail)
		if job.shadow:
			(job.shadow as Node3D).scale = Vector3.ONE
		if Time.get_ticks_usec() >= until:
			return


static func _instance(skeleton: Skeleton3D, mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	skeleton.add_child(mi)
	mi.skin = skeleton.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	# The mesh is skinned at run time, so give it bounds that always hold it.
	mi.custom_aabb = AABB(Vector3(-0.9, -0.2, -0.9), Vector3(1.8, 2.2, 1.8))
	return mi


static func _vec(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## With `lod` a second, lighter mesh is made for when the person is far off;
## see set_range().
static func make(look: Dictionary, lod := false) -> Dictionary:
	var long_hair: bool = look.get("long_hair", false)
	var female: bool = look.get("female", long_hair or look.get("skirt", false))
	var top: int = look.get("top", 0)
	var bottom: int = look.get("bottom", 3 if look.get("skirt", false) else 0)
	var face: int = look.get("face", 2 if female else 0)
	var style: int = look.get("hair_style", 4 if long_hair else 1)
	var bag = look.get("bag")
	var shoes: int = look.get("shoes", 0)
	var glasses: bool = look.get("glasses", false)

	var material := ShaderMaterial.new()
	material.shader = Person
	material.set_shader_parameter("atlas", Atlas)
	material.set_shader_parameter("palette", PackedVector3Array([
		_vec(look.get("skin", Color(0.77, 0.55, 0.41))), _vec(look.get("shirt", Color(0.86, 0.85, 0.80))),
		_vec(look.get("pants", Color(0.21, 0.31, 0.50))), _vec(look.get("hair", Color(0.17, 0.10, 0.06))),
		_vec(look.get("shoe", Color(0.86, 0.85, 0.81))), _vec(bag if bag != null else Color.BLACK)]))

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

	skeleton.set_bone_pose_scale(HEAD, look.get("head", Vector3.ONE))
	var watch := face % 2 == 0 and not top in [2, 5, 6]
	var body := [female, top, bottom, face, style, bag != null, watch, shoes, glasses]
	var near := _dress(skeleton, body, true, material)
	var far: MeshInstance3D = null
	if lod:
		far = _dress(skeleton, body, false, material)
		# Further off a soft blob underfoot is enough: a real shadow for every
		# one of them costs a second draw on a phone.
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var root := Node3D.new()
	root.add_child(skeleton)
	return {"root": root, "skeleton": skeleton, "mesh": near, "far": far}


## Detailed close by, the light mesh further off, nothing beyond `end`.
static func set_range(parts: Dictionary, end: float, switch := 9.0) -> void:
	var near: MeshInstance3D = parts.mesh
	var far: MeshInstance3D = parts.far
	if far == null:
		near.visibility_range_end = end
		return
	near.visibility_range_end = switch
	far.visibility_range_begin = switch
	far.visibility_range_end = end


static func _turn(skeleton: Skeleton3D, bone: int, x: float, z := 0.0) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion(Vector3.BACK, z) * Quaternion(Vector3.RIGHT, x))


## Walk and run cycle; amount 0 is standing at ease.
static func swing(parts: Dictionary, phase: float, amount: float) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	var step := sin(phase) * amount * 0.75
	var lift := cos(phase) * amount
	# A knee bends while its leg swings forward.
	var knee_l := -0.04 - maxf(lift, 0.0) * 1.15 - amount * 0.12
	var knee_r := -0.04 - maxf(-lift, 0.0) * 1.15 - amount * 0.12
	_turn(skeleton, THIGH_L, step, -0.02)
	_turn(skeleton, THIGH_R, -step, 0.02)
	_turn(skeleton, SHIN_L, knee_l)
	_turn(skeleton, SHIN_R, knee_r)
	# The feet stay close to level.
	_turn(skeleton, FOOT_L, -(step + knee_l) * 0.75, 0.02)
	_turn(skeleton, FOOT_R, -(-step + knee_r) * 0.75, -0.02)
	_turn(skeleton, ARM_L, -step * 0.9, -0.045)
	_turn(skeleton, ARM_R, step * 0.9, 0.045)
	_turn(skeleton, FORE_L, 0.16 + amount * 0.5 + maxf(-step, 0.0) * 0.5, 0.02)
	_turn(skeleton, FORE_R, 0.16 + amount * 0.5 + maxf(step, 0.0) * 0.5, -0.02)
	_turn(skeleton, CHEST, -amount * 0.14)
	_turn(skeleton, HEAD, amount * 0.10)
	skeleton.set_bone_pose_position(HIPS, BONES[HIPS][1] + Vector3(0, absf(cos(phase)) * amount * 0.045 - amount * 0.02, 0))


## In the air with both arms up: a shot or a block.
static func jumpshot(parts: Dictionary) -> void:
	swing(parts, 0.0, 0.0)
	var skeleton: Skeleton3D = parts.skeleton
	for side in [-1.0, 1.0]:
		var left: bool = side < 0
		_turn(skeleton, ARM_L if left else ARM_R, 2.75, 0.12 * side)
		_turn(skeleton, FORE_L if left else FORE_R, 0.45, -0.10 * side)
		_turn(skeleton, THIGH_L if left else THIGH_R, 0.22, 0.02 * side)
		_turn(skeleton, SHIN_L if left else SHIN_R, -0.45)


## Turning the pedals, seated on a bicycle.
static func pedal(parts: Dictionary, phase: float) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	for side in [-1.0, 1.0]:
		var left: bool = side < 0
		var turn := sin(phase + (0.0 if left else PI))
		var thigh := 1.05 + 0.3 * turn
		var knee := 1.15 + 0.4 * turn
		_turn(skeleton, THIGH_L if left else THIGH_R, thigh, 0.08 * side)
		_turn(skeleton, SHIN_L if left else SHIN_R, -knee)
		_turn(skeleton, FOOT_L if left else FOOT_R, (knee - thigh) * 0.8)


## Standing and telling something: a nod and a hand that moves with the words.
static func talk(parts: Dictionary, time: float) -> void:
	swing(parts, 0.0, 0.0)
	var skeleton: Skeleton3D = parts.skeleton
	var beat := sin(time * 5.5)
	_turn(skeleton, HEAD, 0.05 * sin(time * 3.1), 0.035 * sin(time * 2.2))
	_turn(skeleton, ARM_R, 0.34 + 0.08 * beat, 0.10)
	_turn(skeleton, FORE_R, 1.15 + 0.28 * beat, -0.10)


## Sitting on a bench or a chair. `pose` 0 hands in the lap, 1 arms on a table,
## 2 telling something with a hand. `look` turns the head, `time` moves it all.
static func seated(parts: Dictionary, pose: int, thigh: float, knee: float, look: float, time: float) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	var beat := sin(time * 5.0)
	var lean: float = [0.04, 0.16, 0.02][pose]
	_turn(skeleton, CHEST, -lean)
	skeleton.set_bone_pose_rotation(HEAD, Quaternion(Vector3.UP, look)
		* Quaternion(Vector3.RIGHT, lean * 0.6 + 0.03 * sin(time * 1.3)))
	for side in [-1.0, 1.0]:
		var left: bool = side < 0
		_turn(skeleton, THIGH_L if left else THIGH_R, thigh, 0.06 * side)
		_turn(skeleton, SHIN_L if left else SHIN_R, -knee)
		_turn(skeleton, FOOT_L if left else FOOT_R, knee - thigh)
		var arm: float = [0.30, 0.62, 0.30][pose]
		var elbow: float = [0.85, 0.98, 0.85][pose]
		if pose == 2 and not left:
			arm = 0.55 + 0.08 * beat
			elbow = 1.35 + 0.25 * beat
		_turn(skeleton, ARM_L if left else ARM_R, arm, 0.05 * side)
		_turn(skeleton, FORE_L if left else FORE_R, elbow, -0.12 * side)


## Turn only the head, for someone glancing at a neighbour.
static func glance(parts: Dictionary, look: float, nod := 0.0) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	skeleton.set_bone_pose_rotation(HEAD, Quaternion(Vector3.UP, look) * Quaternion(Vector3.RIGHT, nod))


## Seated on a saddle, hands towards the handlebar.
static func sit(parts: Dictionary, thigh: float, knee: float, arm: float, elbow: float, lean: float) -> void:
	var skeleton: Skeleton3D = parts.skeleton
	_turn(skeleton, CHEST, -lean)
	_turn(skeleton, HEAD, lean)
	for side in [-1.0, 1.0]:
		var left: bool = side < 0
		_turn(skeleton, THIGH_L if left else THIGH_R, thigh, 0.10 * side)
		_turn(skeleton, SHIN_L if left else SHIN_R, -knee)
		_turn(skeleton, FOOT_L if left else FOOT_R, (knee - thigh) * 0.8)
		_turn(skeleton, ARM_L if left else ARM_R, arm, 0.03 * side)
		_turn(skeleton, FORE_L if left else FORE_R, elbow)
