shader_type spatial;
// Painted two-wheelers and loose car parts: colour by vertex with baked shade in
// its alpha, scuffs and grime laid on from the side.

uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.6);
uniform float painted = 0.0;
varying vec3 at;
varying vec3 side;
varying float up;
uniform vec4 flap = vec4(0.0);  // middle and half size (z, y) of a side cover's gap

float seam(vec2 p) {
	if (flap.z <= 0.0) {
		return 1.0;
	}
	p.y += (p.x - flap.x) * -0.18;
	vec2 q = abs(p - flap.xy) - flap.zw + 0.035;
	return abs(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.035);
}

void vertex() {
	at = VERTEX;
	side = abs(NORMAL);
	up = NORMAL.y;
}

void fragment() {
	vec2 uv = side.y > 0.7 ? at.xz : (side.z > 0.7 ? at.xy : at.zy);
	vec4 g = texture(grime, uv * vec2(1.3, -1.3));
	vec3 base = mix(COLOR.rgb, tint * 1.2, painted);
	float metal = painted > 0.5 ? 0.0 : UV.y;
	float shade = COLOR.a;
	float low = smoothstep(0.55, 0.10, at.y);
	vec3 c = base * mix(mix(0.62, 0.86, painted), mix(1.12, 1.06, painted), g.r);
	// Light painted on the upper turns of a panel, shade under them.
	c *= mix(1.0, 0.80 + 0.34 * up + 0.10 * smoothstep(0.25, 0.45, up) * smoothstep(0.75, 0.55, up), painted);
	c *= 1.0 - 0.85 * smoothstep(0.0032, 0.0012, seam(at.zy)) * painted * step(0.35, side.x);
	c = mix(c, vec3(0.62, 0.60, 0.57), g.g * mix(0.35, 0.16, painted) * (1.0 - metal));
	c = mix(c, vec3(0.30, 0.24, 0.17), clamp(g.b * (0.25 + low * 0.9), 0.0, 0.75));
	float gloss = painted > 0.5 ? 0.9 : max(metal, (1.0 - UV.x) * 0.5);
	gloss *= 1.0 - g.b * low;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = r.y > 0.0 ? mix(vec3(0.85, 0.90, 0.95), vec3(0.22, 0.42, 0.78), smoothstep(0.0, 0.7, r.y))
		: mix(vec3(0.16, 0.15, 0.15), vec3(0.30, 0.28, 0.26), smoothstep(-0.1, -0.7, r.y));
	float fresnel = mix(0.07 + 0.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0), 0.75, metal);
	ALBEDO = c * shade * mix(1.0, 0.55, metal);
	ROUGHNESS = mix(0.85, 0.32, gloss);
	SPECULAR = 0.4;
	EMISSION = env * fresnel * gloss * shade * mix(vec3(1.0), base * 0.8, metal);
}
