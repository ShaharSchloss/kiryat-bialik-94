extends RefCounted
## Curved shapes built into a SurfaceTool: lofts through cross-sections, rounded
## boxes, tubes and turned parts, all with smooth normals.
##
## A piece goes into `[surface]` (plain geometry) or `[surface, colour, finish]`
## (vertex coloured, `finish` being roughness and metalness).

const Geo := preload("res://scripts/geo.gd")


static func _vertex(into: Array, at: Vector3, normal: Vector3) -> void:
	var st: SurfaceTool = into[0]
	if into.size() > 1:
		st.set_color(into[1])
		st.set_uv(into[2])
	else:
		st.set_uv(Vector2.ZERO)
	st.set_normal(normal)
	st.add_vertex(at)


## Godot's front faces wind clockwise, seen from the side the normal points to.
static func _triangle(into: Array, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var across := (b - a).cross(c - a)
	if across.length_squared() < 1e-12:
		return
	_vertex(into, a, na)
	if across.dot(na + nb + nc) > 0.0:
		_vertex(into, c, nc)
		_vertex(into, b, nb)
	else:
		_vertex(into, b, nb)
		_vertex(into, c, nc)


## A skin over `rings` (all with the same number of points). `creases` are the
## point numbers along a ring where the light should break. `pick.call(i, j)`
## says where the piece between rings i, i+1 and points j, j+1 goes ([] leaves a
## hole). Normals point away from each ring's middle, or from `inside`.
static func loft(rings: Array, creases: Array, pick: Callable, inside: Variant = null) -> void:
	var m: int = rings[0].size()
	var group := PackedInt32Array()
	var g := 0
	for j in m - 1:
		if j in creases:
			g += 1
		group.append(g)
	var sums := {}
	var normals: Array = []
	for i in rings.size() - 1:
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i + 1]
		var middle := Vector3.ZERO
		for k in m:
			middle += a[k] + b[k]
		middle /= m * 2.0
		var row: Array = []
		for j in m - 1:
			var n := (b[j + 1] - a[j]).cross(a[j + 1] - b[j])
			var out := (a[j] + a[j + 1] + b[j] + b[j + 1]) * 0.25
			out -= middle if inside == null else Vector3((inside as Vector3).x, (inside as Vector3).y,
				(inside as Vector3).z if (inside as Vector3).z != 0.0 else out.z)
			if n.dot(out) < 0.0:
				n = -n
			n = n.normalized()
			row.append(n)
			for key in [Vector3i(i, j, group[j]), Vector3i(i, j + 1, group[j]), Vector3i(i + 1, j, group[j]),
					Vector3i(i + 1, j + 1, group[j])]:
				sums[key] = sums.get(key, Vector3.ZERO) + n
		normals.append(row)
	for i in rings.size() - 1:
		for j in m - 1:
			var into: Array = pick.call(i, j)
			if into.is_empty():
				continue
			var face: Vector3 = normals[i][j]
			if face == Vector3.ZERO:
				continue
			var at := [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]]
			var n: Array = []
			for key in [Vector3i(i, j, group[j]), Vector3i(i, j + 1, group[j]), Vector3i(i + 1, j + 1, group[j]),
					Vector3i(i + 1, j, group[j])]:
				var smooth: Vector3 = (sums[key] as Vector3).normalized()
				# Across a sharp turn the face keeps its own light.
				n.append(smooth if smooth.dot(face) > 0.45 else face)
			_triangle(into, at[0], at[1], at[2], n[0], n[1], n[2])
			_triangle(into, at[0], at[2], at[3], n[0], n[2], n[3])


## Closes the end of a loft.
static func cap(ring: PackedVector3Array, normal: Vector3, into: Array) -> void:
	var middle := Vector3.ZERO
	for p in ring:
		middle += p
	middle /= ring.size()
	for j in ring.size():
		_triangle(into, middle, ring[j], ring[(j + 1) % ring.size()], normal, normal, normal)


static func flat(st: SurfaceTool, corners: Array, normal: Vector3, color: Color, finish: Vector2) -> void:
	var into := [st, color, finish]
	_triangle(into, corners[0], corners[1], corners[2], normal, normal, normal)
	_triangle(into, corners[0], corners[2], corners[3], normal, normal, normal)


## While set, rounded boxes are built as plain ones (for things seen from far).
static var coarse := false


