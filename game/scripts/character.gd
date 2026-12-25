extends RefCounted
## A person painted the way early-2000s open-world games did it: one skinned
## mesh each (a single draw call), with the folds, seams and shadows in a shared
## picture. Bodies, clothes, faces and hair are ready pieces (people.gd, made by
## tools/faces/v5); shoes, bags and small things are built here. Forward is -Z.
##
## Look keys: shirt, pants, skin, hair, shoe (Color), bag (Color or null),
## female, long_hair, skirt, glasses (bool), head (Vector3 scale of the head),
## top (0 tee, 1 shirt, 2 sweatshirt, 3 striped, 4 flannel, 5 denim jacket,
## 6 windbreaker, 7 polo), bottom (0 jeans, 1 cargo, 2 shorts, 3 skirt,
## 4 baggy jeans, 5 track pants), shoes (0 trainers, 1 high-tops, 2 boots,
## 3 sandals), face (0, 1, 4, 5 boys; 2, 3, 6, 7 girls; 8 man, 9 woman),
## hair_style (0 crop, 1 curtains, 2 curls, 3 mullet, 4 long, 5 ponytail,
## 6 coils, 7 buzz, 8 bob, 9 braids, 10 receding, 11 gelled spikes, 12 bowl cut).

const Person := preload("res://shaders/people.gdshader")
const Atlas := preload("res://textures/people3.png")
const People := preload("res://scripts/people.gd")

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

# Places in the shared picture, in pixels (see tools/faces/v5/misc5.py).
const PICTURE := Vector2(2048, 3072)
const SOCK_AT := Vector2(1770, 802) / Vector2(2048, 3072)
const SHOE_RECT := Rect2(4, 2772, 340, 212)
const HIGHTOP_RECT := Rect2(352, 2772, 340, 212)
const BOOT_RECT := Rect2(700, 2772, 340, 212)
const BAG_RECT := Rect2(1284, 514, 250, 250)
const PLAIN_RECT := Rect2(1674, 774, 56, 56)
const HAND_RECT := Rect2(1048, 2772, 64, 128)
const WATCH_RECT := Rect2(1116, 2772, 64, 128)
const DARK_RECT := Rect2(1676, 844, 32, 32)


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
		* (rect.size - Vector2(3, 3))) / PICTURE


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


## Thin frames in front of the eyes, with arms back to the ears.
static func _glasses(part: Part, face: int) -> void:
	var uv := _uv(DARK_RECT, 0.5, 0.5)
	var eye: Array = People.fact("face%d" % maxi(face, 0)).eye
	var front: float = eye[1] - 0.022
	var skull := Part.new()
	People.fill(skull, "face_%d" % maxi(face, 0), 0)
	for p in skull.v:  # clear of the brows, whoever wears them
		if absf(absf(p.x) - 0.034) < 0.020 and absf(p.y - eye[0]) < 0.020:
			front = minf(front, p.z - 0.002)
	for side in [-1.0, 1.0]:
		var centre := Vector3(side * 0.0335, eye[0] - 0.003, front)
		var outer := PackedVector3Array()
		var inner := PackedVector3Array()
		var uvs := PackedVector2Array()
		for k in 15:
			var a := TAU * (k % 14) / 14.0
			var at := Vector3(_super(cos(a), 3.0), _super(sin(a), 3.0), 0)
			var back := Vector3(0, 0, absf(at.x) * 0.008 if at.x * side > 0.0 else 0.0)
			outer.append(centre + at * Vector3(0.0255, 0.0180, 0) + back)
			inner.append(centre + at * Vector3(0.0222, 0.0148, 0) + back)
			uvs.append(uv)
		_grid(part, [outer, inner], [uvs, uvs], [_colour(SHOE), _colour(SHOE)], [_bind(HEAD), _bind(HEAD)], false, true)
		var hinge := centre + Vector3(side * 0.0255, 0.007, 0.007)
		var ear := Vector3(side * 0.083, eye[0] + 0.004, eye[1] + 0.085)
		_grid(part, [PackedVector3Array([hinge, ear]), PackedVector3Array([hinge - Vector3(0, 0.0045, 0), ear - Vector3(0, 0.0045, 0)])],
			[PackedVector2Array([uv, uv]), PackedVector2Array([uv, uv])], [_colour(SHOE), _colour(SHOE)],
			[_bind(HEAD), _bind(HEAD)], false, true)
	var bridge := Vector3(0, eye[0], front - 0.001)
	_grid(part, [PackedVector3Array([bridge + Vector3(-0.0085, 0.004, 0), bridge + Vector3(0.0085, 0.004, 0)]),
		PackedVector3Array([bridge + Vector3(-0.0085, 0.000, 0), bridge + Vector3(0.0085, 0.000, 0)])],
		[PackedVector2Array([uv, uv]), PackedVector2Array([uv, uv])], [_colour(SHOE), _colour(SHOE)],
		[_bind(HEAD), _bind(HEAD)], false, true)


