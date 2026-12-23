shader_type spatial;
// World-mapped stucco with a cheap baked-style darkening near the ground.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 6.0;

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	bool flat_face = abs(wnormal.y) > 0.5;
	vec2 uv = flat_face ? wpos.xz : vec2(wpos.x + wpos.z, -wpos.y);
	float ao = flat_face ? 1.0 : mix(0.58, 1.0, smoothstep(0.0, 2.6, wpos.y));
	ALBEDO = texture(albedo_tex, uv / tile).rgb * ao;
	ROUGHNESS = 0.95;
}
