extends RefCounted
## Cars of the kinds that filled an Israeli street in the early 1990s: a boxy
## family saloon, its estate, a small hatchback and a working pickup. Invented
## designs, without badges. Forward is -Z.
##
## Everything that is not paint, glass or tail lamp shares one material that
## takes its colour from the vertices, so a car costs four draw calls, not seven.

const Geo := preload("res://scripts/geo.gd")
const CarMesh := preload("res://scripts/car_mesh.gd")

## z of the two ends, of the foot of the windscreen, of the two ends of the roof
## and of the foot of the rear window; widths and heights in metres.
const STYLES := {
	"saloon": {"front": -2.10, "rear": 2.12, "cowl": -0.92, "roof0": -0.42, "roof1": 0.66, "back": 1.16,
		"width": 1.66, "belt": 0.91, "roof": 1.39, "wheel": 0.30, "axles": [-1.34, 1.27], "pillars": [0.16]},
	"wagon": {"front": -2.10, "rear": 2.18, "cowl": -0.92, "roof0": -0.42, "roof1": 1.90, "back": 2.14,
		"width": 1.66, "belt": 0.91, "roof": 1.43, "wheel": 0.30, "axles": [-1.34, 1.30], "pillars": [0.16, 1.16]},
	"hatch": {"front": -1.78, "rear": 1.76, "cowl": -0.82, "roof0": -0.34, "roof1": 1.22, "back": 1.66,
		"width": 1.56, "belt": 0.90, "roof": 1.43, "wheel": 0.28, "axles": [-1.18, 1.18], "pillars": [0.40]},
	"pickup": {"front": -2.14, "rear": 2.36, "cowl": -1.05, "roof0": -0.62, "roof1": 0.28, "back": 0.36,
		"width": 1.68, "belt": 1.02, "roof": 1.62, "wheel": 0.34, "axles": [-1.40, 1.45], "pillars": []},
}

const BLACK := Color(0.045, 0.045, 0.05)
const DARK := Color(0.12, 0.12, 0.13)
const SILVER := Color(0.62, 0.63, 0.65)
const CHROME := Color(0.82, 0.82, 0.84)
const LENS := Color(0.90, 0.90, 0.86)
const AMBER := Color(0.95, 0.45, 0.04)
const PLATE := Color(0.95, 0.74, 0.04)
## Roughness and metalness of each finish.
const PLASTIC := Vector2(0.75, 0.0)
const METAL := Vector2(0.28, 0.85)
const GLAZE := Vector2(0.18, 0.3)

## Which of the seven bars make each figure: top, upper left, upper right,
## middle, lower left, lower right, bottom.
const FIGURES := [[0, 1, 2, 4, 5, 6], [2, 5], [0, 2, 3, 4, 6], [0, 2, 3, 5, 6], [1, 2, 3, 5],
	[0, 1, 3, 5, 6], [0, 1, 3, 4, 5, 6], [0, 2, 5], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 5, 6]]


static func detail_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


static func materials() -> Dictionary:
	var out := CarMesh.materials()
	out["car_detail"] = detail_material()
	return out


# ---------------------------------------------------------------- pieces

## A mesh into the shared detail surface, in one colour and finish.
static func _part(st: SurfaceTool, mesh: Mesh, xform: Transform3D, color: Color, finish: Vector2) -> void:
	var arrays := Geo.plain(mesh).surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		st.set_color(color)
		st.set_uv(finish)
		st.set_normal((xform.basis * normals[i]).normalized())
		st.add_vertex(xform * vertices[i])


static func _block(st: SurfaceTool, size: Vector3, pos: Vector3, color: Color, finish := PLASTIC,
		basis := Basis()) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(st, mesh, Transform3D(basis, pos), color, finish)


