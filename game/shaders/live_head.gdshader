shader_type spatial;
render_mode specular_disabled;
// A head that moves; its face is a cell of the picture everyone shares.
// Vertex colour: r part / 8, g baked shade, b moist lid / tongue / lower lash, a hair roots.

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 cell;  // where this face lies in the shared picture, in pixels
uniform vec3 skin = vec3(0.8, 0.6, 0.47);
uniform vec3 hair = vec3(0.17, 0.10, 0.06);
uniform vec3 iris = vec3(0.30, 0.18, 0.09);
uniform float lash = 0.6;
uniform vec2 gaze = vec2(0.0);
// Lines that appear only while the face moves: forehead, between the brows, smile.
uniform vec3 fold = vec3(0.0);

varying flat float part;
varying vec3 base;      // g shade, b, a of the vertex colour
varying float is_skin;
varying float in_mouth;

void vertex() {
	part = floor(COLOR.r * 8.0 + 0.5);
	base = COLOR.gba;
	in_mouth = part > 1.5 && (part < 2.5 || part > 3.5) ? 1.0 : 0.0;
	is_skin = part < 0.5 ? 1.0 : 0.0;
}

vec3 lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec3 col;
	float glow = 0.0;
	float shade_all = 1.0;
	if (part < 0.5) {
		vec3 paint = textureGrad(atlas, (cell.xy + fract(UV) * cell.zw) / vec2(2048.0, 3072.0), dFdx(UV) * cell.zw / vec2(2048.0, 3072.0), dFdy(UV) * cell.zw / vec2(2048.0, 3072.0)).rgb;
		col = paint * 1.25 * skin * vec3(0.92, 0.80, 0.72);
		// Lines that only show while the face moves.
		float mid = abs(UV.x - 0.5);
		float brow_lines = fold.y * smoothstep(0.007, 0.002, abs(mid - 0.013)) * smoothstep(0.295, 0.315, UV.y) * smoothstep(0.365, 0.34, UV.y);
		float smile = fold.z * smoothstep(0.010, 0.003, abs(mid - 0.055 - (UV.y - 0.50) * 0.45)) * smoothstep(0.50, 0.53, UV.y) * smoothstep(0.62, 0.58, UV.y);
		float wide = fold.x * smoothstep(0.0035, 0.001, abs(fract(UV.y * 32.0) - 0.5) / 32.0) * smoothstep(0.10, 0.06, mid) * smoothstep(0.15, 0.18, UV.y) * smoothstep(0.27, 0.24, UV.y);
		col *= 1.0 - (brow_lines * 0.30 + smile * 0.30 + wide * 0.35) * vec3(0.7, 1.0, 1.0);
		col = mix(col, hair * 0.55, smoothstep(0.10, 0.95, base.z + (paint.g - 0.8) * 0.5 * step(0.02, base.z)) * 0.95);
		shade_all = base.x;
	} else if (part < 1.5) {
		// The cornea bends the view, so the iris sits a little deep.
		vec2 view = vec2(dot(VIEW, TANGENT), 0.0);
		vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) - gaze;
		float r = length(p);
		p *= 1.0 + 0.10 * (1.0 - smoothstep(0.0, 0.5, r));
		r = length(p);
		float a = atan(p.y, p.x);
		float fibre = 0.5 + 0.22 * sin(a * 19.0 + sin(a * 6.0) * 2.2) + 0.28 * sin(a * 43.0 + r * 9.0);
		float k = clamp((r - 0.15) / 0.33, 0.0, 1.0);
		vec3 inside = iris * mix(0.65, 1.45, fibre * (1.0 - k * 0.6)) * (1.0 - 0.72 * smoothstep(0.62, 1.0, k));
		// Light that enters above gathers in the lower half of the iris.
		inside *= 1.0 + 0.9 * smoothstep(0.10, -0.40, p.y) * smoothstep(0.15, 0.3, r);
		inside = mix(vec3(0.012), inside, smoothstep(0.150, 0.195, r));
		vec3 white = mix(vec3(0.70, 0.64, 0.585), vec3(0.66, 0.45, 0.40), smoothstep(0.55, 0.92, r));
		col = mix(inside, white, smoothstep(0.445, 0.530, r));
		shade_all = base.x;
		vec2 q = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
		vec2 g = (q - gaze * 0.55 - vec2(-0.13, 0.13)) * vec2(1.0, 0.85);
		glow = smoothstep(0.085, 0.045, length(g)) * 0.55 + smoothstep(0.05, 0.02, length(q - gaze * 0.55 - vec2(0.15, -0.16))) * 0.10;
	} else if (part < 2.5) {
		float side = abs(UV.x * 2.0 - 1.0);
		float gap = fract(side * 4.6 + side * side * 1.2);
		gap = min(gap, 1.0 - gap);
		col = vec3(0.92, 0.84, 0.70) * base.x * mix(0.88, 1.0, smoothstep(0.0, 0.10, gap)) * (1.0 - 0.7 * side * side) * mix(1.0, 0.62, base.y);
	} else if (part < 3.5) {
		float u = UV.x * 26.0 + UV.y * 1.1;
		float hairs = abs(fract(u) - 0.5) * 2.0;
		// From further away single hairs melt into one soft line.
		hairs = mix(hairs, 0.62, smoothstep(0.25, 0.6, fwidth(u)));
		if (UV.y > 0.30 + 0.60 * lash * (1.0 - hairs) * (1.0 - 0.75 * base.y)) {
			discard;
		}
		col = mix(vec3(0.05, 0.035, 0.03), hair * 0.35, 0.4);
	} else {
		col = mix(vec3(0.44, 0.17, 0.15), vec3(0.60, 0.28, 0.26), base.y) * base.x;
	}
	ALBEDO = OUTPUT_IS_SRGB ? col : lin(col);
	ALBEDO *= shade_all;
	EMISSION = ALBEDO * (0.05 + in_mouth * 0.25) + glow * vec3(1.0, 0.97, 0.92) * shade_all;
	ROUGHNESS = 1.0;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float d = clamp((n + 0.22) / 1.22, 0.0, 1.0);
	DIFFUSE_LIGHT += d * LIGHT_COLOR * ATTENUATION / PI * mix(1.0, 0.4, in_mouth);
}
