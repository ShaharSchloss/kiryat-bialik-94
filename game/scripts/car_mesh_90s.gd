extends RefCounted
## Cars of the kinds that filled an Israeli street in the early 1990s: a family
## saloon, its estate, a small hatchback and a working pickup. Invented designs,
## without badges. Forward is -Z.
##
## Bodies are lofted through cross-sections, so that they have a crowned bonnet
## and roof, a shoulder line and rounded ends; the glass is see-through with a
## cabin behind it. `level` 0 is for close by, 1 for further off.

const Geo := preload("res://scripts/geo.gd")
const CarMesh := preload("res://scripts/car_mesh.gd")
const Forms := preload("res://scripts/forms.gd")

## z of the two ends, of the foot of the windscreen, of the two ends of the roof,
## of the foot of the rear window and of the last side glass; metres.
const STYLES := {
	"saloon": {"front": -2.10, "rear": 2.12, "cowl": -0.90, "roof0": -0.34, "roof1": 0.70, "back": 1.20,
		"glass_end": 0.96, "width": 1.68, "belt": 0.92, "roof": 1.40, "wheel": 0.31, "axles": [-1.36, 1.28],
		"pillars": [0.17]},
	"wagon": {"front": -2.10, "rear": 2.18, "cowl": -0.90, "roof0": -0.34, "roof1": 1.90, "back": 2.13,
		"glass_end": 1.92, "width": 1.68, "belt": 0.92, "roof": 1.44, "wheel": 0.31, "axles": [-1.36, 1.30],
		"pillars": [0.17, 1.14]},
	"hatch": {"front": -1.78, "rear": 1.76, "cowl": -0.82, "roof0": -0.28, "roof1": 1.26, "back": 1.71,
		"glass_end": 1.30, "width": 1.58, "belt": 0.91, "roof": 1.43, "wheel": 0.29, "axles": [-1.19, 1.19],
		"pillars": [0.40]},
	"pickup": {"front": -2.14, "rear": 2.36, "cowl": -1.05, "roof0": -0.56, "roof1": 0.30, "back": 0.40,
		"glass_end": 0.24, "width": 1.70, "belt": 1.04, "roof": 1.66, "wheel": 0.35, "axles": [-1.40, 1.46],
		"pillars": []},
}

const BLACK := Color(0.035, 0.035, 0.04)
const RUBBER := Color(0.055, 0.055, 0.06)
const DARK := Color(0.11, 0.11, 0.12)
const PLASTIC_GREY := Color(0.16, 0.16, 0.17)
const SILVER := Color(0.58, 0.59, 0.61)
const CHROME := Color(0.86, 0.86, 0.88)
const LENS := Color(0.93, 0.93, 0.88)
const AMBER := Color(0.98, 0.45, 0.03)
const PLATE := Color(0.96, 0.75, 0.04)
const CLOTH := [Color(0.16, 0.19, 0.27), Color(0.27, 0.20, 0.15), Color(0.20, 0.20, 0.22), Color(0.32, 0.12, 0.10)]
## Roughness and metalness of each finish.
const PLASTIC := Vector2(0.72, 0.0)
const METAL := Vector2(0.22, 0.9)
const GLAZE := Vector2(0.12, 0.35)

const SUN := "vec3(0.538, 0.485, 0.689)"

## Which of the seven bars make each figure: top, upper left, upper right,
## middle, lower left, lower right, bottom.
const FIGURES := [[0, 1, 2, 4, 5, 6], [2, 5], [0, 2, 3, 4, 6], [0, 2, 3, 5, 6], [1, 2, 3, 5],
	[0, 1, 3, 5, 6], [0, 1, 3, 4, 5, 6], [0, 2, 5], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 5, 6]]

const SKY := """
vec3 around(vec3 r) {
	vec3 env = r.y > 0.0 ? mix(vec3(1.0, 0.78, 0.55), vec3(0.30, 0.47, 0.82), smoothstep(0.02, 0.55, r.y))
		: mix(vec3(0.40, 0.31, 0.24), vec3(0.05, 0.045, 0.045), smoothstep(0.0, -0.35, r.y));
	return env + vec3(1.0, 0.88, 0.68) * smoothstep(0.075, 0.0, abs(r.y - 0.05)) * 0.55;
}
"""


static var _shaders := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var shader := Shader.new()
		shader.code = code
		_shaders[key] = shader
	return _shaders[key]


