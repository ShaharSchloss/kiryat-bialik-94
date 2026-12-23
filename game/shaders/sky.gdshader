shader_type sky;
// Hazy warm horizon, blue above, a few lit clouds and a soft sun.

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;

void sky() {
	float h = EYEDIR.y;
	vec3 horizon = vec3(0.97, 0.76, 0.52);
	vec3 middle = vec3(0.66, 0.74, 0.84);
	vec3 top = vec3(0.20, 0.40, 0.74);
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.16, h));
	col = mix(col, top, smoothstep(0.14, 0.75, h));
	if (h > 0.0) {
		vec2 uv = EYEDIR.xz / (h + 0.16) * 0.22;
		float c = texture(clouds, uv).r * 0.75 + texture(clouds, uv * 2.7 + vec2(0.31)).r * 0.25;
		col = mix(col, vec3(1.0, 0.90, 0.78), smoothstep(0.22, 0.7, c) * smoothstep(0.02, 0.18, h) * 0.9);
	} else {
		col = mix(horizon, vec3(0.34, 0.27, 0.22), smoothstep(0.0, -0.2, h));
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		col += vec3(1.0, 0.78, 0.45) * (pow(s, 600.0) * 1.5 + pow(s, 12.0) * 0.22);
	}
	COLOR = col;
}