## On the left wrist, wherever this body has it.
static func _watch(part: Part, arms: Part) -> void:
	var low := Vector3.INF
	var high := -Vector3.INF
	for p in arms.v:
		if p.x < 0.0 and p.y > 0.888 and p.y < 0.912:
			low = low.min(p)
			high = high.max(p)
	if low.x > high.x:
		return
	var c := (low + high) * 0.5
	var half := (high - low) * 0.5 + Vector3(0.0022, 0, 0.0022)
	_tube(part, [[0.888, c.x, c.z, half.x, half.z, _bind(FORE_L), 1.0], [0.912, c.x, c.z, half.x, half.z, _bind(FORE_L), 1.0]],
		WATCH_RECT, TOP, 0.912, 0.888, 12)


## Footwear: 0 trainers, 1 high-tops, 2 boots, 3 sandals.
static func _shoe(part: Part, side: float, kind: int, detail: bool, bare := true) -> void:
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
		if not bare:  # under shorts and skirts the leg itself comes down to the foot
			_tube(part, [[0.155, x - side * 0.002, 0.008, 0.033, 0.037, _bind(foot), 1.0],
				[0.070, x, 0.012, 0.036, 0.044, _bind(foot), 1.0]], PLAIN_RECT, SKIN, 0.16, 0.06, segments / 2 + 2)
		for strap in [[-0.012, 0.062, 0.049], [-0.118, 0.040, 0.057]]:
			var rows := [PackedVector3Array(), PackedVector3Array()]
			var uvs := [PackedVector2Array(), PackedVector2Array()]
			for k in 9:
				var a := PI * k / 8.0
				for edge in 2:
					rows[edge].append(Vector3(x + cos(a) * strap[2], 0.022 + sin(a) * strap[1], strap[0] + edge * 0.036))
					uvs[edge].append(_uv(BOOT_RECT, 0.42, 0.55))
			_grid(part, rows, uvs, [_colour(SHOE), _colour(SHOE)], [_bind(foot), _bind(foot)], false, true)
	elif kind > 0 and bare:  # the shaft around the ankle, under trousers unseen
		var top := 0.175 if kind == 1 else 0.235
		_tube(part, [[top, x, 0.006, 0.054, 0.058, _bind(SHIN_L if side < 0 else SHIN_R, foot, 0.2), 0.75],
			[top - 0.012, x, 0.006, 0.060, 0.066, _bind(foot), 1.0],
			[0.055, x, 0.010, 0.059, 0.070, _bind(foot), 1.0]], uv_rect, SHOE, top + 0.02, -0.12, segments, 2.0, 0.0, 0.5)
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


## How far the cloth of `shirt` stands out at (x, y): in front for `way` -1.
static func _cloth_z(shirt: Part, x: float, y: float, way: float) -> float:
	var best := 0.0
	for p in shirt.v:
		if absf(p.x - x) < 0.030 and absf(p.y - y) < 0.028:
			best = maxf(best, p.z * way)
	return best * way


