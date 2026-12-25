shader_type spatial;
// A painted car body: the picture holds panel gaps, lamps, trim and dirt; its alpha
// says how much of the car's own colour shows. Sky and street are mirrored on top.

uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(0.6, 0.05, 0.04);
uniform float far_glass = 0.0;

void fragment() {
	vec4 t = texture(look, UV);
	float paint = max(t.a, far_glass);
	vec3 c = t.rgb * mix(vec3(1.0), tint * 1.30, paint);
	float lum = dot(t.rgb, vec3(0.33));
	float gloss = mix(smoothstep(0.30, 0.62, lum) * 0.8, 1.0, paint);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = r.y > 0.0 ? mix(vec3(0.80, 0.88, 0.95), vec3(0.20, 0.40, 0.76), smoothstep(0.0, 0.7, r.y))
		: mix(vec3(0.30, 0.29, 0.28), vec3(0.07, 0.06, 0.06), smoothstep(0.0, -0.4, r.y));
	float a = atan(r.x, r.z) * 5.0;
	float roof = 0.10 + 0.22 * fract(sin(floor(a) * 91.7) * 437.5);
	env = mix(env, vec3(0.36, 0.35, 0.33), smoothstep(roof + 0.02, roof - 0.02, r.y) * smoothstep(-0.03, 0.0, r.y) * 0.8);
	float line = smoothstep(0.05, 0.0, abs(r.y - 0.02));
	float fresnel = 0.07 + 0.55 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.34, gloss);
	SPECULAR = 0.4;
	EMISSION = (env + vec3(1.0, 0.98, 0.94) * line * 0.5) * fresnel * gloss;
}
