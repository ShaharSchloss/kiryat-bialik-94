shader_type spatial;
render_mode cull_disabled;
// The flag of Israel, drawn here and waving: still at the pole, loose at the far end.

uniform vec3 blue : source_color = vec3(0.0, 0.22, 0.72);
uniform float width = 1.1;
uniform float height = 0.8;

void vertex() {
	float d = VERTEX.x + width * 0.5; // metres from the pole
	float phase = MODEL_MATRIX[3].x * 2.1; // no two flags in step
	float a = d * 5.5 - TIME * 4.6 + phase;
	float b = d * 9.0 - TIME * 7.1 + phase * 1.7;
	VERTEX.z += (sin(a) * 0.085 + sin(b) * 0.025) * d;
	float slope = sin(a) * 0.085 + sin(b) * 0.025 + d * (cos(a) * 0.47 + cos(b) * 0.22);
	NORMAL = normalize(vec3(-slope, 0.0, 1.0));
	VERTEX.y += sin(d * 3.0 - TIME * 2.9 + phase) * 0.025 * d - d * d * 0.035;
}

// Distance to the edge of an upward triangle of half side r: negative inside.
float triangle(vec2 p, float r) {
	const float k = 1.7320508;
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) {
		p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
	}
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}

void fragment() {
	// In units of the flag's height, up positive: the official proportions.
	vec2 p = vec2((UV.x - 0.5) * width / height, 0.5 - UV.y);
	float stripe = step(0.25, abs(p.y)) * step(abs(p.y), 0.406);
	float half_side = 0.215 * 0.8660254;
	float up = triangle(p, half_side);
	float down = triangle(vec2(p.x, -p.y), half_side);
	float line = max(step(-0.036, up) * step(up, 0.0), step(-0.036, down) * step(down, 0.0));
	ALBEDO = mix(vec3(0.92, 0.91, 0.87), blue, max(stripe, line));
	ROUGHNESS = 0.9;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