static func _bag_body(part: Part, shirt: Part, detail: bool) -> void:
	var back := maxf(_cloth_z(shirt, 0.0, 1.15, 1.0), _cloth_z(shirt, 0.0, 1.32, 1.0)) - 0.098
	var rings := []
	for ring in [[1.030, 0.165, 0.004, 0.004], [1.042, 0.168, 0.108, 0.048], [1.085, 0.180, 0.140, 0.074],
			[1.180, 0.190, 0.148, 0.088], [1.290, 0.184, 0.140, 0.082], [1.370, 0.164, 0.108, 0.060],
			[1.405, 0.140, 0.050, 0.028], [1.410, 0.135, 0.004, 0.004]]:
		rings.append([ring[0], 0.0, ring[1] + back, ring[2], ring[3], _bind(CHEST), 1.0])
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
				var z := _cloth_z(shirt, sx, y, 1.0 if p[2] == 0.0 else p[2]) * absf(p[2])
				var up := 0.0
				if p[2] == 0.0:  # over the shoulder
					for q in shirt.v:
						if absf(q.x - sx) < 0.03 and absf(q.z) < 0.03 and q.y < 1.495:
							up = maxf(up, q.y)
					y = up if up > 1.38 else p[0] - 0.045
				row.append(Vector3(sx, y + (0.008 if p[2] == 0.0 else 0.0), z + p[2] * 0.009))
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
		watch: bool, shoes: int, glasses: bool, detail: bool, live := 0) -> ArrayMesh:
	if not detail:  # far off these cannot be told apart
		face = 2 if female else 0
		watch = false
		glasses = false
	var key := "%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d" % [int(female), top, bottom, face, style, int(bag), int(watch),
		shoes, int(glasses), int(detail), live if face < 0 else 0]
	if _meshes.has(key):
		return _meshes[key]
	# Each piece is read or built once and shared by everyone who wears it.
	var part := Part.new()
	var lod := int(detail)
	var far := 1 - lod
	var sex := "f" if female else "m"
	var shirt := "%s_%s" % [sex, People.TOPS[top]]
	var arms := "%s_arms_%s" % [sex, People.SLEEVES[top]]
	for piece in [shirt, arms, "%s_%s" % [sex, People.BOTTOMS[bottom]]] + (["%s_bare" % sex] if bottom in [2, 3] else []):
		var sandals: bool = shoes == 3 and piece.ends_with("_bare")
		_add(part, "%s_%d%s" % [piece, far, sandals], func(p: Part):
			People.fill(p, piece, far)
			if sandals:  # no socks in them
				var skin := _uv(PLAIN_RECT, 0.5, 0.5)
				for i in p.v.size():
					if p.uv[i].distance_to(SOCK_AT) < 0.004:
						p.uv[i] = skin)
	# Whatever shows between a short jacket and the trousers is trousers.
	_add(part, "waist", func(p: Part): _tube(p, [[1.035, 0.0, 0.004, 0.104, 0.074, _bind(HIPS, CHEST, 0.5), 0.55],
		[0.950, 0.0, 0.006, 0.120, 0.086, _bind(HIPS), 0.62], [0.880, 0.0, 0.008, 0.116, 0.088, _bind(HIPS), 0.7]],
		PLAIN_RECT, BOTTOM, 1.04, 0.88, 12))
	if face >= 0:
		var collar: bool = People.COLLARS[top]
		_add(part, "head%d_%d_%s_%d" % [face, style, collar, lod], func(p: Part): People.head(p, face, style, collar, far))
	if style >= 0:
		var on := maxi(face, 0) if face >= 0 else live
		_add(part, "hair%d_%d_%d" % [style, on, lod], func(p: Part): People.hair(p, style, on, far))
	var bare := bottom in [2, 3]
	_add(part, "shoes%d%s%d" % [shoes, bare, lod], func(p: Part):
		for side in [-1.0, 1.0]:
			_shoe(p, side, shoes, detail, bare)
		for i in p.v.size():  # sturdier shoes: they carry the figure
			var x := signf(p.v[i].x) * 0.104
			p.v[i] = Vector3(x + (p.v[i].x - x) * 1.14, p.v[i].y * 1.10, p.v[i].z * 1.08 - 0.004))
	if watch:
		_add(part, "watch" + arms, func(p: Part): _watch(p, _parts["%s_%dfalse" % [arms, far]]))
	if glasses:
		_add(part, "glasses%d" % (face if face >= 0 else live), func(p: Part): _glasses(p, face if face >= 0 else live))
	if bag:
		_add(part, "bag%s_%d" % [shirt, lod], func(p: Part):
			var cloth := Part.new()  # measured on the full cloth, near and far
			People.fill(cloth, shirt, 0)
			_bag_body(p, cloth, detail))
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


## The same person with a head that moves in place of the still one (or back).
## Faces move only while somebody is spoken to, so few are needed at a time.
static func animate(parts: Dictionary, on: bool) -> void:
	if parts.has("live") == on or not parts.has("body"):
		return
	var b: Array = parts.body
	var mi: MeshInstance3D = parts.mesh
	if not on:
		(parts.live as Node).queue_free()
		parts.erase("live")
		mi.mesh = _mesh(b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], true)
		return
	mi.mesh = _mesh(b[0], b[1], b[2], -1, b[4], b[5], b[6], b[7], b[8], true, b[3])
	var head := People.live_head(b[3], b[4], People.COLLARS[b[1]], mi.material_override)
	parts.skeleton.add_child(head)
	head.skin = mi.skin
	head.skeleton = NodePath("..")
	head.custom_aabb = mi.custom_aabb
	head.visibility_range_end = mi.visibility_range_end
	parts.live = head


## A face for this moment: `mood` is one of people.gd's MOODS or a mix of them.
static func express(parts: Dictionary, mood: Dictionary) -> void:
	if parts.has("live"):
		People.pose(parts.live, mood)


## The face of someone in a conversation: `mouth` 0..1 how much they are speaking,
## syllable after syllable, over their mood, with a blink every few seconds.
static func chat(parts: Dictionary, mood: String, mouth: float, time: float) -> void:
	if not parts.has("live"):
		return
	var beat := clampf(0.42 + 0.40 * sin(time * 15.0) * sin(time * 5.3 + 1.0) + 0.26 * sin(time * 23.0), 0.0, 1.0)
	var look := People.mix([[People.MOODS[mood], 0.85 - 0.25 * mouth], [People.MOODS.talk, mouth * beat * 1.5]])
	look.round = look.get("round", 0.0) + 0.16 * mouth * maxf(sin(time * 6.1), 0.0)
	look.brows_up = look.get("brows_up", 0.0) + 0.22 * mouth * maxf(sin(time * 1.9), 0.0)
	look.blink = maxf(look.get("blink", 0.0), 1.0 - absf(fmod(time + 1.3, 3.4) - 0.1) / 0.1)
	People.pose(parts.live, look)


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
	return {"root": root, "skeleton": skeleton, "mesh": near, "far": far, "body": body}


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
