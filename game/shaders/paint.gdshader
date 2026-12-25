shader_type spatial;
// Glossy body paint with a painted-in reflection of sky, horizon and street, the
// way early-2000s open-world games shone their cars.

uniform vec3 color : source_color = vec3(0.6, 0.05, 0.04);
uniform float shine = 1.0;

void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = r.y > 0.0 ? mix(vec3(0.80, 0.90, 0.98), vec3(0.16, 0.36, 0.76), smoothstep(0.0, 0.7, r.y))
		: mix(vec3(0.30, 0.29, 0.28), vec3(0.06, 0.05, 0.05), smoothstep(0.0, -0.4, r.y));
	float line = smoothstep(0.09, 0.0, abs(r.y - 0.07));
	float fresnel = 0.10 + 0.65 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// Street and roofs mirrored low on the doors, dirt along the sills.
	float block = step(0.35, fract(sin(floor(atan(r.x, r.z) * 5.0) * 91.7) * 437.5)) * smoothstep(0.30, 0.02, r.y) * step(0.0, r.y);
	env = mix(env, vec3(0.34, 0.33, 0.32), block * 0.7);
	ALBEDO = color * 0.85;
	ROUGHNESS = 0.3;
	METALLIC = 0.15;
	EMISSION = (env + vec3(1.0, 0.98, 0.94) * line * 0.9) * fresnel * shine;
}