## A box with its edges rounded to `radius`.
static func rounded(st: SurfaceTool, size: Vector3, pos: Vector3, radius: float, color: Color, finish: Vector2,
		basis := Basis()) -> void:
	var r := minf(radius, minf(size.x, minf(size.y, size.z)) * 0.5)
	var half := size * 0.5
	if coarse:
		var sides := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
		for out in sides:
			var u: Vector3 = Vector3.UP if absf(out.y) < 0.5 else Vector3.RIGHT
			var v: Vector3 = (out as Vector3).cross(u)
			var c: Vector3 = out * half
			var face: Array = []
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				face.append(pos + basis * (c + u * half * q.x + v * half * q.y))
			flat(st, face, (basis * out).normalized(), color, finish)
		return
	var levels := [[-half.y, r], [-half.y + r * 0.3, r * 0.3], [-half.y + r, 0.0], [half.y - r, 0.0],
		[half.y - r * 0.3, r * 0.3], [half.y, r]]
	var rings: Array = []
	for level in levels:
		var inset: float = level[1]
		var hx := half.x - inset
		var hz := half.z - inset
		var c := maxf(r - inset, 0.0)
		var ring := PackedVector3Array()
		for corner in 4:
			var sx := 1.0 if corner == 0 or corner == 3 else -1.0
			var sz := 1.0 if corner < 2 else -1.0
			for k in 3:
				var a := corner * PI * 0.5 + k * PI * 0.25
				ring.append(pos + basis * Vector3(sx * (hx - c) + cos(a) * c, level[0], sz * (hz - c) + sin(a) * c))
		ring.append(ring[0])
		rings.append(ring)
	var into := [st, color, finish]
	for i in rings.size() - 1:
		for j in 12:
			var at := [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]]
			var n: Array = []
			for p in at:
				# Away from the core of the box.
				var local: Vector3 = basis.inverse() * (p - pos)
				var core := Vector3(clampf(local.x, -half.x + r, half.x - r), clampf(local.y, -half.y + r, half.y - r),
					clampf(local.z, -half.z + r, half.z - r))
				n.append((basis * (local - core)).normalized() if local.distance_squared_to(core) > 1e-8
					else (basis * local).normalized())
			_triangle(into, at[0], at[1], at[2], n[0], n[1], n[2])
			_triangle(into, at[0], at[2], at[3], n[0], n[2], n[3])
	cap(rings[0].slice(0, 12), basis * Vector3.DOWN, into)
	cap(rings[-1].slice(0, 12), basis * Vector3.UP, into)


## A round bar along `path`; `radius` may be one number or one per point.
static func tube(st: SurfaceTool, path: PackedVector3Array, radius: Variant, sides: int, color: Color,
		finish: Vector2, closed_ends := true) -> void:
	var rings: Array = []
	var side := Vector3.ZERO
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if along == Vector3.ZERO:
			along = (path[1] - path[0]).normalized()
		if side == Vector3.ZERO:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized()
		var up := along.cross(side)
		var r: float = radius if radius is float else radius[i]
		var ring := PackedVector3Array()
		for k in sides + 1:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	var into := [st, color, finish]
	for i in rings.size() - 1:
		for k in sides:
			var at := [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]
			var centre := [path[i], path[i], path[i + 1], path[i + 1]]
			var n: Array = []
			for q in 4:
				n.append((at[q] - centre[q]).normalized())
			_triangle(into, at[0], at[1], at[2], n[0], n[1], n[2])
			_triangle(into, at[0], at[2], at[3], n[0], n[2], n[3])
	if closed_ends:
		cap(rings[0].slice(0, sides), (path[0] - path[1]).normalized(), into)
		cap(rings[-1].slice(0, sides), (path[-1] - path[-2]).normalized(), into)


## A turned part: `profile` is (radius, height) pairs, spun round the Y axis of
## `axis` at `centre`.
static func lathe(st: SurfaceTool, profile: Array, centre: Vector3, axis: Basis, segments: int, color: Color,
		finish: Vector2) -> void:
	var into := [st, color, finish]
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var slope := b - a
		var out := Vector2(slope.y, -slope.x).normalized()
		for k in segments:
			var at: Array = []
			var n: Array = []
			for q in [[a, k], [a, k + 1], [b, k + 1], [b, k]]:
				var t: float = TAU * q[1] / segments
				var round := Vector3(cos(t), 0, sin(t))
				at.append(centre + axis * (round * q[0].x + Vector3.UP * q[0].y))
				n.append(axis * (round * out.x + Vector3.UP * out.y))
			_triangle(into, at[0], at[1], at[2], n[0], n[1], n[2])
			_triangle(into, at[0], at[2], at[3], n[0], n[2], n[3])
