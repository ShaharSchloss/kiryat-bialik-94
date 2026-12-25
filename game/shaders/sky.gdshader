shader_type sky;
// Clear summer noon: deep blue above, pale haze low down, a few white clouds.

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

float wave(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void sky() {
	float h = EYEDIR.y;
	vec3 horizon = vec3(0.74, 0.84, 0.93);
	vec3 middle = vec3(0.42, 0.65, 0.92);
	vec3 top = vec3(0.10, 0.34, 0.78);
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.16, h));
	col = mix(col, top, smoothstep(0.14, 0.75, h));
	if (h > 0.0) {
		vec2 uv = EYEDIR.xz / (h + 0.16) * 0.22;
		float c = texture(clouds, uv).r * 0.75 + texture(clouds, uv * 2.7 + vec2(0.31)).r * 0.25;
		col = mix(col, vec3(1.0, 1.0, 0.99), smoothstep(0.30, 0.72, c) * smoothstep(0.02, 0.18, h) * 0.9);
	} else {
		col = mix(horizon, vec3(0.34, 0.27, 0.22), smoothstep(0.0, -0.2, h));
	}
	// Compass as in the world: -Z is south-west, where Mount Carmel stands.
	float turn = atan(EYEDIR.x, EYEDIR.z) / 6.2831853 + 0.5;
	float south_west = pow(max(-normalize(EYEDIR.xz + vec2(0.0001)).y, 0.0), 2.0);
	float ridge = south_west * (0.085 + wave(turn * 23.0) * 0.030 + wave(turn * 97.0) * 0.008);
	if (h < ridge && h > -0.02) {
		vec3 rock = mix(vec3(0.30, 0.38, 0.42), vec3(0.36, 0.44, 0.42), wave(turn * 210.0 + h * 300.0));
		col = mix(rock, horizon, 0.38 + 0.30 * smoothstep(ridge, -0.01, h));
	}
	// Blocks of flats and tree crowns along the whole horizon.
	float block = floor(turn * 190.0);
	float roof = 0.010 + step(0.45, hash(block)) * hash(block + 7.0) * 0.030;
	float crowns = 0.006 + wave(turn * 610.0) * 0.010 + wave(turn * 1900.0) * 0.004;
	if (h < max(roof, crowns) && h > -0.02) {
		vec3 town = h < crowns ? vec3(0.34, 0.33, 0.27) : mix(vec3(0.60, 0.50, 0.46), vec3(0.74, 0.62, 0.52), hash(block + 3.0));
		if (h >= crowns && fract(turn * 1140.0) < 0.5 && fract(h * 420.0) < 0.45) {
			town *= 0.78;
		}
		col = mix(town, horizon, 0.42);
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		col += vec3(1.0, 0.96, 0.86) * (pow(s, 800.0) * 1.6 + pow(s, 24.0) * 0.12);
	}
	COLOR = col;
}
