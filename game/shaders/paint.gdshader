shader_type spatial;
// Glossy body paint with a painted-in reflection of sky, horizon and street, the
// way early-2000s open-world games shone their cars.

uniform vec3 color : source_color = vec3(0.6, 0.05, 0.04);
uniform float shine = 1.0;

void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = r.y > 0.0 ? mix(vec3(1.0, 0.74, 0.50), vec3(0.32, 0.48, 0.80), smoothstep(0.0, 0.6, r.y))
		: mix(vec3(0.42, 0.32, 0.25), vec3(0.06, 0.05, 0.05), smoothstep(0.0, -0.4, r.y));
	float line = smoothstep(0.09, 0.0, abs(r.y - 0.07));
	float fresnel = 0.10 + 0.65 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = color * 0.8;
	ROUGHNESS = 0.3;
	METALLIC = 0.15;
	EMISSION = (env + vec3(1.0, 0.85, 0.65) * line * 0.9) * fresnel * shine;
}
