shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// Window glass with its black edge, sun strip, dust and glare painted in.

uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;

void fragment() {
	vec4 t = texture(look, UV);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = mix(vec3(0.78, 0.86, 0.92), vec3(0.24, 0.44, 0.78), smoothstep(0.0, 0.7, r.y));
	float a = atan(r.x, r.z) * 5.0;
	float roof = 0.12 + 0.28 * fract(sin(floor(a) * 91.7) * 437.5);
	env = mix(env, vec3(0.30, 0.30, 0.29), smoothstep(roof + 0.02, roof - 0.02, r.y) * 0.85);
	float fresnel = 0.16 + 0.6 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float edge = smoothstep(0.75, 0.95, t.a);
	ALBEDO = t.rgb;
	ROUGHNESS = 0.25;
	EMISSION = env * fresnel * (1.0 - edge);
	ALPHA = clamp(t.a + fresnel * 0.6 * (1.0 - edge), 0.0, 1.0);
}