## A flat four-cornered piece facing `normal`, in the detail surface.
static func _flat(st: SurfaceTool, corners: Array, normal: Vector3, color: Color, finish := PLASTIC) -> void:
	for order in [[0, 1, 2], [0, 2, 3]]:
		var p: Array = [corners[order[0]], corners[order[1]], corners[order[2]]]
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(normal) > 0.0:
			p = [p[0], p[2], p[1]]
		for v in p:
			st.set_color(color)
			st.set_uv(finish)
			st.set_normal(normal)
			st.add_vertex(v)


static func _pane(st: SurfaceTool, corners: Array, normal: Vector3) -> void:
	var n := [normal, normal, normal, normal]
	Geo.quad(st, corners, n, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## A yellow number plate with black figures, facing `toward` (-1 front, 1 rear).
static func _plate(st: SurfaceTool, at: Vector3, toward: float, number: String) -> void:
	var out := Vector3(0, 0, toward)
	var right := Vector3(toward, 0, 0)  # as read from outside
	var flat := func(x: float, y: float, w: float, h: float, lift: float, color: Color) -> void:
		var c := at + right * x + Vector3(0, y, 0) + out * lift
		_flat(st, [c + right * (-w * 0.5) + Vector3(0, h * 0.5, 0), c + right * (w * 0.5) + Vector3(0, h * 0.5, 0),
			c + right * (w * 0.5) - Vector3(0, h * 0.5, 0), c + right * (-w * 0.5) - Vector3(0, h * 0.5, 0)], out, color)
	flat.call(0.0, 0.0, 0.52, 0.125, 0.0, PLATE)
	var x := -0.225
	for i in number.length():
		var sign := number[i]
		if sign == "-":
			flat.call(x, 0.0, 0.022, 0.012, 0.004, BLACK)
			x += 0.036
			continue
		var bars := [Vector4(0, 0.036, 0.030, 0.011), Vector4(-0.012, 0.018, 0.011, 0.036),
			Vector4(0.012, 0.018, 0.011, 0.036), Vector4(0, 0, 0.030, 0.011),
			Vector4(-0.012, -0.018, 0.011, 0.036), Vector4(0.012, -0.018, 0.011, 0.036),
			Vector4(0, -0.036, 0.030, 0.011)]
		for bar in FIGURES[int(sign)]:
			flat.call(x + bars[bar].x, bars[bar].y, bars[bar].z, bars[bar].w, 0.004, BLACK)
		x += 0.056


# ---------------------------------------------------------------- the car

## One wheel, axle along X: tyre, pressed-steel hubcap with its slots.
static func wheel(style: String) -> ArrayMesh:
	var r: float = STYLES[style].wheel
	var st := Geo.tool()
	var lay := Basis(Vector3.BACK, PI * 0.5)
	for spec in [[r, r, 0.19, BLACK, PLASTIC, 16], [r * 0.66, r * 0.66, 0.202, SILVER, METAL, 16],
			[r * 0.20, r * 0.20, 0.224, CHROME, METAL, 8]]:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = spec[0]
		mesh.top_radius = spec[1]
		mesh.height = spec[2]
		mesh.radial_segments = spec[5]
		mesh.rings = 0
		_part(st, mesh, Transform3D(lay, Vector3.ZERO), spec[3], spec[4])
	for k in 8:
		var turn := Basis(Vector3.RIGHT, k * PI / 4.0)
		_block(st, Vector3(0.208, r * 0.20, r * 0.09), turn * Vector3(0, r * 0.45, 0), DARK, PLASTIC, turn)
	return st.commit()


static func _profile(s: Dictionary) -> Array:
	var front: float = s.front
	var rear: float = s.rear
	var belt: float = s.belt
	var arch: float = s.wheel + 0.07
	var out: Array = [Vector2(front + 0.02, 0.36), Vector2(front, 0.60), Vector2(front + 0.03, belt - 0.19),
		Vector2(front + 0.14, belt - 0.14), Vector2(s.cowl, belt), Vector2(s.back, belt),
		Vector2(rear - 0.07, belt - 0.02), Vector2(rear - 0.01, belt - 0.12), Vector2(rear, 0.55),
		Vector2(rear - 0.03, 0.36)]
	var axles: Array = [s.axles[1], s.axles[0]]
	for axle in axles:
		# Over the wheel, from behind it to in front of it.
		for k in 7:
			var a := PI * k / 6.0
			out.append(Vector2(axle + cos(a) * arch, maxf(0.34, s.wheel + sin(a) * arch)))
	return out


## Body surfaces (no wheels), keyed by material name. `paint` picks the colour.
static func body(style: String, paint: String, number := "94-214-06") -> Dictionary:
	var s: Dictionary = STYLES[style]
	var shell := Geo.tool()
	var glass := Geo.tool()
	var tail := Geo.tool()
	var d := Geo.tool()

	var w: float = s.width * 0.5
	var belt: float = s.belt
	var roof: float = s.roof
	var front: float = s.front
	var rear: float = s.rear
	var pickup := style == "pickup"

	# Lower body. A pickup's stops behind the cab; its bed is built below.
	if pickup:
		var cab: Array = []
		var short := s.duplicate()
		short.rear = s.back + 0.12
		short.back = s.back
		short.axles = [s.axles[0]]
		cab = [Vector2(front + 0.02, 0.40), Vector2(front, 0.66), Vector2(front + 0.03, belt - 0.20),
			Vector2(front + 0.14, belt - 0.15), Vector2(s.cowl, belt), Vector2(s.back + 0.12, belt),
			Vector2(s.back + 0.12, 0.40)]
		var arch: float = s.wheel + 0.07
		for k in 7:
			var a := PI * k / 6.0
			cab.append(Vector2(s.axles[0] + cos(a) * arch, maxf(0.40, s.wheel + sin(a) * arch)))
		CarMesh._extrude(shell, cab, 0.40, belt, w, w - 0.02)
	else:
		CarMesh._extrude(shell, _profile(s), 0.34, belt, w, w - 0.03)

	# The cab above the waist: painted frame, then the panes set into it.
	var wb := w - 0.115
	var wr := wb - 0.13
	var up := roof - belt
	var side_x := func(y: float) -> float: return lerpf(wb, wr, (y - belt) / up)
	var front_z := func(y: float) -> float: return lerpf(s.cowl, s.roof0, (y - belt) / up)
	var back_z := func(y: float) -> float: return lerpf(s.back, s.roof1, (y - belt) / up)
	for side in [-1.0, 1.0]:
		var normal := Vector3(side, (wb - wr) / up, 0).normalized()
		_pane(shell, [Vector3(side * wb, belt, s.cowl), Vector3(side * wr, roof, s.roof0),
			Vector3(side * wr, roof, s.roof1), Vector3(side * wb, belt, s.back)], normal)
		var low := belt + 0.035
		var high := roof - 0.065
		var cuts: Array = s.pillars
		for i in cuts.size() + 1:
			var from_low: float = front_z.call(low) + 0.085 if i == 0 else cuts[i - 1] + 0.035
			var from_high: float = front_z.call(high) + 0.085 if i == 0 else cuts[i - 1] + 0.035
			var last: bool = i == cuts.size()
			var to_low: float = back_z.call(low) - 0.11 if last else cuts[i] - 0.035
			var to_high: float = back_z.call(high) - 0.11 if last else cuts[i] - 0.035
			var lift := normal * 0.007
			_pane(glass, [Vector3(side * side_x.call(low), low, from_low) + lift,
				Vector3(side * side_x.call(high), high, from_high) + lift,
				Vector3(side * side_x.call(high), high, to_high) + lift,
				Vector3(side * side_x.call(low), low, to_low) + lift], normal)
		for cut in cuts:  # black door pillars
			_flat(d, [Vector3(side * side_x.call(low), low, cut - 0.035) + normal * 0.008,
				Vector3(side * side_x.call(high), high, cut - 0.035) + normal * 0.008,
				Vector3(side * side_x.call(high), high, cut + 0.035) + normal * 0.008,
				Vector3(side * side_x.call(low), low, cut + 0.035) + normal * 0.008], normal, BLACK)
		# Window surround along the waist and the rain gutter at the roof.
		_block(d, Vector3(0.015, 0.022, s.back - s.cowl - 0.12), Vector3(side * (wb + 0.012), belt + 0.014,
			(s.cowl + s.back) * 0.5), BLACK)
		_block(d, Vector3(0.022, 0.018, s.roof1 - s.roof0 + 0.04), Vector3(side * (wr + 0.006), roof - 0.008,
			(s.roof0 + s.roof1) * 0.5), BLACK)

	# Windscreen and rear window, in their black rubber.
	for face in [[s.cowl, s.roof0, -1.0], [s.back, s.roof1, 1.0]]:
		var foot: float = face[0]
		var head: float = face[1]
		var at := func(u: float, v: float) -> Vector3:
			return Vector3(u * lerpf(wb, wr, v), belt + up * v, lerpf(foot, head, v))
		var normal: Vector3 = Vector3(0, absf(head - foot), face[2] * up).normalized()
		_pane(shell, [at.call(-1.0, 0.0), at.call(-1.0, 1.0), at.call(1.0, 1.0), at.call(1.0, 0.0)], normal)
		_flat(d, [at.call(-0.93, 0.06) + normal * 0.006, at.call(-0.93, 0.92) + normal * 0.006,
			at.call(0.93, 0.92) + normal * 0.006, at.call(0.93, 0.06) + normal * 0.006], normal, BLACK)
		_pane(glass, [at.call(-0.89, 0.10) + normal * 0.009, at.call(-0.89, 0.88) + normal * 0.009,
			at.call(0.89, 0.88) + normal * 0.009, at.call(0.89, 0.10) + normal * 0.009], normal)
		if face[2] < 0.0:  # wipers, parked
			for u in [-0.42, 0.28]:
				var from: Vector3 = at.call(u - 0.2, 0.10) + normal * 0.022
				var to: Vector3 = at.call(u + 0.26, 0.20) + normal * 0.022
				_block(d, Vector3(from.distance_to(to), 0.014, 0.014), (from + to) * 0.5, BLACK, PLASTIC,
					Basis(Quaternion(Vector3.RIGHT, (to - from).normalized())))
	_pane(shell, [Vector3(-wr, roof, s.roof0), Vector3(wr, roof, s.roof0), Vector3(wr, roof, s.roof1),
		Vector3(-wr, roof, s.roof1)], Vector3.UP)

	# Sides: rubbing strip, door gaps, handles, mirrors.
	var doors: Array = [s.cowl + 0.12]
	doors.append_array(s.pillars.slice(0, 1))
	doors.append(s.back - 0.06 if pickup else (s.pillars[1] if style == "wagon" else minf(s.back, s.axles[1] - s.wheel - 0.12)))
	var strip_from: float = s.axles[0] + s.wheel + 0.10
	var strip_to: float = (s.back + 0.05) if pickup else (s.axles[1] - s.wheel - 0.10)
	for side in [-1.0, 1.0]:
		_block(d, Vector3(0.025, 0.07, strip_to - strip_from), Vector3(side * (w - 0.004), 0.62,
			(strip_from + strip_to) * 0.5), DARK)
		for i in doors.size():
			_block(d, Vector3(0.008, belt - 0.45, 0.012), Vector3(side * (w - 0.022), (belt + 0.43) * 0.5, doors[i]), BLACK)
			if i > 0:
				_block(d, Vector3(0.03, 0.03, 0.13), Vector3(side * (w - 0.012), belt - 0.13, doors[i] - 0.17), BLACK)
		var mirror := Vector3(side * (w + 0.075), belt + 0.11, s.cowl + 0.16)
		_block(d, Vector3(0.10, 0.025, 0.04), Vector3(side * (w - 0.01), belt + 0.07, s.cowl + 0.17), BLACK)
		_block(d, Vector3(0.13, 0.10, 0.075), mirror, BLACK)
		_flat(d, [mirror + Vector3(-0.055, 0.04, 0.0385), mirror + Vector3(0.055, 0.04, 0.0385),
			mirror + Vector3(0.055, -0.04, 0.0385), mirror + Vector3(-0.055, -0.04, 0.0385)], Vector3.BACK,
			SILVER, GLAZE)

	# Ends: plastic bumpers that wrap round the corners, lamps, grille, plates.
	var high_nose := 0.02 if pickup else 0.0
	for end in [-1.0, 1.0]:
		var z: float = front if end < 0.0 else rear
		if pickup and end > 0.0:
			_block(d, Vector3(w * 2.0 - 0.10, 0.09, 0.10), Vector3(0, 0.52, z + 0.02), DARK)
			continue
		_block(d, Vector3(w * 2.0 - 0.14, 0.17, 0.11), Vector3(0, 0.47 + high_nose, z + end * 0.035), DARK)
		for side in [-1.0, 1.0]:
			_block(d, Vector3(0.09, 0.17, 0.34), Vector3(side * (w - 0.055), 0.47 + high_nose, z - end * 0.10), DARK)
		_block(d, Vector3(w * 2.0 - 0.14, 0.02, 0.012), Vector3(0, 0.52 + high_nose, z + end * 0.096), SILVER, METAL)
	var lamp_y := 0.66 + high_nose * 3.0
	var nose := front - 0.012
	_block(d, Vector3(w * 2.0 - 0.20, 0.17, 0.03), Vector3(0, lamp_y, nose + 0.012), BLACK)
	for k in 3:
		_block(d, Vector3(w * 2.0 - 0.92, 0.014, 0.012), Vector3(0, lamp_y - 0.05 + k * 0.05, nose - 0.005), SILVER, METAL)
	for side in [-1.0, 1.0]:
		_block(d, Vector3(0.25, 0.13, 0.025), Vector3(side * (w - 0.30), lamp_y, nose - 0.008), LENS, GLAZE)
		_block(d, Vector3(0.10, 0.13, 0.03), Vector3(side * (w - 0.115), lamp_y, nose - 0.004), AMBER, GLAZE)
	_plate(d, Vector3(0, 0.47 + high_nose, front - 0.095), -1.0, number)

	var back_end := rear + 0.006
	var tail_y := 0.72
	if not pickup:
		for side in [-1.0, 1.0]:
			var x: float = side * (w - 0.24)
			_block(d, Vector3(0.36, 0.19, 0.02), Vector3(x, tail_y, back_end - 0.006), BLACK)
			var red := BoxMesh.new()
			red.size = Vector3(0.17, 0.16, 0.03)
			tail.append_from(Geo.plain(red), 0, Transform3D(Basis(), Vector3(x + side * 0.08, tail_y, back_end)))
			_block(d, Vector3(0.155, 0.075, 0.03), Vector3(x - side * 0.09, tail_y + 0.042, back_end), AMBER, GLAZE)
			_block(d, Vector3(0.155, 0.075, 0.03), Vector3(x - side * 0.09, tail_y - 0.042, back_end), LENS, GLAZE)
		_plate(d, Vector3(0, tail_y if style == "saloon" else 0.70, rear + 0.008), 1.0, number)
		_block(d, Vector3(w * 2.0 - 0.16, 0.012, 0.01), Vector3(0, belt - 0.14, rear + 0.002), BLACK)  # boot gap
		_block(d, Vector3(0.06, 0.06, 0.16), Vector3(-w * 0.55, 0.31, rear - 0.02), DARK, METAL)  # exhaust
	else:
		# The load bed: floor, two sides and the tailgate.
		var from: float = s.back + 0.16
		var mid := (from + rear) * 0.5
		var length: float = rear - from
		var arch: float = s.wheel + 0.08
		for side in [-1.0, 1.0]:
			var bed: Array = [Vector2(from, 0.50), Vector2(from, 1.00), Vector2(rear, 1.00), Vector2(rear, 0.50)]
			for k in 7:
				var a := PI * k / 6.0
				bed.append(Vector2(s.axles[1] + cos(a) * arch, maxf(0.50, s.wheel + sin(a) * arch)))
			var half := Geo.tool()
			CarMesh._extrude(half, bed, 0.50, 1.00, 0.04, 0.04)
			shell.append_from(half.commit(), 0, Transform3D(Basis(), Vector3(side * (w - 0.07), 0, 0)))
			_block(d, Vector3(0.09, 0.035, length), Vector3(side * (w - 0.07), 1.015, mid), DARK)
		var gate := BoxMesh.new()
		gate.size = Vector3(w * 2.0 - 0.16, 0.50, 0.05)
		shell.append_from(Geo.plain(gate), 0, Transform3D(Basis(), Vector3(0, 0.75, rear - 0.025)))
		shell.append_from(Geo.plain(gate), 0, Transform3D(Basis(), Vector3(0, 0.75, from + 0.025)))
		_block(d, Vector3(w * 2.0 - 0.14, 0.035, 0.07), Vector3(0, 1.015, rear - 0.025), DARK)
		_block(d, Vector3(w * 2.0 - 0.20, 0.05, length - 0.08), Vector3(0, 0.62, mid), DARK)
		for side in [-1.0, 1.0]:
			_block(d, Vector3(0.20, 0.10, 0.02), Vector3(side * (w - 0.20), 0.62, rear + 0.006), BLACK)
			var red := BoxMesh.new()
			red.size = Vector3(0.11, 0.08, 0.03)
			tail.append_from(Geo.plain(red), 0, Transform3D(Basis(), Vector3(side * (w - 0.17), 0.62, rear + 0.01)))
			_block(d, Vector3(0.07, 0.08, 0.03), Vector3(side * (w - 0.27), 0.62, rear + 0.01), AMBER, GLAZE)
			_block(d, Vector3(0.24, 0.26, 0.02), Vector3(side * (w - 0.17), 0.34, s.axles[1] + s.wheel + 0.14), BLACK)
		_plate(d, Vector3(0, 0.66, rear + 0.008), 1.0, number)

	# Underneath, so that the road does not show through.
	_block(d, Vector3(w * 2.0 - 0.45, 0.10, s.axles[1] - s.axles[0] - s.wheel * 2.0 - 0.12),
		Vector3(0, 0.36, (s.axles[0] + s.axles[1]) * 0.5), BLACK)
	# An aerial, and on the estate a rack.
	_block(d, Vector3(0.008, 0.55, 0.008), Vector3(w - 0.16, belt + 0.22, s.cowl - 0.14), BLACK, PLASTIC,
		Basis(Vector3.RIGHT, 0.45))
	if style == "wagon":
		for side in [-1.0, 1.0]:
			_block(d, Vector3(0.03, 0.03, s.roof1 - s.roof0 - 0.35), Vector3(side * (wr - 0.05), roof + 0.085,
				(s.roof0 + s.roof1) * 0.5 + 0.1), BLACK)
		for k in 3:
			var z: float = lerpf(s.roof0 + 0.45, s.roof1 - 0.25, k / 2.0)
			_block(d, Vector3(wr * 2.0 - 0.06, 0.025, 0.04), Vector3(0, roof + 0.10, z), BLACK)
			for side in [-1.0, 1.0]:
				_block(d, Vector3(0.03, 0.09, 0.04), Vector3(side * (wr - 0.05), roof + 0.045, z), BLACK)

	return {paint: shell.commit(), "car_glass": glass.commit(), "car_tail": tail.commit(), "car_detail": d.commit()}


# ---------------------------------------------------------------- two wheels

const TwoWheelers := preload("res://scripts/two_wheelers.gd")


static func _rod(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, color: Color, finish := PLASTIC,
		sides := 6) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = sides
	mesh.rings = 0
	_part(st, mesh, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5), color, finish)