## Lacquered paint: sky and street mirrored in it, a hot spot from the low sun,
## and a film of dust round the sills.
static func paint_material(color: Color, shine := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("paint", """shader_type spatial;
uniform vec3 color : source_color;
uniform float shine = 1.0;
varying float height;
""" + SKY + """
void vertex() {
	height = VERTEX.y;
}
void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float fresnel = 0.09 + 0.75 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float dust = smoothstep(0.70, 0.30, height);
	ALBEDO = mix(color * 0.72, vec3(0.34, 0.27, 0.20), dust * 0.45);
	ROUGHNESS = mix(0.22, 0.85, dust);
	METALLIC = 0.25;
	float spot = pow(max(dot(normalize(r), """ + SUN + """), 0.0), 90.0);
	EMISSION = (around(r) * fresnel + vec3(1.0, 0.86, 0.62) * spot * 1.4) * shine * (1.0 - dust * 0.75);
}
""")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("shine", shine)
	return m


static func glass_material(clear: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var body := """
""" + SKY + """
void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = vec3(0.09, 0.15, 0.17);
	ROUGHNESS = 0.08;
	METALLIC = 0.3;
	float spot = pow(max(dot(normalize(r), """ + SUN + """), 0.0), 200.0);
	EMISSION = around(r) * (0.16 + fresnel * 0.6) + vec3(1.0, 0.9, 0.7) * spot * 1.5;
"""
	if clear:
		m.shader = _shader("glass", "shader_type spatial;\nrender_mode blend_mix, depth_draw_opaque;\n" + body
			+ "\tALPHA = clamp(0.50 + fresnel * 0.5 + spot, 0.0, 1.0);\n}\n")
	else:
		m.shader = _shader("glass_far", "shader_type spatial;\n" + body + "}\n")
	return m


## Trim, rubber, chrome, lenses and cabin: one material, coloured by vertex.
static func detail_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("detail", "shader_type spatial;\n" + SKY + """
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	if (UV.y > 0.3) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		EMISSION = around(r) * COLOR.rgb * UV.y * 0.55;
	}
}
""")
	return m


static func materials() -> Dictionary:
	var out := CarMesh.materials()
	for key in ["car_red", "car_white", "car_blue", "car_beige", "car_green"]:
		var color := Color.WHITE
		if out[key] is ShaderMaterial:
			color = (out[key] as ShaderMaterial).get_shader_parameter("color")
		else:
			color = (out[key] as StandardMaterial3D).albedo_color
		out[key] = paint_material(color, 0.75 if key in ["car_white", "car_beige"] else 1.0)
	out["car_glass"] = glass_material(true)
	out["car_glass_far"] = glass_material(false)
	out["car_detail"] = detail_material()
	return out


# ---------------------------------------------------------------- plates

## A yellow number plate with black figures, facing `toward` (-1 front, 1 rear).
static func plate(st: SurfaceTool, at: Vector3, toward: float, number: String, scale := 1.0) -> void:
	var out := Vector3(0, 0, toward)
	var right := Vector3(toward, 0, 0)  # as read from outside
	var flat := func(x: float, y: float, w: float, h: float, lift: float, color: Color) -> void:
		var c := at + right * x * scale + Vector3(0, y * scale, 0) + out * lift
		var across := right * w * 0.5 * scale
		var rise := Vector3(0, h * 0.5 * scale, 0)
		Forms.flat(st, [c - across + rise, c + across + rise, c + across - rise, c - across - rise], out,
			color, PLASTIC)
	flat.call(0.0, 0.0, 0.54, 0.135, 0.0, BLACK)
	flat.call(0.0, 0.0, 0.52, 0.12, 0.002, PLATE)
	var x := -0.225
	for i in number.length():
		var figure := number[i]
		if figure == "-":
			flat.call(x, 0.0, 0.022, 0.012, 0.005, BLACK)
			x += 0.036
			continue
		var bars := [Vector4(0, 0.036, 0.030, 0.011), Vector4(-0.012, 0.018, 0.011, 0.036),
			Vector4(0.012, 0.018, 0.011, 0.036), Vector4(0, 0, 0.030, 0.011),
			Vector4(-0.012, -0.018, 0.011, 0.036), Vector4(0.012, -0.018, 0.011, 0.036),
			Vector4(0, -0.036, 0.030, 0.011)]
		for bar in FIGURES[int(figure)]:
			flat.call(x + bars[bar].x, bars[bar].y, bars[bar].z, bars[bar].w, 0.005, BLACK)
		x += 0.056


# ---------------------------------------------------------------- the shape

static func _end_ease(distance: float, over: float) -> float:
	return pow(clampf(1.0 - distance / over, 0.0, 1.0), 2.0)


## Half width of the body at z: rounded in plan at both ends.
static func _half(s: Dictionary, z: float) -> float:
	return s.width * 0.5 * (1.0 - 0.075 * _end_ease(z - s.front, 0.24)) * (1.0 - 0.06 * _end_ease(s.rear - z, 0.22))


## Height of the waist: the bonnet falls away to the nose, the tail a little.
static func _belt(s: Dictionary, z: float) -> float:
	var belt: float = s.belt
	if z < s.cowl:
		var t: float = clampf((s.cowl - z) / (s.cowl - s.front), 0.0, 1.0)
		belt -= 0.13 * pow(t, 1.4)
	elif z > s.back:
		belt -= 0.035 * clampf((z - s.back) / maxf(s.rear - s.back, 0.1), 0.0, 1.0)
	return belt - 0.038 * _end_ease(z - s.front, 0.09) - 0.035 * _end_ease(s.rear - z, 0.08)


static func _bottom(s: Dictionary, z: float) -> float:
	var y := 0.31 + 0.09 * maxf(_end_ease(z - s.front, 0.3), _end_ease(s.rear - z, 0.3))
	var arch: float = s.wheel + 0.065
	for axle in s.axles:
		var d: float = absf(z - axle)
		if d < arch:
			y = maxf(y, s.wheel + sqrt(arch * arch - d * d))
	return y


## One cross-section of the lower body, right sill over the top to left sill.
static func _section(s: Dictionary, z: float) -> PackedVector3Array:
	var h := _half(s, z)
	var b := _bottom(s, z)
	var t := _belt(s, z)
	var y3 := minf(maxf(0.70, b + 0.14), t - 0.085)
	var y2 := minf(maxf(0.60, b + 0.085), y3 - 0.015)
	var y1 := minf(b + 0.05, y2 - 0.01)
	var crown := 0.038 if z < s.cowl else 0.022
	var side := [Vector2(h - 0.065, b), Vector2(h - 0.014, y1), Vector2(h, y2), Vector2(h - 0.004, y3),
		Vector2(h - 0.014, t - 0.075), Vector2(h - 0.040, t - 0.022), Vector2(h - 0.095, t),
		Vector2(h * 0.55, t + crown * 0.8), Vector2(0.0, t + crown)]
	var out := PackedVector3Array()
	for q in side:
		out.append(Vector3(q.x, q.y, z))
	for i in range(side.size() - 2, -1, -1):
		out.append(Vector3(-side[i].x, side[i].y, z))
	return out


static func _stations(s: Dictionary, from: float, to: float, level: int) -> Array:
	var zs: Array = [from, to, s.cowl, s.back]
	for d in ([0.04, 0.10, 0.18] if level == 0 else [0.12]):
		zs.append(from + d)
		zs.append(to - d)
	var arch: float = s.wheel + 0.065
	var n := 10 if level == 0 else 4
	for axle in s.axles:
		for k in n + 1:
			zs.append(axle - cos(PI * k / n) * arch * 0.999)
		if level == 0:
			zs.append(axle - arch - 0.03)
			zs.append(axle + arch + 0.03)
	var z := from + 0.35
	while z < to - 0.3:
		zs.append(z)
		z += 0.30 if level == 0 else 1.4
	zs.sort()
	var out: Array = []
	for at in zs:
		if at >= from - 0.001 and at <= to + 0.001 and (out.is_empty() or at - out[-1] > 0.012):
			out.append(at)
	return out


## The body below the waist, from `from` to `to`; open on top under the cabin.
static func _hull(shell: SurfaceTool, s: Dictionary, from: float, to: float, level: int) -> void:
	var rings: Array = []
	for z in _stations(s, from, to, level):
		rings.append(_section(s, z))
	var into := [shell]
	Forms.loft(rings, [4, 12], func(i: int, j: int) -> Array:
		var z: float = (rings[i][0].z + rings[i + 1][0].z) * 0.5
		if j >= 6 and j <= 9 and z > s.cowl and z < s.back:
			return []
		return into)
	Forms.cap(rings[0], Vector3(0, 0, -1), into)
	Forms.cap(rings[-1], Vector3(0, 0, 1), into)


# ---------------------------------------------------------------- the cabin

static func _top(s: Dictionary, z: float) -> float:
	var belt := _belt(s, clampf(z, s.cowl, s.back))
	if z < s.roof0:
		var t: float = (z - s.cowl) / (s.roof0 - s.cowl)
		return lerpf(belt + 0.012, s.roof - 0.01, t * (1.25 - 0.25 * t))
	if z > s.roof1:
		var t: float = (s.back - z) / (s.back - s.roof1)
		return lerpf(belt + 0.012, s.roof - 0.01, t * (1.2 - 0.2 * t))
	var u: float = (z - s.roof0) / (s.roof1 - s.roof0)
	return s.roof - 0.01 + 0.028 * sin(PI * u)


## Cross-section of the cabin, waist to the middle of the roof and down again.
static func _cabin_ring(s: Dictionary, z: float) -> PackedVector3Array:
	var belt := _belt(s, z)
	var top := _top(s, z)
	var wb := _half(s, z) - 0.092
	var x := func(y: float) -> float: return wb - (y - belt) * 0.25
	var y1 := minf(belt + 0.016, top - 0.006)
	var y2 := minf(belt + 0.036, top - 0.005)
	var y3 := maxf(top - 0.088, y2)
	var y4 := maxf(top - 0.066, y3)
	var y5 := maxf(top - 0.026, y4)
	var side := [Vector2(x.call(belt), belt), Vector2(x.call(y1), y1), Vector2(x.call(y2), y2),
		Vector2(x.call(y3), y3), Vector2(x.call(y4), y4), Vector2(x.call(y5) - 0.012, y5),
		Vector2(maxf(x.call(top) - 0.085, 0.2), top - 0.004), Vector2(0.0, top + 0.016)]
	var out := PackedVector3Array()
	for q in side:
		out.append(Vector3(q.x, q.y, z))
	for i in range(side.size() - 2, -1, -1):
		out.append(Vector3(-side[i].x, side[i].y, z))
	return out


static func _cabin(shell: SurfaceTool, glass: SurfaceTool, d: SurfaceTool, s: Dictionary, level: int) -> void:
	var front_glass: float = s.cowl + 0.15
	var zs: Array = [s.cowl, s.cowl + 0.055, front_glass, s.roof0 - 0.045, s.roof0, s.roof1, s.roof1 + 0.045,
		s.back - 0.06, s.back, s.glass_end]
	for p in s.pillars:
		zs.append(p - 0.036)
		zs.append(p + 0.036)
	var z: float = s.cowl + 0.2
	while z < s.back - 0.1:
		zs.append(z)
		z += 0.21 if level == 0 else 1.5
	zs.sort()
	var rings: Array = []
	var last := -100.0
	for at in zs:
		if at - last > 0.012 and at >= s.cowl and at <= s.back:
			rings.append(_cabin_ring(s, at))
			last = at
	var paint_into := [shell]
	var glass_into := [glass]
	var rubber := [d, BLACK, PLASTIC]
	Forms.loft(rings, [5, 9], func(i: int, j: int) -> Array:
		var mid: float = (rings[i][0].z + rings[i + 1][0].z) * 0.5
		var band := j if j < 7 else 13 - j  # 0 at the waist, 6 at the crown
		var pillar := false
		for p in s.pillars:
			pillar = pillar or absf(mid - p) < 0.036
		var side_glass: bool = mid > front_glass and mid < s.glass_end and not pillar
		var screen: bool = (mid > s.cowl + 0.055 and mid < s.roof0 - 0.045) \
			or (mid > s.roof1 + 0.045 and mid < s.back - 0.06)
		var sloping: bool = mid < s.roof0 or mid > s.roof1
		if band < 2:
			return rubber
		if band == 2:
			if side_glass:
				return glass_into
			return rubber if pillar else paint_into
		if band == 3:
			return rubber if side_glass or pillar else paint_into
		if band == 4:
			return paint_into
		if screen:
			return glass_into
		return rubber if sloping else paint_into)


static func _interior(d: SurfaceTool, s: Dictionary, style: String, cloth: Color) -> void:
	var cowl: float = s.cowl
	var back: float = s.back
	var w: float = s.width * 0.5 - 0.11
	var belt: float = s.belt
	var floor_y := 0.42
	Forms.flat(d, [Vector3(-w, floor_y, cowl), Vector3(w, floor_y, cowl), Vector3(w, floor_y, back),
		Vector3(-w, floor_y, back)], Vector3.UP, DARK, PLASTIC)
	for side in [-1.0, 1.0]:  # door cards, seen from inside
		Forms.flat(d, [Vector3(side * w, floor_y, cowl), Vector3(side * w, floor_y, back),
			Vector3(side * w, belt, back), Vector3(side * w, belt, cowl)], Vector3(-side, 0, 0), PLASTIC_GREY, PLASTIC)
	for end in [[cowl, Vector3.BACK], [back, Vector3.FORWARD]]:
		Forms.flat(d, [Vector3(-w, floor_y, end[0]), Vector3(w, floor_y, end[0]), Vector3(w, belt, end[0]),
			Vector3(-w, belt, end[0])], end[1], DARK, PLASTIC)
	# Dashboard with its hump over the dials, and the wheel on the left.
	Forms.rounded(d, Vector3(w * 2.0 - 0.04, 0.17, 0.30), Vector3(0, belt - 0.08, cowl + 0.16), 0.06, DARK, PLASTIC)
	Forms.rounded(d, Vector3(0.34, 0.09, 0.18), Vector3(-0.36, belt + 0.02, cowl + 0.17), 0.04, DARK, PLASTIC)
	var hub := Vector3(-0.36, belt - 0.04, cowl + 0.40)
	var tilt := Basis(Vector3.RIGHT, -1.15)
	var rim := PackedVector3Array()
	for k in 17:
		var a := TAU * k / 16.0
		rim.append(hub + tilt * Vector3(cos(a) * 0.165, 0, sin(a) * 0.165))
	Forms.tube(d, rim, 0.017, 5, BLACK, PLASTIC, false)
	for a in [0.0, PI, PI * 0.5]:
		Forms.tube(d, PackedVector3Array([hub, hub + tilt * Vector3(cos(a) * 0.16, 0, sin(a) * 0.16)]), 0.016, 4,
			BLACK, PLASTIC)
	Forms.tube(d, PackedVector3Array([hub, hub + tilt * Vector3(0, -0.22, 0)]), 0.028, 5, DARK, PLASTIC)
	# Seats: two in front, a bench behind where there is room for one.
	var seat_z := minf(cowl + 0.98, back - 0.30)
	for x in [-0.36, 0.36]:
		Forms.rounded(d, Vector3(0.50, 0.16, 0.52), Vector3(x, 0.56, seat_z), 0.06, cloth, PLASTIC)
		Forms.rounded(d, Vector3(0.50, 0.62, 0.15), Vector3(x, 0.88, seat_z + 0.29), 0.065, cloth, PLASTIC,
			Basis(Vector3.RIGHT, 0.20))
		Forms.rounded(d, Vector3(0.24, 0.15, 0.10), Vector3(x, 1.27 if style != "pickup" else 1.36, seat_z + 0.38),
			0.045, cloth, PLASTIC)
	if style != "pickup":
		var rear_z := minf(seat_z + 0.80, back - (0.52 if style == "saloon" else 0.34))
		Forms.rounded(d, Vector3(w * 2.0 - 0.14, 0.16, 0.48), Vector3(0, 0.56, rear_z), 0.06, cloth, PLASTIC)
		Forms.rounded(d, Vector3(w * 2.0 - 0.14, 0.42, 0.15), Vector3(0, 0.79, rear_z + 0.28), 0.065, cloth, PLASTIC,
			Basis(Vector3.RIGHT, 0.22))
		if style == "saloon":  # the parcel shelf under the rear window
			Forms.flat(d, [Vector3(-w, belt - 0.03, rear_z + 0.34), Vector3(w, belt - 0.03, rear_z + 0.34),
				Vector3(w, belt - 0.03, back), Vector3(-w, belt - 0.03, back)], Vector3.UP, DARK, PLASTIC)


## Somebody at the wheel, seen through the glass of a car that is moving.
static func driver(style: String, shirt: Color) -> ArrayMesh:
	var s: Dictionary = STYLES[style]
	var cowl: float = s.cowl
	var belt: float = s.belt
	var seat_z := minf(cowl + 0.98, float(s.back) - 0.30)
	var lift := 0.09 if style == "pickup" else 0.0
	var skin := Color(0.62, 0.40, 0.28)
	var hair := Color(0.07, 0.05, 0.035)
	var st := Geo.tool()
	Forms.rounded(st, Vector3(0.40, 0.50, 0.22), Vector3(-0.36, 0.88 + lift, seat_z + 0.15), 0.09, shirt, PLASTIC,
		Basis(Vector3.RIGHT, 0.14))
	Forms.rounded(st, Vector3(0.09, 0.09, 0.09), Vector3(-0.36, 1.14 + lift, seat_z + 0.16), 0.03, skin, PLASTIC)
	Forms.rounded(st, Vector3(0.18, 0.22, 0.20), Vector3(-0.36, 1.23 + lift, seat_z + 0.13), 0.085, skin, PLASTIC)
	Forms.rounded(st, Vector3(0.195, 0.10, 0.215), Vector3(-0.36, 1.305 + lift, seat_z + 0.145), 0.048, hair, PLASTIC)
	for side in [-1.0, 1.0]:
		var shoulder := Vector3(-0.36 + side * 0.21, 1.05 + lift, seat_z + 0.15)
		var elbow := Vector3(-0.36 + side * 0.26, 0.86 + lift, seat_z - 0.10)
		var hand := Vector3(-0.36 + side * 0.15, belt + 0.02, cowl + 0.40)
		Forms.tube(st, PackedVector3Array([shoulder, elbow]), 0.055, 6, shirt, PLASTIC)
		Forms.tube(st, PackedVector3Array([elbow, hand]), 0.038, 6, shirt, PLASTIC)
		Forms.rounded(st, Vector3(0.07, 0.07, 0.07), hand, 0.03, skin, PLASTIC)
	return st.commit()


# ---------------------------------------------------------------- the trimmings

## A dark seam lying on the body at z, over the given section points.
static func _seam(d: SurfaceTool, s: Dictionary, z: float, from: int, to: int, width := 0.009) -> void:
	var a := _section(s, z - width * 0.5)
	var b := _section(s, z + width * 0.5)
	for j in range(from, to):
		var mid := (a[j] + a[j + 1] + b[j] + b[j + 1]) * 0.25
		var out := (mid - Vector3(0, 0.55, mid.z)).normalized()
		var along := (a[j + 1] - a[j]).normalized()
		out = (out - along * out.dot(along)).normalized()
		var lift := out * 0.0035
		Forms.flat(d, [a[j] + lift, b[j] + lift, b[j + 1] + lift, a[j + 1] + lift], out, BLACK, PLASTIC)


## A moulding along both sides at height `y` from z0 to z1, standing proud.
static func _moulding(d: SurfaceTool, s: Dictionary, y: float, z0: float, z1: float, height: float,
		proud: float, color: Color, finish: Vector2) -> void:
	var n := maxi(int((z1 - z0) / 0.3), 1)
	var into := [d, color, finish]
	for side in [-1.0, 1.0]:
		var rings: Array = []
		for i in n + 1:
			var z := lerpf(z0, z1, float(i) / n)
			var x := _half(s, z) - 0.006
			var thin := 0.4 if i == 0 or i == n else 1.0
			rings.append(PackedVector3Array([Vector3(side * x, y - height * 0.5, z),
				Vector3(side * (x + proud * thin), y - height * 0.3, z),
				Vector3(side * (x + proud * thin), y + height * 0.3, z), Vector3(side * x, y + height * 0.5, z)]))
		Forms.loft(rings, [], func(_i: int, _j: int) -> Array: return into)


## The raised lip round a wheel opening, and the dark of the well behind it.
static func _arch(d: SurfaceTool, into: Array, s: Dictionary, axle: float, radius: float, level: int) -> void:
	var n := 10 if level == 0 else 4
	for side in [-1.0, 1.0]:
		var rings: Array = []
		for k in n + 1:
			var a := PI * k / n
			var up := Vector3(0, sin(a), -cos(a))
			var z: float = axle - cos(a) * radius
			var inner := Vector3(side * (_half(s, z) - 0.008), s.wheel, axle) + up * (radius - 0.008)
			rings.append(PackedVector3Array([inner, inner + Vector3(side * 0.021, 0, 0) + up * 0.006,
				inner + Vector3(side * 0.019, 0, 0) + up * 0.028, inner + up * 0.038]))
		Forms.loft(rings, [], func(_i: int, _j: int) -> Array: return into, Vector3(0, s.wheel, axle))
		var inside: float = side * (_half(s, axle) - 0.30)
		Forms.flat(d, [Vector3(inside, 0.22, axle - radius), Vector3(inside, 0.22, axle + radius),
			Vector3(inside, s.wheel + radius, axle + radius), Vector3(inside, s.wheel + radius, axle - radius)],
			Vector3(side, 0, 0), BLACK, PLASTIC)


static func _lamps_front(d: SurfaceTool, s: Dictionary, style: String, level: int, number: String) -> void:
	var front: float = s.front
	var high := 0.07 if style == "pickup" else 0.0
	var w := _half(s, front) - 0.02
	var y := 0.575 + high * 1.6
	var face := front - 0.004
	Forms.rounded(d, Vector3(w * 2.0 - 0.08, 0.155, 0.05), Vector3(0, y, face + 0.008), 0.02, BLACK, PLASTIC)
	if level == 0:
		for k in 4:
			Forms.rounded(d, Vector3(w * 2.0 - 0.74, 0.014, 0.014), Vector3(0, y - 0.048 + k * 0.032, face - 0.022),
				0.006, CHROME, METAL)
		Forms.rounded(d, Vector3(0.075, 0.075, 0.014), Vector3(0, y, face - 0.028), 0.03, CHROME, METAL)
	for side in [-1.0, 1.0]:
		var x: float = side * (w - 0.215)
		if level == 0:
			Forms.rounded(d, Vector3(0.27, 0.14, 0.035), Vector3(x, y, face - 0.012), 0.022, CHROME, METAL)
		Forms.rounded(d, Vector3(0.235, 0.11, 0.035), Vector3(x, y, face - 0.026), 0.03, LENS, GLAZE)
		Forms.rounded(d, Vector3(0.085, 0.12, 0.05), Vector3(side * (w - 0.035), y, face + 0.004), 0.024, AMBER, GLAZE)
	# The bumper, round its corners, with a bright line along it.
	var by := 0.425 + high
	Forms.rounded(d, Vector3(w * 2.0 + 0.035, 0.15, 0.17), Vector3(0, by, front + 0.02), 0.055, PLASTIC_GREY, PLASTIC)
	for side in [-1.0, 1.0]:
		Forms.rounded(d, Vector3(0.11, 0.15, 0.36), Vector3(side * (_half(s, front + 0.2) - 0.035), by, front + 0.20),
			0.05, PLASTIC_GREY, PLASTIC)
	if level == 0:
		Forms.rounded(d, Vector3(w * 2.0 - 0.10, 0.022, 0.012), Vector3(0, by + 0.035, front - 0.067), 0.005, CHROME, METAL)
		Forms.rounded(d, Vector3(0.62, 0.05, 0.03), Vector3(0, by - 0.09, front + 0.02), 0.012, BLACK, PLASTIC)
	plate(d, Vector3(0, by - 0.012, front - 0.070), -1.0, number)


static func _lamps_rear(d: SurfaceTool, tail: SurfaceTool, s: Dictionary, style: String, level: int,
		number: String) -> void:
	var rear: float = s.rear
	var w := _half(s, rear) - 0.01
	var back := rear + 0.004
	var y := 0.685
	for side in [-1.0, 1.0]:
		var x: float = side * (w - 0.215)
		if level == 0:
			Forms.rounded(d, Vector3(0.40, 0.19, 0.03), Vector3(x, y, back - 0.006), 0.02, BLACK, PLASTIC)
		Forms.rounded(tail, Vector3(0.17, 0.16, 0.045), Vector3(x + side * 0.095, y, back), 0.028, BLACK, PLASTIC)
		Forms.rounded(d, Vector3(0.175, 0.07, 0.04), Vector3(x - side * 0.085, y + 0.042, back), 0.018, AMBER, GLAZE)
		Forms.rounded(d, Vector3(0.175, 0.07, 0.04), Vector3(x - side * 0.085, y - 0.042, back), 0.018, LENS, GLAZE)
	var by := 0.43
	Forms.rounded(d, Vector3(w * 2.0 + 0.035, 0.15, 0.17), Vector3(0, by, rear - 0.02), 0.055, PLASTIC_GREY, PLASTIC)
	for side in [-1.0, 1.0]:
		Forms.rounded(d, Vector3(0.11, 0.15, 0.34), Vector3(side * (_half(s, rear - 0.19) - 0.03), by, rear - 0.19),
			0.05, PLASTIC_GREY, PLASTIC)
	if level == 0:
		Forms.rounded(d, Vector3(w * 2.0 - 0.10, 0.022, 0.012), Vector3(0, by + 0.035, rear + 0.067), 0.005, CHROME, METAL)
		Forms.tube(d, PackedVector3Array([Vector3(-w * 0.55, 0.30, rear - 0.55), Vector3(-w * 0.55, 0.30, rear + 0.06)]),
			0.033, 8, SILVER, METAL)
	plate(d, Vector3(0, 0.60 if style == "saloon" else by + 0.14, rear + 0.014), 1.0, number)


static func _trim(d: SurfaceTool, s: Dictionary, style: String, level: int) -> void:
	var cowl: float = s.cowl
	var belt: float = s.belt
	var w: float = s.width * 0.5
	var arch: float = s.wheel + 0.065
	var strip_from: float = s.axles[0] + arch + 0.04
	var strip_to: float = s.back + 0.05 if style == "pickup" else s.axles[1] - arch - 0.04
	_moulding(d, s, 0.60, strip_from, strip_to, 0.075, 0.022, PLASTIC_GREY, PLASTIC)
	_moulding(d, s, 0.345, strip_from, strip_to, 0.075, 0.008, RUBBER, PLASTIC)  # sill
	for side in [-1.0, 1.0]:  # door mirrors on short arms
		var at := Vector3(side * (w + 0.035), belt + 0.115, cowl + 0.19)
		Forms.tube(d, PackedVector3Array([Vector3(side * (w - 0.10), belt + 0.03, cowl + 0.20), at]), 0.018, 5,
			BLACK, PLASTIC)
		Forms.rounded(d, Vector3(0.15, 0.105, 0.085), at + Vector3(side * 0.035, 0.012, 0), 0.04, BLACK, PLASTIC)
		var m := at + Vector3(side * 0.035, 0.012, 0.044)
		Forms.flat(d, [m + Vector3(-0.055, 0.036, 0), m + Vector3(0.055, 0.036, 0), m + Vector3(0.055, -0.036, 0),
			m + Vector3(-0.055, -0.036, 0)], Vector3.BACK, SILVER, METAL)
	if level > 0:
		return
	# Door gaps, handles, the bonnet and boot lines.
	var doors: Array = [cowl + 0.08]
	if not s.pillars.is_empty():
		doors.append(s.pillars[0])
	if style == "pickup":
		doors.append(s.back - 0.05)
	elif style == "wagon":
		doors.append(s.pillars[1])
	else:
		doors.append(minf(s.glass_end - 0.02, s.axles[1] - arch - 0.02))
	for i in doors.size():
		_seam(d, s, doors[i], 1, 6)
		_seam(d, s, doors[i], 10, 15)
		if i > 0:
			for side in [-1.0, 1.0]:
				var z: float = doors[i] - 0.16
				Forms.rounded(d, Vector3(0.022, 0.028, 0.13), Vector3(side * (_half(s, z) - 0.008), belt - 0.125, z),
					0.009, CHROME, METAL)
	_seam(d, s, cowl - 0.035, 6, 10, 0.012)
	_seam(d, s, s.front + 0.13, 6, 10, 0.010)
	if style == "saloon":
		_seam(d, s, s.back + 0.04, 6, 10, 0.010)
		_seam(d, s, s.rear - 0.13, 6, 10, 0.010)
	# Indicator on each front wing, mud flaps, wipers, aerial.
	for side in [-1.0, 1.0]:
		var z: float = s.axles[0] + arch + 0.07
		Forms.rounded(d, Vector3(0.022, 0.035, 0.075), Vector3(side * (_half(s, z) - 0.004), 0.70, z), 0.01, AMBER, GLAZE)
		if style != "pickup":
			Forms.rounded(d, Vector3(0.24, 0.24, 0.022), Vector3(side * (w - 0.16), 0.27, s.axles[1] + arch - 0.01),
				0.009, RUBBER, PLASTIC)
	var slope := Vector3(0, s.roof - belt, s.roof0 - cowl).normalized()
	var out := Vector3(0, s.roof0 - cowl, -(s.roof - belt)).normalized()
	for x in [-0.45, 0.12]:
		var from := Vector3(x, belt + 0.040, cowl + 0.040) + out * 0.022
		var to := from + Vector3(0.48, 0, 0) + slope * 0.09
		Forms.tube(d, PackedVector3Array([from, to]), 0.009, 4, BLACK, PLASTIC)
		Forms.tube(d, PackedVector3Array([from - slope * 0.03, from.lerp(to, 0.55) + slope * 0.03]), 0.007, 4,
			BLACK, PLASTIC)
	Forms.tube(d, PackedVector3Array([Vector3(w - 0.17, belt - 0.02, cowl - 0.16), Vector3(w - 0.17, belt + 0.50, cowl + 0.08)]),
		0.005, 4, BLACK, PLASTIC)


static func _rack(d: SurfaceTool, s: Dictionary) -> void:
	var x: float = s.width * 0.5 - 0.27
	var y: float = s.roof + 0.11
	for side in [-1.0, 1.0]:
		Forms.tube(d, PackedVector3Array([Vector3(side * x, y - 0.08, s.roof0 + 0.30), Vector3(side * x, y, s.roof0 + 0.42),
			Vector3(side * x, y, s.roof1 - 0.25), Vector3(side * x, y - 0.08, s.roof1 - 0.13)]), 0.018, 6, BLACK, PLASTIC)
	for k in 3:
		var z: float = lerpf(s.roof0 + 0.55, s.roof1 - 0.35, k / 2.0)
		Forms.tube(d, PackedVector3Array([Vector3(-x, y + 0.005, z), Vector3(x, y + 0.005, z)]), 0.015, 6, SILVER, METAL)
		for side in [-1.0, 1.0]:
			Forms.tube(d, PackedVector3Array([Vector3(side * x, s.roof - 0.02, z), Vector3(side * x, y, z)]), 0.016, 5,
				BLACK, PLASTIC)


## The load bed behind a pickup's cab.
static func _bed(shell: SurfaceTool, d: SurfaceTool, tail: SurfaceTool, s: Dictionary, level: int,
		number: String) -> void:
	var from: float = s.back + 0.17
	var to: float = s.rear
	var w: float = s.width * 0.5
	var arch: float = s.wheel + 0.075
	var axle: float = s.axles[1]
	var zs: Array = [from, to]
	var n := 10 if level == 0 else 4
	for k in n + 1:
		zs.append(axle - cos(PI * k / n) * arch * 0.999)
	zs.append(axle - arch - 0.03)
	zs.append(axle + arch + 0.03)
	zs.sort()
	var into := [shell]
	for side in [-1.0, 1.0]:
		var rings: Array = []
		for z in zs:
			var b := 0.50
			var dz := absf(z - axle)
			if dz < arch:
				b = maxf(b, s.wheel + sqrt(arch * arch - dz * dz))
			var x := func(inset: float) -> float: return side * (w - inset)
			rings.append(PackedVector3Array([Vector3(x.call(0.05), b, z), Vector3(x.call(0.005), b + 0.045, z),
				Vector3(x.call(0.0), 0.90, z), Vector3(x.call(0.008), 0.995, z), Vector3(x.call(0.035), 1.03, z),
				Vector3(x.call(0.085), 1.015, z), Vector3(x.call(0.095), 0.64, z)]))
		Forms.loft(rings, [2, 5], func(_i: int, _j: int) -> Array: return into, Vector3(side * (w - 0.05), 0.75, 0))
		Forms.cap(rings[0], Vector3.FORWARD, into)
		Forms.cap(rings[-1], Vector3.BACK, into)
		Forms.rounded(d, Vector3(0.07, 0.025, to - from), Vector3(side * (w - 0.055), 1.035, (from + to) * 0.5), 0.01,
			RUBBER, PLASTIC)
		# Lamps in the corners, under the floor line, and the flaps.
		Forms.rounded(tail, Vector3(0.12, 0.09, 0.04), Vector3(side * (w - 0.14), 0.585, to - 0.005), 0.018, BLACK, PLASTIC)
		Forms.rounded(d, Vector3(0.08, 0.09, 0.04), Vector3(side * (w - 0.25), 0.585, to - 0.005), 0.018, AMBER, GLAZE)
		Forms.rounded(d, Vector3(0.26, 0.26, 0.022), Vector3(side * (w - 0.17), 0.30, axle + arch), 0.009, RUBBER, PLASTIC)
	for z in [to - 0.035, from + 0.035]:  # tailgate and the wall behind the cab
		_slab(shell, Vector3(w * 2.0 - 0.14, 0.42, 0.07), Vector3(0, 0.82, z), 0.025)
	Forms.rounded(d, Vector3(w * 2.0 - 0.18, 0.025, 0.08), Vector3(0, 1.035, to - 0.035), 0.01, RUBBER, PLASTIC)
	Forms.rounded(d, Vector3(w * 2.0 - 0.18, 0.06, to - from - 0.04), Vector3(0, 0.62, (from + to) * 0.5), 0.015, DARK, METAL)
	if level == 0:
		for k in 5:  # ribs of the bed floor
			Forms.rounded(d, Vector3(0.05, 0.022, to - from - 0.14), Vector3(-0.48 + k * 0.24, 0.652, (from + to) * 0.5),
				0.008, SILVER, METAL)
		Forms.rounded(d, Vector3(0.22, 0.05, 0.03), Vector3(0, 0.95, to + 0.01), 0.012, BLACK, PLASTIC)  # handle
	Forms.rounded(d, Vector3(w * 2.0 - 0.10, 0.09, 0.11), Vector3(0, 0.45, to - 0.02), 0.03, PLASTIC_GREY, PLASTIC)
	plate(d, Vector3(0, 0.76, to + 0.004), 1.0, number)


## A painted panel with rounded edges (paint has no vertex colours).
static func _slab(st: SurfaceTool, size: Vector3, pos: Vector3, radius: float) -> void:
	var scratch := Geo.tool()
	Forms.rounded(scratch, size, pos, radius, Color.WHITE, Vector2.ZERO)
	var arrays := scratch.commit().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		st.set_uv(Vector2.ZERO)
		st.set_normal(normals[i])
		st.add_vertex(vertices[i])


# ---------------------------------------------------------------- the car

## One wheel, axle along X with its face towards +X: a rounded tyre and a
## pressed-steel hubcap with its slots.
static func wheel(style: String, level := 0) -> ArrayMesh:
	var r: float = STYLES[style].wheel
	var st := Geo.tool()
	var n := 24 if level == 0 else 10
	var axis := Basis(Vector3.BACK, -PI * 0.5)  # turned about X
	Forms.lathe(st, [Vector2(r * 0.66, -0.085), Vector2(r * 0.86, -0.108), Vector2(r * 0.965, -0.094),
		Vector2(r, -0.062), Vector2(r, 0.062), Vector2(r * 0.965, 0.094), Vector2(r * 0.86, 0.108),
		Vector2(r * 0.66, 0.088)], Vector3.ZERO, axis, n, RUBBER, PLASTIC)
	Forms.lathe(st, [Vector2(r * 0.66, 0.088), Vector2(r * 0.625, 0.100), Vector2(r * 0.57, 0.078)],
		Vector3.ZERO, axis, n, CHROME, METAL)
	Forms.lathe(st, [Vector2(r * 0.57, 0.078), Vector2(r * 0.34, 0.094), Vector2(r * 0.20, 0.108),
		Vector2(r * 0.001, 0.114)], Vector3.ZERO, axis, n, SILVER, METAL)
	Forms.lathe(st, [Vector2(r * 0.001, -0.08), Vector2(r * 0.66, -0.085)], Vector3.ZERO, axis, n, BLACK, PLASTIC)
	if level == 0:
		for k in 10:  # slots round the cap
			var turn := Basis(Vector3.RIGHT, TAU * k / 10.0)
			var c := Vector3(0.093, 0, 0)
			Forms.flat(st, [c + turn * Vector3(0, r * 0.50, -r * 0.07), c + turn * Vector3(0, r * 0.50, r * 0.07),
				c + turn * Vector3(0.008, r * 0.36, r * 0.045), c + turn * Vector3(0.008, r * 0.36, -r * 0.045)],
				Vector3.RIGHT, BLACK, PLASTIC)
	return st.commit()


## Body surfaces (no wheels), keyed by material name. `paint` picks the colour.
static func body(style: String, paint: String, number := "94-214-06", level := 0) -> Dictionary:
	var s: Dictionary = STYLES[style]
	var shell := Geo.tool()
	var glass := Geo.tool()
	var tail := Geo.tool()
	var d := Geo.tool()
	Forms.coarse = level > 0
	var paint_into := [shell]
	var lip: Array = [d, RUBBER, PLASTIC]
	if style == "pickup":
		var cab := s.duplicate()
		cab.rear = s.back + 0.13
		cab.axles = [s.axles[0]]
		_hull(shell, cab, s.front, cab.rear, level)
		_arch(d, lip, s, s.axles[0], s.wheel + 0.065, level)
		_arch(d, lip, s, s.axles[1], s.wheel + 0.075, level)
		_bed(shell, d, tail, s, level, number)
	else:
		_hull(shell, s, s.front, s.rear, level)
		for axle in s.axles:
			_arch(d, paint_into, s, axle, s.wheel + 0.065, level)
		_lamps_rear(d, tail, s, style, level, number)
	_cabin(shell, glass, d, s, level)
	_lamps_front(d, s, style, level, number)
	_trim(d, s, style, level)
	if level == 0:
		_interior(d, s, style, CLOTH[hash(number) % CLOTH.size()])
	if style == "wagon":
		_rack(d, s)
	# Underneath, so that the road does not show through.
	Forms.rounded(d, Vector3(s.width - 0.46, 0.14, s.axles[1] - s.axles[0] - s.wheel * 2.0 - 0.14),
		Vector3(0, 0.37, (s.axles[0] + s.axles[1]) * 0.5), 0.04, BLACK, PLASTIC)

	Forms.coarse = false
	var out := {paint: shell.commit(), "car_tail": tail.commit(), "car_detail": d.commit()}
	out["car_glass" if level == 0 else "car_glass_far"] = glass.commit()
	return out
