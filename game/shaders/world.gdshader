shader_type spatial;
// World-mapped surface with a baked look: patchy tone, grime, rain streaks, and
// darkening where walls meet the ground (from a top-down map made at load).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 ao_rect = vec4(0.0, 0.0, 1.0, 1.0); // x0, z0, width, depth
// Which way x runs, for a place that does not lie square to the world.
uniform vec2 axis = vec2(1.0, 0.0);
uniform float tile = 4.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(0.0);
uniform float grime = 0.6;
uniform float rough = 0.95;

varying vec3 wpos;
varying vec3 wnormal;
varying vec2 flat_pos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec2 across = vec2(-axis.y, axis.x);
	flat_pos = vec2(dot(wpos.xz, axis), dot(wpos.xz, across));
	wnormal = vec3(dot(n.xz, axis), n.y, dot(n.xz, across));
}

void fragment() {
	bool flat_face = abs(wnormal.y) > 0.5;
	vec2 uv = flat_face ? flat_pos : vec2(abs(wnormal.x) > abs(wnormal.z) ? flat_pos.y : flat_pos.x, -wpos.y);
	vec3 col = texture(albedo_tex, uv / tile).rgb * tint;
	float patches = texture(macro_tex, uv * 0.047).r - 0.35;
	float broad = texture(macro_tex, uv * 0.011 + vec2(0.37)).r - 0.35;
	col *= 1.0 + (patches * 0.30 + broad * 0.28) * grime;
	if (flat_face) {
		if (wnormal.y > 0.0 && wpos.y < 0.6) {
			float shade = texture(ao_tex, (wpos.xz - ao_rect.xy) / ao_rect.zw).r;
			col *= mix(vec3(1.0), vec3(0.36, 0.36, 0.40), shade);
		}
	} else {
		float low = 1.0 - smoothstep(0.0, 0.9, wpos.y);
		col = mix(col, col * vec3(0.62, 0.56, 0.48), low * 0.8 * grime);
		col *= mix(0.68, 1.0, smoothstep(0.0, 2.6, wpos.y));
		float streak = texture(macro_tex, vec2(uv.x * 0.55, uv.y * 0.035)).r;
		col *= 1.0 - smoothstep(0.42, 0.75, streak) * 0.22 * grime;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.2;
	EMISSION = glow * col;
}