static func _figures(st: SurfaceTool, at: Vector3, number: String) -> void:
	# A motorcycle's plate is small, so the car's is drawn at half size.
	var small := Geo.tool()
	_plate(small, Vector3.ZERO, 1.0, number)
	var arrays := small.commit().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in vertices.size():
		st.set_color(colors[i])
		st.set_uv(PLASTIC)
		st.set_normal(Vector3.BACK)
		st.add_vertex(at + vertices[i] * Vector3(0.42, 0.95, 0.42))


## A scooter or trail bike: the shape the game has, with the things that date it
## to the early nineties. Returns meshes by material, like TwoWheelers.make.
static func two_wheeler(spec: Dictionary, number := "94-108-52") -> Dictionary:
	var scooter: bool = spec.kind == "scooter"
	var base := TwoWheelers.make(spec, false)
	var d := Geo.tool()
	var out := {}
	var shades := {"car_trim": [BLACK, PLASTIC], "car_chrome": [CHROME, METAL], "car_lamp": [LENS, GLAZE]}
	for key in base:
		if not shades.has(key):
			out[key] = base[key]
			continue
		var arrays := (base[key] as ArrayMesh).surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in vertices.size():
			d.set_color(shades[key][0])
			d.set_uv(shades[key][1])
			d.set_normal(normals[i])
			d.add_vertex(vertices[i])
	var lay := Basis(Vector3.BACK, PI * 0.5)
	# Spoked or cast wheels, standing on the same axles as before.
	for info in TwoWheelers.wheels(scooter, spec.get("square", false)):
		var centre := Vector3(0, info[1], info[0])
		var ring := TorusMesh.new()
		ring.outer_radius = info[1]
		ring.inner_radius = info[1] - info[2]
		ring.rings = 18
		ring.ring_segments = 8
		_part(d, ring, Transform3D(lay, centre), BLACK, PLASTIC)
		var rim := TorusMesh.new()
		rim.outer_radius = info[1] - info[2] + 0.004
		rim.inner_radius = info[1] - info[2] - 0.018
		rim.rings = 18
		rim.ring_segments = 4
		_part(d, rim, Transform3D(lay, centre), SILVER, METAL)
		_rod(d, centre + Vector3(-0.07, 0, 0), centre + Vector3(0.07, 0, 0), 0.055 if scooter else 0.04, SILVER, METAL, 10)
		var spokes := 5 if scooter else 12
		for k in spokes:
			var turn := Basis(Vector3.RIGHT, k * TAU / spokes)
			var long: float = info[1] - info[2] - 0.01
			_block(d, Vector3(0.022, long, 0.04) if scooter else Vector3(0.008, long, 0.008),
				centre + turn * Vector3(0, long * 0.5, 0), SILVER, METAL, turn)
	# Handlebar: grips, levers, round mirrors and a dial.
	var bar := Vector3(0, 1.07, -0.34) if scooter else Vector3(0, 1.10, -0.38)
	var half := 0.34 if scooter else 0.38
	for side in [-1.0, 1.0]:
		var end := bar + Vector3(side * half, 0, 0)
		_rod(d, end - Vector3(side * 0.11, 0, 0), end + Vector3(side * 0.01, 0, 0), 0.026, DARK)
		_rod(d, end + Vector3(-side * 0.13, 0.0, -0.05), end + Vector3(side * 0.0, -0.015, -0.07), 0.009, SILVER, METAL)
		var stalk := bar + Vector3(side * (half - 0.09), 0.17, -0.02)
		_rod(d, bar + Vector3(side * (half - 0.14), 0, 0), stalk, 0.008, BLACK)
		_rod(d, stalk + Vector3(0, 0, -0.012), stalk + Vector3(0, 0, 0.012), 0.052, BLACK, PLASTIC, 10)
		_rod(d, stalk + Vector3(0, 0, 0.012), stalk + Vector3(0, 0, 0.016), 0.042, SILVER, GLAZE, 10)
	_rod(d, bar + Vector3(0, 0.03, 0.02), bar + Vector3(0, 0.09, 0.05), 0.055, BLACK, PLASTIC, 10)
	# Amber indicators on stalks, front and back.
	var front_at := Vector3(0.17, 0.93, -0.45) if scooter else Vector3(0.18, 0.93, -0.55)
	var rear_at := Vector3(0.17, 0.66, 0.88) if scooter else Vector3(0.17, 0.80, 0.94)
	for side in [-1.0, 1.0]:
		for at in [front_at, rear_at]:
			var tip := Vector3(side * at.x, at.y, at.z)
			_rod(d, Vector3(side * 0.04, at.y, at.z), tip, 0.008, BLACK)
			_block(d, Vector3(0.075, 0.048, 0.055), tip, AMBER, GLAZE)
	# The number plate at the tail.
	var tail_at := Vector3(0, 0.50, 0.945) if scooter else Vector3(0, 0.69, 1.03)
	_figures(d, tail_at, number)
	_block(d, Vector3(0.05, 0.12, 0.02), tail_at + Vector3(0, 0.07, -0.03), BLACK)
	if scooter:
		# A round lamp, the stripes of the day, a kick-start and a floor mat.
		_rod(d, Vector3(0, 1.01, -0.44), Vector3(0, 1.01, -0.485), 0.072, CHROME, METAL, 12)
		_rod(d, Vector3(0, 1.01, -0.485), Vector3(0, 1.01, -0.49), 0.058, LENS, GLAZE, 12)
		var wide := 0.38 if spec.get("square", false) else 0.32
		for side in [-1.0, 1.0]:
			for k in 3:
				_block(d, Vector3(0.006, 0.018, 0.42 - k * 0.09), Vector3(side * (wide * 0.5 + 0.052),
					0.66 - k * 0.035, 0.55 + k * 0.03), [LENS, AMBER, DARK][k], GLAZE, Basis(Vector3.RIGHT, -0.12))
		_rod(d, Vector3(0.19, 0.34, 0.42), Vector3(0.21, 0.46, 0.62), 0.016, SILVER, METAL)
		for k in 5:
			_block(d, Vector3(wide - 0.02, 0.008, 0.028), Vector3(0, 0.345, -0.27 + k * 0.085), DARK)
	else:
		# Fork gaiters, foot pegs, chain and its guard, kick-start.
		for x in [-0.09, 0.09]:
			var low := Vector3(x, 0.34, -0.70)
			var high := Vector3(x, 1.03, -0.43)
			for k in 7:
				var at := low.lerp(high, 0.34 + k * 0.055)
				_rod(d, at, at + (high - low).normalized() * 0.022, 0.044, BLACK)
		for side in [-1.0, 1.0]:
			_rod(d, Vector3(side * 0.10, 0.36, 0.08), Vector3(side * 0.24, 0.36, 0.08), 0.018, SILVER, METAL)
		for run in [[0.42, 0.38], [0.34, 0.26]]:  # the chain, top and bottom
			_rod(d, Vector3(-0.11, run[0], 0.08), Vector3(-0.11, run[1], 0.68), 0.007, DARK, METAL, 4)
		_block(d, Vector3(0.02, 0.05, 0.46), Vector3(-0.115, 0.45, 0.40), BLACK, PLASTIC, Basis(Vector3.RIGHT, 0.20))
		_rod(d, Vector3(0.14, 0.44, 0.04), Vector3(0.17, 0.62, 0.17), 0.014, SILVER, METAL)
	out["car_detail"] = d.commit()
	return out
